extends Node
class_name CardAnimator

var card: Card
var current_tween: Tween
var current_animation: Playback
var size_tween: Tween
var _flip_tween: Tween
var _scene_tree: SceneTree
# A FIFO is necessary: accepted non-REST requests may not be discarded, and
# configuring a successor changes the predecessor's coordinate space.
var _animation_queue: Array[Playback] = []
var _active_animation: Playback
var _animation_worker: AnimationWorker
var _drag_worker: AnimationWorker
# Independent lanes preserve simultaneous size, flip and fade presentation.
var _size_lane: AuxiliaryLane = AuxiliaryLane.new()
var _flip_lane: AuxiliaryLane = AuxiliaryLane.new()
var _fade_lane: AuxiliaryLane = AuxiliaryLane.new()
var _size_target_small: bool = true
var _destroying: bool = false
var _animation_failed: bool = false
var current_state: AnimationState = AnimationState.IDLE
var current_animation_priority: int = -1
var _current_animation_name: String = ""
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
	signal activity
	var status: Status = Status.RUNNING
	var tween: Tween
	var priority: int = -1
	var configured: bool = false
	var interruption_requested: bool = false
	var timeline_finished: bool = false
	var configure: Callable
	var callback: Callable
	var abandoned: bool = false
	var _published: bool = false
	var _worker: RefCounted

	func mark_finished(result: Status) -> void:
		if status == Status.RUNNING:
			status = result

	func publish_settlement() -> void:
		if _published or status == Status.RUNNING:
			return
		_published = true
		_worker = null
		settled.emit()

	func finish(result: Status, deferred: bool = false) -> void:
		mark_finished(result)
		if deferred:
			call_deferred("publish_settlement")
		else:
			publish_settlement()

	func interrupt() -> void:
		interruption_requested = true
		call_deferred("wake")

	func timeline_completed() -> void:
		timeline_finished = true
		call_deferred("wake")

	func wake() -> void:
		activity.emit()

	func wait() -> bool:
		if not _published:
			await settled
		return status == Status.COMPLETED

	## Primary playbacks have no tween until predecessor completion.
	func wait_until_configured() -> bool:
		while not configured and status == Status.RUNNING:
			await activity
		return configured and not abandoned

class AuxiliaryLane extends RefCounted:
	var pending: Array[Playback] = []
	var active: Playback
	var worker: AnimationWorker

class TweenFinisher extends RefCounted:
	var tween: Tween
	var completion: Playback
	var finished: bool = false

	func observed_finished() -> void:
		finished = true

	func step() -> void:
		if finished:
			completion.finish(Playback.Status.COMPLETED, true)
			return
		if not tween or not tween.is_valid():
			if tween and tween.finished.is_connected(observed_finished):
				tween.finished.disconnect(observed_finished)
			completion.finish(Playback.Status.REJECTED, true)
			return
		tween.set_speed_scale(1.0)
		# Never called from a Tween callback or finished listener.
		# custom_step's return value is NOT a completion indicator.
		tween.custom_step(9999.0)
		if tween.finished.is_connected(observed_finished):
			tween.finished.disconnect(observed_finished)
		if not finished:
			tween.pause()
			push_error("CardAnimator: fast-forward did not emit finished (loop, excessive duration, or destroyed target)")
		completion.finish(Playback.Status.COMPLETED if finished else Playback.Status.REJECTED, true)

