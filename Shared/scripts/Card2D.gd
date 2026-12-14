extends Control
class_name Card2D

enum TextDisplayContext { FULL, COMPACT_HAND, COMPACT_PLAY }

@onready var background: NinePatchRect = $Background
@onready var card_border: TextureRect = $Background/CardBorder
@onready var card_art: TextureRect = $Background/CardArt
@onready var compact_card_art: TextureRect = $Background/CompactCardArt
@onready var type_label: Label = $Background/TypeLabel
@onready var text_label: RichTextLabel = $Background/TextLabel
@onready var small_text_background: ColorRect = $Background/SmallTextBackground
@onready var small_text_label: Label = $Background/SmallTextBackground/SmallTextLabel
@onready var cost_background: TextureRect = $Background/costBackground
@onready var cost_label: Label = $Background/costBackground/CostLabel
@onready var power_background: Control = $Background/PowerBackground
@onready var power_label: Label = $Background/PowerBackground/PowerLabel
@onready var toughness_label: Label = $Background/PowerBackground/ToughnessLabel
@onready var stat_separator: Label = $Background/PowerBackground/Separator
@onready var name_background: ColorRect = $Background/ColorRect
@onready var name_label: AutoSizeLabel = $Background/ColorRect/NameLabel
@onready var compact_name_background: ColorRect = $Background/CompactNameBackground
@onready var compact_name_label: AutoSizeLabel = $Background/CompactNameBackground/NameLabel

var cardData: CardData
var scroll_tween: Tween  # For animated text scrolling
var hide_cost: bool = false
var hide_power: bool = false
var compact_art: bool = false
var text_display_context: TextDisplayContext = TextDisplayContext.FULL
const ART_FADE_DURATION: float = 0.3
var art_fade_tween: Tween
var _previous_art: TextureRect
var _art_initialized: bool = false

# Base modulate controlled externally (HighlightManager for 3D cards,
# or set_selectable/set_selected for 2D-only containers).
# Hover brightens this temporarily; on exit it is restored.
var base_modulate: Color = Color.WHITE

# Selection state — used only by CardContainerVizualizer (2D-only path).
# For 3D Card nodes, HighlightManager drives base_modulate directly.
var is_selectable: bool = false
var is_selected: bool = false

signal card_clicked(card: Card2D)
signal card_right_clicked(card_data: CardData)
signal display_changed

static func stat_color(value: int, original: int, neutral: Color) -> Color:
	if value < original:
		return Color.RED
	if value > original:
		return Color.GREEN
	return neutral

func _ready():
	gui_input.connect(_on_gui_input)
	text_label.get_v_scroll_bar().value_changed.connect(_on_scroll_changed)
	card_art.resized.connect(_on_art_resized)
	compact_card_art.resized.connect(_on_art_resized)
	update_display()

func set_card(data: CardData):
	if cardData != data:
		_finish_art_fade()
		_art_initialized = false
	cardData = data
	# If we're already ready, update immediately; otherwise wait for _ready
	if name_label: # If onready vars are available, we can update now
		update_display()

