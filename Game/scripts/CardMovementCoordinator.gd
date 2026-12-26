extends RefCounted
class_name CardMovementCoordinator

const GameEventScript = preload("res://Shared/scripts/Abilities/Events/GameEvent.gd")
const RedirectDamageScript = preload("res://Shared/scripts/Abilities/ReplacementEffects/RedirectDamageReplacement.gd")

var _game_ref: WeakRef
var _game: MatchRuntime:
	get:
		return _game_ref.get_ref() as MatchRuntime
## A model commit can synchronously start another move before it returns.
## Do not publish the assignment until that commit is complete.
class _AssignmentPublication extends RefCounted:
	signal changed
	enum State { COMMITTING, READY, EMITTING, PUBLISHED, ABORTED }
	var state: State = State.COMMITTING
	var card: CardData
	var origin: GameZone.e
	var destination: GameZone.e
	var revision: int
	var data: GameData

var _pending_assignment_publications: Array[_AssignmentPublication] = []

func _init(game: MatchRuntime) -> void:
	_game_ref = weakref(game)

func resolve_move(request: MoveRequest) -> OperationResult:
	if not request or not request.card:
		push_error("execute_move_card: cardData is required")
		return OperationResult.new(OperationResult.Status.FAILED)
	await publish_pending_assignment_transitions(request.context)
	if _game.is_gameplay_cancelled() or (request.context and request.context.is_cancelled()):
		return OperationResult.new(OperationResult.Status.CANCELLED)
	var card: CardData = request.card
	var actual_origin: GameZone.e = _game.game_data.get_card_zone(card)
	if request.origin != GameZone.e.UNKNOWN and request.origin != actual_origin:
		push_warning("Movement rejected: expected origin %s, but card is in %s" % [
			GameZone.get_as_string(request.origin), GameZone.get_as_string(actual_origin)
		])
		return OperationResult.new(OperationResult.Status.FAILED)
	var parameters: Dictionary = {
		"Targets": [card], "OriginZone": actual_origin, "DestinationZone": request.destination,
		"Index": request.index, "Cause": request.cause, "dying_card": card, "from_zone": actual_origin
	}
	if request.combat_column >= 0:
		# MoveCardRule already transports AllowedCombatColumns through replacement
		# processing. A tagged selection preserves the exact player/deployment
		# choice without changing the general effect-placement protocol.
		var selection: Dictionary = {
			"SelectedColumn": request.combat_column, "Card": card,
			"Origin": actual_origin, "Destination": request.destination,
			"Revision": card.zone_revision, "PlayerAssignment": request.player_assignment,
		}
		if request.player_assignment:
			var snapshot: Dictionary = request.player_placement_snapshot
			if snapshot.is_empty():
				snapshot = capture_player_placement(card, request.destination, request.combat_column)
			if snapshot.is_empty():
				return OperationResult.new(OperationResult.Status.FAILED)
			var occupants: Array[Dictionary] = []
			occupants.assign(snapshot["occupants"])
			if not _player_placement_is_current(card, request.destination, request.combat_column,
					snapshot, occupants, request.context):
				return OperationResult.new(OperationResult.Status.FAILED)
			selection["PlacementSnapshot"] = snapshot
			selection["BenchRecords"] = []
		parameters["AllowedCombatColumns"] = selection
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
	await _game.event_resolver.resolve(event, _game, context.lineage if context else [])
	return event.result