## Coroutines belong to RefCounted workers, not to the card being freed.
## Every continuation checks its weak owner before touching scene nodes.
class AnimationWorker extends RefCounted:
	func timeline(animation: Playback) -> bool:
		if animation.abandoned:
			return false
		while not animation.timeline_finished and not animation.interruption_requested and not animation.abandoned:
			await animation.activity
		if animation.abandoned:
			return false
		if animation.timeline_finished:
			return true
		if animation.priority == Priority.REST:
			animation.tween.kill()
			if animation.tween.finished.is_connected(animation.timeline_completed):
				animation.tween.finished.disconnect(animation.timeline_completed)
			animation.mark_finished(Playback.Status.CANCELLED)
			return false
		var completion: Playback = CardAnimator.fast_forward_tween(animation.tween)
		return await completion.wait()

	func drain(lane: AuxiliaryLane) -> bool:
		var completed: bool = true
		while lane.active or not lane.pending.is_empty():
			var pending: Array[Playback] = lane.pending.duplicate()
			if lane.active:
				pending.push_front(lane.active)
			for animation: Playback in pending:
				animation.interrupt()
			for animation: Playback in pending:
				if not await animation.wait():
					completed = false
		return completed

	func drain_all(lanes: Array[AuxiliaryLane]) -> bool:
		var completed: bool = true
		while true:
			var pending: bool = false
			for lane: AuxiliaryLane in lanes:
				if lane.active or not lane.pending.is_empty():
					pending = true
					if not await drain(lane):
						completed = false
			if not pending:
				return completed
		return completed

	func run(owner_ref: WeakRef) -> void:
		var owner: CardAnimator = owner_ref.get_ref() as CardAnimator
		while is_instance_valid(owner) and not owner._destroying and not owner._animation_queue.is_empty():
			var animation: Playback = owner._animation_queue.pop_front()
			owner._active_animation = animation
			if animation.priority == Priority.REST and animation.interruption_requested:
				animation.configure = Callable()
				animation.finish(Playback.Status.CANCELLED, true)
				owner._clear_current_animation(animation)
				owner._active_animation = null
				continue
			if owner.current_state == AnimationState.PLAYER_CONTROLLED and animation.priority >= Priority.GAMEPLAY:
				owner.end_drag(false)
			if not is_instance_valid(owner) or owner._destroying:
				return
			animation.tween = owner._new_paused_tween()
			animation.tween.finished.connect(animation.timeline_completed, CONNECT_ONE_SHOT)
			animation.configure.call(animation)
			animation.configure = Callable()
			animation.configured = true
			animation.call_deferred("wake")
			if not is_instance_valid(owner) or owner._destroying:
				return
			if owner.current_animation == animation:
				owner.current_tween = animation.tween
				owner.current_state = AnimationState.IDLE if animation.priority == Priority.REST else AnimationState.ANIMATING
			if not animation.interruption_requested:
				animation.tween.play()
			if animation.priority == Priority.GAMEPLAY:
				owner.gameplay_started.emit(animation)
			if not is_instance_valid(owner) or owner._destroying:
				return
			var completed: bool = await timeline(animation)
			if not is_instance_valid(owner) or owner._destroying:
				return
			var auxiliary_completed: bool = await drain_all([owner._flip_lane, owner._size_lane])
			if not is_instance_valid(owner) or owner._destroying:
				return
			owner._restore_container_scale(animation)
			owner._clear_current_animation(animation)
			var failed: bool = owner._animation_failed or (not completed and animation.status != Playback.Status.CANCELLED) \
					or not auxiliary_completed
			if failed:
				owner._animation_failed = true
				owner._reject_pending_animations()
				animation.mark_finished(Playback.Status.REJECTED)
			if not failed and animation.callback.is_valid():
				var callback: Callable = animation.callback
				animation.callback = Callable()
				callback.call()
				if not is_instance_valid(owner) or owner._destroying:
					return
			animation.callback = Callable()
			animation.finish(Playback.Status.COMPLETED if completed else Playback.Status.REJECTED, true)
			owner._active_animation = null
		if is_instance_valid(owner) and owner._animation_worker == self:
			owner._animation_worker = null

	func auxiliary(owner_ref: WeakRef, lane: AuxiliaryLane) -> void:
		var owner: CardAnimator = owner_ref.get_ref() as CardAnimator
		while is_instance_valid(owner) and not owner._destroying and not lane.pending.is_empty():
			var animation: Playback = lane.pending.pop_front()
			lane.active = animation
			if not animation.interruption_requested:
				animation.tween.play()
			var completed: bool = await timeline(animation)
			if not is_instance_valid(owner) or owner._destroying:
				return
			if not completed:
				owner._animation_failed = true
				owner._reject_pending_animations()
				for pending: Playback in lane.pending:
					if pending.tween.finished.is_connected(pending.timeline_completed):
						pending.tween.finished.disconnect(pending.timeline_completed)
					pending.finish(Playback.Status.REJECTED, true)
				lane.pending.clear()
				if owner._active_animation:
					owner._active_animation.interrupt()
			animation.finish(Playback.Status.COMPLETED if completed else Playback.Status.REJECTED, true)
			lane.active = null
		lane.worker = null

	func interruption(owner_ref: WeakRef, pending: Array[Playback], completion: Playback) -> void:
		var completed: bool = true
		for animation: Playback in pending:
			await animation.wait()
			if animation.status == Playback.Status.REJECTED:
				completed = false
		var owner: CardAnimator = owner_ref.get_ref() as CardAnimator
		if is_instance_valid(owner) and not owner._destroying:
			if not await drain_all([owner._flip_lane, owner._size_lane, owner._fade_lane]):
				completed = false
			if not is_instance_valid(owner) or owner._destroying:
				completed = false
		else:
			completed = false
		completion.finish(Playback.Status.COMPLETED if completed else Playback.Status.REJECTED, true)

	func drag(owner_ref: WeakRef, completion: Playback) -> void:
		var completed: bool = await completion.wait()
		var owner: CardAnimator = owner_ref.get_ref() as CardAnimator
		if not is_instance_valid(owner) or owner._destroying:
			return
		if owner._drag_worker != self:
			return
		owner._drag_worker = null
		# A gameplay request or drag end may have taken ownership while waiting.
		if owner.current_state != AnimationState.PLAYER_CONTROLLED or owner.current_animation:
			return
		if not completed or owner.card.is_queued_for_deletion():
			owner.end_drag(false)
			return
		owner.make_small()
		owner.set_process(true)
		owner.drag_started.emit(owner.card)

