extends RefCounted
class_name ResolutionCoordinator

const GameEventScript = preload("res://Shared/scripts/Abilities/Events/GameEvent.gd")

var _game_ref: WeakRef
var _game: MatchRuntime:
	get:
		return _game_ref.get_ref() as MatchRuntime

var event_resolver := EventResolver.new()
var trigger_queue := ResolvableQueue.new()
var is_resolving_triggers: bool = false:
	set(value):
		is_resolving_triggers = value
		_game.schedule_player_commands()
var _resolving_immediate: bool = false
var effect_depth: int = 0:
	set(value):
		if effect_depth == 0 and value > 0:
			trigger_queue.begin_batch()
		elif effect_depth > 0 and value == 0:
			trigger_queue.end_batch()
		effect_depth = value
		_game.schedule_player_commands()
var event_batch_depth: int = 0:
	set(value):
		if event_batch_depth == 0 and value > 0:
			trigger_queue.begin_batch()
		elif event_batch_depth > 0 and value == 0:
			trigger_queue.end_batch()
		event_batch_depth = value
		_game.schedule_player_commands()
var state_checks_pending: bool = false
var is_checking_state: bool = false:
	set(value):
		is_checking_state = value
		_game.schedule_player_commands()
var state_defer_depth: int = 0:
	set(value):
		state_defer_depth = value
		_game.schedule_player_commands()
var countdown_sacrifices: Array[GameEventScript] = []
var _capture_defer_counts: Dictionary = {}

func _init(game: MatchRuntime) -> void:
	_game_ref = weakref(game)

func resolve_effect(effect: Effect, parameters: Dictionary, source: CardData) -> OperationResult:
	var context: ResolutionContext = ResolutionContext.from_parameters(parameters)
	context.bind_interaction(_game.interactions)
	if context.is_cancelled():
		return OperationResult.new(OperationResult.Status.CANCELLED)
	parameters = parameters.duplicate()
	parameters["ResolutionContext"] = context
	effect_depth += 1
	_game.presentation.begin_effect_presentation()
	var result: OperationResult = await effect._resolve(parameters, source, _game)
	_game.presentation.end_effect_presentation(not context.is_cancelled() and result.status != OperationResult.Status.CANCELLED)
	effect_depth -= 1
	if context.is_cancelled() or result.status == OperationResult.Status.CANCELLED:
		result.status = OperationResult.Status.CANCELLED
		return result
	request_state_checks()
	await resolve_queue()
	if context.is_cancelled():
		result.status = OperationResult.Status.CANCELLED
	return result

func request_state_checks() -> void:
	if not is_checking_state:
		state_checks_pending = true

func defer_capture_cleanup(location_index: int) -> void:
	_capture_defer_counts[location_index] = int(_capture_defer_counts.get(location_index, 0)) + 1

func release_capture_cleanup(location_index: int) -> void:
	var defer_count: int = int(_capture_defer_counts.get(location_index, 0))
	if defer_count == 0:
		push_error("Capture cleanup was not deferred for location %d" % location_index)
	elif defer_count == 1:
		_capture_defer_counts.erase(location_index)
	else:
		_capture_defer_counts[location_index] = defer_count - 1

func is_capture_cleanup_deferred(location_index: int) -> bool:
	return int(_capture_defer_counts.get(location_index, 0)) > 0

func queue_end_of_turn_lingerings() -> void:
	for index: int in range(_game.game_data.combatLocationDatas.size()):
		var location: CombatLocationData = _game.game_data.get_combat_location(index)
		for source: CardData in location.lingering_effects.duplicate():
			if source.lingering_trigger == "EndOfTurn":
				trigger_queue.add_resolvable(source, {"type": "LingeringEndOfTurn"}, {
					"LocationIndex": index, "Location": location,
				})

func _resolve_end_of_turn_lingering(queued: ResolvableQueue.QueuedResolvable) -> void:
	var index: int = queued.event_context["LocationIndex"]
	var location: CombatLocationData = queued.event_context["Location"]
	if index < 0 or index >= _game.game_data.combatLocationDatas.size() \
			or _game.game_data.get_combat_location(index) != location \
			or not location.remove_lingering(queued.source_card_data):
		return
	for instruction: Dictionary in queued.source_card_data.spell_effects:
		var parameters: Dictionary = instruction["effect_parameters"].duplicate(true)
		parameters["LocationIndex"] = index
		var result: OperationResult = await EffectFactory.execute_effect(
			instruction["effect_type"], parameters, queued.source_card_data, _game)
		if _game.is_gameplay_cancelled() or result.status == OperationResult.Status.CANCELLED:
			return

