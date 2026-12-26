extends RefCounted
class_name CombatController

var _game_ref: WeakRef
var _game: MatchRuntime:
	get:
		return _game_ref.get_ref() as MatchRuntime
var _resolving_locations: Dictionary = {}
var _combat_depth: int = 0

func is_resolving_combat() -> bool:
	return _combat_depth > 0

var _resolver: CombatResolver
var _ending_context: Dictionary = {}

func did_fight(card: CardData) -> bool:
	return card in _ending_context.get("participants", [])

func ending_context() -> Dictionary:
	return _ending_context.duplicate(true)

func restore_ending_context(context: Dictionary) -> void:
	_ending_context = context.duplicate(true)

func _init(game: MatchRuntime) -> void:
	_game_ref = weakref(game)
	_resolver = CombatResolver.new(game)

## Enable one future declaration. Reward charges stack independently of availability.
func refresh_combat(location_index: int, refresh_reward: bool) -> bool:
	if not _game or _game.is_gameplay_cancelled() or _game.finished \
			or location_index < 0 or location_index >= _game.game_data.combatLocationDatas.size():
		return false
	var location: CombatLocationData = _game.game_data.get_combat_location(location_index)
	location.combat_available = true
	if refresh_reward:
		location.combat_reward_charges += 1
	if not location.isCombatStarted and not _resolving_locations.has(location_index):
		location.isCombatResolved.value = false
	return true

func resolve_all() -> void:
	var lock: PlayerControlLock.Lock = _game.playerControlLock.addLock()
	var cancellation: InteractionCoordinator.CancellationScope = _game.interactions.cancellation_scope()
	for index: int in range(_game.game_data.combatLocationDatas.size()):
		if cancellation.is_cancelled() or _game.is_gameplay_cancelled() or _game.finished:
			break
		await resolve_encounter(GameZone.combat_zone_for(index, true))
	_game.playerControlLock.removeLock(lock)

func resolve_unresolved() -> void:
	var lock: PlayerControlLock.Lock = _game.playerControlLock.addLock()
	var cancellation: InteractionCoordinator.CancellationScope = _game.interactions.cancellation_scope()
	for index: int in range(_game.game_data.combatLocationDatas.size()):
		if cancellation.is_cancelled() or _game.is_gameplay_cancelled() or _game.finished:
			break
		if not _game.game_data.get_combat_location(index).isCombatResolved.value:
			await resolve_combat(GameZone.combat_zone_for(index, true))
	_game.playerControlLock.removeLock(lock)

func declare_attackers(zone: GameZone.e) -> bool:
	var cancellation: InteractionCoordinator.CancellationScope = _game.interactions.cancellation_scope()
	var lock: PlayerControlLock.Lock = _game.playerControlLock.addLock()
	var declared: bool = await _declare_attackers(zone)
	var index: int = GameZone.location_index_of(zone)
	if declared and not cancellation.is_cancelled() and not _game.is_gameplay_cancelled() and index >= 0:
		await _game.resolveStateBasedAction()
		if not cancellation.is_cancelled() and not _game.is_gameplay_cancelled():
			var has_fighters: bool = false
			for player_side: bool in [true, false]:
				for card: CardData in _game.game_data.get_cards_in_zone(GameZone.combat_zone_for(index, player_side)):
					if card.hasType(CardData.CardType.CREATURE):
						has_fighters = true
			if not has_fighters:
				await resolve_combat(zone)
	_game.playerControlLock.removeLock(lock)
	return declared and not cancellation.is_cancelled() and not _game.is_gameplay_cancelled()

func has_active_combat() -> bool:
	for location: CombatLocationData in _game.game_data.combatLocationDatas:
		if location.isCombatStarted:
			return true
	return false

func prepare_end_turn() -> bool:
	var cancellation: InteractionCoordinator.CancellationScope = _game.interactions.cancellation_scope()
	if cancellation.is_cancelled() or _game.finished or has_active_combat():
		return false
	for index: int in range(_game.game_data.combatLocationDatas.size()):
		if cancellation.is_cancelled() or _game.is_gameplay_cancelled() or _game.finished:
			return false
		var location: CombatLocationData = _game.game_data.get_combat_location(index)
		if location.isCombatResolved.value:
			continue
		var player_zone: GameZone.e = GameZone.combat_zone_for(index, true)
		var generation: int = location.combat_generation
		var reset_revision: int = location.reset_revision
		if not await declare_attackers(player_zone):
			return false
		if cancellation.is_cancelled() or _game.is_gameplay_cancelled() or _game.finished:
			return false
		if location.isCombatResolved.value:
			continue
		# An empty fight may have completed and refreshed during declaration.
		# Do not implicitly consume its newly available future fight here.
		if not location.isCombatStarted and location.combat_generation != generation \
				and location.reset_revision == reset_revision:
			continue
		for card: CardData in _game.game_data.get_cards_in_zone(player_zone):
			if card.hasType(CardData.CardType.CREATURE):
				return false
		await resolve_combat(player_zone)
	return not cancellation.is_cancelled() and not _game.is_gameplay_cancelled() and not _game.finished

