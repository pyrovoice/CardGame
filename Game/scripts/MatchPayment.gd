extends RefCounted
class_name MatchPayment

const GameEventScript = preload("res://Shared/scripts/Abilities/Events/GameEvent.gd")

class CastPayment:
	var gold: int = 0
	var sacrifices: Array[CardData] = []
	var recycle_candidates: Array[CardData] = []
	var recycle_count: int = 0
	var cast_discount_ids: Array[int] = []

## Match-owned service for handling card payment logic (gold costs + additional costs)
## This class manages all logic related to checking if cards can be paid for and actually paying for them

# Reference to the current game instance for accessing game state
var _game_ref: WeakRef
var current_game: MatchRuntime:
	get:
		return _game_ref.get_ref() as MatchRuntime if _game_ref else null

func set_game_context(runtime: MatchRuntime):
	"""Set the current game context for payment operations"""
	_game_ref = weakref(runtime)

func canPayCosts(costs: Array[Dictionary], source_card_data: CardData) -> bool:
	"""Check if costs can be paid - used for both card play and ability activation

	Args:
		costs: Array of cost dictionaries (e.g., from activation_costs or additional_costs)
		source_card_data: The card data with the costs
	"""
	return can_pay_requirements(ActionCosts.for_activation(costs), source_card_data)

func can_pay_requirements(costs: ActionCosts, source: CardData) -> bool:
	return current_game != null and costs.valid \
		and (costs.gold == 0 or current_game.game_data.has_gold(costs.gold, source)) \
		and sacrifice_plan(costs, source).get("success", false)

func get_activation_cost_options(ability: ActivatedAbility) -> Array[Array]:
	var options: Array[Array] = [ability.activation_costs]
	for alternative: Array in ability.alternative_activation_costs:
		var costs: Array[Dictionary] = []
		costs.assign(alternative)
		options.append(costs)
	return options

func canPayAnyActivationCost(ability: ActivatedAbility, source_card_data: CardData) -> bool:
	for cost_option in get_activation_cost_options(ability):
		if canPayCosts(cost_option, source_card_data):
			return true
	return false

func select_activation_cost(options: Array[Array], source: CardData,
		selections: MatchSelections.CardPlaySelections, automated: bool) -> int:
	var requirements: Array[ActionCosts] = []
	for option: Array in options:
		var definitions: Array[Dictionary] = []
		definitions.assign(option)
		requirements.append(ActionCosts.for_activation(definitions))
	return await choose_cost_requirements(requirements, source, selections, automated)

func choose_cost_requirements(options: Array[ActionCosts], source: CardData,
		selections: MatchSelections.CardPlaySelections, automated: bool) -> int:
	if selections.activation_cost_option != -1:
		var index: int = selections.activation_cost_option
		if index < 0 or index >= options.size():
			push_warning("MatchPayment: invalid activation cost option")
			return -1
		return index if pay_requirements(options[index], source, selections).get("success", false) else -1
	var indices: Array[int] = []
	var payments: Array[Dictionary] = []
	var labels: Array[String] = []
	for index: int in range(options.size() - 1, -1, -1):
		var payment: Dictionary = pay_requirements(options[index], source, selections)
		if not payment.get("success", false):
			continue
		var duplicate: bool = false
		for existing: Dictionary in payments:
			if existing["gold_to_pay"] == payment["gold_to_pay"] \
					and existing["cards_to_sacrifice"].size() == payment["cards_to_sacrifice"].size():
				duplicate = payment["cards_to_sacrifice"].all(
					func(card: CardData) -> bool: return card in existing["cards_to_sacrifice"])
				if duplicate:
					break
		if not duplicate:
			indices.append(index)
			payments.append(payment)
			labels.append(options[index].label())
	if indices.is_empty():
		return -1
	if automated or indices.size() == 1:
		return indices[0]
	var answer: Variant = await current_game.choose_payment(labels, source)
	if not answer is int or answer < 0:
		return -1
	if answer >= indices.size():
		push_warning("MatchPayment: invalid payment choice")
		return -1
	return indices[answer]

func get_sacrifice_candidates(cost: Dictionary, source_card_data: CardData) -> Array[CardData]:
	if not current_game or not source_card_data:
		return []
	return ActionCosts.Sacrifice.new(cost).candidates(source_card_data, current_game)

