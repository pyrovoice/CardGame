extends Effect
class_name CreateDelayedEffectEffect

## Effect that creates a delayed/orphaned triggered ability
## The ability is not attached to any card and persists independently
## Used for effects like "Sacrifice at end of turn" from spells

func create_events(parameters: Dictionary, source_card_data: CardData, _game_context: MatchRuntime) -> Array[GameEventScript]:
	print("⏰ [CREATE DELAYED EFFECT] Creating delayed effect from ", source_card_data.cardName if source_card_data else "Game")
	
	# trigger_event, nested_effect_type, nested_parameters, and targets are already parsed by _parse_parameters()
	if nested_effect_type == EffectType.Type.NONE:
		push_error("CreateDelayedEffect: No nested effect specified")
		return []
	
	# Build effect parameters for the delayed effect
	var effect_parameters: Dictionary = nested_parameters.duplicate()
	if effect_parameters.get("Affected", "") == "Card.AllCreaturesAtSourceLocation" \
			and source_card_data and source_card_data.last_battlefield_location >= 0:
		# The spell will leave play immediately after resolution. Pin its location
		# now so the delayed effect still refers to the place it was cast.
		effect_parameters["LocationIndex"] = source_card_data.last_battlefield_location
	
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
	return [GameEventScript.new(EffectType.Type.CREATE_DELAYED_EFFECT, event_params, source_card_data)]

func validate_parameters(parameters: Dictionary) -> bool:
	# Must have pre-parsed nested effect type
	return parameters.has("NestedEffectType")

func get_description(parameters: Dictionary) -> String:
	var nested_effect_type = parameters.get("NestedEffectType", EffectType.Type.NONE)
	var trigger_event = parameters.get("TriggerEvent", TriggeredAbility.GameEventType.END_OF_TURN)
	return "Create delayed " + EffectType.type_to_string(nested_effect_type) + " at " + str(trigger_event)
