extends RefCounted
class_name ActionTargets

class Group:
	var requirements: Array[TargetRequirement] = []

	func prepare(source: CardData, game: MatchRuntime, policy: TargetRequirement.Policy,
			context: Dictionary) -> MatchSelections.SpellTargetBindings:
		var values: Dictionary = context.duplicate()
		var frozen: Dictionary = {}
		for index: int in range(requirements.size()):
			var requirement: TargetRequirement = requirements[index]
			var request: SelectionRequest = requirement.make_request(source, game, values)
			if request and requirement.single_binding and policy != TargetRequirement.Policy.PROMPT:
				var feasible: Array[CardData] = []
				for card: CardData in request.pool:
					var candidate: Dictionary = values.duplicate()
					requirement.bind(candidate, [card])
					if can_prepare(source, game, candidate, index + 1):
						feasible.append(card)
				request.pool = feasible
			var choice: MatchSelections.SelectionResult = await requirement.select_targets(request, game, policy)
			if not choice.success:
				return MatchSelections.SpellTargetBindings.new(choice.status)
			requirement.bind(values, choice.cards)
			frozen.merge(request.result_parameters, true)
		return _bindings(values, frozen)

	# Validation is synchronous; it uses the same prepared requests as collection.
	func validate(source: CardData, game: MatchRuntime, context: Dictionary,
			supplied: Dictionary) -> MatchSelections.SpellTargetBindings:
		var values: Dictionary = context.duplicate()
		var frozen: Dictionary = {}
		for requirement: TargetRequirement in requirements:
			var selected: Array[CardData] = requirement.from_bindings(supplied)
			var request: SelectionRequest = requirement.make_request(source, game, values)
			var choice: MatchSelections.SelectionResult = requirement.validate(request, selected)
			if not choice.success:
				return MatchSelections.SpellTargetBindings.new(choice.status)
			requirement.bind(values, choice.cards)
			frozen.merge(request.result_parameters, true)
		return _bindings(values, frozen)

	func _bindings(values: Dictionary, frozen: Dictionary) -> MatchSelections.SpellTargetBindings:
		var selected: Array[CardData] = []
		selected.assign(values.get("Targets", []))
		return MatchSelections.SpellTargetBindings.new(OperationResult.Status.COMPLETED,
			[selected[0] if not selected.is_empty() else null],
			[values.get("PowerSourceTarget")], [selected], [frozen])

	func can_prepare(source: CardData, game: MatchRuntime, context: Dictionary, index: int = 0) -> bool:
		if index == requirements.size():
			return true
		var requirement: TargetRequirement = requirements[index]
		var request: SelectionRequest = requirement.make_request(source, game, context, false)
		if request == null:
			return false
		if requirement.optional:
			var values: Dictionary = context.duplicate()
			requirement.bind(values, [])
			return can_prepare(source, game, values, index + 1)
		if request.effective_min() > request.effective_max():
			return false
		if requirement.single_binding:
			for card: CardData in request.pool:
				var values: Dictionary = context.duplicate()
				requirement.bind(values, [card])
				if can_prepare(source, game, values, index + 1):
					return true
			return false
		return index == requirements.size() - 1

	func accepts_supplied(source: CardData, game: MatchRuntime, context: Dictionary,
			supplied: Dictionary) -> bool:
		var values: Dictionary = context.duplicate()
		for requirement: TargetRequirement in requirements:
			var selected: Array[CardData] = requirement.from_bindings(supplied)
			var request: SelectionRequest = requirement.make_request(source, game, values, false)
			if not requirement.accepts(request, selected):
				return false
			requirement.bind(values, selected)
		return true

var groups: Array[Group] = []
var _frozen_parameters: Array[Dictionary] = []
var _supplied_bindings: MatchSelections.SpellTargetBindings

func use_supplied(selections: MatchSelections.CardPlaySelections) -> void:
	_supplied_bindings = MatchSelections.SpellTargetBindings.new(OperationResult.Status.COMPLETED,
		selections.spell_targets, selections.spell_source_targets, selections.spell_target_groups)

static func for_spell(card: CardData) -> ActionTargets:
	var result := ActionTargets.new()
	for effect: Dictionary in card.spell_effects:
		var parameters: Dictionary = effect.get("effect_parameters", {})
		if not result._add_group(parameters, true, card.cardName):
			return null
	return result

static func for_activation(ability: ActivatedAbility) -> ActionTargets:
	var result := ActionTargets.new()
	var parameters: Dictionary = ability.effect_parameters.duplicate(true)
	parameters.merge(ability.targeting_requirements, false)
	if not parameters.has("ValidTargets") and ability.effect_type in [
			EffectType.Type.REDIRECT_DAMAGE, EffectType.Type.PUMP]:
		parameters["ValidTargets"] = parameters.get("ValidCards", "Creature")
	if not result._add_group(parameters, false, ability.get_owner().cardName):
		return null
	return result

