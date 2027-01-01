extends Node3D
class_name Game

const OpponentAIScript = preload("res://Game/scripts/OpponentAI.gd")
const GameEventScript = preload("res://Shared/scripts/Abilities/Events/GameEvent.gd")

# Game event signals for triggered abilities to listen to
var card_entered_play: Signal:
	get:
		return runtime.card_entered_play
var card_died: Signal:
	get:
		return runtime.card_died
var attack_declared: Signal:
	get:
		return runtime.attack_declared
var spell_cast: Signal:
	get:
		return runtime.spell_cast
var beginning_of_turn: Signal:
	get:
		return runtime.beginning_of_turn
var between_turns: Signal:
	get:
		return runtime.between_turns
var end_of_turn: Signal:
	get:
		return runtime.end_of_turn
var end_of_turn_cleanup: Signal:
	get:
		return runtime.end_of_turn_cleanup
var card_drawn: Signal:
	get:
		return runtime.card_drawn
var card_changed_zones: Signal:
	get:
		return runtime.card_changed_zones
var strike: Signal:
	get:
		return runtime.strike
var card_channeled: Signal:
	get:
		return runtime.card_channeled
var end_of_combat: Signal:
	get:
		return runtime.end_of_combat
var opponent_turn_ended: Signal:
	get:
		return runtime.opponent_turn_ended
var before_strike: Signal:
	get:
		return runtime.before_strike
var card_rested: Signal:
	get:
		return runtime.card_rested
var card_healed: Signal:
	get:
		return runtime.card_healed
var subtype_added: Signal:
	get:
		return runtime.subtype_added
var damage_dealt: Signal:
	get:
		return runtime.damage_dealt
var countdown_reached_zero: Signal:
	get:
		return runtime.countdown_reached_zero

# Controller references (MVC: Controller layer)
@onready var player_control: PlayerControl = $GameView/playerControl
@onready var selection_manager: SelectionManager = $GameView/SelectionManager

# Compatibility facade for shared rules, effects and command readiness.
var runtime := MatchRuntime.new(GameScenePresentation.new(self))
var presentation: MatchPresentation:
	get:
		return runtime.presentation
var resolution: ResolutionCoordinator:
	get:
		return runtime.resolution
var event_resolver: EventResolver:
	get:
		return resolution.event_resolver
var trigger_queue: ResolvableQueue:
	get:
		return resolution.trigger_queue
var is_resolving_triggers: bool:
	get:
		return resolution.is_resolving_triggers
	set(value):
		resolution.is_resolving_triggers = value
var effect_resolution_depth: int:
	get:
		return resolution.effect_depth
	set(value):
		resolution.effect_depth = value
var event_batch_depth: int:
	get:
		return resolution.event_batch_depth
	set(value):
		resolution.event_batch_depth = value
var state_based_actions_pending: bool:
	get:
		return resolution.state_checks_pending
	set(value):
		resolution.state_checks_pending = value
var is_checking_state_based_actions: bool:
	get:
		return resolution.is_checking_state
	set(value):
		resolution.is_checking_state = value
var state_based_defer_depth: int:
	get:
		return resolution.state_defer_depth
	set(value):
		resolution.state_defer_depth = value
var countdown_sacrifices: Array[GameEventScript]:
	get:
		return resolution.countdown_sacrifices
var combat_finished: bool:
	get:
		return runtime.finished
	set(value):
		runtime.finished = value
		outcomes.finished = value

# MVC Architecture
var game_data: GameData:
	get:
		return runtime.data
	set(value):
		runtime.data = value
@onready var game_view: GameView = $GameView  # View: Manages all visual representations

var doStartGame = true

# Opponent AI system
var opponent_ai: OpponentAI:
	get:
		return runtime.opponent_ai

# Player control system
var playerControlLock: PlayerControlLock:
	get:
		return runtime.playerControlLock
var interactions: InteractionCoordinator:
	get:
		return runtime.interactions
var prompts := PromptCoordinator.new(self)
var turns: TurnCoordinator:
	get:
		return runtime.turns
var combat: CombatController:
	get:
		return runtime.combat
var movement: CardMovementCoordinator:
	get:
		return runtime.movement
var decks: DeckCoordinator:
	get:
		return runtime.decks