static var ANIMATION_SPEED: float = 1.0

func _ready() -> void:
	card = get_parent() as Card
	_scene_tree = get_tree()
	_size_target_small = card.is_small
	name = "CardAnimator"
	set_process(false)

func _request_animation(priority: Priority, animation_name: String, configure: Callable) -> Playback:
	var animation: Playback = Playback.new()
	if _destroying or _animation_failed or not is_instance_valid(card) or card.is_queued_for_deletion() or (
		current_state == AnimationState.PLAYER_CONTROLLED and priority < Priority.GAMEPLAY
	) or (
		current_animation and current_animation.status == Playback.Status.RUNNING and priority < current_animation_priority
		and not (priority == Priority.REST and current_animation_priority == Priority.HOVER)
	):
		animation.finish(Playback.Status.REJECTED)
		return animation
	animation.priority = priority
	animation.configure = configure
	var start_worker: bool = not _active_animation and _animation_queue.is_empty()
	if _active_animation:
		_active_animation.interrupt()
	for pending: Playback in _animation_queue:
		pending.interrupt()
	_animation_queue.append(animation)
	current_animation = animation
	current_tween = null
	current_animation_priority = priority
	_current_animation_name = animation_name
	if current_state != AnimationState.PLAYER_CONTROLLED:
		current_state = AnimationState.IDLE if priority == Priority.REST else AnimationState.ANIMATING
	if start_worker:
		var worker: AnimationWorker = AnimationWorker.new()
		_animation_worker = worker
		worker.run(weakref(self))
	return animation

## Always deferred. Await the returned ticket before freeing targets.
## Null/invalid tweens and timelines that do not emit finished are REJECTED.
static func fast_forward_tween(tween: Tween) -> Playback:
	var completion: Playback = Playback.new()
	var finisher: TweenFinisher = TweenFinisher.new()
	finisher.tween = tween
	finisher.completion = completion
	completion._worker = finisher
	if tween and tween.is_valid():
		# Observe natural completion between requesting and executing the step.
		tween.finished.connect(finisher.observed_finished, CONNECT_ONE_SHOT)
	finisher.call_deferred("step")
	return completion

func _pending_playbacks() -> Array[Playback]:
	var pending: Array[Playback] = _animation_queue.duplicate()
	if _active_animation:
		pending.push_front(_active_animation)
	for lane: AuxiliaryLane in [_flip_lane, _size_lane, _fade_lane]:
		if lane.active:
			pending.append(lane.active)
		pending.append_array(lane.pending)
	return pending

func _reject_pending_animations() -> void:
	for animation: Playback in _animation_queue:
		animation.configure = Callable()
		animation.finish(Playback.Status.REJECTED, true)
		animation.call_deferred("wake")
		_clear_current_animation(animation)
	_animation_queue.clear()

func _new_paused_tween() -> Tween:
	var tween: Tween = _scene_tree.create_tween().bind_node(self)
	tween.set_speed_scale(ANIMATION_SPEED)
	tween.pause()
	return tween

func _queue_auxiliary(lane: AuxiliaryLane, configure: Callable) -> Tween:
	if _destroying or _animation_failed or not is_instance_valid(card) or card.is_queued_for_deletion():
		return null
	var animation: Playback = Playback.new()
	var start_worker: bool = not lane.active and lane.pending.is_empty()
	animation.tween = _new_paused_tween()
	animation.tween.finished.connect(animation.timeline_completed, CONNECT_ONE_SHOT)
	configure.call(animation.tween)
	if lane.active:
		lane.active.interrupt()
	for pending: Playback in lane.pending:
		pending.interrupt()
	lane.pending.append(animation)
	if start_worker:
		var worker: AnimationWorker = AnimationWorker.new()
		lane.worker = worker
		worker.auxiliary(weakref(self), lane)
	return animation.tween