## Find a disjoint assignment for every sacrifice slot. Self is implicit in
## user selections; all other slots must be selected exactly once.
func sacrifice_plan(costs: ActionCosts, source: CardData, excluded: Array[CardData] = [],
		selected: Array[CardData] = [], exact: bool = false) -> Dictionary:
	if not current_game or not source or not costs or not costs.valid:
		print("Cannot plan sacrifice payment without valid costs, a match and source")
		return {"success": false}
	var slots: Array = []
	var implicit: Array[CardData] = []
	for requirement: ActionCosts.Sacrifice in costs.sacrifices:
		var cost: Dictionary = requirement.definition
		var count: int = int(cost.get("count", 1))
		if count < 0:
			return {"success": false}
		var candidates: Array[CardData] = requirement.candidates(source, current_game)
		if cost.get("target", "") == "Self":
			if count != 1 or source not in candidates or source in excluded or source in implicit:
				return {"success": false}
			implicit.append(source)
		else:
			for _i: int in range(count):
				slots.append(candidates)
	var chosen: Array[CardData] = selected.duplicate()
	for card: CardData in implicit:
		chosen.erase(card)
	var used: Array[CardData] = excluded.duplicate()
	used.append_array(implicit)
	if chosen.size() > slots.size() or (exact and chosen.size() != slots.size()):
		return {"success": false}
	var seen: Array[CardData] = used.duplicate()
	for card: CardData in chosen:
		if not card or card in seen:
			return {"success": false}
		seen.append(card)
	var assignment: Array[CardData] = []
	if not _assign_sacrifice_slots(slots, 0, used, chosen, exact, assignment):
		return {"success": false}
	var all_cards: Array[CardData] = implicit.duplicate()
	all_cards.append_array(assignment)
	return {"success": true, "cards": all_cards, "selected": assignment}

func _assign_sacrifice_slots(slots: Array, index: int, used: Array[CardData],
		selected: Array[CardData], exact: bool, assignment: Array[CardData]) -> bool:
	if index == slots.size():
		for required: CardData in selected:
			if required not in assignment:
				return false
		return true
	for candidate: CardData in slots[index]:
		if candidate in used or (exact and candidate not in selected):
			continue
		used.append(candidate)
		assignment.append(candidate)
		if _assign_sacrifice_slots(slots, index + 1, used, selected, exact, assignment):
			return true
		used.pop_back()
		assignment.pop_back()
	return false

func collect_cast_payment(card: CardData, destination: GameZone.e,
		mode: CardCastCoordinator.Mode, costs: ActionCosts = null) -> MatchSelections.CardPlaySelections:
	if costs == null:
		costs = ActionCosts.for_cast(card)
	var selections := MatchSelections.CardPlaySelections.new()
	var automated: bool = not card.playerControlled
	if not costs.replacements.is_empty():
		var pool: Array[CardData] = costs.replacements[0].candidates(card, current_game)
		if not pool.is_empty():
			if automated and mode == CardCastCoordinator.Mode.PAID:
				if not _canAffordAt(card, [], destination) \
						or not sacrifice_plan(costs, card).get("success", false):
					for target: CardData in pool:
						var excluded: Array[CardData] = [target]
						if _canAffordAt(card, excluded, destination) \
								and sacrifice_plan(costs, card, excluded).get("success", false):
							selections.replace_target = target
							break
			elif not automated and not pool.is_empty():
				var request: SelectionRequest = SelectionRequest.new().with_pool(pool).optional() \
					.with_context("replace_for_" + card.cardName).with_casting_card(card)
				var selected: Variant = await current_game.select_cards(request)
				if selected == null:
					selections.cancelled = true
					return selections
				if not selected.is_empty():
					selections.set_replace_target(selected[0])
	if not costs.sacrifices.is_empty():
		var excluded: Array[CardData] = []
		if selections.replace_target:
			excluded.append(selections.replace_target)
		var choice: Dictionary = await select_sacrifice_requirements(
			[costs], card, excluded, automated, true)
		if not choice.get("success", false):
			selections.cancelled = true
			return selections
		selections.sacrifice_targets.assign(choice["selected"])
	return selections

