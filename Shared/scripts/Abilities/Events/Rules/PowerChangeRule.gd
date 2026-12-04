extends "res://Shared/scripts/Abilities/Events/EventRule.gd"

static func numeric_parameters(_type: EffectType.Type) -> Dictionary:
	return {"PowerBonus": 0, "ToughnessBonus": 0}

func apply(game_context: MatchRuntime) -> Array[CardData]:
	var event_targets: Array = event.parameters.get("Targets", [])
	if event_targets.size() != 1 or not event_targets[0] is CardData:
		push_error("PowerChangeEvent: expected exactly one valid target")
		application_succeeded = false
		return []
	var card: CardData = event_targets[0]
	var power_before: int = card.power
	var amount: int = resolve_numeric(event.parameters.get("PowerBonus", 0))
	var toughness_before: int = card.toughness
	var toughness_amount: int = resolve_numeric(event.parameters.get("ToughnessBonus", 0))
	var duration: String = event.parameters.get("Duration", "")
	if event.event_type == EffectType.Type.WEAKEN:
		if amount <= 0 and toughness_amount <= 0:
			applied_data = {"amount": 0, "target": card}
			return []
		CardModifier.modify_card(card, "stats", {"power": -amount, "toughness": -toughness_amount}, duration, game_context)
	else:
		CardModifier.modify_card(card, "stats", {"power": amount, "toughness": toughness_amount}, duration, game_context)
	applied_data = {"amount": card.power - power_before, "toughness_amount": card.toughness - toughness_before, "target": card}
	if event.event_type == EffectType.Type.PUMP:
		applied_data["presentation"] = {"card": card, "text": "%+d/%+d" % [amount, toughness_amount], "color": Color.GREEN}
	return [card]
