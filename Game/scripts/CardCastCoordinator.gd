extends RefCounted
class_name CardCastCoordinator

const GameEventScript = preload("res://Shared/scripts/Abilities/Events/GameEvent.gd")

## EFFECT is free from any registered zone; FREE retains normal playable zones.
## Only admin modes bypass casting conditions and always choose random targets.
enum Mode { PAID, FREE, GENERAL, EFFECT, ADMIN, ADMIN_GENERAL }

var _game_ref: WeakRef
var _game: MatchRuntime:
	get:
		return _game_ref.get_ref() as MatchRuntime

func _init(game: MatchRuntime) -> void:
	_game_ref = weakref(game)

func play(card: CardData, destination: GameZone.e = GameZone.e.UNKNOWN, selections: MatchSelections.CardPlaySelections = null, pay_cost: bool = true) -> bool:
	var result: OperationResult = await cast(card, destination, selections, Mode.PAID if pay_cost else Mode.FREE)
	return result.success

func play_general(card: CardData, destination: GameZone.e) -> bool:
	var result: OperationResult = await cast(card, destination, null, Mode.GENERAL)
	return result.success

func play_admin(card: CardData, destination: GameZone.e, as_general: bool) -> bool:
	var result: OperationResult = await cast(card, destination, null,
		Mode.ADMIN_GENERAL if as_general else Mode.ADMIN)
	return result.success

## Result-returning entry for all casts. Nesting requires an explicitly approved
## current parent; an inherited context may belong to that parent or its ancestors.
## Random targeting applies only when selections are not supplied.
func cast(card: CardData, destination: GameZone.e = GameZone.e.UNKNOWN, selections: MatchSelections.CardPlaySelections = null,
		mode: Mode = Mode.PAID, context: ResolutionContext = null, parent: InteractionCoordinator.Session = null,
		random_targets: bool = false) -> OperationResult:
	if _game.interactions.is_stopped() or (context and context.is_cancelled()) or (parent and not parent.is_open):
		return OperationResult.new(OperationResult.Status.CANCELLED)
	if (parent and not _game.interactions.owns(parent)) or (not parent and _game.interactions.is_busy()):
		return OperationResult.new(OperationResult.Status.FAILED)
	if parent and parent.kind in [InteractionCoordinator.Kind.SELECTION, InteractionCoordinator.Kind.CHOICE, InteractionCoordinator.Kind.PLACEMENT]:
		return OperationResult.new(OperationResult.Status.FAILED)
	if context and context.cancellation:
		var scope: InteractionCoordinator.CancellationScope = context.cancellation
		var approved: bool = false
		while scope:
			# Completed child scopes remain valid for queued work in this match.
			# The match lifetime alone never authorizes joining an active parent.
			if not parent:
				approved = approved or scope == _game.interactions.cancellation_scope()
			var owner: InteractionCoordinator.Session = parent
			while owner:
				approved = approved or scope == owner.cancellation
				owner = owner.parent
			scope = scope.parent
		if not approved:
			return OperationResult.new(OperationResult.Status.FAILED)
	var result: Variant = await _game.interactions.run(InteractionCoordinator.Kind.CAST,
		_run_play.bind(card, destination, selections, mode, context, random_targets), card, parent)
	if result is OperationResult:
		return result
	return OperationResult.new(OperationResult.Status.CANCELLED)

