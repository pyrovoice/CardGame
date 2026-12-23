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
			or context.has(InstructionSequence.EXPLICIT_TARGET_FILTER):
		return {"success": true, "parameters": {}}
	var pool: Array[CardData] = CardFilter.select_battlefield(filter, game.data.get_cards_in_play(), source)
	var values: Dictionary = parameters.duplicate()
	values.merge(context, true)
	if not values.has(CardAbility.SOURCE_ZONES):
		values[CardAbility.SOURCE_ZONES] = Effect.default_source_zones()
	var constraints: Dictionary = Effect.target_choice_constraints(values, source, game, pool.size())
	if constraints.is_empty():
		return {"success": false}
	var minimum: int = constraints["min"]
	var maximum: int = constraints["max"]
	var optional: bool = bool(parameters.get("Optional", false)) \
		or not bool(parameters.get("Mandatory", true))
	if minimum > pool.size() and not optional:
		return {"success": false}
	var selected: Array[CardData] = []
	if maximum > 0 and not pool.is_empty():
		var controller: int = Effect.source_event_owner(values, source, game)
		if controller == Effect.GameEventScript.Owner.UNASSIGNED:
			return {"success": false}
		if controller == Effect.GameEventScript.Owner.OPPONENT or game.presentation.automates_ability_choices():
			selected.assign(pool.slice(0, maximum))
		else:
			var request: SelectionRequest = SelectionRequest.new().with_pool(pool).with_count(maximum) \
				.with_min_count(minimum).with_max_count(maximum).with_description(filter) \
				.with_context("target").with_source_card(source)
			if optional:
				request.optional()
			var answer: Variant = await game.select_cards(request)
			if not answer is Array:
				return {"success": false}
			selected.assign(answer)
	var unique: Array[CardData] = []
	for card: CardData in selected:
		if not card or card not in pool or card in unique:
			push_error("MatchAbilities: invalid explicit target")
			return {"success": false}
		unique.append(card)
	if selected.size() > maximum or (selected.size() < minimum and not (optional and selected.is_empty())):
		push_error("MatchAbilities: invalid explicit target count")
		return {"success": false}
	var frozen: Dictionary = constraints["parameters"].duplicate()
	frozen["Targets"] = selected
	frozen[InstructionSequence.EXPLICIT_TARGET_FILTER] = filter
	frozen[InstructionSequence.EXPLICIT_TARGET_POOL] = "Battlefield"
	return {"success": true, "parameters": frozen}