## Ordered camp fighters eligible to deploy now. Call again after any awaited move.
func get_opponent_combat_formation(index: int) -> Array[CardData]:
	var fighters: Array[CardData] = []
	for card: CardData in _opponent_lineup(index):
		if card.current_zone == GameZone.camp_zone_for(index, false):
			fighters.append(card)
	return fighters

## Includes deployed fighters and the camp preview, in their eventual column order.
func get_opponent_preview_columns(index: int) -> Dictionary:
	var offset: int = _ensure_left_reserve(index)
	return _lineup_columns(_selected_opponent_lineup(index), offset)

## Reserve nonnegative space to the left of the opposing row. Growing it moves
## both rows as a unit before combat, preserving previously assigned matchups.
func _ensure_left_reserve(index: int) -> int:
	var data: GameData = _game.game_data
	if index < 0 or index >= data.combatLocationDatas.size():
		return 0
	var current: int = data._combat_left_reserve.get(index, 0)
	var location: CombatLocationData = data.get_combat_location(index)
	if location.isCombatStarted or location.isCombatResolved.value:
		return current
	var needed: int = 0
	for zone: GameZone.e in [GameZone.camp_zone_for(index, true), GameZone.combat_zone_for(index, true)]:
		for card: CardData in data.get_cards_in_zone(zone):
			if card.hasType(CardData.CardType.CREATURE) and _is_elusive(card):
				needed += card.get_combat_size()
	if needed > current:
		var player_zone: GameZone.e = GameZone.combat_zone_for(index, true)
		data.materialize_combat_row(player_zone)
		for card: CardData in data.get_cards_in_zone(player_zone):
			data._combat_columns[card] += needed - current
		data._combat_left_reserve[index] = needed
		data.combat_positions_changed.emit(player_zone)
		data.combat_positions_changed.emit(GameZone.combat_zone_for(index, false))
		return needed
	return current

func _opponent_lineup(index: int) -> Array[CardData]:
	var result: Array[CardData] = []
	if index < 0 or index >= _game.game_data.combatLocationDatas.size():
		return result
	var data: GameData = _game.game_data
	var eligible: Array[CardData] = []
	for zone: GameZone.e in [GameZone.combat_zone_for(index, false), GameZone.camp_zone_for(index, false)]:
		for card: CardData in data.get_cards_in_zone(zone):
			if card.hasType(CardData.CardType.CREATURE):
				eligible.append(card)
	var manual: Dictionary = data._opponent_formation_order.get(index, {})
	if not manual.is_empty() and manual.get("reset_revision", -1) != data.get_combat_location(index).reset_revision:
		data._opponent_formation_order.erase(index)
		manual = {}
	var previous: Array = manual.get("cards", [])
	var ordered: Array[CardData] = []
	for card: CardData in previous:
		if card in eligible and card not in ordered:
			ordered.append(card)
	for card: CardData in eligible:
		if card not in ordered:
			ordered.append(card)
	for elusive: bool in [true, false]:
		for card: CardData in ordered:
			if _is_elusive(card) == elusive:
				result.append(card)
	return result

## Merge the overridable camp selection with already-deployed fighters. Preserve
## the selection's order within each Elusive category and the model's mixed
## camp/deployed slots; the base selection itself only calls _opponent_lineup.
func _selected_opponent_lineup(index: int) -> Array[CardData]:
	var result: Array[CardData] = []
	if index < 0 or index >= _game.game_data.combatLocationDatas.size():
		return result
	var selected: Array[CardData] = get_opponent_combat_formation(index)
	var lineup: Array[CardData] = _opponent_lineup(index)
	var camp: GameZone.e = GameZone.camp_zone_for(index, false)
	for elusive: bool in [true, false]:
		var camp_fighters: Array[CardData] = []
		for card: CardData in selected:
			if card in lineup and card.current_zone == camp \
					and _is_elusive(card) == elusive and card not in camp_fighters:
				camp_fighters.append(card)
		var camp_index: int = 0
		for card: CardData in lineup:
			if _is_elusive(card) != elusive:
				continue
			if card.current_zone == camp:
				if card in camp_fighters:
					result.append(camp_fighters[camp_index])
					camp_index += 1
			else:
				result.append(card)
	return result

