extends Node3D
class_name Game

const OpponentAIScript = preload("res://Game/scripts/OpponentAI.gd")
const RestGameEffectScript = preload("res://Shared/scripts/Abilities/Effects/RestGameEffect.gd")
const GameEventScript = preload("res://Shared/scripts/Abilities/Events/GameEvent.gd")

# Game event signals for triggered abilities to listen to
signal card_entered_play(card_data: CardData)
signal card_died(card_data: CardData)
signal attack_declared(combat_zone: CombatZone)
signal spell_cast(card_data: CardData)
signal beginning_of_turn(card_data: CardData)
signal between_turns()
signal end_of_turn(card_data: CardData)
signal end_of_turn_cleanup()  # Fires after end_of_turn for cleanup (remove temporary effects, orphaned abilities)
signal card_drawn(card_data: CardData, event_context: Dictionary)
signal card_changed_zones(card_data: CardData, from_zone: GameZone.e, to_zone: GameZone.e)
signal strike(card_data: CardData)
signal card_channeled(card_data: CardData)
signal end_of_combat(card_data: CardData, zone: GameZone.e)
signal opponent_turn_ended()  # Fires after the opponent AI completes its main phase
signal before_strike(card_data: CardData, zone: GameZone.e)
signal card_rested(card_data: CardData)  # A creature rests in its location's camp
signal card_healed(card_data: CardData, event_context: Dictionary)
signal damage_dealt(card_data: CardData, event_context: Dictionary)
signal countdown_reached_zero(card_data: CardData)  # A Countdown card's charge counter reached zero

# Controller references (MVC: Controller layer)
@onready var player_control: PlayerControl = $GameView/playerControl
@onready var selection_manager: SelectionManager = $GameView/SelectionManager

# Trigger queue for managing triggered abilities
var event_resolver: EventResolver = EventResolver.new()
var trigger_queue: ResolvableQueue = ResolvableQueue.new()
var is_resolving_triggers: bool = false:
	set(value):
		is_resolving_triggers = value
		schedule_player_commands()
var effect_resolution_depth: int = 0:
	set(value):
		effect_resolution_depth = value
		schedule_player_commands()
var event_batch_depth: int = 0:
	set(value):
		event_batch_depth = value
		schedule_player_commands()
var state_based_actions_pending: bool = false
var is_checking_state_based_actions: bool = false:
	set(value):
		is_checking_state_based_actions = value
		schedule_player_commands()
var state_based_defer_depth: int = 0:
	set(value):
		state_based_defer_depth = value
		schedule_player_commands()
var countdown_sacrifices: Array[GameEventScript] = []
var combat_finished: bool = false

# Orphaned abilities - triggered abilities not attached to any card (e.g., delayed effects)
# These persist independently and clean up after resolution
var orphaned_abilities: Array[TriggeredAbility] = []

# MVC Architecture
var game_data: GameData  # Model: Single source of truth for game state
@onready var game_view: GameView = $GameView  # View: Manages all visual representations

var doStartGame = true

# Opponent AI system
var opponent_ai: OpponentAI

# Player control system
var playerControlLock:PlayerControlLock = PlayerControlLock.new()
var interactions := InteractionCoordinator.new()
signal player_command_settled(command: PlayerCommand)
var pending_player_commands: Array[PlayerCommand] = []
var _executing_player_command: PlayerCommand
var _player_execution_permit: PlayerCommand.ExecutionPermit
var _command_drain_scheduled: bool = false
var _commands_stopped: bool = false
var highlightManager: HighlightManager

# Active hand for PlayerControl
var activeHand: CardHand

var current_casting_card: Card:
	get:
		return interactions.casting_card()

# Tracks the most recently drafted card (for follow-up effects like ReduceCost)
var last_drafted_card: CardData = null

# Card library loaded from files
var loaded_card_data: Array[CardData] = []

func setActiveHand(hand: CardHand):
	"""Set the active hand that PlayerControl will use"""
	activeHand = hand
	player_control.activeHand = hand

func createCardDatas(card_data_templates: Array[CardData], destination_zone: GameZone.e, player_owned: bool) -> Array[CardData]:
	var new_cards: Array[CardData] = []
	for c in card_data_templates:
		var new_card_data = createCardData(c, destination_zone, player_owned)
		if new_card_data != null:
			new_cards.push_back(new_card_data)
	return new_cards
	
func createCardData(card_data_template: CardData, destination_zone: GameZone.e, player_owned: bool) -> CardData:
	"""Create a new CardData by duplicating a template and registering its abilities to game signals"""
	if destination_zone == GameZone.e.UNKNOWN:
		push_error("createCardData: destination_zone cannot be UNKNOWN")
		return null
	var new_card_data = CardLoaderAL.duplicateCardScript(card_data_template)
	new_card_data.playerOwned = player_owned
	new_card_data.playerControlled = player_owned
	
	# Add to zone first
	game_data.add_card_to_zone(new_card_data, destination_zone)
	
	# Create view
	game_view.create_card_view(new_card_data, destination_zone)
	
	# Subscribe to game signals (registers triggered abilities, applies static/replacement abilities)
	# For battlefield zones, this will properly register all abilities
	new_card_data.subscribe_to_game_signals(self)
	
	return new_card_data

func _ready() -> void:
	interactions.changed.connect(schedule_player_commands)
	playerControlLock.changed.connect(schedule_player_commands)
	game_view.blocking_presentation_changed.connect(schedule_player_commands)
	# Initialize MVC architecture
	# Model: Game state and data
	game_data = GameData.new()
	if AdventureRunAL.state and AdventureRunAL.state.phase == AdventureRunState.Phase.IN_COMBAT:
		game_data.player_life.setValue(AdventureRunAL.state.life)
	
	# View: Visual representation (loaded from scene)
	game_view.setup()
	
	# Setup UI connections
	game_view.setup_ui_connections(game_data, _on_main_action_button_pressed, func(): game_view.show_admin_console())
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
		game_data.opponentDeckList.deck_cards = _build_default_opponent_deck()
		# TODO: Replace with encounter selection once one exists; Necromancer is the only encounter for now.
		var encounter_path: String = AdventureRunState.ENCOUNTER_PATH
		game_data.encounter_deck_list = EncounterDeckList.load_from_file(encounter_path)
		# Register persistent archetype abilities
		ArchetypeEffectLibrary.create_and_register(DeckConfigAL.current_archetype_id, self)
	else:
		# No deck configuration - leave empty (for tests)
		print("⚠️ No deck configuration found - decks will be empty")
	
	highlightManager = HighlightManager.new(self)
	
	for cz in game_view.get_combat_zones():
		var data = CombatLocationData.new(cz)
		game_data.combatLocationDatas.push_back(data)
	
	# Initialize opponent AI
	opponent_ai = OpponentAIScript.new(self)
	
	# Set up payment manager context
	CardPaymentManagerAL.set_game_context(self)
	
	# Initialize selection manager
	selection_manager.container_visualizer = game_view.container_visualizer
	selection_manager.selection_started.connect(player_control.cancel_player_drag)
	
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
	# MVC Pattern: Populate both Model (GameData) and View (containers)
	replenish_deck_zone(GameZone.e.DECK_PLAYER, 2)
	add_consumables_to_deck_zone(GameZone.e.DECK_PLAYER)
	game_data.get_cards_in_zone(GameZone.e.DECK_PLAYER).shuffle()
	
	replenish_deck_zone(GameZone.e.EXTRA_DECK_PLAYER)
	
	replenish_deck_zone(GameZone.e.DECK_OPPONENT)
	add_consumables_to_deck_zone(GameZone.e.DECK_OPPONENT)
	game_data.get_cards_in_zone(GameZone.e.DECK_OPPONENT).shuffle()
	
	replenish_deck_zone(GameZone.e.DECK_AGGRO)
	add_consumables_to_deck_zone(GameZone.e.DECK_AGGRO)
	game_data.get_cards_in_zone(GameZone.e.DECK_AGGRO).shuffle()
	
	replenish_deck_zone(GameZone.e.DECK_CONTROL)
	add_consumables_to_deck_zone(GameZone.e.DECK_CONTROL)
	game_data.get_cards_in_zone(GameZone.e.DECK_CONTROL).shuffle()
	
	replenish_deck_zone(GameZone.e.DECK_COMBO)
	add_consumables_to_deck_zone(GameZone.e.DECK_COMBO)
	game_data.get_cards_in_zone(GameZone.e.DECK_COMBO).shuffle()

func _build_default_opponent_deck() -> Array[CardData]:
	# TODO: Replace with OpponentData system
	var cards: Array[CardData] = []
	for card_name in ["Grave Whisperer", "Opp1", "Opp2", "Opp3"]:
		var card = CardLoaderAL.getCardByName(card_name)
		if card:
			cards.append(card)
	return cards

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
	var command_lock: PlayerControlLock.Lock = playerControlLock.addLock()
	await _run_turn_start(skipFirstTurn)
	playerControlLock.removeLock(command_lock)

func _run_turn_start(skipFirstTurn: bool) -> void:
	if is_gameplay_cancelled():
		return
	# Start a new turn (increases danger level via SignalInt)
	if !skipFirstTurn:
		await resolve_unresolved_combats()
		if is_gameplay_cancelled():
			return
		# Trigger end of turn phase (cards will clean up their own temporary effects)
		await trigger_phase("EndOfTurn")
		if is_gameplay_cancelled():
			return
		_refill_decks_at_end_of_turn()
		await trigger_phase("BetweenTurns")
		if is_gameplay_cancelled():
			return
		game_data.start_new_turn()
		reset_all_card_turn_tracking()
		# Untap all player cards at start of turn
		untap_all_player_cards()
		game_data.reset_combat_resolution_flags()
		# Trigger beginning of turn phase
		await trigger_phase("BeginningOfTurn")
		if is_gameplay_cancelled():
			return
		await drawCard(3, true, "TurnStart")
		if is_gameplay_cancelled():
			return
	# Each Lieutenant draws its own hand for the turn
	for lieutenant in game_data.lieutenant_datas:
		await drawLieutenantCards(lieutenant, 3)
		if is_gameplay_cancelled():
			return
	game_data.setOpponentGold()
	if is_gameplay_cancelled():
		return
	await opponent_ai.execute_main_phase()
	if is_gameplay_cancelled():
		return
	opponent_turn_ended.emit()
	if is_gameplay_cancelled():
		return
	await resolve_queue()

func is_gameplay_cancelled() -> bool:
	return _commands_stopped or interactions.is_stopped()

func execute_move_card(cardData: CardData, destination_zone: GameZone.e, origin_zone_enum: GameZone.e = GameZone.e.UNKNOWN, index: int = -1, cause: String = "Move", source: CardData = null, context: ResolutionContext = null) -> bool:
	var result: OperationResult = await _resolve_card_movement(cardData, destination_zone, origin_zone_enum, index, cause, source, context)
	return cardData in result.affected_cards

func _resolve_card_movement(cardData: CardData, destination_zone: GameZone.e, origin_zone_enum: GameZone.e = GameZone.e.UNKNOWN, index: int = -1, cause: String = "Move", source: CardData = null, context: ResolutionContext = null) -> OperationResult:
	if not cardData:
		push_error("execute_move_card: cardData is required")
		return OperationResult.new(OperationResult.Status.FAILED)
	var origin_zone: GameZone.e = origin_zone_enum if origin_zone_enum != GameZone.e.UNKNOWN else game_data.get_card_zone(cardData)
	var parameters: Dictionary = {
		"Targets": [cardData], "OriginZone": origin_zone, "DestinationZone": destination_zone,
		"Index": index, "Cause": cause, "dying_card": cardData, "from_zone": origin_zone
	}
	if context:
		parameters["ResolutionContext"] = context
		parameters["eventOwner"] = context.event_owner
		parameters["eventOwnerRole"] = context.owner_role
	var event = GameEventScript.new(EffectType.Type.MOVE_CARD, parameters, source)
	await event_resolver.resolve(event, self, context.lineage if context else [])
	return event.result

