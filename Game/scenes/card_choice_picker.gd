extends Control
class_name CardChoicePicker

signal choice_made(index: int)  # -1 = skipped

@onready var h_box_container: HBoxContainer = $HBoxContainer
@onready var background: ColorRect = $ColorRect

var _items: Array = []
var _dismissible: bool = false
var _accepting_choice: bool = false
var _text_center: CenterContainer
var _text_scroll: ScrollContainer
var _text_options: VBoxContainer

func _ready():
	for card2d in h_box_container.get_children():
		(card2d as Card2D).card_clicked.connect(_on_card_clicked)
		card2d.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	background.mouse_filter = Control.MOUSE_FILTER_STOP
	background.gui_input.connect(_on_background_input)
	_text_center = CenterContainer.new()
	_text_center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_text_center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_text_center)
	_text_scroll = ScrollContainer.new()
	_text_scroll.custom_minimum_size.x = 440.0
	_text_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_text_center.add_child(_text_scroll)
	_text_options = VBoxContainer.new()
	_text_options.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_text_scroll.add_child(_text_options)
	hide()

func show_choices(items: Array, dismissible: bool = false, labels: Array[String] = []) -> void:
	assert(not labels.is_empty() or (items.size() >= 1 and items.size() <= 3),
		"CardChoicePicker expects 1–3 cards or nonempty text options")
	_items = items
	_dismissible = dismissible
	_accepting_choice = true
	_text_center.visible = not labels.is_empty()
	h_box_container.visible = labels.is_empty()
	if not labels.is_empty():
		for child: Node in _text_options.get_children():
			_text_options.remove_child(child)
			child.queue_free()
		for index: int in range(labels.size()):
			var button := Button.new()
			button.text = labels[index]
			button.custom_minimum_size.y = 48.0
			button.pressed.connect(_dismiss.bind(index))
			_text_options.add_child(button)
		var content_height: float = labels.size() * 48.0 \
			+ (labels.size() - 1) * _text_options.get_theme_constant("separation")
		_text_scroll.custom_minimum_size.y = minf(content_height, get_viewport_rect().size.y * 0.8)
		show()
		(_text_options.get_child(0) as Button).grab_focus()
		return
	var cards = h_box_container.get_children()
	for i in 3:
		var card2d := cards[i] as Card2D
		if i < items.size():
			var item = items[i]
			if item is CardData:
				card2d.set_card(item)
			else:
				var data := CardData.new()
				data.cardName = item.get("title", "")
				data.text_box = item.get("text", "")
				card2d.set_card(data)
			card2d.set_selectable(true)
			card2d.visible = true
		else:
			card2d.visible = false
	show()

func skip() -> void:
	_dismiss(-1)

func _on_background_input(event: InputEvent):
	if event is InputEventMouseButton and event.pressed and _dismissible:
		_dismiss(-1)

func _on_card_clicked(card2d: Card2D) -> void:
	if _text_center.visible:
		return
	var index := h_box_container.get_children().find(card2d)
	if index >= 0 and index < _items.size():
		_dismiss(index)

func _dismiss(index: int) -> void:
	if not _accepting_choice:
		return
	_accepting_choice = false
	_items = []
	_dismissible = false
	hide()
	choice_made.emit(index)
