extends RefCounted
class_name DeckCoordinator

var _game_ref: WeakRef
var _game: MatchRuntime:
	get:
		return _game_ref.get_ref() as MatchRuntime

func _init(game: MatchRuntime) -> void:
	_game_ref = weakref(game)

func populate() -> void:
	replenish(GameZone.e.DECK_PLAYER, 2)
	add_consumables(GameZone.e.DECK_PLAYER)
	_game.game_data.shuffle_deck(GameZone.e.DECK_PLAYER)
	replenish(GameZone.e.EXTRA_DECK_PLAYER)
	for zone: GameZone.e in [GameZone.e.DECK_OPPONENT, GameZone.e.DECK_AGGRO, GameZone.e.DECK_CONTROL, GameZone.e.DECK_COMBO]:
		replenish(zone)
		add_consumables(zone)
		_game.game_data.shuffle_deck(zone)

static func build_default_opponent_deck() -> Array[CardData]:
	# TODO: Replace with OpponentData system.
	var cards: Array[CardData] = []
	for card_name: String in ["Grave Whisperer", "Opp1", "Opp2", "Opp3"]:
		var card: CardData = CardLoaderAL.getCardByName(card_name)
		if card:
			cards.append(card)
	return cards

func refill_at_end_of_turn() -> void:
	if _game.game_data.get_cards_in_zone(GameZone.e.DECK_PLAYER).size() <= _game.game_data.playerDeckList.deck_cards.size():
		replenish(GameZone.e.DECK_PLAYER)
	if _game.game_data.get_cards_in_zone(GameZone.e.DECK_OPPONENT).size() <= _game.game_data.opponentDeckList.deck_cards.size():
		replenish(GameZone.e.DECK_OPPONENT)
	for lieutenant: LieutenantData in _game.game_data.lieutenant_datas:
		var deck: DeckList = _lieutenant_deck(lieutenant.deck_zone)
		if _game.game_data.get_cards_in_zone(lieutenant.deck_zone).size() <= deck.deck_cards.size():
			replenish(lieutenant.deck_zone)
			lieutenant.record_refill()

func _lieutenant_deck(zone: GameZone.e) -> DeckList:
	match zone:
		GameZone.e.DECK_AGGRO:
			return _game.game_data.encounter_deck_list.aggro_deck
		GameZone.e.DECK_CONTROL:
			return _game.game_data.encounter_deck_list.control_deck
		GameZone.e.DECK_COMBO:
			return _game.game_data.encounter_deck_list.combo_deck
		GameZone.e.DECK_COMMANDER:
			return _game.game_data.encounter_deck_list.commander_deck
		_:
			push_error("_lieutenant_deck_list_for_zone: Unsupported zone " + str(zone))
			return DeckList.new([])

func replenish(zone: GameZone.e, copies: int = 1) -> void:
	var templates: Array[CardData] = []
	var player_owned: bool = true
	match zone:
		GameZone.e.DECK_PLAYER:
			templates = _game.game_data.playerDeckList.deck_cards
		GameZone.e.EXTRA_DECK_PLAYER:
			templates = _game.game_data.playerDeckList.extra_deck_cards
		GameZone.e.DECK_OPPONENT:
			templates = _game.game_data.opponentDeckList.deck_cards
			player_owned = false
		GameZone.e.DECK_AGGRO, GameZone.e.DECK_CONTROL, GameZone.e.DECK_COMBO, GameZone.e.DECK_COMMANDER:
			templates = _lieutenant_deck(zone).deck_cards
			player_owned = false
		_:
			push_error("replenish_deck_zone: Unsupported deck zone " + str(zone))
			return
	for _copy: int in range(copies):
		var shuffled: Array[CardData] = templates.duplicate()
		shuffled.shuffle()
		if zone == GameZone.e.EXTRA_DECK_PLAYER:
			for template: CardData in shuffled:
				_game.create_extra_deck_slot(template, player_owned)
		else:
			_game.createCardDatas(shuffled, zone, player_owned)

func add_consumables(zone: GameZone.e) -> void:
	var templates: Array[CardData] = []
	var player_owned: bool = true
	match zone:
		GameZone.e.DECK_PLAYER:
			templates = _game.game_data.playerDeckList.consumable_cards
		GameZone.e.DECK_OPPONENT:
			templates = _game.game_data.opponentDeckList.consumable_cards
			player_owned = false
		GameZone.e.DECK_AGGRO, GameZone.e.DECK_CONTROL, GameZone.e.DECK_COMBO, GameZone.e.DECK_COMMANDER:
			templates = _lieutenant_deck(zone).consumable_cards
			player_owned = false
		_:
			push_error("add_consumables_to_deck_zone: Unsupported deck zone " + str(zone))
			return
	if templates.is_empty():
		return
	var shuffled: Array[CardData] = templates.duplicate()
	shuffled.shuffle()
	_game.createCardDatas(shuffled, zone, player_owned)