func apply_move(card: CardData, destination: GameZone.e, origin: GameZone.e, index: int = -1,
		defer_draw_view: bool = false, allowed_columns: Variant = null,
		placement_owner: GameEventScript.Owner = GameEventScript.Owner.UNASSIGNED,
		compartment_source: CardData = null, context: ResolutionContext = null, combat_return: bool = false,
		combat_end_context: Dictionary = {}) -> bool:
	if not combat_end_context.is_empty() and not CombatResolver.combat_end_is_current(_game, combat_end_context):
		return false
	await publish_pending_assignment_transitions(context)
	if _game.is_gameplay_cancelled() or (context and context.is_cancelled()):
		return false
	if not _validate_move_origin(card, origin, "before placement"):
		return false
	if not _game.game_data.validate_card_destination(card, destination):
		return false

	var combat_column: int = -1
	var selection: Dictionary = {}
	if allowed_columns is Dictionary and allowed_columns.has("SelectedColumn"):
		if allowed_columns.get("Card") == card and allowed_columns.get("Origin") == origin \
				and allowed_columns.get("Destination") == destination:
			selection = allowed_columns
		# A replacement redirected the move; it is no longer this assignment.
		allowed_columns = null
	if not selection.is_empty():
		combat_column = selection["SelectedColumn"]
		if card.zone_revision != selection["Revision"] \
				or (not selection.get("PlayerAssignment", false) \
					and (not _game.game_data.is_combat_column_free(card, destination, combat_column) \
						or not _game.combat.is_elusive_overlap_allowed(card, destination, combat_column))):
			return false
		if selection.get("PlayerAssignment", false):
			return await _apply_player_placement(card, destination, origin, index, selection, context)
	elif _game.game_data.is_combat_position_locked(destination):
		var selected_column: int = await _choose_combat_column(
			card, destination, origin, allowed_columns, placement_owner)
		if selected_column < 0:
			return false
		combat_column = selected_column

	# Placement can suspend, so validate the source again immediately before commit.
	await publish_pending_assignment_transitions(context)
	if _game.is_gameplay_cancelled() or (context and context.is_cancelled()):
		return false
	if not combat_end_context.is_empty() and not CombatResolver.combat_end_is_current(_game, combat_end_context):
		return false
	if not _validate_move_origin(card, origin, "before commit"):
		return false
	if not _game.game_data.validate_card_destination(card, destination):
		return false
	if not selection.is_empty():
		if card.zone_revision != selection["Revision"] \
				or not _game.game_data.is_combat_column_free(card, destination, combat_column) \
				or (not selection.get("PlayerAssignment", false) \
					and not _game.combat.is_elusive_overlap_allowed(card, destination, combat_column)):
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
		await _publish_zone_change(card, origin, destination, committed_revision, combat_return)
		return true
	await _present_and_publish_move(card, destination, origin, index, committed_revision, combat_return)
	await release_compartment_cards(card, released_cards, context)
	return true

func capture_player_placement(card: CardData, destination: GameZone.e, column: int) -> Dictionary:
	var index: int = GameZone.location_index_of(destination)
	if not GameZone.is_player_zone(destination) or not GameZone.is_combat_zone(destination) \
			or column not in _game.combat.get_player_placement_columns(card, index):
		return {}
	var data: GameData = _game.game_data
	var location: CombatLocationData = data.get_combat_location(index)
	var opponents: Dictionary = _player_preview_snapshot(index)
	var row: Dictionary = data.combat_row_columns(destination)
	var occupants: Array[Dictionary] = []
	for other: CardData in row:
		if other != card and column < row[other] + other.get_combat_size() \
				and row[other] < column + card.get_combat_size():
			occupants.append({"card": other, "column": row[other], "width": other.get_combat_size(),
				"revision": other.zone_revision})
	var snapshot: Dictionary = {"data": data, "card": card, "destination": destination, "column": column,
		"origin": card.current_zone, "revision": card.zone_revision,
		"source_column": row.get(card, -1), "width": card.get_combat_size(), "elusive": card.has_keyword("Elusive"),
		"reset_revision": location.reset_revision, "generation": location.combat_generation,
		"opponents": opponents, "occupants": occupants}
	if not _player_placement_is_current(card, destination, column, snapshot, occupants, null):
		return {}
	return snapshot

func is_player_placement_snapshot_current(card: CardData, destination: GameZone.e, column: int,
		snapshot: Dictionary) -> bool:
	if snapshot.is_empty():
		return false
	var occupants: Array[Dictionary] = []
	occupants.assign(snapshot.get("occupants", []))
	return _player_placement_is_current(card, destination, column, snapshot, occupants, null)

func _player_preview_snapshot(index: int) -> Dictionary:
	var result: Dictionary = {}
	var columns: Dictionary = _game.combat.get_opponent_preview_columns(index)
	for opponent: CardData in columns:
		result[opponent] = [columns[opponent], opponent.get_combat_size(),
			opponent.zone_revision, opponent.current_zone, opponent.has_keyword("Elusive")]
	return result