func apply_card_movement(cardData: CardData, destination_zone: GameZone.e, origin_zone: GameZone.e, index: int = -1, defer_draw_view: bool = false) -> bool:
	# MVC Pattern: Update Model first (add to zone array), then animate View
	if game_data.move_card(cardData, destination_zone, index) < 0:
		push_error("apply_card_movement: could not move " + cardData.cardName)
		return false
	if GameZone.is_in_play(origin_zone) and not GameZone.is_in_play(destination_zone):
		_expire_damage_redirections_for(cardData)
	if defer_draw_view:
		return true
	
	# Get origin zone node for signal emissions
	var origin_zone_node = game_view.get_zone_container(origin_zone)
	
	# Route to specific movement handlers for animations and triggers
	# Check for specific zone transition patterns
	if (origin_zone == GameZone.e.DECK_PLAYER and destination_zone == GameZone.e.HAND_PLAYER) or \
	   (origin_zone == GameZone.e.DECK_COMMANDER and destination_zone == GameZone.e.HAND_COMMANDER):
		await _move_deck_to_hand(cardData, origin_zone, destination_zone)
	elif GameZone.is_combat_zone(destination_zone) and not GameZone.is_combat_zone(origin_zone):
		await _move_base_to_combat(cardData, destination_zone, index, origin_zone)
	elif GameZone.is_battlefield_zone(destination_zone):
		await _move_to_battlefield(cardData, destination_zone, origin_zone)
	elif destination_zone == GameZone.e.GRAVEYARD_PLAYER or destination_zone == GameZone.e.GRAVEYARD_OPPONENT:
		await _move_to_graveyard(cardData, destination_zone, origin_zone)
	else:
		await _move_generic(cardData, destination_zone, origin_zone, origin_zone_node)
	
	return true


func check_effect_condition(condition: String, source_card_data: CardData) -> bool:
	"""Check if an effect condition is met (Controller method)
	
	Args:
		condition: Condition string (e.g., "IfAlive", "IfTapped")
		source_card_data: The card executing the effect
	
	Returns:
		bool: True if condition is met, false otherwise
	"""
	match condition:
		"IfAlive":
			# Check if source card is in play using GameData (Model) - headless-safe
			var source_zone = game_data.get_card_zone(source_card_data)
			if not GameZone.is_in_play(source_zone):
				print("⚠️ ", source_card_data.cardName, " is not alive (zone: ", GameZone.e.keys()[source_zone], "), condition not met")
				return false
			return true
		"":
			# No condition - always passes
			return true
		_:
			push_warning("Unknown effect condition: ", condition)
			return true  # Unknown conditions default to passing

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

func unregister_card_abilities(card_data: CardData) -> void:
	_expire_damage_redirections_for(card_data)
	for ability: TriggeredAbility in card_data.triggered_abilities:
		ability.unregister_from_game(self)
	for ability: ActivatedAbility in card_data.activated_abilities:
		ability.unregister_from_game(self)
	for ability: StaticAbility in card_data.static_abilities:
		ability.remove_from_game(self)
	for ability: ReplacementAbility in card_data.replacement_abilities:
		ability.remove_from_game(self)
	card_data.unsubscribe_from_game_signals(self)

func _expire_damage_redirections_for(card_data: CardData) -> void:
	var redirect_script: Script = preload("res://Shared/scripts/Abilities/ReplacementEffects/RedirectDamageReplacement.gd")
	for replacement: ReplacementEffect in ReplacementEffectRegistry._replacement_effects.duplicate():
		if is_instance_of(replacement, redirect_script) and (replacement.source_card_data == card_data or replacement.protected_card.get_ref() == card_data):
			replacement.expire()

func _move_deck_to_hand(card_data: CardData, origin_zone: GameZone.e, dest_zone: GameZone.e):
	"""Handle deck to hand animation; the movement event carries the draw notification"""
	# Note: GameData already updated by execute_move_card
	
	# View: Animate deck to hand
	await game_view.animate_deck_to_hand(card_data, dest_zone)
	
func _move_to_battlefield(card_data: CardData, dest_zone: GameZone.e, origin_zone: GameZone.e = GameZone.e.UNKNOWN):
	"""Handle any zone to Camp - entering play, or retreating from combat back to Camp (MVC pattern)"""
	# Note: GameData already updated by execute_move_card
	var entering_play = not GameZone.is_in_play(origin_zone)
	
	# View: Animate to Camp (GameView handles card creation, parenting, and positioning)
	await game_view.animate_card_to_battlefield(card_data, dest_zone)
	
	if not entering_play:
		# Card was already in play (e.g. retreating from combat) - no re-entry triggers
		return
	
	# Trigger card entered play
	await emit_game_event(TriggeredAbility.GameEventType.CARD_ENTERED_PLAY, card_data)
	
	# Apply static and replacement abilities
	for ability in card_data.static_abilities:
		ability.apply_to_game(self)
	for ability in card_data.replacement_abilities:
		ability.apply_to_game(self)

func _move_to_graveyard(card_data: CardData, dest_zone: GameZone.e, origin_zone: GameZone.e):
	"""Handle battlefield/anywhere to graveyard - death (MVC pattern)"""
	# Note: GameData already updated by execute_move_card
	
	# View: Animate to graveyard
	var dest = game_view.get_zone_container(dest_zone)
	if not dest:
		push_error("_move_to_graveyard: Could not find graveyard container")
		return
	
	await game_view.animate_card_to_graveyard(card_data, dest_zone)
	
	# Remove battlefield abilities if leaving battlefield
	var from_battlefield = GameZone.is_in_play(origin_zone)
	
	if from_battlefield:
		# Trigger card died BEFORE unregistering so self-death triggers can fire
		emit_game_event(TriggeredAbility.GameEventType.CARD_DIED, card_data)
		
		for ability in card_data.triggered_abilities:
			ability.unregister_from_game(self)
		for ability in card_data.activated_abilities:
			ability.unregister_from_game(self)
		for ability in card_data.static_abilities:
			ability.remove_from_game(self)
		for ability in card_data.replacement_abilities:
			ability.remove_from_game(self)
	
	# Unsubscribe from game signals
	card_data.unsubscribe_from_game_signals(self)
	
	# Clean up Card view
	game_view.destroy_card_view(card_data)

func _move_base_to_combat(card_data: CardData, destination_zone: GameZone.e, targetPosition: int, origin_zone: GameZone.e):
	"""Handle entering combat - from the player's battlefield (attack) or directly from hand/effects
	(opponent cards have no battlefield staging area, so they enter combat directly)
	
	Args:
		card_data: The card to move
		destination_zone: The combat zone enum the card is moving to
		targetPosition: The index position in the combat zone array
		origin_zone: The zone the card is moving from
	
	The card has already been added to the zone array by execute_move_card.
	"""
	var entering_play = not GameZone.is_in_play(origin_zone)
	
	# View: Animate to combat (await the animation)
	await game_view.animate_card_to_combat(card_data, destination_zone, targetPosition)
	
	# Emit zone change signal
	card_changed_zones.emit(card_data, origin_zone, destination_zone)
	
	if entering_play:
		# Card skipped the battlefield entirely (e.g. opponent creature) - trigger entered-play here instead
		await emit_game_event(TriggeredAbility.GameEventType.CARD_ENTERED_PLAY, card_data)
		for ability in card_data.static_abilities:
			ability.apply_to_game(self)
		for ability in card_data.replacement_abilities:
			ability.apply_to_game(self)

func _move_generic(card_data: CardData, dest_zone: GameZone.e, origin_zone: GameZone.e, origin_zone_node: Node):
	"""Handle any other zone transitions with generic animation (MVC pattern)"""
	var dest = game_view.get_zone_container(dest_zone)
	if not dest:
		push_error("_move_generic: Could not find destination container")
		return

	if not dest is CardContainer and not dest is CardHand:
		push_error("_move_generic: Unsupported destination type: " + str(dest.get_class()))
		return
	await game_view.move_card_to_zone(card_data, dest_zone)
	
	var from_battlefield = GameZone.is_in_play(origin_zone)
	
	if from_battlefield:
		for ability in card_data.static_abilities:
			ability.remove_from_game(self)
		for ability in card_data.replacement_abilities:
			ability.remove_from_game(self)
	
	var dest_node = game_view.get_zone_container(dest_zone)
	card_changed_zones.emit(card_data, origin_zone_node, dest_node)

func can_player_issue_commands() -> bool:
	if playerControlLock.isLocked() or interactions.is_busy() or interactions.is_stopped():
		return false
	if is_resolving_triggers or effect_resolution_depth > 0 or event_batch_depth > 0 or is_checking_state_based_actions:
		return false
	return true

func has_pending_player_command(card: CardData) -> bool:
	if _executing_player_command and _executing_player_command.card == card:
		return true
	for command: PlayerCommand in pending_player_commands:
		if command.card == card and command.status == PlayerCommand.Status.QUEUED:
			return true
	return false

func can_player_prepare_command(card: CardData) -> bool:
	if not _is_player_command_source_available(card):
		return false
	var zone: GameZone.e = game_data.get_card_zone(card)
	return (zone != GameZone.e.HAND_PLAYER or activeHand == game_view.player_hand) \
		and (zone != GameZone.e.EXTRA_DECK_PLAYER or activeHand == game_view.extra_hand)

func _is_player_command_source_available(card: CardData) -> bool:
	if _commands_stopped or interactions.is_stopped() or selection_manager.is_selecting():
		return false
	if not is_instance_valid(card) or not card.playerControlled or has_pending_player_command(card):
		return false
	var zone: GameZone.e = game_data.get_card_zone(card)
	if GameZone.is_in_play(zone):
		return not card.is_tapped()
	return zone in [GameZone.e.HAND_PLAYER, GameZone.e.EXTRA_DECK_PLAYER]

func submit_player_drop(card: CardData, target: Node3D) -> PlayerCommand:
	var command := PlayerCommand.new()
	command.card = card
	if not is_instance_valid(card):
		push_error("Game: cannot queue a drop without a card")
		command.finish(PlayerCommand.Status.REJECTED, "Card no longer exists")
		return command
	command.source_zone = game_data.get_card_zone(card)
	command.source_revision = card.zone_revision
	command.destination = _get_target_zone(target) if target else (
		GameZone.e.LOCATION_1_PLAYER_CAMP if _canPlayCard(command.source_zone) else GameZone.e.UNKNOWN)
	if target == game_view.channel_area:
		command.kind = PlayerCommand.Kind.CHANNEL
	elif _canPlayCard(command.source_zone):
		command.kind = PlayerCommand.Kind.PLAY
	elif GameZone.is_camp_zone(command.source_zone):
		command.kind = PlayerCommand.Kind.ADVANCE
		if target is CombatZone:
			command.destination = GameZone.combat_zone_for(game_view.combat_zones.find(target), true)
	else:
		command.kind = PlayerCommand.Kind.RETREAT
	submit_player_action(command)
	if command.status == PlayerCommand.Status.REJECTED:
		game_view.restore_player_card_layout(card)
	return command

func submit_player_action(command: PlayerCommand) -> PlayerCommand:
	if pending_player_commands.has(command) or _executing_player_command == command:
		print("Player command already submitted: ", command.id)
		return command
	var rejection: String = _validate_player_action(command, false)
	if not rejection.is_empty():
		command.finish(PlayerCommand.Status.REJECTED, rejection)
		game_view.show_command_rejection(command)
		player_command_settled.emit(command)
		return command
	pending_player_commands.append(command)
	if command.card == null:
		schedule_player_commands()
		return command
	if command.kind != PlayerCommand.Kind.ACTIVATE:
		game_view.hold_pending_command(command)
	var card: CardData = command.card
	var invalidated: Callable = _invalidate_queued_command.bind(command)
	card.command_state_changed.connect(invalidated)
	command.settled.connect(func() -> void:
		if card.command_state_changed.is_connected(invalidated):
			card.command_state_changed.disconnect(invalidated), CONNECT_ONE_SHOT)
	schedule_player_commands()
	return command

