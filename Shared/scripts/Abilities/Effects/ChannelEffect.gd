extends Effect
class_name ChannelEffect

func create_events(parameters: Dictionary, context: EffectExecutionContext) -> Array[GameEventScript]:
	var cards: Array[CardData] = targets.duplicate()
	if cards.is_empty() and target_card:
		cards.append(target_card)
	if cards.is_empty() and defined == "Self" and context.has_source():
		var self_params: Dictionary = parameters.duplicate()
		self_params["OriginZone"] = GameZone.e.HAND_PLAYER
		self_params["Cause"] = "Channel"
		return [context.source_target_event(EffectType.Type.CHANNEL, self_params)]
	if cards.is_empty():
		cards.assign(context.affected_cards(parameters))
	if cards.is_empty():
		push_error("ChannelEffect: a target is required")
		_event_creation_failed = true
		return []
	var events: Array[GameEventScript] = []
	for card: CardData in cards:
		var event_params: Dictionary = parameters.duplicate()
		event_params["TargetCard"] = card
		event_params["Targets"] = [card]
		event_params["OriginZone"] = GameZone.e.HAND_PLAYER
		event_params["Cause"] = "Channel"
		events.append(context.event(EffectType.Type.CHANNEL, event_params))
	return events
