extends Effect
class_name AddTypeEffect

## Effect that adds types/subtypes to cards.
## Targets are resolved in order of priority:
##   1. Pre-resolved Targets in parameters (from AbilityManager targeting)
##   2. ValidCard$ filter applied to all in-play cards (random or player choice per Choice$)

func can_execute(parameters: Dictionary, context: EffectExecutionContext) -> bool:
	# Base class handles pre-selected targets, conditions, and ValidTargets checks
	if not super.can_execute(parameters, context):
		return false
	
	# Additional check: if ValidCard filter is used without pre-resolved targets,
	# verify at least one valid card exists
	if parameters.has("ValidCard") and not parameters.has("Targets"):
		var selection_parameters: Dictionary = _selection_parameters(parameters, context)
		return not selection_parameters.is_empty() and not _eligible_cards(selection_parameters, context).is_empty()
	
	return true

func create_events(parameters: Dictionary, context: EffectExecutionContext) -> Array[GameEventScript]:
	# targets, types, and duration are already parsed by _parse_parameters()
	var target_cards: Array[CardData] = []
	target_cards.assign(targets)

	# Fall back to Affected$ Card.Remembered if no pre-resolved targets
	if target_cards.is_empty():
		target_cards.assign(context.affected_cards(parameters))

	if target_cards.is_empty() and parameters.has("ValidCard"):
		var selection_parameters: Dictionary = _selection_parameters(parameters, context)
		if not selection_parameters.is_empty():
			var optional_selection: bool = parameters.get("Optional", false) or not parameters.get("Mandatory", true)
			if optional_selection and selection_parameters.get("Choice", "Random") == "Player":
				# A cancelled prompt must cancel this resolution, not count as a decline.
				var resolution: ResolutionContext = ResolutionContext.from_parameters(parameters)
				var scope: InteractionCoordinator.CancellationScope = InteractionCoordinator.CancellationScope.new()
				scope.parent = resolution.cancellation
				resolution.cancellation = scope
			target_cards = await context.filter_and_select(self, _eligible_cards(selection_parameters, context),
				selection_parameters, "play", "Select Target", optional_selection)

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
		var event: GameEventScript = context.event(EffectType.Type.ADD_TYPE, event_params)
		events.append(event)
	return events

## SourceCtrl is local to AddType's ValidCard selection; legacy YouCtrl remains absolute.
func _selection_parameters(parameters: Dictionary, context: EffectExecutionContext) -> Dictionary:
	var selection_parameters: Dictionary = parameters.duplicate()
	var parts: PackedStringArray = String(parameters.get("ValidCard", "")).split("+")
	var source_ctrl_requested: bool = false
	for part: String in parts:
		if part.strip_edges() == "SourceCtrl":
			source_ctrl_requested = true
			break
	var source_view: SourceCardView
	var player_side: bool = true
	var event_owner: int = int(parameters.get("eventOwner", GameEventScript.Owner.UNASSIGNED))
	var count: Variant = parameters.get("NumCard")
	var requires_source_perspective: bool = source_ctrl_requested \
		or (count is String and count == "FightsWonThisTurn")
	if event_owner in [GameEventScript.Owner.PLAYER, GameEventScript.Owner.OPPONENT]:
		player_side = event_owner == GameEventScript.Owner.PLAYER
	elif requires_source_perspective:
		source_view = context.source_view()
		if not source_view:
			return {}
		player_side = source_view.player_controlled
	for index: int in range(parts.size()):
		if parts[index].strip_edges() == "SourceCtrl":
			if not context.has_source():
				return {}
			parts[index] = "YouCtrl" if player_side else "OppCtrl"
	selection_parameters["ValidCard"] = "+".join(parts)
	if count is String and count == "FightsWonThisTurn":
		selection_parameters["NumCard"] = context.fights_won(player_side)
	return selection_parameters

func _eligible_cards(parameters: Dictionary, context: EffectExecutionContext) -> Array[CardData]:
	var pool: Array[CardData] = context.cards_in_play()
	if parameters.get("Location", "") == "Source":
		var index: int = int(parameters.get("SourceLocationIndex", parameters.get("LocationIndex", -1)))
		if index < 0:
			var source_view: SourceCardView = context.source_view()
			index = source_view.location_index if source_view else -1
		if index < 0:
			push_error("AddTypeEffect: source location is required")
			return []
		pool = pool.filter(func(card: CardData) -> bool:
			return GameZone.location_index_of(card.current_zone) == index)
	var criteria: Dictionary = GameUtility.parseCriteria(parameters.get("ValidCard", "Card"))
	return pool.filter(func(card: CardData) -> bool: return GameUtility.matchesCardDataCriteria(card, criteria))

func validate_parameters(parameters: Dictionary) -> bool:
	return parameters.has("Types")

func get_description(parameters: Dictionary) -> String:
	var types = parameters.get("Types", "")
	var target = parameters.get("Target", "Self")
	return "Add " + types + " to " + target
