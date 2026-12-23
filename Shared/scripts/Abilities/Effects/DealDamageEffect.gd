extends Effect
class_name DealDamageEffect

## Effect that deals damage to a target

func create_events(parameters: Dictionary, context: EffectExecutionContext) -> Array[GameEventScript]:
	if parameters.get("Affected", "") == "OpponentLife":
		if parameters.get("Location", "") != "Source":
			_event_creation_failed = true
			push_error("DealDamage: OpponentLife requires Location$ Source")
			return []
		var event_context: Dictionary = parameters.get("EventContext", {})
		var is_triggered: bool = event_context.has("event_type")
		if is_triggered and not event_context.has("SourceLocationIndex"):
			_event_creation_failed = true
			push_error("DealDamage: triggered OpponentLife requires a source location")
			return []
		if event_owner == GameEventScript.Owner.UNASSIGNED:
			_event_creation_failed = true
			push_error("DealDamage: OpponentLife requires an effect controller")
			return []
		var location_index: int = -1
		var controlled_by_player: bool = event_owner == GameEventScript.Owner.PLAYER
		if is_triggered:
			location_index = int(event_context["SourceLocationIndex"])
		elif parameters.has("SourceLocationIndex"):
			location_index = int(parameters["SourceLocationIndex"])
		elif context.has_source():
			var source_view: SourceCardView = context.source_view()
			location_index = source_view.location_index if source_view else -1
		if not context.valid_location(location_index):
			_event_creation_failed = true
			push_error("DealDamage: OpponentLife requires a valid source location")
			return []
		var location_event_params: Dictionary = parameters.duplicate()
		location_event_params["LocationIndex"] = location_index
		location_event_params["PlayerDamage"] = controlled_by_player
		location_event_params["eventOwner"] = GameEventScript.Owner.PLAYER \
			if controlled_by_player else GameEventScript.Owner.OPPONENT
		location_event_params["NumDamage"] = num_damage
		location_event_params["Cause"] = "Effect"
		return [context.event(EffectType.Type.DEAL_DAMAGE, location_event_params)]

	# num_damage, valid_targets, and targets are already parsed by _parse_parameters()
	# Pre-resolved targets from AbilityManager, or fall back to Affected$ Card.Remembered
	var preselected_targets: Array = targets
	if preselected_targets.is_empty():
		preselected_targets.assign(context.affected_cards(parameters))
	if preselected_targets.is_empty():
		print("⚠️ DealDamageEffect missing pre-resolved Targets (ValidTargets=", valid_targets, ")")
		return []

	var event_params: Dictionary = parameters.duplicate()
	event_params["NumDamage"] = num_damage
	var event_source: CardData
	if parameters.get("PowerSourceTarget") is CardData:
		event_source = parameters["PowerSourceTarget"]
		if not GameZone.is_in_play(context.target_zone(event_source)):
			_event_creation_failed = true
			push_error("DealDamage: PowerSourceTarget is no longer a valid live target")
			return []
		# The creature's current controller is the resolving owner for damage
		# attribution. Preserve its Lieutenant role for opponent-owned effects.
		event_params["eventOwner"] = GameEventScript.Owner.PLAYER \
			if event_source.playerControlled else GameEventScript.Owner.OPPONENT
		event_params["eventOwnerRole"] = event_source.lieutenant_role \
			if not event_source.playerControlled else ""
		event_params["DamageSourceControllerIsPlayer"] = event_source.playerControlled
		event_params["DamageSourceControllerRole"] = event_source.lieutenant_role \
			if not event_source.playerControlled else ""
	var events: Array[GameEventScript] = []
	for target: CardData in preselected_targets:
		var target_params: Dictionary = event_params.duplicate()
		target_params["Targets"] = [target]
		if event_source:
			events.append(context.event_from_target(EffectType.Type.DEAL_DAMAGE, target_params, event_source))
		else:
			events.append(context.event(EffectType.Type.DEAL_DAMAGE, target_params))
	return events

func validate_parameters(parameters: Dictionary) -> bool:
	return parameters.has("NumDamage")

func get_description(parameters: Dictionary) -> String:
	var damage = parameters.get("NumDamage", 1)
	var targets = parameters.get("ValidTargets", "Any")
	return "Deal " + str(damage) + " damage to " + targets
