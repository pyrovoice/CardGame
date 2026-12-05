@tool
extends Node3D
class_name GameView

signal presentations_flushed
signal blocking_presentation_changed

## GameView - View Layer for Card Game
##
## Manages all visual representations (Card nodes, animations, scene tree)
## Responds to controller (Game) commands to update visuals based on model (GameData)
##
## Responsibilities:
## - Create/destroy Card node views
## - Animate card movements
## - Manage Card node positions in zone containers
## - Handle visual effects and transitions
##
## Does NOT:
## - Make game logic decisions
## - Modify GameData directly
## - Handle input (that's Game's job via PlayerControl)

# Zone container references
@onready var player_hand: CardHand = $PlayerHand
@onready var extra_hand: CardHand = $ExtraHand
@onready var commander_hand: CardHand = $CommanderHand
@onready var deck: Deck = $Deck
@onready var deck_opponent: Deck = $DeckOpponent
@onready var extra_deck: CardContainer = $extraDeck
@onready var graveyard: Graveyard = $graveyard
@onready var graveyard_opponent: Graveyard = $graveyardOpponent
var combat_zones: Array[CombatZone] = []
@onready var channel_area: Area3D = $channelArea
@onready var card_choice_picker: CardChoicePicker = $UI/CardChoicePicker

# UI references
@onready var game_ui: GameUI = $UI
@onready var admin_button: Button = $UI/AdminButton
@onready var alternative_cast_choice: Control = $UI/AlternativeCastChoice
@onready var admin_scene: AdminConsole = $UI/AdminScene
@onready var container_visualizer: CardContainerVizualizer = $UI/CardContainerVizualizer
@onready var main_action_button: Button = $UI/mainActionButton
@onready var secondary_action_button: Button = $UI/secondaryActionButton

# Action button stack — each entry is {main: {text, callback} or null, secondary: {text, callback} or null}.
# null config = hidden. Bottom entry = defaults (set by setup_ui_connections).
var _btn_stack: Array[Dictionary] = []

# Headless mode - skips all animations and visual updates
var headless: bool = false
var _pending_presentations: Array[Dictionary] = []
var _presenting_events: bool = false
var _pending_card_layouts: Dictionary[int, Node3D] = {}
var _collecting_combat: bool = false
var _combat_hits: Array[Dictionary] = []
var _combat_presentations: Array[Dictionary] = []
var _deferred_combat_damage: Dictionary[CardData, int] = {}
var _blocking_playbacks: Dictionary[CardAnimator.Playback, bool] = {}
var _pending_commands: Dictionary[CardData, PlayerCommand] = {}
var _pending_labels: Dictionary[CardData, Label3D] = {}
var _playing_combat: bool = false
var _card_views: Dictionary[int, WeakRef] = {}
var _opponent_formation_snapshot: Array = []
var _formation_previews_ready: bool = false

func _process(_delta: float) -> void:
	if not _formation_previews_ready or headless:
		return
	var game: Game = get_parent() as Game
	_refresh_end_turn_button()
	if game.is_gameplay_cancelled() or game.playerControlLock.isLocked() or game.interactions.is_busy() \
			or game.runtime.resolution.effect_depth > 0 or game.runtime.resolution.event_batch_depth > 0 \
			or game.runtime.resolution.is_checking_state or game.runtime.resolution.is_resolving_triggers \
			or has_blocking_presentation():
		return
	# Read authoritative formations, not effect notifications: even direct model
	# edits and size changes without dirty_data are reflected at the next idle frame.
	var snapshot: Array = []
	for index: int in range(combat_zones.size()):
		var location: CombatLocationData = game.game_data.get_combat_location(index)
		var view: CombatZone = combat_zones[index]
		snapshot.append([location.isCombatStarted, location.isCombatResolved.value,
			view.opponent_side.transform, view.opponent_camp.transform])
		for zone: GameZone.e in [GameZone.combat_zone_for(index, false), GameZone.camp_zone_for(index, false)]:
			var formation: Array = []
			for card: CardData in game.game_data.get_cards_in_zone(zone):
				formation.append([card.get_instance_id(), card.get_combat_size()])
			snapshot.append(formation)
	if snapshot == _opponent_formation_snapshot:
		return
	_opponent_formation_snapshot = snapshot
	for index: int in range(combat_zones.size()):
		var view: CombatZone = combat_zones[index]
		if not game.game_data.get_combat_location(index).isCombatStarted:
			_refresh_grid_layout(view.opponent_side)
		_refresh_grid_layout(view.opponent_camp)

func _opponent_preview_position(card: CardData, index: int) -> Vector3:
	var data: GameData = (get_parent() as Game).game_data
	var location: CombatLocationData = data.get_combat_location(index)
	if location.isCombatStarted or location.isCombatResolved.value:
		return Vector3.INF
	var camp: GameZone.e = GameZone.camp_zone_for(index, false)
	if card.current_zone != camp:
		return Vector3.INF
	var column: int = 0
	for existing: CardData in data.get_cards_in_zone(GameZone.combat_zone_for(index, false)):
		column += existing.get_combat_size()
	for existing: CardData in data.get_cards_in_zone(camp):
		if existing == card:
			var view: CombatZone = combat_zones[index]
			var target := Vector3((column + (card.get_combat_size() - 1) / 2.0) * view.opponent_side.spacing,
				0.1, (column / view.opponent_side.grid_size_x) * view.opponent_side.spacing)
			return view.opponent_camp.to_local(view.opponent_side.to_global(target))
		column += existing.get_combat_size()
	return Vector3.INF

func get_card_view(card_data: CardData) -> Card:
	if card_data == null:
		return null
	var card_id: int = card_data.get_instance_id()
	var view_ref: WeakRef = _card_views.get(card_id) as WeakRef
	if view_ref == null:
		return null
	var card_view: Card = view_ref.get_ref() as Card
	if not is_instance_valid(card_view) or card_view.is_queued_for_deletion() or card_view.cardData != card_data:
		_card_views.erase(card_id)
		return null
	return card_view

func _register_card_view(card_data: CardData, card_view: Card) -> void:
	if card_data != null and is_instance_valid(card_view):
		_card_views[card_data.get_instance_id()] = weakref(card_view)

func _unregister_card_view(card_data: CardData, card_view: Card) -> void:
	if card_data == null:
		return
	if get_card_view(card_data) == card_view:
		_card_views.erase(card_data.get_instance_id())

func _exit_tree() -> void:
	_card_views.clear()

func has_blocking_presentation() -> bool:
	return _playing_combat or _collecting_combat or not _blocking_playbacks.is_empty()

