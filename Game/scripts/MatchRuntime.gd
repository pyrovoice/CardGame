extends RefCounted
class_name MatchRuntime

const CoinCardsScript = preload("res://Game/scripts/CoinCards.gd")

signal card_entered_play(card_data: CardData)
signal card_died(card_data: CardData)
signal attack_declared(combat_zone)
signal spell_cast(card_data: CardData)
signal beginning_of_turn(card_data: CardData)
signal between_turns()
signal end_of_turn(card_data: CardData)
signal end_of_turn_cleanup()  # Fires after end_of_turn for temporary effects and lingering expiry.
## Internal timing windows share the ordinary trigger batch/stack.
signal timed_effect_event(name: StringName, context: Dictionary)
signal card_drawn(card_data: CardData, event_context: Dictionary)
signal card_changed_zones(card_data: CardData, from_zone: GameZone.e, to_zone: GameZone.e)
var zone_event_revision: int = -1
signal strike(card_data: CardData)
signal card_channeled(card_data: CardData)
signal end_of_combat(card_data: CardData, zone: GameZone.e)
signal opponent_turn_ended()  # Fires after the opponent AI completes its main phase
signal before_strike(card_data: CardData, zone: GameZone.e)
signal card_rested(card_data: CardData)  # A creature rests in its location's camp
signal card_healed(card_data: CardData, event_context: Dictionary)
signal subtype_added(card_data: CardData, event_context: Dictionary)
signal damage_dealt(card_data: CardData, event_context: Dictionary)
signal countdown_reached_zero(card_data: CardData)  # A Countdown card's charge counter reached zero

## Shared rules context. Scene UI is accessed only through MatchPresentation.
var data: GameData:
	set(value):
		if data == value:
			return
		if data and data.zone_card_changed.is_connected(_on_coin_hand_changed):
			data.zone_card_changed.disconnect(_on_coin_hand_changed)
		if data and data.current_turn.value_changed.is_connected(_on_coin_turn_changed):
			data.current_turn.value_changed.disconnect(_on_coin_turn_changed)
		data = value
		if data and not _shutdown_started:
			data.zone_card_changed.connect(_on_coin_hand_changed)
			data.current_turn.value_changed.connect(_on_coin_turn_changed)
var interactions := InteractionCoordinator.new()
var presentation: MatchPresentation
var outcomes: MatchOutcomeRules
signal readiness_changed
signal battle_finished(won: bool)
var finished: bool = false
var _shutdown_started: bool = false
var _player_resources_lost_signal: Signal
var playerControlLock := PlayerControlLock.new()
var last_drafted_card: CardData
var resolution: ResolutionCoordinator
var combat: CombatController
var movement: CardMovementCoordinator
var decks: DeckCoordinator
var casting: CardCastCoordinator
var player_actions: PlayerActionRules
var turns: TurnCoordinator
var lingering_controller: LingeringEffectController
var opponent_ai: OpponentAI
var replacements := ReplacementEffectRegistry.new()
var abilities := MatchAbilities.new()
var payment: MatchPayment
var game_data: GameData:
	get:
		return data
var event_resolver: EventResolver:
	get:
		return resolution.event_resolver
var trigger_queue: ResolvableQueue:
	get:
		return resolution.trigger_queue
var is_resolving_triggers: bool:
	get:
		return resolution.is_resolving_triggers
var effect_resolution_depth: int:
	get:
		return resolution.effect_depth
var event_batch_depth: int:
	get:
		return resolution.event_batch_depth
	set(value):
		resolution.event_batch_depth = value
var state_based_defer_depth: int:
	get:
		return resolution.state_defer_depth
	set(value):
		resolution.state_defer_depth = value
const GameEventScript = preload("res://Shared/scripts/Abilities/Events/GameEvent.gd")


func _init(presentation_port: MatchPresentation, initial_data: GameData = null) -> void:
	presentation = presentation_port
	data = initial_data if initial_data != null else GameData.new()
	_player_resources_lost_signal = data.player_resources_lost
	_player_resources_lost_signal.connect(_on_player_resources_lost)
	outcomes = MatchOutcomeRules.new(self)
	resolution = ResolutionCoordinator.new(self)
	combat = CombatController.new(self)
	movement = CardMovementCoordinator.new(self)
	decks = DeckCoordinator.new(self)
	casting = CardCastCoordinator.new(self)
	player_actions = PlayerActionRules.new(self)
	turns = TurnCoordinator.new(self)
	lingering_controller = LingeringEffectController.new(self)
	opponent_ai = OpponentAI.new(self)
	payment = MatchPayment.new()
	payment.set_game_context(self)
	lingering_controller.restore_scheduled_effects()
	_expire_old_coin_effects()

