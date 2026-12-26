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
@onready var card_choice_picker: CardChoicePicker = $UI/CardChoicePicker

# UI references
@onready var game_ui: GameUI = $UI
@onready var alternative_cast_choice: Control = $UI/AlternativeCastChoice
@onready var admin_scene: AdminConsole = $UI/AdminScene
@onready var container_visualizer: CardContainerVizualizer = $UI/CardContainerVizualizer
@onready var main_action_button: Button = $UI/mainActionButton
@onready var secondary_action_button: Button = $UI/secondaryActionButton
@onready var x_adjust_buttons: Array[Button] = [$UI/XMinusFive, $UI/XMinusOne, $UI/XPlusOne, $UI/XPlusFive]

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
var _combat_cancellation: InteractionCoordinator.CancellationScope
var _combat_interactions: InteractionCoordinator
var _combat_playbacks: Array[CardAnimator.Playback] = []
var _combat_presentation_exiting: bool = false
var _card_views: Dictionary[int, WeakRef] = {}
var _movement_reveal_callbacks: Dictionary[CardData, Callable] = {}
class FormationDraft extends RefCounted:
	var player_columns: Dictionary = {}
	var opponent_columns: Dictionary = {}
	var revision: Variant
	var player_creatures: Array[CardData] = []
	var opponent_creatures: Array[CardData] = []
	var pending: bool = false
	var command: PlayerCommand

var _formation_drafts: Dictionary[int, FormationDraft] = {}
var _end_turn_drafts_pending: bool = false
var _end_turn_command: PlayerCommand
var _formation_previews_ready: bool = false
var _opponent_camp_windows: Dictionary[GridContainer3D, VisualOverflowWindow] = {}
var _pending_hand_draws: Dictionary[CardData, Dictionary] = {}
var _pending_lieutenant_draws: Dictionary[CardData, Dictionary] = {}

const LIEUTENANT_HAND_ZONES: Array[GameZone.e] = [
	GameZone.e.HAND_AGGRO, GameZone.e.HAND_CONTROL, GameZone.e.HAND_COMBO
]

func _process(delta: float) -> void:
	if not _formation_previews_ready or headless:
		return
	for zone: CombatZone in combat_zones:
		if _sync_opponent_preview_window(zone):
			_refresh_grid_layout(zone.opponent_side)
			_refresh_grid_layout(zone.opponent_camp)
	_advance_overflow_windows(delta)
	var game: Game = get_parent() as Game
	_refresh_end_turn_button()
	if game.is_gameplay_cancelled() or game.playerControlLock.isLocked() or game.interactions.is_busy() \
			or game.runtime.resolution.effect_depth > 0 or game.runtime.resolution.event_batch_depth > 0 \
			or game.runtime.resolution.is_checking_state or game.runtime.resolution.is_resolving_triggers \
			or has_blocking_presentation():
		return
	for index: int in range(combat_zones.size()):
		var location: CombatLocationData = game.game_data.get_combat_location(index)
		if not location.isCombatStarted and not location.isCombatResolved.value:
			var draft: FormationDraft = get_formation_draft(index)
			if not draft.pending and not _end_turn_drafts_pending:
				var snapshot: Dictionary = game.runtime.combat.get_declaration_snapshot(index)
				if snapshot.get("revision") != draft.revision:
					refresh_formation_draft(index)
		project_formation(index)

func get_formation_draft(index: int) -> FormationDraft:
	if not _formation_drafts.has(index):
		refresh_formation_draft(index)
	return _formation_drafts[index]

func refresh_formation_draft(index: int) -> void:
	var game: Game = get_parent() as Game
	var snapshot: Dictionary = game.runtime.combat.get_declaration_snapshot(index)
	var draft := FormationDraft.new()
	draft.revision = snapshot.get("revision")
	draft.player_creatures.assign(snapshot.get("player_creatures", []))
	draft.opponent_creatures.assign(snapshot.get("opponent_creatures", []))
	draft.opponent_columns = snapshot.get("opponent_columns", {}).duplicate()
	_formation_drafts[index] = draft
	if is_instance_valid(game.player_control) and is_instance_valid(game.player_control.dragged_card) \
			and GameZone.location_index_of(game.player_control.dragged_card.cardData.current_zone) == index:
		game.player_control.cancel_player_drag()

func _on_draft_invalidated(index: int) -> void:
	if index < 0 or index >= combat_zones.size():
		return
	var draft: FormationDraft = _formation_drafts.get(index)
	if draft and (draft.pending or _end_turn_drafts_pending):
		return  # The submitted revision must remain intact until its result arrives.
	refresh_formation_draft(index)
	project_formation(index)

func can_edit_formation(index: int) -> bool:
	if index < 0 or index >= combat_zones.size() or _end_turn_drafts_pending:
		return false
	var game: Game = get_parent() as Game
	var location: CombatLocationData = game.game_data.get_combat_location(index)
	return not location.isCombatStarted and not location.isCombatResolved.value \
		and location.combat_available and not get_formation_draft(index).pending \
		and game.can_player_issue_commands()

func can_draft_card(card: CardData) -> bool:
	if not is_instance_valid(card) or not GameZone.is_battlefield_zone(card.current_zone) \
			or not card.hasType(CardData.CardType.CREATURE) \
			or card not in (get_parent() as Game).game_data.get_cards_in_zone(card.current_zone):
		return false
	var index: int = GameZone.location_index_of(card.current_zone)
	if not can_edit_formation(index):
		return false
	var draft: FormationDraft = get_formation_draft(index)
	return card in draft.player_creatures if card.playerControlled else card in draft.opponent_creatures

func _formation_columns(index: int, player_side: bool) -> Dictionary:
	var game: Game = get_parent() as Game
	var location: CombatLocationData = game.game_data.get_combat_location(index)
	if location.isCombatStarted:
		return game.runtime.combat.get_combatants(index, player_side)
	if location.isCombatResolved.value:
		return {}
	var draft: FormationDraft = get_formation_draft(index)
	return draft.player_columns if player_side else draft.opponent_columns

func _formation_column(card: CardData, index: int, player_side: bool) -> int:
	return int(_formation_columns(index, player_side).get(card, -1))

func is_drafted_player(card: CardData) -> bool:
	var index: int = GameZone.location_index_of(card.current_zone)
	return index >= 0 and get_formation_draft(index).player_columns.has(card)

func get_draft_placement_columns(card: CardData, index: int) -> Array[int]:
	var columns: Array[int] = []
	if not can_draft_card(card) or not card.playerControlled \
			or GameZone.location_index_of(card.current_zone) != index:
		return columns
	var draft: FormationDraft = get_formation_draft(index)
	var end: int = 0
	for row: Dictionary in [draft.player_columns, draft.opponent_columns]:
		for fighter: CardData in row:
			end = maxi(end, int(row[fighter]) + fighter.get_combat_size())
	for column: int in range(end + 1):
		columns.append(column)
	return columns

func is_draft_placement_unopposed(card: CardData, index: int, column: int) -> bool:
	for opponent: CardData in get_formation_draft(index).opponent_columns:
		var other_column: int = get_formation_draft(index).opponent_columns[opponent]
		if column < other_column + opponent.get_combat_size() \
				and other_column < column + card.get_combat_size():
			return false
	return true

func place_draft_player(card: CardData, index: int, column: int) -> bool:
	if column not in get_draft_placement_columns(card, index):
		return false
	var draft: FormationDraft = get_formation_draft(index)
	for occupant: CardData in draft.player_columns.keys():
		var other_column: int = draft.player_columns[occupant]
		if occupant == card or (column < other_column + occupant.get_combat_size() \
				and other_column < column + card.get_combat_size()):
			draft.player_columns.erase(occupant)
	draft.player_columns[card] = column
	project_formation(index)
	return true

func bench_draft_player(card: CardData, index: int) -> bool:
	if not can_draft_card(card) or not card.playerControlled \
			or GameZone.location_index_of(card.current_zone) != index:
		return false
	get_formation_draft(index).player_columns.erase(card)
	project_formation(index)
	return true

func reorder_draft_opponent(card: CardData, target: CardData) -> bool:
	if not can_draft_card(card) or not can_draft_card(target) or card.playerControlled \
			or target.playerControlled or card == target or card.current_zone != target.current_zone:
		return false
	var index: int = GameZone.location_index_of(card.current_zone)
	var draft: FormationDraft = get_formation_draft(index)
	var order: Array[CardData] = []
	order.assign(draft.opponent_columns.keys())
	order.sort_custom(func(first: CardData, second: CardData) -> bool:
		return int(draft.opponent_columns[first]) < int(draft.opponent_columns[second]))
	if card not in order or target not in order:
		return false
	var start: int = int(draft.opponent_columns[order[0]])
	var target_index: int = order.find(target)
	order.erase(card)
	order.insert(target_index, card)
	draft.opponent_columns.clear()
	for fighter: CardData in order:
		draft.opponent_columns[fighter] = start
		start += fighter.get_combat_size()
	project_formation(index)
	return true

func capture_formation(index: int) -> Dictionary:
	var draft: FormationDraft = get_formation_draft(index)
	return {"revision": draft.revision, "player_columns": draft.player_columns.duplicate(),
		"opponent_columns": draft.opponent_columns.duplicate()}

func begin_formation_submission(index: int, command: PlayerCommand) -> Dictionary:
	var formation: Dictionary = capture_formation(index)
	var draft: FormationDraft = get_formation_draft(index)
	if not draft.pending:
		draft.pending = true
		draft.command = command
	(get_parent() as Game).player_control.cancel_player_drag()
	return formation

func handle_formation_result(index: int, result: Dictionary, show_feedback: bool = true) -> void:
	var status: String = str(result.get("status", "CANCELLED"))
	get_formation_draft(index).pending = false
	get_formation_draft(index).command = null
	if status in ["COMMITTED", "STALE_OR_IMPOSSIBLE"]:
		refresh_formation_draft(index)
	project_formation(index)
	if show_feedback and status in ["RULE_INVALID", "STALE_OR_IMPOSSIBLE"]:
		show_floating_text(combat_zones[index].resolve_fight_button.global_position,
			str(result.get("reason", "Cannot start combat")), Color.ORANGE, get_parent())