func _track_gameplay(animation: CardAnimator.Playback) -> void:
	_blocking_playbacks[animation] = true
	animation.settled.connect(_on_gameplay_settled.bind(animation), CONNECT_ONE_SHOT)
	blocking_presentation_changed.emit()

func _on_gameplay_settled(animation: CardAnimator.Playback) -> void:
	_blocking_playbacks.erase(animation)
	blocking_presentation_changed.emit()

func hold_pending_command(command: PlayerCommand) -> void:
	_pending_commands[command.card] = command
	var card_view: Card = get_card_view(command.card)
	if not is_instance_valid(card_view):
		return
	var label := Label3D.new()
	label.text = "Queued"
	label.font_size = 48
	label.pixel_size = 0.002
	label.rotation.x = -PI / 2
	label.position.y = 0.02
	card_view.card_representation.add_child(label)
	_pending_labels[command.card] = label

func release_pending_command(command: PlayerCommand, restore: bool) -> void:
	if command.card == null:
		return
	if _pending_commands.get(command.card) != command:
		return
	_pending_commands.erase(command.card)
	var label: Label3D = _pending_labels.get(command.card)
	_pending_labels.erase(command.card)
	if is_instance_valid(label):
		label.queue_free()
	if restore:
		restore_player_card_layout(command.card)

func restore_player_card_layout(card: CardData) -> void:
	if not is_instance_valid(card) or _pending_commands.has(card):
		return
	var card_view: Card = get_card_view(card)
	if not is_instance_valid(card_view) or not card_view.is_inside_tree():
		return
	if card_view.getAnimator().current_animation_priority >= CardAnimator.Priority.GAMEPLAY:
		return
	var container: Node = card_view.get_parent()
	if container is CardHand or container is GridContainer3D:
		var positions: Dictionary = container.get_card_positions()
		if positions.has(card_view):
			card_view.setPositionWithoutMovingRepresentation(positions[card_view], false)
	card_view.getAnimator().go_to_rest()

func show_command_rejection(command: PlayerCommand) -> void:
	print("Player command rejected: ", command.reason)
	var card_view: Card = get_card_view(command.card) if command.card else null
	if is_instance_valid(card_view):
		show_floating_text(card_view.global_position, command.reason, Color.ORANGE, get_parent())
	elif not headless:
		show_floating_text(Vector3.ZERO, command.reason, Color.ORANGE, get_parent())

const CARD_SCENE = preload("res://Game/scenes/Card.tscn")
const CASTING_POSITION := Vector3(2.5, 1.4, 1)
const SELECTION_POSITION := Vector3(3.1, 1.4, 1)

# Container visualizer instance (created on demand)
var current_viewing_container: CardContainer = null

# --- Battlefield focus ---
# Positions are derived at runtime from the middle zone's authored position (see setup()),
# so wide/focused layouts always match wherever the zones actually start, instead of a
# hardcoded value that can drift out of sync with the scene.
var _reference_zone_position: Vector3 = Vector3.ZERO
var _focus_tween: Tween = null
const _FOCUSED_SCALE := Vector3(1.0, 1.0, 1.0)
const _FOCUS_TWEEN_DURATION := 0.35
const _FOCUS_SPACING := 6.5

func _init():
	pass

## Initialize view by finding all child nodes from itself
func setup(is_headless: bool = false) -> void:
	headless = is_headless
	# Combat zones
	combat_zones = [
		get_node("combatZone"),
		get_node("combatZone2"),
		get_node("combatZone3")
	]
	# Capture the middle zone's authored position as the shared y/z reference for
	# both the wide and focused layouts, so switching states never moves zones
	# away from where they start in the scene.
	_reference_zone_position = combat_zones[1].position
	if Engine.is_editor_hint():
		return
	var data: GameData = (get_parent() as Game).game_data
	if not data.combat_positions_changed.is_connected(_on_combat_positions_changed):
		data.combat_positions_changed.connect(_on_combat_positions_changed)
	for zone: CombatZone in combat_zones:
		var completion_callback: Callable = func(_resolved: bool) -> void: _refresh_end_turn_button()
		data.get_combat_location(combat_zones.find(zone)).isCombatResolved.value_changed.connect(completion_callback)
		zone.ally_side.combat_column_provider = data.get_combat_column
		zone.opponent_side.combat_column_provider = data.get_combat_column
		zone.opponent_camp.position_provider = _opponent_preview_position.bind(combat_zones.find(zone))
		var resize_callback: Callable = _refresh_grid_layout.bind(zone.opponent_camp, null, null, false)
		if not zone.grid_transforms_changed.is_connected(resize_callback):
			zone.grid_transforms_changed.connect(resize_callback)
		if not zone.card_placement_requested.is_connected(_place_card_in_grid):
			zone.card_placement_requested.connect(_place_card_in_grid)
		for grid: GridContainer3D in [zone.ally_side, zone.opponent_side, zone.ally_camp, zone.opponent_camp]:
			var callback: Callable = _on_grid_layout_changed.bind(grid)
			if not grid.layout_changed.is_connected(callback):
				grid.layout_changed.connect(callback)
	for hand: CardHand in [player_hand, extra_hand, commander_hand,
			combat_zones[0].lieutenant_hand, combat_zones[1].lieutenant_hand, combat_zones[2].lieutenant_hand]:
		var callback: Callable = _on_hand_layout_changed.bind(hand)
		if not hand.layout_changed.is_connected(callback):
			hand.layout_changed.connect(callback)
	_formation_previews_ready = true
	set_battlefield_focus(-1, 0.0)

func _on_combat_positions_changed(zone: GameZone.e) -> void:
	var location: CombatZone = combat_zones[GameZone.location_index_of(zone)]
	var grid: GridContainer3D = location.ally_side if GameZone.is_player_zone(zone) else location.opponent_side
	_refresh_grid_layout(grid)

func _place_card_in_grid(card: Card, grid: GridContainer3D) -> void:
	var was_in_tree: bool = card.is_inside_tree()
	var visual_start: Vector3 = card.card_representation.global_position if was_in_tree else Vector3.ZERO
	if card.get_parent() != grid:
		if card.get_parent():
			card.reparent(grid, false)
		else:
			grid.add_child(card)
	card.scale.x = card.cardData.get_combat_size()
	card.position = grid.get_card_positions()[card]
	if was_in_tree:
		card.card_representation.global_position = visual_start
	else:
		card.card_representation.position = Vector3.ZERO
	_refresh_grid_layout(grid, null, card)

func _on_grid_layout_changed(exiting_node: Node, grid: GridContainer3D) -> void:
	if exiting_node is Card:
		exiting_node.scale.x = 1.0
	_refresh_grid_layout(grid, exiting_node)

