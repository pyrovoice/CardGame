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

func declare_attackers(zone: GameZone.e) -> void:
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

func has_active_combat() -> bool:
	for location: CombatLocationData in _game.game_data.combatLocationDatas:
		if location.isCombatStarted and not location.isCombatResolved.value:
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
		await declare_attackers(player_zone)
		if cancellation.is_cancelled() or _game.is_gameplay_cancelled() or _game.finished:
			return false
		if location.isCombatResolved.value:
			continue
		for card: CardData in _game.game_data.get_cards_in_zone(player_zone):
			if card.hasType(CardData.CardType.CREATURE):
				return false
		await resolve_combat(player_zone)
	return not cancellation.is_cancelled() and not _game.is_gameplay_cancelled() and not _game.finished

## Ordered camp fighters eligible to deploy now. Call again after any awaited move.
func get_opponent_combat_formation(index: int) -> Array[CardData]:
	var fighters: Array[CardData] = []
	if index < 0 or index >= _game.game_data.combatLocationDatas.size():
		push_error("CombatController: invalid combat location index " + str(index))
		return fighters
	for card: CardData in _game.game_data.get_cards_in_zone(GameZone.camp_zone_for(index, false)):
		if card.hasType(CardData.CardType.CREATURE):
			fighters.append(card)
	return fighters

func _declare_attackers(zone: GameZone.e) -> bool:
	if _game.is_gameplay_cancelled():
		return false
	var index: int = GameZone.location_index_of(zone)
	if index < 0:
		push_error("CombatController: attacker declaration requires a combat location")
		return false
	var data: GameData = _game.game_data
	var location: CombatLocationData = data.get_combat_location(index)
	if location.isCombatStarted or location.isCombatResolved.value:
		return false
	location.isCombatStarted = true
	var generation: int = location.combat_generation
	var reset_revision: int = location.reset_revision
	_game.presentation.combat_location_started(index)
	_game.game_data.lock_combat_positions(index)
	var camp: GameZone.e = GameZone.camp_zone_for(index, false)
	var combat: GameZone.e = GameZone.combat_zone_for(index, false)
	_game.presentation.begin_movement_batch()
	for card: CardData in _game.game_data.get_cards_in_zone(camp).duplicate():
		if _game.is_gameplay_cancelled() or _game.game_data != data or location.reset_revision != reset_revision \
				or location.combat_generation != generation:
			break
		if card not in get_opponent_combat_formation(index):
			continue
		await _game.execute_move_card(card, combat, camp)
	await _game.presentation.finish_movement_batch()
	if not _game.is_gameplay_cancelled() and _game.game_data == data and location.reset_revision == reset_revision \
			and location.combat_generation == generation:
		await _resolver.declare_attackers(zone)
	return not _game.is_gameplay_cancelled() and _game.game_data == data \
		and location.reset_revision == reset_revision and location.combat_generation == generation

func resolve_combat(zone: GameZone.e) -> void:
	var cancellation: InteractionCoordinator.CancellationScope = _game.interactions.cancellation_scope()
	if cancellation.is_cancelled() or _game.is_gameplay_cancelled():
		return
	var player_zone: GameZone.e = zone
	if zone >= GameZone.e.COMBAT_OPPONENT_1 and zone <= GameZone.e.COMBAT_OPPONENT_3:
		player_zone = (zone - 3) as GameZone.e
	var location: CombatLocationData = _game.game_data.get_combat_location(GameZone.location_index_of(player_zone))
	var index: int = GameZone.location_index_of(player_zone)
	if location.isCombatResolved.value or _resolving_locations.has(index):
		return
	_resolving_locations[index] = true
	_combat_depth += 1
	var result_revision: int = _game.game_data.fight_results_revision
	var initial_reset_revision: int = location.reset_revision
	var combat_generation: int = location.combat_generation
	var lock: PlayerControlLock.Lock = _game.playerControlLock.addLock()
	var capture_deferral_state: Array[bool] = [false]
	var post_combat_batch: Array[bool] = [false]
	var decision_started: Array[bool] = [false]
	var result_recorded: Array[bool] = [false]
	var damage_totals: Array[int] = [0, 0]
	var previous_ending: Dictionary = ending_context()
	var previous_stack_pending: bool = _game.resolution.post_combat_stack_pending
	var defer_capture_cleanup: Callable = func() -> void:
		_game.resolution.defer_capture_cleanup(index)
		capture_deferral_state[0] = true
	var begin_post_combat: Callable = _begin_post_combat_step.bind(
		location, index, damage_totals, post_combat_batch, decision_started, result_recorded,
		initial_reset_revision, combat_generation, result_revision, cancellation)
	# Pre-strike events of a nested combat do not belong to its caller's
	# already-ending combat.
	restore_ending_context({})
	await _resolver.resolve_combat(zone, defer_capture_cleanup, begin_post_combat)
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
		if result_recorded[0] and location.combat_generation == combat_generation:
			_game.game_data.discard_fight_result(index, result_revision)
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
	_game.playerControlLock.removeLock(lock)

func _begin_post_combat_step(
		combat_context: Dictionary,
		location: CombatLocationData,
		location_index: int,
		damage_totals: Array[int],
		post_combat_batch: Array[bool],
		decision_started: Array[bool],
		result_recorded: Array[bool],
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
		damage_totals[0] = location.damage_received(false)
		damage_totals[1] = location.damage_received(true)
		decision_started[0] = true
		result_recorded[0] = not _game.game_data.has_fight_result(location_index)
		_game.game_data.record_fight_result(location_index, damage_totals[0], damage_totals[1])
		if cancellation.is_cancelled() or _game.is_gameplay_cancelled() \
				or result_revision != _game.game_data.fight_results_revision \
				or initial_reset_revision != location.reset_revision \
				or combat_generation != location.combat_generation:
			return false
		location.isCombatResolved.value = true
		if cancellation.is_cancelled() or _game.is_gameplay_cancelled() \
				or result_revision != _game.game_data.fight_results_revision \
				or initial_reset_revision != location.reset_revision \
				or combat_generation != location.combat_generation:
			return false
		restore_ending_context(combat_context)
		_game.resolution.post_combat_stack_pending = true
		_game.event_batch_depth += 1
		_game.trigger_queue.defer_immediate_depth += 1
		post_combat_batch[0] = true
		if _game.game_data.fight_result(location_index) == 1:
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
	var lock: PlayerControlLock.Lock = _game.playerControlLock.addLock()
	_combat_depth += 1
	var previous_ending: Dictionary = ending_context()
	restore_ending_context({})
	await _resolver.resolve_combat(zone)
	restore_ending_context(previous_ending)
	_combat_depth -= 1
	await _game.outcomes.flush_post_combat_captures()
	_game.playerControlLock.removeLock(lock)

func get_creatures_in_front(card: CardData) -> Array[CardData]:
	return _resolver.get_creatures_in_front(card)

func resolve_defender_block(attacker: CardData, defender: CardData) -> void:
	await _resolver.resolve_defender_block(attacker, defender)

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
	var cards: Array[CardData] = _game.game_data.get_cards_in_zone(first_zone)
	cards[first_index] = second
	cards[second_index] = first
	_game.game_data.exchange_combat_columns(first, second)
	_game.presentation.exchange_positions(first, second, first_index, second_index)
	return true
