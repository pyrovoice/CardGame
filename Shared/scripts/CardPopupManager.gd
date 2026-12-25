extends Control
class_name CardPopupManager

# Display modes for card popup
enum DisplayMode {
	NORMAL,
	ENLARGED
}

# Display configuration constants
const NORMAL_SCALE = Vector2.ONE
const ENLARGED_SCALE = Vector2(1.8, 1.8)
const KEYWORD_GAP_NORMAL = 20
const KEYWORD_GAP_ENLARGED = 5

@onready var keyword_container: VBoxContainer = $KeywordContainer
# Use Card2D instead of 3D card and viewport
var card_in_popup: Card2D = null
var _card_back: TextureRect
var _inspected_card: CardData
var _inspected_view: WeakRef
var _popup_revision: int = 0

var current_tween: Tween = null
var keyword_panels: Array[Control] = []

signal popup_closed()

func _ready():
	# Initially hide everything
	hide_popup()
	
	# Connect input events to handle closing
	set_process_input(true)

func _input(event: InputEvent):
	if event is InputEventMouseButton:
		if event.pressed:
			# Handle mouse wheel scrolling for card text
			if event.button_index == MOUSE_BUTTON_WHEEL_UP or event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
				if card_in_popup and is_instance_valid(card_in_popup):
					var direction = -1 if event.button_index == MOUSE_BUTTON_WHEEL_UP else 1
					if card_in_popup.animate_text_scroll(direction):
						return # Don't close popup for successful wheel events
			else:
				# Close popup on other mouse clicks (left, right, middle)
				hide_popup()

func show_card_popup(card: Card, popup_position: Vector2 = Vector2.ZERO, display_mode: DisplayMode = DisplayMode.NORMAL):
	if not card:
		return
	
	# Clear any existing card
	clear_popup_card()
	
	# Configure scale and keyword gap based on display mode
	var card_scale = ENLARGED_SCALE if display_mode == DisplayMode.ENLARGED else NORMAL_SCALE
	var keyword_gap = KEYWORD_GAP_ENLARGED if display_mode == DisplayMode.ENLARGED else KEYWORD_GAP_NORMAL
	
	# Create a fresh Card2D instance
	var card_scene = preload("res://Shared/scenes/Card2D.tscn")
	card_in_popup = card_scene.instantiate() as Card2D
	add_child(card_in_popup)
	
	_card_back = TextureRect.new()
	_card_back.texture = preload("res://Shared/resources/card-back.png")
	_card_back.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_card_back.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card_in_popup.add_child(_card_back)
	_card_back.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_inspected_card = card.cardData
	_inspected_view = weakref(card)
	_inspected_card.dirty_data.connect(_refresh_inspected_card)
	_inspected_card.command_state_changed.connect(_refresh_inspected_card)
	card.display_visibility_changed.connect(_refresh_inspected_card)
	_refresh_inspected_card()
	
	# Scale the card for display mode
	card_in_popup.scale = card_scale
	
	# Show the card
	card_in_popup.visible = true
	
	# Position the popup
	if popup_position != Vector2.ZERO:
		card_in_popup.global_position = popup_position
	else:
		# Center on screen if no position provided
		var screen_size = get_viewport().get_visible_rect().size
		var card_size = card_in_popup.size * card_scale
		card_in_popup.global_position = (screen_size - card_size) / 2
	
	# Position keyword container based on card position (but don't create panels yet)
	if popup_position != Vector2.ZERO:
		# Position keywords to the right of the card when specific position is given
		var card_width = card_in_popup.size.x * card_scale.x
		var keyword_x_pos = popup_position.x + card_width + keyword_gap
		keyword_container.global_position = Vector2(keyword_x_pos, popup_position.y)
	else:
		# Default positioning when centered - keywords to the right of card
		var screen_size = get_viewport().get_visible_rect().size
		var card_size = card_in_popup.size * card_scale
		var keyword_x_pos = (screen_size.x - card_size.x) / 2 + card_size.x + keyword_gap
		var keyword_y_pos = (screen_size.y - card_size.y) / 2
		keyword_container.global_position = Vector2(keyword_x_pos, keyword_y_pos)
	
	# Animate the popup first
	animate_popup_show()
	
