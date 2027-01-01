extends RefCounted
class_name InstructionSequence

const EXPLICIT_TARGET_FILTER: String = "_ExplicitTargetFilter"
const EXPLICIT_TARGET_POOL: String = "_ExplicitTargetPool"
const EXPLICIT_TARGET_CASTER_RELATIVE: String = "_ExplicitTargetCasterRelative"
const EXPLICIT_POWER_SOURCE_FILTER: String = "_ExplicitPowerSourceFilter"

## Later declines or prevention cannot hide a failure; cancellation always wins.
static func _merge_failure_status(previous: OperationResult.Status, incoming: OperationResult.Status) -> OperationResult.Status:
	if previous == OperationResult.Status.CANCELLED or incoming == OperationResult.Status.CANCELLED:
		return OperationResult.Status.CANCELLED
	if previous == OperationResult.Status.FAILED or incoming == OperationResult.Status.FAILED:
		return OperationResult.Status.FAILED
	return incoming

static func run(effect: Effect, parameters: Dictionary, source: CardData, game: MatchRuntime,
		cast_move_authorization: RefCounted = null) -> OperationResult:
	parameters = parameters.duplicate()
	if parameters.has("BoundSourceCardData") and parameters["BoundSourceCardData"] != source:
		push_error("InstructionSequence: effect source does not match its bound source")
		return OperationResult.new(OperationResult.Status.FAILED)
	parameters["BoundSourceCardData"] = source
	if not parameters.has(CardAbility.SOURCE_ZONES):
		parameters[CardAbility.SOURCE_ZONES] = Effect.default_source_zones()
	var context: ResolutionContext = ResolutionContext.from_parameters(parameters)
	context.bind_interaction(game.interactions)
	if context.is_cancelled():
		return OperationResult.new(OperationResult.Status.CANCELLED)
	if not parameters.has("eventOwner") and context.event_owner != Effect.GameEventScript.Owner.UNASSIGNED:
		parameters["eventOwner"] = context.event_owner
		parameters["eventOwnerRole"] = context.owner_role
	parameters["ResolutionContext"] = context
	parameters["PreviousResult"] = context.previous_result.to_dictionary()
	if parameters.has("ForEach"):
		return await _run_repeated(effect, parameters, source, game, context)
	Effect._resolve_previous_values(parameters)
	var unsupported_extra_deck_move: bool = cast_move_authorization == null and effect is MoveCardEffect \
		and Effect.try_parse_destination(str(parameters.get("Origin", "")), true) == GameZone.e.EXTRA_DECK_PLAYER \
		and (not parameters.has("Targets") or parameters.get("_SelectValidCardTargets", false) \
			or (parameters["Targets"] is Array and parameters["Targets"].is_empty())) \
		and parameters.get("Defined", "") != "Self" \
		and parameters.get("Affected", "") not in ["Card.Triggered", "Card.Remembered", "Card.InFrontOfMe"]
	var explicit_targets_invalid: bool = _revalidate_explicit_targets(parameters, source, game)
	if not explicit_targets_invalid and not LingeringEffect.bind_resolution_values(parameters, source, game):
		return OperationResult.new(OperationResult.Status.FAILED)
	if not explicit_targets_invalid and not _resolve_power_formulas(parameters, source, game):
		return OperationResult.new(OperationResult.Status.FAILED)
	if not unsupported_extra_deck_move and not explicit_targets_invalid and not parameters.has("Targets") \
			and parameters.get("Target", "") in TargetResolver.TARGETS:
		parameters["Targets"] = TargetResolver.resolve_targets(parameters, source, game)
	# Direct spell/continuation execution does not pass through MatchAbilities.
	var choice: String = str(parameters.get("Choice", "")).to_lower()
	if not unsupported_extra_deck_move and not explicit_targets_invalid and not parameters.has("_SelectValidCardTargets") \
			and not parameters.has("Targets") and not parameters.has(EXPLICIT_TARGET_FILTER) \
			and not parameters.has("Target") and not parameters.has("Affected") and parameters.has("ValidCards") \
			and (choice == "player" or (choice == "random" and parameters.has("NumCard"))):
		parameters["Targets"] = TargetResolver.resolve_targets(parameters, source, game)
		parameters["_SelectValidCardTargets"] = true
	var uses_card_choice: bool = parameters.get("_SelectValidCardTargets", false) \
		or ((parameters.has("ValidCard") or parameters.has("ValidCards")) and not parameters.has("Targets") \
			and not parameters.has("Target") and not parameters.has(EXPLICIT_TARGET_FILTER) \
			and parameters.get("Defined", "") != "Self")
	var has_choice_controls: bool = parameters.has("ChoiceMode") or parameters.has("ChoiceMin") \
		or parameters.has("ChoiceMax")
	if not unsupported_extra_deck_move and not explicit_targets_invalid and uses_card_choice and has_choice_controls and choice != "player":
		push_error("InstructionSequence: choice count controls require Choice$ Player")
		return OperationResult.new(OperationResult.Status.FAILED)
	if not unsupported_extra_deck_move and not explicit_targets_invalid and uses_card_choice and choice == "player":
		var count_value: Variant = parameters.get("NumCard", 1)
		if not count_value is int:
			push_error("InstructionSequence: NumCard must resolve to an integer")
			return OperationResult.new(OperationResult.Status.FAILED)
		if Effect._player_choice_limits(parameters, count_value, 0).is_empty():
			return OperationResult.new(OperationResult.Status.FAILED)
	var execution_context := EffectExecutionContext.new(parameters, source, game)
	# Slots are not cards and cannot be offered as candidates to a move effect.
	# Reject the attempted operation before an empty selection can short-circuit it.
	if unsupported_extra_deck_move and not explicit_targets_invalid:
		var condition: String = str(parameters.get("Condition", ""))
		if condition.is_empty() or execution_context.condition_matches(condition):
			print("NOT IMPLEMENTED YET")
	var empty_chosen_pool: bool = false
	var target_selection_declined: bool = false
	if not unsupported_extra_deck_move and not explicit_targets_invalid and parameters.get("_SelectValidCardTargets", false):
		var count_value: Variant = parameters.get("NumCard", 1)
		if not count_value is int:
			push_error("InstructionSequence: NumCard must resolve to an integer")
			return OperationResult.new(OperationResult.Status.FAILED)
		var pool: Array[CardData] = []
		pool.assign(parameters.get("Targets", []))
		if choice not in ["player", "random"]:
			push_error("InstructionSequence: unsupported card choice '" + choice + "'")
			return OperationResult.new(OperationResult.Status.FAILED)
		effect._event_creation_failed = false
		effect._event_creation_declined = false
		var request: SelectionRequest = effect.make_selection_request(pool, parameters)
		if request == null:
			return OperationResult.new(OperationResult.Status.FAILED)
		var selected: Array[CardData] = await effect.select_cards(request, choice, execution_context)
		if context.is_cancelled():
			return OperationResult.new(OperationResult.Status.CANCELLED)
		if effect._event_creation_failed:
			return OperationResult.new(OperationResult.Status.FAILED)
		target_selection_declined = effect._event_creation_declined
		parameters["Targets"] = selected
		parameters.erase("_SelectValidCardTargets")
		empty_chosen_pool = selected.is_empty()
	var resolved_empty_random_pool: bool = false
	if not unsupported_extra_deck_move and not explicit_targets_invalid and not parameters.has(EXPLICIT_TARGET_FILTER) \
			and parameters.get("_LimitBoundTargetPool", false):
		var count: int = int(parameters.get("NumCard", 0))
		var pool: Array = parameters.get("Targets", []).duplicate()
		if String(parameters.get("Choice", "")).to_lower() == "random":
			if count <= 0:
				parameters["Targets"] = []
				resolved_empty_random_pool = true
			elif pool.size() > count:
				pool.shuffle()
				parameters["Targets"] = pool.slice(0, count)
	parameters.erase("_LimitBoundTargetPool")
	# A failed target needs continuation metadata, but must not evaluate its values.
	effect._parse_parameters(parameters, source, game, not explicit_targets_invalid)
	context.event_owner = effect.event_owner
	context.owner_role = parameters.get("eventOwnerRole", "")
	var effect_parameters: Dictionary = EffectExecutionContext.effect_parameters(parameters)
	var step: OperationResult = OperationResult.new(
		OperationResult.Status.DECLINED if target_selection_declined else OperationResult.Status.FAILED)
	if not effect.validate_parameters(effect_parameters):
		push_error("InstructionSequence: invalid parameters for " + effect.get_script().resource_path)
		return step
	if not unsupported_extra_deck_move and not explicit_targets_invalid and not empty_chosen_pool and not resolved_empty_random_pool \
			and effect.can_execute(effect_parameters, execution_context):
		var declined: bool = false
		for request: SelectionRequest in effect.declare_selections(effect_parameters, execution_context):
			request.with_context("instruction")
			parameters[request.result_key] = await execution_context.select_cards(request)
			effect_parameters[request.result_key] = parameters[request.result_key]
			if context.is_cancelled():
				return OperationResult.new(OperationResult.Status.CANCELLED)
			declined = declined or parameters[request.result_key] == null
		effect._event_creation_failed = false
		effect._event_creation_declined = false
		var events: Array = await effect.create_events(effect_parameters, execution_context)
		if context.is_cancelled():
			return OperationResult.new(OperationResult.Status.CANCELLED)
		if not effect._event_creation_failed and not events.is_empty():
			step.status = OperationResult.Status.COMPLETED
			var batch_graveyard_moves: bool = effect.get_script().resource_path == \
				"res://Shared/scripts/Abilities/Effects/MoveCardEffect.gd" and events.size() > 1
			for candidate: Effect.GameEventScript in events:
				if candidate.parameters.get("OriginZone", GameZone.e.UNKNOWN) not in [
						GameZone.e.GRAVEYARD_PLAYER, GameZone.e.GRAVEYARD_OPPONENT] \
						or candidate.parameters.get("DestinationZone", GameZone.e.UNKNOWN) not in [
						GameZone.e.GRAVEYARD_PLAYER, GameZone.e.GRAVEYARD_OPPONENT]:
					batch_graveyard_moves = false
					break
			if batch_graveyard_moves:
				game.presentation.begin_movement_batch()
			for event: Effect.GameEventScript in events:
				if context.is_cancelled():
					step.status = OperationResult.Status.CANCELLED
					break
				if cast_move_authorization and effect is MoveCardEffect \
						and event.event_type == EffectType.Type.MOVE_CARD:
					event._cast_move_authorization = cast_move_authorization
				event.parameters["ResolutionContext"] = context
				await game.event_resolver.resolve(event, game, context.lineage)
				step.events.append_array(event.result.events)
				step.affected_cards.append_array(event.result.affected_cards)
				if context.is_cancelled() or event.result.status == OperationResult.Status.CANCELLED:
					step.status = OperationResult.Status.CANCELLED
					break
				if not event.result.success:
					step.status = _merge_failure_status(step.status, event.result.status)
			if batch_graveyard_moves:
				await game.presentation.finish_movement_batch()
			if step.status == OperationResult.Status.CANCELLED:
				return step
		elif effect._event_creation_failed:
			step.status = _merge_failure_status(step.status, OperationResult.Status.FAILED)
		elif declined or effect._event_creation_declined:
			step.status = OperationResult.Status.DECLINED
		context.remembered_cards = step.affected_cards.duplicate()
	if context.is_cancelled():
		step.status = OperationResult.Status.CANCELLED
		return step
	if not step.success and not effect.alternative_resolve_effect_type.is_empty():
		var fallback: Dictionary = ResolutionContext.derive_instruction(parameters, effect.alternative_resolve_parameters)
		var fallback_effect: Effect = EffectFactory.create_effect(EffectType.string_to_type(effect.alternative_resolve_effect_type))
		if not fallback_effect:
			return step
		var before_fallback: OperationResult = context.previous_result.snapshot()
		before_fallback.events.append_array(step.events)
		before_fallback.affected_cards = step.affected_cards.duplicate()
		context.previous_result = before_fallback
		var result: OperationResult = await run(fallback_effect, fallback, source, game)
		step.events.append_array(result.events)
		step.affected_cards.append_array(result.affected_cards)
		step.status = result.status
		if context.is_cancelled() or result.status == OperationResult.Status.CANCELLED:
			step.status = OperationResult.Status.CANCELLED
			return step
		# Explicit conditionals belong to the replaced instruction and remain
		# skipped. Draft and Recycle also treat their default continuation as
		# success-only for the original instruction.
		if parameters.get("subAbility_mode", "always") == "always" \
				and not (effect is DraftEffect or effect is RecycleEffect):
			var fallback_continuation: Dictionary = effect.prepare_continuation(parameters, context.previous_result.to_dictionary())
			if not fallback_continuation.is_empty():
				var follow_parameters: Dictionary = ResolutionContext.derive_instruction(parameters, fallback_continuation["parameters"])
				var follow_effect: Effect = EffectFactory.create_effect(fallback_continuation["effect_type"])
				if follow_effect:
					var follow_result: OperationResult = await run(follow_effect, follow_parameters, source, game)
					step.events.append_array(follow_result.events)
					step.affected_cards.append_array(follow_result.affected_cards)
					if not follow_result.success:
						step.status = _merge_failure_status(step.status, follow_result.status)
		return step
	var cumulative: OperationResult = context.previous_result.snapshot()
	cumulative.events.append_array(step.events)
	cumulative.affected_cards = step.affected_cards.duplicate()
	if not step.success:
		cumulative.status = _merge_failure_status(cumulative.status, step.status)
	context.previous_result = cumulative
	var continuation: Dictionary = effect.prepare_continuation(parameters, cumulative.to_dictionary())
	if not continuation.is_empty():
		var next_parameters: Dictionary = ResolutionContext.derive_instruction(parameters, continuation["parameters"])
		if continuation["queued"]:
			next_parameters["ResolutionContext"] = context.for_queued_continuation()
			var combat_context: Dictionary = game.combat.ending_context()
			if not combat_context.is_empty():
				next_parameters["CombatEndingContext"] = combat_context
			game.trigger_queue.add_resolvable(source, {
				"type": "InstructionContinuation", "effect_type": continuation["effect_type"]
			}, next_parameters)
		else:
			var next_effect: Effect = EffectFactory.create_effect(continuation["effect_type"])
			if next_effect:
				var next_result: OperationResult = await run(next_effect, next_parameters, source, game)
				step.events.append_array(next_result.events)
				step.affected_cards.append_array(next_result.affected_cards)
				if not next_result.success:
					step.status = _merge_failure_status(step.status, next_result.status)
	return step