func _refresh_grid_layout(grid: GridContainer3D, exiting_node: Node = null, placed_card: Card = null, animate: bool = true) -> void:
	if is_queued_for_deletion() or grid.is_queued_for_deletion() or not grid.is_inside_tree():
		return
	var positions: Dictionary[Card, Vector3] = grid.get_card_positions(exiting_node)
	for card: Card in positions:
		if card == placed_card or _defer_busy_card_layout(card, grid):
			continue
		var target: Vector3 = positions[card]
		if card.position.is_equal_approx(target) and card.card_representation.position.is_zero_approx():
			continue
		if not animate:
			card.position = target
			card.scale.x = card.cardData.get_combat_size()
			continue
		var visual_start: Vector3 = card.card_representation.global_position
		card.position = target
		card.scale.x = card.cardData.get_combat_size()
		card.card_representation.global_position = visual_start
		card.getAnimator().go_to_rest()

func _on_hand_layout_changed(exiting_node: Node, hand: CardHand) -> void:
	_refresh_hand_layout(hand, [], exiting_node)

func _refresh_hand_layout(hand: CardHand, added_cards: Array[Card] = [], exiting_node: Node = null) -> void:
	if is_queued_for_deletion() or hand.is_queued_for_deletion() or not hand.is_inside_tree():
		return
	var positions: Dictionary[Card, Vector3] = hand.get_card_positions(exiting_node)
	for card: Card in positions:
		if _defer_busy_card_layout(card, hand):
			continue
		var target: Vector3 = positions[card]
		if card in added_cards:
			target.y = 0.0
			target.z = 0.0
			card.setPositionWithoutMovingRepresentation(target)
			card.getAnimator().go_to_rest()
		elif not card.position.is_equal_approx(target):
			card.getAnimator().slide_to_position(target)

func _defer_busy_card_layout(card: Card, container: Node3D) -> bool:
	if _pending_commands.has(card.cardData):
		return true
	var animator: CardAnimator = card.getAnimator()
	if not animator.is_being_dragged() and animator.current_animation_priority < CardAnimator.Priority.GAMEPLAY:
		return false
	var card_id: int = card.get_instance_id()
	var already_pending: bool = _pending_card_layouts.has(card_id)
	_pending_card_layouts[card_id] = container
	if not already_pending:
		var callback: Callable = _resume_card_layout.bind(card_id, weakref(card))
		if animator.is_being_dragged():
			animator.drag_ended.connect(_resume_dragged_card_layout.bind(card_id, weakref(card)), CONNECT_ONE_SHOT | CONNECT_DEFERRED)
		else:
			animator.current_animation.settled.connect(callback, CONNECT_ONE_SHOT | CONNECT_DEFERRED)
	return true

func _resume_dragged_card_layout(_card: Card, card_id: int, card_ref: WeakRef) -> void:
	_resume_card_layout(card_id, card_ref)

func _resume_card_layout(card_id: int, card_ref: WeakRef) -> void:
	var container: Node3D = _pending_card_layouts.get(card_id)
	_pending_card_layouts.erase(card_id)
	var card: Card = card_ref.get_ref() as Card
	if not is_instance_valid(card) or not is_instance_valid(container) or card.get_parent() != container:
		return
	if container is GridContainer3D:
		_refresh_grid_layout(container)
	elif container is CardHand:
		_refresh_hand_layout(container)

## Create a Card view node for the given CardData
func create_card_view(card_data: CardData, zone: GameZone.e = GameZone.e.UNKNOWN) -> Card:
	if headless:
		return get_card_view(card_data) if card_data else null
	
	# Container zones (deck, graveyard) don't need Card 3D nodes - only 2D visualizer
	if _is_container_zone(zone):
		return null

	var card: Card = CARD_SCENE.instantiate()
	if not card:
		push_error("GameView.create_card_view: Failed to instantiate Card scene")
		return null

	if card_data:
		card.setData(card_data)
		_register_card_view(card_data, card)
		card.name = card_data.cardName + "_" + str(Game.getObjectCountAndIncrement())

	var game = get_parent() as Game
	card.ready.connect(func() -> void: card.getAnimator().gameplay_started.connect(_track_gameplay), CONNECT_ONE_SHOT)

	if zone != GameZone.e.UNKNOWN:
		var zone_container = get_zone_container(zone)
		if zone_container is CombatZone:
			# Combat/Camp zones must route through the CombatZone helpers so the card lands in the
			# correct GridContainer3D slot instead of the zone's origin.
			if GameZone.is_camp_zone(zone):
				zone_container.place_in_camp(card)
			else:
				zone_container.set_card(card)
		elif zone_container:
			zone_container.add_child(card)
			
			# Arrange hand when adding cards to hand zones (for non-draw effects like CreateCard)
			if zone_container is CardHand:
				# Cards in player hand should be face-up
				if zone == GameZone.e.HAND_PLAYER and card_data:
					card_data.is_facedown = false
					card.updateDisplay()
				arrange_hand(zone_container, [card])
		else:
			game.add_child(card)
		
		# Set card size based on zone: cards in hand are big, everywhere else is small
		if not (zone_container is CardHand):
			card.getAnimator().make_small()
	
	# Connect to highlight manager AFTER card is in tree so @onready variables are initialized
	if game:
		game.connect_card_to_highlight_manager(card)

	return card

func _is_container_zone(zone: GameZone.e) -> bool:
	return zone == GameZone.e.DECK_PLAYER or \
		zone == GameZone.e.DECK_OPPONENT or \
		zone == GameZone.e.DECK_AGGRO or \
		zone == GameZone.e.DECK_CONTROL or \
		zone == GameZone.e.DECK_COMBO or \
		zone == GameZone.e.DECK_COMMANDER or \
		zone == GameZone.e.GRAVEYARD_PLAYER or \
		zone == GameZone.e.GRAVEYARD_OPPONENT or \
		zone == GameZone.e.EXTRA_DECK_PLAYER

func get_target_node_for_zone(zone: GameZone.e) -> Node3D:
	var zone_container = get_zone_container(zone)
	if zone_container and zone_container is Node3D:
		return zone_container as Node3D
	return null

func _get_or_create_card_for_zone_move(card_data: CardData) -> Card:
	var card: Card = get_card_view(card_data) if card_data else null
	if card and is_instance_valid(card):
		return card

	if not card_data:
		push_error("GameView._get_or_create_card_for_zone_move: card_data is null")
		return null

	# No existing card view - create a temporary one for animation.
	# (Card was in a container zone like graveyard/deck, so no persistent view existed.)
	card = CARD_SCENE.instantiate()
	if card:
		card.setData(card_data)
		_register_card_view(card_data, card)
		card.name = card_data.cardName + "_temp_" + str(Game.getObjectCountAndIncrement())
		add_child(card)
	return card