var outcomes := BattleOutcomeCoordinator.new(self)
# Optional navigation adapter; it returns Error and never records combat results.
var scene_transition: Callable
var _combat_destination: String = ""
var _combat_navigation_complete: bool = false
var _combat_transition_retry: Button
var _combat_transition_error: Label
var _combat_transition_overlay: CanvasLayer
var casting: CardCastCoordinator:
	get:
		return runtime.casting
var lingering_controller: LingeringEffectController:
	get:
		return runtime.lingering_controller
signal player_command_settled(command: PlayerCommand)
var player_commands := PlayerCommandQueue.new(self)
var pending_player_commands: Array[PlayerCommand]:
	get:
		return player_commands.pending_commands()
var highlightManager: HighlightManager

# Active hand for PlayerControl
var activeHand: CardHand

var current_casting_card: Card:
	get:
		return game_view.get_card_view(interactions.casting_card_data())

# Tracks the most recently drafted card (for follow-up effects like ReduceCost)
var last_drafted_card: CardData:
	get:
		return runtime.last_drafted_card
	set(value):
		runtime.last_drafted_card = value

# Card library loaded from files
var loaded_card_data: Array[CardData] = []

func _init() -> void:
	runtime.readiness_changed.connect(schedule_player_commands)

func setActiveHand(hand: CardHand):
	"""Set the active hand that PlayerControl will use"""
	activeHand = hand
	player_control.activeHand = hand

func createCardDatas(card_data_templates: Array[CardData], destination_zone: GameZone.e, player_owned: bool) -> Array[CardData]:
	return runtime.createCardDatas(card_data_templates, destination_zone, player_owned)

func createCardData(card_data_template: CardData, destination_zone: GameZone.e, player_owned: bool) -> CardData:
	return runtime.createCardData(card_data_template, destination_zone, player_owned)

func _ready() -> void:
	player_commands.command_settled.connect(player_command_settled.emit)
	player_commands.connect_readiness_signals()
	# Initialize MVC architecture
	# Model: Game state and data
	if AdventureRunAL.state and AdventureRunAL.state.phase == AdventureRunState.Phase.IN_COMBAT:
		game_data.player_life.setValue(AdventureRunAL.state.soulfire)
		var player_base_life: int = CombatLocationData.STARTING_LIFE + AdventureRunAL.state.player_location_life_bonus
		for location: CombatLocationData in game_data.combatLocationDatas:
			location.configure_player_base_life(player_base_life)
	
	# View: Visual representation (loaded from scene)
	game_view.setup()
	
	# Setup UI connections
	game_view.setup_ui_connections(game_data, _on_main_action_button_pressed)
	game_view.admin_scene.game = self
	
	# Set zone names for GameData
	game_view.set_zone_names()
	
	# Initialize activeHand to default player_hand
	activeHand = game_view.player_hand
	# Set PlayerControl reference to activeHand
	player_control.activeHand = activeHand
	
	# Load deck configuration from DeckConfig (set by MainMenu or tests)
	if DeckConfigAL.has_deck_configuration():
		var deck_list = DeckConfigAL.player_deck_building_data.build_deck_list()
		game_data.playerDeckList.deck_cards = deck_list.deck_cards
		game_data.playerDeckList.extra_deck_cards = deck_list.extra_deck_cards
		game_data.playerDeckList.consumable_cards = deck_list.consumable_cards
		game_data.opponentDeckList.deck_cards = DeckCoordinator.build_default_opponent_deck()
		# TODO: Replace with encounter selection once one exists; Necromancer is the only encounter for now.
		var encounter_path: String = AdventureRunState.ENCOUNTER_PATH
		game_data.encounter_deck_list = EncounterDeckList.load_from_file(encounter_path)
		# Register persistent archetype abilities
		ArchetypeEffectLibrary.create_and_register(DeckConfigAL.current_archetype_power, runtime)
	else:
		# No deck configuration - leave empty (for tests)
		print("⚠️ No deck configuration found - decks will be empty")
	
	highlightManager = HighlightManager.new(self)
	game_data.fight_wins_changed.connect(_on_cast_costs_changed)
	game_data.cast_cost_discounts_changed.connect(_on_cast_costs_changed)
	
	for index: int in range(game_view.get_combat_zones().size()):
		game_view.get_combat_zones()[index].bind_location(game_data.get_combat_location(index))
	
	# Initialize opponent AI

	
	prompts.setup()
	
	player_control.tryMoveCard.connect(submit_player_drop)
	player_control.rightClick.connect(_on_right_click)
	player_control.leftClick.connect(_on_left_click)
	player_control.focus_battlefield.connect(_on_focus_battlefield)
	# Drag gestures are authorized by GameView before starting CardAnimator.
	
	if doStartGame:
		setupGame()
		
