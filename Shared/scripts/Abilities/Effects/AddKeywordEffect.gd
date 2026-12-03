extends Effect
class_name AddKeywordEffect

## Effect that adds keyword abilities to creatures (formerly PumpAll)
## Expects targets to be pre-resolved and passed in parameters["Targets"]

func create_events(parameters: Dictionary, source_card_data: CardData, _game_context: MatchRuntime) -> Array[GameEventScript]:
	# keyword, duration, and targets are already parsed by _parse_parameters()
	if keyword.is_empty():
		print("❌ No keyword specified for AddKeyword effect")
		return []
	
	# Effects do not resolve/select targets; caller must provide them.
	var target_cards: Array = targets
	
	if target_cards.is_empty():
		print("⚠️ AddKeywordEffect missing pre-resolved Targets")
		return []
	
	print("✨ Granting ", keyword, " to ", target_cards.size(), " creature(s) until ", duration)
	
	# Apply the keyword to each target
	var events: Array[GameEventScript] = []
	for target_card: CardData in target_cards:
		var event_params: Dictionary = parameters.duplicate()
		event_params["Targets"] = [target_card]
		event_params["KW"] = keyword
		event_params["Duration"] = duration
		var event = GameEventScript.new(EffectType.Type.ADD_KEYWORD, event_params, source_card_data)
		events.append(event)
	return events

func validate_parameters(parameters: Dictionary) -> bool:
	return parameters.has("KW")

func get_description(parameters: Dictionary) -> String:
	var keyword = parameters.get("KW", "")
	return "Grant " + keyword + " to targets"