func _on_player_resources_lost(amount: int) -> void:
	for slot: CardData in data.get_cards_in_zone(GameZone.e.EXTRA_DECK_PLAYER):
		if slot.is_extra_deck_slot and slot.refresh_remaining > 0 \
				and _matches_refresh_event(slot, "LoseHeartOrArmor", "Player"):
			slot.refresh_remaining = maxi(0, slot.refresh_remaining - amount)
	presentation.refresh_highlights()

func _matches_refresh_event(slot: CardData, event_type: String, event_player: String) -> bool:
	if slot.refresh_event != event_type:
		return false
	match slot.refresh_player_filter:
		"":
			return true
		"Player":
			return event_player == "Player"
		_:
			push_error("MatchRuntime: unsupported Refresh ValidPlayer '" + slot.refresh_player_filter + "'")
			return false

func choose_card(items: Array[CardData], dismissible: bool, source: CardData) -> Variant:
	return await interactions.run(InteractionCoordinator.Kind.CHOICE,
		_present_choice.bind(items, dismissible), source, interactions.current())

func _present_choice(session: InteractionCoordinator.Session, items: Array[CardData], dismissible: bool) -> int:
	if not session.is_open or items.is_empty():
		return -1
	if items.size() == 1 and not dismissible:
		return 0
	return await _show_prompt(session, presentation.choose_card.bind(items, dismissible), -1)

func choose_x(card: CardData, maximum: int) -> Variant:
	return await interactions.run(InteractionCoordinator.Kind.CHOICE,
		_present_x.bind(card, maximum), card, interactions.current())

func _present_x(session: InteractionCoordinator.Session, card: CardData, maximum: int) -> int:
	await presentation.flush_resolved_events()
	if not session.is_open:
		return -1
	return await _show_prompt(session, presentation.choose_x.bind(card, maximum), -1)

func choose_payment(options: Array[String], source: CardData) -> Variant:
	return await interactions.run(InteractionCoordinator.Kind.CHOICE,
		_present_payment.bind(options), source, interactions.current())

func _present_payment(session: InteractionCoordinator.Session, options: Array[String]) -> int:
	await presentation.flush_resolved_events()
	if not session.is_open or options.is_empty():
		return -1
	if options.size() == 1:
		return 0
	return await _show_prompt(session, presentation.choose_payment.bind(options), -1)

## Legacy selection result: null means no selection. Retain the interaction's
## cancellation scope (or ResolutionContext) to distinguish shutdown from decline.
func select_cards(request: SelectionRequest) -> Variant:
	if not request:
		push_error("MatchRuntime: selection request is required")
		return null
	return await interactions.run(InteractionCoordinator.Kind.SELECTION,
		_present_selection.bind(request), request.source_card, interactions.current())

func _present_selection(session: InteractionCoordinator.Session, request: SelectionRequest) -> Variant:
	session.cancellation_target = request.cancellation_target
	await presentation.flush_resolved_events()
	if not session.is_open:
		return null
	if not request.preselected.is_empty():
		return request.preselected.duplicate()
	# An empty-pool confirmation is still a genuine pay/decline choice.
	if not request.pool.is_empty() or request.confirm_text.is_empty():
		var minimum: int = 0 if request.is_optional else request.effective_min()
		var maximum: int = request.effective_max()
		if request.pool.size() < minimum:
			return null
		if maximum == 0 or request.pool.is_empty():
			return []
		if minimum == maximum and request.pool.size() == minimum:
			return request.pool.duplicate()
	return await _show_prompt(session, presentation.select_cards.bind(request))

## All automatic-choice shortcuts must finish before entering this gateway.
func _show_prompt(session: InteractionCoordinator.Session, show: Callable, cancelled_result: Variant = null) -> Variant:
	if not interactions.owns(session):
		return cancelled_result
	var owner: InteractionCoordinator.Session = session.parent
	if owner and owner.before_prompt.is_valid():
		var before_prompt: Callable = owner.before_prompt
		# Consume before awaiting: nested/repeated prompts cannot run it twice.
		owner.before_prompt = Callable()
		var prepared: bool = await before_prompt.call()
		if not interactions.owns(session) or not owner.is_open:
			return cancelled_result
		if not prepared:
			owner.before_prompt_failed = true
			return cancelled_result
	return await show.call(session)

