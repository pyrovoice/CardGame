extends RefCounted
class_name CardCastCoordinator

var _game_ref: WeakRef
var _game: MatchRuntime:
	get:
		return _game_ref.get_ref() as MatchRuntime

func _init(game: MatchRuntime) -> void:
	_game_ref = weakref(game)

func play(card: CardData, destination: GameZone.e = GameZone.e.UNKNOWN, selections: MatchSelections.CardPlaySelections = null, pay_cost: bool = true) -> bool:
	var result: Variant = await _game.interactions.run(InteractionCoordinator.Kind.CAST,
		_run_play.bind(card, destination, selections, pay_cost, false), card)
	return result == true

func play_general(card: CardData, destination: GameZone.e) -> bool:
	var result: Variant = await _game.interactions.run(InteractionCoordinator.Kind.CAST,
		_run_play.bind(card, destination, null, false, true), card)
	return result == true

func play_admin(card: CardData, destination: GameZone.e, as_general: bool) -> bool:
	var result: Variant = await _game.interactions.run(InteractionCoordinator.Kind.CAST,
		_run_admin_play.bind(card, destination, as_general), card)
	return result == true

func _run_admin_play(session: InteractionCoordinator.Session, card: CardData, destination: GameZone.e, as_general: bool) -> bool:
	session.add_cleanup(_game.presentation.refresh_highlights)
	if not card or not _game._canPlayCard(_game.game_data.get_card_zone(card)) \
			or not GameZone.is_in_play(destination):
		push_error("Admin cast requires a card in hand and a valid location")
		return false
	var previous_general: bool = card.played_by_general
	var previous_location: int = card.casting_location
	card.played_by_general = as_general
	card.casting_location = GameZone.location_index_of(destination)
	var played: bool = await _execute_admin_play(session, card, destination)
	card.casting_location = previous_location
	if not played:
		card.played_by_general = previous_general
	return played

func _execute_admin_play(session: InteractionCoordinator.Session, card: CardData, destination: GameZone.e) -> bool:
	var targets: Array[CardData] = []
	if card.hasType(CardData.CardType.SPELL):
		for effect: Dictionary in card.spell_effects:
			var parameters: Dictionary = effect.get("effect_parameters", {})
			if not Effect.requires_target(parameters):
				continue
			var pool: Array[CardData] = resolve_spell_target_pool(parameters["ValidTargets"], card)
			if pool.is_empty():
				if not parameters.get("Optional", false):
					push_warning("Admin: no valid target for " + card.cardName)
					return false
				targets.append(null)
			else:
				targets.append(pool.pick_random())
		if not validate_spell_targets(card, targets).success:
			return false
	var origin: GameZone.e = _game.game_data.get_card_zone(card)
	if not await _game.presentation.prepare_cast(session, card, origin) or not session.is_open:
		return false
	if _game.game_data.get_card_zone(card) != origin:
		push_warning("Admin: card moved while preparing to cast")
		return false
	if card.hasType(CardData.CardType.SPELL) and not validate_spell_targets(card, targets).success:
		return false
	var result: OperationResult = await _game._executeCardPlay(card, targets, destination)
	return session.is_open and result.success

func _run_play(session: InteractionCoordinator.Session, card_data: CardData, destination: GameZone.e, selections: MatchSelections.CardPlaySelections, pay_cost: bool, general_payment: bool) -> bool:
	session.add_cleanup(_game.presentation.refresh_highlights)
	if not card_data:
		print("CardCastCoordinator: CardData is null")
		return false
	var previous_general: bool = card_data.played_by_general
	var previous_location: int = card_data.casting_location
	card_data.played_by_general = general_payment
	card_data.casting_location = _cast_location(card_data, destination)
	var played: bool = await _run_play_with_caster(session, card_data, destination, selections, pay_cost, general_payment)
	card_data.casting_location = previous_location
	if not played:
		card_data.played_by_general = previous_general
	return played

