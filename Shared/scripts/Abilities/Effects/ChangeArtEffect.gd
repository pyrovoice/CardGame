extends Effect

func validate_parameters(parameters: Dictionary) -> bool:
	return parameters.get("Art", "") is String and not parameters.get("Art", "").strip_edges().is_empty()

func create_events(parameters: Dictionary, context: EffectExecutionContext) -> Array[GameEventScript]:
	var affected_cards: Array[CardData] = targets.duplicate()
	if affected_cards.is_empty():
		affected_cards.assign(context.affected_cards(parameters))
	if affected_cards.is_empty():
		if parameters.get("Target", "") == "Self":
			return [context.source_event(EffectType.Type.CHANGE_ART, parameters)]
		affected_cards.assign(context.resolved_targets(parameters))
	if affected_cards.is_empty():
		print("ChangeArt: no targets resolved")
		return []
	var events: Array[GameEventScript] = []
	for card: CardData in affected_cards:
		var event_parameters: Dictionary = parameters.duplicate()
		event_parameters["Targets"] = [card]
		events.append(context.event(EffectType.Type.CHANGE_ART, event_parameters))
	return events