func prepare_queued_targets(queued: ResolvableQueue.QueuedResolvable, game: MatchRuntime) -> bool:
	if not queued.ability is TriggeredAbility or queued.ability is LingeringEffect:
		return true
	var ability: TriggeredAbility = queued.ability
	var prepared: Dictionary = await prepare_explicit_targets(
		ability.effect_parameters, queued.source_card_data, game, queued.event_context)
	if not prepared.get("success", false):
		return false
	queued.event_context.merge(prepared["parameters"], true)
	return true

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
		var prepared: Dictionary = await prepare_explicit_targets(parameters, ability.real_source, game, context)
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

	var cost_options := game_context.payment.get_activation_cost_options(activated_ability)
	if not game_context.payment.canPayAnyActivationCost(activated_ability, source_card_data):
		print("⚠️ Cannot pay activation costs for ", source_card_data.cardName)
		return false

	if pre_selections == null:
		pre_selections = MatchSelections.CardPlaySelections.new()
		var sacrifice_candidates: Array[CardData] = []
		var selection_count := -1
		for cost_option in cost_options:
			if not game_context.payment.canPayCosts(cost_option, source_card_data):
				continue
			for cost in cost_option:
				if cost.get("type", "") != "SacrificeAtLocation":
					continue
				var count: int = cost.get("count", 1)
				if selection_count < 0:
					selection_count = count
				elif selection_count != count:
					push_error("Alternative SacrificeAtLocation costs must require the same number of cards")
					return false
				for candidate in game_context.payment.get_sacrifice_candidates(cost, source_card_data):
					if candidate not in sacrifice_candidates:
						sacrifice_candidates.append(candidate)
		if selection_count > 0:
			if game_context.presentation.automates_ability_choices():
				var default_candidates: Array[CardData] = []
				for option_index in range(cost_options.size() - 1, -1, -1):
					if not game_context.payment.canPayCosts(cost_options[option_index], source_card_data):
						continue
					for cost in cost_options[option_index]:
						if cost.get("type", "") == "SacrificeAtLocation":
							var option_candidates := game_context.payment.get_sacrifice_candidates(cost, source_card_data)
							if option_candidates.size() >= selection_count:
								default_candidates.assign(option_candidates.slice(0, selection_count))
								break
					if not default_candidates.is_empty():
						break
				pre_selections.sacrifice_targets.assign(default_candidates)
			else:
				var request: SelectionRequest = SelectionRequest.new().with_pool(sacrifice_candidates).with_count(selection_count).with_description("valid creature at this location").with_context("sacrifice_for_" + source_card_data.cardName).with_source_card(source_card_data)
				var selected: Variant = await game_context.select_cards(request)
				if not session.is_open or selected == null or selected.size() != selection_count:
					return false
				pre_selections.sacrifice_targets.assign(selected)

	var selects_creature: bool = activated_ability.effect_type in [
		EffectType.Type.REDIRECT_DAMAGE, EffectType.Type.PUMP
	]
	var source_zones: Array = Effect.default_source_zones()
	var targeting_filter: String = str(activated_ability.targeting_requirements.get(
		"ValidTargets", activated_ability.targeting_requirements.get("ValidCards", "Creature")))
	var frozen_target_parameters: Dictionary = {}
	var source_view: SourceCardView
	if selects_creature:
		if not GameZone.is_in_play(game_context.game_data.get_card_zone(source_card_data)):
			print("Cannot activate targeted ability outside play")
			return false
		var valid_targets: Array[CardData] = CardFilter.select_battlefield(
			targeting_filter, game_context.data.get_cards_in_play(), source_card_data)
		var selection_parameters: Dictionary = activated_ability.effect_parameters.duplicate()
		selection_parameters.merge(activated_ability.targeting_requirements, false)
		source_view = SourceCardView.resolve(source_card_data, game_context, source_zones)
		if not source_view:
			return false
		selection_parameters["eventOwner"] = Effect.GameEventScript.Owner.PLAYER \
			if source_view.player_controlled else Effect.GameEventScript.Owner.OPPONENT
		var constraints: Dictionary = Effect.target_choice_constraints(
			selection_parameters, source_card_data, game_context, valid_targets.size())
		if constraints.is_empty():
			return false
		var minimum: int = constraints["min"]
		var maximum: int = constraints["max"]
		var optional: bool = bool(selection_parameters.get("Optional", false)) \
			or not bool(selection_parameters.get("Mandatory", true))
		frozen_target_parameters = constraints["parameters"]
		if minimum > valid_targets.size() and not optional:
			print("Cannot activate targeted ability without enough valid targets")
			return false
		if pre_selections.ability_targets.is_empty() and not pre_selections.ability_targets_chosen:
			if maximum == 0:
				pre_selections.ability_targets_chosen = true
			elif game_context.presentation.automates_ability_choices():
				pre_selections.ability_targets.assign(valid_targets.slice(0, maximum))
				pre_selections.ability_targets_chosen = true
			else:
				var request: SelectionRequest = SelectionRequest.new().with_pool(valid_targets) \
					.with_count(maximum).with_min_count(minimum).with_max_count(maximum) \
					.with_description("creature").with_context("target").with_source_card(source_card_data)
				if optional:
					request.optional()
				var selected_targets: Variant = await game_context.select_cards(request)
				if not session.is_open or not selected_targets is Array:
					return false
				pre_selections.ability_targets.assign(selected_targets)
				pre_selections.ability_targets_chosen = true
		var current_valid_targets: Array[CardData] = CardFilter.select_battlefield(
			targeting_filter, game_context.data.get_cards_in_play(), source_card_data)
		var selected_count: int = pre_selections.ability_targets.size()
		if selected_count > maximum or (selected_count < minimum and not (optional and selected_count == 0)):
			print("Cannot activate targeted ability with an invalid target")
			return false
		var unique_targets: Array[CardData] = []
		for selected_target: CardData in pre_selections.ability_targets:
			if not selected_target or selected_target not in current_valid_targets or selected_target in unique_targets:
				print("Cannot activate targeted ability with an invalid target")
				return false
			unique_targets.append(selected_target)
		if not GameZone.is_in_play(game_context.game_data.get_card_zone(source_card_data)):
			print("Cannot activate targeted ability after its source leaves play")
			return false

	var card_name_for_debug = source_card_data.cardName  # Store card name before potential destruction
	if not session.is_open or not activated_ability.is_available():
		print("Ability became unavailable before payment")
		return false
	source_view = SourceCardView.resolve(source_card_data, game_context, source_zones)
	if not source_view:
		return false
	var controller_is_player: bool = source_view.player_controlled
	var controller_role: String = "" if controller_is_player else source_view.lieutenant_role

	# Prefer the last matching branch so later, more specific alternatives take effect.
	var payment_info: Dictionary = {}
	var selected_cost_option := -1
	for option_index in range(cost_options.size() - 1, -1, -1):
		if not game_context.payment.canPayCosts(cost_options[option_index], source_card_data):
			continue
		var option_payment: Dictionary = game_context.payment.payCosts(cost_options[option_index], source_card_data, pre_selections)
		if option_payment.get("success", false):
			payment_info = option_payment
			selected_cost_option = option_index
			break
	if not payment_info.get("success", false):
		print("❌ Failed to pay activation costs for ", card_name_for_debug)
		return false

	# Execute payment: spend gold
	if payment_info.gold_to_pay > 0:
		if not game_context.game_data.spend_gold(payment_info.gold_to_pay, source_card_data):
			print("❌ Failed to spend gold for activation")
			return false

	# Execute payment: sacrifice cards
	for sacrifice_card_data in payment_info.cards_to_sacrifice:
		var dest_zone = GameZone.e.GRAVEYARD_PLAYER if sacrifice_card_data.playerOwned else GameZone.e.GRAVEYARD_OPPONENT
		# Starting the payment event pays the cost even if a replacement prevents the move.
		await game_context.execute_move_card(sacrifice_card_data, dest_zone, GameZone.e.UNKNOWN, -1, "Sacrifice", source_card_data)
		if not session.is_open:
			return false

	# Execute the ability effect using CardData (which persists even if Card is freed)
	var effect_context: Dictionary = {
		"SacrificedCards": payment_info.cards_to_sacrifice,
		"_AlternativeCostPaid": selected_cost_option > 0,
		"eventOwner": Effect.GameEventScript.Owner.PLAYER if controller_is_player else Effect.GameEventScript.Owner.OPPONENT,
		"eventOwnerRole": controller_role,
	}
	if selects_creature:
		effect_context.merge(frozen_target_parameters, true)
		effect_context["Targets"] = pre_selections.ability_targets.duplicate()
		effect_context[InstructionSequence.EXPLICIT_TARGET_FILTER] = targeting_filter
		effect_context[InstructionSequence.EXPLICIT_TARGET_POOL] = "Battlefield"
	await executeAbilityEffect(source_card_data, activated_ability, game_context, effect_context)
	if not session.is_open:
		return false
	activated_ability.mark_exhausted()

	print("✅ [ACTIVATED] Completed ability activation")
	return true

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
		or (resolved_parameters.has("Targets") and not resolved_parameters.get("Targets", []).is_empty())
	var has_targeting_spec = resolved_parameters.has("Target") or resolved_parameters.has("ValidCards") or resolved_parameters.has("ValidTargets")
	var requires_targets = (bool(target_conditions.get("required", false)) or EffectType.requires_targeting(effect_type_enum)) and not resolved_parameters.has("Affected")

	if not has_preselected_targets and has_targeting_spec:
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

	if requires_targets and not resolved_parameters.get("_SelectValidCardTargets", false) \
			and (not resolved_parameters.has("Targets") or resolved_parameters.get("Targets", []).is_empty()):
		print("⚠️ No valid targets resolved for required effect ", EffectType.type_to_string(effect_type_enum), " on ", source_card_data.cardName, " - cancelling effect")
		if resolved_parameters.get("subAbility_mode", "") == "if_failure" or resolved_parameters.has("alternativeResolve_effect_type"):
			return await EffectFactory.execute_effect(effect_type_enum, resolved_parameters, source_card_data, game_context)
		return OperationResult.new(OperationResult.Status.FAILED)

	# The instruction sequence validates conditions and handles alternatives.
	return await EffectFactory.execute_effect(effect_type_enum, resolved_parameters, source_card_data, game_context)