func move_card_to_zone(card_data: CardData, target_zone: GameZone.e, duration: float = 0.5, local_target_offset: Vector3 = Vector3.INF, turn_face_up: bool = true, make_small_before_move: bool = false) -> void:
	if headless:
		return

	var card = _get_or_create_card_for_zone_move(card_data)
	if not card:
		push_error("GameView.move_card_to_zone: Could not get or create card view")
		return

	var target_node = get_target_node_for_zone(target_zone)
	if not target_node:
		push_error("GameView.move_card_to_zone: Could not resolve target node for zone " + str(GameZone.e.keys()[target_zone]))
		return

	var final_local_target = local_target_offset
	if final_local_target == Vector3.INF:
		if GameZone.is_camp_zone(target_zone):
			var combat_zone = get_zone_container(target_zone) as CombatZone

			if turn_face_up:
				card.setFlip(true)
			if make_small_before_move:
				card.getAnimator().make_small()

			var visual_start = card.card_representation.global_position
			combat_zone.place_in_camp(card)
			card.card_representation.global_position = visual_start

			var tween = card.getAnimator().settle_to_slot(duration)
			await tween.wait()
			return
		else:
			final_local_target = Vector3.ZERO
			if target_node is CardHand:
				var incoming_cards: Array[Card] = [card]
				var positions: Dictionary[Card, Vector3] = target_node.get_card_positions(null, incoming_cards)
				final_local_target = Vector3(positions[card].x, 0, 0)

	if turn_face_up:
		card.setFlip(true)

	if make_small_before_move:
		card.getAnimator().make_small()

	var visual_start: Vector3 = card.card_representation.global_position
	GameUtility.reparentCardWithoutMovingRepresentation(card, target_node, final_local_target)
	card.scale = Vector3.ONE
	card.card_representation.global_position = visual_start
	var tween = card.getAnimator().move_to_position(final_local_target, duration)
	if target_node is CardHand:
		_refresh_hand_layout(target_node)
	if not await tween.wait():
		return
	
	# If moving to a container zone, destroy the temporary Card 3D object after animation
	if _is_container_zone(target_zone) and is_instance_valid(card):
		print("📦 [VIEW] Destroying temporary Card 3D after animation to container zone: ", GameZone.e.keys()[target_zone])
		card.queue_free()

func get_zone_container(zone: GameZone.e) -> Node:
	match zone:
		GameZone.e.HAND_PLAYER:
			return player_hand
		GameZone.e.HAND_COMMANDER:
			return commander_hand
		GameZone.e.HAND_AGGRO:
			return combat_zones[0].get_lieutenant_hand() if combat_zones.size() > 0 else null
		GameZone.e.HAND_CONTROL:
			return combat_zones[1].get_lieutenant_hand() if combat_zones.size() > 1 else null
		GameZone.e.HAND_COMBO:
			return combat_zones[2].get_lieutenant_hand() if combat_zones.size() > 2 else null
		GameZone.e.GRAVEYARD_PLAYER:
			return graveyard
		GameZone.e.GRAVEYARD_OPPONENT:
			return graveyard_opponent
		GameZone.e.DECK_PLAYER:
			return deck
		GameZone.e.DECK_OPPONENT, GameZone.e.DECK_COMMANDER:
			return deck_opponent
		GameZone.e.DECK_AGGRO:
			return combat_zones[0].get_lieutenant_deck() if combat_zones.size() > 0 else null
		GameZone.e.DECK_CONTROL:
			return combat_zones[1].get_lieutenant_deck() if combat_zones.size() > 1 else null
		GameZone.e.DECK_COMBO:
			return combat_zones[2].get_lieutenant_deck() if combat_zones.size() > 2 else null
		GameZone.e.EXTRA_DECK_PLAYER:
			return extra_deck
		GameZone.e.COMBAT_PLAYER_1, GameZone.e.COMBAT_OPPONENT_1, GameZone.e.LOCATION_1_PLAYER_CAMP, GameZone.e.LOCATION_1_OPPONENT_CAMP:
			return combat_zones[0] if combat_zones.size() > 0 else null
		GameZone.e.COMBAT_PLAYER_2, GameZone.e.COMBAT_OPPONENT_2, GameZone.e.LOCATION_2_PLAYER_CAMP, GameZone.e.LOCATION_2_OPPONENT_CAMP:
			return combat_zones[1] if combat_zones.size() > 1 else null
		GameZone.e.COMBAT_PLAYER_3, GameZone.e.COMBAT_OPPONENT_3, GameZone.e.LOCATION_3_PLAYER_CAMP, GameZone.e.LOCATION_3_OPPONENT_CAMP:
			return combat_zones[2] if combat_zones.size() > 2 else null
		_:
			push_error("GameView.get_zone_container: Unknown zone: " + str(zone))
			return null

func _deck_zone_for_hand(hand_zone: GameZone.e) -> GameZone.e:
	"""Map a hand zone to the deck zone cards are drawn from into it"""
	match hand_zone:
		GameZone.e.HAND_PLAYER: return GameZone.e.DECK_PLAYER
		GameZone.e.HAND_AGGRO: return GameZone.e.DECK_AGGRO
		GameZone.e.HAND_CONTROL: return GameZone.e.DECK_CONTROL
		GameZone.e.HAND_COMBO: return GameZone.e.DECK_COMBO
		_: return GameZone.e.DECK_OPPONENT

## Animate card from deck to hand (complete flow)
func animate_deck_to_hand(card_data: CardData, dest_zone: GameZone.e) -> void:
	"""Complete deck-to-hand animation: creates card view, animates draw, arranges hand"""
	if headless:
		return
	
	var card: Card = get_card_view(card_data)
	if not card:
		push_error("GameView.animate_deck_to_hand: No view exists for card")
		return
	
	# Get destination hand container
	var dest_hand = get_zone_container(dest_zone)
	if not dest_hand or not dest_hand is CardHand:
		push_error("GameView.animate_deck_to_hand: Invalid hand container")
		return
	
	# Get deck position for animation origin
	var deck_container = get_zone_container(_deck_zone_for_hand(dest_zone)) as Deck
	var origin_pos = deck_container.global_position
	
	# Set card properties
	card.setFlip(true)
	card.global_position = origin_pos
	
	# Create draw animation
	var draw_position = Vector3(0, 2, 1)
	var animator = card.getAnimator()
	var tween = animator.draw_card(
		origin_pos,
		draw_position,
		dest_hand.global_position,
		0.0,
		card_data.playerControlled and card_data.is_facedown
	)
	
	# Reparent to destination hand
	GameUtility.reparentCardWithoutMovingRepresentation(card, dest_hand)
	
	# Wait for animation to complete
	if not await tween.wait():
		return
	
	# Arrange cards in hand
	arrange_hand(dest_hand, [card])

