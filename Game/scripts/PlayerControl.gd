extends Node3D
class_name PlayerControl

# Reference to the CardPopupManager in the UI
@onready var card_popup_manager: CardPopupManager = $"../UI/CardPopupManager"

# Reference to active hand - set by Game
var activeHand: CardHand
@onready var mouse_intercept_plane: StaticBody3D = $"../Camera3D/mouseInterceptPlane"
@onready var camera: Camera3D = $"../Camera3D"
@onready var game_view: GameView = get_parent() as GameView

signal tryMoveCard(card_data: CardData, target: Node3D)
signal rightClick(target: Node3D)  # Can be Card or CardContainer
signal leftClick(objectUnderMouse: Node3D)
signal focus_battlefield(index: int)  # -1 = wide view, 0-2 = focus zone
# Drag animations are authorized through GameView.

const HAND_ZONE_CUTTOFF = 600
const DRAG_THRESHOLD: float = 8.0

# Dragging offset constant
const DRAG_OFFSET_X = 150  # Pixels to offset dragged card to the right

# Popup positioning constants (same as CardAlbum)
const POPUP_LEFT_MARGIN = 5
const ENLARGED_CARD_HEIGHT = 600

const HOVER_PREVIEW_DELAY: float = 0.3
const HOVER_PREVIEW_SCALE: float = 0.85
const HOVER_PREVIEW_GAP: float = 18.0
const HOVER_PREVIEW_SCENE: PackedScene = preload("res://Shared/scenes/Card2D.tscn")

var _hover_preview_target: Card
var _hover_preview_data: CardData
var _hover_preview_zone_revision: int = -1
var _hover_preview_elapsed: float = 0.0
var _hover_preview: Card2D
var _pointer_in_viewport: bool = true

func _ready() -> void:
	get_viewport().mouse_entered.connect(_on_viewport_mouse_entered)
	get_viewport().mouse_exited.connect(_on_viewport_mouse_exited)

func _exit_tree() -> void:
	_reset_hover_preview()
	_set_drop_preview_target(null)
	_clear_assignment_indicators()
	get_viewport().mouse_entered.disconnect(_on_viewport_mouse_entered)
	get_viewport().mouse_exited.disconnect(_on_viewport_mouse_exited)

func _on_viewport_mouse_entered() -> void:
	_pointer_in_viewport = true

func _on_viewport_mouse_exited() -> void:
	_pointer_in_viewport = false
	_reset_hover_preview()
	_set_drop_preview_target(null)

func _input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed:
		_reset_hover_preview()

func _physics_process(delta: float) -> void:
	var viewport: Viewport = get_viewport()
	var pointer: Vector2 = viewport.get_mouse_position()
	if not _pointer_in_viewport or not viewport.get_visible_rect().has_point(pointer) \
			or viewport.gui_get_hovered_control() != null \
			or Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) \
			or Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT) \
			or Input.is_mouse_button_pressed(MOUSE_BUTTON_MIDDLE) \
			or is_instance_valid(dragged_card) \
			or is_instance_valid(card_popup_manager.card_in_popup):
		_reset_hover_preview()
		return

	# Unlike getCardUnderMouse(), do not raycast through other objects.
	var ray_origin: Vector3 = camera.project_ray_origin(pointer)
	var ray_end: Vector3 = ray_origin + camera.project_ray_normal(pointer) * 1000.0
	var query: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(
			ray_origin, ray_end, 1 | CombatZone.LINGERING_PICK_LAYER)
	query.collide_with_areas = true
	var hit: Dictionary = camera.get_world_3d().direct_space_state.intersect_ray(query)
	var node: Node = hit.get("collider") as Node
	while node != null and not node is Card:
		node = node.get_parent()
	var target: Card = node as Card
	if not _can_preview_card(target):
		_reset_hover_preview()
		return
	if target != _hover_preview_target or target.cardData != _hover_preview_data \
			or target.cardData.zone_revision != _hover_preview_zone_revision:
		_reset_hover_preview()
		_hover_preview_target = target
		_hover_preview_data = target.cardData
		_hover_preview_zone_revision = target.cardData.zone_revision

	if not is_instance_valid(_hover_preview):
		_hover_preview_elapsed += delta
		if _hover_preview_elapsed >= HOVER_PREVIEW_DELAY:
			_show_hover_preview()
	if is_instance_valid(_hover_preview):
		_position_hover_preview(viewport.get_visible_rect())