func reorder_opponent_formation(card: CardData, target: CardData) -> bool:
	if not is_instance_valid(card) or not is_instance_valid(target) or card == target:
		return false
	var index: int = GameZone.location_index_of(card.current_zone)
	if index < 0 or index >= _game.game_data.combatLocationDatas.size():
		return false
	var location: CombatLocationData = _game.game_data.get_combat_location(index)
	if location.isCombatStarted or location.isCombatResolved.value or _resolving_locations.has(index):
		return false
	var offset: int = _ensure_left_reserve(index)
	if location.isCombatStarted or location.isCombatResolved.value or _resolving_locations.has(index):
		return false
	var lineup: Array[CardData] = _selected_opponent_lineup(index)
	if card not in lineup or target not in lineup:
		return false
	var target_index: int = lineup.find(target)
	lineup.erase(card)
	lineup.insert(target_index, card)
	var seen_regular: bool = false
	for fighter: CardData in lineup:
		if _is_elusive(fighter):
			if seen_regular:
				return false
		else:
			seen_regular = true
	var columns: Dictionary = _lineup_columns(lineup, offset)
	if not _player_elusive_overlaps_legal(
			_game.game_data.combat_row_columns(GameZone.combat_zone_for(index, true)), columns):
		return false
	_game.game_data._opponent_formation_order[index] = {
		"cards": lineup.duplicate(), "reset_revision": location.reset_revision,
	}
	_game.game_data.combat_positions_changed.emit(GameZone.combat_zone_for(index, false))
	return true

func _lineup_columns(lineup: Array[CardData], offset: int = 0) -> Dictionary:
	var columns: Dictionary = {}
	var cursor: int = offset
	for card: CardData in lineup:
		columns[card] = cursor
		cursor += card.get_combat_size()
	return columns

func _overlaps(first: CardData, first_column: int, second: CardData, second_column: int) -> bool:
	return first_column < second_column + second.get_combat_size() \
		and second_column < first_column + first.get_combat_size()

func _is_elusive(card: CardData) -> bool:
	return card.has_keyword("Elusive")

## Effects may still move fighters in combat, but cannot create a prohibited block.
func is_elusive_overlap_allowed(card: CardData, zone: GameZone.e, column: int) -> bool:
	if not GameZone.is_combat_zone(zone):
		return true
	var player_side: bool = GameZone.is_player_zone(zone)
	if player_side == _is_elusive(card):
		return true
	var opposite: GameZone.e = GameZone.combat_zone_for(GameZone.location_index_of(zone), not player_side)
	var columns: Dictionary = _game.game_data.combat_row_columns(opposite)
	for other: CardData in columns:
		if _is_elusive(other) == player_side \
				and _overlaps(card, column, other, columns[other]):
			return false
	return true

func _assignment_legal(card: CardData, column: int, player_columns: Dictionary,
		opponent_columns: Dictionary) -> bool:
	var elusive: bool = _is_elusive(card)
	var blocks: bool = false
	for opponent: CardData in opponent_columns:
		if _overlaps(card, column, opponent, opponent_columns[opponent]):
			if not elusive and _is_elusive(opponent):
				return false
			blocks = true
	if blocks:
		return true
	for opponent: CardData in opponent_columns:
		if _is_elusive(opponent) != elusive:
			continue
		var blocked: bool = false
		for player: CardData in player_columns:
			if player != card and _overlaps(player, player_columns[player], opponent, opponent_columns[opponent]):
				blocked = true
				break
		if not blocked:
			return false
	return true

func _existing_player_assignments_legal(index: int, opponent_columns: Dictionary) -> bool:
	var player_columns: Dictionary = _game.game_data.combat_row_columns(GameZone.combat_zone_for(index, true))
	return _player_row_legal(player_columns, opponent_columns)

func _player_elusive_overlaps_legal(player_columns: Dictionary, opponent_columns: Dictionary) -> bool:
	for player: CardData in player_columns:
		if not _placement_elusive_overlap_legal(player, player_columns[player], opponent_columns):
			return false
	return true

func _placement_elusive_overlap_legal(card: CardData, column: int, opponent_columns: Dictionary) -> bool:
	if _is_elusive(card):
		return true
	for opponent: CardData in opponent_columns:
		if _is_elusive(opponent) and _overlaps(card, column, opponent, opponent_columns[opponent]):
			return false
	return true

func _player_row_legal(player_columns: Dictionary, opponent_columns: Dictionary) -> bool:
	for player: CardData in player_columns:
		if not _assignment_legal(player, player_columns[player], player_columns, opponent_columns):
			return false
	return true

