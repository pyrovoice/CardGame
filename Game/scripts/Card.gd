extends Node3D
class_name Card

const TEXTURE_SIZE := Vector2i(792, 1068)
const LAYOUT_SIZE_SMALL := Vector2i(198, 198)
const LAYOUT_SIZE_BIG := Vector2i(198, 267)
const SURFACE_SHADER: Shader = preload("res://Assets/shaders/card_surface.gdshader")
const STATS_BADGE_SHADER: Shader = preload("res://Assets/shaders/stats_badge_surface.gdshader")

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
var _stats_badge_viewport: SubViewport
var _stats_badge_surface: StatsBadgeSurface
var pending_combat_damage: int = 0
var hand_group_hidden: bool = false
var hand_presentation_count: int = 0
var overflow_clip_exempt: bool = false
var _movement_face_up: bool = false
var _draw_visibility_revision: int = -1
var _draw_concealed: bool = false
var _hand_group_collision_layer: int = 0
var _hand_group_ray_pickable: bool = true
var _hand_group_was_visible: bool = true
var _hand_group_label: Label3D
var _hand_group_background: MeshInstance3D
var _refresh_badge: MeshInstance3D
var _refresh_label: Label3D

var cardData: CardData
var objectID

signal display_visibility_changed

static var objectUUID = -1
static func getNextID():
	objectUUID += 1
	return objectUUID

func _ready():
	# Size animations must not change the pick shape of other card instances.
	if collision_shape_3d.shape:
		collision_shape_3d.shape = collision_shape_3d.shape.duplicate()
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
	card_2d.cost_display_changed.connect(_on_card_2d_cost_display_changed)
	_hand_group_background = MeshInstance3D.new()
	var background_mesh := CylinderMesh.new()
	background_mesh.height = 0.002
	_hand_group_background.mesh = background_mesh
	var background_material := StandardMaterial3D.new()
	background_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	background_material.albedo_color = Color.WHITE
	_hand_group_background.material_override = background_material
	_hand_group_background.visible = false
	card_representation.add_child(_hand_group_background)
	_hand_group_label = Label3D.new()
	_hand_group_label.rotation.x = -PI / 2.0
	_hand_group_label.position.y = 0.003
	_hand_group_label.pixel_size = 0.001
	_hand_group_label.font_size = 48
	_hand_group_label.modulate = Color.BLACK
	_hand_group_label.outline_size = 0
	_hand_group_label.visible = false
	_hand_group_background.add_child(_hand_group_label)
	_refresh_badge = MeshInstance3D.new()
	var refresh_mesh := PlaneMesh.new()
	refresh_mesh.size = Vector2(0.45, 0.10)
	_refresh_badge.mesh = refresh_mesh
	_refresh_badge.position = Vector3(0, 0.025, 0)
	var refresh_material := StandardMaterial3D.new()
	refresh_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	refresh_material.albedo_color = Color(0.12, 0.08, 0.04)
	_refresh_badge.material_override = refresh_material
	_refresh_badge.visible = false
	card_representation.add_child(_refresh_badge)
	_refresh_label = Label3D.new()
	_refresh_label.rotation.x = -PI / 2.0
	_refresh_label.position.y = 0.003
	_refresh_label.pixel_size = 0.001
	_refresh_label.font_size = 48
	_refresh_label.outline_size = 0
	_refresh_badge.add_child(_refresh_label)
	_prepare_stats_badge_surface()
	_update_badge_positions()

func _prepare_stats_badge_surface() -> void:
	_stats_badge_viewport = SubViewport.new()
	_stats_badge_viewport.name = "StatsBadgeViewport"
	_stats_badge_viewport.transparent_bg = true
	_stats_badge_viewport.disable_3d = true
	_stats_badge_viewport.render_target_update_mode = SubViewport.UPDATE_ONCE
	add_child(_stats_badge_viewport)
	_stats_badge_surface = StatsBadgeSurface.new()
	_stats_badge_surface.badge = stats_badge
	_stats_badge_surface.labels = [power_value, stats_separator, life_value]
	_stats_badge_surface.background = stats_badge.get_surface_override_material(0) as StandardMaterial3D
	var material := ShaderMaterial.new()
	material.shader = STATS_BADGE_SHADER
	material.set_shader_parameter("card_texture", _stats_badge_viewport.get_texture())
	stats_badge.set_surface_override_material(0, material)
	_stats_badge_viewport.add_child(_stats_badge_surface)
	_stats_badge_surface.sync()

func ensure_overflow_clipper() -> void:
	if has_node("CardOverflowClip"):
		return
	var overflow_clip_script: Script = load("res://Game/scripts/CardOverflowClip.gd")
	var overflow_clip: Node = overflow_clip_script.new()
	overflow_clip.name = "CardOverflowClip"
	add_child(overflow_clip)