func _validate_player_action(command: PlayerCommand, executing: bool) -> String:
	if command.status != PlayerCommand.Status.QUEUED:
		return "Command has already been submitted or settled"
	if _commands_stopped or interactions.is_stopped() or combat_finished:
		return "Game stopped"
	if selection_manager.is_selecting():
		return "Finish the current selection first"
	if pending_player_commands.has(command):
		return "Command already queued"
	if command.kind in [PlayerCommand.Kind.START_COMBAT, PlayerCommand.Kind.RESOLVE_COMBAT, PlayerCommand.Kind.END_TURN]:
		if command.card != null:
			return "Unexpected source card"
		for pending: PlayerCommand in pending_player_commands:
			if pending.kind == command.kind and pending.destination == command.destination:
				return "Action already queued"
		if _executing_player_command and _executing_player_command.kind == command.kind \
			and _executing_player_command.destination == command.destination:
			return "Action is already executing"
		if command.kind != PlayerCommand.Kind.END_TURN:
			if not GameZone.is_combat_zone(command.destination):
				return "Invalid combat location"
			var zone: CombatZone = game_view.get_zone_container(command.destination) as CombatZone
			var location: CombatLocationData = game_data.get_combat_zone_data(zone)
			if not location or location.isCombatResolved.value:
				return "Combat already resolved"
			if (command.kind == PlayerCommand.Kind.START_COMBAT) == location.isCombatStarted:
				return "Combat phase changed"
		return ""
	var card: CardData = command.card
	if not is_instance_valid(card):
		return "Card no longer exists"
	if has_pending_player_command(card):
		return "Card already has a pending action"
	if card.zone_revision != command.source_revision or card.current_zone != command.source_zone:
		return "Card moved"
	if command.kind == PlayerCommand.Kind.ACTIVATE:
		if command.ability == null or command.ability not in card.activated_abilities:
			return "Ability no longer exists"
		if not card.playerControlled and not command.ability.can_be_activated_by_any_player:
			return "You do not control this card"
		if not GameZone.is_in_play(card.current_zone):
			return "Ability source is not in play"
		if executing and (not command.ability.is_available() or not CardPaymentManagerAL.canPayAnyActivationCost(command.ability, card)):
			return "Ability is exhausted or its costs cannot be paid"
	elif command.kind in [PlayerCommand.Kind.PLAY, PlayerCommand.Kind.ADVANCE, PlayerCommand.Kind.RETREAT, PlayerCommand.Kind.CHANNEL]:
		if not (_is_player_command_source_available(card) if executing else can_player_prepare_command(card)):
			return "Card is unavailable"
		match command.kind:
			PlayerCommand.Kind.PLAY:
				if not _canPlayCard(card.current_zone) or not GameZone.is_player_zone(command.destination) or not GameZone.is_in_play(command.destination):
					return "Invalid play destination or source"
			PlayerCommand.Kind.CHANNEL:
				if card.current_zone != GameZone.e.HAND_PLAYER:
					return "Only hand cards can be channelled"
			PlayerCommand.Kind.ADVANCE, PlayerCommand.Kind.RETREAT:
				var advance: bool = command.kind == PlayerCommand.Kind.ADVANCE
				if not GameZone.is_player_zone(command.destination) \
					or (advance and (not GameZone.is_camp_zone(card.current_zone) or not GameZone.is_combat_zone(command.destination))) \
					or (not advance and (not GameZone.is_combat_zone(card.current_zone) or not GameZone.is_camp_zone(command.destination))):
					return "Invalid movement destination or source"
	else:
		return "Unsupported player action"
	return ""

func _invalidate_queued_command(command: PlayerCommand) -> void:
	if command.status != PlayerCommand.Status.QUEUED:
		return
	if command.card.zone_revision != command.source_revision or (
		not command.card.playerControlled and not (
			command.kind == PlayerCommand.Kind.ACTIVATE and command.ability.can_be_activated_by_any_player)):
		_reject_player_command(command, "Card moved or changed control")

func _reject_player_command(command: PlayerCommand, reason: String) -> void:
	pending_player_commands.erase(command)
	game_view.release_pending_command(command, true)
	command.finish(PlayerCommand.Status.REJECTED, reason)
	game_view.show_command_rejection(command)
	player_command_settled.emit(command)
	schedule_player_commands()

func schedule_player_commands() -> void:
	if interactions.is_stopped() and not _commands_stopped and is_node_ready():
		cancel_player_commands()
	if not is_node_ready() or _commands_stopped or _command_drain_scheduled:
		return
	if pending_player_commands.is_empty() or _executing_player_command:
		return
	_command_drain_scheduled = true
	_drain_player_commands.call_deferred()

func _can_execute_player_command() -> bool:
	return can_player_issue_commands() and state_based_defer_depth == 0 \
		and not state_based_actions_pending and not trigger_queue.has_resolvables() \
		and not game_view.has_blocking_presentation()

func _drain_player_commands() -> void:
	_command_drain_scheduled = false
	if _commands_stopped or _executing_player_command or not _can_execute_player_command():
		return
	while not pending_player_commands.is_empty() and _can_execute_player_command() and not _commands_stopped:
		var command: PlayerCommand = pending_player_commands.pop_front()
		if command.status != PlayerCommand.Status.QUEUED:
			continue
		var rejection: String = _validate_player_action(command, true)
		if not rejection.is_empty():
			_reject_player_command(command, rejection)
			continue
		_executing_player_command = command
		command.status = PlayerCommand.Status.EXECUTING
		game_view.release_pending_command(command, false)
		var permit := PlayerCommand.ExecutionPermit.new()
		permit.command = command
		_player_execution_permit = permit
		var succeeded: bool = await _execute_player_command(command, permit)
		permit.active = false
		_player_execution_permit = null
		if not _commands_stopped:
			if succeeded:
				command.finish(PlayerCommand.Status.COMPLETED)
				player_command_settled.emit(command)
			else:
				# Reacquire only when no newer pending preview owns this card.
				if command.card and command.kind != PlayerCommand.Kind.ACTIVATE:
					game_view.hold_pending_command(command)
				_reject_player_command(command, "Action is no longer legal or was cancelled")
		_executing_player_command = null
	if not _commands_stopped and _can_execute_player_command():
		schedule_player_commands()

func _owns_player_execution(command: PlayerCommand, permit: PlayerCommand.ExecutionPermit) -> bool:
	return permit != null and permit == _player_execution_permit and permit.active \
		and permit.command == command and _executing_player_command == command \
		and command.status == PlayerCommand.Status.EXECUTING and not _commands_stopped

func _execute_player_command(command: PlayerCommand, permit: PlayerCommand.ExecutionPermit) -> bool:
	if not _owns_player_execution(command, permit):
		push_error("Game: player action execution requires the active command permit")
		return false
	var card: CardData = command.card
	match command.kind:
		PlayerCommand.Kind.ACTIVATE:
			return await AbilityManagerAL.activateAbility(card, command.ability, self)
		PlayerCommand.Kind.START_COMBAT:
			await start_combat_for_zone(command.destination)
			return not is_gameplay_cancelled()
		PlayerCommand.Kind.RESOLVE_COMBAT:
			await resolve_combat_for_zone(command.destination)
			return not is_gameplay_cancelled()
		PlayerCommand.Kind.END_TURN:
			await onTurnStart()
			return not is_gameplay_cancelled()
		PlayerCommand.Kind.PLAY:
			return await tryPlayCard(card, command.destination)
		PlayerCommand.Kind.CHANNEL:
			return await channel_card(card)
		PlayerCommand.Kind.ADVANCE, PlayerCommand.Kind.RETREAT:
			var advancing: bool = command.kind == PlayerCommand.Kind.ADVANCE
			return await _execute_manual_movement(card, command.destination, advancing)
	return false

func _execute_manual_movement(card: CardData, destination: GameZone.e, advancing: bool) -> bool:
	if not GameZone.is_player_zone(destination) \
		or (advancing and not GameZone.is_combat_zone(destination)) \
		or (not advancing and not GameZone.is_camp_zone(destination)) \
		or not can_card_move(card):
		return false
	card.tap()
	if advancing:
		card.hasAttackedThisTurn = true
	return await execute_move_card(card, destination)

func cancel_player_commands() -> void:
	_commands_stopped = true
	if _player_execution_permit:
		_player_execution_permit.active = false
	var cancelled: Array[PlayerCommand] = pending_player_commands
	pending_player_commands = []
	for command: PlayerCommand in cancelled:
		game_view.release_pending_command(command, true)
		command.finish(PlayerCommand.Status.CANCELLED, "Game stopped")
		player_command_settled.emit(command)
	if _executing_player_command:
		_executing_player_command.finish(PlayerCommand.Status.CANCELLED, "Game stopped")
		player_command_settled.emit(_executing_player_command)

func can_player_move_card(card_data: CardData) -> bool:
	"""Authorize manual movement; rules and effects use execute_move_card instead."""
	if not is_instance_valid(card_data) or not card_data.playerControlled or not can_player_issue_commands():
		return false
	var zone: GameZone.e = game_data.get_card_zone(card_data)
	if GameZone.is_in_play(zone):
		return not card_data.is_tapped()
	if zone == GameZone.e.HAND_PLAYER:
		return activeHand == game_view.player_hand
	if zone == GameZone.e.EXTRA_DECK_PLAYER:
		return activeHand == game_view.extra_hand
	return false

func tryMoveCard(card_data: CardData, target_location: Node3D) -> void:
	var command: PlayerCommand = submit_player_drop(card_data, target_location)
	if command.status in [PlayerCommand.Status.QUEUED, PlayerCommand.Status.EXECUTING]:
		await command.settled

func _canPlayCard(source_zone: GameZone.e) -> bool:
	"""Check if cards can be played from this zone"""
	return GameZone.is_hand_zone(source_zone) or source_zone == GameZone.e.EXTRA_DECK_PLAYER

func tryPlayCard(card_data: CardData, destination_zone: GameZone.e = GameZone.e.UNKNOWN, pre_selections: SelectionManager.CardPlaySelections = null, pay_cost = true) -> bool:
	var result: Variant = await interactions.run(InteractionCoordinator.Kind.CAST,
		_run_card_play.bind(card_data, destination_zone, pre_selections, pay_cost), card_data)
	return result == true

func _run_card_play(session: InteractionCoordinator.Session, card_data: CardData, destination_zone: GameZone.e, pre_selections: SelectionManager.CardPlaySelections, pay_cost: bool) -> bool:
	"""Play a card from hand/extra deck to battlefield or combat
	
	Args:
		card_data: The card to play
		destination_zone: Target zone (defaults to appropriate battlefield zone)
		pre_selections: Pre-made selections for costs and targets
		pay_cost: Whether to pay costs (false for effect-based casting)
	"""
	session.add_cleanup(_refresh_interaction_highlights)
	if not card_data:
		print("❌ [TRYPLAYCARD] CardData is null")
		return false
	print("🎮 [TRYPLAYCARD] Attempting to play: ", card_data.cardName)
	var source_zone = game_data.get_card_zone(card_data)
	print("🎮 [TRYPLAYCARD] Source zone: ", GameZone.e.keys()[source_zone] + ", Dest: ", GameZone.e.keys()[destination_zone])
	
	# Validate source zone
	if not _canPlayCard(source_zone):
		print("❌ [TRYPLAYCARD] Cannot play from this zone")
		return false
	
	# Determine destination zone if not specified
	if destination_zone == GameZone.e.UNKNOWN:
		destination_zone = GameZone.e.LOCATION_1_PLAYER_CAMP if card_data.playerControlled else _default_combat_zone_for_opponent_card(card_data)
	
	print("✅ [TRYPLAYCARD] Passed initial checks, proceeding with card play")
	
	# Use CardPlaySelections directly
	# If pre_selections is provided (even empty), skip interactive selection entirely
	var selection_data: SelectionManager.CardPlaySelections
	if pre_selections != null:
		print("🎯 Using pre-specified selections for card play")
		selection_data = pre_selections
	else:
		selection_data = null

	# Get Card view object for animations (only if needed)
	var card: Card = null
	var correct_hand = null
	if GameZone.is_hand_zone(source_zone) or source_zone == GameZone.e.EXTRA_DECK_PLAYER:
		# Get Card view for animation (only required in non-headless mode)
		card = card_data.get_card_object()
		
		# In headless mode or when Card view doesn't exist, skip animations
		if card and not game_view.headless:
			correct_hand = game_view.get_zone_container(source_zone)
			
			session.add_cleanup(game_view.cleanup_cast_presentation.bind(card, correct_hand, source_zone))
			
			# Animate casting preparation
			if not await game_view.animate_casting_preparation(card, card.cardData.is_facedown):
				return false
			if not session.is_open:
				return false
			if !card_data.playerControlled:
				await get_tree().create_timer(0.5).timeout
				if not session.is_open:
					return false
		elif not game_view.headless and not card:
			# Non-headless mode but no Card view - this is an error
			print("❌ [TRYPLAYCARD] Card view not found for animation (required in non-headless mode)")
			return false
	
	# Collect all required player selections upfront (including casting choice)
	if selection_data == null:
		print("🎮 [TRYPLAYCARD] Calling _collectAllPlayerSelections for ", card_data.cardName)
		selection_data = await _collectAllPlayerSelections(card_data)
	else:
		print("🎯 Skipping selection collection - using pre-specified selections")
	
	# If any selection was cancelled, abort the play
	if not session.is_open or selection_data.cancelled:
		return false
	
	# Execute the card play with all collected selections
	var result: OperationResult = await tryPayAndSelectsForCardPlay(card_data, selection_data, pay_cost, destination_zone)
	return session.is_open and result.success