## Selection counts span the feasible branches; payment revalidates the complete
## selection against one branch, preferring the most specific matching alternative.
func select_sacrifices(options: Array, source: CardData, excluded: Array[CardData] = [],
		automated: bool = false, casting: bool = false) -> Dictionary:
	var requirements: Array[ActionCosts] = []
	for option: Array in options:
		var definitions: Array[Dictionary] = []
		definitions.assign(option)
		requirements.append(ActionCosts.for_activation(definitions))
	return await select_sacrifice_requirements(requirements, source, excluded, automated, casting)

func select_sacrifice_requirements(options: Array[ActionCosts], source: CardData, excluded: Array[CardData],
		automated: bool, casting: bool) -> Dictionary:
	var pool: Array[CardData] = []
	var preferred: Array[CardData] = []
	var minimum: int = -1
	var maximum: int = 0
	for index: int in range(options.size() - 1, -1, -1):
		var costs: ActionCosts = options[index]
		# Casting gold is validated with its discounts and X, not as an activation cost.
		if not costs.valid or (not casting and not can_pay_requirements(costs, source)):
			continue
		var plan: Dictionary = sacrifice_plan(costs, source, excluded)
		if not plan.get("success", false):
			continue
		var option_selected: Array[CardData] = []
		option_selected.assign(plan["selected"])
		if minimum < 0:
			preferred = option_selected
			minimum = option_selected.size()
		minimum = mini(minimum, option_selected.size())
		maximum = maxi(maximum, option_selected.size())
		for requirement: ActionCosts.Sacrifice in costs.sacrifices:
			var cost: Dictionary = requirement.definition
			if cost.get("target", "") != "Self":
				for candidate: CardData in requirement.candidates(source, current_game):
					var forced: Array[CardData] = [candidate]
					var implicit_self: bool = false
					for other: ActionCosts.Sacrifice in costs.sacrifices:
						if other.definition.get("target", "") == "Self" and candidate == source:
							implicit_self = true
					if not implicit_self and candidate not in excluded and candidate not in pool \
							and sacrifice_plan(costs, source, excluded, forced).get("success", false):
						pool.append(candidate)
	if minimum < 0:
		return {"success": false}
	if maximum == 0 or automated:
		return {"success": true, "selected": preferred}
	var request: SelectionRequest = SelectionRequest.new().with_pool(pool).with_count(maximum) \
		.with_min_count(minimum).with_max_count(maximum) \
		.with_description("sacrifice cost").with_context("sacrifice_for_" + source.cardName).with_source_card(source)
	if casting:
		request.with_casting_card(source)
	var answer: Variant = await current_game.select_cards(request)
	if not answer is Array:
		return {"success": false}
	var selected: Array[CardData] = []
	selected.assign(answer)
	for costs: ActionCosts in options:
		if costs.valid and (casting or can_pay_requirements(costs, source)) \
				and sacrifice_plan(costs, source, excluded, selected, true).get("success", false):
			return {"success": true, "selected": selected}
	return {"success": false}

func canPayCard(card_data: CardData, destination_zone: GameZone.e = GameZone.e.UNKNOWN) -> bool:
	"""Check if the card is castable at the given destination, or at any valid destination."""
	if not card_data or not current_game:
		return false
	if card_data.current_zone == GameZone.e.EXTRA_DECK_PLAYER and (not card_data.is_extra_deck_slot or card_data.refresh_remaining > 0):
		return false

	if destination_zone != GameZone.e.UNKNOWN:
		return canMeetCastingConditions(card_data, destination_zone) \
			and _canPayCardForZone(card_data, destination_zone)

	if canMeetCastingConditions(card_data, GameZone.e.UNKNOWN) \
			and _canPayCardForZone(card_data, GameZone.e.UNKNOWN):
		return true

	for zone: GameZone.e in _combatZonesFor(card_data):
		if canMeetCastingConditions(card_data, zone) and _canPayCardForZone(card_data, zone):
			return true

	return false

func canPayCardAtBaseCost(card_data: CardData) -> bool:
	"""Castable ignoring any location-based discount (i.e. at its printed cost, wherever it ends up)"""
	if not card_data or not current_game:
		return false
	if card_data.current_zone == GameZone.e.EXTRA_DECK_PLAYER and (not card_data.is_extra_deck_slot or card_data.refresh_remaining > 0):
		return false
	if not _canPayCardForZone(card_data, GameZone.e.UNKNOWN):
		return false
	if canMeetCastingConditions(card_data, GameZone.e.UNKNOWN):
		return true
	for zone: GameZone.e in _combatZonesFor(card_data):
		if canMeetCastingConditions(card_data, zone):
			return true
	return false