func _run_play(session: InteractionCoordinator.Session, card_data: CardData, destination: GameZone.e, selections: MatchSelections.CardPlaySelections,
		mode: Mode, context: ResolutionContext, random_targets: bool) -> OperationResult:
	session.add_cleanup(_game.presentation.refresh_highlights)
	if not card_data:
		print("CardCastCoordinator: CardData is null")
		return OperationResult.new(OperationResult.Status.FAILED)
	var previous_general: bool = card_data.played_by_general
	var previous_location: int = card_data.casting_location
	card_data.played_by_general = mode in [Mode.GENERAL, Mode.ADMIN_GENERAL]
	card_data.casting_location = _cast_location(card_data, destination)
	var execution: ResolutionContext = context.snapshot() if context else null
	if mode == Mode.EFFECT and execution == null:
		execution = ResolutionContext.new()
	if execution:
		# Keep lineage and remembered results, but bind nested work to this cast.
		execution.cancellation = session.cancellation
	var result: OperationResult = await _run_play_with_caster(session, card_data, destination, selections, mode, execution, random_targets)
	if not session.is_open or session.cancellation.is_cancelled():
		result.status = OperationResult.Status.CANCELLED
	elif session.before_prompt_failed:
		result.status = OperationResult.Status.FAILED
	card_data.casting_location = previous_location
	if not result.success:
		card_data.played_by_general = previous_general
	return result

func _cast_location(card: CardData, destination: GameZone.e) -> int:
	if GameZone.is_in_play(destination):
		return GameZone.location_index_of(destination)
	if card.playerControlled:
		return 0
	return GameZone.location_index_of(_game._default_combat_zone_for_opponent_card(card))

func _run_play_with_caster(session: InteractionCoordinator.Session, card_data: CardData, destination: GameZone.e, selections: MatchSelections.CardPlaySelections,
		mode: Mode, context: ResolutionContext, random_targets: bool) -> OperationResult:
	var pay_cost: bool = mode == Mode.PAID
	var general_payment: bool = mode == Mode.GENERAL
	var admin: bool = mode in [Mode.ADMIN, Mode.ADMIN_GENERAL]
	var source_zone: GameZone.e = _game.game_data.get_card_zone(card_data)
	if source_zone == GameZone.e.EXTRA_DECK_PLAYER and (not card_data.is_extra_deck_slot or card_data.refresh_remaining > 0):
		return OperationResult.new(OperationResult.Status.FAILED)
	var source_revision: int = card_data.zone_revision
	var source_controller: bool = card_data.playerControlled
	if source_zone == GameZone.e.UNKNOWN or (mode != Mode.EFFECT and not _game._canPlayCard(source_zone)):
		print("CardCastCoordinator: cannot play from this zone")
		return OperationResult.new(OperationResult.Status.FAILED)
	if admin and not GameZone.is_in_play(destination):
		return OperationResult.new(OperationResult.Status.FAILED)
	if destination == GameZone.e.UNKNOWN:
		destination = GameZone.e.LOCATION_1_PLAYER_CAMP if card_data.playerControlled else _game._default_combat_zone_for_opponent_card(card_data)
	session.before_prompt = _game.presentation.prepare_cast.bind(session, card_data, source_zone)
	if selections == null:
		selections = await collect_selections(card_data, null, pay_cost or general_payment, random_targets or admin)
	if not session.is_open or (context and context.is_cancelled()):
		return OperationResult.new(OperationResult.Status.CANCELLED)
	if selections.cancelled:
		return OperationResult.new(selections.failure_status)
	if card_data.x_cost_count > 0 and (pay_cost or general_payment) and selections.x_value == -1:
		var budget: int = 0
		if general_payment:
			for lieutenant: LieutenantData in _game.game_data.lieutenant_datas:
				budget += maxi(0, lieutenant.gold.getValue())
		else:
			budget = _game.game_data.get_gold_pool(card_data).getValue()
		var selected: Array[CardData] = selections.sacrifice_targets.duplicate()
		if selections.replace_target:
			selected.append(selections.replace_target)
		var maximum: int = _game.payment.maximum_affordable_x(card_data, budget, selected, destination, general_payment)
		if maximum < 0:
			return OperationResult.new(OperationResult.Status.FAILED)
		if card_data.playerControlled:
			var choice: Variant = await _game.choose_x(card_data, maximum)
			if not session.is_open or choice == null:
				return OperationResult.new(OperationResult.Status.CANCELLED)
			if int(choice) < 0:
				return OperationResult.new(OperationResult.Status.DECLINED)
			selections.x_value = int(choice)
		else:
			selections.x_value = maximum
	# Payment and resolution prompts are not casting choices.
	session.before_prompt = Callable()
	if (mode == Mode.EFFECT or admin or ((pay_cost or general_payment) and _game.payment.has_recycle_cost(card_data))) \
			and (card_data.zone_revision != source_revision or card_data.current_zone != source_zone \
				or card_data.playerControlled != source_controller):
		return OperationResult.new(OperationResult.Status.FAILED)
	var result: OperationResult = await pay_and_play(card_data, selections, pay_cost, destination, context, general_payment, admin)
	if not session.is_open:
		result.status = OperationResult.Status.CANCELLED
	return result

