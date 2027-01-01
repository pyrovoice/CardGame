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

class PendingPresentation extends RefCounted:
	var members: Array[ResolvableQueue.QueuedResolvable] = []
	var announced: bool = false
	var presenting: bool = false
	var scope: InteractionCoordinator.CancellationScope

var _pending_presentations: Dictionary = {}

func _init(game: MatchRuntime) -> void:
	_game_ref = weakref(game)
	trigger_queue.resolvable_collected.connect(_on_resolvable_collected)
	trigger_queue.resolvable_added.connect(_on_resolvable_added)
	trigger_queue.resolvable_discarded.connect(_on_resolvable_discarded)
	trigger_queue.cleared.connect(_on_queue_cleared)
	game.interactions.changed.connect(_on_interaction_changed)

func shutdown() -> void:
	trigger_queue.clear()
	if _game.interactions.changed.is_connected(_on_interaction_changed):
		_game.interactions.changed.disconnect(_on_interaction_changed)
	trigger_queue.resolvable_collected.disconnect(_on_resolvable_collected)
	trigger_queue.resolvable_added.disconnect(_on_resolvable_added)
	trigger_queue.resolvable_discarded.disconnect(_on_resolvable_discarded)
	trigger_queue.cleared.disconnect(_on_queue_cleared)

## This descriptor is shared by enqueue and resolution. Dynamic resolution
## validity is checked separately, without changing the queued game effect.
func _trigger_descriptor(queued: ResolvableQueue.QueuedResolvable) -> Dictionary:
	var text: Variant = null
	var origin: Variant = null
	if queued.ability is LingeringEffect:
		var lingering: LingeringEffect = queued.ability
		if not lingering.is_player_facing():
			return {}
		if not lingering.description.is_empty():
			text = lingering.description
		origin = queued.event_context.get("PresentationOrigin")
	elif queued.ability is TriggeredAbility:
		var ability: TriggeredAbility = queued.ability
		if not ability.is_player_facing():
			return {}
		if not ability.description.is_empty():
			text = ability.description
	elif queued.ability is Dictionary and queued.ability.get("type") == "InstructionContinuation":
		if not queued.source_card_data or not TriggeredAbility.effect_is_player_facing(
				queued.ability["effect_type"], queued.event_context):
			return {}
	else:
		return {}
	return {"text": text, "origin": origin}

func _on_resolvable_collected(queued: ResolvableQueue.QueuedResolvable) -> void:
	var descriptor: Dictionary = _trigger_descriptor(queued)
	if not descriptor.is_empty():
		queued.presentation_snapshot = _game.presentation.capture_trigger_presentation(
			queued.source_card_data, descriptor["text"], descriptor["origin"])

func _on_resolvable_added(queued: ResolvableQueue.QueuedResolvable) -> void:
	var descriptor: Dictionary = _trigger_descriptor(queued)
	if descriptor.is_empty():
		return
	var ticket: TriggeredAbility.PresentationTicket = queued.event_context.get("TriggerPresentationTicket")
	var identity: RefCounted = ticket if ticket else RefCounted.new()
	queued.presentation_identity = identity
	var pending: PendingPresentation = _pending_presentations.get(identity)
	if not pending:
		pending = PendingPresentation.new()
		pending.scope = _game.interactions.cancellation_scope()
		_pending_presentations[identity] = pending
	pending.members.append(queued)
	if not pending.announced and not (ticket and ticket.acknowledged) \
			and not pending.scope.is_cancelled():
		pending.announced = true
		_game.presentation.queue_trigger_presentation(identity,
			queued.presentation_snapshot.get("source", queued.source_card_data),
			descriptor["text"], queued.presentation_snapshot.get("origin", descriptor["origin"]))
	elif pending.announced and not pending.presenting:
		_game.presentation.reorder_queued_trigger(identity)

