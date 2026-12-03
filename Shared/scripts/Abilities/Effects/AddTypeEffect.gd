extends Effect
class_name AddTypeEffect

## Effect that adds types/subtypes to cards.
## Targets are resolved in order of priority:
##   1. Pre-resolved Targets in parameters (from AbilityManager targeting)
##   2. ValidCard$ filter applied to all in-play cards (random or player choice per Choice$)

func can_execute(parameters: Dictionary, source_card_data: CardData, game_context: MatchRuntime) -> bool:
	# Base class handles pre-selected targets, conditions, and ValidTargets checks
	if not super.can_execute(parameters, source_card_data, game_context):
		return false
	
	# Additional check: if ValidCard filter is used without pre-resolved targets,
	# verify at least one valid card exists
	if parameters.has("ValidCard") and not parameters.has("Targets"):
		return _has_valid_affected_cards(parameters, game_context)
	
	return true

func create_events(parameters: Dictionary, source_card_data: CardData, game_context: MatchRuntime) -> Array[GameEventScript]:
	# targets, types, and duration are already parsed by _parse_parameters()
	var target_cards: Array[CardData] = []
	target_cards.assign(targets)

	# Fall back to Affected$ Card.Remembered if no pre-resolved targets
	if target_cards.is_empty():
		target_cards.assign(Effect.resolve_affected(parameters))

	if target_cards.is_empty() and parameters.has("ValidCard"):
		target_cards = await get_affected_cards(parameters, source_card_data, game_context)

	if target_cards.is_empty():
		print("⚠️ AddTypeEffect: no targets resolved")
		return []

	if types.is_empty():
		print("❌ No types specified for AddType effect")
		return []

	var events: Array[GameEventScript] = []
	for target_card_data: CardData in target_cards:
		var event_params: Dictionary = parameters.duplicate()
		event_params["Targets"] = [target_card_data]
		event_params["Types"] = types
		event_params["Duration"] = duration
		var event = GameEventScript.new(EffectType.Type.ADD_TYPE, event_params, source_card_data)
		events.append(event)
	return events

func validate_parameters(parameters: Dictionary) -> bool:
	return parameters.has("Types")

func get_description(parameters: Dictionary) -> String:
	var types = parameters.get("Types", "")
	var target = parameters.get("Target", "Self")
	return "Add " + types + " to " + target