func shutdown() -> void:
	if _shutdown_started:
		return
	_shutdown_started = true
	if data.zone_card_changed.is_connected(_on_coin_hand_changed):
		data.zone_card_changed.disconnect(_on_coin_hand_changed)
	if data.current_turn.value_changed.is_connected(_on_coin_turn_changed):
		data.current_turn.value_changed.disconnect(_on_coin_turn_changed)
	interactions.shutdown()
	resolution.shutdown()
	outcomes.cancel_pending_captures()
	lingering_controller.shutdown()
	combat.shutdown()
	if _player_resources_lost_signal.get_object() \
			and _player_resources_lost_signal.is_connected(_on_player_resources_lost):
		_player_resources_lost_signal.disconnect(_on_player_resources_lost)
	for zone: GameZone.e in GameZone.e.values():
		if zone != GameZone.e.UNKNOWN and not GameZone.is_camp_zone(zone) and not GameZone.is_combat_zone(zone):
			for card: CardData in data.get_cards_in_zone(zone):
				unregister_card_abilities(card)
	replacements.clear_all()

func _on_coin_hand_changed(zone: GameZone.e, _card: CardData, added: bool, _deferred_draw: bool) -> void:
	if zone == GameZone.e.HAND_PLAYER and not added \
			and data.get_cards_in_zone(zone).is_empty():
		timed_effect_event.emit(CoinCardsScript.HAND_EMPTY_TIMING, {})

func _on_coin_turn_changed(_new_value: int, _old_value: int) -> void:
	_expire_old_coin_effects()

func _expire_old_coin_effects() -> void:
	if not lingering_controller:
		return
	for ability: LingeringEffect in lingering_controller.effects.duplicate():
		if ability.timing_event == CoinCardsScript.HAND_EMPTY_TIMING \
				and int(ability.schedule_context.get("CoinTurn", -1)) != data.current_turn.value:
			lingering_controller.unregister(ability)

func schedule_player_commands() -> void:
	readiness_changed.emit()

func is_gameplay_cancelled() -> bool:
	return interactions.is_stopped()

func _canPlayCard(zone: GameZone.e) -> bool:
	return GameZone.is_hand_zone(zone) or zone == GameZone.e.EXTRA_DECK_PLAYER

func execute_move_card(card: CardData, destination: GameZone.e, origin: GameZone.e = GameZone.e.UNKNOWN, index: int = -1, cause: String = "Move", source: CardData = null, context: ResolutionContext = null) -> bool:
	var result: OperationResult = await _resolve_card_movement(card, destination, origin, index, cause, source, context)
	return card in result.affected_cards

func execute_move_request(request: MoveRequest) -> bool:
	var card: CardData = request.card if request else null
	var result: OperationResult = await movement.resolve_move(request)
	return card in result.affected_cards

func _resolve_card_movement(card: CardData, destination: GameZone.e, origin: GameZone.e = GameZone.e.UNKNOWN, index: int = -1, cause: String = "Move", source: CardData = null, context: ResolutionContext = null) -> OperationResult:
	var request := MoveRequest.new(card, destination)
	request.origin = origin
	request.index = index
	request.cause = cause
	request.source = source
	request.context = context
	return await movement.resolve_move(request)

func apply_card_movement(card: CardData, destination: GameZone.e, origin: GameZone.e, index: int = -1,
		defer_draw_view: bool = false, allowed_columns: Variant = null,
		placement_owner: GameEventScript.Owner = GameEventScript.Owner.UNASSIGNED,
		compartment_source: CardData = null, context: ResolutionContext = null, combat_return: bool = false,
		combat_end_context: Dictionary = {}, logical_origin: Dictionary = {}) -> bool:
	return await movement.apply_move(card, destination, origin, index, defer_draw_view, allowed_columns,
		placement_owner, compartment_source, context, combat_return, combat_end_context, logical_origin)

func choose_combat_column(card: CardData, zone: GameZone.e, columns: Array[int], player_chooses: bool) -> Variant:
	if not player_chooses:
		return columns.front()
	return await interactions.run(InteractionCoordinator.Kind.PLACEMENT,
		_present_combat_placement.bind(card, zone, columns), card, interactions.current())

func _present_combat_placement(session: InteractionCoordinator.Session, card: CardData, zone: GameZone.e, columns: Array[int]) -> int:
	await presentation.flush_resolved_events()
	if not session.is_open:
		return -1
	return await _show_prompt(session, presentation.choose_combat_column.bind(card, zone, columns), -1)

func unregister_card_abilities(card: CardData) -> void:
	movement.unregister_abilities(card)

func tryPlayCard(card: CardData, destination: GameZone.e = GameZone.e.UNKNOWN, selections: MatchSelections.CardPlaySelections = null, pay_cost: bool = true) -> bool:
	return await casting.play(card, destination, selections, pay_cost)

func tryPayAndSelectsForCardPlay(card: CardData, selections: MatchSelections.CardPlaySelections, pay_cost: bool = true, destination: GameZone.e = GameZone.e.UNKNOWN, context: ResolutionContext = null) -> OperationResult:
	return await casting.pay_and_play(card, selections, pay_cost, destination, context)