func _default_combat_zone_for_opponent_card(cardData: CardData) -> GameZone.e:
	"""Fallback combat zone for opponent cards played without an explicit combat destination, based on their Lieutenant's assigned location"""
	var index := 0
	match cardData.lieutenant_role:
		"control": index = 1
		"combo": index = 2
		_: index = 0
	return (GameZone.e.COMBAT_OPPONENT_1 + index) as GameZone.e

func _executeCardPlay(cardData: CardData, spell_targets: Array[CardData], destination_zone: GameZone.e = GameZone.e.UNKNOWN, context: ResolutionContext = null) -> OperationResult:
	var movement_source: CardData = cardData if context else null
	# Handle spells differently - they cast their effects then go to graveyard
	if cardData.hasType(CardData.CardType.SPELL):
		var cast: OperationResult = await _executeSpellWithTargets(cardData, spell_targets, context)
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
		var dest_zone = GameZone.camp_zone_for_combat(location_zone)
		return await _resolve_permanent_play(cardData, dest_zone, movement_source, context)
	else:
		# Opponent permanents also join their Camp at the target location (or their Lieutenant's default location)
		var location_zone = destination_zone if GameZone.is_battlefield_zone(destination_zone) else _default_combat_zone_for_opponent_card(cardData)
		var dest_zone = GameZone.camp_zone_for_combat(location_zone)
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

func _executeSpellWithTargets(cardData: CardData, targets: Array[CardData], resolution_context: ResolutionContext = null) -> OperationResult:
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
	for spell_effect in spell_effects:
		if context.is_cancelled():
			cast.status = OperationResult.Status.CANCELLED
			return cast
		var effect_type = spell_effect.get("effect_type")
		var effect_parameters: Dictionary = spell_effect.get("effect_parameters", {}).duplicate()
		effect_parameters["ResolutionContext"] = context
		var effect_targets = []
		
		print("🔍 [SPELL] Effect ", target_index + 1, ": ", EffectType.type_to_string(effect_type))
		print("  requires_target: ", Effect.requires_target(effect_parameters))
		print("  current target_index: ", target_index)
		
		# Assign targets to effects that need them
		if Effect.requires_target(effect_parameters):
			if target_index < targets.size() and targets[target_index] != null:
				effect_targets = [targets[target_index]]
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

func _executeSpellDamageWithTargets(card: Card, parameters: Dictionary, targets: Array):
	var damage_amount = parameters.get("NumDamage", 1)
	
	if targets.is_empty():
		print("⚠️ No targets provided for damage spell: ", card.cardData.cardName)
		return
	
	var target = targets[0]
	print("⚡ ", card.cardData.cardName, " deals ", damage_amount, " damage to ", target.cardData.cardName)
	
	await event_resolver.resolve(GameEventScript.new(EffectType.Type.DEAL_DAMAGE, {"Targets": [target.cardData], "NumDamage": damage_amount}, card.cardData), self)

	
	# Emit attack_declared signal for triggered abilities
	attack_declared.emit(card.cardData)
	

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



func resolveCombats():
	var lock = playerControlLock.addLock()
	for i in range(game_view.get_combat_zones().size()):
		if is_gameplay_cancelled():
			break
		var combat_zone_enum := (GameZone.e.COMBAT_PLAYER_1 + i) as GameZone.e
		await resolveCombatInZone(combat_zone_enum)
	playerControlLock.removeLock(lock)

func resolve_unresolved_combats():
	var lock = playerControlLock.addLock()
	for cld in game_data.combatLocationDatas:
		if is_gameplay_cancelled():
			break
		if !cld.isCombatResolved.value:
			# Convert CombatZone to GameZone.e
			var zone_index = game_view.get_combat_zones().find(cld.relatedLocation)
			if zone_index >= 0:
				var combat_zone_enum := (GameZone.e.COMBAT_PLAYER_1 + zone_index) as GameZone.e
				await resolve_combat_for_zone(combat_zone_enum)
	
	playerControlLock.removeLock(lock)

func start_combat_for_zone(combat_zone_enum: GameZone.e) -> void:
	var command_lock: PlayerControlLock.Lock = playerControlLock.addLock()
	await _start_combat_for_zone(combat_zone_enum)
	playerControlLock.removeLock(command_lock)

func _start_combat_for_zone(combat_zone_enum: GameZone.e) -> void:
	"""First phase of the two-click combat flow for a location: move every creature from the
	opponent's Camp at this location into the active combat grid. The player's Camp is left
	untouched - the player manually moves their own creatures in and out during this phase."""
	if is_gameplay_cancelled():
		return
	var location_index = GameZone.location_index_of(combat_zone_enum)
	if location_index < 0:
		return
	
	var combat_zone_view = game_view.get_zone_container(GameZone.combat_zone_for(location_index, true)) as CombatZone
	if combat_zone_view:
		var cld = game_data.get_combat_zone_data(combat_zone_view)
		if cld:
			if cld.isCombatStarted:
				return
			cld.isCombatStarted = true
	
	var opponent_camp_zone = GameZone.camp_zone_for(location_index, false)
	var opponent_combat_zone = GameZone.combat_zone_for(location_index, false)
	for card_data in game_data.get_cards_in_zone(opponent_camp_zone).duplicate():
		if is_gameplay_cancelled():
			return
		await execute_move_card(card_data, opponent_combat_zone)

func resolve_combat_for_zone(combat_zone_enum: GameZone.e):
	if is_gameplay_cancelled():
		return
	# Convert to player zone to get the view object (combat zones share the same physical location)
	var player_zone_enum = combat_zone_enum
	if combat_zone_enum >= GameZone.e.COMBAT_OPPONENT_1 and combat_zone_enum <= GameZone.e.COMBAT_OPPONENT_3:
		# Convert opponent zone to player zone to get the view
		player_zone_enum = (combat_zone_enum - 3) as GameZone.e
	
	var combat_zone_view = game_view.get_zone_container(player_zone_enum) as CombatZone
	
	# Check if already resolved
	if combat_zone_view and game_data.is_combat_resolved(combat_zone_view):
		return
	
	# Resolve this zone's combat
	var lock = playerControlLock.addLock()
	await resolveCombatInZone(combat_zone_enum)
	if is_gameplay_cancelled():
		playerControlLock.removeLock(lock)
		return
	# Mark resolved in data (keyed on view node until CombatLocationData is refactored to use enum)
	if combat_zone_view:
		game_data.set_combat_resolved(combat_zone_view, true)
	if not is_gameplay_cancelled():
		await emit_game_event(TriggeredAbility.GameEventType.END_OF_COMBAT, combat_zone_enum)
	playerControlLock.removeLock(lock)

func reset_all_card_turn_tracking():
	for card_data in _get_all_player_card_data():
		card_data.reset_turn_tracking()

func untap_all_player_cards():
	for card_data in _get_all_player_card_data():
		if card_data.is_tapped():
			card_data.untap()
			print("🔄 Untapped ", card_data.cardName)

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

func _get_target_zone(target_location: Node3D) -> GameZone.e:
	"""Convert a 3D node location to a GameZone enum
	
	Note: For a bare CombatZone hit, this returns the location's Camp zone for the player
	(cards land in Camp by default). Dropping directly on a specific GridContainer3D
	(AllySide/OpponentSide/AllyCamp/OpponentCamp) targets that exact grid.
	"""
	if not target_location:
		return GameZone.e.UNKNOWN
	
	if target_location is CombatZone:
		# Bare CombatZone hit - default to the player's Camp at this location
		var zone_index = game_view.get_combat_zones().find(target_location)
		if zone_index >= 0:
			return GameZone.camp_zone_for(zone_index, true)
		return GameZone.e.UNKNOWN
	elif target_location is GridContainer3D:
		var parent = target_location.get_parent()
		if parent is CombatZone:
			var combat_zone = parent as CombatZone
			var zone_index = game_view.get_combat_zones().find(combat_zone)
			if zone_index >= 0:
				if target_location == combat_zone.ally_side:
					return GameZone.combat_zone_for(zone_index, true)
				elif target_location == combat_zone.opponent_side:
					return GameZone.combat_zone_for(zone_index, false)
				elif target_location == combat_zone.ally_camp:
					return GameZone.camp_zone_for(zone_index, true)
				elif target_location == combat_zone.opponent_camp:
					return GameZone.camp_zone_for(zone_index, false)
		return GameZone.e.UNKNOWN
	elif target_location == game_view.player_hand:
		return GameZone.e.HAND_PLAYER
	else:
		return GameZone.e.UNKNOWN
	
func resolveCombatInZone(combat_zone: GameZone.e):
	var command_lock: PlayerControlLock.Lock = playerControlLock.addLock()
	await _resolve_combat_in_zone(combat_zone)
	playerControlLock.removeLock(command_lock)

func _resolve_combat_in_zone(combat_zone: GameZone.e) -> void:
	if is_gameplay_cancelled():
		return
	print("🔥 === Resolving Combat in Zone ===")
	
	# MVC Pattern: Query GameData for cards in this combat zone
	# Determine if this is a player or opponent zone and get both sides
	var is_player_zone = combat_zone >= GameZone.e.COMBAT_PLAYER_1 and combat_zone <= GameZone.e.COMBAT_PLAYER_3
	var player_zone: GameZone.e
	var opponent_zone: GameZone.e
	
	if is_player_zone:
		# combat_zone is player side (8, 9, 10), opponent is +3 (11, 12, 13)
		player_zone = combat_zone
		opponent_zone = (combat_zone + 3) as GameZone.e
	else:
		# combat_zone is opponent side (11, 12, 13), player is -3 (8, 9, 10)
		opponent_zone = combat_zone
		player_zone = (combat_zone - 3) as GameZone.e
	
	# Make copies of the cards arrays to prevent issues when positions change during iteration
	var player_cards = game_data.get_cards_in_zone(player_zone).duplicate()
	var opponent_cards = game_data.get_cards_in_zone(opponent_zone).duplicate()
	print("  🐛 [DEBUG] Player cards: ", player_cards.size(), " | Opponent cards: ", opponent_cards.size())
	
	# Get CombatZone View for animations and location damage (use player zone to identify location)
	var combatZone = game_view.get_zone_container(player_zone) as CombatZone
	
	# Step 1: Mark all attacking cards as having attacked
	for card_data in player_cards:
		card_data.hasAttackedThisTurn = true
		print("⚔️ ", card_data.cardName, " is attacking")
	
	# Step 2: Emit attack_declared for each attacking card (triggers abilities like Elusive, Warchief, etc.)
	for card_data in player_cards:
		await emit_game_event(TriggeredAbility.GameEventType.ATTACK_DECLARED, card_data)
		if is_gameplay_cancelled():
			return
	for card_data in opponent_cards:
		await emit_game_event(TriggeredAbility.GameEventType.ATTACK_DECLARED, card_data)
		if is_gameplay_cancelled():
			return
	
	# Step 3: Assign each side's creatures consecutive combat columns based on size (Giant = 2),
	# then resolve one column at a time so each creature strikes exactly once, hitting every
	# opposing creature whose columns overlap its own.
	var player_entries = _assign_combat_columns(player_cards)
	var opponent_entries = _assign_combat_columns(opponent_cards)
	var max_columns = max(_entries_end(player_entries), _entries_end(opponent_entries))

	await emit_game_event(TriggeredAbility.GameEventType.BEFORE_STRIKE, player_zone)
	if is_gameplay_cancelled():
		return
	
	var resolved: Array[CardData] = []
	game_view.begin_combat()
	state_based_defer_depth += 1
	for column in range(max_columns):
		if is_gameplay_cancelled():
			break
		var player_entry = _entry_at_column(player_entries, column)
		if player_entry and player_entry["card"] not in resolved:
			resolved.append(player_entry["card"])
			var targets = _find_overlapping(player_entry, opponent_entries)
			await _resolve_creature_combat(player_entry["card"], targets, true, combatZone)
			if is_gameplay_cancelled():
				break
		
		var opponent_entry = _entry_at_column(opponent_entries, column)
		if opponent_entry and opponent_entry["card"] not in resolved:
			resolved.append(opponent_entry["card"])
			var targets2 = _find_overlapping(opponent_entry, player_entries)
			await _resolve_creature_combat(opponent_entry["card"], targets2, false, combatZone)
	
	await game_view.on_combat_finished()
	state_based_defer_depth -= 1
	if is_gameplay_cancelled():
		return
	request_state_based_actions()
	await resolve_queue()
	if is_gameplay_cancelled():
		return
	
	# Creatures in either Camp rest before surviving fighters return.
	await _rest_camped_creatures(GameZone.location_index_of(player_zone))
	if is_gameplay_cancelled():
		return
	
	# Combat is over: return every surviving creature to its controller's Camp and clear the fighting grid
	for card_data in game_data.get_cards_in_zone(player_zone).duplicate():
		await execute_move_card(card_data, GameZone.camp_zone_for_combat(player_zone))
		if is_gameplay_cancelled():
			return
	for card_data in game_data.get_cards_in_zone(opponent_zone).duplicate():
		await execute_move_card(card_data, GameZone.camp_zone_for_combat(opponent_zone))
		if is_gameplay_cancelled():
			return
	
	if combatZone:
		var cld = game_data.get_combat_zone_data(combatZone)
		if cld:
			cld.isCombatStarted = false

