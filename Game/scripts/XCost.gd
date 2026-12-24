extends RefCounted
class_name XCost

const CONTEXT_VALUE: String = "_ChosenX"

var _costs: ActionCosts

func _init(costs: ActionCosts) -> void:
	_costs = costs

func maximum(context: ActionCosts.Context, selections: MatchSelections.CardPlaySelections) -> int:
	context.selected = []
	if selections.replace_target:
		context.selected.append(selections.replace_target)
	return context.game.payment.maximum_affordable_value(_costs, context, context.game.payment.available_gold(context))

func collect(context: ActionCosts.Context, selections: MatchSelections.CardPlaySelections,
		targets: ActionTargets) -> OperationResult:
	var card: CardData = context.card
	var limit: int = maximum(context, selections)
	if limit < 0:
		return OperationResult.new(OperationResult.Status.FAILED)
	if selections.x_value == -1:
		if card.playerControlled:
			var choice: Variant = await context.game.choose_x(card, limit)
			if choice == null:
				return OperationResult.new(OperationResult.Status.CANCELLED)
			if not choice is int:
				push_error("XCost: invalid numeric choice")
				return OperationResult.new(OperationResult.Status.FAILED)
			if choice < 0:
				return OperationResult.new(OperationResult.Status.DECLINED)
			selections.x_value = choice
			limit = maximum(context, selections)
		else:
			selections.x_value = context.game.opponent_ai.choose_x(card, limit, targets)
			if selections.x_value < 0:
				return OperationResult.new(OperationResult.Status.FAILED)
	var chosen: int = maxi(0, selections.x_value)
	var valid: bool = selections.x_value >= -1 and context.game.payment.is_valid_paid_x(card, chosen) and chosen <= limit
	return OperationResult.new(OperationResult.Status.COMPLETED if valid else OperationResult.Status.FAILED)
