extends Effect
class_name RedirectDamageEffect

func create_events(parameters: Dictionary, context: EffectExecutionContext) -> Array[GameEventScript]:
	if targets.is_empty():
		push_error("RedirectDamageEffect: at least one target is required")
		_event_creation_failed = true
		return []
	var events: Array[GameEventScript] = []
	for target_card: CardData in targets:
		var event_parameters: Dictionary = parameters.duplicate()
		event_parameters["Targets"] = [target_card]
		events.append(context.event(EffectType.Type.REDIRECT_DAMAGE, event_parameters))
	return events