func _canPayCardForZone(card_data: CardData, zone: GameZone.e) -> bool:
	"""Castability check for one specific destination zone (UNKNOWN = no location bonus considered)"""
	var costs: ActionCosts = ActionCosts.for_cast(card_data)
	if _canAffordAt(card_data, [], zone) and sacrifice_plan(costs, card_data).get("success", false):
		return true

	# Replace is an optional alternative casting method - try every valid target at this destination
	if hasReplaceOption(card_data):
		for cost_data in card_data.additionalCosts:
			if cost_data.get("cost_type", "") == "Replace":
				for target_data in getValidReplaceTargets(card_data, cost_data):
					var excluded: Array[CardData] = [target_data]
					if _canAffordAt(card_data, excluded, zone) and sacrifice_plan(costs, card_data, excluded).get("success", false):
						return true
				break

	return false

func _canAffordAt(card_data: CardData, selected_cards_data: Array[CardData], zone: GameZone.e) -> bool:
	if card_data.x_cost_count > 0:
		var budget: int = current_game.game_data.get_gold_pool(card_data).getValue()
		return maximum_affordable_x(card_data, budget, selected_cards_data, zone) >= 0
	var cost = calculateActualCost(card_data, selected_cards_data, zone)
	return current_game.game_data.has_gold(cost, card_data)

func _combatZonesFor(card_data: CardData) -> Array:
	if card_data.playerControlled:
		return [GameZone.e.COMBAT_PLAYER_1, GameZone.e.COMBAT_PLAYER_2, GameZone.e.COMBAT_PLAYER_3]
	return [GameZone.e.COMBAT_OPPONENT_1, GameZone.e.COMBAT_OPPONENT_2, GameZone.e.COMBAT_OPPONENT_3]

func payCosts(costs: Array[Dictionary], source_card_data: CardData, pre_selections: MatchSelections.CardPlaySelections = null) -> Dictionary:
	"""Determine what costs need to be paid - returns info for game.gd to execute

	Args:
		costs: Array of cost dictionaries to pay
		source_card_data: The card data with the costs
		pre_selections: Optional pre-selected cards (e.g., sacrifice targets) to skip user selection

	Returns:
		Dictionary with:
			- success: bool - whether costs can be paid
			- cards_to_sacrifice: Array[CardData] - cards that need to be sacrificed
			- gold_to_pay: int - amount of gold to spend
	"""
	return pay_requirements(ActionCosts.for_activation(costs), source_card_data, pre_selections)

func pay_requirements(costs: ActionCosts, source_card_data: CardData,
		pre_selections: MatchSelections.CardPlaySelections = null) -> Dictionary:
	var result: Dictionary = {
		"success": false,
		"cards_to_sacrifice": [],
		"gold_to_pay": 0
	}

	if not current_game:
		return result

	var selection: Array[CardData] = []
	if pre_selections:
		selection.assign(pre_selections.sacrifice_targets)
	var plan: Dictionary = sacrifice_plan(costs, source_card_data, [], selection, true)
	if not plan.get("success", false) \
			or (costs.gold != 0 and not current_game.game_data.has_gold(costs.gold, source_card_data)):
		return result
	result.cards_to_sacrifice = plan["cards"]
	result.gold_to_pay = costs.gold
	result.success = true
	return result

func canPayCardData(card_data: CardData) -> bool:
	"""Check if player can pay for the card data's cost (gold + additional costs)"""
	return canPayCard(card_data)