func begin_end_turn_submission(command: PlayerCommand) -> Dictionary:
	var formations: Dictionary = {}
	(get_parent() as Game).player_control.cancel_player_drag()
	for index: int in range(combat_zones.size()):
		var draft: FormationDraft = get_formation_draft(index)
		draft.player_columns.clear()
		formations[index] = capture_formation(index)
		project_formation(index)
	_end_turn_drafts_pending = true
	if _end_turn_command == null:
		_end_turn_command = command
	return formations

func finish_end_turn_submission() -> void:
	_end_turn_drafts_pending = false
	_end_turn_command = null
	for index: int in range(combat_zones.size()):
		var snapshot: Dictionary = (get_parent() as Game).runtime.combat.get_declaration_snapshot(index)
		if get_formation_draft(index).revision != snapshot.get("revision"):
			refresh_formation_draft(index)
		project_formation(index)

func project_formation(index: int) -> void:
	if headless or not _formation_previews_ready or index < 0 or index >= combat_zones.size():
		return
	var game: Game = get_parent() as Game
	var zone: CombatZone = combat_zones[index]
	for player_side: bool in [true, false]:
		var columns: Dictionary = _formation_columns(index, player_side)
		var row: GridContainer3D = zone.ally_side if player_side else zone.opponent_side
		var bench: GridContainer3D = zone.ally_camp if player_side else zone.opponent_camp
		for data: CardData in game.game_data.get_cards_in_zone(GameZone.battlefield_zone_for(index, player_side)):
			var card: Card = get_card_view(data)
			if not is_instance_valid(card) or card.getAnimator().is_being_dragged() \
					or card.getAnimator().current_animation_priority >= CardAnimator.Priority.GAMEPLAY:
				continue
			var destination: GridContainer3D = row if columns.has(data) else bench
			if card.get_parent() != destination.card_views:
				_place_card_in_grid(card, destination)
		_refresh_grid_layout(row)
		_refresh_grid_layout(bench)
	refresh_combat_strength_totals()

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

## World-space origin for a trigger snapshot, or null when no visible anchor exists.
func get_trigger_presentation_origin(source: CardData) -> Variant:
	if not is_instance_valid(source):
		return null
	var origin: Variant = _visible_trigger_card_origin(get_card_view(source))
	if origin != null:
		return origin
	for zone: CombatZone in combat_zones:
		origin = _visible_trigger_card_origin(zone.get_lingering_view(source))
		if origin != null:
			return origin
	# Container cards have no persistent 3D view. Use the same zone anchors
	# as movement animations without creating or registering a gameplay view.
	var source_zone: GameZone.e = source.current_zone
	if (source_zone in [GameZone.e.HAND_PLAYER, GameZone.e.HAND_COMMANDER] \
			or _is_container_zone(source_zone)) \
			and source_zone not in [GameZone.e.EXILE_PLAYER, GameZone.e.EXILE_OPPONENT]:
		var anchor: Node3D = get_target_node_for_zone(source_zone)
		if is_instance_valid(anchor) and anchor.is_inside_tree() and anchor.is_visible_in_tree():
			return anchor.global_position
	return null

func get_lingering_presentation_origin(source: CardData, location_index: int) -> Variant:
	if location_index < 0 or location_index >= combat_zones.size():
		return null
	return _visible_trigger_card_origin(combat_zones[location_index].get_lingering_view(source))

func _visible_trigger_card_origin(card: Card) -> Variant:
	if not is_instance_valid(card) or card.is_queued_for_deletion() or not card.is_inside_tree() \
			or not card.is_visible_in_tree() or not is_instance_valid(card.card_representation) \
			or not card.card_representation.is_visible_in_tree():
		return null
	var visual_position: Vector3 = card.card_representation.global_position
	return visual_position if card.is_overflow_point_visible(visual_position) else null

func _register_card_view(card_data: CardData, card_view: Card) -> void:
	if card_data != null and is_instance_valid(card_view):
		_card_views[card_data.get_instance_id()] = weakref(card_view)

func _unregister_card_view(card_data: CardData, card_view: Card) -> void:
	if card_data == null:
		return
	if get_card_view(card_data) == card_view:
		_card_views.erase(card_data.get_instance_id())

func _exit_tree() -> void:
	_combat_presentation_exiting = true
	_disconnect_combat_cancellation()
	_cancel_combat_playbacks()
	_pending_hand_draws.clear()
	_cancel_all_lieutenant_draws()
	_card_views.clear()
	_formation_drafts.clear()
	_movement_reveal_callbacks.clear()

func set_movement_reveal_callback(data: CardData, callback: Callable) -> void:
	_movement_reveal_callbacks[data] = callback

func clear_movement_reveal_callback(data: CardData, callback: Callable) -> void:
	if _movement_reveal_callbacks.get(data) == callback:
		_movement_reveal_callbacks.erase(data)

func _notify_movement_placed(card: Card) -> void:
	var callback: Callable = _movement_reveal_callbacks.get(card.cardData, Callable())
	if callback.is_valid():
		callback.call(card.cardData)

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
	if card_view.get_parent() == player_hand:
		player_hand.refresh_groups()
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
	player_hand.request_group_refresh()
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
	var container: Node = card_view.get_layout_container()
	if container is CardHand or container is GridContainer3D:
		var positions: Dictionary = container.get_card_positions()
		if positions.has(card_view):
			card_view.setPositionWithoutMovingRepresentation(positions[card_view], false)
	card_view.getAnimator().go_to_rest()

func show_command_rejection(command: PlayerCommand) -> void:
	print("Player command rejected: ", command.reason)
	if command.kind in [PlayerCommand.Kind.DECLARE_ATTACKERS, PlayerCommand.Kind.RESOLVE_COMBAT]:
		var index: int = GameZone.location_index_of(command.destination)
		if index >= 0 and index < combat_zones.size():
			show_floating_text(combat_zones[index].resolve_fight_button.global_position,
				str(command.formation_result.get("reason", command.reason)), Color.ORANGE, get_parent())
			return
	var card_view: Card = get_card_view(command.card) if command.card else null
	if is_instance_valid(card_view):
		show_floating_text(card_view.global_position, command.reason, Color.ORANGE, get_parent())
	elif not headless:
		show_floating_text(Vector3.ZERO, command.reason, Color.ORANGE, get_parent())

const CARD_SCENE = preload("res://Game/scenes/Card.tscn")
const QUEUE_STACK_POSITION := Vector3(2.5, 1.4, 1)
const SELECTION_POSITION := Vector3(3.1, 1.4, 1)

# Container visualizer instance (created on demand)
var current_viewing_container: CardContainer = null

# --- Battlefield focus ---
# The scene-authored center stays independent of positions changed by the editor preview.
@export var battlefield_center: Vector3 = Vector3.ZERO
var _reference_zone_position: Vector3 = Vector3.ZERO
var _focus_tween: Tween = null
const _FOCUSED_SCALE := Vector3(1.0, 1.0, 1.0)
const _FOCUS_TWEEN_DURATION := 0.35
const _FOCUS_SPACING := 14
const _GLOBAL_LOCATION_GAP := 0.05

func _init():
	pass

## Initialize view by finding all child nodes from itself
func setup(is_headless: bool = false) -> void:
	headless = is_headless
	_combat_presentation_exiting = false
	# Combat zones
	combat_zones = [
		get_node("combatZone"),
		get_node("combatZone2"),
		get_node("combatZone3")
	]
	# Use the stable scene-authored center for both wide and focused layouts.
	_reference_zone_position = battlefield_center
	if Engine.is_editor_hint():
		return
	var data: GameData = (get_parent() as Game).game_data
	_formation_drafts.clear()
	_end_turn_drafts_pending = false
	_end_turn_command = null
	var combat_controller: CombatController = (get_parent() as Game).runtime.combat
	if combat_controller.has_signal("draft_invalidated") \
			and not combat_controller.is_connected("draft_invalidated", _on_draft_invalidated):
		combat_controller.connect("draft_invalidated", _on_draft_invalidated)
	if not data.zone_card_changed.is_connected(_on_zone_card_changed):
		data.zone_card_changed.connect(_on_zone_card_changed)
	if not data.game_reset.is_connected(_on_game_reset):
		data.game_reset.connect(_on_game_reset)
	refresh_combat_strength_totals()
	var interactions: InteractionCoordinator = (get_parent() as Game).interactions
	if not interactions.changed.is_connected(_on_draw_cancellation_changed):
		interactions.changed.connect(_on_draw_cancellation_changed)
	for hand_zone: GameZone.e in LIEUTENANT_HAND_ZONES:
		_sync_lieutenant_hand_count(hand_zone)
	for zone: GameZone.e in [GameZone.e.GRAVEYARD_PLAYER, GameZone.e.GRAVEYARD_OPPONENT]:
		_sync_graveyard_count(zone)
	for zone: CombatZone in combat_zones:
		zone.bind_background_model(data, combat_zones.find(zone))
		var combat_window := VisualOverflowWindow.new()
		zone.ally_side.overflow_window = combat_window
		zone.opponent_side.overflow_window = combat_window
		zone.ally_camp.overflow_window = VisualOverflowWindow.new()
		_opponent_camp_windows[zone.opponent_camp] = VisualOverflowWindow.new()
		_sync_opponent_preview_window(zone)
		var completion_callback: Callable = func(_resolved: bool) -> void: _refresh_end_turn_button()
		var location: CombatLocationData = data.get_combat_location(combat_zones.find(zone))
		location.isCombatResolved.value_changed.connect(completion_callback)
		if not location.combat_started_changed.is_connected(_refresh_end_turn_button):
			location.combat_started_changed.connect(_refresh_end_turn_button)
		zone.ally_side.combat_column_provider = _formation_column.bind(combat_zones.find(zone), true)
		zone.opponent_side.combat_column_provider = _formation_column.bind(combat_zones.find(zone), false)
		zone.opponent_side.position_provider = Callable()
		zone.opponent_camp.position_provider = Callable()
		var resize_callback: Callable = _on_zone_grid_transforms_changed.bind(zone)
		if not zone.grid_transforms_changed.is_connected(resize_callback):
			zone.grid_transforms_changed.connect(resize_callback)
		if not zone.card_placement_requested.is_connected(_place_card_in_grid):
			zone.card_placement_requested.connect(_place_card_in_grid)
		for grid: GridContainer3D in [zone.ally_side, zone.opponent_side, zone.ally_camp, zone.opponent_camp]:
			var callback: Callable = _on_grid_layout_changed.bind(grid)
			if not grid.layout_changed.is_connected(callback):
				grid.layout_changed.connect(callback)
	for hand: CardHand in [player_hand, extra_hand, commander_hand]:
		var callback: Callable = _on_hand_layout_changed.bind(hand)
		if not hand.layout_changed.is_connected(callback):
			hand.layout_changed.connect(callback)
	player_hand.overflow_window = VisualOverflowWindow.new()
	player_hand.overflow_window.configure(7, 0)
	player_hand.grouping_enabled = true
	player_hand.group_exclusion = func(card: Card) -> bool:
		return _pending_commands.has(card.cardData) or _pending_card_layouts.has(card.get_instance_id())
	(get_parent() as Game).runtime.readiness_changed.connect(player_hand.request_group_refresh)
	player_hand.request_group_refresh()
	_formation_previews_ready = true
	set_battlefield_focus(-1, 0.0)