func can_retreat_player_assignment(card: CardData, index: int) -> bool:
	if index < 0 or index >= _game.game_data.combatLocationDatas.size():
		return false
	var players: Dictionary = _game.game_data.combat_row_columns(GameZone.combat_zone_for(index, true))
	return players.has(card)

## Placement may temporarily leave direct attackers invalid; declaration checks
## the complete formation after the player has finished arranging it.
func get_player_placement_columns(card: CardData, index: int) -> Array[int]:
	var result: Array[int] = []
	if not is_instance_valid(card) or index < 0 or index >= _game.game_data.combatLocationDatas.size():
		return result
	var data: GameData = _game.game_data
	var location: CombatLocationData = data.get_combat_location(index)
	var zone: GameZone.e = GameZone.combat_zone_for(index, true)
	var camp: GameZone.e = GameZone.camp_zone_for(index, true)
	if location.isCombatStarted or location.isCombatResolved.value or not location.combat_available \
			or _resolving_locations.has(index) or data.is_combat_position_locked(zone) \
			or not card.playerControlled or not card.hasType(CardData.CardType.CREATURE) \
			or card.current_zone not in [camp, zone] or card not in data.get_cards_in_zone(card.current_zone):
		return result
	var opponents: Dictionary = get_opponent_preview_columns(index)
	if _game.game_data != data or location.isCombatStarted or location.isCombatResolved.value \
			or not location.combat_available or _resolving_locations.has(index) \
			or data.is_combat_position_locked(zone) or card.current_zone not in [camp, zone] \
			or card not in data.get_cards_in_zone(card.current_zone) \
			or not card.playerControlled or not card.hasType(CardData.CardType.CREATURE):
		return result
	var players: Dictionary = data.combat_row_columns(zone)
	var end: int = 0
	for fighter: CardData in players:
		end = maxi(end, players[fighter] + fighter.get_combat_size())
	for fighter: CardData in opponents:
		end = maxi(end, opponents[fighter] + fighter.get_combat_size())
	for column: int in range(end + 1):
		if _placement_elusive_overlap_legal(card, column, opponents):
			result.append(column)
	return result

func is_player_placement_unopposed(card: CardData, index: int, column: int) -> bool:
	if not is_instance_valid(card) or column < 0 or index < 0 \
			or index >= _game.game_data.combatLocationDatas.size():
		return false
	var columns: Dictionary = get_opponent_preview_columns(index)
	for opponent: CardData in columns:
		if _overlaps(card, column, opponent, columns[opponent]):
			return false
	return true

func is_player_formation_valid(index: int) -> bool:
	if index < 0 or index >= _game.game_data.combatLocationDatas.size():
		return false
	return _existing_player_assignments_legal(index, get_opponent_preview_columns(index))

## All non-overlapping starts through the first free direct-attack position.
func get_player_assignment_columns(card: CardData, index: int) -> Array[int]:
	var result: Array[int] = []
	if not is_instance_valid(card) or index < 0 or index >= _game.game_data.combatLocationDatas.size():
		return result
	var data: GameData = _game.game_data
	var location: CombatLocationData = data.get_combat_location(index)
	if location.isCombatStarted or location.isCombatResolved.value or not location.combat_available \
			or _resolving_locations.has(index) or not card.playerControlled \
			or not card.hasType(CardData.CardType.CREATURE) \
			or card.current_zone != GameZone.camp_zone_for(index, true) \
			or card not in data.get_cards_in_zone(card.current_zone):
		return result
	var zone: GameZone.e = GameZone.combat_zone_for(index, true)
	var opponents: Dictionary = get_opponent_preview_columns(index)
	if location.isCombatStarted or location.isCombatResolved.value or not location.combat_available \
			or _resolving_locations.has(index) or card.current_zone != GameZone.camp_zone_for(index, true) \
			or card not in data.get_cards_in_zone(card.current_zone):
		return result
	var players: Dictionary = data.combat_row_columns(zone)
	var end: int = 0
	for fighter: CardData in players:
		end = maxi(end, players[fighter] + fighter.get_combat_size())
	for fighter: CardData in opponents:
		end = maxi(end, opponents[fighter] + fighter.get_combat_size())
	for column: int in range(end + 1):
		if data.is_combat_column_free(card, zone, column) \
				and _assignment_legal(card, column, players, opponents):
			var proposed: Dictionary = players.duplicate()
			proposed[card] = column
			if _player_row_legal(proposed, opponents):
				result.append(column)
	return result

