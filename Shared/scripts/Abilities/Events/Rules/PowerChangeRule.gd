extends "res://Shared/scripts/Abilities/Events/EventRule.gd"

static func numeric_parameters(_type: EffectType.Type) -> Dictionary:
	return {"PowerBonus": 0}

func apply(game_context: Game) -> Array[CardData]:
	var event_targets: Array = event.parameters.get("Targets", [])
	if event_targets.size() != 1 or not event_targets[0] is CardData:
		push_error("PowerChangeEvent: expected exactly one valid target")
		application_succeeded = false
		return []
	var card: CardData = event_targets[0]
	var power_before: int = card.power
	var amount: int = resolve_numeric(event.parameters.get("PowerBonus", 0))
	var duration: String = event.parameters.get("Duration", "")
	if event.event_type == EffectType.Type.WEAKEN:
		if amount <= 0:
			applied_data = {"amount": 0, "target": card}
			return []
		CardModifier.modify_card(card, "power_reduction", {"amount": amount}, duration, game_context)
	else:
		if amount >= 0:
			CardModifier.modify_card(card, "power_boost", {"amount": amount}, duration)
		else:
			CardModifier.modify_card(card, "power_reduction", {"amount": -amount}, duration)
	applied_data = {"amount": card.power - power_before, "target": card}
	if event.event_type == EffectType.Type.PUMP:
		var card_node: Card = card.get_card_object()
		if card_node and is_instance_valid(card_node):
			applied_data["presentation"] = {"position": card_node.global_position, "text": "+" + str(amount) + " Power", "color": Color.GREEN}
	return [card]