func set_hand_group_count(count: int) -> void:
	if not is_node_ready():
		return
	_hand_group_label.text = "x%d" % count
	_hand_group_label.visible = count > 1
	_hand_group_background.visible = count > 1
	var font: Font = _hand_group_label.font if _hand_group_label.font else ThemeDB.fallback_font
	var text_size: Vector2 = font.get_string_size(_hand_group_label.text, HORIZONTAL_ALIGNMENT_CENTER, -1, _hand_group_label.font_size) * _hand_group_label.pixel_size
	var radius: float = text_size.length() / 2.0 + 0.005
	var background_mesh: CylinderMesh = _hand_group_background.mesh as CylinderMesh
	background_mesh.top_radius = radius
	background_mesh.bottom_radius = radius
	_update_badge_positions()

func set_hand_group_hidden(hidden: bool) -> void:
	if hand_group_hidden == hidden:
		return
	var body: CollisionObject3D = get_node(".") as CollisionObject3D
	if hidden:
		_hand_group_collision_layer = body.collision_layer
		_hand_group_ray_pickable = body.input_ray_pickable
		_hand_group_was_visible = visible
		body.collision_layer = 0
		body.input_ray_pickable = false
		hide()
	else:
		body.collision_layer = _hand_group_collision_layer
		body.input_ray_pickable = _hand_group_ray_pickable
		visible = _hand_group_was_visible
	hand_group_hidden = hidden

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

func set_movement_face_up(value: bool) -> void:
	if _movement_face_up == value:
		return
	_movement_face_up = value
	if is_node_ready():
		updateDisplay()

func conceal_draw() -> void:
	if _draw_visibility_revision == cardData.zone_revision:
		return
	_draw_visibility_revision = cardData.zone_revision
	_draw_concealed = true
	if is_node_ready():
		updateDisplay()
	display_visibility_changed.emit()

func updateDisplay():
	if not cardData:
		print("  - ❌ ERROR: No cardData, returning early")
		return
	
	# Update the 2D card display with current data
	sub_viewport.size_2d_override = LAYOUT_SIZE_SMALL if is_small else LAYOUT_SIZE_BIG
	if card_2d:
		card_2d.custom_minimum_size = Vector2(sub_viewport.size_2d_override)
		card_2d.size = Vector2(sub_viewport.size_2d_override)
		card_2d.hide_cost = true
		var compact_hand: bool = is_small and GameZone.is_hand_zone(cardData.current_zone)
		card_2d.hide_power = not compact_hand and (is_small or cardData.hasType(CardData.CardType.CREATURE) or cardData.hasSubtype("Artifact"))
		card_2d.compact_art = is_small
		card_2d.text_display_context = Card2D.TextDisplayContext.FULL
		if is_small:
			card_2d.text_display_context = Card2D.TextDisplayContext.COMPACT_HAND if GameZone.is_hand_zone(cardData.current_zone) else Card2D.TextDisplayContext.COMPACT_PLAY
		card_2d.update_display()
	
	# Show/hide face-up vs face-down state
	card_cover.hide()
	card_2d.hide()
	if not is_display_face_up():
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

func _on_card_2d_cost_display_changed() -> void:
	if cardData and card_2d.cardData == cardData and is_node_ready():
		_update_cost_badge()

func _render_texture_once() -> void:
	_texture_redraw_pending = false
	if not is_inside_tree() or is_queued_for_deletion():
		return
	sub_viewport.render_target_update_mode = SubViewport.UPDATE_ONCE

func _update_badges() -> void:
	var face_up: bool = is_display_face_up()
	var in_hand: bool = GameZone.is_hand_zone(cardData.current_zone)
	var in_play: bool = GameZone.is_in_play(cardData.current_zone)
	_refresh_badge.visible = face_up and cardData.current_zone == GameZone.e.EXTRA_DECK_PLAYER \
			and cardData.is_extra_deck_slot and cardData.refresh_remaining > 0
	if _refresh_badge.visible:
		_refresh_label.text = "Used" if cardData.refresh_condition.is_empty() else "Refresh: %d" % cardData.refresh_remaining
	cost_badge.visible = face_up and in_hand
	_update_cost_badge()
	var is_artifact: bool = cardData.hasSubtype("Artifact")
	var is_creature: bool = cardData.hasType(CardData.CardType.CREATURE)
	var artifact_only: bool = is_artifact and not is_creature
	stats_badge.visible = face_up and (is_artifact or is_creature) and (in_play or (in_hand and not is_small))
	power_value.text = str(cardData.durability) if artifact_only else cardData.get_printed_stat_text("power")
	power_value.modulate = Card2D.stat_color(cardData.durability, cardData.get_original_stat("durability"), Color.WHITE) if artifact_only \
		else Card2D.stat_color(cardData.power, cardData.get_stat_display_reference("power"), Color.WHITE)
	var displayed_life: int = cardData.get_remaining_life(pending_combat_damage) if in_play else int(cardData.toughness)
	life_value.text = (str(displayed_life) if in_play else cardData.get_printed_stat_text("toughness")) + (" D" + str(cardData.durability) if is_artifact and is_creature else "")
	life_value.modulate = Card2D.stat_color(displayed_life, cardData.toughness if in_play else cardData.get_original_stat("toughness"), Color.WHITE)
	stats_separator.visible = not artifact_only
	life_value.visible = not artifact_only
	var badge_font: Font = power_value.font if power_value.font else ThemeDB.fallback_font
	var text_width: float = badge_font.get_string_size(power_value.text, HORIZONTAL_ALIGNMENT_LEFT, -1, power_value.font_size).x * power_value.pixel_size
	if stats_badge.visible:
		var power_width: float = text_width
		if artifact_only:
			power_value.position.x = 0.0
		else:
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
	_stats_badge_surface.sync()