func _declare_attackers(zone: GameZone.e) -> bool:
	if _game.is_gameplay_cancelled():
		return false
	var index: int = GameZone.location_index_of(zone)
	if index < 0 or index >= _game.game_data.combatLocationDatas.size() or not GameZone.is_combat_zone(zone):
		push_error("CombatController: attacker declaration requires a combat location")
		return false
	var data: GameData = _game.game_data
	var location: CombatLocationData = data.get_combat_location(index)
	if location.isCombatStarted or location.isCombatResolved.value or not location.combat_available \
			or _resolving_locations.has(index):
		return false
	var offset: int = _ensure_left_reserve(index)
	if location.isCombatStarted or location.isCombatResolved.value or not location.combat_available \
			or _resolving_locations.has(index):
		return false
	var lineup: Array[CardData] = _selected_opponent_lineup(index)
	var preview_columns: Dictionary = _lineup_columns(lineup, offset)
	if not _existing_player_assignments_legal(index, preview_columns):
		return false
	var opponent_zone: GameZone.e = GameZone.combat_zone_for(index, false)
	for fighter: CardData in data.get_cards_in_zone(opponent_zone):
		if preview_columns.has(fighter):
			data._combat_columns[fighter] = preview_columns[fighter]
	data.reserve_combat_deployment_columns(index, preview_columns)
	location.combat_available = false
	location.isCombatStarted = true
	var generation: int = location.combat_generation
	var reset_revision: int = location.reset_revision
	_game.presentation.combat_location_started(index)
	_game.game_data.lock_combat_positions(index)
	var camp: GameZone.e = GameZone.camp_zone_for(index, false)
	var combat: GameZone.e = GameZone.combat_zone_for(index, false)
	_game.presentation.begin_movement_batch()
	var deployment_failed: bool = false
	var intentionally_undeployed: Dictionary = {}
	for card: CardData in lineup:
		if _game.is_gameplay_cancelled() or _game.game_data != data or location.reset_revision != reset_revision \
				or location.combat_generation != generation:
			break
		if card.current_zone != camp:
			continue
		# Earlier moves can change the controller's eligibility decision.
		if card not in get_opponent_combat_formation(index):
			continue
		var request := MoveRequest.new(card, combat)
		request.origin = camp
		request.combat_column = preview_columns[card]
		var result: OperationResult = await _game.movement.resolve_move(request)
		if _game.is_gameplay_cancelled() or _game.game_data != data or location.reset_revision != reset_revision \
				or location.combat_generation != generation:
			break
		if result.status == OperationResult.Status.CANCELLED \
				or (result.was_replaced and result.status == OperationResult.Status.FAILED):
			deployment_failed = true
			break
		if result.status in [OperationResult.Status.PREVENTED, OperationResult.Status.REPLACED] \
				or (result.was_replaced and result.status == OperationResult.Status.DECLINED):
			intentionally_undeployed[card] = card.zone_revision
			continue
		if card.current_zone == camp and card in get_opponent_combat_formation(index):
			deployment_failed = true
			break
	await _game.presentation.finish_movement_batch()
	if not deployment_failed and not _game.is_gameplay_cancelled() and _game.game_data == data \
			and location.reset_revision == reset_revision and location.combat_generation == generation:
		var still_eligible: Array[CardData] = get_opponent_combat_formation(index)
		for card: CardData in lineup:
			if card.current_zone == camp and card in still_eligible \
					and (not intentionally_undeployed.has(card) \
						or intentionally_undeployed[card] != card.zone_revision):
				deployment_failed = true
				break
	if deployment_failed and not _game.is_gameplay_cancelled() and _game.game_data == data \
			and location.reset_revision == reset_revision and location.combat_generation == generation:
		push_warning("Combat declaration aborted: an eligible fighter could not deploy")
		# Already resolved movement effects are not rolled back. Leave the
		# precombat assignments intact so the player can fix and retry.
		location.combat_available = false
		data.release_combat_positions_for_retry(index)
		location.isCombatStarted = false
		if _game.game_data == data and location.reset_revision == reset_revision \
				and location.combat_generation == generation and not location.isCombatStarted:
			location.combat_available = true
			data.combat_positions_changed.emit(GameZone.combat_zone_for(index, true))
			data.combat_positions_changed.emit(GameZone.combat_zone_for(index, false))
		return false
	if not _game.is_gameplay_cancelled() and _game.game_data == data and location.reset_revision == reset_revision \
			and location.combat_generation == generation:
		await _resolver.declare_attackers(zone)
	if _game.game_data == data and location.reset_revision != reset_revision \
			and location.combat_generation == generation and location.isCombatStarted:
		location.combat_available = true
		location.isCombatStarted = false
		data.unlock_combat_positions(index)
	return not _game.is_gameplay_cancelled() and _game.game_data == data \
		and location.reset_revision == reset_revision and location.combat_generation == generation