func _can_preview_card(card: Card) -> bool:
	if not is_instance_valid(card) or card.is_queued_for_deletion() \
			or not card.is_inside_tree() or not card.is_visible_in_tree() \
			or card.cardData == null or card.cardData.is_facedown \
			or (not card.has_meta("lingering_display") and not GameZone.is_in_play(card.cardData.current_zone)):
		return false
	var animator: CardAnimator = card.getAnimator()
	return is_instance_valid(animator) and animator.current_state == CardAnimator.AnimationState.IDLE \
			and (animator.current_animation == null or animator.current_animation.status != CardAnimator.Playback.Status.RUNNING) \
			and (animator.size_tween == null or not animator.size_tween.is_valid() or not animator.size_tween.is_running())

func _show_hover_preview() -> void:
	_hover_preview = HOVER_PREVIEW_SCENE.instantiate() as Card2D
	card_popup_manager.get_parent().add_child(_hover_preview)
	_ignore_preview_mouse(_hover_preview)
	_hover_preview.scale = Vector2.ONE * HOVER_PREVIEW_SCALE
	_hover_preview.set_card(_hover_preview_data)
	_hover_preview_data.dirty_data.connect(_refresh_hover_preview)
	_hover_preview_data.command_state_changed.connect(_refresh_hover_preview)

func _ignore_preview_mouse(node: Node) -> void:
	if node is Control:
		(node as Control).mouse_filter = Control.MOUSE_FILTER_IGNORE
	for child: Node in node.get_children():
		_ignore_preview_mouse(child)

func _refresh_hover_preview() -> void:
	if not _can_preview_card(_hover_preview_target) \
			or _hover_preview_target.cardData != _hover_preview_data \
			or _hover_preview_data.zone_revision != _hover_preview_zone_revision:
		_reset_hover_preview()
	elif is_instance_valid(_hover_preview):
		_hover_preview.set_card(_hover_preview_data)

func _position_hover_preview(bounds: Rect2) -> void:
	var card_size: Vector2 = _hover_preview.size
	var preview_scale: float = minf(HOVER_PREVIEW_SCALE, minf(
		bounds.size.x / maxf(card_size.x, 1.0), bounds.size.y / maxf(card_size.y, 1.0)))
	_hover_preview.scale = Vector2.ONE * preview_scale
	var preview_size: Vector2 = card_size * preview_scale
	var mesh: MeshInstance3D = _hover_preview_target.card_representation
	var card_bounds: AABB = mesh.get_aabb()
	var projected_min: Vector2 = Vector2(INF, INF)
	var projected_max: Vector2 = Vector2(-INF, -INF)
	for index: int in range(8):
		var point: Vector2 = camera.unproject_position(mesh.global_transform * card_bounds.get_endpoint(index))
		projected_min = projected_min.min(point)
		projected_max = projected_max.max(point)
	var x: float = projected_max.x + HOVER_PREVIEW_GAP
	if x + preview_size.x > bounds.end.x and projected_min.x - bounds.position.x > bounds.end.x - projected_max.x:
		x = projected_min.x - HOVER_PREVIEW_GAP - preview_size.x
	_hover_preview.global_position = Vector2(
		clampf(x, bounds.position.x, maxf(bounds.position.x, bounds.end.x - preview_size.x)),
		clampf(projected_min.y, bounds.position.y, maxf(bounds.position.y, bounds.end.y - preview_size.y))
	)

func _reset_hover_preview() -> void:
	if _hover_preview_data != null:
		if _hover_preview_data.dirty_data.is_connected(_refresh_hover_preview):
			_hover_preview_data.dirty_data.disconnect(_refresh_hover_preview)
		if _hover_preview_data.command_state_changed.is_connected(_refresh_hover_preview):
			_hover_preview_data.command_state_changed.disconnect(_refresh_hover_preview)
	if is_instance_valid(_hover_preview):
		_hover_preview.hide()
		_hover_preview.queue_free()
	_hover_preview = null
	_hover_preview_target = null
	_hover_preview_data = null
	_hover_preview_zone_revision = -1
	_hover_preview_elapsed = 0.0

var cardInHandUnderMouse: Card = null
var currently_highlighted_card: Card = null
var currently_highlighted_target: Node3D = null