func _add_group(parameters: Dictionary, casting: bool, card_name: String) -> bool:
	var source_filter: String = str(parameters.get("SourceValidTargets", ""))
	if not source_filter.is_empty() and (not Effect.requires_target(parameters) or parameters.get("Optional", false)):
		push_error("SourceValidTargets requires mandatory source and recipient targets on " + card_name)
		return false
	if not Effect.requires_target(parameters):
		return true
	var group := Group.new()
	if not source_filter.is_empty():
		var source := TargetRequirement.new("spell_source_target_" + card_name if casting else "source_target",
			source_filter, {"NumCard": 1})
		source.binding_key = "PowerSourceTarget"
		source.single_binding = true
		source.caster_relative = true
		source.battlefield_only = true
		source.casting = casting
		group.requirements.append(source)
	var recipient := TargetRequirement.new("spell_target_" + card_name if casting else "target",
		str(parameters["ValidTargets"]), parameters)
	recipient.caster_relative = not source_filter.is_empty()
	recipient.battlefield_only = not casting
	recipient.casting = casting
	group.requirements.append(recipient)
	for requirement: TargetRequirement in group.requirements:
		if not requirement.is_valid():
			return false
	groups.append(group)
	return true

func collect(source: CardData, game: MatchRuntime, policy: TargetRequirement.Policy,
		context: Dictionary = {}) -> MatchSelections.SpellTargetBindings:
	var result := MatchSelections.SpellTargetBindings.new(OperationResult.Status.COMPLETED)
	for group: Group in groups:
		var selected: MatchSelections.SpellTargetBindings = await group.prepare(source, game, policy, context)
		if not selected.success:
			return selected
		_append(result, selected)
	_frozen_parameters = result.target_parameters.duplicate(true)
	return result

func validate(source: CardData, game: MatchRuntime, supplied: MatchSelections.SpellTargetBindings,
		context: Dictionary = {}) -> MatchSelections.SpellTargetBindings:
	var result := MatchSelections.SpellTargetBindings.new(OperationResult.Status.COMPLETED)
	for index: int in range(groups.size()):
		var values: Dictionary = context.duplicate()
		if index < _frozen_parameters.size():
			values.merge(_frozen_parameters[index], true)
		var bindings: Dictionary = _group_bindings(supplied, index)
		if bindings.get("PowerSourceTarget") and not groups[index].requirements[0].single_binding:
			push_error("ActionTargets: unexpected source-power target")
			return MatchSelections.SpellTargetBindings.new(OperationResult.Status.FAILED)
		var checked: MatchSelections.SpellTargetBindings = groups[index].validate(source, game, values, bindings)
		if not checked.success:
			return checked
		_append(result, checked)
	_frozen_parameters = result.target_parameters.duplicate(true)
	return result

func can_prepare(source: CardData, game: MatchRuntime, chosen_x: int) -> bool:
	var context: Dictionary = {XCost.CONTEXT_VALUE: chosen_x}
	for index: int in range(groups.size()):
		if _supplied_bindings:
			if not groups[index].accepts_supplied(source, game, context, _group_bindings(_supplied_bindings, index)):
				return false
		elif not groups[index].can_prepare(source, game, context):
			return false
	return true

func _group_bindings(supplied: MatchSelections.SpellTargetBindings, index: int) -> Dictionary:
	var selected: Array[CardData] = []
	if index < supplied.target_groups.size():
		selected.assign(supplied.target_groups[index])
	elif index < supplied.targets.size() and supplied.targets[index]:
		selected.append(supplied.targets[index])
	var result: Dictionary = {"Targets": selected}
	if index < supplied.source_targets.size():
		result["PowerSourceTarget"] = supplied.source_targets[index]
	return result

static func _append(result: MatchSelections.SpellTargetBindings, selected: MatchSelections.SpellTargetBindings) -> void:
	result.targets.append_array(selected.targets)
	result.source_targets.append_array(selected.source_targets)
	result.target_groups.append_array(selected.target_groups)
	result.target_parameters.append_array(selected.target_parameters)

func effect_context(bindings: MatchSelections.SpellTargetBindings) -> Dictionary:
	if groups.is_empty():
		return {}
	var result: Dictionary = bindings.target_parameters[0].duplicate()
	result["Targets"] = bindings.target_groups[0].duplicate()
	var recipient: TargetRequirement = groups[0].requirements.back()
	result[InstructionSequence.EXPLICIT_TARGET_FILTER] = recipient.description
	result[InstructionSequence.EXPLICIT_TARGET_POOL] = "Battlefield"
	result[InstructionSequence.EXPLICIT_TARGET_CASTER_RELATIVE] = recipient.caster_relative
	if groups[0].requirements.size() > 1:
		result["PowerSourceTarget"] = bindings.source_targets[0]
		result[InstructionSequence.EXPLICIT_POWER_SOURCE_FILTER] = groups[0].requirements[0].description
	return result
