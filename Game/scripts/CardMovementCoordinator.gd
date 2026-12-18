extends RefCounted
class_name CardMovementCoordinator

const GameEventScript = preload("res://Shared/scripts/Abilities/Events/GameEvent.gd")
const RedirectDamageScript = preload("res://Shared/scripts/Abilities/ReplacementEffects/RedirectDamageReplacement.gd")

var _game_ref: WeakRef
var _game: MatchRuntime:
	get:
		return _game_ref.get_ref() as MatchRuntime

func _init(game: MatchRuntime) -> void:
	_game_ref = weakref(game)

func resolve_move(card: CardData, destination: GameZone.e, origin: GameZone.e = GameZone.e.UNKNOWN, index: int = -1, cause: String = "Move", source: CardData = null, context: ResolutionContext = null, capture_sacrifice: bool = false) -> OperationResult:
	if not card:
		push_error("execute_move_card: cardData is required")
		return OperationResult.new(OperationResult.Status.FAILED)
	var actual_origin: GameZone.e = _game.game_data.get_card_zone(card)
	if origin != GameZone.e.UNKNOWN and origin != actual_origin:
		push_warning("Movement rejected: expected origin %s, but card is in %s" % [
			GameZone.get_as_string(origin), GameZone.get_as_string(actual_origin)
		])
		return OperationResult.new(OperationResult.Status.FAILED)
	var parameters: Dictionary = {
		"Targets": [card], "OriginZone": actual_origin, "DestinationZone": destination,
		"Index": index, "Cause": cause, "dying_card": card, "from_zone": actual_origin
	}
	if capture_sacrifice:
		parameters["CaptureSacrifice"] = true
	if context:
		parameters["ResolutionContext"] = context
		parameters["eventOwner"] = context.event_owner
		parameters["eventOwnerRole"] = context.owner_role
	var event := GameEventScript.new(EffectType.Type.MOVE_CARD, parameters, source)
	await _game.event_resolver.resolve(event, _game, context.lineage if context else [])
	return event.result

func apply_move(card: CardData, destination: GameZone.e, origin: GameZone.e, index: int = -1,
		defer_draw_view: bool = false, allowed_columns: Variant = null,
		placement_owner: GameEventScript.Owner = GameEventScript.Owner.UNASSIGNED,
		compartment_source: CardData = null, context: ResolutionContext = null) -> bool:
	if not _validate_move_origin(card, origin, "before placement"):
		return false
	if not _game.game_data.validate_card_destination(card, destination):
		return false

	var combat_column: int = -1
	if _game.game_data.is_combat_position_locked(destination):
		var selected_column: int = await _choose_combat_column(
			card, destination, origin, allowed_columns, placement_owner)
		if selected_column < 0:
			return false
		combat_column = selected_column

	# Placement can suspend, so validate the source again immediately before commit.
	if not _validate_move_origin(card, origin, "before commit"):
		return false
	if not _game.game_data.validate_card_destination(card, destination):
		return false
	for ability: StaticAbility in card.static_abilities:
		ability.prepare_zone_lifecycle(_game)
	if _game.game_data.move_card(card, destination, index, combat_column, defer_draw_view,
			compartment_source) < 0:
		push_error("apply_card_movement: could not move " + card.cardName)
		return false
	var committed_revision: int = card.zone_revision
	var released_cards: Array[Dictionary] = []
	if GameZone.is_in_play(origin) and not GameZone.is_in_play(destination):
		_expire_damage_redirections(card)
		released_cards = _game.game_data.take_compartment_cards(card)
		_game.game_data.clear_tracked_exiles(card)
	if defer_draw_view:
		synchronize_zone_abilities(card, _game.game_data.get_card_zone(card))
		await _publish_zone_change(card, origin, destination, committed_revision)
		return true
	await _present_and_publish_move(card, destination, origin, index, committed_revision)
	await release_compartment_cards(card, released_cards, context)
	return true

func _choose_combat_column(card: CardData, destination: GameZone.e, origin: GameZone.e,
		allowed_columns: Variant,
		placement_owner: GameEventScript.Owner) -> int:
	var columns: Array[int] = _available_placement_columns(card, destination, allowed_columns)
	if columns.is_empty():
		push_warning("Movement has no legal combat placement")
		return -1

	var revision: int = card.zone_revision
	var cancellation: InteractionCoordinator.CancellationScope = _game.interactions.cancellation_scope()
	var player_chooses: bool = card.playerControlled
	if placement_owner != GameEventScript.Owner.UNASSIGNED:
		player_chooses = placement_owner == GameEventScript.Owner.PLAYER
	var selected: Variant = await _game.choose_combat_column(card, destination, columns, player_chooses)
	if cancellation.is_cancelled() or selected == null or selected == -1:
		return -1
	if not _validate_move_origin(card, origin, "after placement"):
		return -1
	if revision != card.zone_revision:
		push_warning("Movement source changed while choosing combat placement")
		return -1
	if not selected is int or selected not in columns \
			or selected not in _game.game_data.get_available_combat_columns(card, destination):
		push_warning("Movement combat placement became invalid while choosing")
		return -1
	return int(selected)