func _clear_current_animation(animation: Playback) -> void:
	if current_animation == animation:
		current_animation = null
		current_tween = null
		current_animation_priority = -1
		_current_animation_name = ""
		current_state = AnimationState.IDLE

func _restore_container_scale(animation: Playback) -> void:
	if _container_scale_animation != animation:
		return
	if is_instance_valid(card) and is_instance_valid(card.card_representation):
		card.card_representation.scale = _container_original_scale
		card.card_representation.visible = _container_original_visible
	_container_scale_animation = null

## Await the returned barrier before releasing a view. Includes primary, flip,
## size and fade work requested so far, plus auxiliaries spawned while finishing.
func cancel_animation() -> Playback:
	var pending: Array[Playback] = _pending_playbacks()
	var completion: Playback = Playback.new()
	if pending.is_empty():
		completion.finish(Playback.Status.COMPLETED)
		return completion
	for animation: Playback in pending:
		animation.interrupt()
		if animation.priority == Priority.REST:
			# Cosmetic cancellation is observable immediately, but wait() still
			# waits for safe publication by the worker.
			animation.mark_finished(Playback.Status.CANCELLED)
			if animation.tween and animation.tween.is_valid():
				animation.tween.kill()
			_clear_current_animation(animation)
	var worker: AnimationWorker = AnimationWorker.new()
	completion._worker = worker
	worker.call_deferred("interruption", weakref(self), pending, completion)
	return completion

func _exit_tree() -> void:
	if is_instance_valid(card) and card.is_queued_for_deletion():
		_reject_destroyed_playbacks()
	else:
		_cancel_if_detached.call_deferred()

func _cancel_if_detached() -> void:
	# Reparenting temporarily exits the tree but must not cancel the movement being configured.
	if not is_inside_tree():
		cancel_animation()

func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE:
		_reject_destroyed_playbacks()

func _reject_destroyed_playbacks() -> void:
	_destroying = true
	for animation: Playback in _pending_playbacks():
		# Deferred custom_step cannot run during synchronous free(). Keep only
		# RefCounted settlement work alive, never callbacks accessing the card.
		animation.configure = Callable()
		animation.callback = Callable()
		animation.abandoned = true
		if animation.tween and animation.tween.finished.is_connected(animation.timeline_completed):
			animation.tween.finished.disconnect(animation.timeline_completed)
		animation.call_deferred("wake")
		var result: Playback.Status = Playback.Status.REJECTED
		if animation.priority == Priority.REST:
			result = Playback.Status.CANCELLED
		elif animation.priority < Priority.REST and animation.timeline_finished:
			result = Playback.Status.COMPLETED
		animation.finish(result, true)
	_animation_queue.clear()
	_active_animation = null
	for lane: AuxiliaryLane in [_flip_lane, _size_lane, _fade_lane]:
		lane.pending.clear()
		lane.active = null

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
		delay: float = 0.0, travel_callback: Callable = Callable(), hide_during_delay: bool = false) -> void:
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
	elif hide_during_delay and delay > 0.0:
		representation.hide()
	if delay > 0.0:
		tween.tween_interval(delay)
		if hide_during_delay and not emerge:
			tween.tween_callback(func() -> void: representation.visible = original_visible)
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
	return _request_animation(Priority.GAMEPLAY, "move_to_position", func(animation: Playback) -> void:
		if emerge or enter:
			card.setPositionWithoutMovingRepresentation(target_pos, false)
			card.rotation_degrees = Vector3.ZERO
			card.card_representation.rotation_degrees = Vector3.ZERO
			_container_timeline(animation, card.to_global(Vector3.ZERO), emerge, enter, delay)
			return
		if delay > 0.0:
			animation.tween.tween_interval(delay)
		_move_to_position(animation, target_pos, duration)
	)

func cast_position(target_position: Vector3, should_turn_over: bool = false, emerge: bool = false) -> Playback:
	var data: CardData = card.cardData
	var revision: int = data.zone_revision
	return _request_animation(Priority.GAMEPLAY, "cast_position", func(animation: Playback) -> void:
		make_big()
		if emerge:
			card.setPositionWithoutMovingRepresentation(target_position, false)
			var flip: Callable = _perform_flip_animation.bind(data, revision) if should_turn_over else Callable()
			_container_timeline(animation, card.to_global(Vector3.ZERO), true, false, 0.0, flip)
		else:
			_move_to_position(animation, target_position, 0.6)
		if should_turn_over and not emerge:
			_perform_flip_animation(data, revision)
	)