func setupGame():
	# Populate decks and draw hands
	populate_decks()
	
	await drawCard(5, true, "OpeningHand")
	
	# Debug: Verify MVC state
	print("🎮 [MVC DEBUG] GameData state after setup:")
	game_data.print_game_state()
	
	await onTurnStart(true)
	
func populate_decks():
	decks.populate()

func _populate_test_graveyard(count: int):
	"""Add random cards to player's graveyard for testing purposes"""
	if game_data.playerDeckList.deck_cards.is_empty():
		print("⚠️ No cards available for test graveyard population")
		return
	
	# Get card templates and shuffle
	var card_templates = game_data.playerDeckList.deck_cards.duplicate()
	card_templates.shuffle()
	
	# Take first N cards (or all if less than N available)
	var cards_to_add = min(count, card_templates.size())
	
	print("🧪 [TEST] Adding ", cards_to_add, " random cards to player's graveyard")
	
	for i in range(cards_to_add):
		var template = card_templates[i]
		createCardData(template, GameZone.e.GRAVEYARD_PLAYER, true)
		print("  📦 Added: ", template.cardName)

func onTurnStart(skipFirstTurn = false):
	await turns.start_turn(skipFirstTurn)

func is_gameplay_cancelled() -> bool:
	return player_commands.is_stopped() or interactions.is_stopped()

func execute_move_card(cardData: CardData, destination_zone: GameZone.e, origin_zone_enum: GameZone.e = GameZone.e.UNKNOWN, index: int = -1, cause: String = "Move", source: CardData = null, context: ResolutionContext = null) -> bool:
	return await runtime.execute_move_card(cardData, destination_zone, origin_zone_enum, index, cause, source, context)

func _resolve_card_movement(cardData: CardData, destination_zone: GameZone.e, origin_zone_enum: GameZone.e = GameZone.e.UNKNOWN, index: int = -1, cause: String = "Move", source: CardData = null, context: ResolutionContext = null) -> OperationResult:
	return await runtime._resolve_card_movement(cardData, destination_zone, origin_zone_enum, index, cause, source, context)

func apply_card_movement(cardData: CardData, destination_zone: GameZone.e, origin_zone: GameZone.e, index: int = -1, defer_draw_view: bool = false) -> bool:
	return await movement.apply_move(cardData, destination_zone, origin_zone, index, defer_draw_view)


func check_effect_condition(condition: String, source_card_data: CardData, source_zones: Array) -> bool:
	return runtime.check_effect_condition(condition, source_card_data, source_zones)

func _process_creature_death(card_data: CardData):
	return await runtime._process_creature_death(card_data)

func channel_card(card_data: CardData) -> bool:
	return await runtime.channel_card(card_data)

func unregister_card_abilities(card_data: CardData) -> void:
	movement.unregister_abilities(card_data)

func can_player_issue_commands() -> bool:
	return player_commands.can_issue_commands()

func has_pending_player_command(card: CardData) -> bool:
	return player_commands.has_pending(card)

func can_player_prepare_command(card: CardData) -> bool:
	return player_commands.can_prepare(card)

