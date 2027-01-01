extends Effect
class_name ReduceCostEffect

## Reduces the gold cost of each resolved card.
## Intended for "if you do" follow-ups (e.g., after Recycle: that card costs 1 less).
##
## Parameters:
##   Defined$ LastDrafted or Affected$ Card.Remembered
##   Amount (int, default 1) — how much to reduce the cost
##   Duration — Permanent (default), EndOfTurn, or UntilPlayed

func create_events(parameters: Dictionary, context: EffectExecutionContext) -> Array[GameEventScript]:
	var candidates: Array[CardData] = []
	if parameters.has("Affected"):
		candidates = context.affected_cards(parameters)
	else:
		var drafted: CardData = context.last_drafted_card()
		if drafted:
			candidates.append(drafted)
	var events: Array[GameEventScript] = []
	var seen: Array[CardData] = []
	for card: CardData in candidates:
		if not card or card in seen:
			continue
		seen.append(card)
		var event_params: Dictionary = parameters.duplicate()
		event_params["Targets"] = [card]
		event_params["Amount"] = amount
		events.append(context.event(EffectType.Type.REDUCE_COST, event_params))
	return events

func validate_parameters(parameters: Dictionary) -> bool:
	var defined_value: String = str(parameters.get("Defined", ""))
	var affected_value: String = str(parameters.get("Affected", ""))
	if not ((defined_value == "LastDrafted" and affected_value.is_empty()) \
			or (defined_value.is_empty() and affected_value == "Card.Remembered")) \
			or str(parameters.get("Duration", "Permanent")) not in ["Permanent", "EndOfTurn", "UntilPlayed"]:
		push_error("ReduceCostEffect: unsupported selector or duration")
		return false
	return true

func get_description(parameters: Dictionary) -> String:
	var amount = parameters.get("Amount", 1)
	return "That card costs " + str(amount) + " less"