func updateHighlights():
	"""Update which objects should be highlighted based on current state"""
	var target_card: Card = null
	
	# Determine which card should be highlighted
	if isMousePointerInHandZone():
		# In hand zone - highlight card that would be popped up
		target_card = cardInHandUnderMouse
	
	# Update highlight state
	if currently_highlighted_card != target_card:
		# Remove highlight from previously highlighted card
		if currently_highlighted_card:
			currently_highlighted_card.highlight(false)
		
		# Add highlight to new target card
		if target_card:
			target_card.highlight(true)
		
		currently_highlighted_card = target_card

func clearTargetHighlight():
	"""Clear the current target highlight"""
	if currently_highlighted_target and currently_highlighted_target.has_method("highlight"):
		currently_highlighted_target.highlight(false)
	currently_highlighted_target = null
	

var dragged_card: Card = null
var mouseDownButtonPos: Vector2 = Vector2.INF
var _pressed_target: Node3D = null
var _pressed_movable_card: Card = null
var _drop_preview_indicator: DropTargetIndicator = null
var _assignment_indicators: Array[CombatSlotIndicator] = []
var _assignment_preview_target: CombatSlotIndicator

func _process(_delta: float) -> void:
	if not _assignment_indicators.is_empty():
		if is_instance_valid(dragged_card) and dragged_card.getAnimator().is_being_dragged():
			_update_drop_preview(get_viewport().get_mouse_position(),
				get_viewport().get_mouse_position().y <= HAND_ZONE_CUTTOFF)
		else:
			_clear_assignment_indicators()
	if is_instance_valid(_drop_preview_indicator) and (not is_instance_valid(dragged_card) \
			or not dragged_card.getAnimator().is_being_dragged()):
		_set_drop_preview_target(null)

func cancel_player_drag() -> void:
	_set_drop_preview_target(null)
	_clear_assignment_indicators()
	if is_instance_valid(dragged_card) and dragged_card.getAnimator().is_being_dragged():
		game_view.finish_player_card_drag(dragged_card)
	dragged_card = null
	mouseDownButtonPos = Vector2.INF
	_pressed_target = null
	_pressed_movable_card = null

func _begin_press(target: Node3D, pointer_position: Vector2) -> void:
	mouseDownButtonPos = pointer_position
	_pressed_target = target
	_pressed_movable_card = target as Card if target is Card and game_view.can_start_player_card_movement(target) else null

func _try_start_drag(pointer_position: Vector2) -> void:
	if dragged_card or mouseDownButtonPos == Vector2.INF:
		return
	if pointer_position.distance_to(mouseDownButtonPos) < DRAG_THRESHOLD:
		return
	if is_instance_valid(_pressed_movable_card) and game_view.try_start_player_card_drag(_pressed_movable_card):
		dragged_card = _pressed_movable_card
		_show_assignment_indicators(dragged_card)
		var animator: CardAnimator = dragged_card.getAnimator()
		if not animator.drag_ended.is_connected(_on_player_drag_ended):
			animator.drag_ended.connect(_on_player_drag_ended, CONNECT_ONE_SHOT)
	_pressed_movable_card = null

func _on_player_drag_ended(_card: Card) -> void:
	_set_drop_preview_target(null)
	_clear_assignment_indicators()

func _show_assignment_indicators(card: Card) -> void:
	_clear_assignment_indicators()
	if not card.cardData.playerControlled or not game_view.can_draft_card(card.cardData):
		return
	for index: int in range(game_view.combat_zones.size()):
		var grid: GridContainer3D = game_view.combat_zones[index].ally_side
		for column: int in game_view.get_draft_placement_columns(card.cardData, index):
			var indicator := CombatSlotIndicator.new()
			indicator.setup(column, card.cardData.get_combat_size())
			indicator.configure_drag_preview(
				game_view.is_draft_placement_unopposed(card.cardData, index, column))
			grid.add_child(indicator)
			indicator.position = Vector3(
				(column + (card.cardData.get_combat_size() - 1) / 2.0) * grid.spacing, 0.16, 0.0)
			indicator.update_overflow()
			_assignment_indicators.append(indicator)
		game_view.refresh_overflow_grid(grid)

func _clear_assignment_indicators() -> void:
	_set_assignment_preview_target(null)
	var grids: Array[GridContainer3D] = []
	for indicator: CombatSlotIndicator in _assignment_indicators:
		if not is_instance_valid(indicator):
			continue
		var grid: GridContainer3D = indicator.get_parent() as GridContainer3D
		if grid and grid not in grids:
			grids.append(grid)
		indicator.collision_layer = 0
		indicator.hide()
		indicator.queue_free()
	_assignment_indicators.clear()
	for grid: GridContainer3D in grids:
		game_view.refresh_overflow_grid(grid)