func _state_snapshot() -> Array:
	var state: Array = [_game.game_data.player_life.value, _game.game_data.player_points.value]
	for location: CombatLocationData in _game.game_data.combatLocationDatas:
		state.append([location.player_life.value, location.opponent_life.value])
	for card: CardData in _game.game_data.get_cards_in_play():
		state.append([card, card.current_zone, card.getDamage(), card.power, card.toughness])
	return state

func _settle_state_checks() -> void:
	if not state_checks_pending or state_defer_depth > 0:
		return
	is_checking_state = true
	state_checks_pending = false
	while true:
		var before: Array = _state_snapshot()
		await _game._apply_state_based_actions()
		if _game.is_gameplay_cancelled() or before == _state_snapshot():
			break
	is_checking_state = false
	if not _game.is_gameplay_cancelled():
		_game.presentation.refresh_combat_strength_totals()

func resolve_queue() -> void:
	var cancellation: InteractionCoordinator.CancellationScope = _game.interactions.cancellation_scope()
	if cancellation.is_cancelled():
		_game.outcomes.cancel_pending_captures()
		return
	if _resolving_immediate:
		return
	await resolve_immediate(cancellation)
	if cancellation.is_cancelled():
		_game.outcomes.cancel_pending_captures()
		return
	trigger_queue.publish_batches()
	if trigger_queue.is_collecting() or effect_depth > 0 or event_batch_depth > 0 \
			or is_checking_state or is_resolving_triggers:
		return
	# Acquire authority before the first presentation await, not after it.
	is_resolving_triggers = true
	await _drain_queue(cancellation)
	if cancellation.is_cancelled():
		_game.outcomes.cancel_pending_captures()
	is_resolving_triggers = false
	if not cancellation.is_cancelled():
		await _game.outcomes.flush_post_combat_captures()

func resolve_immediate(cancellation: InteractionCoordinator.CancellationScope) -> void:
	if _resolving_immediate:
		return
	_resolving_immediate = true
	while not cancellation.is_cancelled():
		var queued: ResolvableQueue.QueuedResolvable = trigger_queue.next_immediate()
		if not queued:
			break
		await _game.abilities.executeAbilityEffect(
			queued.source_card_data, queued.ability, _game, queued.event_context)
	_resolving_immediate = false

func _drain_queue(cancellation: InteractionCoordinator.CancellationScope) -> void:
	while not cancellation.is_cancelled():
		await _game.presentation.flush_resolved_events()
		if cancellation.is_cancelled():
			return
		# Do not interleave state checks or queued triggers with a capture wave.
		if state_defer_depth == 0 and _game.outcomes.has_advanceable_captures():
			await _game.outcomes.advance_capture()
			continue
		if _game.outcomes.capture_window_active and _game.outcomes.has_pending_captures():
			return
		await _settle_state_checks()
		if cancellation.is_cancelled():
			return
		await _game.presentation.flush_resolved_events()
		if cancellation.is_cancelled():
			return
		# State checks can enqueue an explicit capture.
		if state_defer_depth == 0 and _game.outcomes.has_advanceable_captures():
			await _game.outcomes.advance_capture()
			continue
		await resolve_immediate(cancellation)
		trigger_queue.publish_batches()
		if trigger_queue.is_collecting() or cancellation.is_cancelled():
			return
		if trigger_queue.has_resolvables():
			var queued: ResolvableQueue.QueuedResolvable = trigger_queue.get_next_resolvable()
			if not queued:
				push_error("ResolvableQueue: pending batch cannot be drained (collecting=%s, effect_depth=%d, event_batch_depth=%d)" % [
					trigger_queue.is_collecting(), effect_depth, event_batch_depth])
				return
			if not await _present_queued_trigger(queued, cancellation) or cancellation.is_cancelled():
				_game.presentation.finish_trigger_presentation(queued.source_card_data, false)
				return
			if queued.ability is Dictionary and queued.ability.get("type") == "InstructionContinuation":
				await EffectFactory.execute_effect(
					queued.ability["effect_type"], queued.event_context,
					queued.source_card_data, _game)
			elif queued.ability is Dictionary and queued.ability.get("type") == "LingeringEndOfTurn":
				await _resolve_end_of_turn_lingering(queued)
			else:
				print("  ⚡ Resolving: ", queued.source_card_data.cardName, " - ", queued.ability.get_description())
				await _game.abilities.executeAbilityEffect(queued.source_card_data, queued.ability, _game, queued.event_context)
			_game.presentation.finish_trigger_presentation(queued.source_card_data,
				not cancellation.is_cancelled() and not _game.is_gameplay_cancelled())
			continue
		if not countdown_sacrifices.is_empty():
			var sacrifice: GameEventScript = countdown_sacrifices.pop_front()
			if GameZone.is_in_play(_game.game_data.get_card_zone(sacrifice.source)):
				sacrifice.parameters["OriginZone"] = _game.game_data.get_card_zone(sacrifice.source)
				var context: ResolutionContext = ResolutionContext.from_parameters(sacrifice.parameters)
				await event_resolver.resolve(sacrifice, _game, context.lineage)
			continue
		return