func update_display():
	if not cardData:
		return
	
	# At this point, if we're being called, the UI elements should be ready
	# If they're not, there's a structural problem with the scene
	if not name_label:
		push_error("Card2D: UI elements are null. Check that the scene structure matches the @onready variable paths.")
		return
		
	name_label.text = cardData.cardName
	compact_name_label.text = cardData.cardName
	name_background.visible = not compact_art
	compact_name_background.visible = compact_art
	cost_background.visible = not hide_cost
	cost_label.text = str(cardData.goldCost)
	cost_label.add_theme_color_override("font_color", stat_color(cardData.get_original_stat("goldCost"), cardData.goldCost, Color.BLACK))
	type_label.text = cardData.getFullTypeString()
	type_label.visible = not compact_art
	card_border.visible = not compact_art
	text_label.visible = text_display_context == TextDisplayContext.FULL
	small_text_background.visible = text_display_context == TextDisplayContext.COMPACT_HAND \
			and not cardData.text_box_small.strip_edges().is_empty()
	card_art.visible = not compact_art
	compact_card_art.visible = compact_art
	
	if hide_power or cardData.hasType(CardData.CardType.SPELL):
		power_background.visible = false
	elif cardData.hasType(CardData.CardType.RELIC):
		power_background.visible = true
		toughness_label.hide()
		stat_separator.hide()
		power_label.text = str(cardData.durability)
		power_label.add_theme_color_override("font_color", stat_color(cardData.durability, cardData.get_original_stat("durability"), Color.WHITE))
	else:
		power_background.visible = true
		toughness_label.show()
		stat_separator.show()
		power_label.text = str(cardData.power)
		toughness_label.text = str(cardData.toughness)
		power_label.add_theme_color_override("font_color", stat_color(cardData.power, cardData.get_original_stat("power"), Color.WHITE))
		toughness_label.add_theme_color_override("font_color", stat_color(cardData.toughness, cardData.get_original_stat("toughness"), Color.WHITE))
	_layout_stat_labels()
	
	_update_art()
	
	# Process text with keyword formatting
	text_label.text = format_text_with_keywords(cardData)
	small_text_label.text = format_text_with_keywords(cardData, true)
	display_changed.emit()

func _layout_stat_labels() -> void:
	var cursor: float = 4.0
	for label: Label in [power_label, stat_separator, toughness_label]:
		if not label.visible:
			continue
		var font: Font = label.get_theme_font("font")
		var width: float = font.get_string_size(label.text, HORIZONTAL_ALIGNMENT_LEFT, -1, label.get_theme_font_size("font_size")).x
		label.position = Vector2(cursor, 3.0)
		label.size = Vector2(width, 30.0)
		cursor += width
	power_background.size.x = maxf(34.0, cursor + 4.0)

func _update_art() -> void:
	var art: Texture2D = cardData.getArt()
	if _previous_art:
		_sync_previous_art_layout()
	if _art_initialized and card_art.texture == art:
		return
	var old_texture: Texture2D = card_art.texture
	var animate: bool = _art_initialized and old_texture != null
	_finish_art_fade()
	card_art.texture = art
	compact_card_art.texture = art
	_art_initialized = true
	if not animate:
		return
	_previous_art = TextureRect.new()
	_previous_art.texture = old_texture
	_previous_art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_previous_art.texture_filter = card_art.texture_filter
	_previous_art.expand_mode = card_art.expand_mode
	background.add_child(_previous_art)
	background.move_child(_previous_art, card_art.get_index())
	_sync_previous_art_layout()
	_set_art_fade(0.0)
	art_fade_tween = create_tween()
	art_fade_tween.tween_method(_set_art_fade, 0.0, 1.0, ART_FADE_DURATION)
	art_fade_tween.tween_callback(_finish_art_fade)

func _sync_previous_art_layout() -> void:
	var current_art: TextureRect = compact_card_art if compact_art else card_art
	_previous_art.position = current_art.position
	_previous_art.size = current_art.size
	_previous_art.expand_mode = current_art.expand_mode
	_previous_art.stretch_mode = current_art.stretch_mode

func _on_art_resized() -> void:
	if _previous_art:
		_sync_previous_art_layout()

func _set_art_fade(progress: float) -> void:
	card_art.self_modulate.a = progress
	compact_card_art.self_modulate.a = progress
	if _previous_art:
		_previous_art.self_modulate.a = 1.0 - progress
	display_changed.emit()

func _finish_art_fade() -> void:
	if art_fade_tween and art_fade_tween.is_valid():
		art_fade_tween.kill()
	art_fade_tween = null
	if _previous_art:
		_previous_art.hide()
		_previous_art.queue_free()
		_previous_art = null
	if is_instance_valid(card_art):
		card_art.self_modulate.a = 1.0
	if is_instance_valid(compact_card_art):
		compact_card_art.self_modulate.a = 1.0
	display_changed.emit()

