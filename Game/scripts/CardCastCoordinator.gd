extends RefCounted
class_name CardCastCoordinator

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

func cast_extra_deck_slot(slot: ExtraDeckSlot, destination: GameZone.e = GameZone.e.UNKNOWN,
		selections: MatchSelections.CardPlaySelections = null, mode: Mode = Mode.PAID,
		context: ResolutionContext = null, parent: InteractionCoordinator.Session = null,
		random_targets: bool = false) -> OperationResult:
	if _game.interactions.is_stopped() or (context and context.is_cancelled()) or (parent and not parent.is_open):
		return OperationResult.new(OperationResult.Status.CANCELLED)
	if (parent and not _game.interactions.owns(parent)) or (not parent and _game.interactions.is_busy()):
		return OperationResult.new(OperationResult.Status.FAILED)
	if parent and parent.kind in [InteractionCoordinator.Kind.SELECTION, InteractionCoordinator.Kind.CHOICE, InteractionCoordinator.Kind.PLACEMENT]:
		return OperationResult.new(OperationResult.Status.FAILED)
	if not _is_context_authorized(context, parent):
		return OperationResult.new(OperationResult.Status.FAILED)
	if not slot or slot not in _game.game_data.get_extra_deck_slots() \
			or slot.casting or slot.refresh_remaining > 0:
		return OperationResult.new(OperationResult.Status.FAILED)
	var result: Variant = await _game.interactions.run(InteractionCoordinator.Kind.CAST,
		_run_slot.bind(slot, destination, selections, mode, context, random_targets), null, parent)
	if result is OperationResult:
		return result
	return OperationResult.new(OperationResult.Status.CANCELLED)

func _run_slot(session: InteractionCoordinator.Session, slot: ExtraDeckSlot, destination: GameZone.e,
		selections: MatchSelections.CardPlaySelections, mode: Mode, context: ResolutionContext,
		random_targets: bool) -> OperationResult:
	if slot not in _game.game_data.get_extra_deck_slots() or slot.casting or slot.refresh_remaining > 0:
		return OperationResult.new(OperationResult.Status.FAILED)
	slot.casting = true
	var card: CardData = _game.createCardData(slot.template, GameZone.e.EXTRA_DECK_PLAYER,
		slot.player_owned, null, "", true, false, slot)
	if not card:
		slot.casting = false
		return OperationResult.new(OperationResult.Status.FAILED)
	session.source = card
	session.add_cleanup(_cleanup_cancelled_slot_cast.bind(session, slot, card))
	var result: OperationResult = await _run_play(session, card, destination, selections, mode, context, random_targets)
	_game.game_data.set_extra_deck_cast_pending(card, false)
	if not result.success and _game.game_data.get_card_zone(card) == GameZone.e.EXTRA_DECK_PLAYER:
		_game.unregister_card_abilities(card)
		if _game.game_data.destroy_card(card):
			_game.presentation.destroy_card(card)
	slot.casting = false
	_game.presentation.refresh_highlights()
	return result

func _cleanup_cancelled_slot_cast(session: InteractionCoordinator.Session, _slot: ExtraDeckSlot,
		card: CardData) -> void:
	if not session.cancelled:
		return
	_game.game_data.set_extra_deck_cast_pending(card, false)
	if _game.game_data.get_card_zone(card) == GameZone.e.EXTRA_DECK_PLAYER:
		_game.unregister_card_abilities(card)
		if _game.game_data.destroy_card(card):
			_game.presentation.destroy_card(card)
	# Keep the reservation until the suspended cast unwinds; otherwise its
	# eventual cleanup could interfere with a new cast of the same slot.
	_game.presentation.refresh_highlights()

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
	if not _is_context_authorized(context, parent):
		return OperationResult.new(OperationResult.Status.FAILED)
	var result: Variant = await _game.interactions.run(InteractionCoordinator.Kind.CAST,
		_run_play.bind(card, destination, selections, mode, context, random_targets), card, parent)
	if result is OperationResult:
		return result
	return OperationResult.new(OperationResult.Status.CANCELLED)

func _is_context_authorized(context: ResolutionContext, parent: InteractionCoordinator.Session) -> bool:
	if not context or not context.cancellation:
		return true
	var scope: InteractionCoordinator.CancellationScope = context.cancellation
	while scope:
		# Completed child scopes remain valid for queued work in this match.
		# The match lifetime alone never authorizes joining an active parent.
		if not parent and scope == _game.interactions.cancellation_scope():
			return true
		var owner: InteractionCoordinator.Session = parent
		while owner:
			if scope == owner.cancellation:
				return true
			owner = owner.parent
		scope = scope.parent
	return false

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