## Animate card entering battlefield
func animate_card_to_battlefield(card_data: CardData, dest_zone: GameZone.e) -> void:
	await move_card_to_zone(card_data, dest_zone, 0.4, Vector3.INF, true, true)

## Animate card to graveyard
func animate_card_to_graveyard(card_data: CardData, graveyard_zone: GameZone.e) -> void:
	await move_card_to_zone(card_data, graveyard_zone, 0.5)

## Animate card to combat zone
func animate_card_to_combat(card_data: CardData, combat_spot: GameZone.e, targetPosition: int = -1) -> void:
	if headless:
		return
	
	var card: Card = _get_or_create_card_for_zone_move(card_data)
	if not card:
		push_error("GameView.animate_card_to_combat: No view exists for card")
		return

	var combat_zone = get_zone_container(combat_spot) as CombatZone
	if not combat_zone:
		push_error("GameView.animate_card_to_combat: Invalid combat spot zone " + str(GameZone.e.keys()[combat_spot]))
		return

	# Get target container based on player team
	var ally_team: bool = card_data.playerControlled
	var target_container = combat_zone.ally_side if ally_team else combat_zone.opponent_side
	
	# Save visual position before reparenting
	var visual_start = card.card_representation.global_position
	
	# Reparent to correct slot (reorganize sets card.position = slot)
	combat_zone.set_card(card, targetPosition)
	
	# Restore visual position (reorganize's go_to_rest may have partially moved it)
	card.card_representation.global_position = visual_start
	
	# Animate representation to slot with a visible duration
	var tween = card.getAnimator().settle_to_slot()
	await tween.wait()

## Animate card back to base from combat
func animate_card_to_base(card_data: CardData, targetZone: GameZone.e) -> void:
	await move_card_to_zone(card_data, targetZone, 0.8, Vector3.INF, true, true)

## Destroy a card view and clean up
func destroy_card_view(card_data: CardData) -> void:
	if headless:
		return
	
	var card: Card = get_card_view(card_data)
	if not card:
		return
	_unregister_card_view(card_data, card)
	
	if card.get_parent():
		card.get_parent().remove_child(card)
	
	card.queue_free()

## Channel a card view (visual feedback for channeling)
func channel_card_view(card_data: CardData) -> void:
	if headless:
		return
	
	print("Channeled: ", card_data.cardName)
	# TODO: Add channeling animation here.
	# For now, just destroy the view
	destroy_card_view(card_data)

## Update hand arrangement
func arrange_hand(hand_zone: CardHand, cards: Array[Card] = []) -> void:
	for card: Card in cards:
		if card.get_parent() != hand_zone:
			GameUtility.reparentWithoutMoving(card, hand_zone)
	_refresh_hand_layout(hand_zone, cards)

## Setup UI connections and bindings
func setup_ui_connections(game_data: GameData, on_main_action_callback: Callable, on_admin_callback: Callable) -> void:
	# Setup UI to follow game data signals
	game_ui.setup_game_data(game_data)

	# Route through dispatchers so the stack can override behavior
	main_action_button.pressed.connect(_dispatch_main_action)
	secondary_action_button.pressed.connect(_dispatch_secondary_action)
	admin_button.pressed.connect(on_admin_callback)

	# Push defaults — text from scene, callbacks from game
	_btn_stack = [{
		"main": {"text": main_action_button.text, "callback": on_main_action_callback},
		"secondary": null
	}]
	_apply_buttons_top()

func _dispatch_main_action() -> void:
	_refresh_end_turn_button()
	if main_action_button.disabled:
		return
	if not _btn_stack.is_empty():
		var cfg = _btn_stack.back().get("main", null)
		if cfg and cfg.get("callback", Callable()).is_valid():
			cfg["callback"].call()

func _dispatch_secondary_action() -> void:
	if not _btn_stack.is_empty():
		var cfg = _btn_stack.back().get("secondary", null)
		if cfg and cfg.get("callback", Callable()).is_valid():
			cfg["callback"].call()

## Session cleanup releases only its own controls before publishing completion.
func set_session_action_buttons(session: InteractionCoordinator.Session, main_config: Variant, secondary_config: Variant) -> void:
	if not (get_parent() as Game).interactions.owns(session):
		push_error("GameView: action buttons require the active interaction session")
		return
	for entry: Dictionary in _btn_stack:
		if entry.get("owner") == session:
			entry["main"] = main_config
			entry["secondary"] = secondary_config
			_apply_buttons_top()
			return
	_btn_stack.push_back({"owner": session, "main": main_config, "secondary": secondary_config})
	session.add_cleanup(release_session_action_buttons.bind(session))
	_apply_buttons_top()

func release_session_action_buttons(session: InteractionCoordinator.Session) -> void:
	for index: int in range(_btn_stack.size() - 1, 0, -1):
		if _btn_stack[index].get("owner") == session:
			_btn_stack.remove_at(index)
			_apply_buttons_top()
			return

func _apply_buttons_top() -> void:
	if _btn_stack.is_empty():
		return
	var entry = _btn_stack.back()
	_configure_button(main_action_button, entry.get("main", null))
	_configure_button(secondary_action_button, entry.get("secondary", null))
	_refresh_end_turn_button()

func _refresh_end_turn_button() -> void:
	if _btn_stack.size() == 1:
		main_action_button.disabled = (get_parent() as Game).combat.has_active_combat()

func _configure_button(btn: Button, config) -> void:
	if config == null:
		btn.visible = false
	else:
		btn.visible = true
		btn.text = config.get("text", btn.text)
		btn.disabled = config.get("disabled", false)

## Set zone names for GameData queries
func set_zone_names() -> void:
	deck.zone_name = GameZone.e.DECK_PLAYER
	deck_opponent.zone_name = GameZone.e.DECK_OPPONENT
	extra_deck.zone_name = GameZone.e.EXTRA_DECK_PLAYER
	graveyard.zone_name = GameZone.e.GRAVEYARD_PLAYER
	graveyard_opponent.zone_name = GameZone.e.GRAVEYARD_OPPONENT
	if combat_zones.size() > 0:
		combat_zones[0].get_lieutenant_deck().zone_name = GameZone.e.DECK_AGGRO
	if combat_zones.size() > 1:
		combat_zones[1].get_lieutenant_deck().zone_name = GameZone.e.DECK_CONTROL
	if combat_zones.size() > 2:
		combat_zones[2].get_lieutenant_deck().zone_name = GameZone.e.DECK_COMBO

