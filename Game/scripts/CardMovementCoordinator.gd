extends RefCounted
class_name CardMovementCoordinator

const GameEventScript = preload("res://Shared/scripts/Abilities/Events/GameEvent.gd")
const RedirectDamageScript = preload("res://Shared/scripts/Abilities/ReplacementEffects/RedirectDamageReplacement.gd")

var _game_ref: WeakRef
var _game: MatchRuntime:
	get:
		return _game_ref.get_ref() as MatchRuntime
var _cast_move_authorizations: Dictionary[RefCounted, CardData] = {}

func _init(game: MatchRuntime) -> void:
	_game_ref = weakref(game)

func resolve_move(request: MoveRequest) -> OperationResult:
	return await _resolve_move(request, false)

## Only the casting lifecycle uses this entry point. The permit is scoped to
## this one resolved operation and cannot be supplied by an effect's parameters.
func _resolve_cast_move(request: MoveRequest) -> OperationResult:
	return await _resolve_move(request, true)

func is_authorized_cast_move(authorization: RefCounted, card: CardData) -> bool:
	return authorization != null and _cast_move_authorizations.get(authorization) == card \
		and _game.interactions.casting_card_data() == card

func _resolve_move(request: MoveRequest, cast_move: bool) -> OperationResult:
	if not request or not request.card:
		push_error("execute_move_card: cardData is required")
		return OperationResult.new(OperationResult.Status.FAILED)
	if _game.is_gameplay_cancelled() or (request.context and request.context.is_cancelled()):
		return OperationResult.new(OperationResult.Status.CANCELLED)
	var card: CardData = request.card
	var actual_origin: GameZone.e = _game.game_data.get_card_zone(card)
	var logical_origin: GameZone.e = request.origin if GameZone.is_camp_zone(request.origin) \
		or GameZone.is_combat_zone(request.origin) else GameZone.e.UNKNOWN
	var origin_matches: bool = card in _game.game_data.get_cards_in_zone(logical_origin) \
		if logical_origin != GameZone.e.UNKNOWN else request.origin == actual_origin
	if request.origin != GameZone.e.UNKNOWN and not origin_matches:
		push_warning("Movement rejected: expected origin %s, but card is in %s" % [
			GameZone.get_as_string(request.origin), GameZone.get_as_string(actual_origin)
		])
		return OperationResult.new(OperationResult.Status.FAILED)
	var parameters: Dictionary = {
		"Targets": [card], "OriginZone": actual_origin, "DestinationZone": request.destination,
		"Index": request.index, "Cause": request.cause, "dying_card": card, "from_zone": actual_origin
	}
	if logical_origin != GameZone.e.UNKNOWN:
		parameters["LogicalOriginZone"] = logical_origin
		parameters["OriginParticipationRevision"] = _game.game_data.get_participation_revision(card)
	if request.capture_sacrifice:
		parameters["CaptureSacrifice"] = true
	if request.combat_return:
		parameters["CombatReturn"] = true
	if not request.combat_end_context.is_empty():
		parameters["CombatEndContext"] = request.combat_end_context
	var context: ResolutionContext = request.context
	if context:
		parameters["ResolutionContext"] = context
		parameters["eventOwner"] = context.event_owner
		parameters["eventOwnerRole"] = context.owner_role
	var event := GameEventScript.new(EffectType.Type.MOVE_CARD, parameters, request.source)
	var authorization: RefCounted
	if cast_move and actual_origin == GameZone.e.EXTRA_DECK_PLAYER \
			and _game.interactions.casting_card_data() == card:
		authorization = RefCounted.new()
		_cast_move_authorizations[authorization] = card
		event._cast_move_authorization = authorization
	await _game.event_resolver.resolve(event, _game, context.lineage if context else [])
	if authorization:
		_cast_move_authorizations.erase(authorization)
	return event.result