func start_card_selection(request: SelectionRequest) -> Variant:
	return await select_cards(request)

func _getSpellTargetsIfRequired(card: CardData, preselected: Array[CardData] = []) -> MatchSelections.SpellTargetBindings:
	return await casting.select_spell_targets(card, preselected)

func resolve_effect(effect: Effect, parameters: Dictionary, source: CardData) -> OperationResult:
	return await resolution.resolve_effect(effect, parameters, source)

func resolve_queue() -> void:
	await resolution.resolve_queue()

func request_state_based_actions() -> void:
	resolution.request_state_checks()

func resolveStateBasedAction() -> void:
	request_state_based_actions()
	await resolve_queue()

func emit_game_event(type: TriggeredAbility.GameEventType, card, context: Dictionary = {}) -> void:
	if is_gameplay_cancelled():
		return
	trigger_queue.begin_batch()
	_dispatch_game_event(type, card, context)
	await resolution.resolve_immediate(interactions.cancellation_scope())
	trigger_queue.end_batch()
	await resolve_queue()

func emit_timing_event(name: StringName, context: Dictionary = {}) -> void:
	if is_gameplay_cancelled():
		return
	trigger_queue.begin_batch()
	timed_effect_event.emit(name, context.duplicate(true))
	await resolution.resolve_immediate(interactions.cancellation_scope())
	trigger_queue.end_batch()
	await resolve_queue()

func get_creatures_in_front(card: CardData) -> Array[CardData]:
	return combat.get_creatures_in_front(card)

func exchange_card_positions_in_combat(first: CardData, second: CardData) -> bool:
	return combat.exchange_positions(first, second)

func defer_countdown_sacrifice(card: CardData, context: ResolutionContext) -> void:
	resolution.defer_countdown_sacrifice(card, context)

func _matches_card_filter(filter: String, possible: Array[CardData] = [], source: CardData = null) -> Array[CardData]:
	return CardFilter.select(filter, possible if not possible.is_empty() else data.get_cards_in_play(), source)

func _refill_decks_at_end_of_turn() -> void:
	decks.refill_at_end_of_turn()

func _check_battle_end() -> bool:
	if outcomes.has_pending_captures() or outcomes.capture_step_active:
		return false
	var result: MatchOutcomeRules.Result = outcomes.result()
	if result == MatchOutcomeRules.Result.ONGOING:
		return false
	if not finished:
		finished = true
		battle_finished.emit(result == MatchOutcomeRules.Result.VICTORY)
	return true

func apply_location_damage(index: int, damage: int, by_player: bool, source: CardData = null, combat_damage: bool = false) -> void:
	if is_gameplay_cancelled():
		return
	var location: CombatLocationData = data.get_combat_location(index)
	if not location:
		return
	outcomes.apply_location_damage(index, damage, by_player, combat_damage)
	if damage > 0:
		if combat_damage:
			presentation.combat_location_damage(index, damage, by_player, source)
		else:
			presentation.location_damage(index, damage, by_player)

func createCardDatas(card_data_templates: Array[CardData], destination_zone: GameZone.e, player_owned: bool) -> Array[CardData]:
	var new_cards: Array[CardData] = []
	for c in card_data_templates:
		var new_card_data = createCardData(c, destination_zone, player_owned)
		if new_card_data != null:
			new_cards.push_back(new_card_data)
	return new_cards


func createCardData(card_data_template: CardData, destination_zone: GameZone.e, player_owned: bool,
		compartment_source: CardData = null, owner_role: String = "", played_copy: bool = false,
		is_token: bool = false) -> CardData:
	"""Create a new CardData by duplicating a template and registering its abilities to game signals"""
	if destination_zone == GameZone.e.UNKNOWN:
		push_error("createCardData: destination_zone cannot be UNKNOWN")
		return null
	var new_card_data = CardLoaderAL.duplicateCardScript(card_data_template)
	new_card_data.isToken = is_token
	new_card_data.is_extra_deck_slot = destination_zone == GameZone.e.EXTRA_DECK_PLAYER and not played_copy
	new_card_data.playerOwned = player_owned
	new_card_data.playerControlled = player_owned
	if not player_owned and not owner_role.is_empty():
		new_card_data.lieutenant_role = owner_role

	if not game_data.validate_card_destination(new_card_data, destination_zone):
		return null

	for ability: StaticAbility in new_card_data.static_abilities:
		ability.prepare_zone_lifecycle(self)

	# Add to zone first
	if game_data.add_card_to_zone(new_card_data, destination_zone, -1, false, compartment_source) < 0:
		push_error("createCardData: could not add card to destination")
		return null

	# Create view
	presentation.create_card(new_card_data, new_card_data.current_zone)

	# Subscribe to game signals (registers triggered abilities, applies static/replacement abilities)
	# For battlefield zones, this will properly register all abilities
	new_card_data.subscribe_to_game_signals(self)
	movement.synchronize_zone_abilities(new_card_data, new_card_data.current_zone)

	return new_card_data


