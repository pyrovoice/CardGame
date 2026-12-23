extends Effect
class_name RemoveCardFromPlayEffect

## Effect that completely removes a card from play without moving it to any zone
## The card ceases to exist entirely (not graveyard, not exile)
## Used for replacement effects that need to prevent normal death

func create_events(parameters: Dictionary, context: EffectExecutionContext) -> Array[GameEventScript]:
	# defined is already parsed by _parse_parameters()
	var card_to_remove: CardData = null
	
	if defined == "Self":
		if not context.has_source():
			return []
		return [context.source_target_event(EffectType.Type.REMOVE_CARD_FROM_PLAY, parameters)]
	elif defined == "ReplacedCard":
		card_to_remove = parameters.get("ReplacedCard")
		if not card_to_remove:
			push_error("RemoveCardFromPlayEffect: ReplacedCard requires a replacement event")
			return []
	elif target_card:
		card_to_remove = target_card
	else:
		print("⚠️ RemoveCardFromPlayEffect: no valid card to remove")
		return []
	
	if not card_to_remove:
		print("⚠️ RemoveCardFromPlayEffect: card is null")
		return []
	
	var event_params: Dictionary = parameters.duplicate()
	event_params["TargetCard"] = card_to_remove
	event_params["Targets"] = [card_to_remove]
	return [context.event(EffectType.Type.REMOVE_CARD_FROM_PLAY, event_params)]

func validate_parameters(parameters: Dictionary) -> bool:
	return parameters.has("Defined") or parameters.has("TargetCard")

func get_description(parameters: Dictionary) -> String:
	var defined_str = parameters.get("Defined", "")
	if defined_str == "Self":
		return "Remove this card from play"
	return "Remove card from play"
