extends RefCounted
class_name OpponentAI

var _game_ref: WeakRef
var game: MatchRuntime:
	get:
		return _game_ref.get_ref() as MatchRuntime
var _general_turn: int = -1
var _general_used_names: Dictionary = {}
var _general_cast_count: int = 0
var _recycle_failure_turn: int = -1
var _recycle_failures: Dictionary = {}
var _recycle_general_failures: Dictionary = {}

func _init(game_instance: MatchRuntime):
	_game_ref = weakref(game_instance)
	game_instance.game_data.game_reset.connect(_reset_general_usage)
	game_instance.game_data.game_reset.connect(_reset_recycle_failures)

func _reset_recycle_failures() -> void:
	_recycle_failure_turn = -1
	_recycle_failures.clear()
	_recycle_general_failures.clear()

func _refresh_recycle_failures() -> void:
	if _recycle_failure_turn != game.game_data.current_turn.value:
		_reset_recycle_failures()
		_recycle_failure_turn = game.game_data.current_turn.value

func _exclude_failed_recycle_cast(card: CardData, general: bool = false) -> void:
	# Reuse the turn-scoped failure cache for MinX casts as well: a failed
	# additional cost must not leave the same otherwise-affordable card retrying.
	_refresh_recycle_failures()
	if general:
		_recycle_general_failures[card.cardName] = true
	else:
		_recycle_failures[card] = true
	push_warning("OpponentAI: excluding failed Recycle/MinX-cost cast for this turn: " + card.cardName)

func _reset_general_usage() -> void:
	_general_turn = -1
	_general_used_names.clear()
	_general_cast_count = 0

func _refresh_general_usage() -> void:
	if _general_turn != game.game_data.current_turn.value:
		_reset_general_usage()
		_general_turn = game.game_data.current_turn.value

func pay_for_general_card(card: CardData, chosen_x: int = -1) -> bool:
	_refresh_general_usage()
	var is_free: bool = card.has_keyword("Free")
	if (not is_free and _general_cast_count >= 2) or _general_used_names.has(card.cardName):
		return false
	var allocation: Array[int] = _get_general_card_allocation(card, card.x_value if chosen_x < 0 else chosen_x)
	if allocation.is_empty():
		return false
	for index: int in range(allocation.size()):
		var lieutenant: LieutenantData = game.game_data.lieutenant_datas[index]
		lieutenant.gold.setValue(lieutenant.gold.getValue() - allocation[index])
	_general_used_names[card.cardName] = true
	if not is_free:
		_general_cast_count += 1
	return true

func execute_main_phase() -> void:
	"""General responses resolve in shared-limit windows before and after all Lieutenants."""
	if not game.game_data or game.is_gameplay_cancelled():
		return

	await _execute_general_responses()
	if game.is_gameplay_cancelled():
		return
	
	for lieutenant in game.game_data.lieutenant_datas:
		await _execute_lieutenant_main_phase(lieutenant)
		if game.is_gameplay_cancelled():
			return
	
	await _execute_general_responses("AfterLieutenants")
	if game.is_gameplay_cancelled():
		return

	print("=== All Lieutenants finished their main phase ===")

func _execute_general_responses(timing: String = "BeforeLieutenants") -> void:
	var encounter: EncounterDeckList = game.game_data.encounter_deck_list
	if not encounter or not encounter.general_deck:
		return
	var deck: DeckList = encounter.general_deck
	_refresh_general_usage()
	_refresh_recycle_failures()
	for template: CardData in deck.deck_cards:
		if game.is_gameplay_cancelled():
			return
		if not template:
			continue
		if template.general_timing not in ["BeforeLieutenants", "AfterLieutenants"]:
			push_error("OpponentAI: invalid GeneralTiming '%s' on %s" % [template.general_timing, template.cardName])
			continue
		if template.general_timing != timing:
			continue
		var is_free: bool = template.has_keyword("Free")
		if not is_free and _general_cast_count >= 2:
			continue
		if _general_used_names.has(template.cardName):
			continue
		if _recycle_general_failures.has(template.cardName):
			continue
		var target_zone: GameZone.e = GameZone.e.UNKNOWN
		var candidates: Array[GameZone.e] = []
		for location_index: int in range(game.game_data.combatLocationDatas.size()):
			var candidate_zone: GameZone.e = GameZone.combat_zone_for(location_index, false)
			if not game.payment.canMeetCastingConditions(template, candidate_zone):
				continue
			candidates.append(candidate_zone)
		if not candidates.is_empty():
			target_zone = candidates.pick_random() if template.location_choice == "Random" else candidates[0]
			if template.location_choice == "Strongest":
				# General copies are opponent-controlled. Compare only eligible
				# locations, retaining the first on ties (including all-zero power).
				var strongest_strength: int = game.game_data.get_location_strength(GameZone.location_index_of(target_zone), false)
				for candidate_zone: GameZone.e in candidates:
					var strength: int = game.game_data.get_location_strength(GameZone.location_index_of(candidate_zone), false)
					if strength > strongest_strength:
						strongest_strength = strength
						target_zone = candidate_zone
		if target_zone == GameZone.e.UNKNOWN:
			continue
		if template.min_x > 0:
			var budget: int = 0
			for lieutenant: LieutenantData in game.game_data.lieutenant_datas:
				budget += maxi(0, lieutenant.gold.getValue())
			if game.payment.maximum_affordable_x(template, budget, [], target_zone, true) < 0:
				continue
		var allocation: Array[int] = _get_general_card_allocation(template)
		if allocation.is_empty():
			continue

		# Each response is a copy from the persistent template deck, not a consumed
		# card or a separate General gold pool.
		var response: CardData = game.createCardData(template, GameZone.e.HAND_COMMANDER, false)
		if not response:
			continue
		var cast_success: bool = await game.casting.play_general(response, target_zone)
		if not cast_success and not game.is_gameplay_cancelled() \
				and (game.payment.has_recycle_cost(response) or response.min_x > 0):
			_exclude_failed_recycle_cast(response, true)
		if not cast_success and response.current_zone == GameZone.e.HAND_COMMANDER:
			game.unregister_card_abilities(response)
			if game.game_data.destroy_card(response):
				game.presentation.destroy_card(response)
		if game.is_gameplay_cancelled():
			return

