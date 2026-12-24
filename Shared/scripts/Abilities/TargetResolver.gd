extends RefCounted
class_name TargetResolver

const TARGETS: Array[String] = ["Self", "All"]

## Resolves targets for ability effects based on targeting parameters
## Handles ValidCards, Target specifications, and filtering

static func resolve_targets(parameters: Dictionary, source_card_data: CardData, game_context: MatchRuntime) -> Array[CardData]:
	"""
	Resolve targets for an ability effect based on parameters.
	
	@param parameters: Dictionary containing targeting info:
		- Target: String - Target specification ("Self", "All", etc.)
		- ValidCards: String - Card filter ("Creature.YouCtrl", etc.)
		- ValidTargets: String - Alternative to ValidCards
		- Targets: Array - Pre-selected targets (CardData if already resolved)
	@param source_card_data: CardData - The card creating the effect
	@param game_context: MatchRuntime - The game context
	@return: Array - Resolved target cards (CardData for pre-selected, Card for resolved)
	"""
	
	# Check if targets are already pre-resolved (now CardData)
	var preselected_targets = parameters.get("Targets", [])
	if not preselected_targets.is_empty():
		return preselected_targets
	
	# Parse target specification
	var target_spec = parameters.get("Target", "")
	var valid_cards = parameters.get("ValidCards", parameters.get("ValidTargets", parameters.get("ValidCard", "Any")))
	
	# Handle special target specifications
	match target_spec:
		"Self":
			return _resolve_self_target(source_card_data)
		"All":
			return find_valid_cards(valid_cards, game_context, source_card_data)
		"":
			# No target spec - use ValidCards/ValidTargets to find all matching
			if valid_cards != "Any" or (parameters.has("ValidCards") \
					and not str(parameters.get("Choice", "")).is_empty()):
				return find_valid_cards(valid_cards, game_context, source_card_data)
			else:
				return []
		_:
			print("⚠️ Unknown target specification: ", target_spec)
			return []

static func _resolve_self_target(source_card_data: CardData) -> Array[CardData]:
	"""Resolve 'Self' target to the source card (returns CardData for consistency)"""
	return [source_card_data]

static func find_valid_cards(condition: String, game_context: MatchRuntime, source: CardData = null) -> Array[CardData]:
	"""
	Find all cards matching the given condition.
	
	@param condition: String - Filter condition (e.g., "Creature.YouCtrl", "Card.Other+Goblin")
	@param game_context: MatchRuntime - The game context
	@return: Array[CardData] - CardData instances matching the condition
	"""
	return CardFilter.select(condition, game_context.game_data.get_cards_in_play(), source)

static func is_valid_card_data_for_condition(card_data: CardData, condition: String, source: CardData = null) -> bool:
	"""
	Check if a CardData matches the given condition string.
	
	Supported formats:
	- "Creature" - Must be a creature
	- "Creature.YouCtrl" - Must be a creature you control
	- "Card.Other+Goblin" - Must not be Self and must be a Goblin
	- "Spell" - Must be a spell
	"""
	return card_data in CardFilter.select(condition, [card_data], source)

static func filter_out_source(cards_data: Array[CardData], source_card_data: CardData) -> Array[CardData]:
	"""Remove the source card from a list of CardData (for 'Other' conditions)"""
	var filtered: Array[CardData] = []
	for card_data in cards_data:
		if card_data != source_card_data:
			filtered.append(card_data)
	
	return filtered
