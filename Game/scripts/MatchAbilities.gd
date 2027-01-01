extends RefCounted
class_name MatchAbilities

# Manages triggered abilities and game events
# Singleton
# NEW SYSTEM: Abilities self-register when created and enabled
# AbilityManager only handles execution, not registration

func prepare_explicit_targets(parameters: Dictionary, source: CardData, game: MatchRuntime,
		context: Dictionary = {}) -> Dictionary:
	var filter: String = str(parameters.get("ValidTargets", ""))
	if filter.is_empty() or parameters.has(InstructionSequence.EXPLICIT_TARGET_FILTER) \
			or context.has(InstructionSequence.EXPLICIT_TARGET_FILTER) \
			or parameters.has(MatchSelections.TARGET_BINDINGS) or context.has(MatchSelections.TARGET_BINDINGS):
		return {"success": true, "parameters": {}}
	var count: int = 1
	if parameters.has("ForEach"):
		var iterations: Dictionary = InstructionSequence._iteration_entries(
			parameters, ResolutionContext.from_parameters(context))
		if not iterations["valid"]:
			return {"success": false}
		count = iterations["entries"].size()
	var values: Dictionary = parameters.duplicate()
	values.merge(context, true)
	if not values.has(CardAbility.SOURCE_ZONES):
		values[CardAbility.SOURCE_ZONES] = Effect.default_source_zones()
	var card_name: String = source.cardName if source else ""
	var requirements: ActionTargets = ActionTargets.for_queued_instruction(parameters, card_name)
	if requirements == null:
		return {"success": false}
	var controller: int = Effect.source_event_owner(values, source, game)
	if controller == Effect.GameEventScript.Owner.UNASSIGNED:
		return {"success": false}
	var policy: TargetRequirement.Policy = TargetRequirement.Policy.FIRST \
		if controller == Effect.GameEventScript.Owner.OPPONENT \
			or game.presentation.automates_ability_choices() else TargetRequirement.Policy.PROMPT
	var bindings := MatchSelections.TargetBindings.new(OperationResult.Status.COMPLETED)
	for _index: int in range(count):
		var selected: MatchSelections.TargetBindings = await requirements.collect(source, game, policy, values)
		if not selected.success:
			return {"success": false}
		selected.target_parameters[0] = requirements.effect_context(selected)
		bindings.append(selected)
	if not parameters.has("ForEach"):
		return {"success": true, "parameters": bindings.parameters_for(0)}
	return {"success": true, "parameters": {MatchSelections.TARGET_BINDINGS: bindings}}

func prepare_queued_targets(queued: ResolvableQueue.QueuedResolvable, game: MatchRuntime) -> bool:
	if queued.ability is Dictionary and queued.ability.get("type") == "InstructionContinuation":
		var continuation: Dictionary = await _prepare_instruction_targets(
			queued.event_context, queued.source_card_data, game, queued.event_context)
		if not continuation.get("success", false):
			return false
		queued.event_context.merge(continuation["parameters"], true)
		return true
	if not queued.ability is TriggeredAbility or queued.ability is LingeringEffect:
		return true
	var ability: TriggeredAbility = queued.ability
	var prepared: Dictionary = await _prepare_instruction_targets(
		ability.effect_parameters, queued.source_card_data, game, queued.event_context)
	if not prepared.get("success", false):
		return false
	queued.event_context.merge(prepared["parameters"], true)
	return true

