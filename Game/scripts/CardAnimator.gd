extends Node
class_name CardAnimator

var card: Card
var current_tween: Tween
var current_animation: Playback
var size_tween: Tween
var _flip_tween: Tween
var current_state: AnimationState = AnimationState.IDLE
var current_animation_priority: int = -1
var _current_animation_name: String = ""
var _layout_representation_target: Vector3 = Vector3.ZERO
var _container_scale_animation: Playback
var _container_original_scale: Vector3 = Vector3.ONE
var _container_original_visible: bool = true

var is_outside_hand_zone: bool = false
var target_drag_location: Vector3 = Vector3.ZERO
var drag_lerp_speed: float = 50

signal drag_started(card: Card)
signal drag_position_changed(card: Card, is_outside_hand: bool)
signal drag_ended(card: Card)
signal gameplay_started(animation: Playback)

enum AnimationState { IDLE, ANIMATING, PLAYER_CONTROLLED }
enum Priority { REST, HOVER, LAYOUT, GAMEPLAY }

class Playback extends RefCounted:
	enum Status { RUNNING, COMPLETED, CANCELLED, REJECTED }
	signal settled
	var status: Status = Status.RUNNING
	var tween: Tween

	func finish(result: Status) -> void:
		if status != Status.RUNNING:
			return
		status = result
		settled.emit()

	func wait() -> bool:
		if status == Status.RUNNING:
			await settled
		return status == Status.COMPLETED

static var ANIMATION_SPEED: float = 1.0

func _ready():
	card = get_parent() as Card
	name = "CardAnimator"
	set_process(false)

func _start_animation(priority: Priority, animation_name: String) -> Playback:
	var animation := Playback.new()
	if (current_state == AnimationState.PLAYER_CONTROLLED and priority < Priority.GAMEPLAY) or (
		current_animation and current_animation.status == Playback.Status.RUNNING and priority < current_animation_priority
		and not (priority == Priority.REST and current_animation_priority == Priority.HOVER)
	):
		animation.finish(Playback.Status.REJECTED)
		return animation
	if current_state == AnimationState.PLAYER_CONTROLLED:
		end_drag(false)
	var previous: Playback = current_animation
	if previous:
		_stop_animation(previous)
	var tween: Tween = create_tween()
	tween.set_speed_scale(ANIMATION_SPEED)
	animation.tween = tween
	current_animation = animation
	current_tween = tween
	current_animation_priority = priority
	_current_animation_name = animation_name
	current_state = AnimationState.IDLE if priority == Priority.REST else AnimationState.ANIMATING
	tween.finished.connect(_complete_animation.bind(animation))
	# Resume cancelled waiters only after the replacement is registered and configured.
	if previous:
		previous.call_deferred("finish", Playback.Status.CANCELLED)
	if priority == Priority.GAMEPLAY:
		gameplay_started.emit(animation)
	return animation

func _stop_animation(animation: Playback) -> void:
	if animation.tween and animation.tween.is_valid():
		animation.tween.kill()
	_restore_container_scale(animation)
	if _flip_tween and _flip_tween.is_valid():
		_flip_tween.kill()
		if is_instance_valid(card) and is_instance_valid(card.card_representation):
			card.card_representation.rotation_degrees.z = 0

func _complete_animation(animation: Playback) -> void:
	_restore_container_scale(animation)
	if current_animation == animation:
		current_animation = null
		current_tween = null
		current_animation_priority = -1
		_current_animation_name = ""
		current_state = AnimationState.IDLE
	animation.finish(Playback.Status.COMPLETED)

func _restore_container_scale(animation: Playback) -> void:
	if _container_scale_animation != animation:
		return
	if is_instance_valid(card) and is_instance_valid(card.card_representation):
		card.card_representation.scale = _container_original_scale
		card.card_representation.visible = _container_original_visible
	_container_scale_animation = null