func _set_assignment_preview_target(target: CombatSlotIndicator) -> void:
	if is_instance_valid(_assignment_preview_target):
		_assignment_preview_target.set_targeted(false)
	_assignment_preview_target = target
	if is_instance_valid(target):
		target.set_targeted(true)

func _assignment_indicator_at_screen_position(screen_position: Vector2) -> CombatSlotIndicator:
	var origin: Vector3 = camera.project_ray_origin(screen_position)
	var direction: Vector3 = camera.project_ray_normal(screen_position)
	var best: CombatSlotIndicator
	var best_distance: float = INF
	for indicator: CombatSlotIndicator in _assignment_indicators:
		if not is_instance_valid(indicator) or indicator.is_queued_for_deletion():
			continue
		var grid: GridContainer3D = indicator.get_parent() as GridContainer3D
		var hit: Variant = _intersect_overflow_plane(grid, indicator.position.y, origin, direction)
		if not hit is Vector3 or not grid.is_overflow_point_visible(hit):
			continue
		var local: Vector3 = indicator.to_local(hit)
		var distance: float = absf(local.x)
		if absf(local.z) <= 0.445 and distance <= grid.spacing / 2.0 and distance < best_distance:
			best = indicator
			best_distance = distance
	return best

func _on_drop_indicator_exiting() -> void:
	_drop_preview_indicator = null

func _set_drop_preview_target(target: Node3D) -> void:
	_set_assignment_preview_target(target as CombatSlotIndicator)
	# Cards played from hand target a location as a whole. Cards already in play
	# target only the player's valid movement row within that location.
	var visual: Node3D = target
	if visual is GridContainer3D and visual.get_parent() is CombatZone:
		var grid: GridContainer3D = visual as GridContainer3D
		var zone: CombatZone = grid.get_parent() as CombatZone
		if is_instance_valid(dragged_card) and GameZone.is_in_play(dragged_card.cardData.current_zone):
			var destination_grid: GridContainer3D = _get_player_movement_grid(zone, dragged_card.cardData.current_zone)
			visual = grid if grid == destination_grid else null
		else:
			visual = zone
	elif visual is CombatZone and is_instance_valid(dragged_card) \
			and GameZone.is_in_play(dragged_card.cardData.current_zone):
		visual = _get_player_movement_grid(visual as CombatZone, dragged_card.cardData.current_zone)
	var indicator: DropTargetIndicator = null
	if is_instance_valid(visual):
		indicator = visual.get_node_or_null("DropTargetIndicator") as DropTargetIndicator
		if not indicator and visual is Card:
			indicator = visual.get_node_or_null("CardRepresentation/DropTargetIndicator") as DropTargetIndicator
	if indicator == _drop_preview_indicator:
		return
	if is_instance_valid(_drop_preview_indicator):
		if _drop_preview_indicator.tree_exiting.is_connected(_on_drop_indicator_exiting):
			_drop_preview_indicator.tree_exiting.disconnect(_on_drop_indicator_exiting)
		_drop_preview_indicator.set_targeted(false)
	_drop_preview_indicator = indicator
	if is_instance_valid(indicator):
		indicator.tree_exiting.connect(_on_drop_indicator_exiting, CONNECT_ONE_SHOT)
		indicator.set_targeted(true)

func _get_player_movement_grid(zone: CombatZone, source_zone: GameZone.e) -> GridContainer3D:
	if GameZone.is_battlefield_zone(source_zone):
		return zone.ally_camp if is_instance_valid(dragged_card) \
			and game_view.is_drafted_player(dragged_card.cardData) else zone.ally_side
	return null

func _resolve_player_drop(mouse_position: Vector2, outside_hand: bool) -> Node3D:
	if is_instance_valid(dragged_card) and dragged_card.cardData.playerControlled \
			and GameZone.is_battlefield_zone(dragged_card.cardData.current_zone):
		var slot: CombatSlotIndicator = _assignment_indicator_at_screen_position(mouse_position)
		if slot or not game_view.is_drafted_player(dragged_card.cardData):
			return slot
		var bench: Node3D = _getObjectAtScreenPosition(mouse_position, [GridContainer3D, CombatZone])
		var index: int = GameZone.location_index_of(dragged_card.cardData.current_zone)
		var location: CombatZone = game_view.combat_zones[index]
		return bench if bench == location.ally_camp else null
	if is_instance_valid(dragged_card) and not dragged_card.cardData.playerControlled:
		return getObjectAtScreenPosition(mouse_position, Card)
	var explicit_target: Node3D = _getObjectAtScreenPosition(mouse_position, [ExtraDeck, GridContainer3D, CombatZone])
	if explicit_target:
		return explicit_target
	return getObjectAtScreenPosition(mouse_position) if outside_hand else null