func _get_general_card_allocation(card: CardData, x_value: int = -1) -> Array[int]:
	var paid_x: int = card.min_x if x_value == -1 else x_value
	if not game.payment.is_valid_paid_x(card, paid_x):
		return []
	var cost: int = game.payment.calculate_general_cost(card, paid_x)
	if cost == 0:
		var allocation: Array[int] = []
		for _lieutenant: LieutenantData in game.game_data.lieutenant_datas:
			allocation.append(0)
		return allocation
	return _get_general_budget_allocation(cost)

func _get_general_budget_allocation(response_cost: int) -> Array[int]:
	var lieutenants: Array[LieutenantData] = game.game_data.lieutenant_datas
	var allocation: Array[int] = []
	var available: int = 0
	for lieutenant: LieutenantData in lieutenants:
		allocation.append(0)
		available += maxi(lieutenant.gold.getValue(), 0)
	if response_cost <= 0 or available < response_cost:
		return []

	# Reserve one from each location that can contribute, in location order.
	var remaining: int = response_cost
	for index: int in range(lieutenants.size()):
		if remaining == 0:
			break
		if lieutenants[index].gold.getValue() > 0:
			allocation[index] = 1
			remaining -= 1

	# Cover any shortfall from the largest remaining budget. Strict greater-than
	# preserves location order as the deterministic tie-breaker.
	while remaining > 0:
		var largest_index: int = -1
		var largest_remaining: int = 0
		for index: int in range(lieutenants.size()):
			var budget_remaining: int = lieutenants[index].gold.getValue() - allocation[index]
			if budget_remaining > largest_remaining:
				largest_remaining = budget_remaining
				largest_index = index
		if largest_index < 0:
			return []
		allocation[largest_index] += 1
		remaining -= 1
	return allocation

func _execute_lieutenant_main_phase(lieutenant: LieutenantData):
	"""Spend a single Lieutenant's turn budget (its own gold pool, refilled to the danger level at turn start) casting cards from its own hand"""
	print("💰 ", lieutenant.role, " budget: ", lieutenant.gold.getValue())
	
	var cards_cast = 0
	var loopCount = 20
	var hand_cards = _get_lieutenant_hand_cards(lieutenant)
	while hand_cards.size() > 0 and loopCount > 0:
		if game.is_gameplay_cancelled():
			return
		loopCount -= 1
		# Find castable cards within budget
		var castable_cards = _get_castable_cards(hand_cards, _get_lieutenant_combat_zone(lieutenant))
		if lieutenant.gold.getValue() <= 0:
			castable_cards = castable_cards.filter(_can_cast_without_budget)
		
		if castable_cards.is_empty():
			print("🚫 ", lieutenant.role, ": no more castable cards within budget (", lieutenant.gold.getValue(), ")")
			break
		
		# Choose a random castable card
		var card_to_cast = castable_cards[randi() % castable_cards.size()]
		
		var dest_zone: GameZone.e = _get_lieutenant_combat_zone(lieutenant)
		if dest_zone == GameZone.e.UNKNOWN:
			print("🚫 No available target location for ", card_to_cast.cardName)
			hand_cards.erase(card_to_cast)
			continue
		
		var cast_success: bool = await game.tryPlayCard(card_to_cast, dest_zone)
		if game.is_gameplay_cancelled():
			return
		if not cast_success and (game.payment.has_recycle_cost(card_to_cast) or card_to_cast.min_x > 0):
			_exclude_failed_recycle_cast(card_to_cast)
		
		# Update the hand cards list
		hand_cards = _get_lieutenant_hand_cards(lieutenant)
		cards_cast += 1
	
	print("=== ", lieutenant.role, " cast ", cards_cast, " cards ===")

func _get_lieutenant_hand_cards(lieutenant: LieutenantData) -> Array[CardData]:
	"""Get all cards in this Lieutenant's own hand"""
	return game.game_data.get_cards_in_zone(lieutenant.hand_zone).duplicate()

func _can_cast_without_budget(card: CardData) -> bool:
	if card.x_cost_count > 0:
		return true
	if game.game_data.fights_won_this_turn(card.playerControlled) > 0:
		for cost: Dictionary in card.additionalCosts:
			if cost.get("cost_type", "") == "CostReduction" and cost.get("amount_formula", "") == "FightsWonThisTurn":
				return true
	return false

func _get_castable_cards(hand_cards: Array[CardData], destination: GameZone.e) -> Array[CardData]:
	"""Get all cards from a Lieutenant's hand that can be cast within its remaining gold pool"""
	var castable: Array[CardData] = []
	_refresh_recycle_failures()
	
	for card: CardData in hand_cards:
		if _recycle_failures.has(card):
			continue
		if card.x_cost_count > 0:
			var budget: int = game.game_data.get_gold_pool(card).getValue()
			if game.payment.maximum_affordable_x(card, budget, [], destination) < 0:
				continue
		var cost: int = game.payment.calculateActualCost(card, [], destination)
		if game.game_data.has_gold(cost, card) and game.payment.canMeetCastingConditions(card, destination):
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
