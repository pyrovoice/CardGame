extends RefCounted
class_name DelayedEffectAdapter

## Card-DSL translation only; the wrapper/controller never interpret these names.
static func from_event(event: Effect.GameEventScript, game: MatchRuntime) -> LingeringEffect:
	var source: CardData = event.source
	if not source:
		return _invalid("an original source is required")
	var source_context: EffectExecutionContext = EffectExecutionContext.new(event.parameters, source, game)
	var source_view: SourceCardView = source_context.source_view()
	var index: int = source_view.location_index if source_view else -1
	var name: String = event.parameters.get("TriggerEventName", "")
	var wins_combat: bool = event.parameters.get("CombatLingering", false) or name == "ControllerWinsCombat"
	var event_context: Dictionary = event.parameters.get("EventContext", {})
	if event.parameters.has("SourceLocationIndex"):
		index = int(event.parameters["SourceLocationIndex"])
	elif event_context.has("SourceLocationIndex"):
		index = int(event_context["SourceLocationIndex"])
	var text: String = event.parameters.get("LingeringText", "")
	var trigger_location: String = event.parameters.get("TriggerLocation", "")
	var remove_on_capture: Variant = event.parameters.get("RemoveOnCapture", false)
	if not remove_on_capture is bool:
		return _invalid("RemoveOnCapture requires a boolean")
	var location: CombatLocationData = game.data.combatLocationDatas[index] \
		if index >= 0 and index < game.data.combatLocationDatas.size() else null
	if (wins_combat or not text.is_empty() or trigger_location == "Source" or remove_on_capture) and not location:
		return _invalid("lingering effect requires a valid source location")
	var parameters: Dictionary = event.parameters["NestedParameters"].duplicate(true)
	if parameters.get("Location", "") == "Source" and not location:
		return _invalid("Location$ Source requires a valid source location")
	var timing: String = event.parameters.get("Timing", parameters.get("Timing", "Trigger"))
	var recipient: String = event.parameters.get("Recipient", parameters.get("Recipient", "Controller"))
	var lifetime: String = event.parameters.get("Lifetime", "")
	var resolution_condition: String = event.parameters.get("ResolutionCondition", "")
	var cancel_trigger: String = event.parameters.get("CancelTrigger", "")
	if timing not in ["Trigger", "EndOfTurn", "BeginningOfTurn", "NextTurn"] \
			or recipient not in ["Controller", "OpponentAtLocation", "Player", "LieutenantAtLocation"] \
			or lifetime not in ["", "Once", "OnceThisTurn", "EndOfTurn"] \
			or cancel_trigger not in ["", "EndOfTurn"] \
			or (cancel_trigger == "EndOfTurn" and name == "EndOfTurn"):
		return _invalid("unsupported timing, recipient or lifetime")
	if not resolution_condition.is_empty() \
			and (name != "CombatCompleted" or resolution_condition != "ControllerWonCombat"):
		return _invalid("unsupported delayed resolution condition")
	if recipient == "LieutenantAtLocation" and (index < 0 or index >= game.data.lieutenant_datas.size()):
		return _invalid("recipient requires a Lieutenant at this location")
	var controller: int = event.eventOwner
	if controller == Effect.GameEventScript.Owner.UNASSIGNED:
		return _invalid("effect controller is required")
	var recipient_side: int = Effect.GameEventScript.recipient_owner({"_EffectRecipient": recipient}, controller)
	if recipient_side == Effect.GameEventScript.Owner.UNASSIGNED:
		return _invalid("recipient requires a valid effect controller")
	var ability: LingeringEffect = LingeringEffect.new(source, event.parameters["TriggerEvent"])
	ability.location_index = index
	ability.recipient_location_index = index
	ability.location = location
	ability.source_zones = event.parameters.get(CardAbility.SOURCE_ZONES,
		Effect.default_source_zones()).duplicate()
	ability.controller = controller
	if resolution_condition == "ControllerWonCombat":
		ability.resolution_filters = {"Winner": 1 if controller == Effect.GameEventScript.Owner.PLAYER else -1}
	ability.controller_role = str(event.parameters.get("eventOwnerRole", "")) \
		if controller == Effect.GameEventScript.Owner.OPPONENT else ""
	ability.description = text
	ability.cleanup_at_end_of_turn = lifetime != "Once"
	ability.one_shot = lifetime != "EndOfTurn"
	ability.remove_on_capture = remove_on_capture
	ability.cancel_trigger_event = StringName(cancel_trigger)
	ability.require_display_at_resolution = not text.is_empty() \
		and (name == "EndOfTurn" or remove_on_capture)
	if lifetime.is_empty() and not text.is_empty() and ability.game_event_trigger == TriggeredAbility.GameEventType.CARD_DIED:
		ability.one_shot = false # Existing visible CardDies syntax repeats until cleanup.
	ability.schedule_context = event_context.duplicate(true)
	parameters["_EffectRecipient"] = recipient
	parameters.erase("eventOwner")
	parameters.erase("eventOwnerRole")
	parameters.erase("Recipient")
	parameters.erase("AmountFrom")
	parameters.erase("Timing")
	if timing != "Trigger":
		parameters["Timing"] = timing # Outcome metadata, not effect-level scheduling.
	if parameters.get("Location", "") == "Source" or not text.is_empty():
		parameters["SourceLocationIndex"] = index
	if wins_combat or name == "CombatCompleted":
		ability.timing_event = &"CombatCompleted"
		if wins_combat or trigger_location == "Source":
			ability.scope_filters = {"LocationIndex": index}
		if wins_combat:
			ability.trigger_filters = {"Winner": 1 if controller == Effect.GameEventScript.Owner.PLAYER else -1}
			ability.expire_after_scope_event = lifetime == "Once"
		ability.remove_display_on_trigger = true
		ability.cancel_on_presentation_failure = true
	elif name == "EndOfTurn" and not text.is_empty():
		# Visible end-of-turn effects share location/display ordering.
		ability.timing_event = &"EndOfTurn"
	elif name in ["PlayerTurnResourcesReady", "OpponentTurnResourcesReady"]:
		ability.timing_event = &"TurnResourcesReady"
		ability.scope_filters = {"Recipient": Effect.GameEventScript.Owner.PLAYER \
			if name == "PlayerTurnResourcesReady" else Effect.GameEventScript.Owner.OPPONENT}
	elif trigger_location == "Source":
		ability.scope_filters = {"OriginLocationIndex": index}
	var valid: String = event.parameters.get("TriggerValid", "")
	if not valid.is_empty():
		ability.trigger_conditions[TriggeredAbility.TriggerCondition.VALID_CARD] = valid
	if timing != "Trigger":
		ability.follow_up = {"present_trigger": false}
		match timing:
			"NextTurn":
				ability.follow_up.merge({
					"timing_event": &"TurnResourcesReady",
					"scope_filters": {"Recipient": recipient_side}, "delay_turns": 1,
				})
			"EndOfTurn":
				ability.follow_up["game_event_trigger"] = TriggeredAbility.GameEventType.END_OF_TURN
			"BeginningOfTurn":
				ability.follow_up["game_event_trigger"] = TriggeredAbility.GameEventType.BEGINNING_OF_TURN
	var specs: Array = event.parameters.get("BindingSpecifications", []).duplicate(true)
	# Compatibility for pre-parsed engine callers, not just text files.
	var old_amount_from: String = event.parameters["NestedParameters"].get("AmountFrom", "")
	if not event.parameters.has("BindingSpecifications") and not old_amount_from.is_empty():
		if old_amount_from != "CombatDecision.OpponentLifeDamage":
			return _invalid("unsupported AmountFrom binding")
		specs.append({"parameter": "Amount", "phase": LingeringEffect.BindingPhase.TRIGGER,
			"kind": "CombatDecision", "value": old_amount_from})
	var bindings: Array[Dictionary] = []
	for spec: Dictionary in specs:
		var binding: Dictionary = spec.duplicate(true)
		if binding.get("kind") == "CombatDecision":
			if (not wins_combat and name != "CombatCompleted") or binding["phase"] == LingeringEffect.BindingPhase.SCHEDULE:
				return _invalid("CombatDecision binding has no decision context at this phase")
			var path: String = "PlayerDamage" if controller == Effect.GameEventScript.Owner.PLAYER else "OpponentDamage"
			if binding["phase"] == LingeringEffect.BindingPhase.RESOLUTION and timing != "Trigger":
				path = "ScheduleContext." + path
			binding["kind"] = "Context"
			binding["value"] = path
		bindings.append(binding)
	ability.instructions.append({
		"effect_type": event.parameters["NestedEffectType"], "effect_parameters": parameters, "bindings": bindings,
	})
	if not text.is_empty():
		var display: CardData = CardPresentation.snapshot(source)
		display._types.clear()
		display.set_meta("presentation_type_label", "Lingering")
		display.text_box = text
		display.text_box_small = text
		display.playerControlled = controller == Effect.GameEventScript.Owner.PLAYER
		display.last_battlefield_location = index
		ability.display_card = display # Controller publishes only after successful preparation.
	return ability

static func _invalid(message: String) -> LingeringEffect:
	push_error("DelayedEffectAdapter: " + message)
	return null