func _prepare_instruction_targets(parameters: Dictionary, source: CardData, game: MatchRuntime,
		context: Dictionary) -> Dictionary:
	var prepared: Dictionary = await prepare_explicit_targets(parameters, source, game, context)
	if not prepared.get("success", false):
		return prepared
	var changes: Dictionary = prepared["parameters"]
	var child_context: Dictionary = ResolutionContext.derive_instruction(context, {})
	if context.has("PreviousResult"):
		child_context["PreviousResult"] = context["PreviousResult"]
	if context.has(XCost.CONTEXT_VALUE):
		child_context[XCost.CONTEXT_VALUE] = context[XCost.CONTEXT_VALUE]
	if parameters.has("subAbility_parameters") and parameters.get("subAbility_mode", "always") != "when_success":
		var nested: Dictionary = parameters["subAbility_parameters"].duplicate(true)
		var nested_prepared: Dictionary = await _prepare_instruction_targets(nested, source, game, child_context)
		if not nested_prepared.get("success", false):
			return nested_prepared
		nested.merge(nested_prepared["parameters"], true)
		changes["subAbility_parameters"] = nested
	if parameters.has("alternativeResolve_parameters"):
		var fallback: Dictionary = parameters["alternativeResolve_parameters"].duplicate(true)
		var fallback_prepared: Dictionary = await _prepare_instruction_targets(fallback, source, game, child_context)
		if not fallback_prepared.get("success", false):
			return fallback_prepared
		fallback.merge(fallback_prepared["parameters"], true)
		changes["alternativeResolve_parameters"] = fallback
	return {"success": true, "parameters": changes}

func prepare_lingering_targets(ability: LingeringEffect, game: MatchRuntime) -> bool:
	if not ability.prepare_registration(game):
		return false
	var context: Dictionary = {
		"eventOwner": ability.controller,
		"eventOwnerRole": ability.controller_role,
		CardAbility.SOURCE_ZONES: ability.source_zones,
	}
	var instructions: Array[Dictionary] = ability.instructions.duplicate(true)
	for instruction: Dictionary in instructions:
		var parameters: Dictionary = instruction["effect_parameters"]
		var prepared: Dictionary = await _prepare_instruction_targets(parameters, ability.real_source, game, context)
		if not prepared.get("success", false):
			return false
		parameters.merge(prepared["parameters"], true)
	ability.instructions = instructions
	return true

## Ability execution methods

func activateAbility(source_card_data: CardData, activated_ability: ActivatedAbility, game_context: MatchRuntime, pre_selections: MatchSelections.CardPlaySelections = null) -> bool:
	var result: Variant = await game_context.interactions.run(InteractionCoordinator.Kind.ABILITY,
		_run_activation.bind(source_card_data, activated_ability, game_context, pre_selections), source_card_data)
	return result == true

