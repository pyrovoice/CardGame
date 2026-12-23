extends RefCounted
class_name MatchPayment

## Match-owned service for handling card payment logic (gold costs + additional costs)
## This class manages all logic related to checking if cards can be paid for and actually paying for them

# Reference to the current game instance for accessing game state
var _game_ref: WeakRef
var current_game: MatchRuntime:
	get:
		return _game_ref.get_ref() as MatchRuntime if _game_ref else null

func set_game_context(runtime: MatchRuntime):
	"""Set the current game context for payment operations"""
	_game_ref = weakref(runtime)

func canPayCosts(costs: Array[Dictionary], source_card_data: CardData) -> bool:
	"""Check if costs can be paid - used for both card play and ability activation

	Args:
		costs: Array of cost dictionaries (e.g., from activation_costs or additional_costs)
		source_card_data: The card data with the costs
	"""
	if not current_game:
		return false
	var total_gold: int = 0
	for cost in costs:
		var cost_type = cost.get("type", "")
		match cost_type:
			"SacrificeAtLocation":
				if get_sacrifice_candidates(cost, source_card_data).size() < cost.get("count", 1):
					return false

			"Sacrifice":
				var target = cost.get("target", "")
				var count = cost.get("count", 1)

				if target == "Self":
					# Can always sacrifice self if the card is in play
					var source_zone = current_game.game_data.get_card_zone(source_card_data)
					var is_correct_controller_zone = GameZone.is_player_zone(source_zone) if source_card_data.playerControlled else GameZone.is_opponent_zone(source_zone)
					if not GameZone.is_in_play(source_zone) or not is_correct_controller_zone:
						return false
				else:
					# Check if there are enough valid cards to sacrifice based on the filter
					var controller_filter = "YouCtrl" if source_card_data.playerControlled else "OppCtrl"

					# Inject controller filter into each OR branch
					var target_filter: String
					if target == "":
						target_filter = controller_filter
					else:
						# Split by "/" (OR), inject controller into each, rejoin
						var or_branches = target.split("/")
						var filtered_branches: Array[String] = []
						for branch in or_branches:
							filtered_branches.append(controller_filter + "+" + branch)
						target_filter = "/".join(filtered_branches)

					var valid_count = current_game._matches_card_filter(target_filter).size()
					if valid_count < count:
						print("⚠️ Not enough valid cards to sacrifice (need ", count, ", found ", valid_count, ") for filter: ", target_filter)
						return false

			"PayMana":
				var amount = cost.get("amount", 0)
				total_gold += amount
				if not current_game.game_data.has_gold(total_gold, source_card_data):
					return false

			"Tap":
				var target = cost.get("target", "")
				# Legacy self-tap costs no longer restrict units.
				if target != "Self":
					print("❌ Unsupported tap target: ", target)
					return false

			_:
				print("❌ Unknown cost type: ", cost_type)
				return false

	return true

func get_activation_cost_options(ability: ActivatedAbility) -> Array[Array]:
	var options: Array[Array] = [ability.activation_costs]
	for alternative: Array in ability.alternative_activation_costs:
		var costs: Array[Dictionary] = []
		costs.assign(alternative)
		options.append(costs)
	return options

func canPayAnyActivationCost(ability: ActivatedAbility, source_card_data: CardData) -> bool:
	for cost_option in get_activation_cost_options(ability):
		if canPayCosts(cost_option, source_card_data):
			return true
	return false

func get_sacrifice_candidates(cost: Dictionary, source_card_data: CardData) -> Array[CardData]:
	"""Return matching cards from both Camps and combat rows at the source's location."""
	if not current_game:
		return []
	var location_index := GameZone.location_index_of(current_game.game_data.get_card_zone(source_card_data))
	if location_index < 0:
		return []
	var candidate_zones: Array[GameZone.e] = GameZone.zones_at_location(location_index)
	var in_location: Array[CardData] = []
	for zone in candidate_zones:
		in_location.append_array(current_game.game_data.get_cards_in_zone(zone))
	var matching_cards := current_game._matches_card_filter(cost.get("target", "Card"))
	var result: Array[CardData] = []
	for card_data in in_location:
		if card_data in matching_cards:
			result.append(card_data)
	return result

