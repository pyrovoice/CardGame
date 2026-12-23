extends Effect
class_name CreateDelayedEffectEffect

## Effect that registers a visible or invisible lingering instruction wrapper.
## The ability is not attached to any card and persists independently
## Used for effects like "Sacrifice at end of turn" from spells

func create_events(parameters: Dictionary, context: EffectExecutionContext) -> Array[GameEventScript]:
	if parameters.has("DelayedConfiguration"):
		return [context.event(EffectType.Type.CREATE_DELAYED_EFFECT, parameters)]
	print("⏰ [CREATE DELAYED EFFECT] Creating delayed effect")
	
	# trigger_event, nested_effect_type, nested_parameters, and targets are already parsed by _parse_parameters()
	if nested_effect_type == EffectType.Type.NONE:
		push_error("CreateDelayedEffect: No nested effect specified")
		return []
	
	# Build effect parameters for the delayed effect
	var effect_parameters: Dictionary = nested_parameters.duplicate()
	if effect_parameters.get("Affected", "") == "Card.AllCreaturesAtSourceLocation" \
			and not effect_parameters.has("SourceLocationIndex"):
		# The spell will leave play immediately after resolution. Pin its location
		# now so the delayed effect still refers to the place it was cast.
		var location_index: int = -1
		if parameters.has("SourceLocationIndex"):
			location_index = int(parameters["SourceLocationIndex"])
		else:
			var source_view: SourceCardView = context.source_view()
			location_index = source_view.location_index if source_view else -1
		if location_index < 0:
			_event_creation_failed = true
			push_error("CreateDelayedEffect: source location is unavailable in permitted zones")
			return []
		effect_parameters["SourceLocationIndex"] = location_index
	
	# Handle spell targets - if this spell targeted something, pass it to the delayed effect
	if targets.size() > 0:
		if targets.size() == 1:
			effect_parameters["TargetCard"] = targets[0]
		else:
			effect_parameters["TargetCards"] = targets
	
	print("  Trigger Event: ", trigger_event)
	print("  Wrapped Effect: ", EffectType.type_to_string(nested_effect_type))
	print("  Effect Parameters: ", effect_parameters)
	
	var event_params: Dictionary = parameters.duplicate()
	event_params["TriggerEvent"] = trigger_event
	event_params["NestedEffectType"] = nested_effect_type
	event_params["NestedParameters"] = effect_parameters
	return [context.event(EffectType.Type.CREATE_DELAYED_EFFECT, event_params)]

func validate_parameters(parameters: Dictionary) -> bool:
	# Must have pre-parsed nested effect type
	return parameters.has("DelayedConfiguration") or parameters.has("NestedEffectType")

func get_description(parameters: Dictionary) -> String:
	var nested_effect_type = parameters.get("NestedEffectType", EffectType.Type.NONE)
	var trigger_event = parameters.get("TriggerEvent", TriggeredAbility.GameEventType.END_OF_TURN)
	return "Create delayed " + EffectType.type_to_string(nested_effect_type) + " at " + str(trigger_event)