func check_effect_condition(condition: String, source_card_data: CardData, source_zones: Array) -> bool:
	"""Check if an effect condition is met (Controller method)

	Args:
		condition: Condition string (e.g., "IfAlive")
		source_card_data: The card executing the effect

	Returns:
		bool: True if condition is met, false otherwise
	"""
	match condition:
		"IfAlive":
			var source_view: SourceCardView = SourceCardView.resolve(source_card_data, self, source_zones)
			return source_view != null and source_view.is_live and GameZone.is_in_play(source_view.zone)
		"":
			# No condition - always passes
			return true
		_:
			push_warning("Unknown effect condition: ", condition)
			return false


func _process_creature_death(card_data: CardData):
	if not GameZone.is_in_play(game_data.get_card_zone(card_data)):
		return
	var graveyard_zone = GameZone.e.GRAVEYARD_PLAYER if card_data.playerOwned else GameZone.e.GRAVEYARD_OPPONENT
	await execute_move_card(card_data, graveyard_zone, GameZone.e.UNKNOWN, -1, "Death")


func channel_card(card_data: CardData) -> bool:
	if not card_data:
		push_error("channel_card: card_data is null")
		return false
	var result: OperationResult = await EffectFactory.execute_effect(
		EffectType.Type.CHANNEL, {"TargetCard": card_data}, card_data, self)
	return card_data in result.affected_cards and game_data.get_card_zone(card_data) == GameZone.e.UNKNOWN


func _default_combat_zone_for_opponent_card(cardData: CardData) -> GameZone.e:
	"""Fallback combat zone for opponent cards played without an explicit combat destination, based on their Lieutenant's assigned location"""
	var index := 0
	match cardData.lieutenant_role:
		"control": index = 1
		"combo": index = 2
		_: index = 0
	return GameZone.battlefield_zone_for(index, false)


func _executeCardPlay(cardData: CardData, spell_targets: Array[CardData],
		destination_zone: GameZone.e = GameZone.e.UNKNOWN, context: ResolutionContext = null,
		spell_source_targets: Array[CardData] = [], spell_target_groups: Array = [],
		spell_target_parameters: Array[Dictionary] = []) -> OperationResult:
	if not cardData or cardData.hasType(CardData.CardType.COIN):
		return OperationResult.new(OperationResult.Status.FAILED)
	var slot: CardData = null
	if cardData.current_zone == GameZone.e.EXTRA_DECK_PLAYER and cardData.is_extra_deck_slot:
		if cardData.refresh_remaining > 0:
			return OperationResult.new(OperationResult.Status.FAILED)
		slot = cardData
		cardData = createCardData(slot, GameZone.e.EXTRA_DECK_PLAYER, slot.playerOwned, null, slot.lieutenant_role, true)
		if not cardData:
			return OperationResult.new(OperationResult.Status.FAILED)
		cardData.playerControlled = slot.playerControlled
		cardData.played_by_general = slot.played_by_general
		cardData.casting_location = slot.casting_location
		cardData.x_value = slot.x_value
		slot.refresh_remaining = slot.refresh_base
	var result: OperationResult = await _execute_card_play_instance(
		cardData, spell_targets, destination_zone, context, spell_source_targets,
		spell_target_groups, spell_target_parameters)
	if slot and not result.success:
		slot.refresh_remaining = 0
		if cardData.current_zone == GameZone.e.EXTRA_DECK_PLAYER:
			unregister_card_abilities(cardData)
			if not data.destroy_card(cardData):
				push_error("Failed to remove unsuccessful extra-deck cast copy")
			else:
				presentation.destroy_card(cardData)
	return result