func canPayCard(card_data: CardData, destination_zone: GameZone.e = GameZone.e.UNKNOWN) -> bool:
	"""Check if the card is castable at the given destination, or at any valid destination."""
	if not card_data or not current_game:
		return false
	if card_data.current_zone == GameZone.e.EXTRA_DECK_PLAYER and (not card_data.is_extra_deck_slot or card_data.refresh_remaining > 0):
		return false

	if destination_zone != GameZone.e.UNKNOWN:
		return canMeetCastingConditions(card_data, destination_zone) \
			and _canPayCardForZone(card_data, destination_zone)

	if canMeetCastingConditions(card_data, GameZone.e.UNKNOWN) \
			and _canPayCardForZone(card_data, GameZone.e.UNKNOWN):
		return true

	for zone: GameZone.e in _combatZonesFor(card_data):
		if canMeetCastingConditions(card_data, zone) and _canPayCardForZone(card_data, zone):
			return true

	return false

func canPayCardAtBaseCost(card_data: CardData) -> bool:
	"""Castable ignoring any location-based discount (i.e. at its printed cost, wherever it ends up)"""
	if not card_data or not current_game:
		return false
	if card_data.current_zone == GameZone.e.EXTRA_DECK_PLAYER and (not card_data.is_extra_deck_slot or card_data.refresh_remaining > 0):
		return false
	if not _canPayCardForZone(card_data, GameZone.e.UNKNOWN):
		return false
	if canMeetCastingConditions(card_data, GameZone.e.UNKNOWN):
		return true
	for zone: GameZone.e in _combatZonesFor(card_data):
		if canMeetCastingConditions(card_data, zone):
			return true
	return false

func _canPayCardForZone(card_data: CardData, zone: GameZone.e) -> bool:
	"""Castability check for one specific destination zone (UNKNOWN = no location bonus considered)"""
	if _canAffordAt(card_data, [], zone):
		var cost_array = _convertAdditionalCostsToCostArray(card_data.additionalCosts, true)
		if cost_array.is_empty() or canPayCosts(cost_array, card_data):
			return true

	# Replace is an optional alternative casting method - try every valid target at this destination
	if hasReplaceOption(card_data):
		for cost_data in card_data.additionalCosts:
			if cost_data.get("cost_type", "") == "Replace":
				for target_data in getValidReplaceTargets(card_data, cost_data):
					if _canAffordAt(card_data, [target_data], zone):
						return true
				break

	return false

func _canAffordAt(card_data: CardData, selected_cards_data: Array[CardData], zone: GameZone.e) -> bool:
	if card_data.x_cost_count > 0:
		var budget: int = current_game.game_data.get_gold_pool(card_data).getValue()
		return maximum_affordable_x(card_data, budget, selected_cards_data, zone) >= 0
	var cost = calculateActualCost(card_data, selected_cards_data, zone)
	return current_game.game_data.has_gold(cost, card_data)

func _combatZonesFor(card_data: CardData) -> Array:
	if card_data.playerControlled:
		return [GameZone.e.COMBAT_PLAYER_1, GameZone.e.COMBAT_PLAYER_2, GameZone.e.COMBAT_PLAYER_3]
	return [GameZone.e.COMBAT_OPPONENT_1, GameZone.e.COMBAT_OPPONENT_2, GameZone.e.COMBAT_OPPONENT_3]

func _convertAdditionalCostsToCostArray(additional_costs: Array[Dictionary], skip_replace: bool = false) -> Array[Dictionary]:
	"""Convert additional costs (SacrificePermanent, Replace) to unified cost array format"""
	var costs: Array[Dictionary] = []

	for cost_data in additional_costs:
		var cost_type = cost_data.get("cost_type", "")

		# Skip Replace costs if requested (they're optional alternatives)
		if skip_replace and cost_type == "Replace":
			continue

		match cost_type:
			"SacrificePermanent":
				var sacrifice_cost = {
					"type": "Sacrifice",
					"target": cost_data.get("valid_card", "Card"),
					"count": cost_data.get("count", 1)
				}
				costs.append(sacrifice_cost)
			# Add more cost type conversions as needed

	return costs

