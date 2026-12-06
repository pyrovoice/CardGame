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
		var selection_parameters: Dictionary = _selection_parameters(parameters, source_card_data)
		return not selection_parameters.is_empty() and _has_valid_affected_cards(selection_parameters, game_context)
	
	return true

func create_events(parameters: Dictionary, source_card_data: CardData, game_context: MatchRuntime) -> Array[GameEventScript]:
	# targets, types, and duration are already parsed by _parse_parameters()
	var target_cards: Array[CardData] = []
	target_cards.assign(targets)

	# Fall back to Affected$ Card.Remembered if no pre-resolved targets
	if target_cards.is_empty():
		target_cards.assign(Effect.resolve_affected(parameters))

	if target_cards.is_empty() and parameters.has("ValidCard"):
		var selection_parameters: Dictionary = _selection_parameters(parameters, source_card_data)
		if not selection_parameters.is_empty():
			var optional_selection: bool = parameters.get("Optional", false) or not parameters.get("Mandatory", true)
			if optional_selection and selection_parameters.get("Choice", "Random") == "Player":
				# A cancelled prompt must cancel this resolution, not count as a decline.
				var context: ResolutionContext = ResolutionContext.from_parameters(parameters)
				var scope: InteractionCoordinator.CancellationScope = InteractionCoordinator.CancellationScope.new()
				scope.parent = context.cancellation
				context.cancellation = scope
			target_cards = await get_affected_cards(selection_parameters, source_card_data, game_context, optional_selection)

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

## SourceCtrl is local to AddType's ValidCard selection; legacy YouCtrl remains absolute.
func _selection_parameters(parameters: Dictionary, source_card_data: CardData) -> Dictionary:
	var selection_parameters: Dictionary = parameters.duplicate()
	var parts: PackedStringArray = String(parameters.get("ValidCard", "")).split("+")
	for index: int in range(parts.size()):
		if parts[index].strip_edges() == "SourceCtrl":
			if not source_card_data:
				return {}
			parts[index] = "YouCtrl" if source_card_data.playerControlled else "OppCtrl"
	selection_parameters["ValidCard"] = "+".join(parts)
	return selection_parameters

func validate_parameters(parameters: Dictionary) -> bool:
	return parameters.has("Types")

func get_description(parameters: Dictionary) -> String:
	var types = parameters.get("Types", "")
	var target = parameters.get("Target", "Self")
	return "Add " + types + " to " + target
