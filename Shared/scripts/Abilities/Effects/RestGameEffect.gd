extends Effect

func create_events(parameters: Dictionary, context: EffectExecutionContext) -> Array[GameEventScript]:
	var events: Array[GameEventScript] = []
	var combat_end_context: Dictionary = parameters.get("CombatEndContext", {})
	for card_data: CardData in targets:
		events.append(context.unattributed_event(EffectType.Type.HEAL, {
			"Targets": [card_data], "Amount": 1, "Cause": "Rest",
			"CombatEndContext": combat_end_context,
		}))
	for card_data: CardData in targets:
		events.append(context.unattributed_event(EffectType.Type.REST, {
			"Targets": [card_data], "CombatEndContext": combat_end_context,
		}))
	return events