func payCosts(costs: Array[Dictionary], source_card_data: CardData, pre_selections: MatchSelections.CardPlaySelections = null) -> Dictionary:
	"""Determine what costs need to be paid - returns info for game.gd to execute

	Args:
		costs: Array of cost dictionaries to pay
		source_card_data: The card data with the costs
		pre_selections: Optional pre-selected cards (e.g., sacrifice targets) to skip user selection

	Returns:
		Dictionary with:
			- success: bool - whether costs can be paid
			- cards_to_sacrifice: Array[CardData] - cards that need to be sacrificed
			- gold_to_pay: int - amount of gold to spend
	"""
	var result = {
		"success": false,
		"cards_to_sacrifice": [],
		"gold_to_pay": 0
	}

	if not current_game:
		return result

	for cost in costs:
		var cost_type = cost.get("type", "")
		match cost_type:
			"SacrificeAtLocation":
				var count: int = cost.get("count", 1)
				var candidates := get_sacrifice_candidates(cost, source_card_data)
				if pre_selections == null or pre_selections.sacrifice_targets.size() != count:
					return result
				for selected_card in pre_selections.sacrifice_targets:
					if selected_card not in candidates or selected_card in result.cards_to_sacrifice:
						return result
					result.cards_to_sacrifice.append(selected_card)

			"Sacrifice":
				var target = cost.get("target", "")
				var count = cost.get("count", 1)

				if target == "Self":
					print("🔥 Need to sacrifice ", source_card_data.cardName, " for cost")
					result.cards_to_sacrifice.append(source_card_data)
				else:
					# Check if we have pre-selected sacrifice targets
					if pre_selections != null and pre_selections.sacrifice_targets.size() > 0:
						print("🎯 Using pre-selected sacrifice targets (", pre_selections.sacrifice_targets.size(), " cards)")
						result.cards_to_sacrifice.append_array(pre_selections.sacrifice_targets)
					else:
						print("❌ No pre-selected sacrifice targets - game.gd should handle selection")
						return result

			"PayMana":
				var amount = cost.get("amount", 0)
				print("💰 Need to pay ", amount, " gold")
				result.gold_to_pay += amount

			"Tap":
				var target = cost.get("target", "")
				if target != "Self":
					print("❌ Unsupported tap target: ", target)
					return result

			_:
				print("❌ Unknown cost type: ", cost_type)
				return result

	result.success = true
	return result

func canPayCardData(card_data: CardData) -> bool:
	"""Check if player can pay for the card data's cost (gold + additional costs)"""
	if not card_data or not current_game:
		return false
	if card_data.current_zone == GameZone.e.EXTRA_DECK_PLAYER and (not card_data.is_extra_deck_slot or card_data.refresh_remaining > 0):
		return false
	# A positive minimum also needs the destination-aware Recycle/reduction
	# checks. Retain the legacy data-only policy for cards without a minimum.
	if card_data.min_x > 0:
		return canPayCard(card_data)

	# Check gold cost
	if not current_game.game_data.has_gold(card_data.goldCost, card_data):
		return false

	# Check additional costs
	if card_data.hasAdditionalCosts():
		return canPayAdditionalCosts(card_data)

	return true

func tryPayCard(card_data: CardData, selected_additional_cards_data: Array[CardData] = [], destination_zone: GameZone.e = GameZone.e.UNKNOWN, x_value: int = 0) -> Dictionary:
	"""Calculate payment requirements for a card (gold + additional costs)

	Returns Dictionary with:
		- success: bool
		- gold_cost: int
		- cards_to_sacrifice: Array[CardData]
	"""
	var result = {
		"success": false,
		"gold_cost": 0,
		"cards_to_sacrifice": []
	}

	if not card_data or not current_game:
		return result
	if not is_valid_paid_x(card_data, x_value):
		push_warning("Invalid X value for " + card_data.cardName)
		return result
	var recycle_count: int = recycle_x_multiplier(card_data) * x_value
	if recycle_count > 0 and recycle_count > recycle_candidates(card_data, destination_zone).size():
		return result

	# Calculate the actual gold cost (every applicable cost reduction stacks - Replace, CastDiscount, etc.)
	var gold_cost = calculateActualCost(card_data, selected_additional_cards_data, destination_zone, x_value)

	# Check if we can afford it
	if not current_game.game_data.has_gold(gold_cost, card_data):
		var current_gold = current_game.game_data.get_gold_pool(card_data).getValue()
		print("❌ Not enough gold! Need: ", gold_cost, " Have: ", current_gold)
		return result

	result.gold_cost = gold_cost
	result.cards_to_sacrifice = selected_additional_cards_data.duplicate()
	result.success = true

	return result

func calculateActualCost(card_data: CardData, selected_cards_data: Array[CardData] = [], destination_zone: GameZone.e = GameZone.e.UNKNOWN, x_value: int = 0) -> int:
	"""Calculate the actual cost by summing every applicable cost-reduction modifier
	(Replace, CastDiscount, and any future reduction types) so they compose additively."""
	if not card_data:
		return 0

	return max(0, card_data.goldCost + card_data.x_cost_count * x_value \
		- _total_cost_reduction(card_data, selected_cards_data, destination_zone))