func apply_move(card: CardData, destination: GameZone.e, origin: GameZone.e, index: int = -1,
		defer_draw_view: bool = false, allowed_columns: Variant = null,
		placement_owner: GameEventScript.Owner = GameEventScript.Owner.UNASSIGNED,
		compartment_source: CardData = null, context: ResolutionContext = null, combat_return: bool = false,
		combat_end_context: Dictionary = {}, logical_origin: Dictionary = {}) -> bool:
	if not combat_end_context.is_empty() and not CombatResolver.combat_end_is_current(_game, combat_end_context):
		return false
	if _game.is_gameplay_cancelled() or (context and context.is_cancelled()):
		return false
	if not _validate_move_origin(card, origin, "before placement"):
		return false
	if not _logical_origin_is_current(card, logical_origin):
		return false
	if not _game.game_data.validate_card_destination(card, destination):
		return false

	var combat_column: int = -1
	var virtual_combat: bool = GameZone.is_combat_zone(destination)
	var virtual_camp: bool = GameZone.is_camp_zone(destination)
	var physical_destination: GameZone.e = destination
	if virtual_combat or virtual_camp:
		physical_destination = GameZone.battlefield_zone_for(
			GameZone.location_index_of(destination), GameZone.is_player_zone(destination))
	if virtual_camp and origin == physical_destination:
		return _game.game_data.get_combat_column(card) < 0 or _game.game_data.remove_combatant(card)
	var location: CombatLocationData
	var location_generation: int = -1
	var location_reset: int = -1
	var initial_controller: bool = card.playerControlled
	if virtual_combat:
		location = _game.game_data.get_combat_location(GameZone.location_index_of(destination))
		if not location or not location.isCombatStarted or location.isCombatResolved.value:
			return false
		location_generation = location.combat_generation
		location_reset = location.reset_revision
	if virtual_combat:
		var selected_column: int = await _choose_combat_column(
			card, destination, origin, allowed_columns, placement_owner)
		if selected_column < 0:
			return false
		combat_column = selected_column

	# Placement can suspend, so validate the source again immediately before commit.
	if _game.is_gameplay_cancelled() or (context and context.is_cancelled()):
		return false
	if not combat_end_context.is_empty() and not CombatResolver.combat_end_is_current(_game, combat_end_context):
		return false
	if not _validate_move_origin(card, origin, "before commit"):
		return false
	if not _logical_origin_is_current(card, logical_origin):
		return false
	if not _game.game_data.validate_card_destination(card, destination):
		return false
	if virtual_combat and (not location.isCombatStarted or location.isCombatResolved.value \
			or location.combat_generation != location_generation or location.reset_revision != location_reset \
			or card.playerControlled != initial_controller \
			or combat_column not in _available_placement_columns(card, destination, allowed_columns)):
		return false
	if virtual_combat and origin == physical_destination:
		return _game.game_data.set_combatant_column(card, combat_column)
	if origin == physical_destination and origin in [GameZone.e.EXILE_PLAYER, GameZone.e.EXILE_OPPONENT]:
		if _game.game_data.move_card(card, physical_destination, index) < 0:
			return false
		_game.game_data.untrack_exiled_card(card)
		return true
	for ability: StaticAbility in card.static_abilities:
		ability.prepare_zone_lifecycle(_game)
	var entry_effects: Array[TemporaryEffect] = []
	if context and context.paid_card == card and not GameZone.is_in_play(origin) \
			and GameZone.is_in_play(physical_destination):
		var paid_x: int = context.paid_cost.x if context.paid_cost else 0
		var sacrifices: int = context.paid_cost.sacrifices.size() if context.paid_cost else 0
		var power: int = (paid_x * card.power_x_coefficient if card.power_is_x else 0) \
			+ sacrifices * card.power_sacrifice_coefficient
		var toughness: int = (paid_x * card.toughness_x_coefficient if card.toughness_is_x else 0) \
			+ sacrifices * card.toughness_sacrifice_coefficient
		if power != 0:
			entry_effects.append(TemporaryEffect.create_power_boost_effect(
				power, TemporaryEffect.Duration.PERMANENT, card))
		if toughness != 0:
			entry_effects.append(TemporaryEffect.create_toughness_boost_effect(
				toughness, TemporaryEffect.Duration.PERMANENT, card))
	if _game.game_data.move_card(card, physical_destination, index, combat_column, defer_draw_view,
			compartment_source, entry_effects) < 0:
		push_error("apply_card_movement: could not move " + card.cardName)
		return false
	var committed_revision: int = card.zone_revision
	var released_cards: Array[Dictionary] = []
	if GameZone.is_in_play(origin) and not GameZone.is_in_play(physical_destination):
		_expire_damage_redirections(card)
		released_cards = _game.game_data.take_compartment_cards(card)
		_game.game_data.clear_tracked_exiles(card)
	if defer_draw_view:
		synchronize_zone_abilities(card, _game.game_data.get_card_zone(card))
		await _publish_zone_change(card, origin, physical_destination, committed_revision, combat_return, context)
		return true
	await _present_and_publish_move(card, physical_destination, origin, index, committed_revision,
		combat_return, context)
	await release_compartment_cards(card, released_cards, context)
	return true