func submit_player_drop(card: CardData, target: Node3D) -> PlayerCommand:
	var command := PlayerCommand.new()
	command.card = card
	if not is_instance_valid(card):
		push_error("Game: cannot queue a drop without a card")
		command.finish(PlayerCommand.Status.REJECTED, "Card no longer exists")
		return command
	command.extra_deck_slot = game_data.extra_deck_slot_for_template(card)
	if command.extra_deck_slot:
		command.source_zone = GameZone.e.EXTRA_DECK_PLAYER
		var slot_target: Node3D = target.get_parent() as Node3D if target is CombatSlotIndicator else target
		command.destination = _get_target_zone(slot_target) if slot_target else GameZone.battlefield_zone_for(0, true)
		command.kind = PlayerCommand.Kind.PLAY
		submit_player_action(command)
		if command.status == PlayerCommand.Status.REJECTED:
			game_view.restore_player_card_layout(card)
		return command
	command.source_zone = game_data.get_card_zone(card)
	command.source_revision = card.zone_revision
	if GameZone.is_battlefield_zone(command.source_zone):
		var index: int = GameZone.location_index_of(command.source_zone)
		var edited: bool = false
		if target is CombatSlotIndicator:
			var grid: GridContainer3D = target.get_parent() as GridContainer3D
			if grid == game_view.combat_zones[index].ally_side:
				edited = game_view.place_draft_player(card, index, (target as CombatSlotIndicator).column)
		elif target == game_view.combat_zones[index].ally_camp:
			edited = game_view.bench_draft_player(card, index)
		command.finish(PlayerCommand.Status.COMPLETED if edited else PlayerCommand.Status.REJECTED,
			"" if edited else "Invalid formation destination")
		if not edited:
			game_view.restore_player_card_layout(card)
		return command
	var destination_target: Node3D = target.get_parent() as Node3D if target is CombatSlotIndicator else target
	command.destination = _get_target_zone(destination_target) if destination_target else (
		GameZone.battlefield_zone_for(0, true) if _canPlayCard(command.source_zone) else GameZone.e.UNKNOWN)
	if target == game_view.extra_deck:
		command.kind = PlayerCommand.Kind.CHANNEL
	elif _canPlayCard(command.source_zone):
		command.kind = PlayerCommand.Kind.PLAY
	submit_player_action(command)
	if command.status == PlayerCommand.Status.REJECTED:
		game_view.restore_player_card_layout(card)
	return command

func submit_player_action(command: PlayerCommand) -> PlayerCommand:
	return player_commands.submit(command)

func schedule_player_commands() -> void:
	if player_commands:
		player_commands.schedule()

func _execute_manual_movement(card: CardData, destination: GameZone.e, advancing: bool) -> bool:
	var index: int = GameZone.location_index_of(destination)
	if not advancing:
		return game_view.bench_draft_player(card, index)
	var columns: Array[int] = game_view.get_draft_placement_columns(card, index)
	return not columns.is_empty() and game_view.place_draft_player(card, index, columns.back())

func cancel_player_commands() -> void:
	player_commands.cancel()
	runtime.shutdown()

func can_player_move_card(card_data: CardData) -> bool:
	"""Authorize manual movement; rules and effects use execute_move_card instead."""
	if not can_player_issue_commands() or not runtime.player_actions.is_source_available(card_data):
		return false
	var zone: GameZone.e = game_data.get_card_zone(card_data)
	if zone == GameZone.e.HAND_PLAYER:
		return activeHand == game_view.player_hand
	if zone == GameZone.e.EXTRA_DECK_PLAYER:
		return activeHand == game_view.extra_hand
	return true

func tryMoveCard(card_data: CardData, target_location: Node3D) -> void:
	var command: PlayerCommand = submit_player_drop(card_data, target_location)
	if command.status in [PlayerCommand.Status.QUEUED, PlayerCommand.Status.EXECUTING]:
		await command.settled

func _canPlayCard(source_zone: GameZone.e) -> bool:
	"""Check if cards can be played from this zone"""
	return runtime._canPlayCard(source_zone)

func tryPlayCard(card_data: CardData, destination_zone: GameZone.e = GameZone.e.UNKNOWN, pre_selections: MatchSelections.CardPlaySelections = null, pay_cost = true) -> bool:
	return await casting.play(card_data, destination_zone, pre_selections, pay_cost)

func _default_combat_zone_for_opponent_card(cardData: CardData) -> GameZone.e:
	return runtime._default_combat_zone_for_opponent_card(cardData)

func _executeCardPlay(cardData: CardData, spell_targets: Array[CardData],
		destination_zone: GameZone.e = GameZone.e.UNKNOWN, context: ResolutionContext = null,
		spell_source_targets: Array[CardData] = []) -> OperationResult:
	return await runtime._executeCardPlay(cardData, spell_targets, destination_zone, context,
		spell_source_targets)

func _resolve_permanent_play(card: CardData, destination: GameZone.e, source: CardData, context: ResolutionContext) -> OperationResult:
	return await runtime._resolve_permanent_play(card, destination, source, context)

func _executeSpellWithTargets(cardData: CardData, targets: Array[CardData], resolution_context: ResolutionContext = null) -> OperationResult:
	return await runtime._executeSpellWithTargets(cardData, targets, resolution_context)