func cancel_animation() -> void:
	var animation: Playback = current_animation
	if not animation:
		return
	_stop_animation(animation)
	current_animation = null
	current_tween = null
	current_animation_priority = -1
	_current_animation_name = ""
	current_state = AnimationState.IDLE
	animation.finish(Playback.Status.CANCELLED)

func _exit_tree() -> void:
	_cancel_if_detached.call_deferred()

func _cancel_if_detached() -> void:
	# Reparenting temporarily exits the tree but must not cancel the movement being configured.
	if not is_inside_tree():
		cancel_animation()

func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE:
		cancel_animation()

func _process(delta):
	if current_state == AnimationState.PLAYER_CONTROLLED and target_drag_location != Vector3.ZERO:
		var current_pos = card.card_representation.global_position
		card.card_representation.global_position = current_pos.lerp(target_drag_location, 1.0 - exp(-drag_lerp_speed * delta))

# Shared helper used by move_to_position and cast_position
func _move_to_position(animation: Playback, target_pos: Vector3, duration: float) -> Playback:
	var tween: Tween = animation.tween
	card.setPositionWithoutMovingRepresentation(target_pos, false)
	card.rotation_degrees = Vector3(0, 0, 0)
	card.card_representation.rotation_degrees = Vector3(0, 0, 0)
	tween.set_ease(Tween.EASE_IN_OUT)
	tween.set_trans(Tween.TRANS_CUBIC)
	tween.tween_property(card.card_representation, "position", Vector3(0, 0, 0), duration)
	return animation

const CONTAINER_STAGE_DURATION: float = 0.4
const CONTAINER_LIFT: Vector3 = Vector3(0, 0.3, 0)
# A singular Node3D basis cannot be used by clipping or physics. Hide the
# visual at zero and keep its transform invertible even during a stagger.
const CONTAINER_MIN_SCALE: float = 0.001

static func set_container_visual_scale(fraction: float, visual: Node3D,
		original_scale: Vector3, original_visible: bool) -> void:
	if not is_instance_valid(visual):
		return
	visual.scale = original_scale * maxf(CONTAINER_MIN_SCALE, fraction)
	visual.visible = original_visible and fraction > 0.0

func _container_timeline(animation: Playback, target: Vector3, emerge: bool, enter: bool,
		delay: float = 0.0, travel_callback: Callable = Callable()) -> void:
	var tween: Tween = animation.tween
	var representation: Node3D = card.card_representation
	_container_scale_animation = animation
	_container_original_scale = representation.scale
	_container_original_visible = representation.visible
	var original_scale: Vector3 = _container_original_scale
	var original_visible: bool = _container_original_visible
	var scale_visual: Callable = set_container_visual_scale.bind(representation, original_scale, original_visible)
	var start: Vector3 = representation.global_position
	if emerge:
		set_container_visual_scale(0.0, representation, original_scale, original_visible)
	if delay > 0.0:
		tween.tween_interval(delay)
	tween.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	if emerge:
		tween.tween_property(representation, "global_position", start + CONTAINER_LIFT, CONTAINER_STAGE_DURATION)
		tween.parallel().tween_method(scale_visual, 0.0, 1.0, CONTAINER_STAGE_DURATION)
		tween.tween_interval(CONTAINER_STAGE_DURATION)
	if travel_callback.is_valid():
		tween.tween_callback(travel_callback)
	var travel_target: Vector3 = target + CONTAINER_LIFT if enter else target
	tween.tween_property(representation, "global_position", travel_target, CONTAINER_STAGE_DURATION)
	if enter:
		tween.tween_property(representation, "global_position", target, CONTAINER_STAGE_DURATION)
		tween.parallel().tween_method(scale_visual, 1.0, 0.0, CONTAINER_STAGE_DURATION)