func _refresh_inspected_card() -> void:
	_popup_revision += 1
	clear_keyword_panels()
	var hidden: bool = _popup_card_is_hidden()
	card_in_popup.background.visible = not hidden
	_card_back.visible = hidden
	if hidden:
		card_in_popup.cardData = null
		return
	card_in_popup.set_card(_inspected_card)
	get_tree().create_timer(0.3).timeout.connect(_show_current_keywords.bind(_popup_revision))

func _show_current_keywords(revision: int) -> void:
	if revision == _popup_revision and is_instance_valid(card_in_popup) \
			and not _popup_card_is_hidden():
		create_keyword_panels(_inspected_card)

func _popup_card_is_hidden() -> bool:
	var card: Card = _inspected_view.get_ref() as Card if _inspected_view else null
	return not _inspected_card or not is_instance_valid(card) \
			or _inspected_card.is_facedown or not card.is_display_face_up()

func clear_popup_card():
	_popup_revision += 1
	if _inspected_card != null:
		_inspected_card.dirty_data.disconnect(_refresh_inspected_card)
		_inspected_card.command_state_changed.disconnect(_refresh_inspected_card)
		_inspected_card = null
	var view: Card = _inspected_view.get_ref() as Card if _inspected_view else null
	if is_instance_valid(view) and view.display_visibility_changed.is_connected(_refresh_inspected_card):
		view.display_visibility_changed.disconnect(_refresh_inspected_card)
	_inspected_view = null
	if current_tween and current_tween.is_valid():
		current_tween.kill()
	clear_keyword_panels()
	# Remove any existing card from the viewport
	if card_in_popup and is_instance_valid(card_in_popup):
		card_in_popup.get_parent().remove_child(card_in_popup)
		card_in_popup.queue_free()
		card_in_popup = null
	_card_back = null

func create_keyword_panels(card_data: CardData):
	# Clear any existing panels first
	clear_keyword_panels()
	
	if not card_data or card_data != _inspected_card or _popup_card_is_hidden():
		return
	
	# Parse keywords from the card text
	var keywords = KeywordManager.keywords_for_card(card_data)
	
	if keywords.size() == 0:
		return
	
	# Create a panel for each keyword
	for keyword in keywords:
		create_single_keyword_panel(keyword)

func create_single_keyword_panel(keyword: String):
	# Load and instantiate the keyword panel scene
	var keyword_panel_scene = preload("res://Shared/scenes/KeywordPanel.tscn")
	var panel = keyword_panel_scene.instantiate()
	keyword_container.add_child(panel)
	keyword_panels.append(panel)
	# Set up the keyword content
	await panel.setup_keyword(keyword)

func clear_keyword_panels():
	for panel in keyword_panels:
		if is_instance_valid(panel):
			panel.queue_free()
	keyword_panels.clear()

func hide_popup():
	if card_in_popup and is_instance_valid(card_in_popup):
		card_in_popup.hide()
	clear_keyword_panels()
	clear_popup_card()  # Clear the card when hiding
	popup_closed.emit()

func animate_popup_show():
	if current_tween:
		current_tween.kill()
	
	if card_in_popup and is_instance_valid(card_in_popup):
		current_tween = create_tween()
		
		# Get the target scale (already set based on display mode)
		var target_scale = card_in_popup.scale
		
		# Start at 0% scale
		card_in_popup.scale = Vector2.ZERO
		current_tween.tween_property(card_in_popup, "scale", target_scale, 0.15).set_trans(Tween.TRANS_BACK)
		current_tween.tween_property(card_in_popup, "scale", target_scale, 0.07).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