## Replacement Effect System (Legacy - kept for compatibility)
## New code should use ReplacementEffectManager instead

func onEffectTrigger(effect_context: Dictionary, game_context: MatchRuntime) -> Dictionary:
	"""Check for replacement effects that modify the given effect"""
	var modified_context = effect_context.duplicate()

	# Query GameData for cards in play
	var cards_data = game_context.game_data.get_cards_in_play()

	for card_data in cards_data:
		if card_data.replacement_abilities.is_empty():
			continue

		for ability in card_data.replacement_abilities:
			# Check if this replacement effect applies to the current effect
			if shouldReplacementEffectApply(ability, effect_context, card_data, game_context):
				# Apply the replacement effect
				modified_context = applyReplacementEffect(ability, modified_context, card_data)

	return modified_context

func shouldReplacementEffectApply(replacement_ability: ReplacementAbility, effect_context: Dictionary, replacement_source_data: CardData, game_context: MatchRuntime) -> bool:
	"""Check if a replacement effect should apply to the current effect"""
	var effect_type = effect_context.get("effect_type", "")
	var ability_event_type = replacement_ability.effect_parameters.get("event_type", "")

	# Check if the event type matches using ReplacementType for consistency
	# Convert both to standardized format for comparison
	var standardized_effect_type = _standardize_replacement_event_type(effect_type)
	var standardized_ability_type = _standardize_replacement_event_type(ability_event_type)

	if standardized_ability_type != standardized_effect_type:
		return false

	# Check ActiveZones condition
	var conditions = replacement_ability.effect_parameters.get("replacement_conditions", {})
	var active_zones = conditions.get("ActiveZones", "Any")

	if active_zones != "Any":
		var replacement_source_zone = game_context.game_data.get_card_zone(replacement_source_data)
		if active_zones == "Battlefield":
			if not GameZone.is_in_play(replacement_source_zone):
				return false
		elif active_zones == "Hand":
			if not GameZone.is_hand_zone(replacement_source_zone):
				return false
		# Add other zones as needed

	# Check ValidToken condition for token creation
	if standardized_effect_type == "CreateToken":
		var valid_token = conditions.get("ValidToken", "Any")
		if valid_token != "Any":
			if not isValidTokenCondition(valid_token, effect_context):
				return false

	return true