func _sync_opponent_preview_window(zone: CombatZone) -> bool:
	var window: VisualOverflowWindow = _opponent_camp_windows[zone.opponent_camp]
	if zone.opponent_camp.overflow_window == window and zone.opponent_camp.overflow_reference == null \
			and zone.opponent_camp.overflow_fallback_window == null:
		return false
	zone.opponent_camp.overflow_reference = null
	zone.opponent_camp.overflow_window = window
	zone.opponent_camp.overflow_fallback_window = null
	return true

func _on_combat_positions_changed(zone: GameZone.e) -> void:
	var index: int = GameZone.location_index_of(zone)
	if index >= 0:
		project_formation(index)

func _on_zone_card_changed(zone: GameZone.e, card: CardData, added: bool, deferred_draw: bool) -> void:
	if GameZone.is_battlefield_zone(zone):
		refresh_combat_strength_totals()
	if zone in [GameZone.e.GRAVEYARD_PLAYER, GameZone.e.GRAVEYARD_OPPONENT]:
		_sync_graveyard_count(zone)
	if not added and zone in [GameZone.e.HAND_PLAYER, GameZone.e.HAND_COMMANDER]:
		var pending: Dictionary = _pending_hand_draws.get(card, {})
		_pending_hand_draws.erase(card)
		var playback: CardAnimator.Playback = pending.get("playback")
		if playback:
			_cancel_departed_hand_draw.call_deferred(card, playback)
	elif added and deferred_draw and not headless and zone in [GameZone.e.HAND_PLAYER, GameZone.e.HAND_COMMANDER]:
		_pending_hand_draws[card] = {
			"zone": zone, "revision": card.zone_revision, "prepared": false,
			"scope": (get_parent() as Game).interactions.cancellation_scope()
		}
		var view: Card = get_card_view(card)
		if zone == GameZone.e.HAND_COMMANDER and is_instance_valid(view):
			view.conceal_draw()
	if zone not in LIEUTENANT_HAND_ZONES:
		return
	if not added:
		_cancel_lieutenant_draw(card)
	elif deferred_draw and not headless:
		_pending_lieutenant_draws[card] = {
			"zone": zone, "revision": card.zone_revision,
			"scope": (get_parent() as Game).interactions.cancellation_scope()
		}
	_sync_lieutenant_hand_count(zone)

func refresh_combat_strength_totals() -> void:
	for index: int in range(combat_zones.size()):
		var totals: Array[int] = [0, 0]
		for side: int in range(2):
			for card: CardData in _formation_columns(index, side == 0):
				if card.hasType(CardData.CardType.CREATURE):
					totals[side] += card.power
		combat_zones[index].set_strength_totals(totals[0], totals[1])

func _sync_lieutenant_hand_count(zone: GameZone.e) -> void:
	var index: int = LIEUTENANT_HAND_ZONES.find(zone)
	if index < 0 or index >= combat_zones.size():
		return
	var count: int = (get_parent() as Game).game_data.get_cards_in_zone(zone).size()
	for pending: Dictionary in _pending_lieutenant_draws.values():
		if pending["zone"] == zone:
			count -= 1
	combat_zones[index].lieutenant_hand_count_label.text = str(count)

func _sync_graveyard_count(zone: GameZone.e) -> void:
	var count: int = (get_parent() as Game).game_data.get_cards_in_zone(zone).size()
	get_graveyard(zone == GameZone.e.GRAVEYARD_PLAYER).set_card_count(count)

func _on_draw_cancellation_changed() -> void:
	for card: CardData in _pending_hand_draws.keys():
		var pending: Dictionary = _pending_hand_draws[card]
		var scope: InteractionCoordinator.CancellationScope = pending["scope"]
		if scope.is_cancelled() and pending.get("prepared", false):
			_settle_pending_hand_draw(card)
	for card: CardData in _pending_lieutenant_draws.keys():
		var pending: Dictionary = _pending_lieutenant_draws.get(card, {})
		if pending.is_empty():
			continue
		var scope: InteractionCoordinator.CancellationScope = pending["scope"]
		if scope.is_cancelled():
			_cancel_lieutenant_draw(card)

func _on_game_reset() -> void:
	_formation_drafts.clear()
	_end_turn_drafts_pending = false
	_end_turn_command = null
	for card: CardData in _pending_hand_draws.keys():
		var pending: Dictionary = _pending_hand_draws[card]
		if pending.get("prepared", false):
			_settle_pending_hand_draw(card)
		else:
			pending["settle_when_prepared"] = true
	_cancel_all_lieutenant_draws()
	for zone: GameZone.e in LIEUTENANT_HAND_ZONES:
		_sync_lieutenant_hand_count(zone)
	for zone: GameZone.e in [GameZone.e.GRAVEYARD_PLAYER, GameZone.e.GRAVEYARD_OPPONENT]:
		_sync_graveyard_count(zone)

func _cancel_all_lieutenant_draws() -> void:
	for card: CardData in _pending_lieutenant_draws.keys():
		_cancel_lieutenant_draw(card)

func _cancel_lieutenant_draw(card: CardData) -> void:
	if not _pending_lieutenant_draws.has(card):
		return
	var pending: Dictionary = _pending_lieutenant_draws[card]
	_pending_lieutenant_draws.erase(card)
	_sync_lieutenant_hand_count(pending["zone"])
	var playback: CardAnimator.Playback = pending.get("playback")
	var icon: MeshInstance3D = pending.get("icon")
	if playback:
		var completion: CardAnimator.Playback = CardAnimator.fast_forward_tween(playback.tween)
		completion.settled.connect(func() -> void:
			if completion.status != CardAnimator.Playback.Status.COMPLETED:
				push_error("GameView: unable to finish a lieutenant draw animation")
				playback.finish(CardAnimator.Playback.Status.REJECTED)
			if is_instance_valid(icon):
				icon.queue_free(), CONNECT_ONE_SHOT)
	elif is_instance_valid(icon):
		icon.queue_free()

func _settle_pending_hand_draw(card: CardData) -> void:
	var pending: Dictionary = _pending_hand_draws.get(card, {})
	_pending_hand_draws.erase(card)
	var playback: CardAnimator.Playback = pending.get("playback")
	var view: Card = get_card_view(card)
	if playback and is_instance_valid(view) and view.getAnimator().current_animation == playback:
		if not await view.getAnimator().cancel_animation().wait():
			push_error("GameView: unable to finish a pending hand draw")
			return
	if pending.is_empty() or card.zone_revision != pending["revision"] or card.current_zone != pending["zone"]:
		return
	var hand: CardHand = get_zone_container(pending["zone"]) as CardHand
	if not is_instance_valid(view) or get_card_view(card) != view or not hand:
		push_error("GameView: cannot settle a pending draw without its card view and hand")
		return
	if view.get_parent() != hand:
		GameUtility.reparentWithoutMoving(view, hand)
	if pending["zone"] == GameZone.e.HAND_PLAYER:
		view.setFlip(true)
	var positions: Dictionary[Card, Vector3] = hand.get_card_positions()
	if positions.has(view):
		view.position = positions[view]
	view.card_representation.position = Vector3.ZERO
	hand.request_group_refresh()

func _finish_pending_hand_draw(card: CardData, revision: int, playback: CardAnimator.Playback) -> void:
	var pending: Dictionary = _pending_hand_draws.get(card, {})
	if not pending.is_empty() and pending["revision"] == revision and pending.get("playback") == playback:
		_pending_hand_draws.erase(card)

func _cancel_departed_hand_draw(card: CardData, playback: CardAnimator.Playback) -> void:
	var view: Card = get_card_view(card)
	if is_instance_valid(view) and view.getAnimator().current_animation == playback:
		view.getAnimator().cancel_animation()

func _related_overflow_grids(grid: GridContainer3D, window: VisualOverflowWindow = null) -> Array[GridContainer3D]:
	var related: Array[GridContainer3D] = []
	if not window:
		window = grid.overflow_window
	if not window:
		return related
	for zone: CombatZone in combat_zones:
		for candidate: GridContainer3D in [zone.ally_side, zone.opponent_side, zone.ally_camp, zone.opponent_camp]:
			if candidate.overflow_window == window or candidate.overflow_fallback_window == window:
				related.append(candidate)
	return related

