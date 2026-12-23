extends Effect
class_name CreateTokenEffect

## Effect that creates token creatures
## Token count, destination, and script are parsed automatically by Effect._parse_parameters()

func create_events(parameters: Dictionary, context: EffectExecutionContext) -> Array[GameEventScript]:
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
		if not parameters.has("Destination") and not parameters.has("SourceLocationIndex") \
				and not parameters.has("LocationIndex"):
			var source_view: SourceCardView = context.source_view()
			if source_view and source_view.location_index >= 0:
				event_params["CreatorLocationIndex"] = source_view.location_index
		elif not parameters.has("Destination"):
			event_params["CreatorLocationIndex"] = parameters.get(
				"SourceLocationIndex", parameters.get("LocationIndex", -1))
	var event: GameEventScript = context.event(EffectType.Type.CREATE_TOKEN, event_params)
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
