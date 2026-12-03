extends Effect
class_name DealDamageEffect

## Effect that deals damage to a target

func create_events(parameters: Dictionary, source_card_data: CardData, _game_context: MatchRuntime) -> Array[GameEventScript]:
	# num_damage, valid_targets, and targets are already parsed by _parse_parameters()
	# Pre-resolved targets from AbilityManager, or fall back to Affected$ Card.Remembered
	var preselected_targets: Array = targets
	if preselected_targets.is_empty():
		preselected_targets.assign(Effect.resolve_affected(parameters))
	if preselected_targets.is_empty():
		print("⚠️ DealDamageEffect missing pre-resolved Targets (ValidTargets=", valid_targets, ")")
		return []

	var event_params: Dictionary = parameters.duplicate()
	event_params["Targets"] = [preselected_targets[0]]
	event_params["NumDamage"] = num_damage
	var event = GameEventScript.new(EffectType.Type.DEAL_DAMAGE, event_params, source_card_data)
	return [event]

func validate_parameters(parameters: Dictionary) -> bool:
	return parameters.has("NumDamage")

func get_description(parameters: Dictionary) -> String:
	var damage = parameters.get("NumDamage", 1)
	var targets = parameters.get("ValidTargets", "Any")
	return "Deal " + str(damage) + " damage to " + targets