func _rest_camped_creatures(location_index: int) -> void:
	"""Rest all creatures in either camp as one game effect."""
	if location_index < 0:
		return
	var resting_creatures: Array[CardData] = []
	for player_side in [true, false]:
		var camp_zone = GameZone.camp_zone_for(location_index, player_side)
		for card_data in game_data.get_cards_in_zone(camp_zone):
			if card_data.hasType(CardData.CardType.CREATURE):
				resting_creatures.append(card_data)
	if not resting_creatures.is_empty():
		var rest_effect: Effect = RestGameEffectScript.new()
		await rest_effect.resolve({"Targets": resting_creatures}, null, self)

func _assign_combat_columns(cards: Array) -> Array:
	"""Assign consecutive combat columns to each card based on its combat size (Giant occupies 2)"""
	var result = []
	var cursor = 0
	for card_data in cards:
		var width = card_data.get_combat_size()
		result.append({"card": card_data, "start": cursor, "end": cursor + width})
		cursor += width
	return result

func _entries_end(entries: Array) -> int:
	return entries[-1]["end"] if entries.size() > 0 else 0

func _entry_at_column(entries: Array, column: int):
	for entry in entries:
		if entry["start"] <= column and column < entry["end"]:
			return entry
	return null

func _find_overlapping(entry: Dictionary, other_entries: Array) -> Array[CardData]:
	"""Every card in other_entries whose column range overlaps entry's column range"""
	var result: Array[CardData] = []
	for other in other_entries:
		if entry["start"] < other["end"] and other["start"] < entry["end"]:
			result.append(other["card"])
	return result

func get_creatures_in_front(card_data: CardData) -> Array[CardData]:
	var zone: GameZone.e = game_data.get_card_zone(card_data)
	if not GameZone.is_combat_zone(zone):
		return []
	var location_index: int = GameZone.location_index_of(zone)
	var is_player_side: bool = zone in [GameZone.e.COMBAT_PLAYER_1, GameZone.e.COMBAT_PLAYER_2, GameZone.e.COMBAT_PLAYER_3]
	var own_entries: Array = _assign_combat_columns(game_data.get_cards_in_zone(zone))
	var opposite_zone: GameZone.e = GameZone.combat_zone_for(location_index, not is_player_side)
	var opposing_entries: Array = _assign_combat_columns(game_data.get_cards_in_zone(opposite_zone))
	for entry: Dictionary in own_entries:
		if entry["card"] == card_data:
			return _find_overlapping(entry, opposing_entries)
	return []

func _resolve_creature_combat(attacker: CardData, targets: Array[CardData], attacker_is_player: bool, combatZone: CombatZone):
	"""Resolve a single creature's one-time strike: full damage to every overlapping opponent,
	or the location (subject to Defender interception) if nothing overlaps it."""
	await emit_game_event(TriggeredAbility.GameEventType.STRIKE, attacker)
	if is_gameplay_cancelled():
		return
	
	if targets.is_empty():
		var blocking_card = _check_defender_replacement(attacker, combatZone)
		if blocking_card:
			await _resolve_defender_block(attacker, blocking_card)
		elif combatZone:
			await event_resolver.resolve(GameEventScript.new(EffectType.Type.DEAL_DAMAGE, {
				"Location": combatZone, "NumDamage": attacker.power,
				"PlayerDamage": attacker_is_player, "Cause": "Combat"
			}, attacker), self)
		return
	
	var attacker_damage = attacker.power
	event_batch_depth += 1
	for target in targets:
		if is_gameplay_cancelled():
			break
		game_view.record_combat_hit(attacker, target)
		
		var damage_event = GameEventScript.new(EffectType.Type.DEAL_DAMAGE, {
			"Targets": [target], "NumDamage": attacker_damage,
			"Cause": "Combat"
		}, attacker)
		await event_resolver.resolve(damage_event, self)
		if is_gameplay_cancelled():
			break
		# Corrupted on-hit: 50% chance to spread Corrupted to whoever dealt the damage
		for record: Dictionary in damage_event.result.events:
			if record.get("event_type") != EffectType.Type.DEAL_DAMAGE or record.get("source") != attacker:
				continue
			var data: Dictionary = record.get("data", {})
			var damaged_card: CardData = data.get("target")
			if damaged_card and data.get("amount", 0) > 0 and "Corrupted" in damaged_card.keywords:
				CorruptedKeyword.on_combat_received(damaged_card, attacker, self)
	event_batch_depth -= 1
	if not is_gameplay_cancelled():
		await resolve_queue()

func _check_defender_replacement(attacking_card: CardData, combatZone: CombatZone) -> CardData:
	"""Check registered replacement effects for a Defender willing to block an otherwise-unblocked attack.
	Returns the blocking CardData, or null if the attack should hit the location as usual."""
	if not combatZone:
		return null
	var context = {
		"attacking_card": attacking_card,
		"combat_zone": combatZone,
	}
	for replacement_effect in ReplacementEffectRegistry._replacement_effects:
		if replacement_effect.applies_to(EffectType.Type.CREATURE_ATTACK, context, self):
			replacement_effect.mark_applied()
			var modified_context = replacement_effect.apply_modification(context, self)
			if modified_context.get("event_was_replaced", false):
				return modified_context.get("blocking_card")
	return null

func _resolve_defender_block(attacker: CardData, defender: CardData):
	"""Resolve a Defender intercepting an otherwise-unblocked attack: both cards trade damage"""
	await emit_game_event(TriggeredAbility.GameEventType.STRIKE, defender)
	if is_gameplay_cancelled():
		return
	
	game_view.record_combat_hit(attacker, defender)
	game_view.record_combat_hit(defender, attacker)
	
	var attacker_damage: int = attacker.power
	var defender_damage: int = defender.power
	event_batch_depth += 1
	await event_resolver.resolve(GameEventScript.new(EffectType.Type.DEAL_DAMAGE, {
		"Targets": [attacker], "NumDamage": defender_damage,
		"Cause": "Combat"
	}, defender), self)
	if not is_gameplay_cancelled():
		await event_resolver.resolve(GameEventScript.new(EffectType.Type.DEAL_DAMAGE, {
			"Targets": [defender], "NumDamage": attacker_damage,
			"Cause": "Combat"
		}, attacker), self)
	event_batch_depth -= 1
	if not is_gameplay_cancelled():
		await resolve_queue()

func _apply_damage_to_location(damage: int, is_player_damage: bool, combatZone: CombatZone):
	if damage <= 0:
		return
	game_data.add_location_capture_value(damage, is_player_damage, combatZone)
	
	# Show floating text animation
	var damage_text = "+" + str(damage) + " Capture"
	var damage_color = Color.BLUE if is_player_damage else Color.RED
	game_view.queue_resolved_event({
		"event_type": EffectType.Type.DEAL_DAMAGE, "success": true,
		"data": {"presentation": {"position": combatZone.global_position, "text": damage_text, "color": damage_color}}
	})

func _check_locations_capture():
	for combat_location_data in game_data.combatLocationDatas:
		if combat_location_data.opponent_capture_current.value >= combat_location_data.opponent_capture_threshold.value:
			_handle_location_captured(combat_location_data.relatedLocation, false)
		elif combat_location_data.player_capture_current.value >= combat_location_data.player_capture_threshold.value:
			_handle_location_captured(combat_location_data.relatedLocation, true)

func _handle_location_captured(combatZone: CombatZone, captured_by_player: bool):
	var capture_text = combatZone.name + " CAPTURED!"
	var capture_color = Color.GOLD if captured_by_player else Color.PURPLE
	AnimationsManagerAL.show_floating_text(self, combatZone.global_position, capture_text, capture_color)
	
	var role = _lieutenant_role_for_combat_zone(combatZone)
	var lieutenant = game_data.get_lieutenant_data_by_role(role)
	
	if captured_by_player:
		game_data.add_player_points(1)
		game_data.get_combat_zone_data(combatZone).player_capture_threshold.value += 5
		# The Lieutenant defending this location was conquered - reset their refill counter
		if lieutenant:
			lieutenant.reset_since_last_conquest()
			lieutenant.player_wins += 1
	else:
		game_data.damage_player(1)
		game_data.add_gold(1)
		game_data.get_combat_zone_data(combatZone).opponent_capture_threshold.value += 5
		if lieutenant:
			lieutenant.lieutenant_wins += 1
		
	game_data.reset_combat_zone_data(combatZone)

func _lieutenant_role_for_combat_zone(combatZone: CombatZone) -> String:
	"""Map a combat location to its Lieutenant role: index 0=aggro (left), 1=control (middle), 2=combo (right)"""
	var zone_index = game_view.get_combat_zones().find(combatZone)
	match zone_index:
		0: return "aggro"
		1: return "control"
		2: return "combo"
		_: return ""


func resolveStateBasedAction():
	request_state_based_actions()
	await resolve_queue()

func request_state_based_actions() -> void:
	if not is_checking_state_based_actions:
		state_based_actions_pending = true

func _state_based_state() -> Array:
	var state: Array = [game_data.player_life.value, game_data.player_points.value]
	for card: CardData in game_data.get_cards_in_play():
		state.append([card, card.current_zone, card.getDamage(), card.power])
	return state

func _settle_state_based_actions() -> void:
	if not state_based_actions_pending or state_based_defer_depth > 0:
		return
	is_checking_state_based_actions = true
	state_based_actions_pending = false
	while true:
		var before: Array = _state_based_state()
		await _apply_state_based_actions()
		if before == _state_based_state():
			break
	is_checking_state_based_actions = false

func _apply_state_based_actions() -> void:
	# Query GameData for all cards in play (MVC pattern)
	var cards_in_play_data = game_data.get_cards_in_play()
	print("🔍 [SBA] Checking ", cards_in_play_data.size(), " cards in play for state-based actions")
	
	# Phase 1: Collect all creatures that should die from lethal damage
	var dying_creatures: Array[CardData] = []
	for card_data in cards_in_play_data:
		var damage = card_data.getDamage()
		var power = card_data.power
		
		if damage > 0 && damage >= power:
			print("  💀 [SBA] ", card_data.cardName, " is dead (damage: ", damage, " >= power: ", power, ")")
			dying_creatures.append(card_data)
	
	# Phase 2: Process all deaths simultaneously (with replacement checks)
	# Each death may be replaced - we handle them one by one but conceptually they die "at the same time"
	event_batch_depth += 1
	for card_data in dying_creatures:
		await _process_creature_death(card_data)
	event_batch_depth -= 1
	
	# Phase 3: Triggers from deaths fire after all deaths are processed
	# (Currently handled by _move_to_graveyard's CARD_DIED event)
	if dying_creatures.size() > 0:
		print("  ✅ [SBA] Finished processing ", dying_creatures.size(), " death(s)")
	if game_data.player_life.getValue() <= 0:
		_finish_combat(false)
		return
	if game_data.player_points.getValue() >= 6:
		_finish_combat(true)
		return
	_check_locations_capture()
	# Check and highlight castable cards
	highlightCastableCards()