func _configure_grid_overflow(grid: GridContainer3D, exiting_node: Node = null, window: VisualOverflowWindow = null) -> bool:
	if not window:
		window = grid.overflow_window
	if not window:
		return false
	# Preserve the saved camp offset while every camp card is projected.
	if window == grid.overflow_fallback_window:
		var has_retained_card: bool = false
		for child: Node in grid.card_views.get_children():
			if child is Card and child != exiting_node and not child.is_queued_for_deletion() \
					and grid.get_card_overflow_window(child as Card) == window:
				has_retained_card = true
				break
		if not has_retained_card:
			return false
	var related: Array[GridContainer3D] = _related_overflow_grids(grid, window)
	var content_columns: int = 0
	for candidate: GridContainer3D in related:
		content_columns = maxi(content_columns,
			candidate.get_required_columns(exiting_node if exiting_node and \
				(exiting_node.get_parent() == candidate or exiting_node.get_parent() == candidate.card_views) else null, window))
	var reference: GridContainer3D = grid if window == grid.overflow_fallback_window else grid.get_overflow_reference()
	return window.configure_width(reference.get_overflow_width(), reference.spacing, content_columns)

func _on_zone_grid_transforms_changed(zone: CombatZone) -> void:
	# Configure and clamp each distinct window at this exact resize sample.
	# Pre-combat opponent previews join the combat window; camps otherwise stay independent.
	_sync_opponent_preview_window(zone)
	for grid: GridContainer3D in [zone.ally_side, zone.ally_camp, zone.opponent_camp]:
		_configure_grid_overflow(grid)
		if grid.overflow_fallback_window:
			_configure_grid_overflow(grid, null, grid.overflow_fallback_window)
	_advance_grid_overflow(zone.ally_side, _related_overflow_grids(zone.ally_side), 0.0)
	_advance_grid_overflow(zone.ally_camp, [zone.ally_camp], 0.0)
	if zone.opponent_camp.overflow_window != zone.ally_side.overflow_window:
		_advance_grid_overflow(zone.opponent_camp, [zone.opponent_camp], 0.0)
	elif zone.opponent_camp.overflow_fallback_window:
		_advance_grid_overflow(zone.opponent_camp, [zone.opponent_camp], 0.0, zone.opponent_camp.overflow_fallback_window)
	_refresh_grid_layout(zone.opponent_camp, null, null, false)

func refresh_overflow_grid(grid: GridContainer3D) -> void:
	if is_instance_valid(grid) and grid.is_inside_tree():
		_refresh_grid_layout(grid)

func _advance_overflow_windows(delta: float) -> void:
	for zone: CombatZone in combat_zones:
		_advance_grid_overflow(zone.ally_side, _related_overflow_grids(zone.ally_side), delta)
		_advance_grid_overflow(zone.ally_camp, [zone.ally_camp], delta)
		if zone.opponent_camp.overflow_window != zone.ally_side.overflow_window:
			_advance_grid_overflow(zone.opponent_camp, [zone.opponent_camp], delta)
		elif zone.opponent_camp.overflow_fallback_window:
			_advance_grid_overflow(zone.opponent_camp, [zone.opponent_camp], delta, zone.opponent_camp.overflow_fallback_window)
	if is_instance_valid(player_hand) and player_hand.overflow_window:
		var movement: float = player_hand.overflow_window.advance(delta)
		if not is_zero_approx(movement):
			_shift_overflow_cards(player_hand, Vector3(-movement * 0.60, 0.0, 0.0))

func _advance_grid_overflow(grid: GridContainer3D, peers: Array[GridContainer3D], delta: float, window: VisualOverflowWindow = null) -> void:
	if not is_instance_valid(grid) or not grid.overflow_window:
		return
	if not window:
		window = grid.overflow_window
	var movement: float = window.advance(delta)
	if is_zero_approx(movement):
		return
	for peer: GridContainer3D in peers:
		if is_instance_valid(peer) and peer.is_inside_tree():
			var reference: GridContainer3D = peer if window == peer.overflow_fallback_window else peer.get_overflow_reference()
			var shift: Vector3 = reference.global_basis * Vector3(-movement * reference.spacing, 0.0, 0.0)
			_shift_overflow_cards(peer, peer.global_basis.inverse() * shift, window)

## Shift the slot, not the independent representation animation. Busy cards
## retain their gameplay/drag position and are laid out when they settle.
func _shift_overflow_cards(container: Node3D, distance: Vector3, window: VisualOverflowWindow = null) -> void:
	var card_parent: Node = (container as GridContainer3D).card_views if container is GridContainer3D else container
	for child: Node in card_parent.get_children():
		if not child is Card or child.is_queued_for_deletion() or not child.is_node_ready():
			continue
		var card: Card = child as Card
		if window and container is GridContainer3D and (container as GridContainer3D).get_card_overflow_window(card) != window:
			continue
		if _defer_busy_card_layout(card, container):
			continue
		card.position += distance

func scroll_grid_overflow(grid: GridContainer3D, columns: int, window: VisualOverflowWindow = null) -> bool:
	if not is_instance_valid(grid) or not grid.overflow_window:
		return false
	if not window:
		window = grid.overflow_window
	var old_offset: float = window.offset
	_configure_grid_overflow(grid, null, window)
	window.scroll(columns)
	if window.offset == old_offset:
		return false
	return true

func _place_card_in_grid(card: Card, grid: GridContainer3D) -> void:
	for zone: CombatZone in combat_zones:
		if grid == zone.opponent_side or grid == zone.opponent_camp:
			if _sync_opponent_preview_window(zone):
				_refresh_grid_layout(zone.opponent_side)
				_refresh_grid_layout(zone.opponent_camp)
			break
	var was_in_tree: bool = card.is_inside_tree()
	var visual_start: Vector3 = card.card_representation.global_position if was_in_tree else Vector3.ZERO
	if card.get_parent() != grid.card_views:
		if card.get_parent():
			card.reparent(grid.card_views, false)
		else:
			grid.card_views.add_child(card)
	# Insertion may target an interior model index; other views can still be in flight.
	var model_cards: Array[CardData] = (get_parent() as Game).game_data.get_cards_in_zone(card.cardData.current_zone)
	var model_index: int = model_cards.find(card.cardData)
	if model_index >= 0:
		var target_index: int = grid.card_views.get_child_count() - 1
		for sibling: Node in grid.card_views.get_children():
			if sibling == card or not sibling is Card:
				continue
			var sibling_index: int = model_cards.find((sibling as Card).cardData)
			if sibling_index > model_index:
				target_index = sibling.get_index()
				if card.get_index() < target_index:
					target_index -= 1
				break
		grid.card_views.move_child(card, target_index)
	card.scale.x = card.cardData.get_combat_size()
	card.position = grid.get_card_positions()[card]
	if was_in_tree:
		card.card_representation.global_position = visual_start
	else:
		card.card_representation.position = Vector3.ZERO
	_refresh_grid_layout(grid, null, card)
	var placed_visual_start: Vector3 = card.card_representation.global_position
	_notify_movement_placed(card)
	card.card_representation.global_position = placed_visual_start

func _on_grid_layout_changed(exiting_node: Node, grid: GridContainer3D) -> void:
	if exiting_node is Card:
		exiting_node.scale.x = 1.0
	_refresh_grid_layout(grid, exiting_node)

func _refresh_grid_layout(grid: GridContainer3D, exiting_node: Node = null, placed_card: Card = null, animate: bool = true, sync_peers: bool = true) -> void:
	if is_queued_for_deletion() or grid.is_queued_for_deletion() or not grid.is_inside_tree():
		return
	var clamped: bool = _configure_grid_overflow(grid, exiting_node)
	var fallback_clamped: bool = false
	if grid.overflow_fallback_window:
		fallback_clamped = _configure_grid_overflow(grid, exiting_node, grid.overflow_fallback_window)
	var positions: Dictionary[Card, Vector3] = grid.get_card_positions(exiting_node)
	for card: Card in positions:
		if card == placed_card:
			if clamped or fallback_clamped:
				var placed_visual_start: Vector3 = card.card_representation.global_position
				card.position = positions[card]
				card.card_representation.global_position = placed_visual_start
			continue
		if _defer_busy_card_layout(card, grid):
			continue
		var target: Vector3 = positions[card]
		if card.position.is_equal_approx(target) and card.card_representation.position.is_zero_approx() \
				and is_equal_approx(card.scale.x, float(card.cardData.get_combat_size())):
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
	if clamped and sync_peers:
		for peer: GridContainer3D in _related_overflow_grids(grid):
			if peer != grid:
				_refresh_grid_layout(peer, null, null, animate, false)

func _snap_grid_overflow(grid: GridContainer3D) -> void:
	var positions: Dictionary[Card, Vector3] = grid.get_card_positions()
	for card: Card in positions:
		if _defer_busy_card_layout(card, grid):
			continue
		card.position = positions[card]
		card.scale.x = card.cardData.get_combat_size()

func snap_hand_overflow(hand: CardHand) -> void:
	# Recompute the extent before snapping, since grouping may have changed it.
	hand.get_card_positions()
	if hand.overflow_window:
		hand.overflow_window.visual_offset = float(hand.overflow_window.offset)
	var positions: Dictionary[Card, Vector3] = hand.get_card_positions()
	for card: Card in positions:
		if _defer_busy_card_layout(card, hand):
			continue
		card.position = positions[card]

## Presentation-only: never invoked by selection prompts.
func reveal_effect_card(data: CardData) -> bool:
	if headless or not is_instance_valid(data):
		return false
	var game: Game = get_parent() as Game
	if game and is_instance_valid(game.selection_manager) and game.selection_manager.is_selecting():
		return false
	var card: Card = get_card_view(data)
	if not is_instance_valid(card):
		return false
	var parent: Node = card.get_layout_container()
	if parent == player_hand and player_hand.overflow_window:
		var was_grouped: bool = card.hand_group_hidden
		if was_grouped:
			card.hand_presentation_count += 1
			player_hand.refresh_groups()
		var changed: bool = player_hand.reveal_overflow_card(card)
		# Effect presentations need the card visible immediately, even if a
		# previous wheel movement was still travelling to the same target.
		if changed or not is_equal_approx(player_hand.overflow_window.visual_offset, float(player_hand.overflow_window.offset)):
			snap_hand_overflow(player_hand)
		if was_grouped:
			card.hand_presentation_count -= 1
			player_hand.request_group_refresh()
		return changed
	if parent is GridContainer3D:
		var grid: GridContainer3D = parent as GridContainer3D
		if not grid.overflow_window:
			return false
		var window: VisualOverflowWindow = grid.get_card_overflow_window(card)
		var clamped: bool = _configure_grid_overflow(grid, null, window)
		if clamped:
			window.visual_offset = float(window.offset)
			for peer: GridContainer3D in _related_overflow_grids(grid, window):
				_snap_grid_overflow(peer)
		var positions: Dictionary[Card, Vector3] = grid.get_logical_card_positions()
		if not positions.has(card) or is_zero_approx(grid.spacing):
			return false
		var width: int = data.get_combat_size()
		var column: int = grid.get_overflow_column(positions[card], width, grid.get_card_overflow_reference(card))
		var changed: bool = window.reveal(column, width)
		if not changed and is_equal_approx(window.visual_offset, float(window.offset)):
			return false
		window.visual_offset = float(window.offset)
		for peer: GridContainer3D in _related_overflow_grids(grid, window):
			_snap_grid_overflow(peer)
		return changed
	return false

