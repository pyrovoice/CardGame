extends Effect
class_name AddLocationShieldEffect

func create_events(parameters: Dictionary, context: EffectExecutionContext) -> Array[GameEventScript]:
	if parameters.get("Location", "") != "Source":
		_event_creation_failed = true
		push_error("AddLocationShield: Location$ Source is required")
		return []
	var location_index: int = context.source_location(parameters)
	if not context.valid_location(location_index):
		_event_creation_failed = true
		push_error("AddLocationShield: source location is unavailable")
		return []
	var event_parameters: Dictionary = parameters.duplicate()
	event_parameters["LocationIndex"] = location_index
	event_parameters["NumDamage"] = num_damage
	return [context.event(EffectType.Type.ADD_LOCATION_SHIELD, event_parameters)]

func validate_parameters(parameters: Dictionary) -> bool:
	return parameters.get("Location", "") == "Source" and parameters.has("NumDamage")

func get_description(_parameters: Dictionary) -> String:
	return "Shield this location"