func collect_selections(card: CardData, preselected: MatchSelections.CardPlaySelections = null, pay_cost: bool = true, random_targets: bool = false) -> MatchSelections.CardPlaySelections:
	if preselected != null:
		return preselected
	var selections := MatchSelections.CardPlaySelections.new()
	if pay_cost and _game.payment.hasReplaceOption(card):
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
	if pay_cost and card.hasAdditionalCosts():
		var costs: Array[Dictionary] = card.getAdditionalCosts()
		if GameUtility._requiresPlayerSelection(costs):
			var sacrifices: Array[CardData] = await select_additional_costs(card, costs)
			if sacrifices.is_empty():
				selections.cancelled = true
				return selections
			for sacrifice: CardData in sacrifices:
				selections.add_sacrifice_target(sacrifice)
	if card.hasType(CardData.CardType.SPELL):
		var targets: MatchSelections.SpellTargetSelection = await select_spell_targets(card, [], random_targets, [])
		if not targets.success:
			selections.cancelled = true
			selections.failure_status = targets.status
			return selections
		for target: CardData in targets.targets:
			selections.add_spell_target(target)
		for target: CardData in targets.source_targets:
			selections.add_spell_source_target(target)
		selections.spell_target_groups = targets.target_groups.duplicate(true)
		selections.spell_target_parameters = targets.target_parameters.duplicate(true)
	return selections