func _update_cost_badge() -> void:
	cost_value.text = card_2d.get_display_cost_text()
	cost_value.modulate = Card2D.stat_color(cardData.get_original_stat("goldCost"), card_2d.get_display_cost(), Color(0.12, 0.08, 0.02))

func _update_badge_positions() -> void:
	if not is_node_ready():
		return
	var card_size: Vector2 = (card_representation.mesh as PlaneMesh).size
	if _hand_group_background:
		var radius: float = (_hand_group_background.mesh as CylinderMesh).top_radius
		_hand_group_background.position = Vector3(card_size.x / 2.0 - radius, 0.02, -card_size.y / 2.0 + radius - 0.1)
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
	var zone: GameZone.e = cardData.current_zone
	if _draw_concealed and zone != GameZone.e.UNKNOWN \
			and not GameZone.is_deck_zone(zone) \
			and not (GameZone.is_hand_zone(zone) and zone != GameZone.e.HAND_PLAYER):
		_draw_concealed = false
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
	_draw_concealed = false
	cardData.is_facedown = !facingUp
	cardData.dirty_data.emit()
	updateDisplay()

func is_display_face_up() -> bool:
	return not _draw_concealed and (not cardData.is_facedown or _movement_face_up)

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

func set_collision_shape_size(size: Vector3) -> void:
	var clipper: Node = get_node_or_null("CardOverflowClip")
	if clipper:
		clipper.call("set_base_collision_size", size)
	var box: BoxShape3D = collision_shape_3d.shape as BoxShape3D
	if box:
		box.size = size

## Grid cards live under CardViews, but clipping and layout belong to the grid.
func get_layout_container() -> Node:
	var grid: GridContainer3D = GridContainer3D.grid_for_card(self)
	return grid if grid else get_parent()

func is_overflow_point_visible(world_point: Vector3) -> bool:
	if hand_group_hidden:
		return false
	var container: Node = get_layout_container()
	if container and container.has_method("is_overflow_point_visible"):
		var visible_point: bool = (container as GridContainer3D).is_card_overflow_point_visible(self, world_point) \
				if container is GridContainer3D else bool(container.call("is_overflow_point_visible", world_point))
		if not visible_point:
			return false
		if container.get("overflow_window") and container is Node3D \
				and is_instance_valid(card_representation) and card_representation.mesh is PlaneMesh:
			var size: Vector2 = (card_representation.mesh as PlaneMesh).size
			var hit: Vector3 = card_representation.to_local(world_point)
			return absf(hit.x) <= size.x / 2.0 and absf(hit.z) <= size.y / 2.0
	return true

func is_overflow_fully_visible() -> bool:
	if hand_group_hidden:
		return false
	var container: Node = get_layout_container()
	if not container or not container.has_method("is_overflow_point_visible") or not container.get("overflow_window"):
		return true
	var bounds: AABB = card_representation.mesh.get_aabb()
	for index: int in range(8):
		var point: Vector3 = card_representation.to_global(bounds.get_endpoint(index))
		var visible_point: bool = (container as GridContainer3D).is_card_overflow_point_visible(self, point) \
				if container is GridContainer3D else bool(container.call("is_overflow_point_visible", point))
		if not visible_point:
			return false
	return true

## Box entry points are above the rendered plane. With a perspective ray they
## can fall across a clip edge even when the actual surface pixel is visible.
func get_overflow_ray_hit(ray_origin: Vector3, ray_direction: Vector3) -> Variant:
	var local_origin: Vector3 = card_representation.to_local(ray_origin)
	var local_direction: Vector3 = card_representation.global_basis.inverse() * ray_direction
	if is_zero_approx(local_direction.y):
		return null
	var distance: float = -local_origin.y / local_direction.y
	if distance < 0.0:
		return null
	var world_point: Vector3 = ray_origin + ray_direction * distance
	return world_point if is_overflow_point_visible(world_point) else null

# Get the current animation state
func getAnimationState() -> CardAnimator.AnimationState:
	return animator.current_state

# Check if the card is currently being animated by the game
func is_being_animated() -> bool:
	return animator.current_state == CardAnimator.AnimationState.ANIMATING

# Check if the card is under player control
func is_player_manipulated() -> bool:
	return animator.current_state == CardAnimator.AnimationState.PLAYER_CONTROLLED