func _execute_card_play_instance(cardData: CardData, spell_targets: Array[CardData],
		destination_zone: GameZone.e, context: ResolutionContext,
		spell_source_targets: Array[CardData] = [], spell_target_groups: Array = [],
		spell_target_parameters: Array[Dictionary] = []) -> OperationResult:
	var movement_source: CardData = cardData if context else null
	# Handle spells differently - they cast their effects then go to graveyard
	if cardData.hasType(CardData.CardType.SPELL):
		var spell_source_zone: GameZone.e = game_data.get_card_zone(cardData)
		# The casting coordinator has already registered the chosen cast location.
		# Capture it before signal delivery rather than deriving it from the
		# spell's current zone or its last battlefield characteristics.
		var registered_cast_location: int = cardData.casting_location
		var cast_location: int = GameZone.location_index_of(destination_zone)
		if cast_location < 0:
			cast_location = 0 if cardData.playerControlled else GameZone.location_index_of(_default_combat_zone_for_opponent_card(cardData))
		cardData.last_battlefield_location = cast_location
		await emit_game_event(TriggeredAbility.GameEventType.SPELL_CAST, cardData)
		if is_gameplay_cancelled():
			return OperationResult.new(OperationResult.Status.CANCELLED)
		var cast: OperationResult = await _executeSpellWithTargets(
			cardData, spell_targets, context, spell_source_targets, [spell_source_zone],
			spell_target_groups, spell_target_parameters, registered_cast_location)
		if cast.status == OperationResult.Status.CANCELLED:
			return cast
		# Move spell to graveyard after effects resolve using centralized movement system
		var graveyard_zone = GameZone.e.GRAVEYARD_PLAYER if cardData.playerOwned else GameZone.e.GRAVEYARD_OPPONENT
		var cleanup: OperationResult = await _resolve_card_movement(cardData, graveyard_zone, GameZone.e.UNKNOWN, -1, "Cast", movement_source, context)
		cast.events.append_array(cleanup.events)
		return cast
	elif cardData.playerControlled:
		# Player permanents always join their Camp at the target location - never straight into combat
		var location_zone = destination_zone if GameZone.is_battlefield_zone(destination_zone) else GameZone.e.LOCATION_1_PLAYER_CAMP
		var dest_zone: GameZone.e = GameZone.battlefield_zone_for(GameZone.location_index_of(location_zone), true)
		return await _resolve_permanent_play(cardData, dest_zone, movement_source, context)
	else:
		# Opponent permanents also join their Camp at the target location (or their Lieutenant's default location)
		var location_zone = destination_zone if GameZone.is_battlefield_zone(destination_zone) else _default_combat_zone_for_opponent_card(cardData)
		var dest_zone: GameZone.e = GameZone.battlefield_zone_for(GameZone.location_index_of(location_zone), false)
		return await _resolve_permanent_play(cardData, dest_zone, movement_source, context)


func _resolve_permanent_play(card: CardData, destination: GameZone.e, source: CardData, context: ResolutionContext) -> OperationResult:
	var movement: OperationResult = await _resolve_card_movement(card, destination, GameZone.e.UNKNOWN, -1, "Cast", source, context)
	if movement.status == OperationResult.Status.CANCELLED:
		return movement
	var played: bool = card in movement.affected_cards and GameZone.is_in_play(card.current_zone)
	var cards: Array[CardData] = []
	if played:
		cards.append(card)
	return OperationResult.new(OperationResult.Status.COMPLETED if played else OperationResult.Status.PREVENTED, movement.events, cards)


