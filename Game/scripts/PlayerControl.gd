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

func _ready():
	pass  # CardPopupManager is now referenced via @onready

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

func cancel_player_drag() -> void:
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
	_pressed_movable_card = null

func _unhandled_input(event):
	# Battlefield focus shortcuts
	if event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_1: focus_battlefield.emit(0)
			KEY_2: focus_battlefield.emit(1)
			KEY_3: focus_battlefield.emit(2)
			KEY_4: focus_battlefield.emit(-1)

	""" LEFT MOUSE BUTTON"""
	if event is InputEventMouseButton && event.button_index == MOUSE_BUTTON_LEFT:
		""" CLICK """
		if event.pressed:
			var target: Node3D = cardInHandUnderMouse if isMousePointerInHandZone() and is_instance_valid(cardInHandUnderMouse) else getObjectUnderMouse()
			_begin_press(target, event.position)
		else: 
			# Mouse released
			if is_instance_valid(dragged_card):
				# Check if card was dropped on a valid target
				var is_outside_hand = !isMousePointerInHandZone()
				var drop_target = null
				if is_outside_hand:
					drop_target = getObjectUnderMouse(Node3D) 
				
				# End drag with target information
				var has_drop: bool = drop_target != null or is_outside_hand
				var can_move: bool = game_view.finish_player_card_drag(dragged_card, not has_drop)
				
				# Handle auto-casting
				if can_move and drop_target:
					# Card was dropped on a specific target
					tryMoveCard.emit(dragged_card.cardData, drop_target)
				elif can_move and is_outside_hand:
					# Card was dragged outside hand without a specific target.
					tryMoveCard.emit(dragged_card.cardData, null)
				
				# HighlightManager will be notified by CardAnimator signals
				dragged_card = null
			elif mouseDownButtonPos != Vector2.INF and event.position.distance_to(mouseDownButtonPos) < DRAG_THRESHOLD \
					and is_instance_valid(_pressed_target):
				leftClick.emit(_pressed_target)
			mouseDownButtonPos = Vector2.INF
			dragged_card = null
			_pressed_target = null
			_pressed_movable_card = null
			
	""" RIGHT MOUSE BUTTON"""
	if event is InputEventMouseButton && event.button_index == MOUSE_BUTTON_RIGHT:
		if event.pressed:
			var target: Node3D = null
			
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
			var is_outside_hand = !isMousePointerInHandZone()
			var target_pos = getMousePosition3D()
			
			# Skip update if position is invalid
			if target_pos != Vector3.ZERO:
				if not game_view.update_player_card_drag(dragged_card, target_pos, is_outside_hand):
					dragged_card = null
					mouseDownButtonPos = Vector2.INF
			# HighlightManager will be notified by CardAnimator signals
		
		# Only handle hover effects when NOT dragging
		elif isMousePointerInHandZone():
			var hover_range = 70
			var _lift_amount = 1
			var closest_dist = hover_range + 1  # start bigger than range
			var cards = activeHand.get_children() if activeHand else []
			var mouse_pos = get_viewport().get_mouse_position()
			var closest_card: Card
			for card: Card in cards:
				var card_screen_pos = camera.unproject_position(card.global_transform.origin)
				var dist = mouse_pos.distance_to(card_screen_pos)
				if dist < hover_range && dist < closest_dist and game_view.can_start_player_card_movement(card):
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
	var mouse_position = get_viewport().get_mouse_position()
	
	var ray_origin = camera.project_ray_origin(mouse_position)
	var ray_direction = camera.project_ray_normal(mouse_position)
	var ray_end = ray_origin + ray_direction * 1000.0  # long ray

	var space_state = camera.get_world_3d().direct_space_state
	var query = PhysicsRayQueryParameters3D.create(ray_origin, ray_end)
	query.collide_with_areas = true
	query.collide_with_bodies = true
	query.set_collision_mask(1)  # Use 1 instead of pow(2, 1 - 1)

	
	var result = space_state.intersect_ray(query)
	var excludes = []
	while result:
		var collider = result.collider
		print(result.collider.name)
		# Check if the collider or any of its ancestors match the target class
		var current_node = collider
		while current_node:
			if is_instance_of(current_node, target_class):
				return current_node
			current_node = current_node.get_parent()
		
		# If not found, exclude this collider and continue searching
		excludes.push_back(collider)
		query.exclude = excludes
		result = space_state.intersect_ray(query)
	
	return null
		
func isMousePointerInHandZone() -> bool:
	return get_viewport().get_mouse_position().y > HAND_ZONE_CUTTOFF