func _executeSpellEffectWithTargets(cardData: CardData, effect_type: EffectType.Type, effect_parameters: Dictionary, targets: Array) -> OperationResult:
	return await runtime._executeSpellEffectWithTargets(cardData, effect_type, effect_parameters, targets)

func drawCard(howMany: int = 1, player = true, cause: String = "System", source: CardData = null, lineage: Array = [], owner_role: String = "") -> Dictionary:
	return await runtime.drawCard(howMany, player, cause, source, lineage, owner_role)

func drawLieutenantCards(lieutenant: LieutenantData, howMany: int = 3):
	return await runtime.drawLieutenantCards(lieutenant, howMany)

func resolveCombats():
	await combat.resolve_all()

func resolve_unresolved_combats():
	await combat.resolve_unresolved()

func declare_attackers_for_zone(combat_zone_enum: GameZone.e) -> void:
	var command: PlayerCommand = submit_player_combat(combat_zone_enum)
	if command.status in [PlayerCommand.Status.QUEUED, PlayerCommand.Status.EXECUTING]:
		await command.settled

func resolve_combat_for_zone(combat_zone_enum: GameZone.e):
	await combat.resolve_combat(combat_zone_enum)

func reset_all_card_turn_tracking():
	return runtime.reset_all_card_turn_tracking()


func _get_all_player_card_data() -> Array[CardData]:
	return runtime._get_all_player_card_data()

func _get_target_zone(target_location: Node3D) -> GameZone.e:
	"""Both visual rows target the same authoritative physical battlefield."""
	if not target_location:
		return GameZone.e.UNKNOWN
	
	if target_location is CombatZone:
		# Bare CombatZone hit - default to the player's Camp at this location
		var zone_index = game_view.get_combat_zones().find(target_location)
		if zone_index >= 0:
			return GameZone.battlefield_zone_for(zone_index, true)
		return GameZone.e.UNKNOWN
	elif target_location is GridContainer3D:
		var parent = target_location.get_parent()
		if parent is CombatZone:
			var combat_zone = parent as CombatZone
			var zone_index = game_view.get_combat_zones().find(combat_zone)
			if zone_index >= 0:
				return GameZone.battlefield_zone_for(zone_index,
					target_location == combat_zone.ally_side or target_location == combat_zone.ally_camp)
		return GameZone.e.UNKNOWN
	elif target_location == game_view.player_hand:
		return GameZone.e.HAND_PLAYER
	else:
		return GameZone.e.UNKNOWN
	
func resolveCombatInZone(combat_zone: GameZone.e):
	await combat.resolve_encounter(combat_zone)

func get_creatures_in_front(card_data: CardData) -> Array[CardData]:
	return combat.get_creatures_in_front(card_data)

func _apply_damage_to_location(damage: int, is_player_damage: bool, combatZone: CombatZone):
	outcomes.apply_location_damage(damage, is_player_damage, combatZone)

func _handle_location_captured(combatZone: CombatZone, captured_by_player: bool) -> void:
	await outcomes.capture(combatZone, captured_by_player)


func resolveStateBasedAction():
	await runtime.resolveStateBasedAction()

func request_state_based_actions() -> void:
	resolution.request_state_checks()

func _apply_state_based_actions() -> void:
	await runtime._apply_state_based_actions()

func _finish_combat(won: bool) -> void:
	outcomes.finish(won)

func _record_combat_result(won: bool) -> String:
	return outcomes.record_result(won)

func _change_scene_after_combat(destination: String) -> void:
	if _combat_navigation_complete:
		return
	_combat_destination = destination
	if is_instance_valid(_combat_transition_retry):
		_combat_transition_retry.disabled = true
	var result: Error = scene_transition.call(destination) if scene_transition.is_valid() \
		else get_tree().change_scene_to_file(destination)
	if result != OK:
		push_error("Game: could not leave combat: %s" % error_string(result))
		_show_combat_transition_error(result)
		return
	_combat_navigation_complete = true
	if is_instance_valid(_combat_transition_overlay):
		_combat_transition_overlay.hide()

func _retry_combat_transition() -> void:
	# Do not call finish() or record_result(): the outcome is already committed.
	_change_scene_after_combat(_combat_destination)

