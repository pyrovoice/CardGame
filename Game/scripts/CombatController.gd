extends RefCounted
class_name CombatController

var _game_ref: WeakRef
var _game: MatchRuntime:
	get:
		return _game_ref.get_ref() as MatchRuntime
var _resolving_locations: Dictionary = {}
var _combat_depth: int = 0
signal draft_invalidated(index: int)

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
	game.game_data.zone_card_changed.connect(_on_zone_card_changed)
	game.game_data.combat_positions_changed.connect(_on_positions_changed)
	game.game_data.battlefield_characteristics_changed.connect(_on_battlefield_characteristics_changed)
	game.game_data.game_reset.connect(_on_game_reset)
	for index: int in range(game.game_data.combatLocationDatas.size()):
		var location: CombatLocationData = game.game_data.get_combat_location(index)
		location.combat_started_changed.connect(_on_location_changed.bind(index))
		location.isCombatResolved.value_changed.connect(_on_location_resolved_changed.bind(index))

func shutdown() -> void:
	if not _game:
		return
	var data: GameData = _game.game_data
	if data.zone_card_changed.is_connected(_on_zone_card_changed):
		data.zone_card_changed.disconnect(_on_zone_card_changed)
	if data.combat_positions_changed.is_connected(_on_positions_changed):
		data.combat_positions_changed.disconnect(_on_positions_changed)
	if data.battlefield_characteristics_changed.is_connected(_on_battlefield_characteristics_changed):
		data.battlefield_characteristics_changed.disconnect(_on_battlefield_characteristics_changed)
	if data.game_reset.is_connected(_on_game_reset):
		data.game_reset.disconnect(_on_game_reset)
	for index: int in range(data.combatLocationDatas.size()):
		var location: CombatLocationData = data.get_combat_location(index)
		var started: Callable = _on_location_changed.bind(index)
		var resolved: Callable = _on_location_resolved_changed.bind(index)
		if location.combat_started_changed.is_connected(started):
			location.combat_started_changed.disconnect(started)
		if location.isCombatResolved.value_changed.is_connected(resolved):
			location.isCombatResolved.value_changed.disconnect(resolved)

func _on_location_changed(index: int) -> void:
	if _game:
		draft_invalidated.emit(index)

func _on_location_resolved_changed(_resolved: bool, index: int) -> void:
	_on_location_changed(index)

func _on_game_reset() -> void:
	if _game:
		for index: int in range(_game.game_data.combatLocationDatas.size()):
			draft_invalidated.emit(index)

func _on_battlefield_characteristics_changed(index: int) -> void:
	if index >= 0 and _game:
		draft_invalidated.emit(index)
		_game.presentation.combatants_changed(index)

func _on_zone_card_changed(zone: GameZone.e, _card: CardData, _added: bool, _deferred: bool) -> void:
	var index: int = GameZone.location_index_of(zone)
	if index >= 0 and _game:
		draft_invalidated.emit(index)
		_game.presentation.combatants_changed(index)

func _on_positions_changed(zone: GameZone.e) -> void:
	var index: int = GameZone.location_index_of(zone)
	if index >= 0 and _game:
		draft_invalidated.emit(index)
		_game.presentation.combatants_changed(index)

func get_combatants(index: int, player_side: bool) -> Dictionary:
	return _game.game_data.get_combatants(index, player_side)