## Bounds apply only to casts paying costs, never to free/admin casts.
func is_valid_paid_x(card: CardData, x: int) -> bool:
	return card != null and x >= card.min_x \
		and (card.x_cost_count > 0 or x == 0) \
		and (card.max_x < 0 or x <= card.max_x)

## Returns -1 when no legal paid X can be afforded (including Recycle costs).
func maximum_affordable_x(card: CardData, budget: int, selected: Array[CardData], destination: GameZone.e, general: bool = false) -> int:
	if not card or card.x_cost_count <= 0:
		return -1
	var reduction: int = _general_cost_reduction(card) if general else _total_cost_reduction(card, selected, destination)
	var available: int = maxi(0, budget) - card.goldCost + reduction
	if available < 0:
		return -1
	var maximum: int = available / card.x_cost_count
	if card.max_x >= 0:
		maximum = mini(maximum, card.max_x)
	var multiplier: int = recycle_x_multiplier(card)
	if multiplier > 0:
		maximum = mini(maximum, recycle_candidates(card, destination, general).size() / multiplier)
	return maximum if maximum >= card.min_x else -1

func recycle_x_multiplier(card: CardData) -> int:
	var total: int = 0
	for cost: Dictionary in card.additionalCosts:
		if cost.get("cost_type", "") == "Recycle":
			total += int(cost.get("x_multiplier", 0))
	return total

func has_recycle_cost(card: CardData) -> bool:
	for cost: Dictionary in card.additionalCosts:
		if cost.get("cost_type", "") == "Recycle":
			return true
	return false

func recycle_candidates(card: CardData, destination: GameZone.e, general: bool = false) -> Array[CardData]:
	var result: Array[CardData] = []
	if not current_game or not card:
		return result
	if general and current_game.game_data.get_card_zone(card) == GameZone.e.UNKNOWN:
		return current_game.game_data.get_cards_for_effect(GameZone.e.GRAVEYARD_OPPONENT, null, false)
	var old_location: int = card.casting_location
	var old_general: bool = card.played_by_general
	card.casting_location = current_game.casting._cast_location(card, destination)
	card.played_by_general = general
	var graveyard: GameZone.e = GameZone.e.GRAVEYARD_PLAYER if card.playerControlled else GameZone.e.GRAVEYARD_OPPONENT
	for candidate: CardData in current_game.game_data.get_cards_for_effect(
			graveyard, card, null, [current_game.game_data.get_card_zone(card)]):
		var origin: GameZone.e = current_game.game_data.get_card_zone(candidate)
		if candidate not in result and origin in [graveyard, GameZone.e.EXILE_PLAYER, GameZone.e.EXILE_OPPONENT]:
			result.append(candidate)
	card.casting_location = old_location
	card.played_by_general = old_general
	return result

## Validate selected non-Recycle costs before any part of a Recycle payment.
func validate_recycle_cast_selections(card: CardData, selections: MatchSelections.CardPlaySelections) -> bool:
	if selections.replace_target:
		if not hasReplaceOption(card) or not isValidReplaceTarget(card, selections.replace_target) \
				or selections.replace_target.playerControlled != card.playerControlled \
				or not GameZone.is_in_play(current_game.game_data.get_card_zone(selections.replace_target)):
			return false
	var requirements: Array[Dictionary] = []
	for cost: Dictionary in card.additionalCosts:
		if cost.get("cost_type", "") != "SacrificePermanent":
			continue
		var needed: int = int(cost.get("count", 1))
		var filter: String = cost.get("valid_card", "Card")
		if needed < 0:
			return false
		for _index: int in range(needed):
			requirements.append({"valid_card": filter})
	if requirements.size() != selections.sacrifice_targets.size():
		return false
	var unique: Array[CardData] = []
	for selected: CardData in selections.sacrifice_targets:
		if not selected or selected in unique or selected == selections.replace_target \
				or not GameZone.is_in_play(current_game.game_data.get_card_zone(selected)) \
				or selected.playerControlled != card.playerControlled:
			return false
		unique.append(selected)
	return _match_sacrifice_requirements(requirements, unique, 0)