func _update_drop_preview(mouse_position: Vector2, outside_hand: bool) -> void:
	if not _assignment_indicators.is_empty() and (not _pointer_in_viewport \
			or not get_viewport().get_visible_rect().has_point(mouse_position) \
			or get_viewport().gui_get_hovered_control() != null):
		_set_drop_preview_target(null)
		return
	_set_drop_preview_target(_resolve_player_drop(mouse_position, outside_hand))

func _unhandled_input(event: InputEvent) -> void:
	if is_instance_valid(cardInHandUnderMouse) and cardInHandUnderMouse.hand_group_hidden:
		cardInHandUnderMouse = null
	if event is InputEventMouseButton and is_instance_valid(activeHand) and activeHand.overflow_window \
			and is_instance_valid(cardInHandUnderMouse) and getCardUnderMouse() != cardInHandUnderMouse:
		game_view.set_player_card_hover(cardInHandUnderMouse, false)
		cardInHandUnderMouse = null
	if is_instance_valid(_pressed_target) and _pressed_target is Card and (_pressed_target as Card).hand_group_hidden:
		_pressed_target = null
		_pressed_movable_card = null
	# Keyboard shortcuts, after GUI input has had a chance to handle them.
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_P and not event.shift_pressed and not event.ctrl_pressed \
				and not event.alt_pressed and not event.meta_pressed:
			var focused: Control = get_viewport().gui_get_focus_owner()
			if not (focused is LineEdit or focused is TextEdit):
				game_view.toggle_admin_console()
				get_viewport().set_input_as_handled()
				return
		match event.keycode:
			KEY_1: focus_battlefield.emit(0)
			KEY_2: focus_battlefield.emit(1)
			KEY_3: focus_battlefield.emit(2)
			KEY_4: focus_battlefield.emit(-1)

	if event is InputEventMouseButton and event.pressed and not dragged_card \
			and event.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
		var columns: int = -1 if event.button_index == MOUSE_BUTTON_WHEEL_UP else 1
		if _scroll_overflow_at(event.position, columns):
			if is_instance_valid(cardInHandUnderMouse):
				game_view.set_player_card_hover(cardInHandUnderMouse, false)
			cardInHandUnderMouse = null
			_pressed_target = null
			_pressed_movable_card = null
			mouseDownButtonPos = Vector2.INF
			get_viewport().set_input_as_handled()
			return

	""" LEFT MOUSE BUTTON"""
	if event is InputEventMouseButton && event.button_index == MOUSE_BUTTON_LEFT:
		""" CLICK """
		if event.pressed:
			var target: Node3D = null
			if not _lingering_card_at_screen_position(event.position):
				target = cardInHandUnderMouse if isMousePointerInHandZone() and is_instance_valid(cardInHandUnderMouse) else getObjectUnderMouse()
			_begin_press(target, event.position)
		else: 
			# Mouse released
			if is_instance_valid(dragged_card):
				# Check if card was dropped on a valid target
				var is_outside_hand: bool = event.position.y <= HAND_ZONE_CUTTOFF
				var drop_target: Node3D = _resolve_player_drop(event.position, is_outside_hand)
				_set_drop_preview_target(null)
				
				# End drag with target information
				var has_drop: bool = drop_target != null or is_outside_hand
				var opponent_formation: bool = not dragged_card.cardData.playerControlled
				var can_move: bool = game_view.finish_player_card_drag(dragged_card, opponent_formation or not has_drop)
				
				# Handle auto-casting
				if can_move and opponent_formation and drop_target is Card:
					var game: Game = game_view.get_parent() as Game
					if not game_view.reorder_draft_opponent(dragged_card.cardData, (drop_target as Card).cardData):
						game_view.show_floating_text(dragged_card.global_position, "Cannot reorder these creatures", Color.ORANGE, game)
				elif can_move and not opponent_formation and drop_target:
					# Card was dropped on a specific target
					tryMoveCard.emit(dragged_card.cardData, drop_target)
				elif can_move and not opponent_formation and is_outside_hand:
					# Card was dragged outside hand without a specific target.
					tryMoveCard.emit(dragged_card.cardData, null)
				
				# HighlightManager will be notified by CardAnimator signals
				dragged_card = null
			elif mouseDownButtonPos != Vector2.INF and event.position.distance_to(mouseDownButtonPos) < DRAG_THRESHOLD \
					and is_instance_valid(_pressed_target):
				var still_pickable: bool = true
				if _pressed_target is Card:
					var pressed_card: Card = _pressed_target as Card
					if not pressed_card.is_overflow_fully_visible():
						# Keep press ownership; only reject a release on a clipped
						# pixel, not one whose topmost physics object has changed.
						var origin: Vector3 = camera.project_ray_origin(event.position)
						var direction: Vector3 = camera.project_ray_normal(event.position)
						still_pickable = pressed_card.get_overflow_ray_hit(origin, direction) is Vector3
				elif _pressed_target is CombatSlotIndicator:
					var parent: Node = _pressed_target.get_parent()
					if parent is GridContainer3D and (parent as GridContainer3D).overflow_window:
						var indicator: CombatSlotIndicator = _pressed_target as CombatSlotIndicator
						var grid: GridContainer3D = parent as GridContainer3D
						var half_width: float = (0.55 + (indicator.slot_width - 1) * 0.6) / 2.0
						if not grid.is_overflow_point_visible(indicator.to_global(Vector3(-half_width, 0.0, 0.0))) \
								or not grid.is_overflow_point_visible(indicator.to_global(Vector3(half_width, 0.0, 0.0))):
							var hit: Variant = _intersect_overflow_plane(grid, indicator.position.y,
								camera.project_ray_origin(event.position), camera.project_ray_normal(event.position))
							still_pickable = hit is Vector3 and indicator.is_overflow_point_visible(hit)
							if still_pickable:
								var local_hit: Vector3 = indicator.to_local(hit)
								still_pickable = absf(local_hit.x) <= half_width and absf(local_hit.z) <= 0.445
				if still_pickable:
					leftClick.emit(_pressed_target)
			mouseDownButtonPos = Vector2.INF
			dragged_card = null
			_set_drop_preview_target(null)
			_pressed_target = null
			_pressed_movable_card = null
			
	""" RIGHT MOUSE BUTTON"""
	if event is InputEventMouseButton && event.button_index == MOUSE_BUTTON_RIGHT:
		if event.pressed:
			var target: Node3D = _lingering_card_at_screen_position(event.position)
			
			if not target:
				# First check if there's a card under mouse in hand
				if cardInHandUnderMouse:
					target = cardInHandUnderMouse
				else:
					# Check for CardContainer first (graveyard, deck, etc.)
					var container = getObjectUnderMouse(CardContainer)
					if container:
						target = container
					else:
						# Then check for cards in play (combat zones)
						target = getCardUnderMouse()
			
			rightClick.emit(target)
	if event is InputEventMouseMotion:
		_try_start_drag(event.position)
		if is_instance_valid(dragged_card):
			# Update drag position directly on the card
			var is_outside_hand: bool = event.position.y <= HAND_ZONE_CUTTOFF
			var target_pos = getMousePosition3D()
			
			# Skip update if position is invalid
			if target_pos != Vector3.ZERO:
				if not game_view.update_player_card_drag(dragged_card, target_pos, is_outside_hand):
					dragged_card = null
					mouseDownButtonPos = Vector2.INF
			if is_instance_valid(dragged_card):
				_update_drop_preview(event.position, is_outside_hand)
			else:
				_set_drop_preview_target(null)
			# HighlightManager will be notified by CardAnimator signals
		
		# Only handle hover effects when NOT dragging
		elif event.position.y > HAND_ZONE_CUTTOFF:
			var hover_range = 70
			var _lift_amount = 1
			var closest_dist = hover_range + 1  # start bigger than range
			var cards = activeHand.get_children() if activeHand else []
			var mouse_pos: Vector2 = event.position
			var closest_card: Card
			if activeHand and activeHand.overflow_window:
				var picked: Card = getObjectAtScreenPosition(mouse_pos, Card) as Card
				if picked and picked.get_parent() == activeHand and game_view.can_hover_player_card(picked):
					closest_card = picked
			else:
				for card: Card in cards:
					if card.hand_group_hidden:
						continue
					var card_screen_pos = camera.unproject_position(card.global_transform.origin)
					var dist = mouse_pos.distance_to(card_screen_pos)
					if dist < hover_range && dist < closest_dist and game_view.can_hover_player_card(card):
						closest_dist = dist
						closest_card = card
			
			# Handle changes in hover state
			if closest_card != cardInHandUnderMouse:
				# Clear previous hover if exists
				if cardInHandUnderMouse:
					game_view.set_player_card_hover(cardInHandUnderMouse, false)
				
				# Set new hover card
				cardInHandUnderMouse = closest_card
				
				# Apply lift effect to new hover card
				if cardInHandUnderMouse:
					game_view.set_player_card_hover(cardInHandUnderMouse, true)
		else:
			# Mouse left hand zone - clear any hover with immediate priority
			if cardInHandUnderMouse:
				game_view.set_player_card_hover(cardInHandUnderMouse, false)
				cardInHandUnderMouse = null		# Update highlights based on current mouse position
		updateHighlights()
			