func _logical_origin_is_current(card: CardData, logical_origin: Dictionary) -> bool:
	if logical_origin.is_empty():
		return true
	var zone: GameZone.e = logical_origin.get("zone", GameZone.e.UNKNOWN)
	return (GameZone.is_camp_zone(zone) or GameZone.is_combat_zone(zone)) \
		and card in _game.game_data.get_cards_in_zone(zone) \
		and _game.game_data.get_participation_revision(card) == logical_origin.get("revision", -1)

func _choose_combat_column(card: CardData, destination: GameZone.e, origin: GameZone.e,
		allowed_columns: Variant,
		placement_owner: GameEventScript.Owner) -> int:
	var columns: Array[int] = _available_placement_columns(card, destination, allowed_columns)
	if columns.is_empty():
		push_warning("Movement has no legal combat placement")
		return -1

	var revision: int = card.zone_revision
	var cancellation: InteractionCoordinator.CancellationScope = _game.interactions.cancellation_scope()
	var player_chooses: bool = GameZone.is_player_zone(destination)
	var selected: Variant = await _game.choose_combat_column(card, destination, columns, player_chooses)
	if cancellation.is_cancelled() or selected == null or selected == -1:
		return -1
	if not _validate_move_origin(card, origin, "after placement"):
		return -1
	if revision != card.zone_revision:
		push_warning("Movement source changed while choosing combat placement")
		return -1
	if not selected is int or selected not in columns \
			or selected not in _available_placement_columns(card, destination, allowed_columns):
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
		index: int, revision: int, combat_return: bool, entry_context: ResolutionContext = null) -> void:
	if (origin == GameZone.e.DECK_PLAYER and destination == GameZone.e.HAND_PLAYER) or \
			(origin == GameZone.e.DECK_COMMANDER and destination == GameZone.e.HAND_COMMANDER):
		await _game.presentation.move_card(card, origin, destination, index)
	elif GameZone.is_combat_zone(destination):
		await _enter_combat(card, destination, index, origin, revision, combat_return, entry_context)
	elif GameZone.is_battlefield_zone(destination):
		await _enter_camp(card, destination, origin, revision, combat_return, entry_context)
	elif destination in [GameZone.e.GRAVEYARD_PLAYER, GameZone.e.GRAVEYARD_OPPONENT]:
		await _enter_graveyard(card, destination, origin, revision, combat_return, entry_context)
	else:
		await _move_generic(card, destination, origin, revision, combat_return, entry_context)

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
		var request := MoveRequest.new(card, exile)
		request.origin = origin
		request.cause = "CompartmentCleanup"
		request.source = source
		request.context = cleanup_context
		var result: OperationResult = await resolve_move(request)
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
		var active_in_zone: bool = _zone_may_register_trigger(zone, trigger_zones)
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
		var active_during_transition: bool = _zone_may_register_trigger(origin, trigger_zones) \
			or _zone_may_register_trigger(destination, trigger_zones)
		if active_during_transition:
			ability.register_to_game(_game)
		else:
			ability.unregister_from_game(_game)

func _zone_may_register_trigger(zone: GameZone.e, trigger_zones: Variant) -> bool:
	if not trigger_zones is Array or trigger_zones.is_empty() or zone in trigger_zones:
		return true
	for selector: Variant in trigger_zones:
		if selector is int and (GameZone.is_camp_zone(selector) or GameZone.is_combat_zone(selector)) \
				and zone == GameZone.battlefield_zone_for(
					GameZone.location_index_of(selector), GameZone.is_player_zone(selector)):
			return true
	return false

