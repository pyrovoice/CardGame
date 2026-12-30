extends Control
class_name Card2D

enum TextDisplayContext { FULL, COMPACT_HAND, COMPACT_PLAY }

const MINIMUM_TEXT_FONT_SIZE_SETTING := "card_game/card_text/minimum_font_size"
const IllustrationTreatments = preload("res://Shared/scripts/CardIllustrationTreatments.gd")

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
@onready var _power_default_position: Vector2 = power_background.position
@onready var power_label: Label = $Background/PowerBackground/PowerLabel
@onready var toughness_label: Label = $Background/PowerBackground/ToughnessLabel
@onready var stat_separator: Label = $Background/PowerBackground/Separator
@onready var name_background: ColorRect = $Background/ColorRect
@onready var name_label: AutoSizeLabel = $Background/ColorRect/NameLabel
@onready var compact_name_background: ColorRect = $Background/CompactNameBackground
@onready var compact_name_label: AutoSizeLabel = $Background/CompactNameBackground/NameLabel
var _display_value_panel: PanelContainer
var _display_value_label: Label
var _display_game_data: GameData
var _display_update_pending: bool = false
var _cost_game_data: GameData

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
var illustration_treatments: IllustrationTreatments = IllustrationTreatments.new()
var _observed_card: CardData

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
signal cost_display_changed

static func stat_color(value: int, original: int, neutral: Color) -> Color:
	if value < original:
		return Color.RED
	if value > original:
		return Color.GREEN
	return neutral

func _ready():
	var minimum_font_size: int = ProjectSettings.get_setting(MINIMUM_TEXT_FONT_SIZE_SETTING)
	text_label.add_theme_font_size_override("normal_font_size", minimum_font_size)
	text_label.minimum_font_size = minimum_font_size
	gui_input.connect(_on_gui_input)
	text_label.get_v_scroll_bar().value_changed.connect(_on_scroll_changed)
	_create_display_value_badge()
	card_art.resized.connect(_on_art_resized)
	compact_card_art.resized.connect(_on_art_resized)
	illustration_treatments.changed.connect(_apply_illustration_treatments)
	_apply_illustration_treatments()
	_bind_card_updates()
	update_display()

func _enter_tree() -> void:
	_bind_card_updates()
	_bind_display_value_updates()
	_bind_cost_updates()
	if is_node_ready():
		update_display()
		_on_cost_dependency_changed()

func _exit_tree() -> void:
	_unbind_card_updates()
	_unbind_display_value_updates()
	_unbind_cost_updates()

func _bind_cost_updates() -> void:
	var data: GameData = _find_game_data() if cardData else null
	if data == _cost_game_data:
		return
	_unbind_cost_updates()
	if data:
		_cost_game_data = data
		data.fight_wins_changed.connect(_on_cost_dependency_changed)

func _unbind_cost_updates() -> void:
	if _cost_game_data:
		_cost_game_data.fight_wins_changed.disconnect(_on_cost_dependency_changed)
		_cost_game_data = null

func _on_cost_dependency_changed() -> void:
	if cardData and is_node_ready():
		_update_cost_display()
		cost_display_changed.emit()
		display_changed.emit()

func _bind_display_value_updates() -> void:
	var data: GameData = _find_game_data() if cardData and not cardData.display_values.is_empty() else null
	if data == _display_game_data:
		return
	_unbind_display_value_updates()
	if data:
		_display_game_data = data
		data.zone_card_changed.connect(_on_display_zone_changed)
		data.compartments_changed.connect(_request_display_value_update)
		data.game_reset.connect(_request_display_value_update)
		_request_display_value_update()

func _unbind_display_value_updates() -> void:
	if _display_game_data:
		_display_game_data.zone_card_changed.disconnect(_on_display_zone_changed)
		_display_game_data.compartments_changed.disconnect(_request_display_value_update)
		_display_game_data.game_reset.disconnect(_request_display_value_update)
		_display_game_data = null

func _on_display_zone_changed(_zone: GameZone.e, _card: CardData, _added: bool, _deferred_draw: bool) -> void:
	_request_display_value_update()

