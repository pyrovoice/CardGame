extends Effect

func validate_parameters(parameters: Dictionary) -> bool:
	return parameters.get("Art", "") is String and not parameters.get("Art", "").strip_edges().is_empty()

func create_events(parameters: Dictionary, source_card_data: CardData, game_context: MatchRuntime) -> Array[GameEventScript]:
	var affected_cards: Array[CardData] = targets.duplicate()
	if affected_cards.is_empty():
		affected_cards.assign(Effect.resolve_affected(parameters))
	if affected_cards.is_empty():
		affected_cards.assign(TargetResolver.resolve_targets(parameters, source_card_data, game_context))
	if affected_cards.is_empty():
		print("ChangeArt: no targets resolved")
		return []
	var events: Array[GameEventScript] = []
	for card: CardData in affected_cards:
		var event_parameters: Dictionary = parameters.duplicate()
		event_parameters["Targets"] = [card]
		events.append(GameEventScript.new(EffectType.Type.CHANGE_ART, event_parameters, source_card_data))
	return events