func _player_placement_is_current(card: CardData, destination: GameZone.e, column: int,
		snapshot: Dictionary, remaining: Array[Dictionary], context: ResolutionContext) -> bool:
	var data: GameData = snapshot["data"]
	if not _player_placement_basics_current(card, destination, column, snapshot, context):
		return false
	var index: int = GameZone.location_index_of(destination)
	var opponents: Dictionary = _player_preview_snapshot(index)
	# Preview can synchronously notify observers when the left reserve grows.
	if not _player_placement_basics_current(card, destination, column, snapshot, context) \
			or opponents != snapshot["opponents"]:
		return false
	if not card.has_keyword("Elusive"):
		for opponent: CardData in opponents:
			var opponent_data: Array = opponents[opponent]
			if opponent_data[4] and column < opponent_data[0] + opponent_data[1] \
					and opponent_data[0] < column + card.get_combat_size():
				return false
	var row: Dictionary = data.combat_row_columns(destination)
	if row.get(card, -1) != snapshot["source_column"]:
		return false
	var overlapping: Array[CardData] = []
	for other: CardData in row:
		if other != card and column < row[other] + other.get_combat_size() \
				and row[other] < column + card.get_combat_size():
			overlapping.append(other)
	if overlapping.size() != remaining.size():
		return false
	for entry: Dictionary in remaining:
		var other: CardData = entry["card"]
		if not is_instance_valid(other) or other not in overlapping \
				or other.zone_revision != entry["revision"] or row[other] != entry["column"] \
				or other.get_combat_size() != entry["width"]:
			return false
	return true

func _player_placement_basics_current(card: CardData, destination: GameZone.e, column: int,
		snapshot: Dictionary, context: ResolutionContext) -> bool:
	var data: GameData = snapshot["data"]
	if snapshot.get("card") != card or snapshot.get("destination") != destination \
			or snapshot.get("column", -1) != column or _game.is_gameplay_cancelled() \
			or (context and context.is_cancelled()) or _game.game_data != data:
		return false
	var index: int = GameZone.location_index_of(destination)
	var location: CombatLocationData = data.get_combat_location(index)
	if not is_instance_valid(card) or card.current_zone != snapshot["origin"] \
			or card not in data.get_cards_in_zone(card.current_zone) or card.zone_revision != snapshot["revision"] \
			or not card.playerControlled or not card.hasType(CardData.CardType.CREATURE) \
			or card.get_combat_size() != snapshot["width"] or card.has_keyword("Elusive") != snapshot["elusive"] \
			or location.isCombatStarted \
			or location.isCombatResolved.value or not location.combat_available \
			or location.reset_revision != snapshot["reset_revision"] \
			or location.combat_generation != snapshot["generation"] or data.is_combat_position_locked(destination):
		return false
	return true

func _apply_player_placement(card: CardData, destination: GameZone.e, origin: GameZone.e, index: int,
		selection: Dictionary, context: ResolutionContext) -> bool:
	var snapshot: Dictionary = selection.get("PlacementSnapshot", {})
	if snapshot.is_empty():
		return false
	var column: int = selection["SelectedColumn"]
	var data: GameData = snapshot["data"]
	var remaining: Array[Dictionary] = []
	remaining.assign(snapshot["occupants"])
	if not _player_placement_is_current(card, destination, column, snapshot, remaining, context):
		return false
	var reservation: RefCounted = data.reserve_player_combat_placement(card, destination, column)
	if not reservation:
		return false
	data.materialize_combat_row(destination)
	var camp: GameZone.e = GameZone.camp_zone_for_combat(destination)
	while not remaining.is_empty():
		await publish_pending_assignment_transitions(context)
		if not _player_placement_is_current(card, destination, column, snapshot, remaining, context):
			data.cancel_player_combat_placement(reservation)
			return false
		var victim: CardData = remaining[0]["card"]
		var bench := MoveRequest.new(victim, camp)
		bench.origin = destination
		bench.context = context
		var result: OperationResult = await resolve_move(bench)
		selection["BenchRecords"].append_array(result.events)
		if not result.success or victim not in result.affected_cards or victim.current_zone != camp \
				or victim not in data.get_cards_in_zone(camp):
			selection["BenchFailureStatus"] = result.status if not result.success else OperationResult.Status.FAILED
			data.cancel_player_combat_placement(reservation)
			return false
		remaining.pop_front()
	await publish_pending_assignment_transitions(context)
	if not _player_placement_is_current(card, destination, column, snapshot, remaining, context):
		data.cancel_player_combat_placement(reservation)
		return false
	if origin != destination:
		for ability: StaticAbility in card.static_abilities:
			ability.prepare_zone_lifecycle(_game)
	var publication: _AssignmentPublication
	var committed_revision: int = int(snapshot["revision"]) + (0 if origin == destination else 2)
	if origin != destination:
		publication = _AssignmentPublication.new()
		publication.card = card
		publication.origin = origin
		publication.destination = destination
		publication.revision = committed_revision
		publication.data = data
		_pending_assignment_publications.append(publication)
	if not data.commit_player_combat_placement(reservation, index):
		if publication:
			publication.state = _AssignmentPublication.State.ABORTED
			publication.changed.emit()
			_pending_assignment_publications.erase(publication)
		return false
	selection["PlayerAssignmentCommitted"] = true
	if origin == destination:
		return true
	publication.state = _AssignmentPublication.State.READY
	publication.changed.emit()
	# A synchronous model observer may already have moved the card again.
	# Publish this committed transition without replaying its stale presentation.
	if card.zone_revision != committed_revision or card.current_zone != destination \
			or card not in data.get_cards_in_zone(destination):
		if not _game.is_gameplay_cancelled() and _game.game_data == data:
			synchronize_zone_abilities(card, data.get_card_zone(card))
			await _publish_zone_change(card, origin, destination, committed_revision, false)
		_pending_assignment_publications.erase(publication)
		return true
	await _present_and_publish_move(card, destination, origin, index, committed_revision, false)
	_pending_assignment_publications.erase(publication)
	return true