func _run_activation(session: InteractionCoordinator.Session, source_card_data: CardData, activated_ability: ActivatedAbility, game_context: MatchRuntime, pre_selections: MatchSelections.CardPlaySelections) -> bool:
	print("🔥 [ACTIVATED] Activating ability on ", source_card_data.cardName)

	if activated_ability.get_owner() != source_card_data:
		push_error("MatchAbilities: activation source does not match the ability's registered owner")
		return false
	if not activated_ability.is_available():
		print("⚠️ Ability is exhausted for ", source_card_data.cardName)
		return false

	var requirements: ActionRequirements = ActionRequirements.for_activation(activated_ability)
	if requirements == null:
		return false
	if not requirements.costs.any(func(costs: ActionCosts) -> bool:
			return game_context.payment.can_pay_requirements(costs, source_card_data)):
		print("⚠️ Cannot pay activation costs for ", source_card_data.cardName)
		return false

	if pre_selections == null:
		pre_selections = MatchSelections.CardPlaySelections.new()
		var selected: Dictionary = await game_context.payment.select_sacrifice_requirements(
			requirements.costs, source_card_data, [], game_context.presentation.automates_ability_choices(), false)
		if not session.is_open or not selected.get("success", false):
			return false
		pre_selections.sacrifice_targets.assign(selected["selected"])
	var cost_option: int = await game_context.payment.choose_cost_requirements(
		requirements.costs, source_card_data, pre_selections, game_context.presentation.automates_ability_choices())
	if not session.is_open or cost_option < 0:
		return false
	pre_selections.activation_cost_option = cost_option

	var targets: MatchSelections.TargetBindings = await _prepare_activation_targets(
		source_card_data, game_context, pre_selections, requirements.targets)
	if not session.is_open or not targets.success:
		return false
	var source_zones: Array = Effect.default_source_zones()
	var source_view: SourceCardView

	var card_name_for_debug = source_card_data.cardName  # Store card name before potential destruction
	if not session.is_open or not activated_ability.is_available():
		print("Ability became unavailable before payment")
		return false
	source_view = SourceCardView.resolve(source_card_data, game_context, source_zones)
	if not source_view:
		return false
	var controller_is_player: bool = source_view.player_controlled
	var controller_role: String = "" if controller_is_player else source_view.lieutenant_role

	var selected_cost_option: int = cost_option
	var payment_info: Dictionary = game_context.payment.pay_requirements(
		requirements.costs[selected_cost_option], source_card_data, pre_selections)
	if not payment_info.get("success", false):
		print("❌ Failed to pay activation costs for ", card_name_for_debug)
		return false

	var payment_context := ResolutionContext.new()
	payment_context.cancellation = session.cancellation
	payment_context.event_owner = Effect.GameEventScript.Owner.PLAYER if controller_is_player else Effect.GameEventScript.Owner.OPPONENT
	payment_context.owner_role = controller_role
	var payment_result: OperationResult = await game_context.payment.pay_activation(
		source_card_data, payment_info, payment_context)
	if not session.is_open or not payment_result.success:
		return false

	# Execute the ability effect using CardData (which persists even if Card is freed)
	var effect_context: Dictionary = {
		"SacrificedCards": payment_info.cards_to_sacrifice,
		"_AlternativeCostPaid": selected_cost_option > 0,
		"eventOwner": Effect.GameEventScript.Owner.PLAYER if controller_is_player else Effect.GameEventScript.Owner.OPPONENT,
		"eventOwnerRole": controller_role,
		"ResolutionContext": payment_context,
	}
	var instructions: Dictionary = ActionTargets.activation_parameters(activated_ability)
	ActionTargets.bind_sequence(instructions, 0, targets, false)
	effect_context.merge(instructions, true)
	await executeAbilityEffect(source_card_data, activated_ability, game_context, effect_context)
	if not session.is_open:
		return false
	activated_ability.mark_exhausted()

	print("✅ [ACTIVATED] Completed ability activation")
	return true

func _prepare_activation_targets(source: CardData, game: MatchRuntime,
		selections: MatchSelections.CardPlaySelections, requirements: ActionTargets) -> MatchSelections.TargetBindings:
	if requirements.groups.is_empty():
		return MatchSelections.TargetBindings.new(OperationResult.Status.COMPLETED)
	if not GameZone.is_in_play(game.game_data.get_card_zone(source)):
		print("Cannot activate targeted ability outside play")
		return MatchSelections.TargetBindings.new(OperationResult.Status.FAILED)
	var context: Dictionary = {CardAbility.SOURCE_ZONES: Effect.default_source_zones()}
	if selections.ability_targets.is_empty() and selections.ability_target_groups.is_empty() \
			and not selections.ability_targets_chosen:
		var selected: MatchSelections.TargetBindings = await requirements.collect(source, game,
			TargetRequirement.Policy.FIRST if game.presentation.automates_ability_choices() else TargetRequirement.Policy.PROMPT,
			context)
		if not selected.success:
			return selected
		selections.ability_targets.assign(selected.target_groups[0])
		selections.ability_source_targets.assign(selected.source_targets)
		selections.ability_target_groups = selected.target_groups
		selections.ability_target_parameters = selected.target_parameters
		selections.ability_targets_chosen = true
	if not GameZone.is_in_play(game.game_data.get_card_zone(source)):
		print("Cannot activate targeted ability after its source leaves play")
		return MatchSelections.TargetBindings.new(OperationResult.Status.FAILED)
	var groups: Array = selections.ability_target_groups
	if groups.is_empty():
		groups = [selections.ability_targets]
	var supplied := MatchSelections.TargetBindings.new(OperationResult.Status.COMPLETED,
		[], selections.ability_source_targets, groups, selections.ability_target_parameters)
	return requirements.validate(source, game, supplied, context)

