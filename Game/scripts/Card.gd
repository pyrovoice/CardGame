extends Node3D
class_name Card

const TEXTURE_SIZE := Vector2i(792, 1068)
const LAYOUT_SIZE_SMALL := Vector2i(198, 198)
const LAYOUT_SIZE_BIG := Vector2i(198, 267)
const SURFACE_SHADER: Shader = preload("res://Assets/shaders/card_surface.gdshader")

@onready var card_representation: MeshInstance3D = $CardRepresentation
@onready var sub_viewport: SubViewport = $CardRepresentation/SubViewport
@onready var card_2d: Card2D = $CardRepresentation/SubViewport/Card2D
@onready var card_cover: TextureRect = $CardRepresentation/SubViewport/Control/cardCover
@onready var collision_shape_3d: CollisionShape3D = $CollisionShape3D
@onready var highlight_mesh: MeshInstance3D = $CardRepresentation/outline
@onready var animator: CardAnimator = $CardAnimator
@onready var cost_badge: MeshInstance3D = $CardRepresentation/CostBadge
@onready var cost_value: Label3D = $CardRepresentation/CostBadge/Value
@onready var stats_badge: MeshInstance3D = $CardRepresentation/StatsBadge
@onready var power_value: Label3D = $CardRepresentation/StatsBadge/Value
@onready var stats_separator: Label3D = $CardRepresentation/StatsBadge/Separator
@onready var life_value: Label3D = $CardRepresentation/StatsBadge/Life

# Card size state
var is_small: bool = false
var _texture_redraw_pending: bool = false
var pending_combat_damage: int = 0

var cardData: CardData
var objectID

static var objectUUID = -1
static func getNextID():
	objectUUID += 1
	return objectUUID

func _ready():
	if sub_viewport and card_representation:
		sub_viewport.size = TEXTURE_SIZE
		sub_viewport.size_2d_override_stretch = true
		var material := ShaderMaterial.new()
		material.shader = SURFACE_SHADER
		material.set_shader_parameter("card_texture", sub_viewport.get_texture())
		card_representation.set_surface_override_material(0, material)
	card_representation.mesh.changed.connect(_update_badge_positions)
	sub_viewport.size_changed.connect(_update_badge_positions)
	card_2d.card_art.resized.connect(_update_badge_positions)
	card_2d.display_changed.connect(_request_texture_redraw)

func setData(_cardData: CardData) -> void:
	if !_cardData:
		push_error("Card data is null")
		return
	cardData = _cardData
	objectID = getNextID()
	# Connect to CardData signal to update display when data changes
	cardData.dirty_data.connect(_on_card_data_changed)
	cardData.command_state_changed.connect(_on_card_data_changed)

	if is_node_ready():
		# Already ready, apply immediately
		card_2d.set_card(cardData)
		updateDisplay()
	else:
		# Defer display setup until _ready() has run and @onready vars are initialized
		ready.connect(func():
			card_2d.set_card(cardData)
			updateDisplay()
		, CONNECT_ONE_SHOT)

func updateDisplay():
	if not cardData:
		print("  - ❌ ERROR: No cardData, returning early")
		return
	
	# Update the 2D card display with current data
	sub_viewport.size_2d_override = LAYOUT_SIZE_SMALL if is_small else LAYOUT_SIZE_BIG
	if card_2d:
		card_2d.hide_cost = true
		card_2d.hide_power = is_small or cardData.hasType(CardData.CardType.CREATURE)
		card_2d.compact_art = is_small
		card_2d.update_display()
	
	# Show/hide face-up vs face-down state
	card_cover.hide()
	card_2d.hide()
	if cardData.is_facedown:
		card_cover.show()
	else:
		card_2d.show()
	_update_badges()
	_request_texture_redraw()

func _request_texture_redraw() -> void:
	if _texture_redraw_pending:
		return
	_texture_redraw_pending = true
	_render_texture_once.call_deferred()

func _render_texture_once() -> void:
	_texture_redraw_pending = false
	if not is_inside_tree() or is_queued_for_deletion():
		return
	sub_viewport.render_target_update_mode = SubViewport.UPDATE_ONCE