func getCardUnderMouse() -> Card:
	"""Get any card under mouse cursor, whether in hand or in play"""
	# Use the existing getObjectUnderMouse function to find a Card
	return getObjectUnderMouse(Card) as Card

func _lingering_card_at_screen_position(screen_position: Vector2) -> Card:
	var origin: Vector3 = camera.project_ray_origin(screen_position)
	var direction: Vector3 = camera.project_ray_normal(screen_position)
	var query: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(
			origin, origin + direction * 1000.0, 1 | CombatZone.LINGERING_PICK_LAYER)
	query.collide_with_areas = true
	var hit: Dictionary = camera.get_world_3d().direct_space_state.intersect_ray(query)
	var card: Card = hit.get("collider") as Card
	if is_instance_valid(card) and card.has_meta("lingering_display") and card.is_visible_in_tree():
		return card
	return null

func _scroll_overflow_at(screen_position: Vector2, columns: int) -> bool:
	if not is_instance_valid(camera):
		return false
	var origin: Vector3 = camera.project_ray_origin(screen_position)
	var direction: Vector3 = camera.project_ray_normal(screen_position)
	if is_instance_valid(activeHand) and activeHand.overflow_window and activeHand.is_visible_in_tree():
		var hand_point: Variant = _intersect_overflow_plane(activeHand, 0.0, origin, direction)
		if hand_point is Vector3:
			var local_point: Vector3 = activeHand.to_local(hand_point)
			if absf(local_point.z) <= 0.55 and activeHand.is_overflow_point_visible(hand_point):
				if activeHand.scroll_overflow(columns):
					return true
				return false
	# Pre-combat previews may be drawn over the combat row rather than their
	# camp anchor. A card under the pointer identifies the intended window.
	var picked: Node3D = getObjectUnderMouse()
	if picked is Card:
		var picked_grid: GridContainer3D = GridContainer3D.grid_for_card(picked as Card)
		if picked_grid and picked_grid.overflow_window:
			return game_view.scroll_grid_overflow(picked_grid, columns, picked_grid.get_card_overflow_window(picked as Card))
	for zone: CombatZone in game_view.combat_zones:
		for grid: GridContainer3D in [zone.ally_side, zone.opponent_side, zone.ally_camp, zone.opponent_camp]:
			if not grid.overflow_window or not grid.is_visible_in_tree() or (grid.overflow_reference and not grid.overflow_fallback_window):
				continue
			var point: Variant = _intersect_overflow_plane(grid, 0.1, origin, direction)
			if point is Vector3:
				var local_point: Vector3 = grid.to_local(point)
				var bounds: Vector2 = grid.get_overflow_bounds()
				if absf(local_point.z) <= 0.45 and local_point.x >= bounds.x and local_point.x <= bounds.y:
					return game_view.scroll_grid_overflow(grid, columns, grid.overflow_fallback_window)
	return false

