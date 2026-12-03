extends ReplacementEffect

func applies_to_specific(context: Dictionary, game_context: MatchRuntime) -> bool:
	var schema: Dictionary = game_context.event_resolver.numeric_parameters(conditions.get("EventType", EffectType.Type.NONE))
	if not _valid_stage() or not _validate(modifications, schema):
		push_error("ReplaceNumericParameterEffect: invalid numeric modifier")
		return false
	var parameter: String = modifications.get("Parameter", "Amount")
	var value = context.get(parameter, schema[parameter])
	if not _is_integer(value):
		push_error("ReplaceNumericParameterEffect: " + parameter + " must be an integer")
		return false
	return true

func apply_modification(context: Dictionary, game_context: MatchRuntime) -> Dictionary:
	var modified: Dictionary = context.duplicate()
	var parameter: String = modifications.get("Parameter", "Amount")
	var schema: Dictionary = game_context.event_resolver.numeric_parameters(conditions.get("EventType", EffectType.Type.NONE))
	var value: int = int(modified.get(parameter, schema[parameter]))
	var amount: int = int(modifications["Amount"])
	modified[parameter] = value * amount if modifications["Type"] == "Multiply" else value + amount
	return modified

func validate_parameters(parameters: Dictionary) -> bool:
	return _valid_stage() and _validate(parameters, EventResolver.numeric_parameters_for(conditions.get("EventType", EffectType.Type.NONE)))

func _valid_stage() -> bool:
	return conditions.get("EventType", EffectType.Type.NONE) != EffectType.Type.DRAW or conditions.get("DrawStage", "Card") == "Instruction"

static func _validate(parameters: Dictionary, schema: Dictionary) -> bool:
	return (
		parameters.get("Parameter", "Amount") in schema
		and parameters.get("Type", "") in ["Multiply", "Add"]
		and _is_integer(parameters.get("Amount"))
		and int(parameters["Amount"]) >= 0
	)

static func _is_integer(value: Variant) -> bool:
	return value is int or (value is String and value.is_valid_int())