func _match_sacrifice_requirements(requirements: Array[Dictionary], candidates: Array[CardData], index: int) -> bool:
	if index == requirements.size():
		return true
	for candidate: CardData in candidates:
		if GameUtility.card_data_matches_requirement(candidate, requirements[index]):
			var remaining: Array[CardData] = candidates.duplicate()
			remaining.erase(candidate)
			if _match_sacrifice_requirements(requirements, remaining, index + 1):
				return true
	return false

## General payments retain their existing printed-cost policy except for the
## explicit, controller-wide fight-win reduction.
func calculate_general_cost(card: CardData, x_value: int) -> int:
	return maxi(0, card.goldCost + card.x_cost_count * x_value - _general_cost_reduction(card))

func _general_cost_reduction(card: CardData) -> int:
	var total: int = 0
	for cost: Dictionary in card.additionalCosts:
		if current_game and cost.get("cost_type", "") == "CostReduction" \
				and cost.get("amount_formula", "") == "FightsWonThisTurn":
			total += current_game.game_data.fights_won_this_turn(card.playerControlled)
	return total

func _total_cost_reduction(card: CardData, selected: Array[CardData], destination: GameZone.e) -> int:
	var total: int = 0
	for cost: Dictionary in card.additionalCosts:
		total += _calculateCostReduction(cost, card, selected, destination)
	return total

func _calculateCostReduction(cost_data: Dictionary, card_data: CardData, selected_cards_data: Array[CardData], destination_zone: GameZone.e) -> int:
	"""How much a single additional-cost entry reduces this card's gold cost, or 0 if inapplicable"""
	match cost_data.get("cost_type", ""):
		"Replace":
			var replace_target = findReplaceTarget(card_data, selected_cards_data)
			if not replace_target:
				return 0
			return _calculateReplaceReduction(cost_data, replace_target)
		"CastDiscount":
			return _calculateCastDiscountReduction(cost_data, card_data, destination_zone)
		"CostReduction":
			if current_game and cost_data.get("amount_formula", "") == "FightsWonThisTurn":
				return current_game.game_data.fights_won_this_turn(card_data.playerControlled)
			return 0
		_:
			return 0

func _calculateReplaceReduction(cost_data: Dictionary, replacement_target_data: CardData) -> int:
	var reduction = replacement_target_data.goldCost
	var valid_card_alt_filter = cost_data.get("valid_card_alt", "")
	if valid_card_alt_filter != "":
		var single_target: Array[CardData] = [replacement_target_data]
		if _get_matching_cards_in_pool(valid_card_alt_filter, single_target).size() > 0:
			reduction += cost_data.get("add_reduction", 0)
	return reduction

func _calculateCastDiscountReduction(cost_data: Dictionary, card_data: CardData, destination_zone: GameZone.e) -> int:
	if GameZone.location_index_of(destination_zone) < 0:
		return 0
	if not current_game or not _location_has_no_friendly_creatures(destination_zone, card_data):
		return 0
	return int(cost_data.get("amount", 1))

func _location_has_no_friendly_creatures(zone: GameZone.e, card_data: CardData) -> bool:
	for location_zone: GameZone.e in GameZone.zones_at_location(GameZone.location_index_of(zone)):
		for creature: CardData in current_game.game_data.get_cards_in_zone(location_zone):
			if creature.playerControlled == card_data.playerControlled and creature.hasType(CardData.CardType.CREATURE):
				return false
	return true

func hasCastDiscount(card_data: CardData) -> bool:
	"""Whether this card has a CastDiscount additional cost (used to decide whether to check combat zones)"""
	for cost_data in card_data.additionalCosts:
		if cost_data.get("cost_type", "") == "CastDiscount":
			return true
	return false

func castDiscountAppliesAt(card_data: CardData, zone: GameZone.e) -> bool:
	"""Whether playing card_data to this specific combat zone would grant its CastDiscount"""
	for cost_data in card_data.additionalCosts:
		if cost_data.get("cost_type", "") == "CastDiscount":
			return _calculateCastDiscountReduction(cost_data, card_data, zone) > 0
	return false

func findReplaceTarget(card_data: CardData, selected_cards_data: Array[CardData]) -> CardData:
	"""Find the Replace target among selected cards"""
	if not card_data or selected_cards_data.is_empty():
		return null

	# Check if card has Replace option
	for cost_data in card_data.additionalCosts:
		if cost_data.get("cost_type", "") == "Replace":
			var valid_targets = getValidReplaceTargets(card_data, cost_data)

			# Find which selected card is a valid Replace target
			for selected_card_data in selected_cards_data:
				if selected_card_data in valid_targets:
					return selected_card_data
			break

	return null