func _update_badges() -> void:
	var face_up: bool = not cardData.is_facedown
	var in_hand: bool = GameZone.is_hand_zone(cardData.current_zone)
	var in_play: bool = GameZone.is_in_play(cardData.current_zone)
	cost_badge.visible = face_up and in_hand
	cost_value.text = str(cardData.goldCost)
	cost_value.modulate = Card2D.stat_color(cardData.get_original_stat("goldCost"), cardData.goldCost, Color(0.12, 0.08, 0.02))
	stats_badge.visible = face_up and cardData.hasType(CardData.CardType.CREATURE) and (in_play or (in_hand and not is_small))
	power_value.text = str(cardData.power)
	power_value.modulate = Card2D.stat_color(cardData.power, cardData.get_original_stat("power"), Color.WHITE)
	var displayed_life: int = cardData.get_remaining_life(pending_combat_damage) if in_play else int(cardData.toughness)
	life_value.text = str(displayed_life)
	life_value.modulate = Card2D.stat_color(displayed_life, cardData.toughness if in_play else cardData.get_original_stat("toughness"), Color.WHITE)
	stats_separator.visible = true
	life_value.visible = true
	var badge_font: Font = power_value.font if power_value.font else ThemeDB.fallback_font
	var text_width: float = badge_font.get_string_size(power_value.text, HORIZONTAL_ALIGNMENT_LEFT, -1, power_value.font_size).x * power_value.pixel_size
	if stats_badge.visible:
		var power_width: float = text_width
		var separator_width: float = badge_font.get_string_size(stats_separator.text, HORIZONTAL_ALIGNMENT_LEFT, -1, stats_separator.font_size).x * stats_separator.pixel_size
		var life_width: float = badge_font.get_string_size(life_value.text, HORIZONTAL_ALIGNMENT_LEFT, -1, life_value.font_size).x * life_value.pixel_size
		text_width += separator_width + life_width
		power_value.position.x = -text_width / 2.0 + power_width / 2.0
		stats_separator.position.x = -text_width / 2.0 + power_width + separator_width / 2.0
		life_value.position.x = text_width / 2.0 - life_width / 2.0
	else:
		power_value.position.x = 0.0
	var badge_mesh: PlaneMesh = stats_badge.mesh as PlaneMesh
	badge_mesh.size.x = maxf(0.32 if in_play else 0.16, text_width + 0.04)
	_update_badge_positions()

func _update_badge_positions() -> void:
	if not is_node_ready():
		return
	var card_size: Vector2 = (card_representation.mesh as PlaneMesh).size
	cost_badge.position = Vector3(-card_size.x / 2.0 + 0.025, 0.02, -card_size.y / 2.0 - 0.035)
	var badge_size: Vector2 = (stats_badge.mesh as PlaneMesh).size
	var corner: Vector2 = card_size / 2.0
	if not is_small and cardData and GameZone.is_hand_zone(cardData.current_zone):
		var art_corner: Vector2 = card_2d.card_art.get_global_rect().end
		corner = (art_corner / Vector2(sub_viewport.size_2d_override) - Vector2(0.5, 0.5)) * card_size
	stats_badge.position = Vector3(corner.x - badge_size.x / 2.0 - 0.01, 0.02, corner.y - badge_size.y / 2.0 - 0.01)

func describe() -> String:
	return objectID + cardData.describe()

func getPower():
	return cardData.power

func getDamage():
	return cardData.damage
	
func receiveDamage(v: int):
	var game_node = _find_game_node()
	if not game_node:
		push_error("Card.receiveDamage: card is not attached to a game")
		return
	var event_script = load("res://Shared/scripts/Abilities/Events/GameEvent.gd")
	await game_node.event_resolver.resolve(event_script.new(EffectType.Type.DEAL_DAMAGE, {"Targets": [cardData], "NumDamage": v, "Cause": "System"}, null), game_node)

func _find_game_node() -> Node:
	"""Find the Game node by traversing up the tree"""
	var current = self
	while current:
		if current is Game:
			return current
		current = current.get_parent()
	return null

func highlight(_enabled: bool):
	"""Enable or disable the hover highlight effect - DISABLED: using different hover system"""
	# No longer using outline highlights for hover
	pass

func _on_card_data_changed():
	"""Called when CardData types or subtypes change"""
	if is_node_ready():
		updateDisplay()



func set_outline_color(color: Color):
	"""Set the color of the outline mesh"""
	if not highlight_mesh:
		return
	
	# Get or create material for the outline
	var material = highlight_mesh.get_surface_override_material(0)
	if not material:
		material = StandardMaterial3D.new()
		material.flags_unshaded = true
		material.flags_do_not_receive_shadows = true
		material.flags_transparent = true
		material.no_depth_test = true  # Make sure outline shows on top
		highlight_mesh.set_surface_override_material(0, material)
	
	# Set the outline color
	material.albedo_color = color



# Update highlight mesh to match card dimensions
func update_highlight_mesh_size(card_height: float):
	if not highlight_mesh or not highlight_mesh.mesh:
		return
	
	# Get the current mesh
	var mesh = highlight_mesh.mesh as ArrayMesh
	if not mesh:
		return
	
	# Calculate scale factor based on card height
	var scale_factor = card_height / 0.89  # 0.89 is the default big card height
	
	# Option 1: Simple scaling (recommended)
	highlight_mesh.scale = Vector3(1.0, scale_factor, 1.0)

func setFlip(facingUp: bool):
	cardData.is_facedown = !facingUp
	cardData.dirty_data.emit()
	updateDisplay()

func setPositionWithoutMovingRepresentation(newPos: Vector3, isGlobal = false):
	var representationPosBefore = card_representation.global_position
	
	if isGlobal:
		global_position = newPos
	else:
		position = newPos
	
	# Don't restore position if card is being dragged by player
	if animator and animator.is_being_dragged():
		return
	
	card_representation.global_position = representationPosBefore

# Get the animator component for direct animation control
func getAnimator() -> CardAnimator:
	return animator

# Get the current animation state
func getAnimationState() -> CardAnimator.AnimationState:
	return animator.current_state

# Check if the card is currently being animated by the game
func is_being_animated() -> bool:
	return animator.current_state == CardAnimator.AnimationState.ANIMATING

# Check if the card is under player control
func is_player_manipulated() -> bool:
	return animator.current_state == CardAnimator.AnimationState.PLAYER_CONTROLLED