func _executeSpellWithTargets(cardData: CardData, targets: Array[CardData],
		resolution_context: ResolutionContext = null,
		source_targets: Array[CardData] = [], expected_source_zones: Array = [],
		target_groups: Array = [], target_parameters: Array[Dictionary] = [],
		cast_location: int = -1) -> OperationResult:
	if not cardData.hasType(CardData.CardType.SPELL):
		print("❌ Tried to execute spell effects on non-spell card: ", cardData.cardName)
		return OperationResult.new(OperationResult.Status.FAILED)

	print("✨ Casting spell: ", cardData.cardName)

	# Get spell effects from the card
	var spell_effects = cardData.spell_effects
	var cast: OperationResult = OperationResult.new(OperationResult.Status.COMPLETED, [], [cardData])

	if spell_effects.is_empty():
		print("⚠️ Spell has no effects to execute: ", cardData.cardName)
		return cast

	print("🔍 [SPELL] Total effects: ", spell_effects.size(), ", Total targets: ", targets.size())

	# Execute each spell effect with targets
	var target_index = 0
	var context: ResolutionContext = resolution_context.snapshot() if resolution_context else ResolutionContext.new()
	context.bind_interaction(interactions)
	if context.event_owner == GameEventScript.Owner.UNASSIGNED:
		context.event_owner = GameEventScript.Owner.PLAYER if cardData.playerControlled else GameEventScript.Owner.OPPONENT
		context.owner_role = "" if cardData.playerControlled else cardData.lieutenant_role
	var source_zones: Array = expected_source_zones.duplicate()
	if source_zones.is_empty():
		var source_zone: GameZone.e = game_data.get_card_zone(cardData)
		source_zones = [source_zone] if source_zone != GameZone.e.UNKNOWN \
			else GameZone.parse_trigger_zones("Battlefield")
	for spell_effect in spell_effects:
		if context.is_cancelled():
			cast.status = OperationResult.Status.CANCELLED
			return cast
		var effect_type = spell_effect.get("effect_type")
		var effect_parameters: Dictionary = spell_effect.get("effect_parameters", {}).duplicate()
		effect_parameters["ResolutionContext"] = context
		effect_parameters[CardAbility.SOURCE_ZONES] = source_zones.duplicate()
		if cast_location >= 0 and not effect_parameters.has("SourceLocationIndex"):
			effect_parameters["SourceLocationIndex"] = cast_location
		var effect_targets = []
		var power_source_target: CardData = null

		print("🔍 [SPELL] Effect ", target_index + 1, ": ", EffectType.type_to_string(effect_type))
		print("  requires_target: ", Effect.requires_target(effect_parameters))
		print("  current target_index: ", target_index)

		# Assign targets to effects that need them
		if Effect.requires_target(effect_parameters):
			if target_index < target_groups.size():
				effect_targets = target_groups[target_index].duplicate()
				effect_parameters[InstructionSequence.EXPLICIT_TARGET_FILTER] = str(
					effect_parameters.get("ValidTargets", ""))
				effect_parameters[InstructionSequence.EXPLICIT_TARGET_POOL] = "Spell"
				effect_parameters["Targets"] = effect_targets.duplicate()
				if target_index < target_parameters.size():
					effect_parameters.merge(target_parameters[target_index], true)
			elif target_index < targets.size() and targets[target_index] != null:
				effect_targets = [targets[target_index]]
				effect_parameters[InstructionSequence.EXPLICIT_TARGET_FILTER] = str(
					effect_parameters.get("ValidTargets", ""))
				effect_parameters[InstructionSequence.EXPLICIT_TARGET_POOL] = "Spell"
			if not str(effect_parameters.get("SourceValidTargets", "")).is_empty():
				effect_parameters[InstructionSequence.EXPLICIT_TARGET_CASTER_RELATIVE] = true
				if target_index < source_targets.size():
					power_source_target = source_targets[target_index]
				effect_parameters["PowerSourceTarget"] = power_source_target
				effect_parameters[InstructionSequence.EXPLICIT_POWER_SOURCE_FILTER] = str(
					effect_parameters["SourceValidTargets"])
			target_index += 1
			print("  ✅ Assigned target: ", effect_targets[0].cardName if effect_targets.size() > 0 else "none")
		else:
			print("  ⚠️ No target assigned")

		var result: OperationResult = await _executeSpellEffectWithTargets(cardData, effect_type, effect_parameters, effect_targets)
		cast.events.append_array(result.events)
		if result.status == OperationResult.Status.CANCELLED or context.is_cancelled():
			cast.status = OperationResult.Status.CANCELLED
			return cast

	print("✨ Finished casting spell: ", cardData.cardName)
	return cast


func _executeSpellEffectWithTargets(cardData: CardData, effect_type: EffectType.Type, effect_parameters: Dictionary, targets: Array) -> OperationResult:
	print("🔍 [SPELL EFFECT] Executing ", EffectType.type_to_string(effect_type))
	print("  effect_parameters keys: ", effect_parameters.keys())
	print("  targets count: ", targets.size())

	# For targeting effects, add targets to parameters
	if targets.size() > 0:
		effect_parameters["Targets"] = targets
		print("  ✅ Added Targets to parameters: ", targets.map(func(t): return t.cardName if t else "null"))

	print("  effect_parameters after adding targets: ", effect_parameters.keys())

	# Execute the effect directly using EffectFactory
	return await EffectFactory.execute_effect(effect_type, effect_parameters, cardData, self)


func drawCard(howMany: int = 1, player = true, cause: String = "System", source: CardData = null, lineage: Array = [], owner_role: String = "") -> Dictionary:
	var event = GameEventScript.new(EffectType.Type.DRAW, {
		"Amount": howMany, "Cause": cause,
		"eventOwner": GameEventScript.Owner.PLAYER if player else GameEventScript.Owner.OPPONENT,
		"eventOwnerRole": owner_role
	}, source)
	await event_resolver.resolve(event, self, lineage)
	var drawn_cards: Array[CardData] = event_resolver.drawn_cards_from_records(event.result.events)
	return {"cards": drawn_cards, "success": event.result.success, "events": event.result.events}


func drawLieutenantCards(lieutenant: LieutenantData, howMany: int = 3):
	"""Draw cards for a single Lieutenant from their own deck into their own hand, tagged with their role"""
	await drawCard(howMany, false, "TurnStart", null, [], lieutenant.role)




func reset_all_card_turn_tracking():
	for card_data in _get_all_player_card_data():
		card_data.reset_turn_tracking()


