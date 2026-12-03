extends Effect
class_name ChannelEffect

func create_events(parameters: Dictionary, source_card_data: CardData, _game_context: MatchRuntime) -> Array[GameEventScript]:
	var cards: Array[CardData] = targets.duplicate()
	if cards.is_empty() and target_card:
		cards.append(target_card)
	if cards.is_empty() and defined == "Self" and source_card_data:
		cards.append(source_card_data)
	if cards.is_empty():
		cards.assign(Effect.resolve_affected(parameters))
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
		events.append(GameEventScript.new(EffectType.Type.CHANNEL, event_params, source_card_data))
	return events