func get_declaration_snapshot(index: int) -> Dictionary:
	var data: GameData = _game.game_data
	if index < 0 or index >= data.combatLocationDatas.size():
		return {}
	var location: CombatLocationData = data.get_combat_location(index)
	var players: Array[CardData] = []
	var opponents: Array[CardData] = []
	var roster: Array[CardData] = []
	for side: bool in [true, false]:
		for card: CardData in data.get_cards_in_zone(GameZone.battlefield_zone_for(index, side)):
			if card.hasType(CardData.CardType.CREATURE):
				roster.append(card)
				if side and card.playerControlled:
					players.append(card)
				elif not side:
					opponents.append(card)
	roster.sort_custom(func(a: CardData, b: CardData) -> bool:
		return a.get_instance_id() < b.get_instance_id())
	opponents.sort_custom(func(a: CardData, b: CardData) -> bool:
		if a.has_keyword("Elusive") != b.has_keyword("Elusive"):
			return a.has_keyword("Elusive")
		return a.get_instance_id() < b.get_instance_id())
	var characteristics: Array = []
	for card: CardData in roster:
		characteristics.append([card.get_instance_id(), card.current_zone, card.zone_revision,
			card.playerControlled, card.hasType(CardData.CardType.CREATURE),
			card.get_combat_size(), card.has_keyword("Elusive")])
	var reserve: int = 0
	for card: CardData in players:
		if card.has_keyword("Elusive"):
			reserve += card.get_combat_size()
	return {
		"revision": [data.get_instance_id(), location.get_instance_id(), location.reset_revision,
			location.combat_generation, location.isCombatStarted, location.isCombatResolved.value,
			location.combat_available, characteristics],
		"player_creatures": players,
		"opponent_creatures": opponents,
		"opponent_columns": _lineup_columns(opponents, reserve),
	}

func validate_formation(index: int, player_columns: Dictionary, opponent_columns: Dictionary,
		revision: Variant) -> Dictionary:
	var snapshot: Dictionary = get_declaration_snapshot(index)
	if snapshot.is_empty() or revision != snapshot["revision"]:
		return {"status": "STALE_OR_IMPOSSIBLE", "reason": "Combat state changed"}
	var location: CombatLocationData = _game.game_data.get_combat_location(index)
	if location.isCombatStarted or location.isCombatResolved.value or not location.combat_available \
			or _resolving_locations.has(index):
		return {"status": "STALE_OR_IMPOSSIBLE", "reason": "Combat is unavailable"}
	var players: Array = snapshot["player_creatures"]
	var opponents: Array = snapshot["opponent_creatures"]
	if opponent_columns.size() != opponents.size():
		return {"status": "STALE_OR_IMPOSSIBLE", "reason": "Opponent roster changed"}
	var limit: int = 0
	for card: CardData in players + opponents:
		limit += card.get_combat_size()
	for row_index: int in range(2):
		var row: Dictionary = player_columns if row_index == 0 else opponent_columns
		var eligible: Array = players if row_index == 0 else opponents
		for card: Variant in row:
			if not card is CardData or not is_instance_valid(card) or card not in eligible \
					or not row[card] is int or row[card] < 0 or row[card] > limit:
				return {"status": "STALE_OR_IMPOSSIBLE", "reason": "Invalid combat participant or column"}
			for other: Variant in row:
				if other != card and other is CardData and is_instance_valid(other) \
						and row[other] is int and _overlaps(card, row[card], other, row[other]):
					return {"status": "STALE_OR_IMPOSSIBLE", "reason": "Combatants overlap"}
	var ordered: Array[CardData] = []
	ordered.assign(opponent_columns.keys())
	ordered.sort_custom(func(a: CardData, b: CardData) -> bool:
		return opponent_columns[a] < opponent_columns[b])
	var expected_column: int = 0
	for player: CardData in players:
		if player.has_keyword("Elusive"):
			expected_column += player.get_combat_size()
	var regular_seen: bool = false
	for card: CardData in ordered:
		if opponent_columns[card] != expected_column:
			return {"status": "STALE_OR_IMPOSSIBLE", "reason": "Opponent formation cannot have gaps or be shifted"}
		expected_column += card.get_combat_size()
		if card.has_keyword("Elusive") and regular_seen:
			return {"status": "RULE_INVALID", "reason": "Elusive opponents must be leftmost"}
		if not card.has_keyword("Elusive"):
			regular_seen = true
	if not _player_row_legal(player_columns, opponent_columns):
		return {"status": "RULE_INVALID", "reason": "Invalid combat formation"}
	return {"status": "VALID", "reason": ""}