func _intersect_overflow_plane(container: Node3D, local_y: float, origin: Vector3, direction: Vector3) -> Variant:
	var normal: Vector3 = (container.global_basis.inverse().transposed() * Vector3.UP).normalized()
	var plane := Plane(normal, container.to_global(Vector3(0.0, local_y, 0.0)).dot(normal))
	return plane.intersects_ray(origin, direction)

func getMousePositionHand() -> Vector3:
	var mouse_position = get_viewport().get_mouse_position()
	
	# Add offset to the right when dragging a card so the card doesn't obscure the target
	if dragged_card:
		mouse_position.x += DRAG_OFFSET_X  # Offset to the right
	
	var ray_origin = camera.project_ray_origin(mouse_position)
	var ray_direction = camera.project_ray_normal(mouse_position)
	var ray_end = ray_origin + ray_direction * 10000.0  # long ray

	var space_state = camera.get_world_3d().direct_space_state
	var query = PhysicsRayQueryParameters3D.create(ray_origin, ray_end)
	query.collide_with_areas = false
	query.collide_with_bodies = true
	query.collision_mask = 1 << 7  

	var result = space_state.intersect_ray(query)

	if result and result.collider.name == "mouseInterceptPlane":
		return result.position
	else:
		return Vector3.ZERO  # or null, or handle as needed