func _available_placement_columns(card: CardData, destination: GameZone.e,
		allowed_columns: Variant) -> Array[int]:
	var columns: Array[int] = _game.game_data.get_available_combat_columns(card, destination)
	if allowed_columns == null:
		return columns
	if not allowed_columns is Array:
		push_error("Movement AllowedCombatColumns must be an array of column integers")
		return []
	for column: Variant in allowed_columns:
		if not column is int:
			push_error("Movement AllowedCombatColumns must contain only integers")
			return []
	return columns.filter(func(column: int) -> bool: return column in allowed_columns)

func _validate_move_origin(card: CardData, expected_origin: GameZone.e, phase: String) -> bool:
	var actual_origin: GameZone.e = _game.game_data.get_card_zone(card)
	if actual_origin != expected_origin:
		push_warning("Movement rejected %s: expected origin %s, found %s" % [
			phase, GameZone.get_as_string(expected_origin),
			GameZone.get_as_string(actual_origin)
		])
		return false
	return true

func _present_and_publish_move(card: CardData, destination: GameZone.e, origin: GameZone.e,
		index: int, revision: int) -> void:
	if (origin == GameZone.e.DECK_PLAYER and destination == GameZone.e.HAND_PLAYER) or \
			(origin == GameZone.e.DECK_COMMANDER and destination == GameZone.e.HAND_COMMANDER):
		await _game.presentation.move_card(card, origin, destination, index)
	elif GameZone.is_combat_zone(destination):
		await _enter_combat(card, destination, index, origin, revision)
	elif GameZone.is_battlefield_zone(destination):
		await _enter_camp(card, destination, origin, revision)
	elif destination in [GameZone.e.GRAVEYARD_PLAYER, GameZone.e.GRAVEYARD_OPPONENT]:
		await _enter_graveyard(card, destination, origin, revision)
	else:
		await _move_generic(card, destination, origin, revision)

func release_compartment_cards(source: CardData, cards: Array[Dictionary],
		context: ResolutionContext = null) -> void:
	var cleanup_context: ResolutionContext = context.snapshot() if context else null
	if cleanup_context:
		cleanup_context.lineage.clear()
	for entry: Dictionary in cards:
		if _game.is_gameplay_cancelled():
			return
		var card: CardData = entry["card"]
		var origin: GameZone.e = _game.game_data.get_card_zone(card)
		if card.zone_revision != entry["revision"] or origin != entry["zone"] or origin not in [
				GameZone.e.GRAVEYARD_PLAYER, GameZone.e.GRAVEYARD_OPPONENT]:
			continue
		var exile: GameZone.e = GameZone.e.EXILE_PLAYER if origin == GameZone.e.GRAVEYARD_PLAYER \
			else GameZone.e.EXILE_OPPONENT
		var result: OperationResult = await resolve_move(card, exile, origin, -1,
			"CompartmentCleanup", source, cleanup_context)
		if result.status == OperationResult.Status.FAILED:
			push_warning("Compartment cleanup failed for " + card.cardName)

func unregister_abilities(card: CardData) -> void:
	_expire_damage_redirections(card)
	for ability: TriggeredAbility in card.triggered_abilities:
		ability.unregister_from_game(_game)
	for ability: ActivatedAbility in card.activated_abilities:
		ability.unregister_from_game(_game)
	_remove_continuous_abilities(card)
	for ability: StaticAbility in card.static_abilities:
		ability.forget_zone_lifecycle()
	card.unsubscribe_from_game_signals(_game)

func _expire_damage_redirections(card: CardData) -> void:
	for replacement: ReplacementEffect in _game.replacements._replacement_effects.duplicate():
		if is_instance_of(replacement, RedirectDamageScript) and (replacement.source_card_data == card or replacement.protected_card.get_ref() == card):
			replacement.expire()

func _apply_continuous_abilities(card: CardData) -> void:
	for ability: StaticAbility in card.static_abilities:
		ability.apply_to_game(_game)
	for ability: ReplacementAbility in card.replacement_abilities:
		ability.apply_to_game(_game)

func _remove_continuous_abilities(card: CardData, include_base_stats: bool = true) -> void:
	# Base-stat abilities disconnect on the committed transition. A delayed
	# presentation must not disconnect one that has since re-entered play.
	for ability: StaticAbility in card.static_abilities:
		if include_base_stats or ability.effect_type != EffectType.Type.SET_BASE_STATS:
			ability.remove_from_game(_game)
	for ability: ReplacementAbility in card.replacement_abilities:
		ability.remove_from_game(_game)

