extends Effect
class_name CreateCardEffect

## Effect that creates a card from an archetype pool and adds it to hand

func create_events(parameters: Dictionary, source_card_data: CardData, game_context: MatchRuntime) -> Array[GameEventScript]:
	# pool, include_legendary, num_cards, and modif are already parsed by _parse_parameters()
	if pool.is_empty():
		print("❌ No Pool specified for card creation")
		return []
	
	# Parse the pool — try archetype pool first, then named card pool
	var archetype_enum = _parse_archetype_pool(pool)
	var card_pool: Array[CardData]
	if archetype_enum != CardLoader.Archetype.UNKNOWN:
		card_pool = CardLoaderAL.get_archetype_pool(archetype_enum)
	else:
		# Strip "Archetype." prefix and look up named pool
		var pool_name = pool
		if pool.begins_with("Archetype."):
			pool_name = pool.substr(10)
		card_pool = CardLoaderAL.get_card_pool(pool_name)

	if card_pool.is_empty():
		print("⚠️ Card pool '", pool, "' is empty or unknown")
		return []
	
	# Filter out legendary cards unless explicitly included
	if not include_legendary:
		card_pool = card_pool.filter(func(card: CardData): return not card.hasType(CardData.CardType.LEGENDARY))
		if card_pool.is_empty():
			print("⚠️ Archetype pool '", pool, "' has no non-legendary cards")
			return []
	
	var destination: GameZone.e = GameZone.e.HAND_PLAYER
	var owner_hand: bool = true
	if parameters.has("Destination"):
		destination = dest_zone
		owner_hand = GameZone.is_hand_zone(destination)
	elif event_owner == GameEventScript.Owner.OPPONENT:
		var role: String = parameters.get("eventOwnerRole", source_card_data.lieutenant_role if source_card_data and not source_card_data.playerOwned else "")
		var lieutenant = game_context.game_data.get_lieutenant_data_by_role(role)
		destination = lieutenant.hand_zone if lieutenant else GameZone.e.HAND_COMMANDER
	var event_params: Dictionary = parameters.duplicate()
	event_params["CardPool"] = card_pool
	event_params["NumCard"] = num_cards
	event_params["DestinationZone"] = destination
	event_params["OwnerHand"] = owner_hand
	event_params["OwnerDestinationZone"] = destination
	event_params["Modif"] = modif
	return [GameEventScript.new(EffectType.Type.CREATE_CARD, event_params, source_card_data)]

func _parse_archetype_pool(pool_string: String) -> CardLoader.Archetype:
	"""Parse pool string like 'Archetype.Punglynd' into CardLoader.Archetype enum"""
	# Remove "Archetype." prefix if present
	var archetype_name = pool_string
	if pool_string.begins_with("Archetype."):
		archetype_name = pool_string.substr(10)  # Remove "Archetype." prefix
	
	# Convert to uppercase for matching
	archetype_name = archetype_name.to_upper()
	
	# Match to enum
	match archetype_name:
		"PUNGLYND":
			return CardLoader.Archetype.PUNGLYND
		"NECROMANCER":
			return CardLoader.Archetype.NECROMANCER
		_:
			return CardLoader.Archetype.UNKNOWN

func validate_parameters(parameters: Dictionary) -> bool:
	return parameters.has("Pool")

func get_description(parameters: Dictionary) -> String:
	var pool_name = parameters.get("Pool", "unknown")
	var num_cards = parameters.get("Num", 1)
	if num_cards == 1:
		return "Create a random card from " + pool_name + " in hand"
	else:
		return "Create " + str(num_cards) + " random cards from " + pool_name + " in hand"
