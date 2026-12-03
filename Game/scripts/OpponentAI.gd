extends RefCounted
class_name OpponentAI

var _game_ref: WeakRef
var game: MatchRuntime:
	get:
		return _game_ref.get_ref() as MatchRuntime

func _init(game_instance: MatchRuntime):
	_game_ref = weakref(game_instance)

func execute_main_phase():
	"""Opponent's main phase: each Lieutenant independently spends its own budget casting cards from its own hand"""
	if not game.game_data or game.is_gameplay_cancelled():
		return
	
	for lieutenant in game.game_data.lieutenant_datas:
		await _execute_lieutenant_main_phase(lieutenant)
		if game.is_gameplay_cancelled():
			return
	
	print("=== All Lieutenants finished their main phase ===")

func _execute_lieutenant_main_phase(lieutenant: LieutenantData):
	"""Spend a single Lieutenant's turn budget (its own gold pool, refilled to the danger level at turn start) casting cards from its own hand"""
	print("💰 ", lieutenant.role, " budget: ", lieutenant.gold.getValue())
	
	var cards_cast = 0
	var loopCount = 20
	var hand_cards = _get_lieutenant_hand_cards(lieutenant)
	while lieutenant.gold.getValue() > 0 and hand_cards.size() > 0 and loopCount > 0:
		if game.is_gameplay_cancelled():
			return
		loopCount -= 1
		# Find castable cards within budget
		var castable_cards = _get_castable_cards(hand_cards)
		
		if castable_cards.is_empty():
			print("🚫 ", lieutenant.role, ": no more castable cards within budget (", lieutenant.gold.getValue(), ")")
			break
		
		# Choose a random castable card
		var card_to_cast = castable_cards[randi() % castable_cards.size()]
		
		var dest_zone: GameZone.e = GameZone.e.UNKNOWN
		if card_to_cast.hasType(CardData.CardType.CREATURE):
			dest_zone = _get_lieutenant_combat_zone(lieutenant)
			if dest_zone == GameZone.e.UNKNOWN:
				print("🚫 No available target location for ", card_to_cast.cardName)
				hand_cards.erase(card_to_cast)
				continue
		
		await game.tryPlayCard(card_to_cast, dest_zone)
		if game.is_gameplay_cancelled():
			return
		
		# Update the hand cards list
		hand_cards = _get_lieutenant_hand_cards(lieutenant)
		cards_cast += 1
	
	print("=== ", lieutenant.role, " cast ", cards_cast, " cards ===")

func _get_lieutenant_hand_cards(lieutenant: LieutenantData) -> Array[CardData]:
	"""Get all cards in this Lieutenant's own hand"""
	return game.game_data.get_cards_in_zone(lieutenant.hand_zone).duplicate()

func _get_castable_cards(hand_cards: Array[CardData]) -> Array[CardData]:
	"""Get all cards from a Lieutenant's hand that can be cast within its remaining gold pool"""
	var castable: Array[CardData] = []
	
	for card: CardData in hand_cards:
		if game.game_data.has_gold(card.goldCost, card):
			# TODO: Add more complex castability checks (additional costs, etc.)
			castable.append(card)
	
	return castable

func _get_lieutenant_combat_zone(lieutenant: LieutenantData) -> GameZone.e:
	"""Map a Lieutenant's role to its assigned combat zone: aggro=left, control=middle, combo=right"""
	var index: int
	match lieutenant.role:
		"aggro": index = 0
		"control": index = 1
		"combo": index = 2
		_: return GameZone.e.UNKNOWN
	
	return GameZone.combat_zone_for(index, false)