func select_spell_targets(card: CardData, preselected: Array[CardData] = [], random_targets: bool = false,
		preselected_source_targets: Array[CardData] = []) -> MatchSelections.SpellTargetSelection:
	if not preselected.is_empty() or not preselected_source_targets.is_empty():
		return validate_spell_targets(card, preselected, preselected_source_targets)
	var targets: Array[CardData] = []
	var source_targets: Array[CardData] = []
	var groups: Array = []
	var frozen_parameters: Array[Dictionary] = []
	for effect: Dictionary in card.spell_effects:
		var parameters: Dictionary = effect.get("effect_parameters", {})
		var filter: String = parameters.get("ValidTargets", "")
		var source_filter: String = str(parameters.get("SourceValidTargets", ""))
		if not Effect.requires_target(parameters):
			if not source_filter.is_empty():
				push_error("SourceValidTargets requires a normal ValidTargets recipient on " + card.cardName)
				return MatchSelections.SpellTargetSelection.new(OperationResult.Status.FAILED)
			continue
		var optional: bool = parameters.get("Optional", false)
		if not source_filter.is_empty():
			if optional:
				push_error("SourceValidTargets requires both spell targets to be mandatory on " + card.cardName)
				return MatchSelections.SpellTargetSelection.new(OperationResult.Status.FAILED)
			var source_pool: Array[CardData] = resolve_spell_source_pool(source_filter, card, true)
			if source_pool.is_empty():
				print("No valid source-power targets for mandatory effect")
				return MatchSelections.SpellTargetSelection.new(OperationResult.Status.FAILED)
			var source_target: CardData
			if random_targets:
				source_target = source_pool.pick_random()
			else:
				var source_request: SelectionRequest = SelectionRequest.new().with_pool(source_pool).with_count(1) \
					.with_description(source_filter).with_context("spell_source_target_" + card.cardName) \
					.with_casting_card(card)
				var selected_source: Variant = await _game.select_cards(source_request)
				if selected_source == null:
					return MatchSelections.SpellTargetSelection.new(OperationResult.Status.DECLINED)
				if selected_source.is_empty():
					return MatchSelections.SpellTargetSelection.new(OperationResult.Status.FAILED)
				source_target = selected_source[0]
			source_targets.append(source_target)
		else:
			source_targets.append(null)
		var pool: Array[CardData] = resolve_spell_target_pool(
			filter, card, not source_filter.is_empty())
		var count_parameters: Dictionary = parameters.duplicate()
		count_parameters[CardAbility.SOURCE_ZONES] = [_game.game_data.get_card_zone(card)]
		if source_targets.back():
			count_parameters["PowerSourceTarget"] = source_targets.back()
		count_parameters["eventOwner"] = Effect.GameEventScript.Owner.PLAYER \
			if card.playerControlled else Effect.GameEventScript.Owner.OPPONENT
		var constraints: Dictionary = Effect.target_choice_constraints(count_parameters, card, _game, pool.size())
		if constraints.is_empty():
			return MatchSelections.SpellTargetSelection.new(OperationResult.Status.FAILED)
		var minimum: int = constraints["min"]
		var maximum: int = constraints["max"]
		if minimum > pool.size() and not optional:
			print("Not enough valid spell targets")
			return MatchSelections.SpellTargetSelection.new(OperationResult.Status.FAILED, [], source_targets)
		var selected: Array[CardData] = []
		if maximum > 0 and not pool.is_empty():
			if random_targets:
				pool.shuffle()
				selected.assign(pool.slice(0, maximum))
			else:
				var request: SelectionRequest = SelectionRequest.new().with_pool(pool).with_count(maximum) \
					.with_min_count(minimum).with_max_count(maximum).with_description(filter) \
					.with_context("spell_target_" + card.cardName).with_casting_card(card)
				if optional:
					request.optional()
				var answer: Variant = await _game.select_cards(request)
				if answer == null:
					return MatchSelections.SpellTargetSelection.new(OperationResult.Status.DECLINED, [], source_targets)
				selected.assign(answer)
		groups.append(selected)
		frozen_parameters.append(constraints["parameters"])
		targets.append(selected[0] if not selected.is_empty() else null)
	return MatchSelections.SpellTargetSelection.new(
		OperationResult.Status.COMPLETED, targets, source_targets, groups, frozen_parameters)