func pay_cast(costs: ActionCosts, context: ActionCosts.Context,
		selections: MatchSelections.CardPlaySelections, cancellation: ResolutionContext) -> OperationResult:
	var payment: CastPayment = _plan_cast_payment(costs, context, selections)
	if payment == null:
		return OperationResult.new(OperationResult.Status.FAILED)
	var events: Array[GameEventScript] = _prepare_recycle_events(
		context, payment.recycle_candidates, payment.recycle_count, cancellation)
	if not _pay_cast_gold(context, payment.gold):
		return OperationResult.new(OperationResult.Status.FAILED)
	current_game.game_data.consume_next_cast_cost_discounts(payment.cast_discount_ids)
	# All choices and costs were validated before publishing X or starting payment events.
	context.card.x_value = context.x
	if not await _resolve_recycle_payment(events, cancellation) \
			or not await pay_permanents(context.card, payment.sacrifices, selections.replace_target, cancellation):
		return OperationResult.new(OperationResult.Status.CANCELLED)
	return OperationResult.new(OperationResult.Status.COMPLETED)

func _pay_cast_gold(context: ActionCosts.Context, gold: int) -> bool:
	if context.general:
		return current_game.opponent_ai.pay_for_general_card(context.card, context.x)
	if not current_game.game_data.spend_gold(gold, context.card):
		print("Failed to spend gold")
		return false
	return true

func _plan_cast_payment(costs: ActionCosts, context: ActionCosts.Context,
		selections: MatchSelections.CardPlaySelections) -> CastPayment:
	if not validate_cast_cost_selections(context.card, selections, costs):
		print("Invalid selected casting costs")
		return null
	if selections.x_value < -1 or not is_valid_paid_x(context.card, context.x):
		push_warning("Invalid X value for " + context.card.cardName)
		return null
	var payment := CastPayment.new()
	payment.cast_discount_ids = context.cast_discount_ids.duplicate()
	var multiplier: int = costs.recycle_multiplier()
	if multiplier > 0 and context.x > 0:
		payment.recycle_candidates = recycle_candidates(context.card, context.destination, context.general)
		if context.x > payment.recycle_candidates.size() / multiplier:
			print("Not enough cards for Recycle payment")
			return null
		payment.recycle_count = multiplier * context.x
	context.selected = []
	if selections.replace_target:
		context.selected.append(selections.replace_target)
	if not context.general or costs.x_multiplier > 0:
		var discount: int = costs.reduction(context)
		var budget: int = available_gold(context)
		if budget < 0 or context.x > costs.maximum_affordable_x(budget, discount):
			print("Not enough gold to cast ", context.card.cardName)
			return null
		payment.gold = costs.gold_cost_after_reduction(context.x, discount)
	payment.sacrifices = selections.sacrifice_targets.duplicate()
	payment.sacrifices.append_array(context.selected)
	return payment

func _prepare_recycle_events(context: ActionCosts.Context, candidates: Array[CardData], count: int,
		cancellation: ResolutionContext) -> Array[GameEventScript]:
	var events: Array[GameEventScript] = []
	if count == 0:
		return events
	candidates.shuffle()
	var card: CardData = context.card
	var owner: Effect.GameEventScript.Owner = Effect.GameEventScript.Owner.PLAYER \
		if card.playerControlled else Effect.GameEventScript.Owner.OPPONENT
	var graveyard: GameZone.e = GameZone.e.GRAVEYARD_PLAYER if card.playerControlled else GameZone.e.GRAVEYARD_OPPONENT
	var payment_context: ResolutionContext = cancellation.snapshot()
	payment_context.event_owner = owner
	payment_context.owner_role = card.lieutenant_role
	var parameters: Dictionary = {"eventOwner": owner, "eventOwnerRole": card.lieutenant_role,
		"ResolutionContext": payment_context, CardAbility.SOURCE_ZONES: [current_game.game_data.get_card_zone(card)]}
	var execution := EffectExecutionContext.new(parameters, card, current_game)
	for candidate: CardData in candidates.slice(0, count):
		events.append(RecycleEffect.make_recycle_event(candidate, graveyard, parameters, execution))
	return events

func _resolve_recycle_payment(events: Array[GameEventScript], cancellation: ResolutionContext) -> bool:
	if events.is_empty():
		return true
	# Each initiated event pays its cost even if a replacement prevents its move.
	current_game.event_batch_depth += 1
	for event: GameEventScript in events:
		await current_game.event_resolver.resolve(event, current_game, cancellation.lineage)
		if cancellation.is_cancelled():
			break
	current_game.event_batch_depth -= 1
	if cancellation.is_cancelled():
		return false
	await current_game.resolve_queue()
	return not cancellation.is_cancelled()