func _cast_location(card: CardData, destination: GameZone.e) -> int:
	if GameZone.is_in_play(destination):
		return GameZone.location_index_of(destination)
	if card.playerControlled:
		return 0
	return GameZone.location_index_of(_game._default_combat_zone_for_opponent_card(card))

func _run_play_with_caster(session: InteractionCoordinator.Session, card_data: CardData, destination: GameZone.e, selections: MatchSelections.CardPlaySelections, pay_cost: bool, general_payment: bool) -> bool:
	var source_zone: GameZone.e = _game.game_data.get_card_zone(card_data)
	if not _game._canPlayCard(source_zone):
		print("CardCastCoordinator: cannot play from this zone")
		return false
	if destination == GameZone.e.UNKNOWN:
		destination = GameZone.e.LOCATION_1_PLAYER_CAMP if card_data.playerControlled else _game._default_combat_zone_for_opponent_card(card_data)
	if not await _game.presentation.prepare_cast(session, card_data, source_zone):
		return false
	if selections == null:
		selections = await collect_selections(card_data)
	if not session.is_open or selections.cancelled:
		return false
	var result: OperationResult = await pay_and_play(card_data, selections, pay_cost, destination, null, general_payment)
	return session.is_open and result.success

func collect_selections(card: CardData, preselected: MatchSelections.CardPlaySelections = null) -> MatchSelections.CardPlaySelections:
	if preselected != null:
		return preselected
	var selections := MatchSelections.CardPlaySelections.new()
	if _game.payment.hasReplaceOption(card):
		var replace_cost: Dictionary = {}
		for cost: Dictionary in card.additionalCosts:
			if cost.get("cost_type", "") == "Replace":
				replace_cost = cost
				break
		if not replace_cost.is_empty():
			var pool: Array[CardData] = _game.payment.getValidReplaceTargets(card, replace_cost)
			if not pool.is_empty():
				var request: SelectionRequest = SelectionRequest.new().with_pool(pool).optional() \
					.with_context("replace_for_" + card.cardName).with_casting_card(card)
				var selected: Variant = await _game.select_cards(request)
				if selected == null:
					selections.cancelled = true
					return selections
				if not selected.is_empty():
					selections.set_replace_target(selected[0])
	if card.hasAdditionalCosts():
		var costs: Array[Dictionary] = card.getAdditionalCosts()
		if GameUtility._requiresPlayerSelection(costs):
			var sacrifices: Array[CardData] = await select_additional_costs(card, costs)
			if sacrifices.is_empty():
				selections.cancelled = true
				return selections
			for sacrifice: CardData in sacrifices:
				selections.add_sacrifice_target(sacrifice)
	if card.hasType(CardData.CardType.SPELL):
		var targets: MatchSelections.SpellTargetSelection = await select_spell_targets(card)
		if not targets.success:
			selections.cancelled = true
			return selections
		for target: CardData in targets.targets:
			selections.add_spell_target(target)
	return selections

func select_spell_targets(card: CardData, preselected: Array[CardData] = []) -> MatchSelections.SpellTargetSelection:
	if not preselected.is_empty():
		return validate_spell_targets(card, preselected)
	var targets: Array[CardData] = []
	for effect: Dictionary in card.spell_effects:
		var parameters: Dictionary = effect.get("effect_parameters", {})
		var filter: String = parameters.get("ValidTargets", "")
		if filter.is_empty():
			continue
		var optional: bool = parameters.get("Optional", false)
		var pool: Array[CardData] = resolve_spell_target_pool(filter, card)
		if pool.is_empty():
			if not optional:
				print("No valid targets for mandatory effect")
				return MatchSelections.SpellTargetSelection.new(OperationResult.Status.FAILED)
			targets.append(null)
			continue
		var request: SelectionRequest = SelectionRequest.new().with_pool(pool).with_count(1) \
			.with_min_count(0 if optional else 1).with_description(filter) \
			.with_context("spell_target_" + card.cardName).with_casting_card(card)
		var selected: Variant = await _game.select_cards(request)
		if selected == null:
			return MatchSelections.SpellTargetSelection.new(OperationResult.Status.DECLINED)
		if not optional and selected.is_empty():
			return MatchSelections.SpellTargetSelection.new(OperationResult.Status.FAILED)
		targets.append(selected[0] if not selected.is_empty() else null)
	return MatchSelections.SpellTargetSelection.new(OperationResult.Status.COMPLETED, targets)