func validate_spell_targets(card: CardData, targets: Array[CardData],
		source_targets: Array[CardData] = [], target_groups: Array = [],
		target_parameters: Array[Dictionary] = []) -> MatchSelections.SpellTargetSelection:
	var slots: Array[CardData] = []
	var source_slots: Array[CardData] = []
	var groups: Array = []
	var frozen_parameters: Array[Dictionary] = []
	for effect: Dictionary in card.spell_effects:
		var parameters: Dictionary = effect.get("effect_parameters", {})
		if not Effect.requires_target(parameters):
			if not str(parameters.get("SourceValidTargets", "")).is_empty():
				push_error("SourceValidTargets requires a normal ValidTargets recipient on " + card.cardName)
				return MatchSelections.SpellTargetSelection.new(OperationResult.Status.FAILED)
			continue
		var target: CardData = targets[slots.size()] if slots.size() < targets.size() else null
		var selected: Array[CardData] = []
		if groups.size() < target_groups.size():
			selected.assign(target_groups[groups.size()])
		elif target:
			selected.append(target)
		var source_filter: String = str(parameters.get("SourceValidTargets", ""))
		var source_target: CardData = source_targets[slots.size()] \
			if slots.size() < source_targets.size() else null
		if not source_filter.is_empty():
			if parameters.get("Optional", false):
				push_error("SourceValidTargets requires both spell targets to be mandatory on " + card.cardName)
				return MatchSelections.SpellTargetSelection.new(OperationResult.Status.FAILED)
			if source_target == null or source_target not in resolve_spell_source_pool(
					source_filter, card, true):
				print("Cannot cast ", card.cardName, ": missing or ineligible source-power target")
				return MatchSelections.SpellTargetSelection.new(OperationResult.Status.FAILED)
		elif source_target != null:
			push_error("Unexpected source-power target slot for " + card.cardName)
			return MatchSelections.SpellTargetSelection.new(OperationResult.Status.FAILED)
		var pool: Array[CardData] = resolve_spell_target_pool(
			parameters["ValidTargets"], card, not source_filter.is_empty())
		var count_parameters: Dictionary = parameters.duplicate()
		if groups.size() < target_parameters.size():
			count_parameters.merge(target_parameters[groups.size()], true)
		if source_target:
			count_parameters["PowerSourceTarget"] = source_target
		count_parameters[CardAbility.SOURCE_ZONES] = [_game.game_data.get_card_zone(card)]
		count_parameters["eventOwner"] = Effect.GameEventScript.Owner.PLAYER \
			if card.playerControlled else Effect.GameEventScript.Owner.OPPONENT
		var constraints: Dictionary = Effect.target_choice_constraints(count_parameters, card, _game, pool.size())
		if constraints.is_empty():
			return MatchSelections.SpellTargetSelection.new(OperationResult.Status.FAILED)
		var optional: bool = bool(parameters.get("Optional", false))
		if selected.size() > int(constraints["max"]) \
				or (selected.size() < int(constraints["min"]) and not (optional and selected.is_empty())):
			print("Cannot cast ", card.cardName, ": invalid spell target count")
			return MatchSelections.SpellTargetSelection.new(OperationResult.Status.FAILED, [], source_slots)
		var unique: Array[CardData] = []
		for selected_card: CardData in selected:
			if not selected_card or selected_card not in pool or selected_card in unique:
				print("Cannot cast ", card.cardName, ": ineligible spell target")
				return MatchSelections.SpellTargetSelection.new(OperationResult.Status.FAILED, [], source_slots)
			unique.append(selected_card)
		slots.append(selected[0] if not selected.is_empty() else null)
		source_slots.append(source_target)
		groups.append(selected)
		frozen_parameters.append(constraints["parameters"])
	return MatchSelections.SpellTargetSelection.new(
		OperationResult.Status.COMPLETED, slots, source_slots, groups, frozen_parameters)

func resolve_spell_target_pool(filter: String, source: CardData = null,
		caster_relative: bool = false, source_zones: Variant = null) -> Array[CardData]:
	if caster_relative and not source:
		push_error("Caster-relative spell target filters require a casting card")
		return []
	var zones: Array = []
	if source_zones is Array:
		zones.assign(source_zones)
	elif source_zones == null and source:
		zones.append(_game.game_data.get_card_zone(source))
	elif source_zones != null:
		push_error("CardCastCoordinator: invalid spell source zones")
		return []
	var source_view: SourceCardView
	if caster_relative:
		source_view = SourceCardView.resolve(source, _game, zones)
		if not source_view:
			push_warning("CardCastCoordinator: spell source is unavailable for target filtering")
			return []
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
			pool = _game.game_data.get_cards_for_effect(zone_enum, source, null, zones)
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
		var matches: bool = _matches_caster_relative_criteria(
			card, criteria, source_view.player_controlled) if caster_relative \
			else GameUtility.matchesCardDataCriteria(card, criteria)
		if matches:
			result.append(card)
	return result

func resolve_spell_source_pool(filter: String, source: CardData = null,
		caster_relative: bool = false, source_zones: Variant = null) -> Array[CardData]:
	var result: Array[CardData] = []
	for card: CardData in resolve_spell_target_pool(filter, source, caster_relative, source_zones):
		if GameZone.is_in_play(_game.game_data.get_card_zone(card)):
			result.append(card)
	return result