func _resolve_destination(card: CardData, destination: GameZone.e) -> GameZone.e:
	if destination != GameZone.e.UNKNOWN:
		return destination
	return GameZone.battlefield_zone_for(0, true) if card.playerControlled \
		else _game._default_combat_zone_for_opponent_card(card)

func _can_start_cast(card: CardData, destination: GameZone.e, mode: Mode) -> bool:
	var source_zone: GameZone.e = _game.game_data.get_card_zone(card)
	if source_zone == GameZone.e.EXTRA_DECK_PLAYER:
		var slot: ExtraDeckSlot = card.extra_deck_origin.get_ref() as ExtraDeckSlot if card.extra_deck_origin else null
		if not slot or slot not in _game.game_data.get_extra_deck_slots() or not slot.casting or slot.refresh_remaining > 0:
			return false
	if source_zone == GameZone.e.UNKNOWN or (mode != Mode.EFFECT and not _game._canPlayCard(source_zone)):
		print("CardCastCoordinator: cannot play from this zone")
		return false
	return not _is_admin(mode) or GameZone.is_in_play(destination)

func _requires_payment(mode: Mode) -> bool:
	return mode in [Mode.PAID, Mode.GENERAL]

func _is_admin(mode: Mode) -> bool:
	return mode in [Mode.ADMIN, Mode.ADMIN_GENERAL]

func _payment_context(card: CardData, destination: GameZone.e, mode: Mode) -> ActionCosts.Context:
	var result := ActionCosts.Context.new(card, _game)
	result.destination = _resolve_destination(card, destination)
	result.general = mode == Mode.GENERAL
	return result

func _run_play_with_caster(session: InteractionCoordinator.Session, card_data: CardData, destination: GameZone.e, selections: MatchSelections.CardPlaySelections,
		mode: Mode, context: ResolutionContext, random_targets: bool) -> OperationResult:
	if not _can_start_cast(card_data, destination, mode):
		return OperationResult.new(OperationResult.Status.FAILED)
	var source_zone: GameZone.e = _game.game_data.get_card_zone(card_data)
	var source_revision: int = card_data.zone_revision
	var source_controller: bool = card_data.playerControlled
	destination = _resolve_destination(card_data, destination)
	var requirements: ActionRequirements = ActionRequirements.for_cast(card_data)
	if requirements == null:
		return OperationResult.new(OperationResult.Status.FAILED)
	var payment_context: ActionCosts.Context = _payment_context(card_data, destination, mode)
	if not _is_admin(mode) and not requirements.conditions_met(card_data, _game, destination):
		return OperationResult.new(OperationResult.Status.FAILED)
	session.before_prompt = _game.presentation.prepare_cast.bind(session, card_data, source_zone)
	var collect_targets: bool = selections == null
	if selections == null:
		selections = MatchSelections.CardPlaySelections.new()
		if _requires_payment(mode):
			selections = await _game.payment.collect_cast_payment(card_data, destination, mode, requirements.costs[0])
	if not session.is_open or (context and context.is_cancelled()):
		return OperationResult.new(OperationResult.Status.CANCELLED)
	if selections.cancelled:
		return OperationResult.new(selections.failure_status)
	if not collect_targets:
		requirements.targets.use_supplied(selections)
	if _requires_payment(mode):
		var values: OperationResult = await requirements.collect_values(payment_context, selections)
		if not session.is_open:
			return OperationResult.new(OperationResult.Status.CANCELLED)
		if not values.success:
			return values
	if collect_targets:
		var policy: TargetRequirement.Policy = TargetRequirement.Policy.RANDOM \
			if random_targets or _is_admin(mode) else TargetRequirement.Policy.PROMPT
		var targets: MatchSelections.TargetBindings = await requirements.targets.collect(
			card_data, _game, policy, {XCost.CONTEXT_VALUE: maxi(0, selections.x_value) if _requires_payment(mode) else 0})
		if not session.is_open or (context and context.is_cancelled()):
			return OperationResult.new(OperationResult.Status.CANCELLED)
		if not targets.success:
			return OperationResult.new(targets.status)
		selections.spell_targets.assign(targets.targets)
		selections.spell_source_targets.assign(targets.source_targets)
		selections.spell_target_groups = targets.target_groups
		selections.spell_target_parameters = targets.target_parameters
	# Payment and resolution prompts are not casting choices.
	session.before_prompt = Callable()
	if card_data.zone_revision != source_revision or card_data.current_zone != source_zone \
			or card_data.playerControlled != source_controller:
		return OperationResult.new(OperationResult.Status.FAILED)
	var result: OperationResult = await _commit_cast(payment_context, selections, mode, context, requirements)
	if not session.is_open:
		result.status = OperationResult.Status.CANCELLED
	return result