func pay_permanents(source: CardData, cards: Array[CardData], replaced: CardData,
		cancellation: ResolutionContext) -> bool:
	for card: CardData in cards:
		var is_replace: bool = card == replaced
		var destination: GameZone.e
		if is_replace:
			destination = GameZone.e.EXILE_PLAYER if card.playerOwned else GameZone.e.EXILE_OPPONENT
		else:
			destination = GameZone.e.GRAVEYARD_PLAYER if card.playerOwned else GameZone.e.GRAVEYARD_OPPONENT
		# Initiating the event pays the cost even if a replacement prevents its move.
		await current_game.execute_move_card(card, destination, GameZone.e.UNKNOWN, -1,
			"Exile" if is_replace else "Sacrifice", source)
		if cancellation.is_cancelled():
			return false
	return true

func tryPayCard(card_data: CardData, selected_additional_cards_data: Array[CardData] = [], destination_zone: GameZone.e = GameZone.e.UNKNOWN, x_value: int = 0, selections: MatchSelections.CardPlaySelections = null,
		costs: ActionCosts = null) -> Dictionary:
	"""Calculate payment requirements for a card (gold + additional costs)

	Returns Dictionary with:
		- success: bool
		- gold_cost: int
		- cards_to_sacrifice: Array[CardData]
	"""
	var result = {
		"success": false,
		"gold_cost": 0,
		"cards_to_sacrifice": []
	}

	if not card_data or not current_game:
		return result
	if costs == null:
		costs = ActionCosts.for_cast(card_data)
	if not selections:
		selections = MatchSelections.CardPlaySelections.new()
		selections.replace_target = findReplaceTarget(card_data, selected_additional_cards_data)
		selections.sacrifice_targets = selected_additional_cards_data.duplicate()
		if selections.replace_target:
			selections.sacrifice_targets.erase(selections.replace_target)
	var context := ActionCosts.Context.new(card_data, current_game)
	context.destination = destination_zone
	context.x = x_value
	var payment: CastPayment = _plan_cast_payment(costs, context, selections)
	if payment == null:
		return result

	result.gold_cost = payment.gold
	result.cards_to_sacrifice = payment.sacrifices
	result.success = true

	return result

func calculateActualCost(card_data: CardData, selected_cards_data: Array[CardData] = [], destination_zone: GameZone.e = GameZone.e.UNKNOWN, x_value: int = 0,
		costs: ActionCosts = null) -> int:
	"""Calculate the actual cost by summing every applicable cost-reduction modifier
	(Replace, CastDiscount, and any future reduction types) so they compose additively."""
	if not card_data:
		return 0

	if costs == null:
		costs = ActionCosts.for_cast(card_data)
	var context := ActionCosts.Context.new(card_data, current_game)
	context.selected = selected_cards_data
	context.destination = destination_zone
	context.x = x_value
	return costs.gold_cost(context)

## Bounds apply only to casts paying costs, never to free/admin casts.
func is_valid_paid_x(card: CardData, x: int) -> bool:
	return card != null and x >= card.min_x \
		and (card.x_cost_count > 0 or x == 0) \
		and (card.max_x < 0 or x <= card.max_x)

## Returns -1 when no legal paid X can be afforded (including Recycle costs).
func maximum_affordable_x(card: CardData, budget: int, selected: Array[CardData], destination: GameZone.e, general: bool = false,
		costs: ActionCosts = null) -> int:
	if costs == null:
		if not card:
			return -1
		costs = ActionCosts.for_cast(card)
	var context := ActionCosts.Context.new(card, current_game)
	context.selected = selected
	context.destination = destination
	context.general = general
	return maximum_affordable_value(costs, context, budget)

func maximum_affordable_value(costs: ActionCosts, context: ActionCosts.Context, budget: int) -> int:
	var card: CardData = context.card
	if not card or card.x_cost_count <= 0:
		return -1
	var maximum: int = costs.maximum_affordable_x(budget, costs.reduction(context))
	if maximum < 0:
		return -1
	if card.max_x >= 0:
		maximum = mini(maximum, card.max_x)
	var multiplier: int = costs.recycle_multiplier()
	if multiplier > 0:
		maximum = mini(maximum, recycle_candidates(card, context.destination, context.general).size() / multiplier)
	return maximum if maximum >= card.min_x else -1

