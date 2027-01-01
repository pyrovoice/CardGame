extends Effect
class_name AddKeywordEffect

## Effect that adds keyword abilities to creatures (formerly PumpAll)
## Expects targets to be pre-resolved and passed in parameters["Targets"]

func create_events(parameters: Dictionary, context: EffectExecutionContext) -> Array[GameEventScript]:
	# keyword, duration, and targets are already parsed by _parse_parameters()
	if keyword.is_empty():
		print("❌ No keyword specified for AddKeyword effect")
		return []
	
	# Effects do not resolve/select targets; caller must provide them.
	var target_cards: Array[CardData] = targets
	if parameters.get("Strongest", false):
		var location_index: int = context.source_location(parameters)
		var source_view: SourceCardView = context.source_view()
		if not context.valid_location(location_index) or not source_view:
			_event_creation_failed = true
			push_error("AddKeyword: Strongest$ True requires a live source location")
			return []
		target_cards = context.strongest_opponent_at_location(
			parameters, location_index, source_view.player_controlled)
		if target_cards.is_empty():
			return []
	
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
		var event: GameEventScript = context.event(EffectType.Type.ADD_KEYWORD, event_params)
		events.append(event)
	return events

func validate_parameters(parameters: Dictionary) -> bool:
	return parameters.has("KW")

func get_description(parameters: Dictionary) -> String:
	var keyword = parameters.get("KW", "")
	return "Grant " + keyword + " to targets"