func _get_matching_cards_in_pool(filter: String, card_pool: Array[CardData]) -> Array[CardData]:
	"""Filter a specific card pool using game's global card filter matcher."""
	var matching_cards: Array[CardData] = []
	if not current_game or card_pool.is_empty():
		return matching_cards

	for card_data in current_game._matches_card_filter(filter):
		if card_data in card_pool:
			matching_cards.append(card_data)

	return matching_cards

func isValidReplaceTarget(card: CardData, replace_target_data: CardData) -> bool:
	"""Check if a specific card is a valid Replace target for the given card"""
	if not card or not replace_target_data:
		return false

	# Check if card has Replace option and validate the target directly
	for cost_data in card.additionalCosts:
		if cost_data.get("cost_type", "") == "Replace":
			var single_target: Array[CardData] = [replace_target_data]

			# Check primary valid targets
			var valid_card_filter = cost_data.get("valid_card", "")
			if valid_card_filter != "" and _get_matching_cards_in_pool(valid_card_filter, single_target).size() > 0:
				return true

			# Check alternative valid targets
			var valid_card_alt_filter = cost_data.get("valid_card_alt", "")
			if valid_card_alt_filter != "" and _get_matching_cards_in_pool(valid_card_alt_filter, single_target).size() > 0:
				return true

			break

	return false

func canPayAdditionalCosts(cardData: CardData) -> bool:
	var additional_costs = cardData.additionalCosts
	for i in range(additional_costs.size()):
		var cost_data = additional_costs[i]
		var can_pay = canPaySingleAdditionalCost(cost_data, cardData.playerControlled)
		if not can_pay:
			return false

	return true

func canPayNonReplaceAdditionalCosts(cardData: CardData) -> bool:
	"""Check if player can pay additional costs, excluding Replace costs which are optional alternatives"""
	var additional_costs = cardData.additionalCosts
	for i in range(additional_costs.size()):
		var cost_data = additional_costs[i]
		var cost_type = cost_data.get("cost_type", "")

		# Skip Replace costs - they're optional alternatives, not required costs
		if cost_type == "Replace":
			continue

		var can_pay = canPaySingleAdditionalCost(cost_data, cardData.playerControlled)
		if not can_pay:
			return false

	return true

func canPaySingleAdditionalCost(cost_data: Dictionary, playerSide = true) -> bool:
	"""Check if player can pay a single additional cost"""
	var cost_type = cost_data.get("cost_type", "")

	match cost_type:
		"SacrificePermanent":
			return canSacrificePermanents(cost_data, playerSide)
		"Replace":
			return canUseReplace(cost_data, playerSide)
		"CastDiscount", "CostReduction", "Recycle":
			return true
		_:
			print("  Unknown additional cost type: ", cost_type)
			return false

func canSacrificePermanents(cost_data: Dictionary, playerSide = true) -> bool:
	"""Check if player can sacrifice the required permanents"""
	# Defensive check: ensure this method is called with the correct cost type
	if cost_data.get("cost_type", "") != "SacrificePermanent":
		print("    ERROR: canSacrificePermanents called with wrong cost_type: ", cost_data.get("cost_type", ""))
		return false

	if not current_game:
		print("    ERROR: current_game is null")
		return false

	var required_count = cost_data.get("count", 1)
	var valid_card_filter = cost_data.get("valid_card", "Card")

	# Get all cards the player controls from GameData
	var available_cards_data: Array[CardData] = []
	if playerSide:
		available_cards_data = current_game.game_data.get_player_controlled_cards()
	else:
		available_cards_data = current_game.game_data.get_opponent_controlled_cards()

	# Count valid cards
	return _get_matching_cards_in_pool(valid_card_filter, available_cards_data).size() >= required_count

