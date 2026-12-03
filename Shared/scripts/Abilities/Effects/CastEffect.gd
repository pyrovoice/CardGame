extends Effect
class_name CastEffect

## Effect that plays/casts a card from any zone (deck, hand, graveyard, etc.)

func create_events(parameters: Dictionary, source_card_data: CardData, _game_context: MatchRuntime) -> Array[GameEventScript]:
	# target is already parsed by _parse_parameters()
	if target == "Self":
		if not source_card_data:
			push_error("CastEffect: Self requires an original source")
			return []
		print("🎭 [CAST] Casting ", source_card_data.cardName, " from its current zone")
		var event_params: Dictionary = parameters.duplicate()
		event_params["TargetCard"] = source_card_data
		event_params["Targets"] = [source_card_data]
		return [GameEventScript.new(EffectType.Type.CAST, event_params, source_card_data)]
	else:
		print("❌ Unsupported Cast target: ", target)
		return []

func validate_parameters(parameters: Dictionary) -> bool:
	return parameters.has("Target")

func get_description(parameters: Dictionary) -> String:
	var target = parameters.get("Target", "Self")
	return "Cast " + target + " from its current zone"