func _matches_caster_relative_criteria(card: CardData, criteria: Dictionary,
		caster_is_player: bool) -> bool:
	var controller: String = str(criteria.get("controller", ""))
	var ordinary_criteria: Dictionary = criteria.duplicate(true)
	var exclusions: Array = ordinary_criteria.get("exclusions", [])
	ordinary_criteria["controller"] = ""
	ordinary_criteria["exclusions"] = []
	if not GameUtility.matchesCardDataCriteria(card, ordinary_criteria):
		return false
	if controller == "YouCtrl" and card.playerControlled != caster_is_player:
		return false
	if controller == "OppCtrl" and card.playerControlled == caster_is_player:
		return false
	for exclusion: String in exclusions:
		if _matches_caster_relative_criteria(card, GameUtility.parseCriteria(exclusion),
				caster_is_player):
			return false
	return true

func pay_and_play(card: CardData, selections: MatchSelections.CardPlaySelections, pay_cost: bool = true, destination: GameZone.e = GameZone.e.UNKNOWN, context: ResolutionContext = null, general_payment: bool = false, admin: bool = false) -> OperationResult:
	if not card:
		print("CardCastCoordinator: CardData is invalid")
		return OperationResult.new(OperationResult.Status.FAILED)
	if card.current_zone == GameZone.e.EXTRA_DECK_PLAYER and (not card.is_extra_deck_slot or card.refresh_remaining > 0):
		return OperationResult.new(OperationResult.Status.FAILED)
	var previous_general: bool = card.played_by_general
	var previous_location: int = card.casting_location
	var previous_x: int = card.x_value
	var paying: bool = pay_cost or general_payment
	var chosen_x: int = maxi(0, selections.x_value) if paying else 0
	if paying and (selections.x_value < -1 or not _game.payment.is_valid_paid_x(card, chosen_x)):
		push_warning("Invalid X value for " + card.cardName)
		return OperationResult.new(OperationResult.Status.FAILED)
	var defer_x: bool = (pay_cost or general_payment) and _game.payment.has_recycle_cost(card)
	# Preflight before publishing even the chosen X.
	if defer_x \
			and not _validate_recycle_payment(card, selections, chosen_x, destination, general_payment):
		push_warning("Cannot pay Recycle casting costs for " + card.cardName)
		return OperationResult.new(OperationResult.Status.FAILED)
	if not defer_x:
		card.x_value = chosen_x
	card.played_by_general = previous_general if admin else general_payment
	card.casting_location = _cast_location(card, destination)
	var result: OperationResult = await _pay_and_play(card, selections, pay_cost, destination, context, general_payment, chosen_x, admin)
	card.casting_location = previous_location
	if not result.success:
		card.played_by_general = previous_general
		card.x_value = previous_x
	return result

func _validate_recycle_payment(card: CardData, selections: MatchSelections.CardPlaySelections,
		x: int, destination: GameZone.e, general: bool) -> bool:
	if not selections or selections.cancelled or not _game._canPlayCard(_game.game_data.get_card_zone(card)):
		return false
	if destination == GameZone.e.UNKNOWN:
		destination = GameZone.e.LOCATION_1_PLAYER_CAMP if card.playerControlled else _game._default_combat_zone_for_opponent_card(card)
	if not _game.payment.canMeetCastingConditions(card, destination) \
			or not _game.payment.validate_recycle_cast_selections(card, selections):
		return false
	if card.hasType(CardData.CardType.SPELL) and not validate_spell_targets(
			card, selections.spell_targets, selections.spell_source_targets,
			selections.spell_target_groups, selections.spell_target_parameters).success:
		return false
	var budget: int = 0
	if general:
		for lieutenant: LieutenantData in _game.game_data.lieutenant_datas:
			budget += maxi(0, lieutenant.gold.getValue())
	else:
		budget = _game.game_data.get_gold_pool(card).getValue()
	var selected: Array[CardData] = selections.sacrifice_targets.duplicate()
	if selections.replace_target:
		selected.append(selections.replace_target)
	return _game.payment.is_valid_paid_x(card, x) \
		and x <= _game.payment.maximum_affordable_x(card, budget, selected, destination, general)