func _request_display_value_update() -> void:
	if _display_update_pending:
		return
	_display_update_pending = true
	_refresh_display_values.call_deferred()

func _refresh_display_values() -> void:
	_display_update_pending = false
	if is_inside_tree():
		_update_display_values()

func _create_display_value_badge() -> void:
	_display_value_panel = PanelContainer.new()
	_display_value_panel.name = "DisplayValueBadge"
	_display_value_panel.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	_display_value_panel.offset_left = -62.0
	_display_value_panel.offset_top = 25.0
	_display_value_panel.offset_right = -6.0
	_display_value_panel.offset_bottom = 49.0
	_display_value_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_display_value_panel.z_index = 4
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.05, 0.05, 0.05, 0.82)
	style.corner_radius_top_left = 4
	style.corner_radius_top_right = 4
	style.corner_radius_bottom_left = 4
	style.corner_radius_bottom_right = 4
	_display_value_panel.add_theme_stylebox_override("panel", style)
	_display_value_label = Label.new()
	_display_value_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_display_value_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_display_value_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_display_value_label.add_theme_font_size_override("font_size", 14)
	_display_value_label.add_theme_color_override("font_color", Color.WHITE)
	_display_value_label.add_theme_color_override("font_outline_color", Color.BLACK)
	_display_value_label.add_theme_constant_override("outline_size", 4)
	_display_value_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_display_value_panel.add_child(_display_value_label)
	background.add_child(_display_value_panel)
	_display_value_panel.hide()

func _update_display_values() -> void:
	if not is_instance_valid(_display_value_panel) or not cardData:
		return
	var data: GameData = _find_game_data()
	if not data or cardData.display_values.is_empty():
		_display_value_panel.hide()
		return
	var values: PackedStringArray = []
	for query: Dictionary in cardData.display_values:
		var value: String = data.resolve_display_value(cardData, query)
		if not value.is_empty():
			values.append("%s %s" % [query.get("Name", ""), value])
	var new_text: String = "  ".join(values)
	var changed: bool = _display_value_label.text != new_text
	_display_value_label.text = new_text
	_display_value_panel.visible = not new_text.is_empty()
	if changed:
		display_changed.emit()

func _find_game_data() -> GameData:
	var game: Game = _find_game()
	return game.game_data if game else null

func _find_game() -> Game:
	var current: Node = self
	while current:
		if current is Game:
			return current as Game
		current = current.get_parent()
	return null

func _bind_card_updates() -> void:
	if not is_inside_tree() or _observed_card == cardData:
		return
	_unbind_card_updates()
	_observed_card = cardData
	if _observed_card:
		_observed_card.dirty_data.connect(_on_card_data_changed)
		_observed_card.art_changed.connect(_on_card_data_changed)

func _unbind_card_updates() -> void:
	if _observed_card:
		_observed_card.dirty_data.disconnect(_on_card_data_changed)
		_observed_card.art_changed.disconnect(_on_card_data_changed)
		_observed_card = null

func _on_card_data_changed() -> void:
	if is_node_ready():
		update_display()