func executeAbilityEffect(source_card_data: CardData, ability, game_context: MatchRuntime, event_context: Dictionary = {}) -> OperationResult:
	"""
	Unified method to execute ability effects - used for triggered and activated abilities.
	After an ability is triggered or activated, this handles the actual effect execution.
	Uses enum-based effect types for type safety and consistency.
	Uses CardData instead of Card object, so effects work even if the Card has been destroyed.

	Accepts TriggeredAbility, ActivatedAbility, StaticAbility, ReplacementAbility, or Dictionary (legacy)
	"""
	var effect_type_str: String
	var effect_parameters: Dictionary
	var target_conditions: Dictionary
	if ability is CardAbility and ability.get_owner() != source_card_data:
		push_error("MatchAbilities: effect source does not match the ability's registered owner")
		return OperationResult.new(OperationResult.Status.FAILED)

	# Check ability type and extract data
	if ability is TriggeredAbility or ability is ActivatedAbility or ability is StaticAbility or ability is ReplacementAbility:
		effect_type_str = EffectType.type_to_string(ability.effect_type)
		effect_parameters = ability.effect_parameters
		# TriggeredAbility uses trigger_conditions, ActivatedAbility uses targeting_requirements
		if ability is TriggeredAbility:
			target_conditions = ability.trigger_conditions
		elif ability is ActivatedAbility:
			target_conditions = ability.targeting_requirements
		else:
			target_conditions = {}
	elif ability is Dictionary:
		effect_type_str = ability.get("effect_type", "")
		effect_parameters = ability.get("effect_parameters", {})
		target_conditions = ability.get("target_conditions", {})
	else:
		print("❌ Invalid ability type: ", typeof(ability))
		return OperationResult.new(OperationResult.Status.FAILED)
	if effect_parameters.has("BoundSourceCardData") \
			and effect_parameters["BoundSourceCardData"] != source_card_data:
		push_error("MatchAbilities: effect source does not match its bound source")
		return OperationResult.new(OperationResult.Status.FAILED)

	if ability is TriggeredAbility:
		var resolution_condition: String = ability.trigger_conditions.get(
			TriggeredAbility.TriggerCondition.RESOLUTION_CONDITION, "")
		if not resolution_condition.is_empty() \
				and not evaluateCondition(resolution_condition, source_card_data, game_context, null,
					event_context.get(CardAbility.SOURCE_ZONES, ability.expected_source_zones())):
			return OperationResult.new(OperationResult.Status.FAILED)

	if effect_type_str.is_empty():
		print("❌ No effect_type specified for ability on card: ", source_card_data.cardName)

	if effect_type_str.is_empty():
		print("❌ No effect_type specified for ability on card: ", source_card_data.cardName)
		print("   Ability data: ", ability)
		return OperationResult.new(OperationResult.Status.FAILED)

	# Convert string to enum
	var effect_type_enum: EffectType.Type = EffectType.string_to_type(effect_type_str)

	print("🔥 [ABILITY] Executing effect: ", EffectType.type_to_string(effect_type_enum), " with parameters: ", effect_parameters)

	# Resolve targets at the ability level (before effect execution)
	var resolved_parameters = effect_parameters.duplicate()
	resolved_parameters.merge(event_context, true)
	if resolved_parameters.has("BoundSourceCardData") \
			and resolved_parameters["BoundSourceCardData"] != source_card_data:
		push_error("MatchAbilities: effect context does not match its bound source")
		return OperationResult.new(OperationResult.Status.FAILED)
	resolved_parameters["BoundSourceCardData"] = source_card_data
	if not resolved_parameters.has(CardAbility.SOURCE_ZONES):
		resolved_parameters[CardAbility.SOURCE_ZONES] = ability.expected_source_zones() \
			if ability is TriggeredAbility else Effect.default_source_zones()
	if resolved_parameters.get("_AlternativeCostPaid", false):
		var parameter_keys: Array = resolved_parameters.keys()
		for parameter_key in parameter_keys:
			if parameter_key.begins_with("Alternative") and parameter_key.length() > "Alternative".length():
				var base_key: String = parameter_key.substr("Alternative".length())
				resolved_parameters[base_key] = resolved_parameters[parameter_key]
				resolved_parameters.erase(parameter_key)
	resolved_parameters.erase("_AlternativeCostPaid")

	# Merge target conditions generically; effect classes decide how to resolve targets.
	for condition_key in target_conditions.keys():
		if not resolved_parameters.has(condition_key):
			resolved_parameters[condition_key] = target_conditions[condition_key]

	# Resolve targets at orchestration level (not inside effects).
	# If required targeting cannot be satisfied, cancel effect execution.
	var has_preselected_targets: bool = resolved_parameters.has(InstructionSequence.EXPLICIT_TARGET_FILTER) \
		or resolved_parameters.has(MatchSelections.TARGET_BINDINGS) \
		or (resolved_parameters.has("Targets") and not resolved_parameters.get("Targets", []).is_empty())
	if effect_type_enum == EffectType.Type.MOVE_CARD and not has_preselected_targets \
			and Effect.try_parse_destination(str(resolved_parameters.get("Origin", "")), true) == GameZone.e.EXTRA_DECK_PLAYER \
			and resolved_parameters.get("Defined", "") != "Self" \
			and resolved_parameters.get("Affected", "") not in ["Card.Triggered", "Card.Remembered", "Card.InFrontOfMe"]:
		return await EffectFactory.execute_effect(effect_type_enum, resolved_parameters, source_card_data, game_context)
	var has_targeting_spec = resolved_parameters.has("Target") or resolved_parameters.has("ValidCards") or resolved_parameters.has("ValidTargets")
	var requires_targets = (bool(target_conditions.get("required", false)) or EffectType.requires_targeting(effect_type_enum)) and not resolved_parameters.has("Affected")

	if not has_preselected_targets and has_targeting_spec and not resolved_parameters.has("Affected"):
		var has_choice_controls: bool = resolved_parameters.has("ChoiceMode") \
			or resolved_parameters.has("ChoiceMin") or resolved_parameters.has("ChoiceMax")
		if resolved_parameters.has("ValidCards") and not resolved_parameters.has("Target") \
				and not resolved_parameters.has(InstructionSequence.EXPLICIT_TARGET_FILTER) \
				and has_choice_controls and str(resolved_parameters.get("Choice", "")).to_lower() != "player":
			push_error("MatchAbilities: choice count controls require Choice$ Player")
			return OperationResult.new(OperationResult.Status.FAILED)
		var resolved_targets = TargetResolver.resolve_targets(resolved_parameters, source_card_data, game_context)
		# ValidCards choices must wait until resolution-time counts are bound.
		var has_count: bool = resolved_parameters.has("NumCard")
		for binding: Dictionary in resolved_parameters.get("_LingeringResolutionBindings", []):
			if binding.get("parameter") == "NumCard":
				has_count = true
		var choice: String = str(resolved_parameters.get("Choice", "")).to_lower()
		if resolved_parameters.has("ValidCards") and not resolved_parameters.has("Target") \
				and (has_count or choice == "player") and not choice.is_empty() \
				and not resolved_parameters.has(InstructionSequence.EXPLICIT_TARGET_FILTER):
			resolved_parameters["_SelectValidCardTargets"] = true
			resolved_parameters["Targets"] = resolved_targets
		elif not resolved_targets.is_empty():
			# Preserve the existing handling of explicit target specifications.
			var num_card_value: Variant = resolved_parameters.get("NumCard", 0)
			var num_card: int = 0
			var late_count: bool = false
			if num_card_value is String:
				if num_card_value.is_valid_int():
					num_card = int(num_card_value)
				else:
					late_count = true
			else:
				num_card = int(num_card_value)
			for binding: Dictionary in resolved_parameters.get("_LingeringResolutionBindings", []):
				if binding.get("parameter") == "NumCard":
					late_count = true
			if late_count:
				resolved_parameters["_LimitBoundTargetPool"] = true
			elif choice == "random" and resolved_parameters.has("NumCard"):
				if num_card <= 0:
					resolved_targets.clear()
				elif resolved_targets.size() > num_card:
					resolved_targets.shuffle()
					resolved_targets = resolved_targets.slice(0, num_card)
			resolved_parameters["Targets"] = resolved_targets

	if requires_targets and not resolved_parameters.has(MatchSelections.TARGET_BINDINGS) \
			and not resolved_parameters.get("_SelectValidCardTargets", false) \
			and (not resolved_parameters.has("Targets") or resolved_parameters.get("Targets", []).is_empty()):
		print("⚠️ No valid targets resolved for required effect ", EffectType.type_to_string(effect_type_enum), " on ", source_card_data.cardName, " - cancelling effect")
		if resolved_parameters.get("subAbility_mode", "") == "if_failure" or resolved_parameters.has("alternativeResolve_effect_type"):
			return await EffectFactory.execute_effect(effect_type_enum, resolved_parameters, source_card_data, game_context)
		return OperationResult.new(OperationResult.Status.FAILED)

	# The instruction sequence validates conditions and handles alternatives.
	return await EffectFactory.execute_effect(effect_type_enum, resolved_parameters, source_card_data, game_context)