func _on_hand_layout_changed(exiting_node: Node, hand: CardHand) -> void:
	_refresh_hand_layout(hand, [], exiting_node)

func _refresh_hand_layout(hand: CardHand, added_cards: Array[Card] = [], exiting_node: Node = null) -> void:
	if is_queued_for_deletion() or hand.is_queued_for_deletion() or not hand.is_inside_tree():
		return
	var positions: Dictionary[Card, Vector3] = hand.get_card_positions(exiting_node)
	for card: Card in positions:
		if not is_instance_valid(card) or card.is_queued_for_deletion() or not card.is_inside_tree() \
				or not is_instance_valid(card.card_representation) or not card.card_representation.is_inside_tree() \
				or not is_instance_valid(card.getAnimator()) or not card.getAnimator().is_inside_tree():
			continue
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
	if card.overflow_clip_exempt or _pending_commands.has(card.cardData):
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
	if not is_instance_valid(card) or not is_instance_valid(container) or card.get_layout_container() != container:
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
			var index: int = GameZone.location_index_of(zone)
			var columns: Dictionary = _formation_columns(index, card_data.playerControlled)
			var grid: GridContainer3D = zone_container.ally_side if card_data.playerControlled else zone_container.opponent_side
			if not columns.has(card_data):
				grid = zone_container.ally_camp if card_data.playerControlled else zone_container.opponent_camp
			_place_card_in_grid(card, grid)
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
			if card_data and card_data.isToken and GameZone.is_in_play(zone):
				card.card_representation.global_position = game.to_global(QUEUE_STACK_POSITION)
				card.getAnimator().settle_to_slot()
			else:
				card.getAnimator().make_small()
	
	# Connect to highlight manager AFTER card is in tree so @onready variables are initialized
	if game:
		game.connect_card_to_highlight_manager(card)

	return card

func _is_container_zone(zone: GameZone.e) -> bool:
	return zone in LIEUTENANT_HAND_ZONES or \
		zone == GameZone.e.DECK_PLAYER or \
		zone == GameZone.e.DECK_OPPONENT or \
		zone == GameZone.e.DECK_AGGRO or \
		zone == GameZone.e.DECK_CONTROL or \
		zone == GameZone.e.DECK_COMBO or \
		zone == GameZone.e.DECK_COMMANDER or \
		zone == GameZone.e.GRAVEYARD_PLAYER or \
		zone == GameZone.e.GRAVEYARD_OPPONENT or \
		zone == GameZone.e.EXILE_PLAYER or \
		zone == GameZone.e.EXILE_OPPONENT or \
		zone == GameZone.e.EXTRA_DECK_PLAYER

func _is_visible_container_zone(zone: GameZone.e) -> bool:
	return _is_container_zone(zone) and zone not in [GameZone.e.EXILE_PLAYER, GameZone.e.EXILE_OPPONENT]

func _card_at_container_anchor(card: Card, zone: GameZone.e) -> bool:
	if not is_instance_valid(card) or not _is_visible_container_zone(zone):
		return false
	var anchor: Node3D = get_target_node_for_zone(zone)
	return is_instance_valid(anchor) and card.card_representation.global_position.distance_squared_to(anchor.global_position) < 0.01

func container_movement_duration(origin: GameZone.e, destination: GameZone.e) -> float:
	var extra: float = 0.0
	for zone: GameZone.e in [origin, destination]:
		if _is_container_zone(zone):
			extra += 0.2
	return extra

func get_target_node_for_zone(zone: GameZone.e) -> Node3D:
	var zone_container = get_zone_container(zone)
	if zone_container and zone_container is Node3D:
		return zone_container as Node3D
	return null

func _get_or_create_card_for_zone_move(card_data: CardData, origin: GameZone.e = GameZone.e.UNKNOWN) -> Card:
	var card: Card = get_card_view(card_data) if card_data else null
	if card and is_instance_valid(card):
		if card.get_parent() == player_hand:
			player_hand.reveal_card_for_presentation(card)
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
		card.ready.connect(func() -> void: card.getAnimator().gameplay_started.connect(_track_gameplay), CONNECT_ONE_SHOT)
		add_child(card)
		if _is_container_zone(origin) and origin not in [GameZone.e.EXILE_PLAYER, GameZone.e.EXILE_OPPONENT]:
			var anchor: Node3D = get_target_node_for_zone(origin)
			if not anchor:
				push_error("GameView: missing source zone anchor")
				card.queue_free()
				return null
			card.global_position = anchor.global_position
	return card

func finish_card_animations(card: Card) -> bool:
	var animator: CardAnimator = card.getAnimator()
	while true:
		var completion: CardAnimator.Playback = animator.cancel_animation()
		if not await completion.wait():
			if is_instance_valid(card) and not card.is_queued_for_deletion():
				push_error("GameView: unable to finish animations before moving a card")
			return false
		if not is_instance_valid(card) or card.is_queued_for_deletion():
			return false
		if animator._pending_playbacks().is_empty():
			return true
	return false

func move_card_to_zone(card_data: CardData, target_zone: GameZone.e, duration: float = 0.5, local_target_offset: Vector3 = Vector3.INF, turn_face_up: bool = true, make_small_before_move: bool = false, delay: float = 0.0, emerge: bool = false) -> void:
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
		if GameZone.is_battlefield_zone(target_zone):
			var combat_zone = get_zone_container(target_zone) as CombatZone

			if turn_face_up and card_data.current_zone == target_zone:
				card.setFlip(true)
			if make_small_before_move:
				card.getAnimator().make_small()

			var visual_start = card.card_representation.global_position
			var index: int = GameZone.location_index_of(target_zone)
			var columns: Dictionary = _formation_columns(index, card_data.playerControlled)
			var grid: GridContainer3D = combat_zone.ally_side if card_data.playerControlled else combat_zone.opponent_side
			if not columns.has(card_data):
				grid = combat_zone.ally_camp if card_data.playerControlled else combat_zone.opponent_camp
			_place_card_in_grid(card, grid)
			card.card_representation.global_position = visual_start

			var tween = card.getAnimator().settle_to_slot(duration, emerge)
			await tween.wait()
			return
		else:
			final_local_target = Vector3.ZERO
			if target_node is CardHand:
				var incoming_cards: Array[Card] = [card]
				var positions: Dictionary[Card, Vector3] = target_node.get_card_positions(null, incoming_cards)
				final_local_target = Vector3(positions[card].x, 0, 0)

	if turn_face_up and card_data.current_zone == target_zone \
			and (target_zone == GameZone.e.HAND_PLAYER or GameZone.is_in_play(target_zone)):
		card.setFlip(true)

	if make_small_before_move:
		card.getAnimator().make_small()

	var visual_start: Vector3 = card.card_representation.global_position
	GameUtility.reparentCardWithoutMovingRepresentation(card, target_node, final_local_target)
	card.scale = Vector3.ONE
	card.card_representation.global_position = visual_start
	_notify_movement_placed(card)
	if target_node is CardHand:
		var updated_positions: Dictionary[Card, Vector3] = target_node.get_card_positions()
		if updated_positions.has(card):
			final_local_target = updated_positions[card]
			final_local_target.y = 0.0
			final_local_target.z = 0.0
	card.card_representation.global_position = visual_start
	var revision: int = card_data.zone_revision
	var animator: CardAnimator = card.getAnimator()
	var tween: CardAnimator.Playback = animator.move_to_position(final_local_target, duration, delay,
			emerge, _is_visible_container_zone(target_zone))
	if target_node is CardHand:
		_refresh_hand_layout(target_node)
	if not await tween.wait():
		if _is_visible_container_zone(target_zone) and card_data.zone_revision == revision \
				and is_instance_valid(card) and card.get_parent() == target_node:
			await _destroy_container_view_when_idle(card_data, card, target_node, target_zone, revision)
		elif target_node is CardHand and card_data.zone_revision == revision \
				and card_data.current_zone == target_zone and is_instance_valid(card) \
				and not card.is_queued_for_deletion() and card.get_parent() == target_node \
				and get_card_view(card_data) == card:
			if is_instance_valid(animator) and not animator.current_animation and not animator.is_being_dragged():
				var positions: Dictionary[Card, Vector3] = target_node.get_card_positions()
				if positions.has(card):
					card.position = positions[card]
				card.card_representation.position = Vector3.ZERO
				target_node.request_group_refresh()
		return
	
	# If moving to a container zone, destroy the temporary Card 3D object after animation
	if _is_visible_container_zone(target_zone):
		await _destroy_container_view_when_idle(card_data, card, target_node, target_zone, revision)

func _destroy_container_view_when_idle(card_data: CardData, card: Card, target_node: Node,
		target_zone: GameZone.e, revision: int) -> void:
	while card_data.zone_revision == revision and card_data.current_zone == target_zone \
			and is_instance_valid(card) and not card.is_queued_for_deletion() \
			and card.get_parent() == target_node and get_card_view(card_data) == card:
		var current: CardAnimator.Playback = card.getAnimator().current_animation
		if not current:
			destroy_card_view(card_data)
			return
		await current.wait()