func _on_resolvable_discarded(queued: ResolvableQueue.QueuedResolvable) -> void:
	_forget_presentation_member(queued)
	var pending: PendingPresentation = _pending_presentations.get(queued.presentation_identity) \
		if queued.presentation_identity else null
	if pending and pending.announced:
		_sync_pending_presentation_order()

func _sync_pending_presentation_order() -> void:
	# A discarded grouped member may have been newer than another trigger,
	# while the group's remaining member is older than it.
	for queued: ResolvableQueue.QueuedResolvable in trigger_queue.get_all_resolvables():
		var identity: RefCounted = queued.presentation_identity
		var pending: PendingPresentation = _pending_presentations.get(identity) if identity else null
		if pending and pending.announced and not pending.presenting:
			_game.presentation.reorder_queued_trigger(identity)

func _forget_presentation_member(queued: ResolvableQueue.QueuedResolvable) -> void:
	var identity: RefCounted = queued.presentation_identity
	if not identity:
		return
	var pending: PendingPresentation = _pending_presentations.get(identity)
	if not pending:
		return # Queue clear can run while a popped effect is resolving.
	pending.members.erase(queued)
	if pending.members.is_empty():
		if pending.announced:
			_game.presentation.discard_trigger_presentation(identity)
		_pending_presentations.erase(identity)

func _on_queue_cleared() -> void:
	_pending_presentations.clear()
	_game.presentation.clear_trigger_presentations()

func _on_interaction_changed() -> void:
	for identity: RefCounted in _pending_presentations.keys():
		var pending: PendingPresentation = _pending_presentations.get(identity)
		if pending and pending.announced and pending.scope.is_cancelled():
			pending.announced = false
			_game.presentation.discard_trigger_presentation(identity)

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
	for zone: GameZone.e in GameZone.e.values():
		if GameZone.is_hand_zone(zone):
			state.append(_game.game_data.get_cards_in_zone(zone))
	for slot: ExtraDeckSlot in _game.game_data.get_extra_deck_slots():
		state.append([slot, slot.refresh_remaining])
	return state

func _settle_state_checks() -> void:
	if not state_checks_pending or state_defer_depth > 0 or is_checking_state:
		return
	is_checking_state = true
	state_checks_pending = false
	var attempted_legendary_returns: Dictionary = {}
	while true:
		var before: Array = _state_snapshot()
		await _game._apply_state_based_actions(attempted_legendary_returns)
		if _game.is_gameplay_cancelled() or before == _state_snapshot():
			break
	is_checking_state = false
	if not _game.is_gameplay_cancelled():
		_game.presentation.refresh_combat_strength_totals()

func settle_combat_state_checks() -> void:
	while not _game.is_gameplay_cancelled() and state_defer_depth == 0 \
			and _game.outcomes.has_advanceable_captures():
		await _game.outcomes.advance_capture()
	if not _game.is_gameplay_cancelled():
		await _settle_state_checks()

func resolve_queue() -> void:
	var cancellation: InteractionCoordinator.CancellationScope = _game.interactions.cancellation_scope()
	if cancellation.is_cancelled():
		_on_interaction_changed()
		_game.outcomes.cancel_pending_captures()
		return
	if _resolving_immediate:
		return
	await resolve_immediate(cancellation)
	if cancellation.is_cancelled():
		_on_interaction_changed()
		_game.outcomes.cancel_pending_captures()
		return
	if trigger_queue.is_collecting() or effect_depth > 0 or event_batch_depth > 0 \
			or is_checking_state or is_resolving_triggers:
		return
	# Acquire authority before the first presentation await, not after it.
	is_resolving_triggers = true
	await _drain_queue(cancellation)
	if cancellation.is_cancelled():
		_on_interaction_changed()
		_game.outcomes.cancel_pending_captures()
	is_resolving_triggers = false
	if not cancellation.is_cancelled():
		await _game.outcomes.flush_post_combat_captures()

