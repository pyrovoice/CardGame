extends RefCounted
class_name CombatController

var _game_ref: WeakRef
var _game: MatchRuntime:
	get:
		return _game_ref.get_ref() as MatchRuntime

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
	for index: int in range(_game.game_data.combatLocationDatas.size()):
		if _game.is_gameplay_cancelled():
			break
		await resolve_encounter(GameZone.combat_zone_for(index, true))
	_game.playerControlLock.removeLock(lock)

func resolve_unresolved() -> void:
	var lock: PlayerControlLock.Lock = _game.playerControlLock.addLock()
	for index: int in range(_game.game_data.combatLocationDatas.size()):
		if _game.is_gameplay_cancelled():
			break
		if not _game.game_data.get_combat_location(index).isCombatResolved.value:
			await resolve_zone(GameZone.combat_zone_for(index, true))
	_game.playerControlLock.removeLock(lock)

func start_zone(zone: GameZone.e) -> void:
	var lock: PlayerControlLock.Lock = _game.playerControlLock.addLock()
	await _start_zone(zone)
	var index: int = GameZone.location_index_of(zone)
	if not _game.is_gameplay_cancelled() and index >= 0:
		await _game.resolveStateBasedAction()
		if not _game.is_gameplay_cancelled():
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
	if has_active_combat():
		return false
	for index: int in range(_game.game_data.combatLocationDatas.size()):
		if _game.is_gameplay_cancelled():
			return false
		var location: CombatLocationData = _game.game_data.get_combat_location(index)
		if location.isCombatResolved.value:
			continue
		var player_zone: GameZone.e = GameZone.combat_zone_for(index, true)
		await start_zone(player_zone)
		if _game.is_gameplay_cancelled():
			return false
		if location.isCombatResolved.value:
			continue
		for card: CardData in _game.game_data.get_cards_in_zone(player_zone):
			if card.hasType(CardData.CardType.CREATURE):
				return false
		await resolve_zone(player_zone)
	return not _game.is_gameplay_cancelled()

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
		await _game.execute_move_card(card, combat)
	await _game.presentation.finish_movement_batch()

func resolve_zone(zone: GameZone.e) -> void:
	if _game.is_gameplay_cancelled():
		return
	var player_zone: GameZone.e = zone
	if zone >= GameZone.e.COMBAT_OPPONENT_1 and zone <= GameZone.e.COMBAT_OPPONENT_3:
		player_zone = (zone - 3) as GameZone.e
	var location: CombatLocationData = _game.game_data.get_combat_location(GameZone.location_index_of(player_zone))
	if location.isCombatResolved.value:
		return
	var participants: Array[CardData] = []
	var index: int = GameZone.location_index_of(player_zone)
	for player_side: bool in [true, false]:
		for card: CardData in _game.game_data.get_cards_in_zone(GameZone.combat_zone_for(index, player_side)):
			if card.hasType(CardData.CardType.CREATURE):
				participants.append(card)
	var lock: PlayerControlLock.Lock = _game.playerControlLock.addLock()
	await resolve_encounter(zone)
	if _game.is_gameplay_cancelled():
		_game.playerControlLock.removeLock(lock)
		return
	location.isCombatResolved.value = true
	await _game.drawCard(1, true, "Combat")
	if not _game.is_gameplay_cancelled():
		var previous_participants: Array[CardData] = _ending_participants
		var previous_zone: GameZone.e = _ending_zone
		_ending_participants = participants
		_ending_zone = player_zone
		await _game.emit_game_event(TriggeredAbility.GameEventType.END_OF_COMBAT, zone)
		_ending_participants = previous_participants
		_ending_zone = previous_zone
	_game.playerControlLock.removeLock(lock)

## Raw combat mechanics, without location completion or END_OF_COMBAT.
func resolve_encounter(zone: GameZone.e) -> void:
	await _resolver.resolve_zone(zone)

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