## Update deck visual size
func update_deck_visuals() -> void:
	deck.update_size()
	deck_opponent.update_size()
	for combat_zone in combat_zones:
		combat_zone.get_lieutenant_deck().update_size()

## Get graveyard for player or opponent
func get_graveyard(is_player: bool) -> Graveyard:
	return graveyard if is_player else graveyard_opponent

## Show extra hand and hide player hand
const HAND_OFFSCREEN_Y := -1000.0
const HAND_DEFAULT_POSITION := Vector3(-0.072, 1.721, 2.165)

func show_extra_hand() -> void:
	player_hand.position.y = HAND_OFFSCREEN_Y
	extra_hand.position = HAND_DEFAULT_POSITION
	player_hand.hide()
	extra_hand.show()

## Hide extra hand and show player hand
func hide_extra_hand() -> void:
	extra_hand.position.y = HAND_OFFSCREEN_Y
	player_hand.position = HAND_DEFAULT_POSITION
	extra_hand.hide()
	player_hand.show()

## Toggle extra deck view (handles show/hide logic)
## Returns: true if extra hand is now visible, false if hidden
func toggle_extra_deck_view() -> bool:
	if extra_hand.visible:
		hide_extra_hand()
		return false
	elif extra_deck.outline.visible:
		show_extra_hand()
		return true
	return false

## Arrange extra deck cards in hand (for display only)
func arrange_extra_deck_hand(castable_cards: Array[CardData]) -> void:
	if headless:
		return
	
	var spacing = 0.8  # Horizontal spacing between cards
	var loopC = 0
	
	# Clear existing cards
	for c in extra_hand.get_children():
		c.queue_free()
	
	await extra_hand.get_tree().process_frame
	
	# Create card views for castable cards
	for card_data in castable_cards:
		var card = create_card_view(card_data, GameZone.e.UNKNOWN)
		extra_hand.add_child(card)
		card.setFlip(true)
		
		# Position the card
		card.position.x = spacing * loopC
		card.position.y = 0
		card.position.z = 0
		card.card_representation.position = Vector3.ZERO
		
		card.getAnimator().make_small()
		
		loopC += 1
	
	arrange_hand(extra_hand)

func is_card_available_for_player_interaction(card: Card) -> bool:
	if not is_instance_valid(card):
		return false
	if headless:
		return true
	var animator: CardAnimator = card.getAnimator()
	return is_instance_valid(animator) and animator.is_available_for_interaction()

func can_start_player_card_movement(card: Card) -> bool:
	return is_card_available_for_player_interaction(card) and not _pending_commands.has(card.cardData) \
		and (get_parent() as Game).can_player_prepare_command(card.cardData)

func try_start_player_card_drag(card: Card) -> bool:
	if not can_start_player_card_movement(card):
		return false
	card.getAnimator().start_drag()
	var callback: Callable = _on_dragged_card_exiting.bind(card)
	if not card.tree_exiting.is_connected(callback):
		card.tree_exiting.connect(callback, CONNECT_ONE_SHOT)
	return true

func _on_dragged_card_exiting(card: Card) -> void:
	if card.getAnimator().is_being_dragged():
		card.getAnimator().end_drag(false)

func update_player_card_drag(card: Card, target_position: Vector3, outside_hand: bool) -> bool:
	if not is_instance_valid(card):
		return false
	if not card.getAnimator().is_being_dragged():
		return false
	if not (get_parent() as Game).can_player_prepare_command(card.cardData):
		finish_player_card_drag(card)
		return false
	card.getAnimator().update_drag_position(target_position, outside_hand)
	return true

func finish_player_card_drag(card: Card, restore: bool = true) -> bool:
	if not is_instance_valid(card):
		return false
	var allowed: bool = (get_parent() as Game).can_player_prepare_command(card.cardData)
	var callback: Callable = _on_dragged_card_exiting.bind(card)
	if card.tree_exiting.is_connected(callback):
		card.tree_exiting.disconnect(callback)
	if not card.getAnimator().is_being_dragged():
		return false
	card.getAnimator().end_drag(restore or not allowed)
	return allowed

func set_player_card_hover(card: Card, hovered: bool) -> void:
	if not is_instance_valid(card):
		return
	if _pending_commands.has(card.cardData):
		return
	if hovered:
		if can_start_player_card_movement(card):
			card.getAnimator().lift_and_scale()
	else:
		card.getAnimator().go_to_rest()

func animate_card_selection_preparation(card: Card) -> bool:
	if headless:
		return true
	return await card.getAnimator().move_to_position(SELECTION_POSITION, 0.3).wait()

func register_selection_presentation_cleanup(session: InteractionCoordinator.Session, card: Card) -> void:
	if headless:
		return
	session.add_cleanup(_restore_selection_presentation.bind(weakref(card), card.get_parent(), card.position, card.cardData.current_zone))

func _restore_selection_presentation(card_ref: WeakRef, original_parent: Node, original_position: Vector3, original_zone: GameZone.e) -> void:
	var card: Card = card_ref.get_ref() as Card
	if not is_instance_valid(card) or not is_instance_valid(original_parent) \
			or not card.is_inside_tree() or card.get_parent() != original_parent or card.cardData.current_zone != original_zone:
		return
	card.getAnimator().cancel_animation()
	card.position = original_position
	card.card_representation.position = Vector3.ZERO
	if original_parent is GridContainer3D:
		_refresh_grid_layout(original_parent)
	elif original_parent is CardHand:
		_refresh_hand_layout(original_parent)

func cleanup_cast_presentation(card: Card, original_parent: Node, original_zone: GameZone.e) -> void:
	if not is_instance_valid(card) or not is_instance_valid(original_parent) \
			or not card.is_inside_tree() or not original_parent.is_inside_tree() \
			or card.get_parent() != get_parent() or card.cardData.current_zone != original_zone:
		return
	card.getAnimator().cancel_animation()
	restore_cancelled_card(card, original_parent)

## Animate card to casting position
func animate_casting_preparation(card: Card, is_facedown: bool) -> bool:
	if headless:
		return true
	
	GameUtility.reparentCardWithoutMovingRepresentation(card, get_parent())
	return await card.getAnimator().cast_position(CASTING_POSITION, is_facedown).wait()

## Restore cancelled card to its original location
func restore_cancelled_card(card: Card, original_parent: Node) -> void:
	if headless:
		return
	
	card.getAnimator().make_small()
	if original_parent is CardHand:
		arrange_hand(original_parent, [card])