func select_spell_targets(card: CardData, preselected: Array[CardData] = [], random_targets: bool = false,
		preselected_source_targets: Array[CardData] = []) -> MatchSelections.TargetBindings:
	if not preselected.is_empty() or not preselected_source_targets.is_empty():
		return validate_spell_targets(card, preselected, preselected_source_targets)
	var requirements: ActionTargets = ActionTargets.for_spell(card)
	if requirements == null:
		return MatchSelections.TargetBindings.new(OperationResult.Status.FAILED)
	return await requirements.collect(card, _game,
		TargetRequirement.Policy.RANDOM if random_targets else TargetRequirement.Policy.PROMPT)

func validate_spell_targets(card: CardData, targets: Array[CardData],
		source_targets: Array[CardData] = [], target_groups: Array = [],
		target_parameters: Array[Dictionary] = []) -> MatchSelections.TargetBindings:
	var requirements: ActionTargets = ActionTargets.for_spell(card)
	if requirements == null:
		return MatchSelections.TargetBindings.new(OperationResult.Status.FAILED)
	var supplied := MatchSelections.TargetBindings.new(OperationResult.Status.COMPLETED,
		targets, source_targets, target_groups, target_parameters)
	return requirements.validate(card, _game, supplied)

func resolve_spell_target_pool(filter: String, source: CardData = null,
		caster_relative: bool = false, source_zones: Variant = null) -> Array[CardData]:
	var requirement := TargetRequirement.new("spell_target", filter)
	requirement.caster_relative = caster_relative
	var context: Dictionary = {}
	if source_zones != null:
		context[CardAbility.SOURCE_ZONES] = source_zones
	return requirement.pool(source, _game, context)

func resolve_spell_source_pool(filter: String, source: CardData = null,
		caster_relative: bool = false, source_zones: Variant = null) -> Array[CardData]:
	var result: Array[CardData] = []
	for card: CardData in resolve_spell_target_pool(filter, source, caster_relative, source_zones):
		if GameZone.is_in_play(_game.game_data.get_card_zone(card)):
			result.append(card)
	return result

func pay_and_play(card: CardData, selections: MatchSelections.CardPlaySelections, pay_cost: bool = true,
		destination: GameZone.e = GameZone.e.UNKNOWN, context: ResolutionContext = null) -> OperationResult:
	if not card:
		print("CardCastCoordinator: CardData is invalid")
		return OperationResult.new(OperationResult.Status.FAILED)
	var mode: Mode = Mode.PAID if pay_cost else Mode.FREE
	return await _commit_cast(_payment_context(card, destination, mode), selections, mode, context)

func _commit_cast(payment_context: ActionCosts.Context, selections: MatchSelections.CardPlaySelections,
		mode: Mode, context: ResolutionContext,
		requirements: ActionRequirements = null) -> OperationResult:
	var card: CardData = payment_context.card
	if card.current_zone == GameZone.e.EXTRA_DECK_PLAYER:
		var slot: ExtraDeckSlot = card.extra_deck_origin.get_ref() as ExtraDeckSlot if card.extra_deck_origin else null
		if not slot or slot not in _game.game_data.get_extra_deck_slots() or not slot.casting or slot.refresh_remaining > 0:
			return OperationResult.new(OperationResult.Status.FAILED)
	if requirements == null:
		requirements = ActionRequirements.for_cast(card)
	if requirements == null:
		return OperationResult.new(OperationResult.Status.FAILED)
	var previous_general: bool = card.played_by_general
	var previous_location: int = card.casting_location
	payment_context.x = maxi(0, selections.x_value) if _requires_payment(mode) else 0
	card.played_by_general = previous_general if _is_admin(mode) else payment_context.general
	card.casting_location = _cast_location(card, payment_context.destination)
	var result: OperationResult = await _resolve_cast(payment_context, selections, mode, context, requirements)
	card.casting_location = previous_location
	if not result.success:
		card.played_by_general = previous_general
	return result