func resolve_immediate(cancellation: InteractionCoordinator.CancellationScope) -> void:
	if _resolving_immediate:
		return
	_resolving_immediate = true
	while not cancellation.is_cancelled():
		var unprepared: ResolvableQueue.QueuedResolvable = trigger_queue.next_unprepared_immediate()
		if unprepared:
			if not await _game.abilities.prepare_queued_targets(unprepared, _game):
				trigger_queue.discard_resolvable(unprepared)
			continue
		var queued: ResolvableQueue.QueuedResolvable = trigger_queue.next_immediate()
		if not queued:
			break
		await _execute_queued_ability(queued)
	_resolving_immediate = false

func _prepare_waiting_triggers(cancellation: InteractionCoordinator.CancellationScope) -> void:
	while not cancellation.is_cancelled():
		await resolve_immediate(cancellation)
		if state_checks_pending and state_defer_depth == 0:
			return
		var unprepared: ResolvableQueue.QueuedResolvable = trigger_queue.next_unprepared_pending()
		if not unprepared:
			return
		if not await _game.abilities.prepare_queued_targets(unprepared, _game):
			trigger_queue.discard_resolvable(unprepared)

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
		if state_checks_pending and state_defer_depth == 0:
			continue
		await _prepare_waiting_triggers(cancellation)
		if state_checks_pending and state_defer_depth == 0:
			continue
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
				_on_interaction_changed()
				_finish_queued_presentation(queued, false)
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
			_finish_queued_presentation(queued,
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
	var identity: RefCounted = queued.presentation_identity
	if not identity:
		return true
	var pending: PendingPresentation = _pending_presentations.get(identity)
	if not pending:
		push_error("ResolutionCoordinator: missing queued trigger presentation record")
		return false
	if not pending.announced:
		return true
	var ticket: TriggeredAbility.PresentationTicket = queued.event_context.get("TriggerPresentationTicket")
	if ticket and ticket.acknowledged:
		_game.presentation.discard_trigger_presentation(identity)
		pending.announced = false
		return true
	if queued.ability is LingeringEffect and not queued.ability.can_resolve(_game):
		return true
	var context: ResolutionContext = queued.event_context.get("ResolutionContext")
	if queued.ability is Dictionary and context and context.is_cancelled():
		return true
	var descriptor: Dictionary = _trigger_descriptor(queued)
	if descriptor.is_empty():
		return true
	var presented: bool = true
	if cancellation.is_cancelled():
		presented = false
	elif _game.presentation.should_present_triggers():
		pending.presenting = true
		var result: Variant = await _game.interactions.run(InteractionCoordinator.Kind.TRIGGER,
			_present_queued.bind(identity, queued.source_card_data, descriptor["text"],
				cancellation, descriptor["origin"]), queued.source_card_data, _game.interactions.current())
		presented = result == true and not cancellation.is_cancelled()
	else:
		pending.announced = false
		_game.presentation.discard_trigger_presentation(identity)
	if presented and ticket:
		ticket.acknowledged = true
	return presented

func _present_queued(session: InteractionCoordinator.Session, identity: RefCounted,
		source: CardData, text: Variant, cancellation: InteractionCoordinator.CancellationScope,
		origin: Variant) -> bool:
	session.cancellation_target = cancellation
	return await _game.presentation.present_queued_trigger(session, identity, source, text, origin)

func _finish_queued_presentation(queued: ResolvableQueue.QueuedResolvable, resolved: bool) -> void:
	var identity: RefCounted = queued.presentation_identity
	var pending: PendingPresentation = _pending_presentations.get(identity) if identity else null
	var was_presenting: bool = pending != null and pending.presenting
	if pending and pending.presenting:
		pending.presenting = false
		if pending.announced:
			pending.announced = false
			_game.presentation.finish_queued_trigger(identity, queued.source_card_data, resolved)
	_forget_presentation_member(queued)
	pending = _pending_presentations.get(identity) if identity else null
	if not was_presenting and pending and pending.announced:
		_sync_pending_presentation_order()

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