func _present_queued_trigger(queued: ResolvableQueue.QueuedResolvable,
		cancellation: InteractionCoordinator.CancellationScope) -> bool:
	var text: Variant = null
	var ticket: TriggeredAbility.PresentationTicket
	if queued.ability is TriggeredAbility:
		var ability: TriggeredAbility = queued.ability
		if not ability.is_player_facing():
			return true
		ticket = queued.event_context.get("TriggerPresentationTicket")
		if ticket and ticket.acknowledged:
			return true
		if not ability.description.is_empty():
			text = ability.description
	elif queued.ability is Dictionary and queued.ability.get("type") == "LingeringEndOfTurn":
		# A removed/captured lingering must neither prompt nor resolve.
		var location: CombatLocationData = queued.event_context["Location"]
		var index: int = queued.event_context["LocationIndex"]
		if index < 0 or index >= _game.data.combatLocationDatas.size() \
				or _game.data.get_combat_location(index) != location \
				or queued.source_card_data not in location.lingering_effects:
			return true
		if not _lingering_is_player_facing(queued.source_card_data):
			return true
	elif queued.ability is Dictionary and queued.ability.get("type") == "InstructionContinuation":
		# WhenYouDo$ queues a new triggered instruction, unlike immediate
		# SubAbility$/IfYouDo$ continuations. Its own description is not defined.
		var context: ResolutionContext = queued.event_context.get("ResolutionContext")
		if (context and context.is_cancelled()) or not queued.source_card_data \
				or not TriggeredAbility.effect_is_player_facing(
					queued.ability["effect_type"], queued.event_context):
			return true
	else:
		return true
	var presented: bool = await present_trigger_card(queued.source_card_data, cancellation, text)
	if presented and ticket:
		ticket.acknowledged = true
	return presented

func _lingering_is_player_facing(source: CardData) -> bool:
	for instruction: Dictionary in source.spell_effects:
		if TriggeredAbility.effect_is_player_facing(
				instruction["effect_type"], instruction.get("effect_parameters", {})):
			return true
	return false

## Combat lingerings resolve at the damage boundary, before deferred capture
## cleanup. They must use the same gate without changing their queue timing.
func present_combat_lingering(source: CardData,
		cancellation: InteractionCoordinator.CancellationScope, origin: Variant = null) -> bool:
	if not _lingering_is_player_facing(source):
		return not cancellation.is_cancelled()
	return await present_trigger_card(source, cancellation, null, origin)

func present_trigger_card(source: CardData, cancellation: InteractionCoordinator.CancellationScope,
		text: Variant = null, origin: Variant = null) -> bool:
	if cancellation.is_cancelled():
		return false
	if not _game.presentation.should_present_triggers():
		return true
	var result: Variant = await _game.interactions.run(InteractionCoordinator.Kind.TRIGGER,
		_present_trigger.bind(source, text, cancellation, origin), source, _game.interactions.current())
	return result == true and not cancellation.is_cancelled()

func _present_trigger(session: InteractionCoordinator.Session, source: CardData, text: Variant,
		cancellation: InteractionCoordinator.CancellationScope, origin: Variant) -> bool:
	session.cancellation_target = cancellation
	return await _game.presentation.present_trigger(session, source, text, origin)

func defer_countdown_sacrifice(card: CardData, context: ResolutionContext) -> void:
	for pending: GameEventScript in countdown_sacrifices:
		if pending.source == card:
			return
	countdown_sacrifices.append(GameEventScript.new(EffectType.Type.MOVE_CARD, {
		"Targets": [card], "Cause": "Sacrifice",
		"DestinationZone": GameZone.e.GRAVEYARD_PLAYER if card.playerOwned else GameZone.e.GRAVEYARD_OPPONENT,
		"ResolutionContext": context, "eventOwner": context.event_owner, "eventOwnerRole": context.owner_role,
	}, card))
