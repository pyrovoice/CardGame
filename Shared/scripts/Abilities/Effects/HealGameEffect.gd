extends Effect
class_name HealGameEffect

## Heals creatures independently, applying replacements to each healing event.

func create_events(parameters: Dictionary, source_card_data: CardData, _game_context: MatchRuntime) -> Array[GameEventScript]:
	var preselected_targets: Array = targets
	if preselected_targets.is_empty():
		preselected_targets.assign(Effect.resolve_affected(parameters))
	if preselected_targets.is_empty():
		print("⚠️ HealGameEffect missing pre-resolved Targets")
		return []

	var events: Array[GameEventScript] = []
	for original_target: CardData in preselected_targets:
		if not original_target:
			push_error("HealGameEffect: target no longer exists")
			continue
		var event_params: Dictionary = parameters.duplicate()
		event_params["Targets"] = [original_target]
		event_params["Amount"] = amount
		var event = GameEventScript.new(EffectType.Type.HEAL, event_params, source_card_data)
		events.append(event)
	return events

func get_description(parameters: Dictionary) -> String:
	var heal_amount = parameters.get("Amount", 1)
	return "Heal " + str(heal_amount) + " damage"