static func is_condition_supported(condition: String) -> bool:
	for operator: String in [">=", "<=", "==", ">", "<"]:
		if operator in condition:
			var sides: PackedStringArray = condition.split(operator, true)
			return sides.size() == 2 and _condition_reference_supported(sides[0].strip_edges()) \
				and _condition_reference_supported(sides[1].strip_edges())
	var parts: PackedStringArray = condition.split("+", true)
	if parts.size() != 2 or parts[1].is_empty():
		return false
	match parts[0]:
		"Self.Fought": return parts[1] == "ThisCombat"
		"Self.Attacked": return parts[1] == "ThisTurn"
		"Self.IsType": return CardData.isValidCardTypeString(parts[1])
		"Self.HasSubtype": return true
		"Self.AloneAtLocation", "Self.InPlay": return parts[1] == "Now"
		"Self.HasCountdown": return parts[1] == "Active"
	return false

static func _condition_reference_supported(reference: String) -> bool:
	if reference.is_valid_int() or reference == "Controller.FightsWonThisTurn":
		return true
	var parts: PackedStringArray = reference.split(".", true)
	return parts.size() == 2 and parts[0] in ["Self", "Target"] \
		and parts[1] in ["Power", "Toughness", "Cost"]

func evaluateCondition(condition: String, triggeringCard_data: CardData, game: MatchRuntime,
		compare_card_data: CardData, source_zones: Array) -> bool:
	"""Evaluate trigger conditions like Self.Attacked+ThisTurn"""
	var source_view: SourceCardView = SourceCardView.resolve(triggeringCard_data, game, source_zones)
	for op: String in [">=", "<=", "==", ">", "<"]:
		if op in condition:
			var sides: PackedStringArray = condition.split(op, false, 1)
			if sides.size() != 2:
				push_warning("Invalid comparison condition: " + condition)
				return false
			var left = _resolve_condition_value(sides[0].strip_edges(), triggeringCard_data, compare_card_data,
				source_view, game)
			var right = _resolve_condition_value(sides[1].strip_edges(), triggeringCard_data, compare_card_data,
				source_view, game)
			if left == null or right == null:
				push_warning("Could not resolve comparison condition: " + condition)
				return false
			match op:
				">=": return left >= right
				"<=": return left <= right
				"==": return left == right
				">": return left > right
				"<": return left < right

	# Parse condition format: Target.Property+Timing
	# Example: Self.Attacked+ThisTurn

	var condition_parts = condition.split(".")
	if condition_parts.size() != 2:
		push_warning("Invalid condition format: " + condition)
		return false

	var target = condition_parts[0]
	var property_and_timing = condition_parts[1]

	# Split property and timing by +
	var property_parts = property_and_timing.split("+")
	if property_parts.size() != 2:
		push_warning("Invalid condition property format: " + property_and_timing)
		return false

	var property = property_parts[0]
	var timing = property_parts[1]
	if source_view == null:
		return false

	# Resolve the target card
	if target != "Self":
		push_warning("Unsupported condition target: " + target)
		return false

	# Check the property with timing
	match property:
		"Fought":
			# Combat history is not part of a zone-exit snapshot.
			if not source_view.is_live:
				return false
			if timing == "ThisCombat" and game:
				return game.combat.did_fight(triggeringCard_data)
			push_warning("Fought requires ThisCombat timing and a match context")
			return false
		"Attacked":
			if timing == "ThisTurn":
				return source_view.attacked_this_turn
			else:
				push_warning("Unsupported timing for Attacked: " + timing)
				return false
		"IsType":
			# timing holds the type name, e.g. "Self.IsType+Relic"
			match timing:
				"Creature", "Relic", "Spell", "Legendary", "Token":
					var card_type: CardData.CardType = CardData.stringToCardType(timing)
					return source_view.has_type(card_type)
				_:
					push_warning("Unsupported type for IsType condition: " + timing)
					return false
		"HasSubtype":
			return source_view.has_subtype(timing)
		"AloneAtLocation":
			# e.g. "Self.AloneAtLocation+Now" - timing is unused, kept for format consistency
			if not game or not source_view.is_live:
				push_warning("AloneAtLocation condition requires a game context")
				return false
			return _is_alone_at_location(triggeringCard_data, game, source_view)
		"HasCountdown":
			# e.g. "Self.HasCountdown+Active" - timing is unused, kept for format consistency
			return source_view.countdown > 0
		"InPlay":
			if timing == "Now" and game:
				return source_view.is_live and GameZone.is_in_play(source_view.zone)
			push_warning("InPlay requires Now timing and a match context")
			return false
		_:
			push_warning("Unsupported condition property: " + property)
			return false