static func _run_repeated(effect: Effect, parameters: Dictionary, source: CardData,
		game: MatchRuntime, context: ResolutionContext) -> OperationResult:
	var iterations: Dictionary = _iteration_entries(parameters, context)
	if not iterations["valid"]:
		return OperationResult.new(OperationResult.Status.FAILED)
	var instruction: Dictionary = parameters.duplicate()
	instruction.erase("ForEach")
	instruction.erase("subAbility_effect_type")
	instruction.erase("subAbility_parameters")
	instruction.erase("subAbility_mode")
	var bindings_value: Variant = instruction.get(MatchSelections.TARGET_BINDINGS)
	if instruction.has(MatchSelections.TARGET_BINDINGS) and not bindings_value is MatchSelections.TargetBindings:
		push_error("InstructionSequence: invalid target bindings")
		return OperationResult.new(OperationResult.Status.FAILED)
	var target_bindings: MatchSelections.TargetBindings = bindings_value
	instruction.erase(MatchSelections.TARGET_BINDINGS)
	if instruction.get("_SelectValidCardTargets", false):
		instruction.erase("_SelectValidCardTargets")
		instruction.erase("Targets")
	if target_bindings and target_bindings.target_groups.size() != iterations["entries"].size():
		push_error("InstructionSequence: target group count does not match the instruction repetitions")
		return OperationResult.new(OperationResult.Status.FAILED)
	var step := OperationResult.new(OperationResult.Status.COMPLETED)
	var previous_iteration: Dictionary = context.iteration_entry
	var index: int = 0
	for entry: Dictionary in iterations["entries"]:
		context.iteration_entry = entry
		var current: Dictionary = instruction.duplicate()
		if target_bindings:
			current.merge(target_bindings.parameters_for(index), true)
		var result: OperationResult = await run(effect, current, source, game)
		step.events.append_array(result.events)
		step.affected_cards.append_array(result.affected_cards)
		index += 1
		if not result.success:
			step.status = _merge_failure_status(step.status, result.status)
		if context.is_cancelled() or result.status == OperationResult.Status.CANCELLED:
			step.status = OperationResult.Status.CANCELLED
			break
	context.iteration_entry = previous_iteration
	if step.status == OperationResult.Status.CANCELLED:
		return step
	context.remembered_cards = step.affected_cards.duplicate()
	context.previous_result.affected_cards = step.affected_cards.duplicate()
	var continuation: Dictionary = effect.prepare_continuation(parameters, context.previous_result.to_dictionary())
	if not continuation.is_empty():
		var next_parameters: Dictionary = ResolutionContext.derive_instruction(parameters, continuation["parameters"])
		if continuation["queued"]:
			next_parameters["ResolutionContext"] = context.for_queued_continuation()
			var combat_context: Dictionary = game.combat.ending_context()
			if not combat_context.is_empty():
				next_parameters["CombatEndingContext"] = combat_context
			game.trigger_queue.add_resolvable(source, {
				"type": "InstructionContinuation", "effect_type": continuation["effect_type"]
			}, next_parameters)
		else:
			var next_effect: Effect = EffectFactory.create_effect(continuation["effect_type"])
			if next_effect:
				var next_result: OperationResult = await run(next_effect, next_parameters, source, game)
				step.events.append_array(next_result.events)
				step.affected_cards.append_array(next_result.affected_cards)
				if not next_result.success:
					step.status = _merge_failure_status(step.status, next_result.status)
	return step