func canUseReplace(cost_data: Dictionary, playerSide = true) -> bool:
	"""Check if player can use Replace (has valid targets for replacement)"""
	# Defensive check: ensure this method is called with the correct cost type
	if cost_data.get("cost_type", "") != "Replace":
		print("    ERROR: canUseReplace called with wrong cost_type: ", cost_data.get("cost_type", ""))
		return false

	if not current_game:
		print("    ERROR: current_game is null")
		return false

	# Get all cards the player controls from GameData
	var available_cards_data: Array[CardData] = []
	if playerSide:
		available_cards_data = current_game.game_data.get_player_controlled_cards()
	else:
		available_cards_data = current_game.game_data.get_opponent_controlled_cards()

	# Check primary valid targets
	var valid_card_filter = cost_data.get("valid_card", "")
	if valid_card_filter != "" and _get_matching_cards_in_pool(valid_card_filter, available_cards_data).size() > 0:
		return true

	# Check alternative valid targets
	var valid_card_alt_filter = cost_data.get("valid_card_alt", "")
	if valid_card_alt_filter != "" and _get_matching_cards_in_pool(valid_card_alt_filter, available_cards_data).size() > 0:
		return true

	# No valid targets found
	return false

func payAdditionalCosts(additional_costs: Array[Dictionary], selected_cards_data: Array[CardData] = []) -> Array[CardData]:
	"""Determine which cards need to be sacrificed for additional costs

	Returns Array[CardData] of cards to sacrifice (game.gd handles actual movement)
	"""
	var cards_to_sacrifice: Array[CardData] = []

	# selected_cards_data is assumed to contain cards for a single cost type flow:
	# either Replace targets or SacrificePermanent targets, never both.
	for cost_data in additional_costs:
		var cost_type = cost_data.get("cost_type", "")
		if cost_type == "Replace":
			for card_data in selected_cards_data:
				if card_data and card_data not in cards_to_sacrifice:
					cards_to_sacrifice.append(card_data)
		elif cost_type == "SacrificePermanent":
			var sacrifice_cards = getSacrificeCards(cost_data, selected_cards_data)
			cards_to_sacrifice.append_array(sacrifice_cards)

	return cards_to_sacrifice

func getSacrificeCards(cost_data: Dictionary, selected_cards_data: Array[CardData]) -> Array[CardData]:
	"""Get cards to sacrifice from selected cards"""
	var result: Array[CardData] = []
	var required_count = cost_data.get("count", 1)

	for card_data in selected_cards_data:
		result.append(card_data)
		if result.size() >= required_count:
			break

	return result

func findReplaceTargetsInCards(selected_cards_data: Array[CardData]) -> Array[CardData]:
	"""Find Replace targets among selected cards (used when we don't have the casting card context)"""
	var replace_targets: Array[CardData] = []

	# Look for cards that could be Replace targets
	# This is a heuristic since we don't have the casting card context here
	for card_data in selected_cards_data:
		if card_data:
			# Check if this card has the typical characteristics of a Replace target
			# (creature, reasonable cost, player controlled)
			if (card_data.hasType(CardData.CardType.CREATURE) and
				card_data.playerControlled and
				card_data.goldCost <= 5): # Reasonable cost range
				replace_targets.append(card_data)

	return replace_targets

func isCardCastable(card_data: CardData, destination_zone: GameZone.e = GameZone.e.UNKNOWN) -> bool:
	"""Check if a card can be cast (affordable including additional costs)"""
	if not card_data:
		return false

	# Use the same logic as canPayCard for consistency
	return canPayCard(card_data, destination_zone)

func isCardDataCastable(card_data: CardData) -> bool:
	"""Check if a card data can be cast (affordable including additional costs)"""
	if not card_data:
		return false

	# Use the same logic as canPayCardData for consistency
	return canPayCardData(card_data)

func hasReplaceOption(card_data: CardData) -> bool:
	"""Check if a card has Replace as an alternative casting option"""
	if not card_data:
		return false

	for cost_data in card_data.additionalCosts:
		if cost_data.get("cost_type", "") == "Replace":
			return canUseReplace(cost_data, card_data.playerControlled)

	return false

func canMeetCastingConditions(card_data: CardData, destination_zone: GameZone.e = GameZone.e.UNKNOWN) -> bool:
	"""Check if all casting conditions for the card are met

	Casting conditions are filter strings (e.g., "YouCtrl+Grown-up") that must be satisfied
	for the card to be castable. Unlike costs, these don't consume resources.
	"""
	if not card_data or not current_game:
		return false

	if not card_data.hasCastingConditions():
		return true  # No conditions means always satisfied

	# Check each condition - ALL must be met
	for condition in card_data.getCastingConditions():
		if condition.begins_with("InPlayCount"):
			if not _meets_in_play_count_condition(condition, card_data):
				return false
			continue
		if condition.begins_with("LocationDanger>=") or condition.begins_with("LocationCount>=") or condition.begins_with("LocationCount<="):
			if not _meets_location_casting_condition(condition, card_data, destination_zone):
				return false
			continue
		var matching_cards = current_game._matches_card_filter(condition)
		if matching_cards.is_empty():
			return false  # Condition not met

	return true  # All conditions met