func move_to_position(target_pos: Vector3, duration: float = 0.2, delay: float = 0.0,
		emerge: bool = false, enter: bool = false) -> Playback:
	var animation: Playback = _start_animation(Priority.GAMEPLAY, "move_to_position")
	if animation.tween:
		if emerge or enter:
			card.setPositionWithoutMovingRepresentation(target_pos, false)
			card.rotation_degrees = Vector3.ZERO
			card.card_representation.rotation_degrees = Vector3.ZERO
			_container_timeline(animation, card.to_global(Vector3.ZERO), emerge, enter, delay)
			return animation
		if delay > 0.0:
			animation.tween.tween_interval(delay)
		return _move_to_position(animation, target_pos, duration)
	return animation

func cast_position(target_position: Vector3, should_turn_over: bool = false, emerge: bool = false) -> Playback:
	var animation: Playback = _start_animation(Priority.GAMEPLAY, "cast_position")
	if animation.tween:
		make_big()
		if emerge:
			card.setPositionWithoutMovingRepresentation(target_position, false)
			var flip: Callable = _perform_flip_animation if should_turn_over else Callable()
			_container_timeline(animation, card.to_global(Vector3.ZERO), true, false, 0.0, flip)
		else:
			_move_to_position(animation, target_position, 0.6)
		if should_turn_over and not emerge:
			_perform_flip_animation()
	return animation

## A detached display card has no layout slot to preserve while travelling.
func present_cast_position(target_position: Vector3) -> Playback:
	var animation: Playback = _start_animation(Priority.GAMEPLAY, "present_cast_position")
	if animation.tween:
		animation.tween.set_ease(Tween.EASE_IN_OUT)
		animation.tween.set_trans(Tween.TRANS_CUBIC)
		animation.tween.tween_property(card, "position", target_position, 0.6)
	return animation

func hold_presentation() -> Playback:
	var animation: Playback = _start_animation(Priority.GAMEPLAY, "hold_presentation")
	if animation.tween:
		animation.tween.tween_interval(0.6)
	return animation

func fade_out(duration: float = 1.0) -> Tween:
	var material: ShaderMaterial = card.card_representation.get_surface_override_material(0) as ShaderMaterial
	var tween: Tween = create_tween()
	tween.tween_method(func(opacity: float) -> void:
		material.set_shader_parameter("opacity", opacity), 1.0, 0.0, duration)
	return tween

func slide_to_position(target_pos: Vector3, duration: float = 0.3) -> Playback:
	var representation_target: Vector3 = _layout_representation_target \
		if current_animation_priority == Priority.LAYOUT else card.card_representation.position
	# A cosmetic return already has a zero destination. Preserve that destination
	# when layout interrupts it, rather than freezing its transient offset.
	if current_animation_priority == Priority.REST:
		representation_target = Vector3.ZERO
	var animation: Playback = _start_animation(Priority.LAYOUT, "slide_to_position")
	if animation.tween:
		_layout_representation_target = representation_target
		card.setPositionWithoutMovingRepresentation(target_pos)
		var tween: Tween = animation.tween
		tween.set_ease(Tween.EASE_OUT)
		tween.set_trans(Tween.TRANS_CUBIC)
		tween.tween_property(card.card_representation, "position", representation_target, duration)
	return animation

func go_to_rest(duration: float = 0.15) -> Playback:
	return _return_to_slot(duration, Priority.REST, "go_to_rest")

func settle_to_slot(duration: float = 0.15, emerge: bool = false) -> Playback:
	if not emerge:
		return _return_to_slot(duration, Priority.GAMEPLAY, "settle_to_slot")
	var animation: Playback = _start_animation(Priority.GAMEPLAY, "settle_to_slot")
	if animation.tween:
		make_small()
		_container_timeline(animation, card.to_global(Vector3.ZERO), true, false)
	return animation

func _return_to_slot(duration: float, priority: Priority, animation_name: String) -> Playback:
	var animation: Playback = _start_animation(priority, animation_name)
	if animation.tween:
		var tween: Tween = animation.tween
		tween.set_ease(Tween.EASE_OUT)
		tween.set_trans(Tween.TRANS_CUBIC)
		tween.tween_property(card.card_representation, "position", Vector3.ZERO, duration)
		make_small()
	return animation