static func _iteration_entries(parameters: Dictionary, context: ResolutionContext) -> Dictionary:
	if not parameters.has("ForEach"):
		return {"valid": true, "entries": [{}]}
	var path: PackedStringArray = str(parameters["ForEach"]).split(".")
	var colors: Dictionary = {"Red": CardData.CardColor.RED, "Green": CardData.CardColor.GREEN,
		"Blue": CardData.CardColor.BLUE, "White": CardData.CardColor.WHITE, "Black": CardData.CardColor.BLACK}
	if path.size() != 4 or path[0] != "Paid" or path[2] != "Colors" \
			or path[1] not in ["Sacrifices", "Replacements", "Recycled"] or not colors.has(path[3]):
		push_error("InstructionSequence: unsupported ForEach '" + str(parameters["ForEach"]) + "'")
		return {"valid": false, "entries": []}
	var selected: Array[Dictionary] = []
	if context.paid_cost:
		var entries: Array[Dictionary]
		match path[1]:
			"Sacrifices": entries = context.paid_cost.sacrifices
			"Replacements": entries = context.paid_cost.replacements
			"Recycled": entries = context.paid_cost.recycled
		for entry: Dictionary in entries:
			var characteristics: LastKnownInformation = entry["characteristics"]
			if colors[path[3]] in characteristics.colors:
				selected.append(entry)
	return {"valid": true, "entries": selected}