func set_card(data: CardData):
	if cardData != data:
		_finish_art_fade()
		_art_initialized = false
	cardData = data
	if is_inside_tree():
		_bind_card_updates()
		_bind_display_value_updates()
		_bind_cost_updates()
	illustration_treatments.sync_keywords(cardData.keywords if cardData else [])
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
	_update_cost_display()
	type_label.text = str(cardData.get_meta("presentation_type_label", cardData.getFullTypeString()))
	type_label.visible = not compact_art
	card_border.visible = not compact_art
	text_label.visible = text_display_context == TextDisplayContext.FULL
	small_text_background.visible = text_display_context == TextDisplayContext.COMPACT_HAND \
			and not cardData.text_box_small.strip_edges().is_empty()
	card_art.visible = not compact_art
	compact_card_art.visible = compact_art
	
	if hide_power:
		power_background.visible = false
	elif cardData.hasSubtype("Artifact") and not cardData.hasType(CardData.CardType.CREATURE):
		power_background.visible = true
		toughness_label.hide()
		stat_separator.hide()
		power_label.text = str(cardData.durability)
		power_label.add_theme_color_override("font_color", stat_color(cardData.durability, cardData.get_original_stat("durability"), Color.WHITE))
	elif cardData.hasType(CardData.CardType.SPELL):
		power_background.visible = false
	elif cardData.hasType(CardData.CardType.CREATURE):
		power_background.visible = true
		toughness_label.show()
		stat_separator.show()
		power_label.text = cardData.get_printed_stat_text("power")
		toughness_label.text = cardData.get_printed_stat_text("toughness") + (" D" + str(cardData.durability) if cardData.hasSubtype("Artifact") else "")
		power_label.add_theme_color_override("font_color", stat_color(cardData.power, cardData.get_stat_display_reference("power"), Color.WHITE))
		toughness_label.add_theme_color_override("font_color", stat_color(cardData.toughness, cardData.get_stat_display_reference("toughness"), Color.WHITE))
	else:
		power_background.visible = false
	_layout_stat_labels()
	
	illustration_treatments.sync_keywords(cardData.keywords)
	_update_art()
	
	# Process text with keyword formatting
	text_label.text = format_text_with_keywords(cardData)
	_update_display_values()
	small_text_label.text = format_text_with_keywords(cardData, true)
	display_changed.emit()

## No destination, replacement target or paid X is selected in a card view.
func get_display_cost() -> int:
	var game: Game = _find_game()
	if game:
		return game.runtime.payment.calculateActualCost(cardData)
	return cardData.goldCost

func get_display_cost_text() -> String:
	var cost: int = get_display_cost()
	if cardData.x_cost_count == 0:
		return str(cost)
	return (str(cost) if cost != 0 else "") + "X".repeat(cardData.x_cost_count)

func _update_cost_display() -> void:
	cost_label.text = get_display_cost_text()
	cost_label.add_theme_color_override("font_color", stat_color(cardData.get_original_stat("goldCost"), get_display_cost(), Color.BLACK))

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
	if text_display_context == TextDisplayContext.COMPACT_HAND:
		var width: float = power_background.size.x
		var height: float = power_background.size.y
		power_background.set_anchor(SIDE_LEFT, 1.0, true)
		power_background.set_anchor(SIDE_RIGHT, 1.0, true)
		power_background.set_anchor(SIDE_TOP, small_text_background.anchor_top, true)
		power_background.set_anchor(SIDE_BOTTOM, small_text_background.anchor_top, true)
		power_background.offset_left = -5.0 - width
		power_background.offset_right = -5.0
		power_background.offset_top = -height
		power_background.offset_bottom = 0.0
	else:
		power_background.set_anchor(SIDE_LEFT, 0.0, true)
		power_background.set_anchor(SIDE_RIGHT, 0.0, true)
		power_background.set_anchor(SIDE_TOP, 0.0, true)
		power_background.set_anchor(SIDE_BOTTOM, 0.0, true)
		power_background.position = _power_default_position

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
	illustration_treatments.apply_to(_previous_art)
	_sync_previous_art_layout()
	_set_art_fade(0.0)
	art_fade_tween = create_tween()
	art_fade_tween.tween_method(_set_art_fade, 0.0, 1.0, ART_FADE_DURATION)
	art_fade_tween.tween_callback(_finish_art_fade)

func _apply_illustration_treatments() -> void:
	illustration_treatments.apply_to(card_art)
	illustration_treatments.apply_to(compact_card_art)
	illustration_treatments.apply_to(_previous_art)
	display_changed.emit()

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
	var main_text: String = data.text_box_small if use_small_text else data.text_box
	main_text = main_text.replace("CARDNAME", data.cardName)
	var keyword_texts: Array[String] = []
	if not use_small_text:
		for keyword: String in data.keywords:
			if keyword.is_empty() or keyword in data.printed_keywords:
				continue
			var display_keyword: String = keyword.capitalize()
			if display_keyword not in keyword_texts:
				keyword_texts.append(display_keyword)
	var formatted_text: String = " ".join(keyword_texts) + "." if not keyword_texts.is_empty() else ""
	if not use_small_text:
		main_text = main_text.replace("\n", "[p]")
	
	if not main_text.is_empty():
		if not formatted_text.is_empty():
			formatted_text += "[p]"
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