func validate_spell_targets(card: CardData, targets: Array[CardData]) -> MatchSelections.SpellTargetSelection:
	var slots: Array[CardData] = []
	for effect: Dictionary in card.spell_effects:
		var parameters: Dictionary = effect.get("effect_parameters", {})
		if not Effect.requires_target(parameters):
			continue
		var target: CardData = targets[slots.size()] if slots.size() < targets.size() else null
		if target == null:
			if not parameters.get("Optional", false):
				print("Cannot cast ", card.cardName, ": missing mandatory spell target")
				return MatchSelections.SpellTargetSelection.new(OperationResult.Status.FAILED)
		elif target not in resolve_spell_target_pool(parameters["ValidTargets"], card):
			print("Cannot cast ", card.cardName, ": ineligible spell target ", target.cardName)
			return MatchSelections.SpellTargetSelection.new(OperationResult.Status.FAILED)
		slots.append(target)
	return MatchSelections.SpellTargetSelection.new(OperationResult.Status.COMPLETED, slots)

func resolve_spell_target_pool(filter: String, source: CardData = null) -> Array[CardData]:
	var remaining: String = filter
	var pool: Array[CardData] = []
	const ZONES = [
		"Graveyard.Player", "Graveyard.Opponent",
		"Hand.Player", "Hand.Opponent", "Deck.Player", "Deck.Opponent",
		"Battlefield.Player",
	]
	var matched: bool = false
	for zone: String in ZONES:
		if filter.begins_with(zone):
			var zone_enum: GameZone.e = _game.game_data.parse_zone_string_to_enum(zone, true)
			pool = _game.game_data.get_cards_for_effect(zone_enum, source)
			remaining = filter.substr(zone.length()).trim_prefix("+")
			matched = true
			break
	if not matched:
		pool = _game.game_data.get_cards_in_play()
	if remaining.is_empty() or remaining in ["Card", "Any"]:
		return pool
	var criteria: Dictionary = GameUtility.parseCriteria(remaining)
	var result: Array[CardData] = []
	for card: CardData in pool:
		if GameUtility.matchesCardDataCriteria(card, criteria):
			result.append(card)
	return result

func pay_and_play(card: CardData, selections: MatchSelections.CardPlaySelections, pay_cost: bool = true, destination: GameZone.e = GameZone.e.UNKNOWN, context: ResolutionContext = null, general_payment: bool = false) -> OperationResult:
	if not card:
		print("CardCastCoordinator: CardData is invalid")
		return OperationResult.new(OperationResult.Status.FAILED)
	var previous_general: bool = card.played_by_general
	var previous_location: int = card.casting_location
	card.played_by_general = general_payment
	card.casting_location = _cast_location(card, destination)
	var result: OperationResult = await _pay_and_play(card, selections, pay_cost, destination, context, general_payment)
	card.casting_location = previous_location
	if not result.success:
		card.played_by_general = previous_general
	return result

