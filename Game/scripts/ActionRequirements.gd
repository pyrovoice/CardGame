extends RefCounted
class_name ActionRequirements

var targets: ActionTargets
var costs: Array[ActionCosts] = []
var conditions: Array[ActionCondition] = []
var values: Array[XCost] = []

static func for_cast(card: CardData) -> ActionRequirements:
	var result := ActionRequirements.new()
	result.targets = ActionTargets.for_spell(card) if card.hasType(CardData.CardType.SPELL) else ActionTargets.new()
	if result.targets == null:
		return null
	result.costs.append(ActionCosts.for_cast(card))
	if not result.costs[0].valid:
		return null
	if card.x_cost_count > 0:
		result.values.append(XCost.new(result.costs[0]))
	for definition: String in card.getCastingConditions():
		var condition: ActionCondition = ActionCondition.parse(definition)
		if condition == null:
			return null
		result.conditions.append(condition)
	return result

static func for_activation(ability: ActivatedAbility) -> ActionRequirements:
	var result := ActionRequirements.new()
	result.targets = ActionTargets.for_activation(ability)
	if result.targets == null:
		return null
	result.costs.append(ActionCosts.for_activation(ability.activation_costs))
	for alternative: Array in ability.alternative_activation_costs:
		var definitions: Array[Dictionary] = []
		definitions.assign(alternative)
		result.costs.append(ActionCosts.for_activation(definitions))
	return result

func conditions_met(source: CardData, game: MatchRuntime, destination: GameZone.e) -> bool:
	for condition: ActionCondition in conditions:
		if not condition.is_met(source, game, destination):
			return false
	return true

func collect_values(context: ActionCosts.Context, selections: MatchSelections.CardPlaySelections) -> OperationResult:
	for value: XCost in values:
		var result: OperationResult = await value.collect(context, selections, targets)
		if not result.success:
			return result
	return OperationResult.new(OperationResult.Status.COMPLETED)
