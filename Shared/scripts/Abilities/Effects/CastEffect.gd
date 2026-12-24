extends Effect
class_name CastEffect

## Effect that plays/casts a card from any zone (deck, hand, graveyard, etc.)

func create_events(parameters: Dictionary, context: EffectExecutionContext) -> Array[GameEventScript]:
	# target is already parsed by _parse_parameters()
	if target == "Self":
		if not context.has_source():
			push_error("CastEffect: Self requires an original source")
			return []
		print("🎭 [CAST] Casting source from its current zone")
		var event_params: Dictionary = parameters.duplicate()
		return [context.source_target_event(EffectType.Type.CAST, event_params)]
	else:
		print("❌ Unsupported Cast target: ", target)
		return []

func validate_parameters(parameters: Dictionary) -> bool:
	return parameters.get("Target") == "Self"

func get_description(parameters: Dictionary) -> String:
	var target = parameters.get("Target", "Self")
	return "Cast " + target + " from its current zone"