func _meets_in_play_count_condition(condition: String, card_data: CardData) -> bool:
	const PREFIX: String = "InPlayCount<="
	if not condition.begins_with(PREFIX):
		push_warning("Invalid in-play count casting condition: " + condition)
		return false
	var parts: PackedStringArray = condition.substr(PREFIX.length()).split(":", true, 1)
	if parts.size() != 2 or not parts[0].is_valid_int() or int(parts[0]) < 0 or not CardFilter.is_valid(parts[1]):
		push_warning("Invalid in-play count casting condition: " + condition)
		return false
	var pool: Array[CardData] = current_game.game_data.get_cards_in_play()
	pool.erase(card_data)
	return CardFilter.select(parts[1], pool, card_data).size() <= int(parts[0])

func _meets_location_casting_condition(condition: String, card_data: CardData, destination_zone: GameZone.e) -> bool:
	var location_index: int = GameZone.location_index_of(destination_zone)
	if location_index < 0:
		location_index = card_data.last_battlefield_location
	if location_index < 0 or location_index >= current_game.game_data.combatLocationDatas.size():
		return false
	var location: CombatLocationData = current_game.game_data.get_combat_location(location_index)
	var danger_prefix: String = "LocationDanger>="
	if condition.begins_with(danger_prefix):
		var threshold_text: String = condition.substr(danger_prefix.length())
		if not threshold_text.is_valid_int():
			push_warning("Invalid location casting condition: " + condition)
			return false
		return location.get_total_danger() >= int(threshold_text)
	var at_most: bool = condition.begins_with("LocationCount<=")
	var prefix: String = "LocationCount<=" if at_most else "LocationCount>="
	var count_parts: PackedStringArray = condition.trim_prefix(prefix).split(":", at_most, 1)
	if count_parts.size() != 2 or not count_parts[0].is_valid_int() or count_parts[1].is_empty() \
			or (at_most and (int(count_parts[0]) < 0 or not CardFilter.is_valid(count_parts[1]))):
		push_warning("Invalid location casting condition: " + condition)
		return false
	var cards: Array[CardData] = []
	for zone: GameZone.e in GameZone.zones_at_location(location_index):
		cards.append_array(current_game.game_data.get_cards_in_zone(zone))
	var count: int = CardFilter.select(count_parts[1], cards, card_data).size()
	return count <= int(count_parts[0]) if at_most else count >= int(count_parts[0])

func calculateReplaceCost(card_data: CardData, replacement_target_data: CardData) -> int:
	"""Calculate the final cost when using Replace with the given target (Replace reduction only,
	use calculateActualCost() directly if other reductions like CastDiscount also apply)"""
	if not card_data or not replacement_target_data:
		return card_data.goldCost if card_data else 0

	for cost_data in card_data.additionalCosts:
		if cost_data.get("cost_type", "") == "Replace":
			var reduction = _calculateReplaceReduction(cost_data, replacement_target_data)
			return max(0, card_data.goldCost - reduction)

	return card_data.goldCost

func getValidReplaceTargets(card_data: CardData, replace_cost_data: Dictionary) -> Array[CardData]:
	"""Get all valid targets for Replace mechanic using provided Replace cost data"""
	var valid_targets: Array[CardData] = []

	if not card_data or not current_game:
		return valid_targets

	# Query game_data for controlled cards
	var available_cards_data: Array[CardData] = []
	if card_data.playerControlled:
		available_cards_data = current_game.game_data.get_player_controlled_cards()
	else:
		available_cards_data = current_game.game_data.get_opponent_controlled_cards()

	# Add primary valid targets using unified filter
	var valid_card_filter = replace_cost_data.get("valid_card", "")
	if valid_card_filter != "":
		var primary_targets = _get_matching_cards_in_pool(valid_card_filter, available_cards_data)
		valid_targets.append_array(primary_targets)

	# Add alternative valid targets using unified filter
	var valid_card_alt_filter = replace_cost_data.get("valid_card_alt", "")
	if valid_card_alt_filter != "":
		var alt_targets = _get_matching_cards_in_pool(valid_card_alt_filter, available_cards_data)
		for target in alt_targets:
			if target not in valid_targets:
				valid_targets.append(target)

	return valid_targets