func _show_combat_transition_error(result: Error) -> void:
	if not is_instance_valid(_combat_transition_overlay):
		_combat_transition_overlay = CanvasLayer.new()
		_combat_transition_overlay.name = "CombatTransitionRecovery"
		_combat_transition_overlay.layer = 100
		add_child(_combat_transition_overlay)
		var background: ColorRect = ColorRect.new()
		background.color = Color(0.0, 0.0, 0.0, 0.9)
		background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		_combat_transition_overlay.add_child(background)
		var center: CenterContainer = CenterContainer.new()
		center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		_combat_transition_overlay.add_child(center)
		var layout: VBoxContainer = VBoxContainer.new()
		center.add_child(layout)
		_combat_transition_error = Label.new()
		_combat_transition_error.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		layout.add_child(_combat_transition_error)
		_combat_transition_retry = Button.new()
		_combat_transition_retry.text = "Retry navigation"
		_combat_transition_retry.pressed.connect(_retry_combat_transition)
		layout.add_child(_combat_transition_retry)
	var target: String = "Adventure" if _combat_destination == "res://adventure/adventure_ui.tscn" else "the main menu"
	_combat_transition_error.text = "Combat finished. Could not open %s (%s).\nYour result is kept. Retry to continue." % [
		target, error_string(result)]
	_combat_transition_overlay.show()
	_combat_transition_retry.disabled = false
	_combat_transition_retry.grab_focus()

func _exit_tree() -> void:
	if game_data.fight_wins_changed.is_connected(_on_cast_costs_changed):
		game_data.fight_wins_changed.disconnect(_on_cast_costs_changed)
	if game_data.cast_cost_discounts_changed.is_connected(_on_cast_costs_changed):
		game_data.cast_cost_discounts_changed.disconnect(_on_cast_costs_changed)
	cancel_player_commands()
	runtime.shutdown()
	outcomes.disconnect_presentation()

func _refill_decks_at_end_of_turn():
	decks.refill_at_end_of_turn()

func replenish_deck_zone(zone_name: GameZone.e, copies: int = 1):
	decks.replenish(zone_name, copies)

func add_consumables_to_deck_zone(zone_name: GameZone.e) -> void:
	decks.add_consumables(zone_name)
	
func opponentMainOne():
	if opponent_ai:
		await opponent_ai.execute_main_phase()
	else:
		print("⚠️ OpponentAI not initialized")

static var objectCount = 0
static func getObjectCountAndIncrement():
	objectCount +=1
	return objectCount-1

func getCardZone(card: Card) -> GameZone.e:
	"""Legacy method - prefer using game_data.get_card_zone(card_data) for MVC compliance"""
	if card and card.cardData:
		return game_data.get_card_zone(card.cardData)
	return GameZone.e.UNKNOWN

func get_highlight_manager() -> HighlightManager:
	return highlightManager

func connect_card_to_highlight_manager(card: Card):
	if highlightManager:
		highlightManager.connect_to_card_animator(card)

# Game Data Access Functions
func get_game_data() -> GameData:
	"""Get the current game data"""
	return game_data

func is_game_over() -> bool:
	"""Check if the game is over (player defeated)"""
	return game_data and game_data.is_player_defeated()

# Graveyard Helper Functions
func get_player_graveyard() -> Graveyard:
	"""Get the player's graveyard"""
	return game_view.get_graveyard(true)

func get_opponent_graveyard() -> Graveyard:
	"""Get the opponent's graveyard"""
	return game_view.get_graveyard(false)

func get_graveyard_for_controller(is_player_controlled: bool) -> Graveyard:
	"""Get the appropriate graveyard for a card based on its controller"""
	return GameUtility.get_graveyard_for_controller(self, is_player_controlled)

func get_cards_in_player_graveyard() -> Array[CardData]:
	"""Get all cards in the player's graveyard"""
	return GameUtility.get_cards_in_graveyard(self, true)

func get_cards_in_opponent_graveyard() -> Array[CardData]:
	"""Get all cards in the opponent's graveyard"""
	return GameUtility.get_cards_in_graveyard(self, false)

func highlightCastableCards():
	"""Check cards in hand and extra deck for castability and update their display"""
	
	if highlightManager:
		highlightManager.onHighlight()
	
	# Update extra deck outline based on castable cards
	_updateExtraDeckOutline()

