extends Effect

func create_events(parameters: Dictionary, context: EffectExecutionContext) -> Array[GameEventScript]:
	if parameters.get("Location", "") != "Source":
		_event_creation_failed = true
		push_error("RefreshCombat requires Location$ Source")
		return []
	var location_index: int = context.source_location(parameters)
	if not context.valid_location(location_index):
		_event_creation_failed = true
		push_error("RefreshCombat requires a valid source location")
		return []
	var event_parameters: Dictionary = parameters.duplicate()
	event_parameters["LocationIndex"] = location_index
	return [context.event(EffectType.Type.REFRESH_COMBAT, event_parameters)]