## A detached display card has no layout slot to preserve while travelling.
func present_cast_position(target_position: Vector3) -> Playback:
	return _request_animation(Priority.GAMEPLAY, "present_cast_position", func(animation: Playback) -> void:
		animation.tween.set_ease(Tween.EASE_IN_OUT)
		animation.tween.set_trans(Tween.TRANS_CUBIC)
		animation.tween.tween_property(card, "position", target_position, 0.6)
	)

func hold_presentation() -> Playback:
	return _request_animation(Priority.GAMEPLAY, "hold_presentation", func(animation: Playback) -> void:
		animation.tween.tween_interval(0.6)
	)

func fade_out(duration: float = 1.0) -> Tween:
	var material: ShaderMaterial = card.card_representation.get_surface_override_material(0) as ShaderMaterial
	var tween: Tween = _queue_auxiliary(_fade_lane, func(tween: Tween) -> void:
		tween.tween_method(func(opacity: float) -> void:
			material.set_shader_parameter("opacity", opacity), 1.0, 0.0, duration)
	)
	if tween:
		tween.set_speed_scale(1.0)
	return tween

func slide_to_position(target_pos: Vector3, duration: float = 0.3) -> Playback:
	# REST alone may leave a transient offset when interrupted.
	var after_rest: bool = current_animation_priority == Priority.REST
	return _request_animation(Priority.LAYOUT, "slide_to_position", func(animation: Playback) -> void:
		var representation_target: Vector3 = Vector3.ZERO if after_rest else card.card_representation.position
		card.setPositionWithoutMovingRepresentation(target_pos)
		var tween: Tween = animation.tween
		tween.set_ease(Tween.EASE_OUT)
		tween.set_trans(Tween.TRANS_CUBIC)
		tween.tween_property(card.card_representation, "position", representation_target, duration)
	)

func go_to_rest(duration: float = 0.15) -> Playback:
	return _return_to_slot(duration, Priority.REST, "go_to_rest")

func settle_to_slot(duration: float = 0.15, emerge: bool = false) -> Playback:
	if not emerge:
		return _return_to_slot(duration, Priority.GAMEPLAY, "settle_to_slot")
	return _request_animation(Priority.GAMEPLAY, "settle_to_slot", func(animation: Playback) -> void:
		make_small()
		_container_timeline(animation, card.to_global(Vector3.ZERO), true, false)
	)

func _return_to_slot(duration: float, priority: Priority, animation_name: String) -> Playback:
	return _request_animation(priority, animation_name, func(animation: Playback) -> void:
		var tween: Tween = animation.tween
		tween.set_ease(Tween.EASE_OUT)
		tween.set_trans(Tween.TRANS_CUBIC)
		tween.tween_property(card.card_representation, "position", Vector3.ZERO, duration)
		make_small()
	)

func animate_combat_strike(target_card: Card, callback: Callable = Callable()) -> Playback:
	return animate_combat_strike_to(card.global_position.lerp(target_card.global_position, 0.5), callback)

func animate_combat_strike_to(strike_position: Vector3, callback: Callable = Callable()) -> Playback:
	return _request_animation(Priority.GAMEPLAY, "animate_combat_strike", func(animation: Playback) -> void:
		animation.callback = callback
		var tween: Tween = animation.tween
		var original_position: Vector3 = card.card_representation.global_position
		tween.set_ease(Tween.EASE_OUT)
		tween.set_trans(Tween.TRANS_CUBIC)
		tween.tween_property(card.card_representation, "global_position", strike_position, 0.3)
		tween.tween_interval(0.1)
		tween.set_ease(Tween.EASE_IN)
		tween.set_trans(Tween.TRANS_QUART)
		tween.tween_property(card.card_representation, "global_position", original_position, 0.2)
	)

func lift_and_scale() -> Playback:
	if not get_viewport().get_camera_3d():
		push_error("CardAnimator: hover lift requires an active camera")
		var rejected: Playback = Playback.new()
		rejected.finish(Playback.Status.REJECTED)
		return rejected
	return _request_animation(Priority.HOVER, "lift_and_scale", func(animation: Playback) -> void:
		var tween: Tween = animation.tween
		var target_pos: Vector3 = card.card_representation.position
		target_pos.z = -0.3
		target_pos.y = 0.1
		var camera: Camera3D = get_viewport().get_camera_3d()
		if not camera:
			animation.mark_finished(Playback.Status.REJECTED)
			animation.tween.tween_interval(0.0)
			return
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
	)

