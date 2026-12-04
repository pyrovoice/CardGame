extends Effect
class_name CreateTokenEffect

## Effect that creates token creatures
## Token count, destination, and script are parsed automatically by Effect._parse_parameters()

func create_events(parameters: Dictionary, source_card_data: CardData, _game_context: MatchRuntime) -> Array[GameEventScript]:
	# token_script, num_cards, and dest_zone are already parsed by _parse_parameters()
	if token_script.is_empty():
		print("❌ No TokenScript specified for token creation")
		return []
	
	var event_params: Dictionary = parameters.duplicate()
	event_params["tokens_to_create"] = num_cards
	if parameters.has("DestinationZone"):
		event_params["DestinationZone"] = parameters["DestinationZone"]
	else:
		event_params["DestinationZone"] = dest_zone
		event_params["OwnerRelativeDestination"] = parameters.get("Destination", "Battlefield")
		event_params["OwnerDestinationZone"] = dest_zone
		if not parameters.has("Destination") and source_card_data:
			event_params["CreatorLocationIndex"] = source_card_data.last_battlefield_location
	var event = GameEventScript.new(EffectType.Type.CREATE_TOKEN, event_params, source_card_data)
	return [event]

func validate_parameters(parameters: Dictionary) -> bool:
	return parameters.has("TokenScript")

func get_description(parameters: Dictionary) -> String:
	var token_name = parameters.get("TokenScript", "Token")
	var num_tokens = parameters.get("NumCard", parameters.get("tokens_to_create", 1))
	if num_tokens == 1:
		return "Create a " + token_name + " token"
	else:
		return "Create " + str(num_tokens) + " " + token_name + " tokens"