## Called before later move replacements and immediately before movement commits.
## Waiting during a synchronous model/signal callback lets the outer commit or
## signal delivery finish before the later event can proceed.
func publish_pending_assignment_transitions(context: ResolutionContext = null) -> void:
	while not _game.is_gameplay_cancelled() and (not context or not context.is_cancelled()):
		var next: _AssignmentPublication
		for publication: _AssignmentPublication in _pending_assignment_publications:
			if publication.data == _game.game_data and publication.state not in [
					_AssignmentPublication.State.PUBLISHED, _AssignmentPublication.State.ABORTED]:
				next = publication
				break
		if not next:
			return
		if next.state in [_AssignmentPublication.State.COMMITTING, _AssignmentPublication.State.EMITTING]:
			await next.changed
		else:
			await _publish_zone_change(next.card, next.origin, next.destination, next.revision)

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
			or selected not in _available_placement_columns(card, destination, allowed_columns):
		push_warning("Movement combat placement became invalid while choosing")
		return -1
	return int(selected)

func _available_placement_columns(card: CardData, destination: GameZone.e,
		allowed_columns: Variant) -> Array[int]:
	var columns: Array[int] = _game.game_data.get_available_combat_columns(card, destination)
	var old_end: int = columns.back() if not columns.is_empty() else -1
	columns = columns.filter(func(column: int) -> bool:
		return _game.combat.is_elusive_overlap_allowed(card, destination, column))
	# If the old right edge is blocked solely by Elusive, effects can still
	# append after the opposing row instead of losing their movement entirely.
	if columns.is_empty() and old_end >= 0:
		var opposite: GameZone.e = GameZone.combat_zone_for(
			GameZone.location_index_of(destination), not GameZone.is_player_zone(destination))
		var opponents: Dictionary = _game.game_data.combat_row_columns(opposite)
		var end: int = old_end
		for other: CardData in opponents:
			end = maxi(end, opponents[other] + other.get_combat_size())
		for column: int in range(old_end + 1, end + 1):
			if _game.game_data.is_combat_column_free(card, destination, column) \
					and _game.combat.is_elusive_overlap_allowed(card, destination, column):
				columns.append(column)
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
		index: int, revision: int, combat_return: bool) -> void:
	if (origin == GameZone.e.DECK_PLAYER and destination == GameZone.e.HAND_PLAYER) or \
			(origin == GameZone.e.DECK_COMMANDER and destination == GameZone.e.HAND_COMMANDER):
		await _game.presentation.move_card(card, origin, destination, index)
	elif GameZone.is_combat_zone(destination):
		await _enter_combat(card, destination, index, origin, revision, combat_return)
	elif GameZone.is_battlefield_zone(destination):
		await _enter_camp(card, destination, origin, revision, combat_return)
	elif destination in [GameZone.e.GRAVEYARD_PLAYER, GameZone.e.GRAVEYARD_OPPONENT]:
		await _enter_graveyard(card, destination, origin, revision, combat_return)
	else:
		await _move_generic(card, destination, origin, revision, combat_return)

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