func resolve_combat(zone: GameZone.e) -> void:
	var cancellation: InteractionCoordinator.CancellationScope = _game.interactions.cancellation_scope()
	if cancellation.is_cancelled() or _game.is_gameplay_cancelled():
		return
	var player_zone: GameZone.e = zone
	if not GameZone.is_combat_zone(zone):
		return
	if zone >= GameZone.e.COMBAT_OPPONENT_1 and zone <= GameZone.e.COMBAT_OPPONENT_3:
		player_zone = (zone - 3) as GameZone.e
	var location: CombatLocationData = _game.game_data.get_combat_location(GameZone.location_index_of(player_zone))
	var index: int = GameZone.location_index_of(player_zone)
	if not location or location.isCombatResolved.value or _resolving_locations.has(index) \
			or (not location.isCombatStarted and not location.combat_available):
		return
	_resolving_locations[index] = true
	_combat_depth += 1
	var implicit_start: bool = not location.isCombatStarted
	if implicit_start:
		location.combat_available = false
		location.isCombatStarted = true
	var result_revision: int = _game.game_data.fight_results_revision
	var initial_reset_revision: int = location.reset_revision
	var combat_generation: int = location.combat_generation
	var lock: PlayerControlLock.Lock = _game.playerControlLock.addLock()
	var capture_deferral_state: Array[bool] = [false]
	var post_combat_batch: Array[bool] = [false]
	var decision_started: Array[bool] = [false]
	var result_recorded: Array[bool] = [false]
	var reward_spent: Array[bool] = [false]
	var damage_totals: Array[int] = [0, 0]
	var fight_damage_totals: Array[int] = [0, 0]
	var fight_context: Dictionary = {}
	var fight_triggers: Array[Dictionary] = []
	var fight_trigger_index: Array[int] = [-1]
	var previous_ending: Dictionary = ending_context()
	var previous_stack_pending: bool = _game.resolution.post_combat_stack_pending
	var defer_capture_cleanup: Callable = func() -> void:
		_game.resolution.defer_capture_cleanup(index)
		capture_deferral_state[0] = true
	var begin_post_combat: Callable = _begin_post_combat_step.bind(
		location, index, fight_context, post_combat_batch, decision_started, reward_spent,
		initial_reset_revision, combat_generation, result_revision, cancellation)
	var record_fight: Callable = _record_fight_metadata.bind(
		location, index, damage_totals, fight_damage_totals, fight_context, fight_triggers,
		fight_trigger_index, result_recorded, initial_reset_revision, combat_generation, result_revision, cancellation)
	var commit_fight_triggers: Callable = func() -> void:
		var pending_index: int = fight_trigger_index[0]
		for entry: Dictionary in fight_triggers:
			var ability: TriggeredAbility = entry["ability"]
			ability.enqueue_prepared_event(entry["prepared"], pending_index)
			pending_index += 1
	# Pre-strike events of a nested combat do not belong to its caller's
	# already-ending combat.
	restore_ending_context({})
	await _resolver.resolve_combat(zone, defer_capture_cleanup, begin_post_combat, implicit_start,
		record_fight, commit_fight_triggers)
	if cancellation.is_cancelled() or _game.is_gameplay_cancelled() \
			or result_revision != _game.game_data.fight_results_revision \
			or initial_reset_revision != location.reset_revision \
			or combat_generation != location.combat_generation:
		if post_combat_batch[0]:
			_game.trigger_queue.defer_immediate_depth -= 1
			_game.event_batch_depth -= 1
			_game.resolution.post_combat_stack_pending = previous_stack_pending
		if decision_started[0] and result_revision == _game.game_data.fight_results_revision \
				and location.combat_generation == combat_generation:
			location.isCombatResolved.value = false
		restore_ending_context(previous_ending)
		if capture_deferral_state[0]:
			_game.resolution.release_capture_cleanup(index)
		if result_recorded[0]:
			_game.game_data.discard_fight_result(index, result_revision, combat_generation)
		if reward_spent[0] and result_revision == _game.game_data.fight_results_revision:
			location.combat_reward_charges += 1
		_resolving_locations.erase(index)
		_combat_depth -= 1
		if cancellation.is_cancelled():
			_game.outcomes.cancel_pending_captures()
		else:
			await _game.resolve_queue()
			await _game.outcomes.flush_post_combat_captures()
		_game.playerControlLock.removeLock(lock)
		return
	if post_combat_batch[0]:
		await _game.emit_timing_event(&"CombatCompleted", {
			"LocationIndex": index, "Winner": _game.game_data.fight_result(index),
			"PlayerDamage": damage_totals[0], "OpponentDamage": damage_totals[1],
			"FightPlayerDamage": fight_damage_totals[0], "FightOpponentDamage": fight_damage_totals[1],
		})
		await _game.emit_game_event(TriggeredAbility.GameEventType.END_OF_COMBAT, zone)
		_game.trigger_queue.defer_immediate_depth -= 1
		_game.event_batch_depth -= 1
	restore_ending_context(previous_ending)
	if capture_deferral_state[0]:
		_game.resolution.release_capture_cleanup(index)
	if not cancellation.is_cancelled() and not _game.is_gameplay_cancelled():
		await _game.resolve_queue()
	if cancellation.is_cancelled() and post_combat_batch[0]:
		_game.resolution.post_combat_stack_pending = previous_stack_pending
	_combat_depth -= 1
	if not cancellation.is_cancelled() and not _game.is_gameplay_cancelled() and result_revision == _game.game_data.fight_results_revision:
		await _game.outcomes.request_post_combat_captures()
	elif cancellation.is_cancelled():
		_game.outcomes.cancel_pending_captures()
	else:
		await _game.outcomes.flush_post_combat_captures()
	_resolving_locations.erase(index)
	if not location.isCombatStarted and location.combat_available:
		location.isCombatResolved.value = false
	_game.playerControlLock.removeLock(lock)

