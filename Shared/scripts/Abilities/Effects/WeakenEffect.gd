extends Effect
class_name WeakenEffect

func create_events(parameters: Dictionary, source_card_data: CardData, game_context: MatchRuntime) -> Array[GameEventScript]:
	var candidates: Array[CardData] = targets
	if candidates.is_empty():
		candidates = Effect.resolve_affected(parameters, source_card_data, game_context)

	var target_condition: String = parameters.get("TargetCondition", "")
	var toughness_reduction: int = resolve_numeric(parameters.get("ToughnessBonus", 0), ResolutionContext.from_parameters(parameters))
	var events: Array[GameEventScript] = []
	for target_card: CardData in candidates:
		if not target_condition.is_empty() and not game_context.abilities.evaluateCondition(target_condition, source_card_data, game_context, target_card):
			continue
		var reduction: int = power_bonus if parameters.has("PowerBonus") else 0 if parameters.has("ToughnessBonus") else int(target_card.power)
		if reduction <= 0 and toughness_reduction <= 0:
			continue
		var event_params: Dictionary = parameters.duplicate()
		event_params["Targets"] = [target_card]
		event_params["PowerBonus"] = reduction
		event_params["Duration"] = duration
		var event = GameEventScript.new(EffectType.Type.WEAKEN, event_params, source_card_data)
		events.append(event)
	return events

func get_description(parameters: Dictionary) -> String:
	var bonus = parameters.get("PowerBonus", "its own power")
	return "Weaken " + str(parameters.get("Affected", parameters.get("ValidTargets", "target"))) + " by " + str(bonus)
