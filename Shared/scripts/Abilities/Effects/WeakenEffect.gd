extends Effect
class_name WeakenEffect

func create_events(parameters: Dictionary, context: EffectExecutionContext) -> Array[GameEventScript]:
	var candidates: Array[CardData] = targets
	if candidates.is_empty():
		candidates = context.affected_cards(parameters)
	if parameters.get("Strongest", false):
		var location_index: int = context.source_location(parameters)
		var source_view: SourceCardView = context.source_view()
		if not context.valid_location(location_index) or not source_view:
			_event_creation_failed = true
			push_error("Weaken: Strongest$ True requires a live source location")
			return []
		candidates = context.strongest_opponent_at_location(
			parameters, location_index, source_view.player_controlled)

	var target_condition: String = parameters.get("TargetCondition", "")
	var toughness_reduction: int = resolve_numeric(parameters.get("ToughnessBonus", 0), ResolutionContext.from_parameters(parameters))
	var source_zones_value: Variant = parameters.get(CardAbility.SOURCE_ZONES)
	var source_zones: Array = []
	if source_zones_value is Array:
		source_zones.assign(source_zones_value)
	elif not target_condition.is_empty():
		_event_creation_failed = true
		return []
	var events: Array[GameEventScript] = []
	for target_card: CardData in candidates:
		if not target_condition.is_empty() and not context.target_condition_matches(target_condition, target_card):
			continue
		var reduction: int = power_bonus if parameters.has("PowerBonus") else 0 if parameters.has("ToughnessBonus") else int(target_card.power)
		if reduction <= 0 and toughness_reduction <= 0:
			continue
		var event_params: Dictionary = parameters.duplicate()
		event_params["Targets"] = [target_card]
		event_params["PowerBonus"] = reduction
		event_params["Duration"] = duration
		var event: GameEventScript = context.event(EffectType.Type.WEAKEN, event_params)
		events.append(event)
	return events

func get_description(parameters: Dictionary) -> String:
	var bonus = parameters.get("PowerBonus", "its own power")
	return "Weaken " + str(parameters.get("Affected", parameters.get("ValidTargets", "target"))) + " by " + str(bonus)