func _pay_and_play(card: CardData, selections: MatchSelections.CardPlaySelections, pay_cost: bool, destination: GameZone.e, context: ResolutionContext, general_payment: bool, chosen_x: int, admin: bool = false) -> OperationResult:
	var cancellation: ResolutionContext = context if context else ResolutionContext.new()
	cancellation.bind_interaction(_game.interactions)
	if cancellation.is_cancelled():
		return OperationResult.new(OperationResult.Status.CANCELLED)
	if not card:
		print("CardCastCoordinator: CardData is invalid")
		return OperationResult.new(OperationResult.Status.FAILED)
	if selections.cancelled:
		return OperationResult.new(selections.failure_status)
	if destination == GameZone.e.UNKNOWN:
		destination = GameZone.e.LOCATION_1_PLAYER_CAMP if card.playerControlled else _game._default_combat_zone_for_opponent_card(card)
	if not admin and not _game.payment.canMeetCastingConditions(card, destination):
		print("Cannot cast ", card.cardName, ": casting conditions are not met")
		return OperationResult.new(OperationResult.Status.FAILED)
	if card.hasType(CardData.CardType.SPELL):
		var targets: MatchSelections.SpellTargetSelection = validate_spell_targets(
			card, selections.spell_targets, selections.spell_source_targets,
			selections.spell_target_groups, selections.spell_target_parameters)
		if not targets.success:
			return OperationResult.new(targets.status)
		selections.spell_target_groups = targets.target_groups
		selections.spell_target_parameters = targets.target_parameters
	if card.x_cost_count > 0 and (pay_cost or general_payment):
		var budget: int = 0
		if general_payment:
			for lieutenant: LieutenantData in _game.game_data.lieutenant_datas:
				budget += maxi(0, lieutenant.gold.getValue())
		else:
			budget = _game.game_data.get_gold_pool(card).getValue()
		var selected: Array[CardData] = selections.sacrifice_targets.duplicate()
		if selections.replace_target:
			selected.append(selections.replace_target)
		if chosen_x > _game.payment.maximum_affordable_x(card, budget, selected, destination, general_payment):
			push_warning("Cannot afford X value for " + card.cardName)
			return OperationResult.new(OperationResult.Status.FAILED)
	if not pay_cost:
		if not general_payment:
			return await _game._executeCardPlay(card, selections.spell_targets, destination, context,
				selections.spell_source_targets, selections.spell_target_groups, selections.spell_target_parameters)
	var recycle_events: Array[GameEventScript] = []
	var has_recycle: bool = _game.payment.has_recycle_cost(card)
	if has_recycle:
		if not _validate_recycle_payment(card, selections, chosen_x, destination, general_payment):
			return OperationResult.new(OperationResult.Status.FAILED)
		var candidates: Array[CardData] = _game.payment.recycle_candidates(card, destination, general_payment)
		candidates.shuffle()
		var count: int = _game.payment.recycle_x_multiplier(card) * chosen_x
		var graveyard: GameZone.e = GameZone.e.GRAVEYARD_PLAYER if card.playerControlled else GameZone.e.GRAVEYARD_OPPONENT
		var owner: Effect.GameEventScript.Owner = Effect.GameEventScript.Owner.PLAYER if card.playerControlled else Effect.GameEventScript.Owner.OPPONENT
		var payment_context: ResolutionContext = cancellation.snapshot()
		payment_context.event_owner = owner
		payment_context.owner_role = card.lieutenant_role
		var recycle_parameters: Dictionary = {
				"eventOwner": owner, "eventOwnerRole": card.lieutenant_role, "ResolutionContext": payment_context,
				CardAbility.SOURCE_ZONES: [_game.game_data.get_card_zone(card)]
		}
		var recycle_context: EffectExecutionContext = EffectExecutionContext.new(recycle_parameters, card, _game)
		for candidate: CardData in candidates.slice(0, count):
			recycle_events.append(RecycleEffect.make_recycle_event(candidate, graveyard,
				recycle_parameters, recycle_context))
	if general_payment and not has_recycle:
		if not _game.opponent_ai.pay_for_general_card(card, chosen_x):
			return OperationResult.new(OperationResult.Status.FAILED)
		return await _game._executeCardPlay(card, selections.spell_targets, destination, context,
			selections.spell_source_targets, selections.spell_target_groups, selections.spell_target_parameters)
	if selections.replace_target != null:
		if not _game.payment.hasReplaceOption(card):
			print("Card does not have Replace option")
			return OperationResult.new(OperationResult.Status.FAILED)
		if not _game.payment.isValidReplaceTarget(card, selections.replace_target):
			print("Replace target is not valid for this card")
			return OperationResult.new(OperationResult.Status.FAILED)
		var cost: int = _game.payment.calculateActualCost(card, [selections.replace_target], destination, chosen_x)
		if not general_payment and not _game.game_data.has_gold(cost, card):
			print("Cannot afford Replace cost: ", cost)
			return OperationResult.new(OperationResult.Status.FAILED)
	var selected: Array[CardData] = selections.sacrifice_targets.duplicate()
	if selections.replace_target != null:
		selected.append(selections.replace_target)
	var sacrifices: Array[CardData] = selected
	if general_payment:
		if not _game.opponent_ai.pay_for_general_card(card, chosen_x):
			return OperationResult.new(OperationResult.Status.FAILED)
	else:
		var payment: Dictionary = _game.payment.tryPayCard(card, selected, destination, chosen_x)
		if not payment.success:
			print("Failed to calculate payment for card")
			return OperationResult.new(OperationResult.Status.FAILED)
		if not _game.game_data.spend_gold(payment.gold_cost, card):
			print("Failed to spend gold")
			return OperationResult.new(OperationResult.Status.FAILED)
		sacrifices.assign(payment.cards_to_sacrifice)
	if has_recycle:
		# No game-state changes occurred before the complete payment preflight.
		card.x_value = chosen_x
	if not recycle_events.is_empty():
		# The whole payment was validated before spending. Each initiated event
		# pays its cost even when a replacement prevents or redirects it.
		_game.event_batch_depth += 1
		for event: GameEventScript in recycle_events:
			await _game.event_resolver.resolve(event, _game, cancellation.lineage)
			if cancellation.is_cancelled():
				break
		_game.event_batch_depth -= 1
		if cancellation.is_cancelled():
			return OperationResult.new(OperationResult.Status.CANCELLED)
		await _game.resolve_queue()
		if cancellation.is_cancelled():
			return OperationResult.new(OperationResult.Status.CANCELLED)
	for payment_card: CardData in sacrifices:
		var is_replace: bool = payment_card == selections.replace_target
		var destination_zone: GameZone.e
		if is_replace:
			destination_zone = GameZone.e.EXILE_PLAYER if payment_card.playerOwned else GameZone.e.EXILE_OPPONENT
		else:
			destination_zone = GameZone.e.GRAVEYARD_PLAYER if payment_card.playerOwned else GameZone.e.GRAVEYARD_OPPONENT
		# Starting the payment event pays the cost even if a replacement prevents the move.
		await _game.execute_move_card(payment_card, destination_zone, GameZone.e.UNKNOWN, -1, "Exile" if is_replace else "Sacrifice", card)
		if cancellation.is_cancelled():
			return OperationResult.new(OperationResult.Status.CANCELLED)
	return await _game._executeCardPlay(card, selections.spell_targets, destination, context,
		selections.spell_source_targets, selections.spell_target_groups, selections.spell_target_parameters)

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