func _publish_zone_change(card: CardData, origin: GameZone.e, destination: GameZone.e, revision: int,
		combat_return: bool = false) -> void:
	if origin == destination:
		return
	# Combat-end returns are rule actions whose triggers join the post-combat stack.
	if _is_same_location_retreat(origin, destination) and not combat_return:
		return
	var assignment: _AssignmentPublication
	for publication: _AssignmentPublication in _pending_assignment_publications:
		if publication.card == card and publication.origin == origin and publication.destination == destination \
				and publication.revision == revision:
			if publication.state == _AssignmentPublication.State.PUBLISHED:
				return
			assignment = publication
			assignment.state = _AssignmentPublication.State.EMITTING
			break
	_synchronize_transition_abilities(card, origin, destination)
	_game.trigger_queue.begin_batch()
	var previous_revision: int = _game.zone_event_revision
	_game.zone_event_revision = revision
	_game.card_changed_zones.emit(card, origin, destination)
	_game.zone_event_revision = previous_revision
	synchronize_zone_abilities(card, _game.game_data.get_card_zone(card))
	if assignment:
		assignment.state = _AssignmentPublication.State.PUBLISHED
		assignment.changed.emit()
	await _game.resolution.resolve_immediate(_game.interactions.cancellation_scope())
	_game.trigger_queue.end_batch()

func publish_created_card(card: CardData) -> void:
	await _publish_zone_change(card, GameZone.e.UNKNOWN, _game.game_data.get_card_zone(card), card.zone_revision)

func _is_same_location_retreat(origin: GameZone.e, destination: GameZone.e) -> bool:
	return GameZone.is_combat_zone(origin) and GameZone.is_camp_zone(destination) \
		and GameZone.location_index_of(origin) == GameZone.location_index_of(destination)

func _enter_camp(card: CardData, destination: GameZone.e, origin: GameZone.e, revision: int, combat_return: bool) -> void:
	var entering_play: bool = not GameZone.is_in_play(origin)
	await _game.presentation.move_card(card, origin, destination, -1)
	if _game.is_gameplay_cancelled():
		return
	synchronize_zone_abilities(card, _game.game_data.get_card_zone(card))
	await _publish_zone_change(card, origin, destination, revision, combat_return)
	if not entering_play:
		return
	await _game.emit_game_event(TriggeredAbility.GameEventType.CARD_ENTERED_PLAY, card)
	if _game.is_gameplay_cancelled():
		return
	_apply_continuous_abilities(card)

func _enter_graveyard(card: CardData, destination: GameZone.e, origin: GameZone.e, revision: int, combat_return: bool) -> void:
	await _game.presentation.move_card(card, origin, destination, -1)
	if _game.is_gameplay_cancelled():
		return
	if GameZone.is_in_play(origin):
		synchronize_zone_abilities(card, origin)
		await _game.emit_game_event(TriggeredAbility.GameEventType.CARD_DIED, card)
	if GameZone.is_in_play(origin):
		_remove_continuous_abilities(card, false)
	synchronize_zone_abilities(card, destination)
	await _publish_zone_change(card, origin, destination, revision, combat_return)
	# Publishing can resolve effects that move this card again. Its newer view
	# belongs to that transition, not to this graveyard cleanup.
	if card.zone_revision == revision and card.current_zone == destination:
		_game.presentation.destroy_card(card)

func _enter_combat(card: CardData, destination: GameZone.e, index: int, origin: GameZone.e, revision: int, combat_return: bool) -> void:
	var entering_play: bool = not GameZone.is_in_play(origin)
	await _game.presentation.move_card(card, origin, destination, index)
	if _game.is_gameplay_cancelled():
		return
	synchronize_zone_abilities(card, _game.game_data.get_card_zone(card))
	await _publish_zone_change(card, origin, destination, revision, combat_return)
	if entering_play:
		await _game.emit_game_event(TriggeredAbility.GameEventType.CARD_ENTERED_PLAY, card)
		if _game.is_gameplay_cancelled():
			return
		_apply_continuous_abilities(card)

func _move_generic(card: CardData, destination: GameZone.e, origin: GameZone.e, revision: int, combat_return: bool) -> void:
	await _game.presentation.move_card(card, origin, destination, -1)
	if _game.is_gameplay_cancelled():
		return
	if GameZone.is_in_play(origin):
		_remove_continuous_abilities(card, false)
	synchronize_zone_abilities(card, _game.game_data.get_card_zone(card))
	await _publish_zone_change(card, origin, destination, revision, combat_return)