func declare_formation(index: int, player_columns: Dictionary, opponent_columns: Dictionary,
		revision: Variant) -> Dictionary:
	if _game.is_gameplay_cancelled():
		return {"status": "CANCELLED", "reason": "Game stopped"}
	var validation: Dictionary = validate_formation(index, player_columns, opponent_columns, revision)
	if validation["status"] != "VALID":
		return validation
	var lock: PlayerControlLock.Lock = _game.playerControlLock.addLock()
	validation = validate_formation(index, player_columns, opponent_columns, revision)
	if _game.is_gameplay_cancelled() or validation["status"] != "VALID":
		_game.playerControlLock.removeLock(lock)
		return {"status": "CANCELLED", "reason": "Game stopped"} if _game.is_gameplay_cancelled() else validation
	var data: GameData = _game.game_data
	var location: CombatLocationData = data.get_combat_location(index)
	var reset_revision: int = location.reset_revision
	var generation: int = location.combat_generation
	data.commit_combatants(index, player_columns, opponent_columns)
	data.reserve_combat_deployment_columns(index, opponent_columns)
	for card: CardData in player_columns:
		card.hasAttackedThisTurn = true
	data.lock_combat_positions(index)
	location.combat_available = false
	location.isCombatStarted = true
	if not _game.is_gameplay_cancelled() and _game.game_data == data \
			and location.isCombatStarted and location.reset_revision == reset_revision \
			and location.combat_generation == generation + 1:
		_game.presentation.combatants_changed(index)
		if location.isCombatStarted and location.reset_revision == reset_revision \
				and location.combat_generation == generation + 1 and not _game.is_gameplay_cancelled():
			_game.presentation.combat_location_started(index)
			if _game.game_data == data and location.isCombatStarted \
					and location.reset_revision == reset_revision \
					and location.combat_generation == generation + 1 and not _game.is_gameplay_cancelled():
				await _resolver.declare_attackers(GameZone.combat_zone_for(index, true))
	if not _game.is_gameplay_cancelled() and _game.game_data == data \
			and location.reset_revision == reset_revision and location.combat_generation == generation + 1:
		await _game.resolveStateBasedAction()
		if not _game.is_gameplay_cancelled() and _game.game_data == data \
				and location.reset_revision == reset_revision and location.combat_generation == generation + 1 \
				and location.isCombatStarted \
				and data.get_combatants(index, true).is_empty() and data.get_combatants(index, false).is_empty():
			await resolve_combat(GameZone.combat_zone_for(index, true))
	if _game.game_data == data and location.reset_revision != reset_revision \
			and location.combat_generation == generation + 1 and location.isCombatStarted:
		location.combat_available = true
		location.isCombatStarted = false
	_game.playerControlLock.removeLock(lock)
	return {"status": "COMMITTED", "reason": ""}

## Enable one future declaration without interrupting an active fight.
func refresh_combat(location_index: int) -> bool:
	if not _game or _game.is_gameplay_cancelled() or _game.finished \
			or location_index < 0 or location_index >= _game.game_data.combatLocationDatas.size():
		return false
	var location: CombatLocationData = _game.game_data.get_combat_location(location_index)
	location.combat_available = true
	if not location.isCombatStarted and not _resolving_locations.has(location_index):
		location.isCombatResolved.value = false
	_on_location_changed(location_index)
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
	var index: int = GameZone.location_index_of(zone)
	var snapshot: Dictionary = get_declaration_snapshot(index)
	if snapshot.is_empty():
		return false
	var result: Dictionary = await declare_formation(index, get_combatants(index, true),
		snapshot["opponent_columns"], snapshot["revision"])
	return result["status"] == "COMMITTED"

func has_active_combat() -> bool:
	for location: CombatLocationData in _game.game_data.combatLocationDatas:
		if location.isCombatStarted:
			return true
	return false

func has_available_combat() -> bool:
	return first_available_combat_index() >= 0