func get_zone_container(zone: GameZone.e) -> Node:
	if GameZone.is_battlefield_zone(zone):
		var index: int = GameZone.location_index_of(zone)
		return combat_zones[index] if index >= 0 and index < combat_zones.size() else null
	match zone:
		GameZone.e.HAND_PLAYER:
			return player_hand
		GameZone.e.HAND_COMMANDER:
			return commander_hand
		GameZone.e.HAND_AGGRO:
			return combat_zones[0].get_lieutenant_hand_count() if combat_zones.size() > 0 else null
		GameZone.e.HAND_CONTROL:
			return combat_zones[1].get_lieutenant_hand_count() if combat_zones.size() > 1 else null
		GameZone.e.HAND_COMBO:
			return combat_zones[2].get_lieutenant_hand_count() if combat_zones.size() > 2 else null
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
	if dest_zone != GameZone.e.HAND_PLAYER:
		card.conceal_draw()
	
	# Get destination hand container
	var dest_hand = get_zone_container(dest_zone)
	if not dest_hand or not dest_hand is CardHand:
		push_error("GameView.animate_deck_to_hand: Invalid hand container")
		return
	
	# Get deck position for animation origin
	var deck_container = get_zone_container(_deck_zone_for_hand(dest_zone)) as Deck
	var origin_pos = deck_container.global_position
	
	card.global_position = origin_pos
	
	# Create draw animation
	var draw_position = Vector3(0, 2, 1)
	var animator = card.getAnimator()
	var tween = animator.draw_card(
		origin_pos,
		draw_position,
		dest_hand.global_position,
		0.0,
		card_data.playerControlled and card_data.is_facedown and card_data.current_zone == dest_zone,
		dest_zone == GameZone.e.HAND_PLAYER
	)
	
	# Reparent to destination hand
	GameUtility.reparentCardWithoutMovingRepresentation(card, dest_hand)
	_notify_movement_placed(card)
	
	# Wait for animation to complete
	if not await tween.wait():
		return
	
	# Arrange cards in hand
	arrange_hand(dest_hand, [card])

## Animate card entering battlefield
func animate_card_to_battlefield(card_data: CardData, dest_zone: GameZone.e, extra_duration: float = 0.0, emerge: bool = false) -> void:
	await move_card_to_zone(card_data, dest_zone, 0.4 + extra_duration, Vector3.INF, true, true, 0.0, emerge)

## Animate card to graveyard
func animate_card_to_graveyard(card_data: CardData, graveyard_zone: GameZone.e, extra_duration: float = 0.0, delay: float = 0.0, emerge: bool = false) -> void:
	await move_card_to_zone(card_data, graveyard_zone, 0.5 + extra_duration, Vector3.INF, true, false, delay, emerge)

## Animate card to combat zone
func animate_card_to_combat(card_data: CardData, combat_spot: GameZone.e, targetPosition: int = -1, extra_duration: float = 0.0, emerge: bool = false) -> void:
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
	var tween = card.getAnimator().settle_to_slot(0.15 + extra_duration, emerge)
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
	card.hide()
	if not await card.getAnimator().cancel_animation().wait():
		push_error("GameView: unable to finish animations before destroying the card view")
	if is_instance_valid(card):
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
func setup_ui_connections(game_data: GameData, on_main_action_callback: Callable) -> void:
	# Setup UI to follow game data signals
	game_ui.setup_game_data(game_data)

	# Route through dispatchers so the stack can override behavior
	main_action_button.pressed.connect(_dispatch_main_action)
	secondary_action_button.pressed.connect(_dispatch_secondary_action)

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
	show_extra_hand()
	return true

## Arrange extra deck cards in hand (for display only)
func arrange_extra_deck_hand(slots: Array[CardData]) -> void:
	if headless:
		return
	
	var spacing = 0.8  # Horizontal spacing between cards
	var loopC = 0
	
	# Clear existing cards
	for c in extra_hand.get_children():
		extra_hand.remove_child(c)
		c.queue_free()
	
	# Create a view for each slot, including those on cooldown.
	for card_data in slots:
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
	if card.hand_group_hidden:
		return false
	if headless:
		return true
	var animator: CardAnimator = card.getAnimator()
	return is_instance_valid(animator) and animator.is_available_for_interaction()

func can_hover_player_card(card: Card) -> bool:
	return is_card_available_for_player_interaction(card) and not _pending_commands.has(card.cardData)

func _can_drag_opponent_formation_card(card: Card) -> bool:
	if not is_instance_valid(card) or not is_instance_valid(card.cardData) or card.cardData.playerControlled:
		return false
	return can_draft_card(card.cardData)

func _can_drag_card_data(card: Card) -> bool:
	var game: Game = get_parent() as Game
	var data: CardData = card.cardData
	if GameZone.is_battlefield_zone(data.current_zone):
		return can_draft_card(data)
	return game.can_player_prepare_command(data)

func can_start_player_card_movement(card: Card) -> bool:
	return can_hover_player_card(card) and _can_drag_card_data(card)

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
	if not _can_drag_card_data(card):
		finish_player_card_drag(card)
		return false
	card.getAnimator().update_drag_position(target_position, outside_hand)
	return true

func finish_player_card_drag(card: Card, restore: bool = true) -> bool:
	if not is_instance_valid(card):
		return false
	var allowed: bool = _can_drag_card_data(card)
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
		if can_hover_player_card(card):
			card.getAnimator().lift_and_scale()
	else:
		card.getAnimator().go_to_rest()

func animate_card_selection_preparation(card: Card) -> bool:
	if headless:
		return true
	var data: CardData = card.cardData
	var revision: int = data.zone_revision
	var game: Game = get_parent() as Game
	var session: InteractionCoordinator.Session = game.interactions.current() if game else null
	if session and session.kind == InteractionCoordinator.Kind.SELECTION \
			and (card.get_layout_container() is CardHand or card.get_layout_container() is GridContainer3D):
		card.overflow_clip_exempt = true
	var completed: bool = await card.getAnimator().move_to_position(SELECTION_POSITION, 0.3).wait()
	completed = completed and is_instance_valid(card) and get_card_view(data) == card \
			and data.zone_revision == revision
	if not completed and is_instance_valid(card):
		card.overflow_clip_exempt = false
	return completed

func register_selection_presentation_cleanup(session: InteractionCoordinator.Session, card: Card) -> void:
	if headless:
		return
	session.add_cleanup(_restore_selection_presentation.bind(weakref(card), card.get_parent(), card.position, card.cardData.current_zone))

func clear_selection_clip_exemption(card_ref: WeakRef) -> void:
	var card: Card = card_ref.get_ref() as Card
	if is_instance_valid(card):
		card.overflow_clip_exempt = false

func _restore_selection_presentation(card_ref: WeakRef, original_parent: Node, original_position: Vector3, original_zone: GameZone.e) -> void:
	var card: Card = card_ref.get_ref() as Card
	if not is_instance_valid(card):
		return
	card.overflow_clip_exempt = false
	if not is_instance_valid(original_parent) \
			or not card.is_inside_tree() or card.get_parent() != original_parent or card.cardData.current_zone != original_zone:
		return
	if not await card.getAnimator().cancel_animation().wait():
		push_error("GameView: unable to finish the selection animation")
		return
	if not is_instance_valid(card) or not is_instance_valid(original_parent) \
			or not card.is_inside_tree() or card.get_parent() != original_parent or card.cardData.current_zone != original_zone:
		return
	card.position = original_position
	card.card_representation.position = Vector3.ZERO
	var grid: GridContainer3D = GridContainer3D.grid_for_card(card)
	if grid:
		_refresh_grid_layout(grid)
	elif original_parent is CardHand:
		_refresh_hand_layout(original_parent)

func cleanup_cast_presentation(card: Card, original_parent: Node, original_zone: GameZone.e, original_position: Vector3 = Vector3.ZERO) -> void:
	if not is_instance_valid(card) or not is_instance_valid(original_parent) \
			or not card.is_inside_tree() or not original_parent.is_inside_tree() \
			or card.get_parent() != get_parent() or card.cardData.current_zone != original_zone:
		return
	if not await card.getAnimator().cancel_animation().wait():
		push_error("GameView: unable to finish the cast animation")
		return
	if not is_instance_valid(card) or not is_instance_valid(original_parent) \
			or not card.is_inside_tree() or not original_parent.is_inside_tree() \
			or card.get_parent() != get_parent() or card.cardData.current_zone != original_zone:
		return
	if original_zone == GameZone.e.EXTRA_DECK_PLAYER and card.cardData.is_extra_deck_slot \
			and (original_parent == extra_hand or extra_hand.visible):
		var current_view: Card = get_card_view(card.cardData)
		if current_view and current_view != card:
			card.queue_free()
		else:
			restore_cancelled_card(card, extra_hand)
	elif _is_container_zone(original_zone):
		destroy_card_view(card.cardData)
	elif original_parent is CardHand:
		restore_cancelled_card(card, original_parent)
	else:
		# Effect casts can start in play, not only in a hand/container.
		card.getAnimator().make_small()
		GameUtility.reparentCardWithoutMovingRepresentation(card, original_parent, original_position)
		card.card_representation.position = Vector3.ZERO
		var grid: GridContainer3D = GridContainer3D.grid_for_card(card)
		if grid:
			_refresh_grid_layout(grid)

## Animate card to the visible queue stack
func animate_casting_preparation(card: Card, is_facedown: bool, emerge: bool = false) -> bool:
	if headless:
		return true
	var data: CardData = card.cardData
	var revision: int = data.zone_revision
	var game: Game = get_parent() as Game
	var session: InteractionCoordinator.Session = game.interactions.current()
	if not await finish_card_animations(card) or data.zone_revision != revision \
			or get_card_view(data) != card or (session and not session.is_open):
		return false
	if card.get_parent() == player_hand:
		player_hand.reveal_card_for_presentation(card)
	GameUtility.reparentCardWithoutMovingRepresentation(card, get_parent())
	return await card.getAnimator().cast_position(QUEUE_STACK_POSITION, is_facedown, emerge).wait()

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

