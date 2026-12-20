extends RefCounted
class_name CombatController

var _game_ref: WeakRef
var _game: MatchRuntime:
	get:
		return _game_ref.get_ref() as MatchRuntime
var _damage_location: int = -1
var _player_location_damage: int = 0
var _opponent_location_damage: int = 0
var _resolving_locations: Dictionary = {}
var _combat_depth: int = 0

func is_resolving_combat() -> bool:
	return _combat_depth > 0

func record_location_combat_damage(index: int, by_player: bool, amount: int) -> void:
	if index != _damage_location:
		return
	if by_player:
		_player_location_damage += amount
	else:
		_opponent_location_damage += amount

var _resolver: CombatResolver
var _ending_participants: Array[CardData] = []
var _ending_zone: GameZone.e = GameZone.e.UNKNOWN

func did_fight(card: CardData) -> bool:
	return _ending_zone != GameZone.e.UNKNOWN and card in _ending_participants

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
			await resolve_zone(GameZone.combat_zone_for(index, true))
	_game.playerControlLock.removeLock(lock)

func start_zone(zone: GameZone.e) -> void:
	var cancellation: InteractionCoordinator.CancellationScope = _game.interactions.cancellation_scope()
	var lock: PlayerControlLock.Lock = _game.playerControlLock.addLock()
	await _start_zone(zone)
	var index: int = GameZone.location_index_of(zone)
	if not cancellation.is_cancelled() and not _game.is_gameplay_cancelled() and index >= 0:
		await _game.resolveStateBasedAction()
		if not cancellation.is_cancelled() and not _game.is_gameplay_cancelled():
			var has_fighters: bool = false
			for player_side: bool in [true, false]:
				for card: CardData in _game.game_data.get_cards_in_zone(GameZone.combat_zone_for(index, player_side)):
					if card.hasType(CardData.CardType.CREATURE):
						has_fighters = true
			if not has_fighters:
				await resolve_zone(zone)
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
		await start_zone(player_zone)
		if cancellation.is_cancelled() or _game.is_gameplay_cancelled() or _game.finished:
			return false
		if location.isCombatResolved.value:
			continue
		for card: CardData in _game.game_data.get_cards_in_zone(player_zone):
			if card.hasType(CardData.CardType.CREATURE):
				return false
		await resolve_zone(player_zone)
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

func _start_zone(zone: GameZone.e) -> void:
	if _game.is_gameplay_cancelled():
		return
	var index: int = GameZone.location_index_of(zone)
	if index < 0:
		return
	var location: CombatLocationData = _game.game_data.get_combat_location(index)
	if location.isCombatStarted or location.isCombatResolved.value:
		return
	location.isCombatStarted = true
	_game.presentation.combat_location_started(index)
	_game.game_data.lock_combat_positions(index)
	var camp: GameZone.e = GameZone.camp_zone_for(index, false)
	var combat: GameZone.e = GameZone.combat_zone_for(index, false)
	_game.presentation.begin_movement_batch()
	for card: CardData in _game.game_data.get_cards_in_zone(camp).duplicate():
		if _game.is_gameplay_cancelled():
			break
		if card not in get_opponent_combat_formation(index):
			continue
		await _game.execute_move_card(card, combat, camp)
	await _game.presentation.finish_movement_batch()