func animate_combat_strike(target_card: Card, callback: Callable = Callable()) -> Playback:
	return animate_combat_strike_to(card.global_position.lerp(target_card.global_position, 0.5), callback)

func animate_combat_strike_to(strike_position: Vector3, callback: Callable = Callable()) -> Playback:
	var animation: Playback = _start_animation(Priority.GAMEPLAY, "animate_combat_strike")
	if not animation.tween:
		return animation
	var tween: Tween = animation.tween
	if callback:
		tween.finished.connect(callback)
	var original_position: Vector3 = card.card_representation.global_position
	tween.set_ease(Tween.EASE_OUT)
	tween.set_trans(Tween.TRANS_CUBIC)
	tween.tween_property(card.card_representation, "global_position", strike_position, 0.3)
	tween.tween_interval(0.1)
	tween.set_ease(Tween.EASE_IN)
	tween.set_trans(Tween.TRANS_QUART)
	tween.tween_property(card.card_representation, "global_position", original_position, 0.2)
	return animation

func lift_and_scale() -> Playback:
	var animation: Playback = _start_animation(Priority.HOVER, "lift_and_scale")
	if animation.tween:
		var tween: Tween = animation.tween
		var target_pos = card.card_representation.position
		target_pos.z = -0.3
		target_pos.y = 0.1
		var camera: Camera3D = get_viewport().get_camera_3d()
		if not camera:
			push_error("CardAnimator: hover lift requires an active camera")
			cancel_animation()
			return animation
		var world_target: Vector3 = card.to_global(target_pos)
		var screen_target: Vector2 = camera.unproject_position(world_target) - Vector2(0, 100)
		var depth: float = -camera.to_local(world_target).z
		world_target = camera.project_position(screen_target, depth)
		if card.get_layout_container() is CardHand:
			var bounds := Rect2(camera.unproject_position(world_target), Vector2.ZERO)
			for x: float in [-CARD_MESH_SIZE_BIG.x / 2.0 - 0.08, CARD_MESH_SIZE_BIG.x / 2.0]:
				for z: float in [-CARD_MESH_SIZE_BIG.y / 2.0 - 0.12, CARD_MESH_SIZE_BIG.y / 2.0]:
					bounds = bounds.expand(camera.unproject_position(world_target + card.card_representation.global_basis * Vector3(x, 0, z)))
			var screen: Rect2 = get_viewport().get_visible_rect().grow(-12.0)
			var hand_top: float = camera.unproject_position(card.to_global(Vector3(0, 0, -CARD_MESH_SIZE_SMALL.y / 2.0))).y
			screen.end.y = minf(screen.end.y, hand_top - 12.0)
			var correction := Vector2(
				maxf(screen.position.x - bounds.position.x, 0) - maxf(bounds.end.x - screen.end.x, 0),
				maxf(screen.position.y - bounds.position.y, 0) - maxf(bounds.end.y - screen.end.y, 0))
			world_target = camera.project_position(screen_target + correction + Vector2(0, 150), depth)
		target_pos = card.to_local(world_target)
		tween.tween_property(card.card_representation, "position", target_pos, 0.1)
		if card.is_small:
			make_big()
	return animation

func draw_card(from_position: Vector3, _draw_position: Vector3, final_position: Vector3, delay: float = 0.0, flip_card: bool = false, _extra_duration: float = 0.0) -> Playback:
	var animation: Playback = _start_animation(Priority.GAMEPLAY, "draw_card")
	if not animation.tween:
		return animation
	card.card_representation.global_position = from_position
	make_big()
	var start_travel: Callable = func() -> void:
		if flip_card:
			_perform_flip_animation()
		make_small()
	_container_timeline(animation, final_position, true, false, delay, start_travel)
	return animation

