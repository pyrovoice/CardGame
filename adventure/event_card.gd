extends Button
class_name AdventureEventCard

signal enter_requested(slot: int)
signal destroy_requested(slot: int)

const HOLD_SECONDS: float = 0.6
const DRAG_DISTANCE: float = 14.0

var slot: int
var fight: bool = false
var _held: bool = false
var _dragging: bool = false
var _handled: bool = false
var _start_position: Vector2
var _timer: Timer
var _preview: Label

func _ready() -> void:
	_timer = Timer.new()
	_timer.one_shot = true
	_timer.wait_time = HOLD_SECONDS
	_timer.timeout.connect(_on_hold)
	add_child(_timer)
	focus_mode = Control.FOCUS_ALL

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			_held = true
			_dragging = false
			_handled = false
			_start_position = get_global_mouse_position()
			_timer.start()
		else:
			_timer.stop()
			if _held and _dragging and not _handled:
				if not fight and get_global_mouse_position().x >= get_viewport_rect().size.x * 0.75:
					destroy_requested.emit(slot)
			_held = false
			_clear_preview()
	elif event is InputEventMouseMotion and _held:
		var current: Vector2 = get_global_mouse_position()
		if not _dragging and current.distance_to(_start_position) >= DRAG_DISTANCE:
			_dragging = true
			_timer.stop()
			if not fight:
				_preview = Label.new()
				_preview.text = text
				_preview.mouse_filter = Control.MOUSE_FILTER_IGNORE
				get_tree().root.add_child(_preview)
		if _preview:
			_preview.position = current + Vector2(12, 12)
	elif event.is_action_pressed("ui_accept") and has_focus():
		enter_requested.emit(slot)
		accept_event()

func _on_hold() -> void:
	if _held and not _dragging:
		_handled = true
		enter_requested.emit(slot)

func _clear_preview() -> void:
	if is_instance_valid(_preview):
		_preview.queue_free()
	_preview = null

func _exit_tree() -> void:
	_clear_preview()
