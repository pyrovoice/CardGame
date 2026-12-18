extends RefCounted
class_name InstructionSequence

const EXPLICIT_TARGET_FILTER: String = "_ExplicitTargetFilter"
const EXPLICIT_TARGET_POOL: String = "_ExplicitTargetPool"

static func run(effect: Effect, parameters: Dictionary, source: CardData, game: MatchRuntime) -> OperationResult:
	parameters = parameters.duplicate()
	var context: ResolutionContext = ResolutionContext.from_parameters(parameters)
	context.bind_interaction(game.interactions)
	if context.is_cancelled():
		return OperationResult.new(OperationResult.Status.CANCELLED)
	if not parameters.has("eventOwner") and context.event_owner != Effect.GameEventScript.Owner.UNASSIGNED:
		parameters["eventOwner"] = context.event_owner
		parameters["eventOwnerRole"] = context.owner_role
	parameters["ResolutionContext"] = context
	parameters["PreviousResult"] = context.previous_result.to_dictionary()
	Effect._resolve_previous_values(parameters)
	effect._parse_parameters(parameters, source, game)
	context.event_owner = effect.event_owner
	context.owner_role = parameters.get("eventOwnerRole", "")
	var step: OperationResult = OperationResult.new(OperationResult.Status.FAILED)
	if not effect.validate_parameters(parameters):
		push_error("InstructionSequence: invalid parameters for " + effect.get_script().resource_path)
		return step
	var explicit_targets_invalid: bool = _revalidate_explicit_targets(parameters, source, game)
	if not explicit_targets_invalid and effect.can_execute(parameters, source, game):
		var declined: bool = false
		for request: SelectionRequest in effect.declare_selections(parameters, source, game):
			request.with_source_card(source).with_context("instruction")
			parameters[request.result_key] = await game.select_cards(request)
			if context.is_cancelled():
				return OperationResult.new(OperationResult.Status.CANCELLED)
			declined = declined or parameters[request.result_key] == null
		effect._event_creation_failed = false
		effect._event_creation_declined = false
		var events: Array = await effect.create_events(parameters, source, game)
		if context.is_cancelled():
			return OperationResult.new(OperationResult.Status.CANCELLED)
		if not effect._event_creation_failed and not events.is_empty():
			step.status = OperationResult.Status.COMPLETED
			# Group only the visual flights. Each event still resolves separately,
			# including replacements, zone notifications and outcome records.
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
				event.parameters["ResolutionContext"] = context
				await game.event_resolver.resolve(event, game, context.lineage)
				step.events.append_array(event.result.events)
				step.affected_cards.append_array(event.result.affected_cards)
				if context.is_cancelled() or event.result.status == OperationResult.Status.CANCELLED:
					step.status = OperationResult.Status.CANCELLED
					break
				if not event.result.success:
					step.status = event.result.status
			if batch_graveyard_moves:
				await game.presentation.finish_movement_batch()
			if step.status == OperationResult.Status.CANCELLED:
				return step
		elif declined or effect._event_creation_declined:
			step.status = OperationResult.Status.DECLINED
		context.remembered_cards = step.affected_cards.duplicate()
	if context.is_cancelled():
		step.status = OperationResult.Status.CANCELLED
		return step
	if not step.success and not effect.alternative_resolve_effect_type.is_empty():
		var fallback: Dictionary = _inherit(effect.alternative_resolve_parameters, parameters)
		# A fallback replaces this failed instruction, not the preceding chain.
		fallback["ResolutionContext"] = context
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
				var follow_parameters: Dictionary = _inherit(fallback_continuation["parameters"], parameters)
				follow_parameters["ResolutionContext"] = context
				var follow_effect: Effect = EffectFactory.create_effect(fallback_continuation["effect_type"])
				if follow_effect:
					var follow_result: OperationResult = await run(follow_effect, follow_parameters, source, game)
					step.events.append_array(follow_result.events)
					step.affected_cards.append_array(follow_result.affected_cards)
					if not follow_result.success:
						step.status = follow_result.status
		return step
	var cumulative: OperationResult = context.previous_result.snapshot()
	cumulative.events.append_array(step.events)
	cumulative.affected_cards = step.affected_cards.duplicate()
	if not step.success:
		cumulative.status = step.status
	context.previous_result = cumulative
	var continuation: Dictionary = effect.prepare_continuation(parameters, cumulative.to_dictionary())
	if not continuation.is_empty():
		var next_parameters: Dictionary = _inherit(continuation["parameters"], parameters)
		next_parameters["ResolutionContext"] = context
		if continuation["queued"]:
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
					step.status = next_result.status
	return step

static func _revalidate_explicit_targets(parameters: Dictionary, source: CardData, game: MatchRuntime) -> bool:
	if not parameters.has(EXPLICIT_TARGET_FILTER):
		return false

	var selected_value: Variant = parameters.get("Targets", [])
	var selected_targets: Array[CardData] = []
	if selected_value is Array:
		selected_targets.assign(selected_value)

	var filter: String = str(parameters.get(EXPLICIT_TARGET_FILTER, ""))
	var eligible_targets: Array[CardData] = []
	match str(parameters.get(EXPLICIT_TARGET_POOL, "")):
		"Spell":
			# Reuse cast-time pool construction, including contextual graveyard queries.
			eligible_targets = game.casting.resolve_spell_target_pool(filter, source)
		"Battlefield":
			# Match the pool and filter dialect used when activated targets are selected.
			eligible_targets = game._matches_card_filter(filter, [], source)
		_:
			push_warning("InstructionSequence: unknown explicit target pool")

	var still_eligible: Array[CardData] = []
	for selected_target: CardData in selected_targets:
		if selected_target and selected_target in eligible_targets and selected_target not in still_eligible:
			still_eligible.append(selected_target)
	parameters["Targets"] = still_eligible
	if still_eligible.is_empty():
		return true
	return false

static func _inherit(child: Dictionary, parent: Dictionary) -> Dictionary:
	var inherited: Dictionary = child.duplicate()
	for key: String in ["eventOwner", "eventOwnerRole", "EventContext", "TriggeredCardData", "ReplacedCard", "Cause", "GeneralControllerIsPlayer"]:
		if not inherited.has(key) and parent.has(key):
			inherited[key] = parent[key]
	return inherited