func format_text_with_keywords(data: CardData, use_small_text: bool = false) -> String:
	var formatted_text: String = ""
	
	# Prepend keywords from the keywords array (keywords appear first)
	var keywords_list = data.keywords  # Use property accessor to get keywords with temp effects
	if keywords_list.size() > 0:
		var keyword_texts: Array[String] = []
		for keyword in keywords_list:
			keyword_texts.append(keyword.capitalize())
		formatted_text = " ".join(keyword_texts) + "."
	
	# Add the main card text after keywords
	var main_text: String = data.text_box_small if use_small_text else data.text_box
	if not use_small_text:
		main_text = main_text.replace("\n", "[p]")
	main_text = main_text.replace("CARDNAME", data.cardName)
	
	if not main_text.is_empty():
		if not formatted_text.is_empty():
			formatted_text += "\n" if use_small_text else "[p]"
		formatted_text += main_text
	
	# Highlight all known keywords from KeywordManager
	if not use_small_text:
		for keyword in KeywordManager.keywords.keys():
			# Simply replace the keyword with bold version
			# This will find the keyword anywhere it appears as a whole word
			formatted_text = formatted_text.replace(keyword, "[outline_size=3][color=#705E05]" + keyword + "[/color][/outline_size]")
	
	return formatted_text

func _on_gui_input(event: InputEvent):
	if event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_LEFT:
			card_clicked.emit(self)
		elif event.button_index == MOUSE_BUTTON_RIGHT:
			card_right_clicked.emit(cardData)

func _on_mouse_entered():
	modulate = base_modulate.lightened(0.12)
	display_changed.emit()

func _on_mouse_exited():
	modulate = base_modulate
	display_changed.emit()

func set_base_modulate(color: Color) -> void:
	"""Set the base modulate color. HighlightManager calls this for 3D cards;
	hover will always brighten/restore relative to this value."""
	base_modulate = color
	if modulate != color:
		modulate = color
		display_changed.emit()

func _on_scroll_changed(_value: float) -> void:
	display_changed.emit()

func set_selectable(value: bool) -> void:
	"""Used by CardContainerVizualizer (2D-only). Updates base_modulate."""
	is_selectable = value
	_update_modulation()

func set_selected(value: bool) -> void:
	"""Used by CardContainerVizualizer (2D-only). Updates base_modulate."""
	is_selected = value
	_update_modulation()

func _update_modulation() -> void:
	"""Recalculates base_modulate from is_selectable/is_selected (2D-only path)."""
	if is_selected:
		set_base_modulate(Color(0.7, 1.0, 0.7))  # Green tint
	elif is_selectable:
		set_base_modulate(Color.WHITE)
	else:
		set_base_modulate(Color(0.6, 0.6, 0.6))  # Dimmed

func animate_text_scroll(direction: int, scroll_step: int = 50) -> bool:
	"""Animate scrolling of the text label. Direction: -1 for up, 1 for down. Returns true if scrolling occurred."""
	if not text_label:
		return false
	
	var v_scroll = text_label.get_v_scroll_bar()
	if not v_scroll:
		return false
	
	# Stop any existing scroll animation
	if scroll_tween:
		scroll_tween.kill()
	
	# Calculate target scroll position
	var current_value = v_scroll.value
	var target_value
	
	if direction < 0:  # Scroll up
		target_value = max(0, current_value - scroll_step)
	else:  # Scroll down
		target_value = min(v_scroll.max_value, current_value + scroll_step)
	
	# Only animate if there's actually movement to be done
	if target_value == current_value:
		return false
	
	# Create smooth scrolling animation
	scroll_tween = create_tween()
	scroll_tween.tween_property(v_scroll, "value", target_value, 0.15)
	scroll_tween.set_ease(Tween.EASE_OUT)
	scroll_tween.set_trans(Tween.TRANS_QUART)
	
	return true