func _finish_combat(won: bool) -> void:
	if combat_finished:
		return
	combat_finished = true
	var destination: String = _record_combat_result(won)
	if destination.is_empty():
		combat_finished = false
		return
	call_deferred("_change_scene_after_combat", destination)

func _record_combat_result(won: bool) -> String:
	var destination: String = "res://MainMenu/scenes/MainMenu.tscn"
	if AdventureRunAL.state and AdventureRunAL.state.phase == AdventureRunState.Phase.IN_COMBAT:
		if not AdventureRunAL.state.finish_fight(won, maxi(0, game_data.player_life.getValue())):
			push_error("Game: could not report the combat result")
			return ""
		destination = "res://adventure/adventure_ui.tscn"
	return destination

func _change_scene_after_combat(destination: String) -> void:
	var result: Error = get_tree().change_scene_to_file(destination)
	if result != OK:
		push_error("Game: could not leave combat: %s" % error_string(result))

func _exit_tree() -> void:
	cancel_player_commands()
	interactions.shutdown()
	if game_data:
		for zone: GameZone.e in GameZone.e.values():
			if zone != GameZone.e.UNKNOWN:
				for card: CardData in game_data.get_cards_in_zone(zone):
					ReplacementEffectRegistry.unregister_all_for_card(card)

func _refill_decks_at_end_of_turn():
	"""Refill the player's deck and each Lieutenant's deck once low, called at end of turn.
	Only the player's refill raises the danger level; Lieutenant refills just refill and are tracked."""
	if game_data.get_cards_in_zone(GameZone.e.DECK_PLAYER).size() <= game_data.playerDeckList.deck_cards.size():
		replenish_deck_zone(GameZone.e.DECK_PLAYER)
		game_data.increase_danger_level()
	
	if game_data.get_cards_in_zone(GameZone.e.DECK_OPPONENT).size() <= game_data.opponentDeckList.deck_cards.size():
		replenish_deck_zone(GameZone.e.DECK_OPPONENT)
	
	for lieutenant in game_data.lieutenant_datas:
		var deck_list = _lieutenant_deck_list_for_zone(lieutenant.deck_zone)
		if game_data.get_cards_in_zone(lieutenant.deck_zone).size() <= deck_list.deck_cards.size():
			replenish_deck_zone(lieutenant.deck_zone)
			lieutenant.record_refill()

func _lieutenant_deck_list_for_zone(zone_name: GameZone.e) -> DeckList:
	match zone_name:
		GameZone.e.DECK_AGGRO:
			return game_data.encounter_deck_list.aggro_deck
		GameZone.e.DECK_CONTROL:
			return game_data.encounter_deck_list.control_deck
		GameZone.e.DECK_COMBO:
			return game_data.encounter_deck_list.combo_deck
		GameZone.e.DECK_COMMANDER:
			return game_data.encounter_deck_list.commander_deck
		_:
			push_error("_lieutenant_deck_list_for_zone: Unsupported zone " + str(zone_name))
			return DeckList.new([])

func replenish_deck_zone(zone_name: GameZone.e, copies: int = 1):
	var card_templates: Array[CardData] = []
	var is_player_owned := true

	match zone_name:
		GameZone.e.DECK_PLAYER:
			card_templates = game_data.playerDeckList.deck_cards
			is_player_owned = true
		GameZone.e.EXTRA_DECK_PLAYER:
			card_templates = game_data.playerDeckList.extra_deck_cards
			is_player_owned = true
		GameZone.e.DECK_OPPONENT:
			card_templates = game_data.opponentDeckList.deck_cards
			is_player_owned = false
		GameZone.e.DECK_AGGRO, GameZone.e.DECK_CONTROL, GameZone.e.DECK_COMBO, GameZone.e.DECK_COMMANDER:
			card_templates = _lieutenant_deck_list_for_zone(zone_name).deck_cards
			is_player_owned = false
		_:
			push_error("replenish_deck_zone: Unsupported deck zone " + str(zone_name))
			return

	for _i in range(copies):
		var templates_to_create: Array[CardData] = card_templates.duplicate()
		templates_to_create.shuffle()
		# Create all cards through createCardData so signal wiring and zone setup stay centralized.
		createCardDatas(templates_to_create, zone_name, is_player_owned)

func add_consumables_to_deck_zone(zone_name: GameZone.e) -> void:
	var consumable_templates: Array[CardData] = []
	var is_player_owned := true

	match zone_name:
		GameZone.e.DECK_PLAYER:
			consumable_templates = game_data.playerDeckList.consumable_cards
			is_player_owned = true
		GameZone.e.DECK_OPPONENT:
			consumable_templates = game_data.opponentDeckList.consumable_cards
			is_player_owned = false
		GameZone.e.DECK_AGGRO, GameZone.e.DECK_CONTROL, GameZone.e.DECK_COMBO, GameZone.e.DECK_COMMANDER:
			consumable_templates = _lieutenant_deck_list_for_zone(zone_name).consumable_cards
			is_player_owned = false
		_:
			push_error("add_consumables_to_deck_zone: Unsupported deck zone " + str(zone_name))
			return

	if consumable_templates.is_empty():
		return

	var templates_to_create: Array[CardData] = consumable_templates.duplicate()
	templates_to_create.shuffle()
	createCardDatas(templates_to_create, zone_name, is_player_owned)
	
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
	
	for card_data: CardData in game_data.get_cards_in_zone(GameZone.e.EXTRA_DECK_PLAYER):
		if CardPaymentManagerAL.isCardDataCastable(card_data):
			has_castable_cards = true
			break
	
	game_view.update_extra_deck_outline(has_castable_cards)


func _toggleExtraDeckView():
	var extra_hand_shown = game_view.toggle_extra_deck_view()
	if extra_hand_shown:
		setActiveHand(game_view.extra_hand)
		# Get castable cards for display
		var castable_cards: Array[CardData] = []
		for card_data: CardData in game_data.get_cards_in_zone(GameZone.e.EXTRA_DECK_PLAYER):
			if CardPaymentManagerAL.isCardDataCastable(card_data):
				castable_cards.append(card_data)
		# View handles arrangement and headless check
		await game_view.arrange_extra_deck_hand(castable_cards)
	else:
		setActiveHand(game_view.player_hand)

func cancelSelection():
	if selection_manager.is_selecting():
		selection_manager.cancel_selection()
	else:
		interactions.cancel_current()

func _refresh_interaction_highlights() -> void:
	if is_inside_tree() and not is_queued_for_deletion():
		highlightCastableCards()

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
	var view: CombatZone = game_view.get_zone_container(zone) as CombatZone
	var location: CombatLocationData = game_data.get_combat_zone_data(view)
	command.kind = PlayerCommand.Kind.START_COMBAT if location and not location.isCombatStarted else PlayerCommand.Kind.RESOLVE_COMBAT
	return submit_player_action(command)

func submit_player_end_turn() -> PlayerCommand:
	var command := PlayerCommand.new()
	command.kind = PlayerCommand.Kind.END_TURN
	return submit_player_action(command)

func _on_left_click(objectUnderMouse):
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
			var combat_zone_enum := (GameZone.e.COMBAT_PLAYER_1 + zone_index) as GameZone.e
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
	return await interactions.run(InteractionCoordinator.Kind.CHOICE,
		_run_card_choice.bind(items, dismissible), source, interactions.current())

func _run_card_choice(session: InteractionCoordinator.Session, items: Array[CardData], dismissible: bool) -> int:
	var picker: CardChoicePicker = game_view.card_choice_picker
	var completion: Array[int] = []
	var observer: Callable = func(index: int) -> void: completion.append(index)
	picker.choice_made.connect(observer)
	session.add_cleanup(func() -> void:
		if picker.choice_made.is_connected(observer):
			picker.choice_made.disconnect(observer))
	# Release buttons before dismissing on shutdown, which can resume this waiter.
	session.add_cleanup(picker.skip)
	game_view.set_session_action_buttons(session,
		{"text": "Skip", "callback": _skip_card_choice.bind(session)} if dismissible else null, null)
	picker.show_choices(items, dismissible)
	if completion.is_empty() and session.is_open:
		await picker.choice_made
	return completion[0] if not completion.is_empty() else -1

func _skip_card_choice(session: InteractionCoordinator.Session) -> void:
	if interactions.owns(session):
		game_view.card_choice_picker.skip()

func start_card_selection():
	var request = SelectionRequest.current
	if not request:
		push_error("start_card_selection: SelectionRequest.current is null — call SelectionRequest.reset() first")
		return null
	return await interactions.run(InteractionCoordinator.Kind.SELECTION,
		_run_card_selection.bind(request), request.source_card, interactions.current())

func _run_card_selection(session: InteractionCoordinator.Session, request: SelectionRequest) -> Variant:
	await game_view.flush_resolved_events()
	if not session.is_open:
		return null
	
	# Handle casting card animation before handing off to SelectionManager
	if request.casting_card and request.preselected.is_empty():
		var casting_card_node = request.casting_card.get_card_object()
		if casting_card_node:
			if not session.parent or session.parent.kind != InteractionCoordinator.Kind.CAST or session.parent.source != request.casting_card:
				game_view.register_selection_presentation_cleanup(session, casting_card_node)
			if not await game_view.animate_card_selection_preparation(casting_card_node):
				return null
			if not session.is_open:
				return null
	
	# Pass the request object directly — SelectionManager owns unpacking
	# (null = player rejected;  [] = player confirmed with no selection)
	return await selection_manager.start_selection_and_wait(self, request, session)

## ===== UNIFIED CARD FILTER SYSTEM =====
## Single source of truth for matching cards against filter criteria.
## Used by: effects, abilities, payment logic, targeting systems.

func _matches_card_filter(filter: String, possible_cards: Array[CardData] = [], source_card: CardData = null) -> Array[CardData]:
	"""Return all cards from possible_cards that match the filter string.
	
	If possible_cards is empty, searches all cards in play.
	
	Filter format supports AND (+) and OR (/) logic:
	- "Creature+YouCtrl" - creatures you control (AND)
	- "Creature+NonToken/Creature+Grown-up" - (non-token creatures) OR (Grown-up creatures)
	- Conditions separated by '+' (AND logic)
	- Branches separated by '/' (OR logic)
	
	Supported tokens:
	- "Card" - always matches (generic)
	- "Creature", "Instant", "Sorcery", "Spell", etc. - card type checks
	- "YouCtrl" / "You Control" - checks if player controls this card
	- "OppCtrl" / "Opponent Control" - checks if opponent controls this card
	- "Cost.N" - checks if card cost equals N
	- "NonToken" - filters out tokens
	- "Token" - only tokens
	- "HasReplace" - cards with Replace additional cost
	- Any other token - treated as subtype check (e.g., "Goblin", "Punglynd", "Grown-up")
	"""
	var all_cards: Array = possible_cards if not possible_cards.is_empty() else game_data.get_cards_in_play()
	var result_cards: Array[CardData] = []
	
	# Handle OR logic first - split by '/'
	var or_branches = filter.split("/")
	
	for branch in or_branches:
		var cards: Array = all_cards.duplicate()
		
		# Handle AND logic within this branch - split by '+'
		for condition in branch.split("+"):
			var tokens = condition.split(".")
			var token_index = 0
			while token_index < tokens.size():
				var key = tokens[token_index]
				
				match key:
					"", "Card":
						pass

					"Other":
						if not source_card:
							push_error("_matches_card_filter: Other requires a source card")
							cards = []
						else:
							cards = cards.filter(func(c): return c != source_card)
					
					"Creature":
						cards = cards.filter(func(c): return c.hasType(CardData.CardType.CREATURE))
					
					"Instant":
						cards = cards.filter(func(c): return c.hasType(CardData.CardType.SPELL))
					
					"Spell", "Sorcery":
						cards = cards.filter(func(c): return c.hasType(CardData.CardType.SPELL))
					
					"YouCtrl", "You Control":
						cards = cards.filter(func(c): return c.playerControlled)
					
					"OppCtrl", "Opponent Control":
						cards = cards.filter(func(c): return not c.playerControlled)
					
					"Token":
						cards = cards.filter(func(c): return c.isToken)
					
					"NonToken":
						cards = cards.filter(func(c): return not c.isToken)
					
					"HasReplace":
						cards = cards.filter(func(c): return c.hasAdditionalCosts() and c.additionalCosts.any(func(cost): return cost.get("cost_type", "") == "Replace"))
					
					"Cost":
						if token_index + 1 < tokens.size():
							var target_cost = int(tokens[token_index + 1])
							cards = cards.filter(func(c): return c.goldCost == target_cost)
							token_index += 1
						else:
							cards = []
					_:
						if key.begins_with("Might>"):
							var might_threshold_text := key.substr(6)
							if might_threshold_text.is_valid_int():
								var might_threshold := int(might_threshold_text)
								cards = cards.filter(func(c): return c.power > might_threshold)
							else:
								cards = []
						else:
							cards = cards.filter(func(c): return c.hasSubtype(key))
				
				token_index += 1
		
		# Add cards from this branch to results (union of all OR branches)
		for card in cards:
			if card not in result_cards:
				result_cards.append(card)
	
	return result_cards