func _publish_zone_change(card: CardData, origin: GameZone.e, destination: GameZone.e, revision: int,
		combat_return: bool = false, event_context: ResolutionContext = null) -> void:
	if origin == destination:
		return
	# Combat-end returns are rule actions whose triggers join the post-combat stack.
	if _is_same_location_retreat(origin, destination) and not combat_return:
		return
	_synchronize_transition_abilities(card, origin, destination)
	_game.trigger_queue.begin_batch()
	var previous_revision: int = _game.zone_event_revision
	var previous_context: ResolutionContext = _game.event_resolution_context
	_game.zone_event_revision = revision
	_game.event_resolution_context = event_context
	_game.card_changed_zones.emit(card, origin, destination)
	_game.zone_event_revision = previous_revision
	_game.event_resolution_context = previous_context
	synchronize_zone_abilities(card, _game.game_data.get_card_zone(card))
	await _game.resolution.resolve_immediate(_game.interactions.cancellation_scope())
	_game.trigger_queue.end_batch()

func publish_created_card(card: CardData) -> void:
	await _publish_zone_change(card, GameZone.e.UNKNOWN, _game.game_data.get_card_zone(card), card.zone_revision)

func _is_same_location_retreat(origin: GameZone.e, destination: GameZone.e) -> bool:
	return GameZone.is_combat_zone(origin) and GameZone.is_camp_zone(destination) \
		and GameZone.location_index_of(origin) == GameZone.location_index_of(destination)

func _enter_camp(card: CardData, destination: GameZone.e, origin: GameZone.e, revision: int,
		combat_return: bool, entry_context: ResolutionContext = null) -> void:
	var entering_play: bool = not GameZone.is_in_play(origin)
	await _game.presentation.move_card(card, origin, destination, -1)
	if _game.is_gameplay_cancelled():
		return
	synchronize_zone_abilities(card, _game.game_data.get_card_zone(card))
	await _publish_zone_change(card, origin, destination, revision, combat_return, entry_context)
	if not entering_play:
		return
	await _game.emit_game_event(TriggeredAbility.GameEventType.CARD_ENTERED_PLAY, card,
		{"ResolutionContext": entry_context} if entry_context else {})
	if _game.is_gameplay_cancelled():
		return
	_apply_continuous_abilities(card)

func _enter_graveyard(card: CardData, destination: GameZone.e, origin: GameZone.e, revision: int,
		combat_return: bool, context: ResolutionContext = null) -> void:
	await _game.presentation.move_card(card, origin, destination, -1)
	if _game.is_gameplay_cancelled():
		return
	if GameZone.is_in_play(origin):
		synchronize_zone_abilities(card, origin)
		await _game.emit_game_event(TriggeredAbility.GameEventType.CARD_DIED, card,
			{"ResolutionContext": context} if context else {})
	if GameZone.is_in_play(origin):
		_remove_continuous_abilities(card, false)
	synchronize_zone_abilities(card, destination)
	await _publish_zone_change(card, origin, destination, revision, combat_return, context)
	# Publishing can resolve effects that move this card again. Its newer view
	# belongs to that transition, not to this graveyard cleanup.
	if card.zone_revision == revision and card.current_zone == destination:
		_game.presentation.destroy_card(card)

func _enter_combat(card: CardData, destination: GameZone.e, index: int, origin: GameZone.e, revision: int,
		combat_return: bool, entry_context: ResolutionContext = null) -> void:
	var entering_play: bool = not GameZone.is_in_play(origin)
	await _game.presentation.move_card(card, origin, destination, index)
	if _game.is_gameplay_cancelled():
		return
	synchronize_zone_abilities(card, _game.game_data.get_card_zone(card))
	await _publish_zone_change(card, origin, destination, revision, combat_return, entry_context)
	if entering_play:
		await _game.emit_game_event(TriggeredAbility.GameEventType.CARD_ENTERED_PLAY, card,
			{"ResolutionContext": entry_context} if entry_context else {})
		if _game.is_gameplay_cancelled():
			return
		_apply_continuous_abilities(card)

func _move_generic(card: CardData, destination: GameZone.e, origin: GameZone.e, revision: int,
		combat_return: bool, context: ResolutionContext = null) -> void:
	await _game.presentation.move_card(card, origin, destination, -1)
	if _game.is_gameplay_cancelled():
		return
	if GameZone.is_in_play(origin):
		_remove_continuous_abilities(card, false)
	synchronize_zone_abilities(card, _game.game_data.get_card_zone(card))
	await _publish_zone_change(card, origin, destination, revision, combat_return, context)