# Helper method to standardize replacement event types
func _standardize_replacement_event_type(event_type: String) -> String:
	match event_type:
		"CreateToken", "CREATE_TOKEN":
			return "CreateToken"
		_:
			return event_type

# Helper method to check if a zone condition is met
func _isZoneConditionMet(zone_condition: String, actual_zone: GameZone.e) -> bool:
	"""Check if the actual zone meets the specified zone condition"""
	if zone_condition == "Any":
		return true

	match zone_condition:
		"Battlefield":
			return GameZone.is_in_play(actual_zone)
		"Hand":
			return GameZone.is_hand_zone(actual_zone)
		"Graveyard":
			return actual_zone in [GameZone.e.GRAVEYARD_PLAYER, GameZone.e.GRAVEYARD_OPPONENT]
		"Deck":
			return actual_zone in [GameZone.e.DECK_PLAYER, GameZone.e.DECK_OPPONENT]
		_:
			return false

func isValidTokenCondition(condition: String, effect_context: Dictionary) -> bool:
	"""Check if the token being created matches the ValidToken condition"""
	if condition == "Any":
		return true

	# Parse condition like "Card.YouCtrl+Creature.Goblin"
	var conditions = condition.split("+")

	for single_condition in conditions:
		single_condition = single_condition.strip_edges()

		if single_condition == "Card.YouCtrl":
			# For now, assume all tokens are created under player control
			continue
		elif single_condition.begins_with("Creature."):
			# Check if token is a creature with specific subtype
			var required_subtype = single_condition.substr(9)  # Remove "Creature."
			var token_data = effect_context.get("token_data") as CardData

			if not token_data:
				return false

			# Check if it's a creature
			if not token_data.hasType(CardData.CardType.CREATURE):
				return false

			# Check if it has the required subtype
			if not token_data.subtypes or not (required_subtype in token_data.subtypes):
				return false

	return true