func _record_fight_metadata(
		combat_context: Dictionary,
		location: CombatLocationData,
		location_index: int,
		damage_totals: Array[int],
		fight_damage_totals: Array[int],
		fight_context: Dictionary,
		fight_triggers: Array[Dictionary],
		fight_trigger_index: Array[int],
		result_recorded: Array[bool],
		initial_reset_revision: int,
		combat_generation: int,
		result_revision: int,
		cancellation: InteractionCoordinator.CancellationScope
) -> bool:
	if cancellation.is_cancelled() or _game.is_gameplay_cancelled() \
			or result_revision != _game.game_data.fight_results_revision \
			or initial_reset_revision != location.reset_revision \
			or combat_generation != location.combat_generation:
		return false
	damage_totals[0] = location.damage_received(false)
	damage_totals[1] = location.damage_received(true)
	fight_damage_totals[0] = location.fight_damage_received(false)
	fight_damage_totals[1] = location.fight_damage_received(true)
	result_recorded[0] = _game.game_data.record_fight_result(location_index, fight_damage_totals[0], fight_damage_totals[1], combat_generation)
	if not result_recorded[0] or cancellation.is_cancelled() or _game.is_gameplay_cancelled() \
			or result_revision != _game.game_data.fight_results_revision \
			or initial_reset_revision != location.reset_revision \
			or combat_generation != location.combat_generation:
		return false
	fight_context.merge(combat_context)
	fight_context["winner"] = _game.game_data.fight_result(location_index)
	restore_ending_context(fight_context)
	fight_trigger_index[0] = _game.trigger_queue.current_batch_pending_count()
	for participant: CardData in fight_context["participants"]:
		for ability: TriggeredAbility in participant.triggered_abilities:
			if ability.game_event_trigger != TriggeredAbility.GameEventType.FIGHT_WON:
				continue
			var prepared: Dictionary = ability.prepare_fight_won(combat_context["zone"])
			if not prepared.is_empty():
				fight_triggers.append({"ability": ability, "prepared": prepared})
	return true