func _get_all_player_card_data() -> Array[CardData]:
	"""Get all CardData for cards the player controls in play (MVC pattern - queries GameData)"""
	var all_cards: Array[CardData] = []

	# Query GameData for player-controlled cards in play zones
	# (Camp + combat zones, excluding hand/deck)
	var player_zones = [
		GameZone.e.LOCATION_1_PLAYER_CAMP,
		GameZone.e.LOCATION_2_PLAYER_CAMP,
		GameZone.e.LOCATION_3_PLAYER_CAMP,
		GameZone.e.COMBAT_PLAYER_1,
		GameZone.e.COMBAT_PLAYER_2,
		GameZone.e.COMBAT_PLAYER_3
	]

	for zone in player_zones:
		all_cards.append_array(game_data.get_cards_in_zone(zone))

	return all_cards


func _apply_state_based_actions() -> void:
	# Query GameData for all cards in play (MVC pattern)
	var cards_in_play_data = game_data.get_cards_in_play()
	print("🔍 [SBA] Checking ", cards_in_play_data.size(), " cards in play for state-based actions")

	# Phase 1: Collect all creatures that should die from lethal damage
	var dying_creatures: Array[CardData] = []
	for card_data in cards_in_play_data:
		# Captured locations lose even lethally damaged permanents by sacrifice.
		if outcomes.is_capture_pending(GameZone.location_index_of(card_data.current_zone)):
			continue
		var damage = card_data.getDamage()
		var toughness: int = card_data.toughness

		if damage > 0 && damage >= toughness:
			print("  💀 [SBA] ", card_data.cardName, " is dead (damage: ", damage, " >= toughness: ", toughness, ")")
			dying_creatures.append(card_data)

	# Phase 2: Process all deaths simultaneously (with replacement checks)
	# Each death may be replaced - we handle them one by one but conceptually they die "at the same time"
	presentation.begin_movement_batch()
	event_batch_depth += 1
	for card_data in dying_creatures:
		await _process_creature_death(card_data)
		if is_gameplay_cancelled():
			break
	event_batch_depth -= 1
	await presentation.finish_movement_batch()
	if is_gameplay_cancelled():
		return

	# Phase 3: Triggers from deaths fire after all deaths are processed
	# (Handled by CardMovementCoordinator's CARD_DIED event)
	if dying_creatures.size() > 0:
		print("  ✅ [SBA] Finished processing ", dying_creatures.size(), " death(s)")
	if not outcomes.has_pending_captures() and _check_battle_end():
		return
	# Check and highlight castable cards
	presentation.refresh_highlights()


func _dispatch_game_event(event_type: TriggeredAbility.GameEventType, card_data, event_context: Dictionary = {}) -> void:
	match event_type:
		TriggeredAbility.GameEventType.SUBTYPE_ADDED:
			subtype_added.emit(card_data, event_context.duplicate(true))
		TriggeredAbility.GameEventType.CARD_ENTERED_PLAY:
			card_entered_play.emit(card_data)
		TriggeredAbility.GameEventType.CARD_DIED:
			card_died.emit(card_data)
		TriggeredAbility.GameEventType.ATTACK_DECLARED:
			attack_declared.emit(card_data)
		TriggeredAbility.GameEventType.CARD_DRAWN:
			if not card_data is CardData:
				push_error("CARD_DRAWN requires one card")
				return
			card_drawn.emit(card_data, event_context.duplicate(true))
		TriggeredAbility.GameEventType.DAMAGE_DEALT:
			damage_dealt.emit(card_data, event_context.duplicate(true))
		TriggeredAbility.GameEventType.SPELL_CAST:
			spell_cast.emit(card_data)
		TriggeredAbility.GameEventType.END_OF_TURN:
			timed_effect_event.emit(&"EndOfTurn", {})
			end_of_turn.emit(card_data)
		TriggeredAbility.GameEventType.END_OF_TURN_CLEANUP:
			end_of_turn_cleanup.emit()
			lingering_controller.cleanup_end_of_turn()
		TriggeredAbility.GameEventType.BEGINNING_OF_TURN:
			beginning_of_turn.emit(card_data)
		TriggeredAbility.GameEventType.STRIKE:
			strike.emit(card_data)
		TriggeredAbility.GameEventType.CARD_CHANNELED:
			card_channeled.emit(card_data)
		TriggeredAbility.GameEventType.END_OF_COMBAT:
			end_of_combat.emit(null, card_data)
		TriggeredAbility.GameEventType.ON_REST:
			card_rested.emit(card_data)
		TriggeredAbility.GameEventType.CARD_HEALED:
			card_healed.emit(card_data, event_context.duplicate(true))
		TriggeredAbility.GameEventType.BEFORE_STRIKE:
			before_strike.emit(null, card_data)
		TriggeredAbility.GameEventType.COUNTDOWN_REACHED_ZERO:
			countdown_reached_zero.emit(card_data)

# Note: card_changed_zones is emitted directly in movement handlers, not through emit_game_event