static func _revalidate_explicit_targets(parameters: Dictionary, source: CardData, game: MatchRuntime) -> bool:
	if parameters.has(EXPLICIT_TARGET_FILTER):
		var selected_value: Variant = parameters.get("Targets", [])
		var selected_targets: Array[CardData] = []
		if selected_value is Array:
			selected_targets.assign(selected_value)

		var filter: String = str(parameters.get(EXPLICIT_TARGET_FILTER, ""))
		var eligible_targets: Array[CardData] = []
		match str(parameters.get(EXPLICIT_TARGET_POOL, "")):
			"Spell":
				# Reuse cast-time pool construction, including contextual graveyard queries.
				eligible_targets = game.casting.resolve_spell_target_pool(
					filter, source, bool(parameters.get(EXPLICIT_TARGET_CASTER_RELATIVE, false)),
					parameters.get(CardAbility.SOURCE_ZONES))
			"Battlefield":
				var requirement := TargetRequirement.new("resolution_target", filter)
				requirement.battlefield_only = true
				requirement.caster_relative = bool(parameters.get(EXPLICIT_TARGET_CASTER_RELATIVE, false))
				eligible_targets = requirement.pool(source, game, parameters)
			_:
				push_warning("InstructionSequence: unknown explicit target pool")

		var still_eligible: Array[CardData] = []
		for selected_target: CardData in selected_targets:
			if selected_target and selected_target in eligible_targets and selected_target not in still_eligible:
				still_eligible.append(selected_target)
		parameters["Targets"] = still_eligible
		if still_eligible.is_empty():
			return true

	if parameters.has(EXPLICIT_POWER_SOURCE_FILTER):
		var source_target: CardData = parameters.get("PowerSourceTarget")
		var source_filter: String = str(parameters[EXPLICIT_POWER_SOURCE_FILTER])
		if not source_target or source_target not in game.casting.resolve_spell_source_pool(
				source_filter, source, true, parameters.get(CardAbility.SOURCE_ZONES)):
			return true
	return false

