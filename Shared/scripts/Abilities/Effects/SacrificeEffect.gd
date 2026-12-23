extends Effect
class_name SacrificeEffect

## Effect that sacrifices cards (moves them to their owner's graveyard)
## Can target specific cards or filter cards in play

func _sacrifice_card_event(card: CardData, parameters: Dictionary, context: EffectExecutionContext) -> GameEventScript:
	var event_params: Dictionary = parameters.duplicate()
	event_params["Targets"] = [card]
	event_params["OriginZone"] = context.target_zone(card)
	event_params["DestinationZone"] = GameZone.e.GRAVEYARD_PLAYER if card.playerOwned else GameZone.e.GRAVEYARD_OPPONENT
	event_params["Cause"] = "Sacrifice"
	event_params["dying_card"] = card
	event_params["from_zone"] = event_params["OriginZone"]
	if not GameZone.is_in_play(event_params["OriginZone"]):
		return null
	return context.event(EffectType.Type.MOVE_CARD, event_params)

func create_events(parameters: Dictionary, context: EffectExecutionContext) -> Array[GameEventScript]:
	print("💀 [SACRIFICE] Executing sacrifice effect")
	
	var cards: Array[CardData] = []

	# target_card, defined, valid_card, and num_cards are already parsed by _parse_parameters()
	if target_card:
		cards.append(target_card)
	else:
		# Otherwise, gather cards matching criteria
		# Handle "Defined$ Self" - sacrifice the source card
		if defined == "Self":
			if not context.has_source():
				push_error("SacrificeEffect: Self requires an original source")
				return []
			var self_event: GameEventScript = context.source_sacrifice_event(parameters)
			if self_event:
				return [self_event]
			return []
		else:
			# Affected$ Card.Remembered overrides filter
			var affected: Array[CardData] = context.affected_cards(parameters)
			var matching_cards: Array[CardData]
			if not affected.is_empty():
				matching_cards = affected
			else:
				matching_cards = context.matching_cards(valid_card)
			
			if matching_cards.is_empty():
				print("⚠️ No valid cards to sacrifice matching: ", valid_card)
				return []
			
			var cards_to_sacrifice = matching_cards.slice(0, min(num_cards, matching_cards.size()))
			cards.append_array(cards_to_sacrifice)

	var events: Array[GameEventScript] = []
	for card: CardData in cards:
		var event: GameEventScript = _sacrifice_card_event(card, parameters, context)
		if event:
			events.append(event)
	return events

func validate_parameters(parameters: Dictionary) -> bool:
	# Valid if we have TargetCard, Defined, or ValidCards
	return parameters.has("TargetCard") or parameters.has("Defined") or parameters.has("ValidCards")

func get_description(parameters: Dictionary) -> String:
	var target_card: CardData = parameters.get("TargetCard", null)
	if target_card:
		return "Sacrifice " + target_card.cardName
	
	var defined: String = parameters.get("Defined", "")
	if defined == "Self":
		return "Sacrifice this card"
	
	var valid_cards: String = parameters.get("ValidCards", "Card")
	var num: int = parameters.get("Num", 1)
	
	if num == 1:
		return "Sacrifice a " + valid_cards
	else:
		return "Sacrifice " + str(num) + " " + valid_cards