func _resolve_condition_value(ref: String, self_card: CardData, target_card: CardData,
		source_view: SourceCardView, game: MatchRuntime) -> Variant:
	if ref.is_valid_int():
		return int(ref)
	var parts: PackedStringArray = ref.split(".")
	if parts.size() != 2:
		push_warning("Invalid comparison reference: " + ref)
		return null
	match parts[0]:
		"Controller":
			if not source_view or not game or parts[1] != "FightsWonThisTurn":
				return null
			return game.data.fights_won_this_turn(source_view.player_controlled)
		"Self":
			if not source_view or not source_view.is_for(self_card):
				return null
			match parts[1]:
				"Power": return source_view.power
				"Toughness": return source_view.toughness
				"Cost": return source_view.cost
				_:
					push_warning("Unsupported comparison property: " + parts[1])
					return null
		"Target":
			if not target_card or not game \
					or not GameZone.is_in_play(game.game_data.get_card_zone(target_card)):
				return null
			match parts[1]:
				"Power": return target_card.power
				"Toughness": return target_card.toughness
				"Cost": return target_card.effective_gold_cost()
				_:
					push_warning("Unsupported comparison property: " + parts[1])
					return null
		_:
			push_warning("Unsupported comparison reference: " + parts[0])
			return null

func _is_alone_at_location(card_data: CardData, game: MatchRuntime,
		source_view: SourceCardView) -> bool:
	"""Check whether card_data is the only creature its controller has at its current location (Camp or combat)"""
	var zone = game.game_data.get_card_zone(card_data)
	if not GameZone.is_battlefield_zone(zone):
		return false
	var creature_count = 0
	for c in game.game_data.get_cards_in_zone(zone):
		var is_creature: bool = source_view.has_type(CardData.CardType.CREATURE) \
			if c == card_data else c.hasType(CardData.CardType.CREATURE)
		if is_creature:
			creature_count += 1
	return creature_count <= 1
