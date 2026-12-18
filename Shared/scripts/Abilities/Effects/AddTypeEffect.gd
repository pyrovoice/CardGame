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
		var selection_parameters: Dictionary = _selection_parameters(parameters, source_card_data, game_context)
		return not selection_parameters.is_empty() and not _eligible_cards(selection_parameters, source_card_data, game_context).is_empty()
	
	return true

func create_events(parameters: Dictionary, source_card_data: CardData, game_context: MatchRuntime) -> Array[GameEventScript]:
	# targets, types, and duration are already parsed by _parse_parameters()
	var target_cards: Array[CardData] = []
	target_cards.assign(targets)

	# Fall back to Affected$ Card.Remembered if no pre-resolved targets
	if target_cards.is_empty():
		target_cards.assign(Effect.resolve_affected(parameters))

	if target_cards.is_empty() and parameters.has("ValidCard"):
		var selection_parameters: Dictionary = _selection_parameters(parameters, source_card_data, game_context)
		if not selection_parameters.is_empty():
			var optional_selection: bool = parameters.get("Optional", false) or not parameters.get("Mandatory", true)
			if optional_selection and selection_parameters.get("Choice", "Random") == "Player":
				# A cancelled prompt must cancel this resolution, not count as a decline.
				var context: ResolutionContext = ResolutionContext.from_parameters(parameters)
				var scope: InteractionCoordinator.CancellationScope = InteractionCoordinator.CancellationScope.new()
				scope.parent = context.cancellation
				context.cancellation = scope
			target_cards = await filter_and_select_cards(_eligible_cards(selection_parameters, source_card_data, game_context),
				selection_parameters, "play", "Select Target", source_card_data, game_context, optional_selection)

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
func _selection_parameters(parameters: Dictionary, source_card_data: CardData, game_context: MatchRuntime) -> Dictionary:
	var selection_parameters: Dictionary = parameters.duplicate()
	var player_side: bool = source_card_data.playerControlled if source_card_data else true
	if parameters.has("eventOwner"):
		player_side = parameters["eventOwner"] == GameEventScript.Owner.PLAYER
	var parts: PackedStringArray = String(parameters.get("ValidCard", "")).split("+")
	for index: int in range(parts.size()):
		if parts[index].strip_edges() == "SourceCtrl":
			if not source_card_data:
				return {}
			parts[index] = "YouCtrl" if player_side else "OppCtrl"
	selection_parameters["ValidCard"] = "+".join(parts)
	var count: Variant = selection_parameters.get("NumCard")
	if count is String and count == "FightsWonThisTurn":
		selection_parameters["NumCard"] = game_context.data.fights_won_this_turn(player_side)
	return selection_parameters

func _eligible_cards(parameters: Dictionary, source_card_data: CardData, game_context: MatchRuntime) -> Array[CardData]:
	var pool: Array[CardData] = game_context.data.get_cards_in_play()
	if parameters.get("Location", "") == "Source":
		if not source_card_data or source_card_data.last_battlefield_location < 0:
			push_error("AddTypeEffect: source location is required")
			return []
		pool = pool.filter(func(card: CardData) -> bool:
			return GameZone.location_index_of(card.current_zone) == source_card_data.last_battlefield_location)
	var criteria: Dictionary = GameUtility.parseCriteria(parameters.get("ValidCard", "Card"))
	return pool.filter(func(card: CardData) -> bool: return GameUtility.matchesCardDataCriteria(card, criteria))

func validate_parameters(parameters: Dictionary) -> bool:
	return parameters.has("Types")

func get_description(parameters: Dictionary) -> String:
	var types = parameters.get("Types", "")
	var target = parameters.get("Target", "Self")
	return "Add " + types + " to " + target