func available_gold(context: ActionCosts.Context) -> int:
	if not context.general:
		return current_game.game_data.get_gold_pool(context.card).getValue()
	var total: int = 0
	for lieutenant: LieutenantData in current_game.game_data.lieutenant_datas:
		total += maxi(0, lieutenant.gold.getValue())
	return total

func recycle_x_multiplier(card: CardData) -> int:
	return ActionCosts.for_cast(card).recycle_multiplier()

func has_recycle_cost(card: CardData) -> bool:
	return not ActionCosts.for_cast(card).recycling.is_empty()

func recycle_candidates(card: CardData, destination: GameZone.e, general: bool = false) -> Array[CardData]:
	var result: Array[CardData] = []
	if not current_game or not card:
		return result
	if general and current_game.game_data.get_card_zone(card) == GameZone.e.UNKNOWN:
		return current_game.game_data.get_cards_for_effect(GameZone.e.GRAVEYARD_OPPONENT, null, false)
	var old_location: int = card.casting_location
	var old_general: bool = card.played_by_general
	card.casting_location = current_game.casting._cast_location(card, destination)
	card.played_by_general = general
	var graveyard: GameZone.e = GameZone.e.GRAVEYARD_PLAYER if card.playerControlled else GameZone.e.GRAVEYARD_OPPONENT
	for candidate: CardData in current_game.game_data.get_cards_for_effect(
			graveyard, card, null, [current_game.game_data.get_card_zone(card)]):
		var origin: GameZone.e = current_game.game_data.get_card_zone(candidate)
		if candidate not in result and origin in [graveyard, GameZone.e.EXILE_PLAYER, GameZone.e.EXILE_OPPONENT]:
			result.append(candidate)
	card.casting_location = old_location
	card.played_by_general = old_general
	return result

## Validate selected non-Recycle costs before any part of a Recycle payment.
func validate_recycle_cast_selections(card: CardData, selections: MatchSelections.CardPlaySelections) -> bool:
	return validate_cast_cost_selections(card, selections)

func validate_cast_cost_selections(card: CardData, selections: MatchSelections.CardPlaySelections,
		costs: ActionCosts = null) -> bool:
	if not current_game or not card or not selections:
		return false
	if costs == null:
		costs = ActionCosts.for_cast(card)
	if not costs.valid:
		return false
	var excluded: Array[CardData] = []
	if selections.replace_target:
		if costs.replacements.is_empty() \
				or selections.replace_target not in costs.replacements[0].candidates(card, current_game) \
				or selections.replace_target.playerControlled != card.playerControlled \
				or not GameZone.is_in_play(current_game.game_data.get_card_zone(selections.replace_target)):
			return false
		excluded.append(selections.replace_target)
	return sacrifice_plan(costs, card, excluded, selections.sacrifice_targets, true).get("success", false)

## General payments retain their existing printed-cost policy except for the
## explicit, controller-wide fight-win reduction.
func calculate_general_cost(card: CardData, x_value: int) -> int:
	return maxi(0, card.goldCost + card.x_cost_count * x_value - _general_cost_reduction(card))

func _general_cost_reduction(card: CardData) -> int:
	if not current_game:
		return 0
	var context := ActionCosts.Context.new(card, current_game)
	context.general = true
	return ActionCosts.for_cast(card).reduction(context)

func _calculateReplaceReduction(cost_data: Dictionary, replacement_target_data: CardData, source: CardData) -> int:
	return ActionCosts.Replace.new(cost_data).amount_for(replacement_target_data, source)

func _calculateCastDiscountReduction(cost_data: Dictionary, card_data: CardData, destination_zone: GameZone.e) -> int:
	if not current_game:
		return 0
	var context := ActionCosts.Context.new(card_data, current_game)
	context.destination = destination_zone
	return ActionCosts.EmptyLocationDiscount.new(int(cost_data.get("amount", 1))).reduction(context)

func hasCastDiscount(card_data: CardData) -> bool:
	"""Whether this card has a CastDiscount additional cost (used to decide whether to check combat zones)"""
	for cost_data in card_data.additionalCosts:
		if cost_data.get("cost_type", "") == "CastDiscount":
			return true
	return false

