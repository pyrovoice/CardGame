extends Effect

func create_events(_parameters: Dictionary, _source_card_data: CardData, _game_context: MatchRuntime) -> Array[GameEventScript]:
	var events: Array[GameEventScript] = []
	for card_data: CardData in targets:
		events.append(GameEventScript.new(EffectType.Type.HEAL, {"Targets": [card_data], "Amount": 1, "Cause": "Rest"}, null))
	for card_data: CardData in targets:
		events.append(GameEventScript.new(EffectType.Type.REST, {"Targets": [card_data]}, null))
	return events