static func _resolve_power_formulas(parameters: Dictionary, source: CardData, game: MatchRuntime) -> bool:
	for key: String in ["NumDamage", "Amount", "NumCard", "Num", "NumCards", "PowerBonus", "ToughnessBonus",
			"ChoiceMin", "ChoiceMax"]:
		var value: Variant = parameters.get(key)
		if not value is String:
			continue
		var expression: String = value
		if expression.is_valid_int():
			parameters[key] = int(expression)
			continue
		if expression in ["Card.Source.Power", "Card.SourceTarget.Power"]:
			var power: Variant = Effect.resolve_power_formula(expression, source, game, parameters)
			if power == null:
				push_error("InstructionSequence: could not resolve " + expression + " for " +
					str(parameters.get("effect_type", "effect")))
				return false
			parameters[key] = int(power)
			continue
		if key not in ["NumCard", "PowerBonus", "ChoiceMin", "ChoiceMax"]:
			continue
		if expression in ["Card.Remembered.Power", "Card.Remembered.Toughness"]:
			parameters[key] = Effect.resolve_numeric(expression, ResolutionContext.from_parameters(parameters))
			continue
		if expression == "FightsWonThisTurn":
			var owner: int = Effect.source_event_owner(parameters, source, game)
			if owner == Effect.GameEventScript.Owner.UNASSIGNED:
				push_error("InstructionSequence: source controller is unavailable for FightsWonThisTurn")
				return false
			var player_perspective: bool = owner != Effect.GameEventScript.Owner.OPPONENT
			parameters[key] = game.data.fights_won_this_turn(player_perspective)
			continue
		push_error("InstructionSequence: invalid numeric value '" + expression + "' for " + key)
		return false
	return true