func _requiresPlayerSelection(additional_costs: Array[Dictionary]) -> bool:
	"""Check if any additional costs require player selection (like sacrifice)"""
	return GameUtility._requiresPlayerSelection(additional_costs)

func _collectAllPlayerSelections(card_data: CardData, pre_selections: SelectionManager.CardPlaySelections = null) -> SelectionManager.CardPlaySelections:
	"""Collect all required player selections for a card before playing it"""
	var selection_data = SelectionManager.CardPlaySelections.new()
	
	# If pre-selections are provided, use them
	if pre_selections != null:
		print("🎯 Using provided pre-selections for card play")
		return pre_selections
	
	# Step 1: Check for alternative casting options (Replace)
	var has_replace = CardPaymentManagerAL.hasReplaceOption(card_data)
	print("🔍 [REPLACE CHECK] hasReplaceOption returned: ", has_replace, " for ", card_data.cardName)
	if has_replace:
		# Get valid replacement targets for selection
		var replace_cost_data = null
		for cost_data in card_data.additionalCosts:
			if cost_data.get("cost_type", "") == "Replace":
				replace_cost_data = cost_data
				break
		
		if replace_cost_data:
			var valid_targets = CardPaymentManagerAL.getValidReplaceTargets(card_data, replace_cost_data)
			if valid_targets.size() > 0:
				# TODO: Show CastChoice.tscn UI here - for now use selection manager
				var requirement = {
					"valid_card": "Any", # Already filtered
					"count": 1,
					"optional": true # Player can choose nothing to cast normally
				}
				
				# Check if we have pre-selected replace target
				var preselected_replace: Array[CardData] = []
				if pre_selections != null and pre_selections.replace_target != null:
					preselected_replace = [pre_selections.replace_target]
				
				SelectionRequest.reset()\
						.with_pool(valid_targets)\
						.optional()\
						.with_context("replace_for_" + card_data.cardName)\
						.with_casting_card(card_data)\
						.with_preselected(preselected_replace)
				var selected_replace_target = await start_card_selection()
				
				if selected_replace_target == null:
					selection_data.cancelled = true
					return selection_data
				elif selected_replace_target.size() > 0:
					selection_data.set_replace_target(selected_replace_target[0])
	
	# Step 2: Check for additional costs that require selection
	if card_data.hasAdditionalCosts():
		var additional_costs = card_data.getAdditionalCosts()
		if _requiresPlayerSelection(additional_costs):
			# Check for pre-selected sacrifice target cards
			var preselected_sacrifice: Array[CardData] = []
			if pre_selections != null and pre_selections.sacrifice_targets.size() > 0:
				preselected_sacrifice = pre_selections.sacrifice_targets
			
			var selected_cards = await _startAdditionalCostSelection(card_data, additional_costs, preselected_sacrifice)
			if selected_cards.is_empty():
				selection_data.cancelled = true
				return selection_data
			for card_selection in selected_cards:
				selection_data.add_sacrifice_target(card_selection)
	
	# Step 3: Check if spell requires targeting
	if card_data.hasType(CardData.CardType.SPELL):
		# Check for pre-selected spell targets
		var preselected_spell_targets: Array[CardData] = []
		if pre_selections != null and pre_selections.spell_targets.size() > 0:
			preselected_spell_targets = pre_selections.spell_targets
		
		var target_result: SelectionManager.SpellTargetSelection = await _getSpellTargetsIfRequired(card_data, preselected_spell_targets)
		if not target_result.success:
			selection_data.cancelled = true
			return selection_data
		for target in target_result.targets:
			selection_data.add_spell_target(target)
	
	return selection_data

func _spellRequiresTargeting(card_data: CardData) -> bool:
	"""True only when at least one spell effect has MANDATORY targeting (Optional$ false/absent)."""
	for spell_effect in card_data.spell_effects:
		var effect_parameters = spell_effect.get("effect_parameters", {})
		if Effect.requires_target(effect_parameters) and not effect_parameters.get("Optional", false):
			return true
	return false

func _getSpellTargetsIfRequired(card_data: CardData, preselected_targets: Array[CardData] = []) -> SelectionManager.SpellTargetSelection:
	"""Collect targets for every spell effect that needs them, in declaration order.
	
	Returns one slot per targeting effect, including null for skipped optional targets, consumed sequentially
	by _executeSpellWithTargets. Failure and cancellation have distinct statuses.
	"""
	# Pre-selections bypass the UI, not target legality.
	if not preselected_targets.is_empty():
		return _validate_spell_target_slots(card_data, preselected_targets)
	
	var all_targets: Array[CardData] = []
	
	for spell_effect in card_data.spell_effects:
		var params: Dictionary = spell_effect.get("effect_parameters", {})
		var valid_targets_str: String = params.get("ValidTargets", "")
		if valid_targets_str.is_empty():
			continue  # This effect has no targeting requirement
		
		var is_optional: bool = params.get("Optional", false)
		
		# Build the eligible pool (zone-aware)
		var pool: Array[CardData] = _resolve_spell_target_pool(valid_targets_str)
		
		if pool.is_empty():
			if not is_optional:
				print("⚠️ No valid targets for mandatory effect — spell cannot be cast")
				return SelectionManager.SpellTargetSelection.new(OperationResult.Status.FAILED)
			all_targets.append(null)
			continue  # Optional effect with empty pool → skip quietly
		
		# Choose how many the player must pick (default 1)
		SelectionRequest.reset()\
				.with_pool(pool)\
				.with_count(1)\
				.with_min_count(0 if is_optional else 1)\
				.with_description(valid_targets_str)\
				.with_context("spell_target_" + card_data.cardName)\
				.with_casting_card(card_data)
		var selected = await start_card_selection()
		
		# null = player cancelled; [] = confirmed with no selection (valid for optional)
		if selected == null:
			return SelectionManager.SpellTargetSelection.new(OperationResult.Status.DECLINED)
		if not is_optional and selected.is_empty():
			return SelectionManager.SpellTargetSelection.new(OperationResult.Status.FAILED)

		all_targets.append(selected[0] if not selected.is_empty() else null)

	return SelectionManager.SpellTargetSelection.new(OperationResult.Status.COMPLETED, all_targets)

func _validate_spell_target_slots(card: CardData, targets: Array[CardData]) -> SelectionManager.SpellTargetSelection:
	var slots: Array[CardData] = []
	for effect: Dictionary in card.spell_effects:
		var parameters: Dictionary = effect.get("effect_parameters", {})
		if not Effect.requires_target(parameters):
			continue
		var target: CardData = targets[slots.size()] if slots.size() < targets.size() else null
		if target == null:
			if not parameters.get("Optional", false):
				print("Cannot cast ", card.cardName, ": missing mandatory spell target")
				return SelectionManager.SpellTargetSelection.new(OperationResult.Status.FAILED)
		elif target not in _resolve_spell_target_pool(parameters["ValidTargets"]):
			print("Cannot cast ", card.cardName, ": ineligible spell target ", target.cardName)
			return SelectionManager.SpellTargetSelection.new(OperationResult.Status.FAILED)
		slots.append(target)
	return SelectionManager.SpellTargetSelection.new(OperationResult.Status.COMPLETED, slots)

func _resolve_spell_target_pool(valid_targets_str: String) -> Array[CardData]:
	"""Parse a ValidTargets string, extract an optional zone prefix, and return matching cards.
	
	Format:  [ZoneStr+]Filter
	  "Graveyard.Player+Creature"  → graveyard creatures you own
	  "Creature+OppCtrl"           → opponent-controlled in-play creatures
	  "Creature"                   → any in-play creature
	"""
	var filter_str = valid_targets_str
	var base_pool: Array[CardData] = []
	
	# Ordered list so longer prefixes are tested first
	const ZONE_STRINGS = [
		"Graveyard.Player", "Graveyard.Opponent",
		"Hand.Player", "Hand.Opponent",
		"Deck.Player", "Deck.Opponent",
		"Battlefield.Player",
	]
	
	var matched_zone = false
	for zone_str in ZONE_STRINGS:
		if valid_targets_str.begins_with(zone_str):
			var zone_enum = game_data.parse_zone_string_to_enum(zone_str, true)
			base_pool = game_data.get_cards_in_zone(zone_enum).duplicate()
			# Strip zone prefix + optional leading "+"
			var rest = valid_targets_str.substr(zone_str.length())
			filter_str = rest.trim_prefix("+")
			matched_zone = true
			break
	
	if not matched_zone:
		base_pool = game_data.get_cards_in_play()
	
	if filter_str.is_empty() or filter_str == "Card" or filter_str == "Any":
		return base_pool
	
	# Apply the remaining filter using GameUtility
	var criteria = GameUtility.parseCriteria(filter_str)
	var result: Array[CardData] = []
	for card in base_pool:
		if GameUtility.matchesCardDataCriteria(card, criteria):
			result.append(card)
	return result

func tryPayAndSelectsForCardPlay(card_data: CardData, selection_data: SelectionManager.CardPlaySelections, pay_cost: bool = true, destination_zone: GameZone.e = GameZone.e.UNKNOWN, context: ResolutionContext = null) -> OperationResult:
	"""Execute card play with all selections already collected"""
	var cancellation_context: ResolutionContext = context if context else ResolutionContext.new()
	cancellation_context.bind_interaction(interactions)
	if cancellation_context.is_cancelled():
		return OperationResult.new(OperationResult.Status.CANCELLED)
	# Validate that the card data is valid
	if not card_data:
		print("❌ CardData is invalid")
		return OperationResult.new(OperationResult.Status.FAILED)
	if selection_data.cancelled:
		return OperationResult.new(OperationResult.Status.DECLINED)
	if card_data.hasType(CardData.CardType.SPELL):
		var target_selection: SelectionManager.SpellTargetSelection = _validate_spell_target_slots(card_data, selection_data.spell_targets)
		if not target_selection.success:
			return OperationResult.new(target_selection.status)
	
	# Skip payment if pay_cost is false (e.g., casting from deck via effect)
	if not pay_cost:
		print("💫 Skipping payment for card (cast via effect)")
		return await _executeCardPlay(card_data, selection_data.spell_targets, destination_zone, context)
	
	# Pay costs first - selection_data stores CardData
	var sacrifice_targets_data: Array[CardData] = selection_data.sacrifice_targets
	
	# Validate Replace casting choice if selected
	if selection_data.replace_target != null:
		var replace_target_data: CardData = selection_data.replace_target
		
		# Verify the card actually has Replace option
		if not CardPaymentManagerAL.hasReplaceOption(card_data):
			print("❌ Card does not have Replace option")
			return OperationResult.new(OperationResult.Status.FAILED)
		
		# Verify the target is valid for Replace
		if not CardPaymentManagerAL.isValidReplaceTarget(card_data, replace_target_data):
			print("❌ Replace target is not valid for this card")
			return OperationResult.new(OperationResult.Status.FAILED)
		
		# Verify we can afford the Replace cost
		var replace_cost = CardPaymentManagerAL.calculateActualCost(card_data, [replace_target_data], destination_zone)
		if not game_data.has_gold(replace_cost, card_data):
			print("❌ Cannot afford Replace cost: ", replace_cost)
			return OperationResult.new(OperationResult.Status.FAILED)
	
	# Build selected cards array for payment processing (includes both sacrifice and replace targets)
	var selected_cards_data: Array[CardData] = sacrifice_targets_data.duplicate()
	if selection_data.replace_target != null:
		selected_cards_data.append(selection_data.replace_target)
	
	# Calculate payment requirements using CardPaymentManager
	var payment_info = CardPaymentManagerAL.tryPayCard(card_data, selected_cards_data, destination_zone)
	if not payment_info.success:
		print("❌ Failed to calculate payment for card")
		return OperationResult.new(OperationResult.Status.FAILED)
	
	# Execute payment: spend gold
	if not game_data.spend_gold(payment_info.gold_cost, card_data):
		print("❌ Failed to spend gold")
		return OperationResult.new(OperationResult.Status.FAILED)
	
	# Execute payment: sacrifice cards (game.gd handles movement)
	for sacrifice_card_data in payment_info.cards_to_sacrifice:
		var dest_zone = GameZone.e.GRAVEYARD_PLAYER if sacrifice_card_data.playerOwned else GameZone.e.GRAVEYARD_OPPONENT
		# Starting the payment event pays the cost even if a replacement prevents the move.
		await execute_move_card(sacrifice_card_data, dest_zone, GameZone.e.UNKNOWN, -1, "Sacrifice", card_data)
		if cancellation_context.is_cancelled():
			return OperationResult.new(OperationResult.Status.CANCELLED)
	
	return await _executeCardPlay(card_data, selection_data.spell_targets, destination_zone, context)