func prepare_drawn_card(card_data: CardData, origin: GameZone.e, destination: GameZone.e,
		scope: InteractionCoordinator.CancellationScope = null) -> void:
	if headless:
		return
	if card_data.current_zone != destination:
		return
	if destination in LIEUTENANT_HAND_ZONES:
		var lieutenant_deck: Deck = get_zone_container(origin) as Deck
		if not lieutenant_deck or not get_zone_container(destination):
			push_error("GameView: invalid lieutenant deck-to-hand presentation zones")
			_cancel_lieutenant_draw(card_data)
			return
		lieutenant_deck.update_size()
		return
	var hand: CardHand = get_zone_container(destination) as CardHand
	var source_deck: Deck = get_zone_container(origin) as Deck
	if not hand or not source_deck:
		push_error("GameView: invalid deck-to-hand presentation zones")
		return
	var pending: Dictionary = _pending_hand_draws.get(card_data, {})
	if pending.is_empty() or pending["revision"] != card_data.zone_revision:
		if not scope:
			scope = (get_parent() as Game).interactions.cancellation_scope()
		pending = {"zone": destination, "revision": card_data.zone_revision, "scope": scope, "prepared": false}
		_pending_hand_draws[card_data] = pending
	var card_view: Card = get_card_view(card_data)
	if not is_instance_valid(card_view):
		card_view = create_card_view(card_data, GameZone.e.UNKNOWN)
		if not card_view:
			return
		if destination != GameZone.e.HAND_PLAYER:
			card_view.conceal_draw()
		add_child(card_view)
	else:
		if destination != GameZone.e.HAND_PLAYER:
			card_view.conceal_draw()
		var revision: int = card_data.zone_revision
		if not await card_view.getAnimator().cancel_animation().wait():
			push_error("GameView: unable to finish the previous animation before preparing a draw")
			return
		if not is_instance_valid(card_view) or card_data.zone_revision != revision \
				or card_data.current_zone != destination or get_card_view(card_data) != card_view:
			return
		if card_view.get_parent() != self:
			GameUtility.reparentWithoutMoving(card_view, self)
	card_view.global_position = source_deck.global_position
	card_view.card_representation.position = Vector3.ZERO
	pending["prepared"] = true
	source_deck.update_size()
	if pending.get("settle_when_prepared", false) \
			or (pending["scope"] as InteractionCoordinator.CancellationScope).is_cancelled():
		await _settle_pending_hand_draw(card_data)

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
		var participants: Array[CardData] = [hit["source"]]
		if hit["target"]:
			participants.append(hit["target"])
		for index: int in range(clashes.size() - 1, -1, -1):
			var clash: Array = clashes[index]
			if hit["source"] in clash or (hit["target"] and hit["target"] in clash):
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
	_combat_cancellation = cancellation
	var interactions: InteractionCoordinator = (get_parent() as Game).interactions
	_combat_interactions = interactions
	if not interactions.changed.is_connected(_cancel_interrupted_combat):
		interactions.changed.connect(_cancel_interrupted_combat)
	for clash: Array in clashes:
		if cancellation.is_cancelled() or _combat_presentation_exiting:
			_clear_deferred_combat_damage()
			_finish_combat_presentation()
			return
		if not headless:
			for participant: CardData in clash:
				if reveal_effect_card(participant):
					break
		await _present_combat_clash(clash, hits)
		if cancellation.is_cancelled() or _combat_presentation_exiting:
			_clear_deferred_combat_damage()
			_finish_combat_presentation()
			return
		var outcomes: Array[Dictionary] = []
		for record: Dictionary in records.duplicate():
			if record.get("source") in clash or record.get("data", {}).get("target") in clash:
				outcomes.append(record)
				records.erase(record)
		_reveal_combat_damage(outcomes)
		await present_resolved_events(outcomes, false)
	if not cancellation.is_cancelled() and not _combat_presentation_exiting:
		_reveal_combat_damage(records)
		await present_resolved_events(records)
	_clear_deferred_combat_damage()
	_finish_combat_presentation()

func _finish_combat_presentation() -> void:
	_disconnect_combat_cancellation()
	_combat_cancellation = null
	_combat_playbacks.clear()
	_playing_combat = false
	blocking_presentation_changed.emit()

func _disconnect_combat_cancellation() -> void:
	if _combat_interactions and _combat_interactions.changed.is_connected(_cancel_interrupted_combat):
		_combat_interactions.changed.disconnect(_cancel_interrupted_combat)
	_combat_interactions = null

func _cancel_interrupted_combat() -> void:
	if not _combat_cancellation or not _combat_cancellation.is_cancelled():
		return
	_cancel_combat_playbacks()

func _cancel_combat_playbacks() -> void:
	# Cancelling a playback can synchronously resume and clear the active list.
	var playbacks: Array[CardAnimator.Playback] = _combat_playbacks.duplicate()
	for card_ref: WeakRef in _card_views.values().duplicate():
		var card: Card = card_ref.get_ref() as Card
		if is_instance_valid(card) and card.getAnimator().current_animation in playbacks:
			card.getAnimator().cancel_animation()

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
	if cards.size() == 1:
		var card_view: Card = cards[0]
		var direct: bool = false
		for hit: Dictionary in hits:
			if hit["source"] == card_view.cardData and hit["target"] == null:
				direct = true
				break
		var zone: GameZone.e = card_view.cardData.current_zone
		var index: int = GameZone.location_index_of(zone)
		if direct and GameZone.is_battlefield_zone(zone) and index >= 0 and index < combat_zones.size():
			var combat_zone: CombatZone = combat_zones[index]
			var own_grid: GridContainer3D = combat_zone.ally_side if card_view.cardData.playerControlled else combat_zone.opponent_side
			var opposing_grid: GridContainer3D = combat_zone.opponent_side if own_grid == combat_zone.ally_side else combat_zone.ally_side
			var strike_position: Vector3 = card_view.global_position + (opposing_grid.global_position - own_grid.global_position) * 0.5
			var animation: CardAnimator.Playback = card_view.getAnimator().animate_combat_strike_to(strike_position)
			_combat_playbacks.append(animation)
			if _combat_presentation_exiting or (_combat_cancellation and _combat_cancellation.is_cancelled()):
				if is_instance_valid(card_view) and card_view.getAnimator().current_animation == animation:
					card_view.getAnimator().cancel_animation()
				_cancel_combat_playbacks()
			await animation.wait()
			_combat_playbacks.erase(animation)
		return
	if cards.size() < 2:
		return
	center /= cards.size()
	var animations: Array[CardAnimator.Playback] = []
	for card_view: Card in cards:
		for hit: Dictionary in hits:
			if hit["source"] == card_view.cardData:
				var animation: CardAnimator.Playback = card_view.getAnimator().animate_combat_strike_to(center)
				animations.append(animation)
				_combat_playbacks.append(animation)
				if _combat_presentation_exiting or (_combat_cancellation and _combat_cancellation.is_cancelled()):
					if is_instance_valid(card_view) and card_view.getAnimator().current_animation == animation:
						card_view.getAnimator().cancel_animation()
				break
		if _combat_presentation_exiting or (_combat_cancellation and _combat_cancellation.is_cancelled()):
			_cancel_combat_playbacks()
			break
	for animation: CardAnimator.Playback in animations:
		await animation.wait()
		_combat_playbacks.erase(animation)

func queue_resolved_event(record: Dictionary) -> void:
	var data: Dictionary = record.get("data", {})
	var auto_only: bool = record.get("event_type") != EffectType.Type.MOVE_CARD \
		and not record.get("affected_cards", []).is_empty()
	if record.get("success", false) and (data.get("deck_to_hand", false) or data.has("presentation") or auto_only):
		if _collecting_combat and record.get("event_type") == EffectType.Type.DEAL_DAMAGE and data.get("combat_damage", false):
			_combat_presentations.append(record)
		else:
			_pending_presentations.append(record)

func flush_resolved_events(allow_auto_scroll: bool = true) -> bool:
	if _presenting_events:
		await presentations_flushed
		return false
	_presenting_events = true
	var scrolled: bool = false
	while not _pending_presentations.is_empty():
		var records: Array[Dictionary] = _pending_presentations
		_pending_presentations = []
		if await present_resolved_events(records, allow_auto_scroll and not scrolled):
			scrolled = true
	_presenting_events = false
	presentations_flushed.emit()
	return scrolled

func _presentation_card(record: Dictionary) -> CardData:
	var data: Dictionary = record.get("data", {})
	var visual: Dictionary = data.get("presentation", {})
	if visual.has("card"):
		return visual.get("card") as CardData
	if data.get("deck_to_hand", false):
		return data.get("target") as CardData
	return null

func _presentation_candidates(record: Dictionary) -> Array[CardData]:
	var result: Array[CardData] = []
	for affected: Variant in record.get("affected_cards", []):
		if affected is CardData and affected not in result:
			result.append(affected as CardData)
	var card: CardData = _presentation_card(record)
	if card and card not in result:
		result.append(card)
	return result

func present_resolved_events(records: Array, allow_auto_scroll: bool = true) -> bool:
	var event_groups: Dictionary = {}
	var hand_cards_reserved: bool = false
	var draw_reservations: Array[WeakRef] = []
	var scrolled: bool = false
	for record: Dictionary in records:
		if not record.get("success", false):
			continue
		var event_type: EffectType.Type = record.get("event_type", EffectType.Type.NONE)
		if not headless and ((event_type in [EffectType.Type.DEAL_DAMAGE, EffectType.Type.HEAL,
				EffectType.Type.PUMP, EffectType.Type.SWITCH_POSITIONS] \
				and record.get("data", {}).has("presentation")) \
				or (event_type == EffectType.Type.MOVE_CARD and record.get("data", {}).get("deck_to_hand", false))):
			var card: Card = get_card_view(_presentation_card(record))
			var player_draw: bool = event_type == EffectType.Type.MOVE_CARD \
				and record.get("data", {}).get("destination_zone") == GameZone.e.HAND_PLAYER
			if is_instance_valid(card) and (card.get_parent() == player_hand or player_draw):
				card.hand_presentation_count += 1
				hand_cards_reserved = true
				if event_type == EffectType.Type.MOVE_CARD:
					draw_reservations.append(weakref(card))
		if not event_groups.has(event_type):
			event_groups[event_type] = []
		event_groups[event_type].append(record)
	if hand_cards_reserved:
		player_hand.refresh_groups()
	if allow_auto_scroll and not headless:
		for record: Dictionary in records:
			if not record.get("success", false):
				continue
			for candidate: CardData in _presentation_candidates(record):
				if reveal_effect_card(candidate):
					scrolled = true
					break
			if scrolled:
				break
	for event_type: EffectType.Type in event_groups:
		var group: Array = event_groups[event_type]
		match event_type:
			EffectType.Type.MOVE_CARD:
				await _present_deck_to_hand_events(group)
				for card_ref: WeakRef in draw_reservations:
					_finish_hand_card_presentation(card_ref)
			EffectType.Type.DEAL_DAMAGE, EffectType.Type.HEAL, EffectType.Type.PUMP, EffectType.Type.SWITCH_POSITIONS:
				_present_floating_text_events(group)
			_:
				for record: Dictionary in group:
					if record.get("data", {}).has("presentation"):
						push_error("GameView: no presentation handler for " + EffectType.type_to_string(event_type))
						break
	return scrolled

