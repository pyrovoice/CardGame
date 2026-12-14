extends Effect
class_name DestroyEffect

## Moves the chosen cards to their owner's graveyard, allowing the normal death-replacement path.
## Affected$ Card.PlayerCreaturesAtSourceLocation is used by location-bound Countdown effects.

func create_events(parameters: Dictionary, source_card_data: CardData, game_context: MatchRuntime) -> Array[GameEventScript]:
	var affected_cards: Array[CardData] = []
	if not targets.is_empty():
		affected_cards.assign(targets)
	elif parameters.get("Affected", "") in [
			"Card.PlayerCreaturesAtSourceLocation", "Card.AllCreaturesAtSourceLocation"]:
		if not source_card_data:
			push_error("DestroyEffect: source location requires a source card")
			_event_creation_failed = true
			return []
		var location_index: int = int(parameters.get("LocationIndex",
			GameZone.location_index_of(game_context.game_data.get_card_zone(source_card_data))))
		if location_index < 0:
			return []
		for zone in GameZone.zones_at_location(location_index):
			for card_data in game_context.game_data.get_cards_in_zone(zone):
				var all_sides: bool = parameters.get("Affected", "") == "Card.AllCreaturesAtSourceLocation"
				if (all_sides or card_data.playerControlled) and card_data.hasType(CardData.CardType.CREATURE):
					affected_cards.append(card_data)
	else:
		affected_cards.assign(Effect.resolve_affected(parameters, source_card_data, game_context))

	var events: Array[GameEventScript] = []
	for card_data in affected_cards:
		if not GameZone.is_in_play(game_context.game_data.get_card_zone(card_data)):
			continue
		var event_parameters: Dictionary = parameters.duplicate()
		event_parameters["Targets"] = [card_data]
		event_parameters["OriginZone"] = game_context.game_data.get_card_zone(card_data)
		event_parameters["DestinationZone"] = GameZone.e.GRAVEYARD_PLAYER if card_data.playerOwned else GameZone.e.GRAVEYARD_OPPONENT
		event_parameters["Cause"] = "Destroy"
		events.append(GameEventScript.new(EffectType.Type.MOVE_CARD, event_parameters, source_card_data))
	return events

func validate_parameters(parameters: Dictionary) -> bool:
	return parameters.has("Affected") or parameters.has("ValidTargets") or parameters.has("Targets")

func get_description(parameters: Dictionary) -> String:
	return "Destroy " + str(parameters.get("Affected", parameters.get("ValidTargets", "target")))