func _updateExtraDeckOutline():
	"""Update extra deck outline visibility based on whether there are castable cards"""
	var has_castable_cards = false
	
	for slot: ExtraDeckSlot in game_data.get_extra_deck_slots():
		if slot.refresh_remaining == 0 and not slot.casting and runtime.payment.isCardDataCastable(slot.template):
			has_castable_cards = true
			break
	
	game_view.update_extra_deck_outline(has_castable_cards)


func _toggleExtraDeckView():
	var extra_hand_shown = game_view.toggle_extra_deck_view()
	if extra_hand_shown:
		setActiveHand(game_view.extra_hand)
		await game_view.arrange_extra_deck_hand(game_data.get_extra_deck_slots())
	else:
		setActiveHand(game_view.player_hand)

func cancelSelection():
	prompts.cancel()

func _refresh_interaction_highlights() -> void:
	if is_inside_tree() and not is_queued_for_deletion():
		highlightCastableCards()

func _on_cast_costs_changed() -> void:
	if highlightManager and not selection_manager.is_selecting():
		highlightManager.refresh_cost_dependencies()

func _on_focus_battlefield(index: int):
	if playerControlLock.isLocked():
		return
	game_view.set_battlefield_focus(index)

func _on_right_click(target: Node3D):
	"""Handle right-click on a card or container"""
	# Check if we're in a selection process
	if selection_manager.is_selecting():
		var casting_card = selection_manager.get_casting_card()
		
		# If right-clicked on the casting card, cancel the selection
		if casting_card:
			cancelSelection()
			return
	
	# Check if target is a CardContainer
	if target is CardContainer:
		game_view.show_container_visualizer(target as CardContainer)
	elif target is Card:
		var card := target as Card
		print("🖱️ Right-clicked ", card.cardData.cardName if card.cardData else "unknown card", " at ", card.get_path())
		# Normal right-click behavior (show popup)
		showCardPopup(card)
	elif target == null:
		# Clicked on nothing - hide popups
		game_view.hide_container_visualizer()

func tryActivateAbility(card: Card) -> bool:
	if not is_instance_valid(card) or not card.cardData:
		return false
	if card.cardData.activated_abilities.is_empty():
		return false
	var command: PlayerCommand = submit_player_activation(card.cardData, card.cardData.activated_abilities[0])
	if command.status in [PlayerCommand.Status.QUEUED, PlayerCommand.Status.EXECUTING]:
		await command.settled
	return command.status == PlayerCommand.Status.COMPLETED

func submit_player_activation(card: CardData, ability: ActivatedAbility) -> PlayerCommand:
	var command := PlayerCommand.new()
	command.kind = PlayerCommand.Kind.ACTIVATE
	command.card = card
	command.ability = ability
	if card:
		command.source_zone = card.current_zone
		command.source_revision = card.zone_revision
	return submit_player_action(command)

func submit_player_combat(zone: GameZone.e) -> PlayerCommand:
	var command := PlayerCommand.new()
	command.destination = zone
	var index: int = GameZone.location_index_of(zone)
	if GameZone.is_camp_zone(zone) or GameZone.is_combat_zone(zone):
		command.destination = GameZone.battlefield_zone_for(index, GameZone.is_player_zone(zone))
	var location: CombatLocationData = game_data.get_combat_location(index) if index >= 0 else null
	command.kind = PlayerCommand.Kind.DECLARE_ATTACKERS if location and not location.isCombatStarted else PlayerCommand.Kind.RESOLVE_COMBAT
	if command.kind == PlayerCommand.Kind.DECLARE_ATTACKERS and index >= 0:
		command.formation = game_view.begin_formation_submission(index, command)
		command.settled.connect(func() -> void:
			if not is_instance_valid(game_view) or game_view.is_queued_for_deletion() \
					or game_view.get_formation_draft(index).command != command:
				return
			var result: Dictionary = command.formation_result
			if result.is_empty():
				result = {"status": "CANCELLED", "reason": command.reason}
			game_view.handle_formation_result(index, result, false), CONNECT_ONE_SHOT)
	return submit_player_action(command)

func submit_player_end_turn() -> PlayerCommand:
	var command := PlayerCommand.new()
	command.kind = PlayerCommand.Kind.END_TURN
	return submit_player_action(command)