func _present_floating_text_events(records: Array) -> void:
	if headless:
		return
	for record: Dictionary in records:
		var data: Dictionary = record.get("data", {})
		if not data.has("presentation"):
			continue
		var presentation: Dictionary = data["presentation"]
		var position: Vector3 = presentation["position"]
		var card_data: CardData = presentation.get("card") as CardData
		var card: Card = get_card_view(card_data)
		if is_instance_valid(card) and card.get_parent() == player_hand:
			var positions: Dictionary[Card, Vector3] = player_hand.get_card_positions()
			if positions.has(card):
				card.position = positions[card]
			position = card.global_position
		elif is_instance_valid(card):
			var grid: GridContainer3D = GridContainer3D.grid_for_card(card)
			if grid and grid.overflow_window:
				position = card.global_position
		var tween: Tween = AnimationsManagerAL.show_floating_text(get_parent(), position, presentation["text"], presentation["color"])
		if is_instance_valid(card) and card.get_parent() == player_hand:
			tween.finished.connect(_finish_hand_card_presentation.bind(weakref(card)), CONNECT_ONE_SHOT)

func _finish_hand_card_presentation(card_ref: WeakRef) -> void:
	var card: Card = card_ref.get_ref() as Card
	if not is_instance_valid(card):
		return
	card.hand_presentation_count = maxi(0, card.hand_presentation_count - 1)
	if card.get_parent() == player_hand:
		player_hand.request_group_refresh()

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
			if destination in LIEUTENANT_HAND_ZONES:
				var pending: Dictionary = _pending_lieutenant_draws.get(card, {})
				if pending.is_empty() or pending["revision"] != data.get("zone_revision", -1):
					continue
			else:
				var pending: Dictionary = _pending_hand_draws.get(card, {})
				if pending.is_empty() or pending["revision"] != data.get("zone_revision", -1) \
						or pending["zone"] != destination:
					continue
			if card.current_zone == destination and card not in seen:
				seen.append(card)
				entries.append(data)
		if entries.is_empty():
			continue
		if destination in LIEUTENANT_HAND_ZONES:
			_start_lieutenant_draw_animations(entries, destination)
			continue
		var hand: CardHand = get_zone_container(destination) as CardHand
		if not hand:
			push_error("GameView: unable to present deck-to-hand events for invalid zones")
			continue
		var started: Array[CardAnimator.Playback] = _start_draw_animations(entries, hand, destination == GameZone.e.HAND_PLAYER)
		animations.append_array(started)
		for data: Dictionary in entries:
			var card: CardData = data["target"]
			var view: Card = get_card_view(card)
			var playback: CardAnimator.Playback = view.getAnimator().current_animation if is_instance_valid(view) else null
			if playback and playback in started:
				var pending: Dictionary = _pending_hand_draws[card]
				pending["playback"] = playback
				playback.settled.connect(_finish_pending_hand_draw.bind(card, int(pending["revision"]), playback), CONNECT_ONE_SHOT)
			else:
				_settle_pending_hand_draw(card)
	for animation: CardAnimator.Playback in animations:
		await animation.wait()

func _start_lieutenant_draw_animations(entries: Array[Dictionary], destination: GameZone.e) -> void:
	var index: int = LIEUTENANT_HAND_ZONES.find(destination)
	if index < 0 or index >= combat_zones.size():
		push_error("GameView: invalid lieutenant hand destination")
		for data: Dictionary in entries:
			_cancel_lieutenant_draw(data["target"])
		return
	var zone: CombatZone = combat_zones[index]
	var anchor: MeshInstance3D = zone.get_lieutenant_hand_count()
	var material: StandardMaterial3D = anchor.mesh.surface_get_material(0) as StandardMaterial3D if anchor.mesh else null
	if not material:
		push_error("GameView: lieutenant hand counter requires a textured material")
		for data: Dictionary in entries:
			_cancel_lieutenant_draw(data["target"])
		return
	for i: int in range(entries.size()):
		var data: Dictionary = entries[i]
		var card: CardData = data["target"]
		var source: Deck = get_zone_container(data["origin_zone"]) as Deck
		if not source:
			push_error("GameView: unable to present a lieutenant draw from an invalid deck")
			_cancel_lieutenant_draw(card)
			continue
		var icon := MeshInstance3D.new()
		icon.mesh = anchor.mesh
		var fade_material: StandardMaterial3D = material.duplicate() as StandardMaterial3D
		fade_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		icon.material_override = fade_material
		zone.add_child(icon)
		icon.transform = zone.global_transform.affine_inverse() * source.cover.global_transform
		icon.position = zone.to_local(source.cover.to_global(Vector3(0.0, 0.005, 0.0)))
		var target: Vector3 = zone.to_local(anchor.global_position)
		var lifted_target: Vector3 = zone.to_local(anchor.global_position + CardAnimator.CONTAINER_LIFT)
		var original_scale: Vector3 = icon.scale
		var target_transform: Transform3D = zone.global_transform.affine_inverse() * anchor.global_transform
		var target_rotation: Vector3 = target_transform.basis.get_euler()
		var scale_icon: Callable = CardAnimator.set_container_visual_scale.bind(icon, original_scale, icon.visible)
		icon.hide()
		var playback := CardAnimator.Playback.new()
		var tween: Tween = create_tween()
		tween.set_speed_scale(CardAnimator.ANIMATION_SPEED)
		playback.tween = tween
		var delay: float = minf(i * 0.1, 0.8)
		if delay > 0.0:
			tween.tween_interval(delay)
		tween.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
		tween.tween_callback(icon.show)
		tween.tween_property(icon, "position", lifted_target, CardAnimator.CONTAINER_STAGE_DURATION)
		tween.parallel().tween_property(icon, "rotation", target_rotation, CardAnimator.CONTAINER_STAGE_DURATION)
		tween.tween_property(icon, "position", target, CardAnimator.CONTAINER_STAGE_DURATION)
		tween.parallel().tween_method(scale_icon, 1.0, 0.0, CardAnimator.CONTAINER_STAGE_DURATION)
		tween.parallel().tween_property(fade_material, "albedo_color:a", 0.0, CardAnimator.CONTAINER_STAGE_DURATION)
		var pending: Dictionary = _pending_lieutenant_draws[card]
		pending["icon"] = icon
		pending["playback"] = playback
		tween.finished.connect(_finish_lieutenant_draw.bind(card, int(pending["revision"]), playback), CONNECT_ONE_SHOT)

func _finish_lieutenant_draw(card: CardData, revision: int, playback: CardAnimator.Playback) -> void:
	var pending: Dictionary = _pending_lieutenant_draws.get(card, {})
	if not pending.is_empty() and pending["revision"] == revision and pending.get("playback") == playback:
		_pending_lieutenant_draws.erase(card)
		var icon: MeshInstance3D = pending.get("icon")
		if is_instance_valid(icon):
			icon.queue_free()
		_sync_lieutenant_hand_count(pending["zone"])
	playback.finish(CardAnimator.Playback.Status.COMPLETED)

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
		if not is_player:
			card_view.conceal_draw()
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
			is_player and card_view.cardData.is_facedown,
			is_player
		)
		animations.append(tween)
	
	return animations

## Update extra deck outline visibility
func update_extra_deck_outline(has_castable_cards: bool) -> void:
	if has_castable_cards:
		extra_deck.get_node("MeshInstance3D/Outline").show()
	else:
		extra_deck.get_node("MeshInstance3D/Outline").hide()

## Toggle admin console
func toggle_admin_console() -> void:
	admin_scene.visible = not admin_scene.visible

## Get combat zones array
func get_combat_zones() -> Array[CombatZone]:
	return combat_zones

func set_battlefield_focus(index: int, duration: float = _FOCUS_TWEEN_DURATION) -> void:
	"""Move combat zones to focused or wide layout.
	index: 0-2 = focus that zone; -1 = wide view showing all three.
	All positions share the battlefield center's y/z and only differ by x-offset.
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
		# Wide view: shrink all zones to a third of their width with a small gap between them
		# so location 1/2/3 each occupy the left/middle/right third of the screen.
		var wide_spacing := combat_zones[1].get_compact_width() + _GLOBAL_LOCATION_GAP
		for i in range(combat_zones.size()):
			combat_zones[i].set_compact(true, duration)
			for grid: GridContainer3D in [combat_zones[i].ally_side, combat_zones[i].opponent_side,
					combat_zones[i].ally_camp, combat_zones[i].opponent_camp]:
				_refresh_grid_layout(grid)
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
			for grid: GridContainer3D in [combat_zones[i].ally_side, combat_zones[i].opponent_side,
					combat_zones[i].ally_camp, combat_zones[i].opponent_camp]:
				_refresh_grid_layout(grid)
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
	var cards_in_zone: Array[CardData] = game.game_data.get_visible_cards_in_zone(container.zone_name) \
		if container.zone_name in [GameZone.e.GRAVEYARD_PLAYER, GameZone.e.GRAVEYARD_OPPONENT] \
		else game.game_data.get_cards_in_zone(container.zone_name)
	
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