func synchronize_zone_abilities(card: CardData, zone: GameZone.e) -> void:
	for ability: TriggeredAbility in card.triggered_abilities:
		var trigger_zones: Variant = ability.trigger_conditions.get(
			TriggeredAbility.TriggerCondition.TRIGGER_ZONES, [])
		var active_in_zone: bool = not trigger_zones is Array or trigger_zones.is_empty() \
			or zone in trigger_zones
		if active_in_zone:
			ability.register_to_game(_game)
		else:
			ability.unregister_from_game(_game)
	for ability: ActivatedAbility in card.activated_abilities:
		if GameZone.is_in_play(zone):
			ability.register_to_game(_game)
		else:
			ability.unregister_from_game(_game)

func _synchronize_transition_abilities(card: CardData, origin: GameZone.e,
		destination: GameZone.e) -> void:
	for ability: TriggeredAbility in card.triggered_abilities:
		var trigger_zones: Variant = ability.trigger_conditions.get(
			TriggeredAbility.TriggerCondition.TRIGGER_ZONES, [])
		var active_during_transition: bool = not trigger_zones is Array \
			or trigger_zones.is_empty() or origin in trigger_zones or destination in trigger_zones
		if active_during_transition:
			ability.register_to_game(_game)
		else:
			ability.unregister_from_game(_game)

func _publish_zone_change(card: CardData, origin: GameZone.e, destination: GameZone.e, revision: int) -> void:
	if origin == destination or _is_same_location_retreat(origin, destination):
		return
	_synchronize_transition_abilities(card, origin, destination)
	_game.trigger_queue.begin_batch()
	var previous_revision: int = _game.zone_event_revision
	_game.zone_event_revision = revision
	_game.card_changed_zones.emit(card, origin, destination)
	_game.zone_event_revision = previous_revision
	synchronize_zone_abilities(card, _game.game_data.get_card_zone(card))
	await _game.resolution.resolve_immediate(_game.interactions.cancellation_scope())
	_game.trigger_queue.end_batch()

func publish_created_card(card: CardData) -> void:
	await _publish_zone_change(card, GameZone.e.UNKNOWN, _game.game_data.get_card_zone(card), card.zone_revision)

func _is_same_location_retreat(origin: GameZone.e, destination: GameZone.e) -> bool:
	return GameZone.is_combat_zone(origin) and GameZone.is_camp_zone(destination) \
		and GameZone.location_index_of(origin) == GameZone.location_index_of(destination)

func _enter_camp(card: CardData, destination: GameZone.e, origin: GameZone.e, revision: int) -> void:
	var entering_play: bool = not GameZone.is_in_play(origin)
	await _game.presentation.move_card(card, origin, destination, -1)
	if _game.is_gameplay_cancelled():
		return
	synchronize_zone_abilities(card, _game.game_data.get_card_zone(card))
	await _publish_zone_change(card, origin, destination, revision)
	if not entering_play:
		return
	await _game.emit_game_event(TriggeredAbility.GameEventType.CARD_ENTERED_PLAY, card)
	if _game.is_gameplay_cancelled():
		return
	_apply_continuous_abilities(card)

func _enter_graveyard(card: CardData, destination: GameZone.e, origin: GameZone.e, revision: int) -> void:
	await _game.presentation.move_card(card, origin, destination, -1)
	if _game.is_gameplay_cancelled():
		return
	if GameZone.is_in_play(origin):
		synchronize_zone_abilities(card, origin)
		await _game.emit_game_event(TriggeredAbility.GameEventType.CARD_DIED, card)
	if GameZone.is_in_play(origin):
		_remove_continuous_abilities(card, false)
	synchronize_zone_abilities(card, destination)
	await _publish_zone_change(card, origin, destination, revision)
	_game.presentation.destroy_card(card)

func _enter_combat(card: CardData, destination: GameZone.e, index: int, origin: GameZone.e, revision: int) -> void:
	var entering_play: bool = not GameZone.is_in_play(origin)
	await _game.presentation.move_card(card, origin, destination, index)
	if _game.is_gameplay_cancelled():
		return
	synchronize_zone_abilities(card, _game.game_data.get_card_zone(card))
	await _publish_zone_change(card, origin, destination, revision)
	if entering_play:
		await _game.emit_game_event(TriggeredAbility.GameEventType.CARD_ENTERED_PLAY, card)
		if _game.is_gameplay_cancelled():
			return
		_apply_continuous_abilities(card)

func _move_generic(card: CardData, destination: GameZone.e, origin: GameZone.e, revision: int) -> void:
	await _game.presentation.move_card(card, origin, destination, -1)
	if _game.is_gameplay_cancelled():
		return
	if GameZone.is_in_play(origin):
		_remove_continuous_abilities(card, false)
	synchronize_zone_abilities(card, _game.game_data.get_card_zone(card))
	await _publish_zone_change(card, origin, destination, revision)