## Show floating text at a position
func show_floating_text(position: Vector3, text: String, color: Color, game_node: Node) -> void:
	if headless:
		return
	
	AnimationsManagerAL.show_floating_text(game_node, position, text, color)

func prepare_drawn_card(card_data: CardData, origin: GameZone.e, destination: GameZone.e) -> void:
	if headless:
		return
	var hand: CardHand = get_zone_container(destination) as CardHand
	var source_deck: Deck = get_zone_container(origin) as Deck
	if not hand or not source_deck:
		push_error("GameView: invalid deck-to-hand presentation zones")
		return
	var card_view: Card = get_card_view(card_data)
	if not is_instance_valid(card_view):
		card_view = create_card_view(card_data, GameZone.e.UNKNOWN)
		if not card_view:
			return
		add_child(card_view)
	card_view.global_position = source_deck.global_position
	GameUtility.reparentWithoutMoving(card_view, hand)
	source_deck.update_size()

func begin_combat() -> void:
	if _collecting_combat:
		push_error("GameView: combat presentation already open")
		return
	_collecting_combat = true
	_combat_hits.clear()
	_combat_presentations.clear()
	blocking_presentation_changed.emit()

func record_combat_hit(source: CardData, target: CardData) -> void:
	if not _collecting_combat:
		push_error("GameView: combat hit outside a combat presentation")
		return
	_combat_hits.append({"source": source, "target": target})

func defer_combat_damage(target: CardData, amount: int) -> void:
	if not _collecting_combat or headless:
		return
	_deferred_combat_damage[target] = _deferred_combat_damage.get(target, 0) + amount
	var view: Card = get_card_view(target)
	if is_instance_valid(view):
		view.pending_combat_damage += amount

func _reveal_combat_damage(records: Array[Dictionary]) -> void:
	for record: Dictionary in records:
		var data: Dictionary = record.get("data", {})
		if not data.get("combat_damage", false):
			continue
		var target: CardData = data.get("target")
		if not _deferred_combat_damage.has(target):
			continue
		var remaining: int = maxi(0, _deferred_combat_damage[target] - int(data.get("amount", 0)))
		_deferred_combat_damage[target] = remaining
		var view: Card = get_card_view(target)
		if is_instance_valid(view):
			view.pending_combat_damage = remaining
			view.updateDisplay()

func _clear_deferred_combat_damage() -> void:
	for target: CardData in _deferred_combat_damage:
		var view: Card = get_card_view(target)
		if is_instance_valid(view):
			view.pending_combat_damage = 0
			view.updateDisplay()
	_deferred_combat_damage.clear()

func _compile_combat_clashes(hits: Array[Dictionary]) -> Array[Array]:
	var clashes: Array[Array] = []
	for hit: Dictionary in hits:
		var participants: Array[CardData] = [hit["source"], hit["target"]]
		for index: int in range(clashes.size() - 1, -1, -1):
			var clash: Array = clashes[index]
			if hit["source"] in clash or hit["target"] in clash:
				for participant: CardData in clash:
					if participant not in participants:
						participants.append(participant)
				clashes.remove_at(index)
		clashes.append(participants)
	return clashes

func on_combat_finished() -> void:
	_playing_combat = true
	var hits: Array[Dictionary] = _combat_hits
	var clashes: Array[Array] = _compile_combat_clashes(hits)
	var records: Array[Dictionary] = _combat_presentations
	_combat_hits = []
	_combat_presentations = []
	_collecting_combat = false
	var cancellation: InteractionCoordinator.CancellationScope = (get_parent() as Game).interactions.cancellation_scope()
	for clash: Array in clashes:
		if cancellation.is_cancelled():
			_clear_deferred_combat_damage()
			_playing_combat = false
			blocking_presentation_changed.emit()
			return
		await _present_combat_clash(clash, hits)
		if cancellation.is_cancelled():
			_clear_deferred_combat_damage()
			_playing_combat = false
			blocking_presentation_changed.emit()
			return
		var outcomes: Array[Dictionary] = []
		for record: Dictionary in records.duplicate():
			if record.get("source") in clash or record.get("data", {}).get("target") in clash:
				outcomes.append(record)
				records.erase(record)
		_reveal_combat_damage(outcomes)
		await present_resolved_events(outcomes)
	if not cancellation.is_cancelled():
		_reveal_combat_damage(records)
		await present_resolved_events(records)
	_clear_deferred_combat_damage()
	_playing_combat = false
	blocking_presentation_changed.emit()

func _present_combat_clash(participants: Array, hits: Array[Dictionary]) -> void:
	if headless:
		return
	var cards: Array[Card] = []
	var center := Vector3.ZERO
	for participant: CardData in participants:
		var card_view: Card = get_card_view(participant)
		if is_instance_valid(card_view):
			cards.append(card_view)
			center += card_view.global_position
	if cards.size() < 2:
		return
	center /= cards.size()
	var animations: Array[CardAnimator.Playback] = []
	for card_view: Card in cards:
		for hit: Dictionary in hits:
			if hit["source"] == card_view.cardData:
				animations.append(card_view.getAnimator().animate_combat_strike_to(center))
				break
	for animation: CardAnimator.Playback in animations:
		await animation.wait()

func queue_resolved_event(record: Dictionary) -> void:
	var data: Dictionary = record.get("data", {})
	if record.get("success", false) and (data.get("deck_to_hand", false) or data.has("presentation")):
		if _collecting_combat and record.get("event_type") == EffectType.Type.DEAL_DAMAGE and data.get("combat_damage", false):
			_combat_presentations.append(record)
		else:
			_pending_presentations.append(record)

func flush_resolved_events() -> void:
	if _presenting_events:
		await presentations_flushed
		return
	_presenting_events = true
	while not _pending_presentations.is_empty():
		var records: Array[Dictionary] = _pending_presentations
		_pending_presentations = []
		await present_resolved_events(records)
	_presenting_events = false
	presentations_flushed.emit()

func present_resolved_events(records: Array) -> void:
	var event_groups: Dictionary = {}
	for record: Dictionary in records:
		if not record.get("success", false):
			continue
		var event_type: EffectType.Type = record.get("event_type", EffectType.Type.NONE)
		if not event_groups.has(event_type):
			event_groups[event_type] = []
		event_groups[event_type].append(record)
	for event_type: EffectType.Type in event_groups:
		var group: Array = event_groups[event_type]
		match event_type:
			EffectType.Type.MOVE_CARD:
				await _present_deck_to_hand_events(group)
			EffectType.Type.DEAL_DAMAGE, EffectType.Type.HEAL, EffectType.Type.PUMP, EffectType.Type.SWITCH_POSITIONS:
				_present_floating_text_events(group)
			_:
				push_error("GameView: no presentation handler for " + EffectType.type_to_string(event_type))