func _pay_and_play(card: CardData, selections: MatchSelections.CardPlaySelections, pay_cost: bool, destination: GameZone.e, context: ResolutionContext, general_payment: bool) -> OperationResult:
	var cancellation: ResolutionContext = context if context else ResolutionContext.new()
	cancellation.bind_interaction(_game.interactions)
	if cancellation.is_cancelled():
		return OperationResult.new(OperationResult.Status.CANCELLED)
	if not card:
		print("CardCastCoordinator: CardData is invalid")
		return OperationResult.new(OperationResult.Status.FAILED)
	if selections.cancelled:
		return OperationResult.new(OperationResult.Status.DECLINED)
	if destination == GameZone.e.UNKNOWN:
		destination = GameZone.e.LOCATION_1_PLAYER_CAMP if card.playerControlled else _game._default_combat_zone_for_opponent_card(card)
	if not _game.payment.canMeetCastingConditions(card, destination):
		print("Cannot cast ", card.cardName, ": casting conditions are not met")
		return OperationResult.new(OperationResult.Status.FAILED)
	if card.hasType(CardData.CardType.SPELL):
		var targets: MatchSelections.SpellTargetSelection = validate_spell_targets(card, selections.spell_targets)
		if not targets.success:
			return OperationResult.new(targets.status)
	if general_payment:
		if not _game.opponent_ai.pay_for_general_card(card):
			return OperationResult.new(OperationResult.Status.FAILED)
		return await _game._executeCardPlay(card, selections.spell_targets, destination, context)
	if not pay_cost:
		return await _game._executeCardPlay(card, selections.spell_targets, destination, context)
	if selections.replace_target != null:
		if not _game.payment.hasReplaceOption(card):
			print("Card does not have Replace option")
			return OperationResult.new(OperationResult.Status.FAILED)
		if not _game.payment.isValidReplaceTarget(card, selections.replace_target):
			print("Replace target is not valid for this card")
			return OperationResult.new(OperationResult.Status.FAILED)
		var cost: int = _game.payment.calculateActualCost(card, [selections.replace_target], destination)
		if not _game.game_data.has_gold(cost, card):
			print("Cannot afford Replace cost: ", cost)
			return OperationResult.new(OperationResult.Status.FAILED)
	var selected: Array[CardData] = selections.sacrifice_targets.duplicate()
	if selections.replace_target != null:
		selected.append(selections.replace_target)
	var payment: Dictionary = _game.payment.tryPayCard(card, selected, destination)
	if not payment.success:
		print("Failed to calculate payment for card")
		return OperationResult.new(OperationResult.Status.FAILED)
	if not _game.game_data.spend_gold(payment.gold_cost, card):
		print("Failed to spend gold")
		return OperationResult.new(OperationResult.Status.FAILED)
	for sacrifice: CardData in payment.cards_to_sacrifice:
		var graveyard: GameZone.e = GameZone.e.GRAVEYARD_PLAYER if sacrifice.playerOwned else GameZone.e.GRAVEYARD_OPPONENT
		# Starting the payment event pays the cost even if a replacement prevents the move.
		await _game.execute_move_card(sacrifice, graveyard, GameZone.e.UNKNOWN, -1, "Sacrifice", card)
		if cancellation.is_cancelled():
			return OperationResult.new(OperationResult.Status.CANCELLED)
	return await _game._executeCardPlay(card, selections.spell_targets, destination, context)

func select_additional_costs(card: CardData, costs: Array[Dictionary], preselected: Array[CardData] = []) -> Array[CardData]:
	if not preselected.is_empty():
		return preselected
	# Preserve the existing first selection-requiring cost policy.
	for cost: Dictionary in costs:
		if cost.get("cost_type", "") != "SacrificePermanent":
			continue
		var count: int = cost.get("count", 1)
		var filter: String = cost.get("valid_card", "Card")
		var requirement: Dictionary = {"valid_card": filter, "count": count}
		var pool: Array[CardData] = []
		for candidate: CardData in _game.game_data.get_cards_in_play():
			if GameUtility.card_data_matches_requirement(candidate, requirement):
				pool.append(candidate)
		if not pool.is_empty():
			var request: SelectionRequest = SelectionRequest.new().with_pool(pool).with_count(count) \
				.with_description(filter).with_context("sacrifice_for_" + card.cardName).with_casting_card(card)
			var selected: Variant = await _game.select_cards(request)
			var result: Array[CardData] = []
			if selected != null:
				result.assign(selected)
			return result
		print("No valid cards found for selection: ", requirement)
		return []
	return []