func getMousePosition3D() -> Vector3:
	"""Get 3D mouse position for dragging, works anywhere in 3D space"""
	var mouse_position = get_viewport().get_mouse_position()
	
	# Add offset to the right when dragging a card so the card doesn't obscure the target
	if dragged_card:
		mouse_position.x += DRAG_OFFSET_X
	
	var ray_origin = camera.project_ray_origin(mouse_position)
	var ray_direction = camera.project_ray_normal(mouse_position)
	
	# First try to hit the mouseInterceptPlane (for hand zone compatibility)
	var space_state = camera.get_world_3d().direct_space_state
	var query = PhysicsRayQueryParameters3D.create(ray_origin, ray_origin + ray_direction * 10000.0)
	query.collide_with_areas = false
	query.collide_with_bodies = true
	query.collision_mask = 1 << 7
	
	var result = space_state.intersect_ray(query)
	if result and result.collider.name == "mouseInterceptPlane":
		return result.position
	
	# Fallback: Project to Z=1.0 plane for areas outside the intercept plane
	if abs(ray_direction.z) > 0.001:  # Avoid division by zero
		var target_z = 1.0
		var t = (target_z - ray_origin.z) / ray_direction.z
		var intersection = ray_origin + ray_direction * t
		return intersection
	
	return Vector3.ZERO  # Should rarely happen

func getObjectUnderMouse(target_class = Node3D) -> Node3D:
	return getObjectAtScreenPosition(get_viewport().get_mouse_position(), target_class)

func getObjectAtScreenPosition(mouse_position: Vector2, target_class = Node3D) -> Node3D:
	return _getObjectAtScreenPosition(mouse_position, [target_class])

func _getObjectAtScreenPosition(mouse_position: Vector2, target_classes: Array) -> Node3D:
	var ray_origin = camera.project_ray_origin(mouse_position)
	var ray_direction = camera.project_ray_normal(mouse_position)
	var ray_end = ray_origin + ray_direction * 1000.0  # long ray

	var space_state = camera.get_world_3d().direct_space_state
	var query = PhysicsRayQueryParameters3D.create(ray_origin, ray_end)
	query.collide_with_areas = true
	query.collide_with_bodies = true
	query.set_collision_mask(1)  # Use 1 instead of pow(2, 1 - 1)

	
	var result = space_state.intersect_ray(query)
	var excludes: Array[RID] = []
	while result:
		var collider: CollisionObject3D = result.collider as CollisionObject3D
		if not is_instance_valid(collider):
			break
		var ancestor: Node = collider
		var clipped_card: bool = false
		while ancestor:
			if ancestor == dragged_card:
				clipped_card = true
				break
			if ancestor is Card and (ancestor as Card).get_layout_container() \
					and (ancestor as Card).get_layout_container().get("overflow_window"):
				if not (ancestor as Card).get_overflow_ray_hit(ray_origin, ray_direction) is Vector3:
					clipped_card = true
					break
			elif (ancestor is Card or ancestor is CombatSlotIndicator) \
					and not ancestor.call("is_overflow_point_visible", result.position):
				clipped_card = true
				break
			ancestor = ancestor.get_parent()
		# Check if the collider or any of its ancestors match the target class
		var current_node: Node = collider
		while current_node and not clipped_card:
			for candidate_class: Variant in target_classes:
				if is_instance_of(current_node, candidate_class):
					return current_node as Node3D
			current_node = current_node.get_parent()
		
		# If not found, exclude this collider and continue searching
		excludes.push_back(collider.get_rid())
		query.exclude = excludes
		result = space_state.intersect_ray(query)
	
	return null

func getDropTargetAtScreenPosition(mouse_position: Vector2) -> Node3D:
	return _resolve_player_drop(mouse_position, mouse_position.y <= HAND_ZONE_CUTTOFF)
		
func isMousePointerInHandZone() -> bool:
	return get_viewport().get_mouse_position().y > HAND_ZONE_CUTTOFF
