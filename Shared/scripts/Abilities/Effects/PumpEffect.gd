extends Effect
class_name PumpEffect

## Effect that independently modifies a creature's power and toughness.

func create_events(parameters: Dictionary, source_card_data: CardData, _game_context: MatchRuntime) -> Array[GameEventScript]:
	# power_bonus, valid_targets, duration, and targets are already parsed by _parse_parameters()
	# Effects expect targets to be resolved by the caller, or via Affected$ Card.Remembered.
	var preselected_targets: Array = targets
	if preselected_targets.is_empty():
		preselected_targets.assign(Effect.resolve_affected(parameters))
	if preselected_targets.is_empty():
		print("⚠️ PumpEffect missing pre-resolved Targets (ValidTargets=", valid_targets, ")")
		return []

	var target_data: CardData = preselected_targets[0]
	if not target_data:
		print("⚠️ Target no longer exists")
		return []
		
	print("✨ ", source_card_data.cardName if source_card_data else "Game", " pumps ", target_data.cardName,
		" by ", "%+d/%+d" % [power_bonus, resolve_numeric(parameters.get("ToughnessBonus", 0), ResolutionContext.from_parameters(parameters))])
	var event_params: Dictionary = parameters.duplicate()
	event_params["Targets"] = [target_data]
	event_params["PowerBonus"] = power_bonus
	event_params["Duration"] = duration
	var event = GameEventScript.new(EffectType.Type.PUMP, event_params, source_card_data)
	return [event]

func validate_parameters(parameters: Dictionary) -> bool:
	return parameters.has("PowerBonus") or parameters.has("ToughnessBonus")

func get_description(parameters: Dictionary) -> String:
	var bonus: int = resolve_numeric(parameters.get("PowerBonus", 0), ResolutionContext.from_parameters(parameters))
	var targets = parameters.get("ValidTargets", "Creature")
	var sign = "+" if bonus >= 0 else ""
	var toughness: int = resolve_numeric(parameters.get("ToughnessBonus", 0), ResolutionContext.from_parameters(parameters))
	return "Give " + targets + " " + sign + str(bonus) + "/" + ("%+d" % toughness)
