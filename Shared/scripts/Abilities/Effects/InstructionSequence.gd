extends RefCounted
class_name InstructionSequence

static func run(effect: Effect, parameters: Dictionary, source: CardData, game: Game) -> OperationResult:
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
	if effect.can_execute(parameters, source, game):
		var declined: bool = false
		for request: SelectionRequest in effect.declare_selections(parameters, source, game):
			SelectionRequest.current = request
			request.with_casting_card(source).with_context("instruction")
			parameters[request.result_key] = await game.start_card_selection()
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
			for event: Effect.GameEventScript in events:
				if context.is_cancelled():
					step.status = OperationResult.Status.CANCELLED
					return step
				event.parameters["ResolutionContext"] = context
				await game.event_resolver.resolve(event, game, context.lineage)
				step.events.append_array(event.result.events)
				step.affected_cards.append_array(event.result.affected_cards)
				if context.is_cancelled() or event.result.status == OperationResult.Status.CANCELLED:
					step.status = OperationResult.Status.CANCELLED
					return step
				if not event.result.success:
					step.status = event.result.status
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
		var result: OperationResult = await run(fallback_effect, fallback, source, game)
		step.events.append_array(result.events)
		step.affected_cards.append_array(result.affected_cards)
		step.status = result.status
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

static func _inherit(child: Dictionary, parent: Dictionary) -> Dictionary:
	var inherited: Dictionary = child.duplicate()
	for key: String in ["eventOwner", "eventOwnerRole", "EventContext", "TriggeredCardData", "ReplacedCard", "Cause"]:
		if not inherited.has(key) and parent.has(key):
			inherited[key] = parent[key]
	return inherited
