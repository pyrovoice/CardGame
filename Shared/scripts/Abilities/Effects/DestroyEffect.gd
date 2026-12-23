extends Effect
class_name DestroyEffect

## Moves the chosen cards to their owner's graveyard, allowing the normal death-replacement path.
## Affected$ Card.PlayerCreaturesAtSourceLocation is used by location-bound Countdown effects.

func create_events(parameters: Dictionary, context: EffectExecutionContext) -> Array[GameEventScript]:
	var affected_cards: Array[CardData] = []
	if not targets.is_empty():
		affected_cards.assign(targets)
	elif parameters.get("Affected", "") in [
			"Card.PlayerCreaturesAtSourceLocation", "Card.AllCreaturesAtSourceLocation"]:
		if not context.has_source():
			push_error("DestroyEffect: source location requires a source card")
			_event_creation_failed = true
			return []
		var location_index: int = int(parameters.get("SourceLocationIndex", parameters.get("LocationIndex", -1)))
		if location_index < 0 and not parameters.has("SourceLocationIndex") and not parameters.has("LocationIndex"):
			var source_view: SourceCardView = context.source_view()
			location_index = source_view.location_index if source_view else -1
		if location_index < 0:
			return []
		for zone in GameZone.zones_at_location(location_index):
			for card_data: CardData in context.cards_in_zone(zone):
				var all_sides: bool = parameters.get("Affected", "") == "Card.AllCreaturesAtSourceLocation"
				if (all_sides or card_data.playerControlled) and card_data.hasType(CardData.CardType.CREATURE):
					affected_cards.append(card_data)
	else:
		affected_cards.assign(context.affected_cards(parameters))

	var events: Array[GameEventScript] = []
	for card_data in affected_cards:
		if not GameZone.is_in_play(context.target_zone(card_data)):
			continue
		var event_parameters: Dictionary = parameters.duplicate()
		event_parameters["Targets"] = [card_data]
		event_parameters["OriginZone"] = context.target_zone(card_data)
		event_parameters["DestinationZone"] = GameZone.e.GRAVEYARD_PLAYER if card_data.playerOwned else GameZone.e.GRAVEYARD_OPPONENT
		event_parameters["Cause"] = "Destroy"
		events.append(context.event(EffectType.Type.MOVE_CARD, event_parameters))
	return events

func validate_parameters(parameters: Dictionary) -> bool:
	return parameters.has("Affected") or parameters.has("ValidTargets") or parameters.has("Targets")

func get_description(parameters: Dictionary) -> String:
	return "Destroy " + str(parameters.get("Affected", parameters.get("ValidTargets", "target")))
