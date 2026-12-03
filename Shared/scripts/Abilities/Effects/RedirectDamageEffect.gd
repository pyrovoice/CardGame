extends Effect
class_name RedirectDamageEffect

func create_events(parameters: Dictionary, source_card_data: CardData, _game_context: MatchRuntime) -> Array[GameEventScript]:
	if targets.size() != 1:
		push_error("RedirectDamageEffect: exactly one target is required")
		_event_creation_failed = true
		return []
	var event_parameters: Dictionary = parameters.duplicate()
	event_parameters["Targets"] = [targets[0]]
	return [GameEventScript.new(EffectType.Type.REDIRECT_DAMAGE, event_parameters, source_card_data)]
