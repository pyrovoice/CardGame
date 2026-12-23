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
## Holds capture advancement until the first post-combat stack has drained.
var post_combat_stack_pending: bool = false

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
		var unprepared: ResolvableQueue.QueuedResolvable = trigger_queue.next_unprepared()
		if unprepared:
			if not await _game.abilities.prepare_queued_targets(unprepared, _game):
				trigger_queue.discard_resolvable(unprepared)
			continue
		var queued: ResolvableQueue.QueuedResolvable = trigger_queue.next_immediate()
		if not queued:
			break
		await _execute_queued_ability(queued)
	_resolving_immediate = false

func _execute_queued_ability(queued: ResolvableQueue.QueuedResolvable) -> void:
	var previous: Dictionary = _game.combat.ending_context()
	_game.combat.restore_ending_context(queued.event_context.get("CombatEndingContext", {}))
	if queued.ability is LingeringEffect:
		await queued.ability.resolve_queued(_game, queued.event_context)
	else:
		await _game.abilities.executeAbilityEffect(
			queued.source_card_data, queued.ability, _game, queued.event_context)
	_game.combat.restore_ending_context(previous)

func _drain_queue(cancellation: InteractionCoordinator.CancellationScope) -> void:
	while not cancellation.is_cancelled():
		await _game.presentation.flush_resolved_events()
		if cancellation.is_cancelled():
			return
		# Do not interleave state checks or queued triggers with a capture wave.
		if not post_combat_stack_pending and state_defer_depth == 0 and _game.outcomes.has_advanceable_captures():
			await _game.outcomes.advance_capture()
			continue
		if not post_combat_stack_pending and _game.outcomes.capture_step_active and _game.outcomes.has_pending_captures():
			return
		await _settle_state_checks()
		if cancellation.is_cancelled():
			return
		await _game.presentation.flush_resolved_events()
		if cancellation.is_cancelled():
			return
		# State checks can enqueue an explicit capture.
		if not post_combat_stack_pending and state_defer_depth == 0 and _game.outcomes.has_advanceable_captures():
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
				if queued.ability is LingeringEffect and queued.ability.cancel_on_presentation_failure:
					cancellation.cancelled = true
				_game.presentation.finish_trigger_presentation(queued.source_card_data, false)
				return
			var previous_ending: Dictionary = _game.combat.ending_context()
			var effect_resolved: bool = true
			_game.combat.restore_ending_context(queued.event_context.get("CombatEndingContext", {}))
			if queued.ability is Dictionary and queued.ability.get("type") == "InstructionContinuation":
				await EffectFactory.execute_effect(
					queued.ability["effect_type"], queued.event_context,
					queued.source_card_data, _game)
			elif queued.ability is LingeringEffect:
				var result: OperationResult = await queued.ability.resolve_queued(_game, queued.event_context)
				effect_resolved = result.success
				if result.status == OperationResult.Status.CANCELLED:
					cancellation.cancelled = true
			else:
				print("  ⚡ Resolving: ", queued.source_card_data.cardName, " - ", queued.ability.get_description())
				await _execute_queued_ability(queued)
			_game.combat.restore_ending_context(previous_ending)
			_game.presentation.finish_trigger_presentation(queued.source_card_data,
				effect_resolved and not cancellation.is_cancelled() and not _game.is_gameplay_cancelled())
			continue
		if not countdown_sacrifices.is_empty():
			var sacrifice: GameEventScript = countdown_sacrifices.pop_front()
			if GameZone.is_in_play(_game.game_data.get_card_zone(sacrifice.source)):
				sacrifice.parameters["OriginZone"] = _game.game_data.get_card_zone(sacrifice.source)
				var context: ResolutionContext = ResolutionContext.from_parameters(sacrifice.parameters)
				await event_resolver.resolve(sacrifice, _game, context.lineage)
			continue
		if post_combat_stack_pending:
			post_combat_stack_pending = false
			continue
		return

func _present_queued_trigger(queued: ResolvableQueue.QueuedResolvable,
		cancellation: InteractionCoordinator.CancellationScope) -> bool:
	var text: Variant = null
	var ticket: TriggeredAbility.PresentationTicket
	var origin: Variant = null
	if queued.ability is LingeringEffect:
		var lingering: LingeringEffect = queued.ability
		if not lingering.can_resolve(_game) or not lingering.is_player_facing():
			return true
		ticket = queued.event_context.get("TriggerPresentationTicket")
		if ticket and ticket.acknowledged:
			return true
		if not lingering.description.is_empty():
			text = lingering.description
		origin = queued.event_context.get("PresentationOrigin")
	elif queued.ability is TriggeredAbility:
		var ability: TriggeredAbility = queued.ability
		if not ability.is_player_facing():
			return true
		ticket = queued.event_context.get("TriggerPresentationTicket")
		if ticket and ticket.acknowledged:
			return true
		if not ability.description.is_empty():
			text = ability.description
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
	var presented: bool = await present_trigger_card(queued.source_card_data, cancellation, text, origin)
	if presented and ticket:
		ticket.acknowledged = true
	return presented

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