func _perform_flip_animation():
	var flip_tween: Tween = create_tween()
	_flip_tween = flip_tween
	flip_tween.set_speed_scale(ANIMATION_SPEED)
	flip_tween.set_ease(Tween.EASE_OUT_IN)
	flip_tween.tween_property(card.card_representation, "rotation_degrees:z", -90, 0.2)
	flip_tween.tween_callback(func(): card.setFlip(true))
	flip_tween.tween_callback(func(): card.card_representation.rotation_degrees.z = 90)
	flip_tween.tween_property(card.card_representation, "rotation_degrees:z", 0, 0.2)

# --- Size ---

# Card visual dimensions — card.scale is never changed; sizes are baked in world space.
# To swap states, update the BIG constants (SMALL is always the baseline).
const CARD_MESH_SIZE_SMALL        := Vector2(0.55, 0.55)
const CARD_MESH_SIZE_BIG          := Vector2(0.825, 1.335)  # 0.55*1.5, 0.89*1.5
const CARD_COLLISION_SIZE_SMALL   := Vector3(0.54, 0.01, 0.6)  # Matches BoxShape3D_card in Card.tscn
const CARD_COLLISION_SIZE_BIG     := Vector3(0.54, 0.01, 0.915)
const CARD_HIGHLIGHT_SCALE_SMALL  := Vector3(1.05, 1, 0.65)
const CARD_HIGHLIGHT_SCALE_BIG    := Vector3(1.03, 1, 1.02)
const makeSmallTime = 0.15
const makeBigTime = 0.1

func _setup_size_tween() -> Tween:
	if size_tween and size_tween.is_valid():
		size_tween.kill()
	size_tween = create_tween()
	size_tween.set_speed_scale(ANIMATION_SPEED)
	size_tween.set_parallel()
	return size_tween

func make_small() -> Tween:
	if card.is_small:
		return null
	card.is_small = true
	card.updateDisplay()
	card.highlight_mesh.scale = CARD_HIGHLIGHT_SCALE_SMALL
	var t = _setup_size_tween()
	t.tween_property(card.card_representation.mesh, "size", CARD_MESH_SIZE_SMALL, makeSmallTime)
	t.tween_callback(func(): card.set_collision_shape_size(CARD_COLLISION_SIZE_SMALL))
	return t

func make_big() -> Tween:
	if not card.is_small:
		return null
	card.is_small = false
	card.updateDisplay()
	var t = _setup_size_tween()
	t.tween_property(card.card_representation.mesh, "size", CARD_MESH_SIZE_BIG, makeBigTime)
	t.finished.connect(func():
		card.set_collision_shape_size(CARD_COLLISION_SIZE_BIG)
		card.highlight_mesh.scale = CARD_HIGHLIGHT_SCALE_BIG
	)
	return t

# --- State / drag ---

func is_available_for_interaction() -> bool:
	return current_state != AnimationState.PLAYER_CONTROLLED and current_animation_priority <= Priority.HOVER

func is_being_dragged() -> bool:
	return current_state == AnimationState.PLAYER_CONTROLLED

func is_detached_overflow_presentation() -> bool:
	return is_being_dragged() or (current_animation_priority >= Priority.GAMEPLAY \
		and _current_animation_name in ["draw_card", "move_to_position", "cast_position", "settle_to_slot"])

func start_drag():
	if is_available_for_interaction():
		cancel_animation()
		make_small()
		is_outside_hand_zone = false
		current_state = AnimationState.PLAYER_CONTROLLED
		set_process(true)
		drag_started.emit(card)

func end_drag(restore_position: bool = true) -> void:
	target_drag_location = Vector3.ZERO
	set_process(false)
	current_state = AnimationState.IDLE
	if restore_position:
		go_to_rest()
	drag_ended.emit(card)

func update_drag_position(target_pos: Vector3, is_outside_hand: bool = false):
	if current_state != AnimationState.PLAYER_CONTROLLED:
		return
	target_drag_location = target_pos
	if is_outside_hand_zone != is_outside_hand:
		is_outside_hand_zone = is_outside_hand
		drag_position_changed.emit(card, is_outside_hand_zone)