func resolve_zone(zone: GameZone.e) -> void:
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
	var participants: Array[CardData] = []
	for player_side: bool in [true, false]:
		for card: CardData in _game.game_data.get_cards_in_zone(GameZone.combat_zone_for(index, player_side)):
			if card.hasType(CardData.CardType.CREATURE):
				participants.append(card)
	var lock: PlayerControlLock.Lock = _game.playerControlLock.addLock()
	var previous_damage_location: int = _damage_location
	var previous_player_damage: int = _player_location_damage
	var previous_opponent_damage: int = _opponent_location_damage
	_damage_location = index
	_player_location_damage = 0
	_opponent_location_damage = 0
	var capture_deferral_state: Array[bool] = [false]
	var defer_capture_cleanup: Callable = func() -> void:
		_game.resolution.defer_capture_cleanup(index)
		capture_deferral_state[0] = true
	var finish_combat_damage: Callable = _finish_combat_damage.bind(
		location, index, capture_deferral_state, result_revision, cancellation)
	await _resolver.resolve_zone(zone, defer_capture_cleanup, finish_combat_damage)
	_damage_location = previous_damage_location
	if _combat_depth > 1:
		_player_location_damage = previous_player_damage
		_opponent_location_damage = previous_opponent_damage
	if capture_deferral_state[0]:
		_game.resolution.release_capture_cleanup(index)
	if cancellation.is_cancelled() or _game.is_gameplay_cancelled() or result_revision != _game.game_data.fight_results_revision:
		_game.game_data.discard_fight_result(index, result_revision)
		_resolving_locations.erase(index)
		_combat_depth -= 1
		if cancellation.is_cancelled():
			_game.outcomes.cancel_pending_captures()
		else:
			await _game.outcomes.flush_post_combat_captures()
		_game.playerControlLock.removeLock(lock)
		return
	location.isCombatResolved.value = true
	if _game.game_data.fight_result(index) == 1:
		await _game.drawCard(1, true, "Combat")
	if not cancellation.is_cancelled() and not _game.is_gameplay_cancelled():
		var previous_participants: Array[CardData] = _ending_participants
		var previous_zone: GameZone.e = _ending_zone
		_ending_participants = participants
		_ending_zone = player_zone
		await _game.emit_game_event(TriggeredAbility.GameEventType.END_OF_COMBAT, zone)
		_ending_participants = previous_participants
		_ending_zone = previous_zone
	_combat_depth -= 1
	if not cancellation.is_cancelled() and not _game.is_gameplay_cancelled() and result_revision == _game.game_data.fight_results_revision:
		await _game.outcomes.request_post_combat_captures()
	elif cancellation.is_cancelled():
		_game.outcomes.cancel_pending_captures()
	else:
		await _game.outcomes.flush_post_combat_captures()
	_resolving_locations.erase(index)
	_game.playerControlLock.removeLock(lock)

func _finish_combat_damage(
		location: CombatLocationData,
		location_index: int,
		capture_deferral_state: Array[bool],
		result_revision: int,
		cancellation: InteractionCoordinator.CancellationScope
) -> bool:
	_damage_location = -1
	if not cancellation.is_cancelled() and not _game.is_gameplay_cancelled() and result_revision == _game.game_data.fight_results_revision:
		_game.game_data.record_fight_result(location_index, _player_location_damage, _opponent_location_damage)
		await _resolve_combat_lingerings(location, location_index, cancellation)
	if capture_deferral_state[0]:
		_game.resolution.release_capture_cleanup(location_index)
		capture_deferral_state[0] = false
	if not cancellation.is_cancelled() and not _game.is_gameplay_cancelled():
		await _game.resolve_queue()
	return not cancellation.is_cancelled() and not _game.is_gameplay_cancelled()

func _resolve_combat_lingerings(location: CombatLocationData, location_index: int,
		cancellation: InteractionCoordinator.CancellationScope) -> void:
	var effects: Array[CardData] = location.lingering_effects.duplicate()
	for source: CardData in effects:
		if cancellation.is_cancelled() or _game.is_gameplay_cancelled():
			return
		if source.lingering_trigger != "OpponentWinsCombat":
			continue
		var origin: Variant = _game.presentation.capture_combat_lingering_origin(source, location_index)
		if not location.remove_lingering(source):
			continue
		if _game.game_data.fight_result(location_index) == -1:
			if not await _game.resolution.present_combat_lingering(source, cancellation, origin):
				_game.presentation.finish_trigger_presentation(source, false)
				cancellation.cancelled = true
				return
			var effect_resolved: bool = true
			for instruction: Dictionary in source.spell_effects:
				var result: OperationResult = await EffectFactory.execute_effect(instruction["effect_type"],
					instruction["effect_parameters"].duplicate(true), source, _game)
				if cancellation.is_cancelled() or _game.is_gameplay_cancelled() \
						or result.status == OperationResult.Status.CANCELLED:
					cancellation.cancelled = true
					effect_resolved = false
					break
			_game.presentation.finish_trigger_presentation(source, effect_resolved)
			if not effect_resolved:
				return

## Raw combat mechanics, without location completion or END_OF_COMBAT.
func resolve_encounter(zone: GameZone.e) -> void:
	if _game.is_gameplay_cancelled():
		return
	var lock: PlayerControlLock.Lock = _game.playerControlLock.addLock()
	_combat_depth += 1
	await _resolver.resolve_zone(zone)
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
