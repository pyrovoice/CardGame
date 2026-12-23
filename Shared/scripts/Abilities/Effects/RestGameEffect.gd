extends Effect

func create_events(parameters: Dictionary, context: EffectExecutionContext) -> Array[GameEventScript]:
	var events: Array[GameEventScript] = []
	var snapshots: Dictionary = parameters.get("RestSnapshots", {})
	for card_data: CardData in targets:
		events.append(context.unattributed_event(EffectType.Type.HEAL, {
			"Targets": [card_data], "Amount": 1, "Cause": "Rest",
			"RestSnapshot": snapshots.get(card_data, {}),
		}))
	for card_data: CardData in targets:
		events.append(context.unattributed_event(EffectType.Type.REST, {
			"Targets": [card_data], "RestSnapshot": snapshots.get(card_data, {}),
		}))
	return events
