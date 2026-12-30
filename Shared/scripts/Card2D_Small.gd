extends Control
class_name Card2D_Small

const IllustrationTreatments = preload("res://Shared/scripts/CardIllustrationTreatments.gd")

@onready var background: NinePatchRect = $Background
@onready var card_name: Label = $Background/CardName
@onready var card_art: TextureRect = $Background/CardArt
@onready var power_label: Label = $Background/powerBackground/PowerLabel
@onready var damage_label: Label = $Background/bgc/damageLabel
@onready var bgc: NinePatchRect = $Background/bgc

var card: Card
var illustration_treatments: IllustrationTreatments = IllustrationTreatments.new()
var _observed_card: CardData

signal card_clicked(card: Card2D_Small)

func _ready():
	# Connect click signal
	gui_input.connect(_on_gui_input)
	illustration_treatments.changed.connect(_apply_illustration_treatments)
	_apply_illustration_treatments()
	update_display()

func _enter_tree() -> void:
	_bind_card_updates()
	if is_node_ready():
		update_display()

func _exit_tree() -> void:
	_unbind_card_updates()

func set_card(data: Card):
	card = data
	_bind_card_updates()
	if not is_instance_valid(card) or not card.cardData:
		illustration_treatments.sync_keywords([])
	if is_node_ready():
		update_display()

func _bind_card_updates() -> void:
	var data: CardData = card.cardData if is_instance_valid(card) else null
	if not is_inside_tree() or data == _observed_card:
		return
	_unbind_card_updates()
	_observed_card = data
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

func _apply_illustration_treatments() -> void:
	illustration_treatments.apply_to(card_art)

func update_display():
	
	if not is_instance_valid(card) or not card.cardData:
		return

	illustration_treatments.sync_keywords(card.cardData.keywords)
	
	# Check if UI elements exist
	if not card.cardData.cardName:
		print("  - ❌ ERROR: card_name is null!")
	else:
		card_name.text = card.cardData.cardName
		
	if not power_label:
		print("  - ❌ ERROR: power_label is null!")
	else:
		power_label.text = "%d/%d" % [card.cardData.power, card.cardData.toughness]
	
	if card_art:
		card_art.texture = card.cardData.getArt()
	else:
		print("  - ❌ ERROR: card_art is null!")
		
	if card.cardData.damage > 0:
		bgc.show()
		damage_label.text = str(card.cardData.damage)
	else:
		bgc.hide()

func _on_gui_input(event: InputEvent):
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		card_clicked.emit(self)

func _on_mouse_entered():
	modulate = Color(1.1, 1.1, 1.1)

func _on_mouse_exited():
	modulate = Color.WHITE