func _present_floating_text_events(records: Array) -> void:
	if headless:
		return
	for record: Dictionary in records:
		var data: Dictionary = record.get("data", {})
		var presentation: Dictionary = data["presentation"]
		AnimationsManagerAL.show_floating_text(get_parent(), presentation["position"], presentation["text"], presentation["color"])

func _present_deck_to_hand_events(records: Array) -> void:
	var groups: Dictionary = {}
	for record: Dictionary in records:
		var data: Dictionary = record.get("data", {})
		if data.get("deck_to_hand", false):
			var destination: GameZone.e = data["destination_zone"]
			if not groups.has(destination):
				groups[destination] = []
			groups[destination].append(data)
	var animations: Array[CardAnimator.Playback] = []
	for destination: GameZone.e in groups:
		var entries: Array[Dictionary] = []
		var seen: Array[CardData] = []
		for data: Dictionary in groups[destination]:
			var card: CardData = data["target"]
			if card.current_zone == destination and card not in seen:
				seen.append(card)
				entries.append(data)
		if entries.is_empty():
			continue
		var hand: CardHand = get_zone_container(destination) as CardHand
		if not hand:
			push_error("GameView: unable to present deck-to-hand events for invalid zones")
			continue
		animations.append_array(_start_draw_animations(entries, hand, destination == GameZone.e.HAND_PLAYER))
	for animation: CardAnimator.Playback in animations:
		await animation.wait()

func _start_draw_animations(entries: Array[Dictionary], hand: CardHand, is_player: bool) -> Array[CardAnimator.Playback]:
	var animations: Array[CardAnimator.Playback] = []
	if headless:
		return animations

	var card_views: Array[Card] = []
	var deck_positions: Array[Vector3] = []
	var source_decks: Array[Deck] = []

	for data: Dictionary in entries:
		var card_data: CardData = data["target"]
		var source_deck: Deck = get_zone_container(data["origin_zone"]) as Deck
		if not source_deck:
			push_error("GameView: unable to present a draw from an invalid deck")
			continue
		var card_view: Card = get_card_view(card_data)
		if not is_instance_valid(card_view):
			card_view = create_card_view(card_data, GameZone.e.UNKNOWN)
			if not card_view:
				continue
			add_child(card_view)
		card_view.global_position = source_deck.global_position
		card_views.append(card_view)
		deck_positions.append(source_deck.global_position)
		if source_deck not in source_decks:
			source_decks.append(source_deck)
	
	arrange_hand(hand, card_views)
	
	var final_positions: Array[Vector3] = []
	for card in card_views:
		final_positions.append(card.global_position)
	
	for source_deck: Deck in source_decks:
		source_deck.update_size()
	
	var draw_position_base = Vector3(0, 2, 1)
	for i in range(card_views.size()):
		var card_view = card_views[i]
		var offset_x = (i - (card_views.size() - 1) / 2.0) * 0.6
		var draw_position = draw_position_base + Vector3(offset_x, 0, 0)
		
		var tween = card_view.getAnimator().draw_card(
			deck_positions[i],
			draw_position,
			final_positions[i],
			i * 0.1,
			is_player and card_view.cardData.is_facedown
		)
		animations.append(tween)
	
	return animations

## Update extra deck outline visibility
func update_extra_deck_outline(has_castable_cards: bool) -> void:
	if has_castable_cards:
		extra_deck.get_node("MeshInstance3D/Outline").show()
	else:
		extra_deck.get_node("MeshInstance3D/Outline").hide()

## Show admin console
func show_admin_console() -> void:
	admin_scene.show()

## Get combat zones array
func get_combat_zones() -> Array[CombatZone]:
	return combat_zones

func set_battlefield_focus(index: int, duration: float = _FOCUS_TWEEN_DURATION) -> void:
	"""Move combat zones to focused or wide layout.
	index: 0-2 = focus that zone; -1 = wide view showing all three.
	All positions share the middle zone's y/z (see _reference_zone_position) and only differ by x-offset.
	"""
	if combat_zones.is_empty():
		return

	if _focus_tween and _focus_tween.is_valid():
		_focus_tween.kill()
	_focus_tween = null
	var tween: Tween = null
	if duration > 0.0:
		tween = create_tween().set_parallel(true).set_ease(Tween.EASE_IN_OUT).set_trans(Tween.TRANS_CUBIC)
		_focus_tween = tween

	if index == -1:
		# Wide view: shrink all zones to a third of their width and tile them edge-to-edge
		# so location 1/2/3 each occupy the left/middle/right third of the screen.
		var wide_spacing := combat_zones[1].get_compact_width()
		for i in range(combat_zones.size()):
			combat_zones[i].set_compact(true, duration)
			var offset := (i - 1) * wide_spacing
			var target := _reference_zone_position + Vector3(offset, 0.0, 0.0)
			if tween:
				tween.tween_property(combat_zones[i], "position", target, duration)
			else:
				combat_zones[i].position = target
	else:
		# Focused zone goes to the reference position at full size; others offset by their distance from focused index
		for i in range(combat_zones.size()):
			combat_zones[i].set_compact(false, duration)
			var offset := (i - index) * _FOCUS_SPACING
			var target := _reference_zone_position + Vector3(offset, 0.0, 0.0)
			if tween:
				tween.tween_property(combat_zones[i], "position", target, duration)
			else:
				combat_zones[i].position = target

## Get alternative cast choice control
func get_alternative_cast_choice() -> Control:
	return alternative_cast_choice

## Get game UI
func get_game_ui() -> GameUI:
	return game_ui

## Show container visualizer for a CardContainer
func show_container_visualizer(container: CardContainer) -> void:
	if headless or not container:
		return
	
	# Get game instance to access GameData
	var game = get_parent() as Game
	if not game:
		push_error("GameView.show_container_visualizer: Could not get Game instance")
		return
	
	# Hide any card popup that's currently showing
	if game.player_control and game.player_control.card_popup_manager:
		game.player_control.card_popup_manager.hide_popup()
	
	# Get cards from GameData for this container's zone
	var cards_in_zone = game.game_data.get_cards_in_zone(container.zone_name)
	
	# Setup the visualizer with the card list
	container_visualizer.setContainer(cards_in_zone)
	container_visualizer.show()
	current_viewing_container = container

## Hide container visualizer
func hide_container_visualizer() -> void:
	if container_visualizer and is_instance_valid(container_visualizer):
		container_visualizer.hide()
	current_viewing_container = null

## Check if container visualizer is currently showing
func is_container_visualizer_showing() -> bool:
	return container_visualizer != null and container_visualizer.visible