func _begin_post_combat_step(
		combat_context: Dictionary,
		location: CombatLocationData,
		location_index: int,
		fight_context: Dictionary,
		post_combat_batch: Array[bool],
		decision_started: Array[bool],
		reward_spent: Array[bool],
		initial_reset_revision: int,
		combat_generation: int,
		result_revision: int,
		cancellation: InteractionCoordinator.CancellationScope
) -> bool:
	if not cancellation.is_cancelled() and not _game.is_gameplay_cancelled() \
			and result_revision == _game.game_data.fight_results_revision \
			and initial_reset_revision == location.reset_revision \
			and combat_generation == location.combat_generation \
			and combat_context["reset_revision"] == initial_reset_revision \
			and combat_context["combat_generation"] == combat_generation:
		decision_started[0] = true
		location.isCombatResolved.value = true
		if cancellation.is_cancelled() or _game.is_gameplay_cancelled() \
				or result_revision != _game.game_data.fight_results_revision \
				or initial_reset_revision != location.reset_revision \
				or combat_generation != location.combat_generation:
			return false
		combat_context["participants"] = fight_context["participants"]
		combat_context["winner"] = fight_context["winner"]
		restore_ending_context(combat_context)
		_game.resolution.post_combat_stack_pending = true
		_game.event_batch_depth += 1
		_game.trigger_queue.defer_immediate_depth += 1
		post_combat_batch[0] = true
		if _game.game_data.fight_result(location_index) == 1 and location.combat_reward_charges > 0:
			location.combat_reward_charges -= 1
			reward_spent[0] = true
			await _game.drawCard(1, true, "Combat")
			if not cancellation.is_cancelled() and not _game.is_gameplay_cancelled():
				await _game.presentation.flush_resolved_events()
	return not cancellation.is_cancelled() and not _game.is_gameplay_cancelled() \
		and result_revision == _game.game_data.fight_results_revision \
		and initial_reset_revision == location.reset_revision \
		and combat_generation == location.combat_generation \
		and combat_context["reset_revision"] == initial_reset_revision \
		and combat_context["combat_generation"] == combat_generation

## Raw combat mechanics, without location completion or END_OF_COMBAT.
func resolve_encounter(zone: GameZone.e) -> void:
	if _game.is_gameplay_cancelled():
		return
	var data: GameData = _game.game_data
	var location: CombatLocationData = data.get_combat_location(GameZone.location_index_of(zone))
	var generation: int = location.combat_generation
	var reset_revision: int = location.reset_revision
	var lock: PlayerControlLock.Lock = _game.playerControlLock.addLock()
	_combat_depth += 1
	var previous_ending: Dictionary = ending_context()
	restore_ending_context({})
	await _resolver.resolve_combat(zone)
	if not _game.is_gameplay_cancelled() and _game.game_data == data \
			and location.combat_generation == generation and location.reset_revision == reset_revision \
			and not location.isCombatStarted and not location.isCombatResolved.value:
		location.combat_available = true
	restore_ending_context(previous_ending)
	_combat_depth -= 1
	await _game.outcomes.flush_post_combat_captures()
	_game.playerControlLock.removeLock(lock)

func get_creatures_in_front(card: CardData) -> Array[CardData]:
	return _resolver.get_creatures_in_front(card)

func _exchange_preserves_elusive_rule(first: CardData, second: CardData, zone: GameZone.e) -> bool:
	var row: Dictionary = _game.game_data.combat_row_columns(zone)
	var left: CardData = first if row[first] < row[second] else second
	var right: CardData = second if left == first else first
	var left_column: int = row[left]
	var right_column: int = row[right]
	var difference: int = right.get_combat_size() - left.get_combat_size()
	for card: CardData in row:
		if card != left and card != right and row[card] > left_column and row[card] < right_column:
			row[card] += difference
	row[right] = left_column
	row[left] = right_column + difference
	var player_side: bool = GameZone.is_player_zone(zone)
	var opposite: GameZone.e = GameZone.combat_zone_for(GameZone.location_index_of(zone), not player_side)
	var others: Dictionary = _game.game_data.combat_row_columns(opposite)
	for card: CardData in row:
		for other: CardData in others:
			var player: CardData = card if player_side else other
			var opponent: CardData = other if player_side else card
			if not _is_elusive(player) and _is_elusive(opponent) \
					and _overlaps(card, row[card], other, others[other]):
				return false
	return true

func exchange_positions(first: CardData, second: CardData) -> bool:
	var first_zone: GameZone.e = _game.game_data.get_card_zone(first)
	var second_zone: GameZone.e = _game.game_data.get_card_zone(second)
	if not GameZone.is_combat_zone(first_zone) or not GameZone.is_combat_zone(second_zone):
		print("❌ Cannot exchange positions - both cards must be in combat zones")
		return false
	if first_zone != second_zone:
		print("❌ Cannot exchange positions - cards must be in the same combat zone")
		return false
	var first_index: int = _game.game_data.get_card_combat_index(first)
	var second_index: int = _game.game_data.get_card_combat_index(second)
	if first_index == -1 or second_index == -1:
		print("❌ Cannot exchange positions - cards not found in combat zone")
		return false
	if _game.game_data.is_combat_position_locked(first_zone) \
			and not _exchange_preserves_elusive_rule(first, second, first_zone):
		return false
	var cards: Array[CardData] = _game.game_data.get_cards_in_zone(first_zone)
	cards[first_index] = second
	cards[second_index] = first
	_game.game_data.exchange_combat_columns(first, second)
	_game.presentation.exchange_positions(first, second, first_index, second_index)
	return true