func _startAdditionalCostSelection(card_data: CardData, additional_costs: Array[Dictionary], preselected_cards: Array[CardData] = []) -> Array[CardData]:
	"""Start the selection process for paying additional costs and return selected cards"""
	
	# If pre-selected cards are provided, return them
	if preselected_cards.size() > 0:
		print("🎯 Using pre-selected additional cost cards: ", preselected_cards.map(func(c): return c.cardName))
		return preselected_cards
	
	# For now, handle only the first cost that requires selection
	# TODO: Handle multiple costs in sequence
	for cost_data in additional_costs:
		var cost_type = cost_data.get("cost_type", "")
		if cost_type == "SacrificePermanent":
			var required_count = cost_data.get("count", 1)
			var valid_card_filter = cost_data.get("valid_card", "Card")
			
			# Create selection requirement
			var requirement = {
				"valid_card": valid_card_filter,
				"count": required_count
			}
			
			# Query GameData for cards in play (MVC pattern)
			var cards_in_play_data = game_data.get_cards_in_play()
			
			# Filter CardData based on requirement
			var valid_card_data: Array[CardData] = []
			for cd in cards_in_play_data:
				var card_node = cd.get_card_object()
				if card_node and is_instance_valid(card_node) and _card_matches_requirement(card_node, requirement):
					valid_card_data.append(cd)
			
			# Start the selection process with CardData
			if valid_card_data.size() > 0:
				SelectionRequest.reset()\
						.with_pool(valid_card_data)\
						.with_count(required_count)\
						.with_description(valid_card_filter)\
						.with_context("sacrifice_for_" + card_data.cardName)\
						.with_casting_card(card_data)
				var selected_cards = await start_card_selection()
				# Treat null (cancelled) the same as empty — caller checks is_empty()
				return selected_cards if selected_cards != null else []
			else:
				print("❌ No valid cards found for selection: ", requirement)
				return []
	
	return []
	
	
func getControllerCards(playerSide = true) -> Array[Card]:
	"""Get all cards the player currently controls (in play)"""
	return GameUtility.getControllerCards(self, playerSide)

func can_card_move(card_data: CardData) -> bool:
	if card_data.is_tapped():
		print("⚠️ Cannot move card - already tapped: ", card_data.cardName)
		# Show visual feedback if card view exists
		var card = card_data.get_card_object()
		if card:
			game_view.show_floating_text(card.global_position, "Tapped", Color.ORANGE, self)
		return false
	return true

func exchange_card_positions_in_combat(card1_data: CardData, card2_data: CardData) -> bool:
	"""Exchange positions of two cards in combat zones (GridContainer3D system)
	
	Returns true if swap was successful, false otherwise
	"""
	# Get zones for both cards
	var zone1 = game_data.get_card_zone(card1_data)
	var zone2 = game_data.get_card_zone(card2_data)
	
	# Verify both cards are in combat zones
	if not GameZone.is_combat_zone(zone1) or not GameZone.is_combat_zone(zone2):
		print("❌ Cannot exchange positions - both cards must be in combat zones")
		return false
	
	# Verify both cards are in the same combat zone
	if zone1 != zone2:
		print("❌ Cannot exchange positions - cards must be in the same combat zone")
		return false
	
	# Get indices of both cards in the zone
	var index1 = game_data.get_card_combat_index(card1_data)
	var index2 = game_data.get_card_combat_index(card2_data)
	
	if index1 == -1 or index2 == -1:
		print("❌ Cannot exchange positions - cards not found in combat zone")
		return false
	
	# Swap positions in GameData
	var cards_in_zone = game_data.get_cards_in_zone(zone1)
	cards_in_zone[index1] = card2_data
	cards_in_zone[index2] = card1_data
	
	# Update visual positions (swap Card view objects in GridContainer3D)
	var card1_view = card1_data.get_card_object()
	var card2_view = card2_data.get_card_object()
	
	if card1_view and card2_view and is_instance_valid(card1_view) and is_instance_valid(card2_view):
		var parent = card1_view.get_parent()
		if parent is GridContainer3D and card2_view.get_parent() == parent:
			# Use move_child to swap their order in the parent
			parent.move_child(card1_view, index2)
			parent.move_child(card2_view, index1)
	
	return true

func trigger_phase(phase_name: String):
	"""Trigger all phase-based abilities for a specific phase"""
	if is_gameplay_cancelled():
		return
	match phase_name:
		"BetweenTurns":
			between_turns.emit()
			await resolve_queue()
		"BeginningOfTurn":
			await emit_game_event(TriggeredAbility.GameEventType.BEGINNING_OF_TURN, null)
		"EndOfTurn":
			await emit_game_event(TriggeredAbility.GameEventType.END_OF_TURN, null)
			if is_gameplay_cancelled():
				return
			await emit_game_event(TriggeredAbility.GameEventType.END_OF_TURN_CLEANUP, null)
			# Note: Cards no longer automatically return from combat at end of turn
		"TurnStarted":
			await emit_game_event(TriggeredAbility.GameEventType.TURN_STARTED, null)

func register_orphaned_ability(ability: TriggeredAbility):
	"""Register a triggered ability that's not attached to any card
	
	Used for delayed effects like 'Sacrifice at end of turn' created by spells.
	The ability's owner should be the spell that created it (for tracking).
	The ability will persist in play and trigger normally via signals.
	"""
	orphaned_abilities.append(ability)
	ability.register_to_game(self)
	
	var owner = ability.get_owner()
	var owner_name = owner.cardName if owner else "Unknown"
	print("🔗 [ORPHANED ABILITY] Registered: ", ability.get_description(), " (from ", owner_name, ")")

func unregister_orphaned_ability(ability: TriggeredAbility):
	"""Remove an orphaned ability and disconnect from signals"""
	if ability in orphaned_abilities:
		ability.unregister_from_game(self)
		orphaned_abilities.erase(ability)
		
		var owner = ability.get_owner()
		var owner_name = owner.cardName if owner else "Unknown"
		print("🗑️ [ORPHANED ABILITY] Unregistered: ", ability.get_description(), " (from ", owner_name, ")")

func _cleanup_one_shot_orphaned_abilities():
	"""Remove orphaned abilities marked for cleanup at end of turn
	
	This is called when END_OF_TURN_CLEANUP event fires.
	It removes any orphaned abilities that have cleanup_at_end_of_turn = true
	and haven't already been removed by one_shot.
	"""
	var to_remove: Array[TriggeredAbility] = []
	
	for ability in orphaned_abilities:
		# Check if ability has cleanup_at_end_of_turn flag
		if ability.cleanup_at_end_of_turn:
			to_remove.append(ability)
	
	for ability in to_remove:
		unregister_orphaned_ability(ability)
	
	if to_remove.size() > 0:
		print("🗑️ [ORPHANED ABILITY] Cleaned up ", to_remove.size(), " end-of-turn abilities")

func resolve_effect(effect: Effect, parameters: Dictionary, source: CardData) -> OperationResult:
	var context: ResolutionContext = ResolutionContext.from_parameters(parameters)
	context.bind_interaction(interactions)
	if context.is_cancelled():
		return OperationResult.new(OperationResult.Status.CANCELLED)
	parameters = parameters.duplicate()
	parameters["ResolutionContext"] = context
	effect_resolution_depth += 1
	var result: OperationResult = await effect._resolve(parameters, source, self)
	effect_resolution_depth -= 1
	if context.is_cancelled() or result.status == OperationResult.Status.CANCELLED:
		result.status = OperationResult.Status.CANCELLED
		return result
	request_state_based_actions()
	await resolve_queue()
	if context.is_cancelled():
		result.status = OperationResult.Status.CANCELLED
	return result

func resolve_queue():
	"""Resolve all resolvables in the queue one by one"""
	var cancellation: InteractionCoordinator.CancellationScope = interactions.cancellation_scope()
	if cancellation.is_cancelled():
		return
	if effect_resolution_depth > 0 or event_batch_depth > 0 or is_checking_state_based_actions:
		return
	await game_view.flush_resolved_events()
	if cancellation.is_cancelled():
		return
	await _settle_state_based_actions()
	if cancellation.is_cancelled():
		return
	await game_view.flush_resolved_events()
	if cancellation.is_cancelled():
		return
	if is_resolving_triggers:
		print("⚠️ [RESOLVABLE QUEUE] Already resolving, skipping nested resolution")
		return
	
	if not trigger_queue.has_resolvables() and countdown_sacrifices.is_empty():
		return
	
	print("🔄 [RESOLVABLE QUEUE] Starting resolution (", trigger_queue.size(), " resolvables)")
	is_resolving_triggers = true
	
	while not cancellation.is_cancelled() and (trigger_queue.has_resolvables() or not countdown_sacrifices.is_empty()):
		while not cancellation.is_cancelled() and trigger_queue.has_resolvables():
			var queued_resolvable = trigger_queue.get_next_resolvable()
			if not queued_resolvable:
				break
			if queued_resolvable.ability is Dictionary and queued_resolvable.ability.get("type") == "InstructionContinuation":
				await EffectFactory.execute_effect(
					queued_resolvable.ability["effect_type"], queued_resolvable.event_context,
					queued_resolvable.source_card_data, self)
			else:
				print("  ⚡ Resolving: ", queued_resolvable.source_card_data.cardName, " - ", queued_resolvable.ability.get_description())
				await AbilityManagerAL.executeAbilityEffect(queued_resolvable.source_card_data, queued_resolvable.ability, self, queued_resolvable.event_context)

		if not cancellation.is_cancelled() and not countdown_sacrifices.is_empty():
			var sacrifice: GameEventScript = countdown_sacrifices.pop_front()
			if GameZone.is_in_play(game_data.get_card_zone(sacrifice.source)):
				sacrifice.parameters["OriginZone"] = game_data.get_card_zone(sacrifice.source)
				var context: ResolutionContext = ResolutionContext.from_parameters(sacrifice.parameters)
				await event_resolver.resolve(sacrifice, self, context.lineage)
	is_resolving_triggers = false
	print("✅ [RESOLVABLE QUEUE] Resolution complete")

func defer_countdown_sacrifice(card_data: CardData, context: ResolutionContext) -> void:
	for pending: GameEventScript in countdown_sacrifices:
		if pending.source == card_data:
			return
	countdown_sacrifices.append(GameEventScript.new(EffectType.Type.MOVE_CARD, {
		"Targets": [card_data], "Cause": "Sacrifice",
		"DestinationZone": GameZone.e.GRAVEYARD_PLAYER if card_data.playerOwned else GameZone.e.GRAVEYARD_OPPONENT,
		"ResolutionContext": context, "eventOwner": context.event_owner, "eventOwnerRole": context.owner_role,
	}, card_data))

func emit_game_event(event_type: TriggeredAbility.GameEventType, card_data, event_context: Dictionary = {}):
	"""Emit a game event signal - abilities listening to this event will add themselves to the trigger queue"""
	_dispatch_game_event(event_type, card_data, event_context)
	await resolve_queue()

func _dispatch_game_event(event_type: TriggeredAbility.GameEventType, card_data, event_context: Dictionary = {}) -> void:
	match event_type:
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
			end_of_turn.emit(card_data)
		TriggeredAbility.GameEventType.END_OF_TURN_CLEANUP:
			end_of_turn_cleanup.emit()
			# Perform cleanup of orphaned abilities after signal is emitted
			_cleanup_one_shot_orphaned_abilities()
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