func applyReplacementEffect(replacement_ability: ReplacementAbility, effect_context: Dictionary, _replacement_source_data: CardData) -> Dictionary:
	"""Apply a replacement effect to modify the effect context"""
	var modified_context = effect_context.duplicate()
	var effect_params = replacement_ability.effect_parameters
	var replacement_type = effect_params.get("Type", "")

	match replacement_type:
		"AddToken":
			# Add additional tokens to be created
			var amount_to_add = int(effect_params.get("Amount", "0"))
			var current_amount = modified_context.get("tokens_to_create", 1)
			modified_context["tokens_to_create"] = current_amount + amount_to_add
			print("  Adding ", amount_to_add, " additional token(s). Total: ", modified_context["tokens_to_create"])
		_:
			print("  Unknown replacement type: ", replacement_type)

	return modified_context

func executeSpellEffects(card_data: CardData, game_context: MatchRuntime):
	"""Execute spell effects - handle targeting and effect resolution"""
	if not card_data.hasType(CardData.CardType.SPELL):
		print("❌ Tried to execute spell effects on non-spell card: ", card_data.cardName)
		return

	print("✨ Casting spell: ", card_data.cardName)

	# Get spell effects from the card
	var spell_effects = card_data.spell_effects

	if spell_effects.is_empty():
		print("⚠️ Spell has no effects to execute: ", card_data.cardName)
		return

	# Execute each spell effect
	for effect in spell_effects:
		await executeSpellEffect(card_data, effect, game_context)

	print("✨ Finished casting spell: ", card_data.cardName)

func executeSpellEffect(card_data: CardData, effect: Dictionary, game_context: MatchRuntime):
	"""Execute a single spell effect - converts to enum and calls executeAbilityEffect"""
	var effect_type_str = effect.get("effect_type", "")

	if effect_type_str.is_empty():
		print("❌ No effect_type specified for spell effect")
		return

	# Convert to unified ability format and execute through executeAbilityEffect
	var ability = {
		"type": "SpellEffect",
		"effect_type": effect_type_str,
			"effect_parameters": effect.get("effect_parameters", {}),
		"target_conditions": {}
	}

	await executeAbilityEffect(card_data, ability, game_context)

## Validation and Condition Checking
## Used by the deprecated trigger system and for card condition validation

func isValidCardCondition(condition: String, triggerSource_data: CardData, abilityOwner_data: CardData) -> bool:
	"""Check if the trigger source meets the ValidCard condition"""
	if condition == "Any":
		return true
	elif condition == "Card.Self":
		return triggerSource_data == abilityOwner_data
	elif condition == "Card.Other":
		return triggerSource_data != abilityOwner_data
	else:
		# Check if it's a subtype condition (e.g., "Goblin")
		if triggerSource_data and triggerSource_data.subtypes:
			return condition in triggerSource_data.subtypes

	return false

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
				"Cost": return target_card.goldCost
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