func _on_left_click(objectUnderMouse):
	if interactions.current() and interactions.current().kind == InteractionCoordinator.Kind.PLACEMENT:
		return
	if selection_manager.is_selecting():
		if objectUnderMouse is Card:
			selection_manager.handle_card_click(objectUnderMouse)
		return
	if objectUnderMouse is Card:
		var card = objectUnderMouse as Card
		await tryActivateAbility(card)
	elif objectUnderMouse is ResolveFightButton:
		# Convert CombatZone to GameZone.e
		var combat_zone_view = objectUnderMouse.get_parent() as CombatZone
		var zone_index = game_view.get_combat_zones().find(combat_zone_view)
		if zone_index >= 0:
			var combat_zone_enum: GameZone.e = GameZone.battlefield_zone_for(zone_index, true)
			var command: PlayerCommand = submit_player_combat(combat_zone_enum)
			if command.status in [PlayerCommand.Status.QUEUED, PlayerCommand.Status.EXECUTING]:
				await command.settled
	elif objectUnderMouse == game_view.extra_deck:
		_toggleExtraDeckView()

func _on_main_action_button_pressed():
	"""Handle main action button press - delegates based on state"""
	if selection_manager.is_selecting():
		selection_manager.validate_selection()
	else:
		submit_player_end_turn()

func showCardPopup(card: Card):
	"""Show popup for a card"""
	
	# Use the shared popup system with enlarged mode and left-side positioning
	if player_control.card_popup_manager and player_control.card_popup_manager.has_method("show_card_popup"):
		var popup_position = _calculate_game_popup_position()
		player_control.card_popup_manager.show_card_popup(card, popup_position, CardPopupManager.DisplayMode.ENLARGED)

func _calculate_game_popup_position() -> Vector2:
	"""Calculate the position for card popup in game view (left side of screen)"""
	return GameUtility._calculate_game_popup_position(self)

# Check if a card matches the selection requirement
func _card_matches_requirement(card: Card, requirement: Dictionary) -> bool:
	return GameUtility._card_matches_requirement(card, requirement)

func choose_card(items: Array[CardData], dismissible: bool, source: CardData) -> Variant:
	return await runtime.choose_card(items, dismissible, source)

func start_card_selection(request: SelectionRequest):
	return await runtime.select_cards(request)

func _matches_card_filter(filter: String, possible_cards: Array[CardData] = [], source_card: CardData = null) -> Array[CardData]:
	var pool: Array[CardData] = possible_cards if not possible_cards.is_empty() else game_data.get_cards_in_play()
	return CardFilter.select(filter, pool, source_card)

func _getSpellTargetsIfRequired(card_data: CardData, preselected_targets: Array[CardData] = []) -> MatchSelections.TargetBindings:
	return await casting.select_spell_targets(card_data, preselected_targets)

func tryPayAndSelectsForCardPlay(card_data: CardData, selection_data: MatchSelections.CardPlaySelections, pay_cost: bool = true, destination_zone: GameZone.e = GameZone.e.UNKNOWN, context: ResolutionContext = null) -> OperationResult:
	return await casting.pay_and_play(card_data, selection_data, pay_cost, destination_zone, context)

func getControllerCards(playerSide = true) -> Array[Card]:
	"""Get all cards the player currently controls (in play)"""
	return GameUtility.getControllerCards(self, playerSide)

func exchange_card_positions_in_combat(card1_data: CardData, card2_data: CardData) -> bool:
	return combat.exchange_positions(card1_data, card2_data)

func trigger_phase(phase_name: String):
	await turns.trigger_phase(phase_name)

func resolve_effect(effect: Effect, parameters: Dictionary, source: CardData) -> OperationResult:
	return await resolution.resolve_effect(effect, parameters, source)

func resolve_queue():
	await resolution.resolve_queue()

func defer_countdown_sacrifice(card_data: CardData, context: ResolutionContext) -> void:
	resolution.defer_countdown_sacrifice(card_data, context)

func emit_game_event(event_type: TriggeredAbility.GameEventType, card_data, event_context: Dictionary = {}):
	"""Emit a game event signal - abilities listening to this event will add themselves to the trigger queue"""
	await runtime.emit_game_event(event_type, card_data, event_context)

func _dispatch_game_event(event_type: TriggeredAbility.GameEventType, card_data, event_context: Dictionary = {}) -> void:
	return runtime._dispatch_game_event(event_type, card_data, event_context)