func _resolve_cast(payment_context: ActionCosts.Context, selections: MatchSelections.CardPlaySelections,
		mode: Mode, context: ResolutionContext,
		requirements: ActionRequirements) -> OperationResult:
	var cancellation: ResolutionContext = context.snapshot() if context else ResolutionContext.new()
	cancellation.bind_interaction(_game.interactions)
	if cancellation.is_cancelled():
		return OperationResult.new(OperationResult.Status.CANCELLED)
	if selections.cancelled:
		return OperationResult.new(selections.failure_status)
	var card: CardData = payment_context.card
	cancellation.paid_cost = null
	cancellation.paid_card = null
	cancellation.preserve_null_cast_source = context == null
	if context == null:
		cancellation.event_owner = Effect.GameEventScript.Owner.PLAYER if card.playerControlled \
			else Effect.GameEventScript.Owner.OPPONENT
		cancellation.owner_role = "" if card.playerControlled else card.lieutenant_role
	if not _is_admin(mode) and not requirements.conditions_met(card, _game, payment_context.destination):
		print("Cannot cast ", card.cardName, ": casting conditions are not met")
		return OperationResult.new(OperationResult.Status.FAILED)
	if not _validate_cast_targets(card, selections, requirements.targets, payment_context.x):
		return OperationResult.new(OperationResult.Status.FAILED)
	if _requires_payment(mode):
		var paid: OperationResult = await _game.payment.pay_cast(
			requirements.costs[0], payment_context, selections, cancellation)
		if not paid.success:
			return paid
	cancellation.paid_cost = payment_context.paid
	cancellation.paid_card = card
	var discount_ids: Array[int] = card.cost_reduction_ids("UntilPlayed")
	var slot: ExtraDeckSlot = card.extra_deck_origin.get_ref() as ExtraDeckSlot if card.extra_deck_origin else null
	var slot_cast: bool = slot != null and card.current_zone == GameZone.e.EXTRA_DECK_PLAYER
	var moved_from_slot: Array[bool] = [false]
	var observe_move: Callable = func(origin: GameZone.e, destination: GameZone.e) -> void:
		if origin == GameZone.e.EXTRA_DECK_PLAYER and destination != GameZone.e.UNKNOWN:
			moved_from_slot[0] = true
	if slot_cast:
		_game.game_data.set_extra_deck_cast_pending(card, false)
		slot.refresh_remaining = slot.template.refresh_base
		card.zone_changed.connect(observe_move)
	var result: OperationResult = await _game._executeCardPlay(card, selections.spell_targets, payment_context.destination, cancellation,
		selections.spell_source_targets, selections.spell_target_groups, selections.spell_target_parameters)
	if card.zone_changed.is_connected(observe_move):
		card.zone_changed.disconnect(observe_move)
	if slot_cast and not result.success and not moved_from_slot[0]:
		slot.refresh_remaining = 0
	if result.success:
		_game.game_data.consume_card_cost_reductions(card, discount_ids)
	return result

func _validate_cast_targets(card: CardData, selections: MatchSelections.CardPlaySelections,
		requirements: ActionTargets, chosen_x: int) -> bool:
	var supplied := MatchSelections.TargetBindings.new(OperationResult.Status.COMPLETED,
		selections.spell_targets, selections.spell_source_targets,
		selections.spell_target_groups, selections.spell_target_parameters)
	var targets: MatchSelections.TargetBindings = requirements.validate(
		card, _game, supplied, {XCost.CONTEXT_VALUE: chosen_x})
	if not targets.success:
		return false
	selections.spell_target_groups = targets.target_groups
	selections.spell_target_parameters = targets.target_parameters
	return true

func select_additional_costs(card: CardData, costs: Array[Dictionary], preselected: Array[CardData] = []) -> Array[CardData]:
	if not preselected.is_empty():
		return preselected
	var requirements: ActionCosts = ActionCosts.for_additional(costs)
	var choice: Dictionary = await _game.payment.select_sacrifice_requirements(
		[requirements], card, [], not card.playerControlled, true)
	var result: Array[CardData] = []
	if choice.get("success", false):
		result.assign(choice["selected"])
	return result