func first_available_combat_index() -> int:
	for index: int in range(_game.game_data.combatLocationDatas.size()):
		var location: CombatLocationData = _game.game_data.get_combat_location(index)
		if location.combat_available and not location.isCombatResolved.value:
			return index
	return -1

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

func _player_row_legal(player_columns: Dictionary, opponent_columns: Dictionary) -> bool:
	for player: CardData in player_columns:
		if not _assignment_legal(player, player_columns[player], player_columns, opponent_columns):
			return false
	return true

func resolve_combat(zone: GameZone.e) -> void:
	var cancellation: InteractionCoordinator.CancellationScope = _game.interactions.cancellation_scope()
	if cancellation.is_cancelled() or _game.is_gameplay_cancelled():
		return
	if not GameZone.is_battlefield_zone(zone):
		return
	var player_zone: GameZone.e = GameZone.combat_zone_for(GameZone.location_index_of(zone), true)
	var location: CombatLocationData = _game.game_data.get_combat_location(GameZone.location_index_of(player_zone))
	var index: int = GameZone.location_index_of(player_zone)
	if not location or location.isCombatResolved.value or _resolving_locations.has(index) \
			or (not location.isCombatStarted and not location.combat_available):
		return
	if not location.isCombatStarted:
		if not await declare_attackers(player_zone):
			return
		if _game.is_gameplay_cancelled() or location.isCombatResolved.value or not location.isCombatStarted:
			return
	_resolving_locations[index] = true
	_combat_depth += 1
	var implicit_start: bool = false
	var result_revision: int = _game.game_data.fight_results_revision
	var initial_reset_revision: int = location.reset_revision
	var combat_generation: int = location.combat_generation
	var lock: PlayerControlLock.Lock = _game.playerControlLock.addLock()
	var capture_deferral_state: Array[bool] = [false]
	var post_combat_batch: Array[bool] = [false]
	var decision_started: Array[bool] = [false]
	var result_recorded: Array[bool] = [false]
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
		location, index, fight_context, post_combat_batch, decision_started,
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
	await _resolver.resolve_combat(player_zone, defer_capture_cleanup, begin_post_combat, implicit_start,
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
	if fight_context["winner"] == 1:
		fight_context["player_win_number"] = _game.game_data.total_player_fight_wins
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
		if _game.game_data.fight_result(location_index) == 1:
			match int(fight_context.get("player_win_number", 0)):
				1:
					await _game.drawCard(1, true, "Combat")
				2:
					var reward: OperationResult = await EffectFactory.execute_effect(
						EffectType.Type.CREATE_CARD, {
							"Pool": "Coins", "NumCard": 1,
							"eventOwner": Effect.GameEventScript.Owner.PLAYER,
						}, null, _game)
					if not reward.success or reward.affected_cards.is_empty():
						push_error("CombatController: failed to create the coin win reward")
				3:
					_game.game_data.add_channel_refresh()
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
	var index: int = GameZone.location_index_of(zone)
	if index < 0:
		return
	var location: CombatLocationData = data.get_combat_location(index)
	if not location.isCombatStarted:
		if not await declare_attackers(GameZone.combat_zone_for(index, true)):
			return
		if _game.is_gameplay_cancelled() or location.isCombatResolved.value or not location.isCombatStarted:
			return
	var generation: int = location.combat_generation
	var reset_revision: int = location.reset_revision
	var lock: PlayerControlLock.Lock = _game.playerControlLock.addLock()
	_combat_depth += 1
	var previous_ending: Dictionary = ending_context()
	restore_ending_context({})
	await _resolver.resolve_combat(GameZone.combat_zone_for(index, true))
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

func exchange_positions(first: CardData, second: CardData) -> bool:
	var first_zone: GameZone.e = _game.game_data.get_card_zone(first)
	var second_zone: GameZone.e = _game.game_data.get_card_zone(second)
	if _game.game_data.get_combat_column(first) < 0 or _game.game_data.get_combat_column(second) < 0:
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
	_game.game_data.exchange_combat_columns(first, second)
	_game.presentation.exchange_positions(first, second, first_index, second_index)
	return true