func draw_card(from_position: Vector3, draw_position: Vector3, final_position: Vector3, delay: float = 0.0, flip_card: bool = false, preview: bool = false) -> Playback:
	var data: CardData = card.cardData
	var revision: int = data.zone_revision
	return _request_animation(Priority.GAMEPLAY, "draw_card", func(animation: Playback) -> void:
		card.card_representation.global_position = from_position
		if flip_card or preview:
			var start_draw: Callable = func() -> void:
				make_big()
				if flip_card:
					_perform_flip_animation(data, revision)
			_container_timeline(animation, draw_position, false, false, delay, start_draw, true)
			animation.tween.tween_interval(0.3)
			animation.tween.tween_callback(make_small)
			animation.tween.tween_property(card.card_representation, "global_position", final_position, 0.15)
		else:
			_container_timeline(animation, final_position, false, false, delay, make_big, true)
			animation.tween.tween_callback(make_small)
			animation.tween.tween_interval(makeSmallTime)
	)

func _perform_flip_animation(data: CardData, revision: int) -> void:
	_flip_tween = _queue_auxiliary(_flip_lane, func(tween: Tween) -> void:
		tween.set_ease(Tween.EASE_OUT_IN)
		tween.tween_property(card.card_representation, "rotation_degrees:z", -90, 0.2)
		tween.tween_callback(func() -> void:
			if card.cardData == data and data.zone_revision == revision:
				card.setFlip(true))
		tween.tween_callback(func() -> void: card.card_representation.rotation_degrees.z = 90)
		tween.tween_property(card.card_representation, "rotation_degrees:z", 0, 0.2)
	)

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

func _setup_size_tween(small: bool) -> Tween:
	size_tween = _queue_auxiliary(_size_lane, func(tween: Tween) -> void:
		tween.tween_callback(_apply_size_state.bind(small))
		tween.tween_property(card.card_representation.mesh, "size",
				CARD_MESH_SIZE_SMALL if small else CARD_MESH_SIZE_BIG,
				makeSmallTime if small else makeBigTime)
		tween.tween_callback(_apply_size_endpoint.bind(small))
	)
	return size_tween

func _apply_size_state(small: bool) -> void:
	card.is_small = small
	card.updateDisplay()

func _apply_size_endpoint(small: bool) -> void:
	card.set_collision_shape_size(CARD_COLLISION_SIZE_SMALL if small else CARD_COLLISION_SIZE_BIG)
	card.highlight_mesh.scale = CARD_HIGHLIGHT_SCALE_SMALL if small else CARD_HIGHLIGHT_SCALE_BIG

func make_small() -> Tween:
	if _size_target_small or _destroying:
		return null
	_size_target_small = true
	return _setup_size_tween(true)

func make_big() -> Tween:
	if not _size_target_small or _destroying:
		return null
	_size_target_small = false
	return _setup_size_tween(false)

# --- State / drag ---

func is_available_for_interaction() -> bool:
	return not _destroying and not _animation_failed \
		and (not _active_animation or (_active_animation.configured and not _active_animation.timeline_finished)) \
		and (not current_animation or current_animation.configured or current_animation_priority == Priority.REST) \
		and current_state != AnimationState.PLAYER_CONTROLLED and current_animation_priority <= Priority.HOVER

func is_being_dragged() -> bool:
	return current_state == AnimationState.PLAYER_CONTROLLED

func is_detached_overflow_presentation() -> bool:
	return is_being_dragged() or (current_animation_priority >= Priority.GAMEPLAY \
		and _current_animation_name in ["draw_card", "move_to_position", "cast_position", "settle_to_slot"])

func start_drag() -> void:
	if is_available_for_interaction():
		var completion: Playback = cancel_animation()
		if current_animation:
			_clear_current_animation(current_animation)
		is_outside_hand_zone = false
		# Reserve interaction ownership immediately, but do not move the card
		# until the interrupted hover and auxiliaries have reached their ends.
		current_state = AnimationState.PLAYER_CONTROLLED
		var worker: AnimationWorker = AnimationWorker.new()
		_drag_worker = worker
		worker.call_deferred("drag", weakref(self), completion)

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