func castDiscountAppliesAt(card_data: CardData, zone: GameZone.e) -> bool:
	"""Whether playing card_data to this specific combat zone would grant its CastDiscount"""
	for cost_data in card_data.additionalCosts:
		if cost_data.get("cost_type", "") == "CastDiscount":
			return _calculateCastDiscountReduction(cost_data, card_data, zone) > 0
	return false

func findReplaceTarget(card_data: CardData, selected_cards_data: Array[CardData]) -> CardData:
	"""Find the Replace target among selected cards"""
	if not card_data or selected_cards_data.is_empty():
		return null

	# Check if card has Replace option
	for cost_data in card_data.additionalCosts:
		if cost_data.get("cost_type", "") == "Replace":
			var valid_targets = getValidReplaceTargets(card_data, cost_data)

			# Find which selected card is a valid Replace target
			for selected_card_data in selected_cards_data:
				if selected_card_data in valid_targets:
					return selected_card_data
			break

	return null

func isValidReplaceTarget(card: CardData, replace_target_data: CardData) -> bool:
	"""Check if a specific card is a valid Replace target for the given card"""
	if not card or not replace_target_data:
		return false

	# Check if card has Replace option and validate the target directly
	for cost_data in card.additionalCosts:
		if cost_data.get("cost_type", "") == "Replace":
			return replace_target_data in getValidReplaceTargets(card, cost_data)

	return false

func canPayAdditionalCosts(cardData: CardData) -> bool:
	return canPayNonReplaceAdditionalCosts(cardData)

func canPayNonReplaceAdditionalCosts(cardData: CardData) -> bool:
	"""Check if player can pay additional costs, excluding Replace costs which are optional alternatives"""
	if not cardData or not current_game:
		return false
	return sacrifice_plan(ActionCosts.for_cast(cardData), cardData).get("success", false)

func isCardCastable(card_data: CardData, destination_zone: GameZone.e = GameZone.e.UNKNOWN) -> bool:
	"""Check if a card can be cast (affordable including additional costs)"""
	if not card_data:
		return false

	# Use the same logic as canPayCard for consistency
	return canPayCard(card_data, destination_zone)

func isCardDataCastable(card_data: CardData) -> bool:
	"""Check if a card data can be cast (affordable including additional costs)"""
	if not card_data:
		return false

	# Use the same logic as canPayCardData for consistency
	return canPayCardData(card_data)

func hasReplaceOption(card_data: CardData) -> bool:
	"""Check if a card has Replace as an alternative casting option"""
	if not card_data:
		return false

	for cost_data in card_data.additionalCosts:
		if cost_data.get("cost_type", "") == "Replace":
			return not getValidReplaceTargets(card_data, cost_data).is_empty()

	return false

func canMeetCastingConditions(card_data: CardData, destination_zone: GameZone.e = GameZone.e.UNKNOWN) -> bool:
	"""Check if all casting conditions for the card are met

	Casting conditions are filter strings (e.g., "YouCtrl+Grown-up") that must be satisfied
	for the card to be castable. Unlike costs, these don't consume resources.
	"""
	if not card_data or not current_game:
		return false

	for text: String in card_data.getCastingConditions():
		var condition: ActionCondition = ActionCondition.parse(text)
		if condition == null or not condition.is_met(card_data, current_game, destination_zone):
			return false
	return true

func calculateReplaceCost(card_data: CardData, replacement_target_data: CardData) -> int:
	"""Calculate the final cost when using Replace with the given target (Replace reduction only,
	use calculateActualCost() directly if other reductions like CastDiscount also apply)"""
	if not card_data or not replacement_target_data:
		return card_data.effective_gold_cost() if card_data else 0

	for cost_data in card_data.additionalCosts:
		if cost_data.get("cost_type", "") == "Replace":
			var reduction = _calculateReplaceReduction(cost_data, replacement_target_data, card_data)
			return maxi(0, card_data.effective_gold_cost() - reduction)

	return card_data.effective_gold_cost()

func getValidReplaceTargets(card_data: CardData, replace_cost_data: Dictionary) -> Array[CardData]:
	"""Get all valid targets for Replace mechanic using provided Replace cost data"""
	if not card_data or not current_game:
		return []
	return ActionCosts.Replace.new(replace_cost_data).candidates(card_data, current_game)
