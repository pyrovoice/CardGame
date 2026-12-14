extends Node
class_name CardOverflowClip

## Clips the card's independent 3D surfaces against its container's visual window.
## Label3D cannot use a custom material: labels crossing an edge are mirrored
## into a clipped quad. Stats are already composed into their persistent surface.
const COLOR_SHADER: Shader = preload("res://Assets/shaders/card_overflow_color.gdshader")
const OUTLINE_SHADER: Shader = preload("res://Assets/shaders/card_overflow_outline.gdshader")
const TEXTURE_SHADER: Shader = preload("res://Assets/shaders/card_surface.gdshader")

var card: Card
var _mesh_state: Dictionary[MeshInstance3D, Dictionary] = {}
var _label_state: Dictionary[int, Dictionary] = {}
var _active: bool = false
var _following_collision: bool = false
var _base_collision_shape: Shape3D
var _overflow_collision_shape: Shape3D
var _base_collision_transform: Transform3D

func _ready() -> void:
	card = get_parent() as Card

func _process(_delta: float) -> void:
	if not is_instance_valid(card) or not card.is_node_ready():
		return
	var container: Node3D = card.get_layout_container() as Node3D
	var bounds: Vector2 = Vector2(-INF, INF)
	if container is CardHand and (container as CardHand).overflow_window:
		bounds = (container as CardHand).get_overflow_bounds()
	elif container is GridContainer3D and (container as GridContainer3D).overflow_window:
		container = (container as GridContainer3D).get_card_overflow_reference(card)
		bounds = (container as GridContainer3D).get_overflow_bounds()
	else:
		if _active:
			_restore()
		_stop_following_collision()
		return
	# The body is a logical slot while the mesh animates independently. Picking
	# must follow the actual rendered card, not the old slot.
	if not _following_collision:
		_base_collision_shape = card.collision_shape_3d.shape
		_base_collision_transform = card.collision_shape_3d.transform
		if _base_collision_shape:
			_overflow_collision_shape = _base_collision_shape.duplicate() as Shape3D
			card.collision_shape_3d.shape = _overflow_collision_shape
		_following_collision = true
	if not card.collision_shape_3d.transform.is_equal_approx(card.card_representation.transform):
		card.collision_shape_3d.transform = card.card_representation.transform
	var box: BoxShape3D = card.collision_shape_3d.shape as BoxShape3D
	var plane: PlaneMesh = card.card_representation.mesh as PlaneMesh
	if box and plane:
		var pick_size := Vector3(plane.size.x, box.size.y, plane.size.y)
		if not box.size.is_equal_approx(pick_size):
			box.size = pick_size
	var detached: bool = card.getAnimator().is_detached_overflow_presentation()
	if detached:
		var game: Game = card._find_game_node() as Game
		if game and game.interactions.current() \
				and game.interactions.current().kind == InteractionCoordinator.Kind.SELECTION:
			# Selectable targets stay clipped even if an earlier animation is settling.
			detached = false
	if card.overflow_clip_exempt or detached:
		if _active:
			_restore()
		return
	var normal: Vector3 = (container.global_basis.inverse().transposed() * Vector3.RIGHT).normalized()
	var minimum: float = container.to_global(Vector3(bounds.x, 0.0, 0.0)).dot(normal)
	var maximum: float = container.to_global(Vector3(bounds.y, 0.0, 0.0)).dot(normal)
	_active = true
	var surface: ShaderMaterial = card.card_representation.get_surface_override_material(0) as ShaderMaterial
	if surface:
		_set_planes(surface, normal, minimum, maximum)
		surface.set_shader_parameter("overflow_clip_enabled", true)
	var meshes: Array[MeshInstance3D] = []
	var labels: Array[Label3D] = []
	_collect_visuals(card.card_representation, meshes, labels)
	for mesh: MeshInstance3D in meshes:
		if mesh == card.stats_badge:
			var badge_material: ShaderMaterial = mesh.get_surface_override_material(0) as ShaderMaterial
			_set_planes(badge_material, normal, minimum, maximum)
			badge_material.set_shader_parameter("overflow_clip_enabled", true)
		elif mesh != card.card_representation:
			_clip_mesh(mesh, normal, minimum, maximum)
	for label: Label3D in labels:
		if label == card.power_value or label == card.stats_separator or label == card.life_value:
			continue
		_clip_label(label, normal, minimum, maximum)
	_remove_stale_labels(labels)

func set_base_collision_size(size: Vector3) -> void:
	if _following_collision and _base_collision_shape is BoxShape3D:
		(_base_collision_shape as BoxShape3D).size = size

func _stop_following_collision() -> void:
	if not _following_collision:
		return
	card.collision_shape_3d.transform = _base_collision_transform
	if card.collision_shape_3d.shape == _overflow_collision_shape:
		card.collision_shape_3d.shape = _base_collision_shape
	_base_collision_shape = null
	_overflow_collision_shape = null
	_following_collision = false

func _exit_tree() -> void:
	if not is_instance_valid(card) or not is_instance_valid(card.collision_shape_3d):
		return
	if _active:
		_restore()
	_stop_following_collision()

func _collect_visuals(node: Node, meshes: Array[MeshInstance3D], labels: Array[Label3D]) -> void:
	if node is SubViewport:
		return
	if node is MeshInstance3D and not node.has_meta("overflow_label_proxy"):
		meshes.append(node as MeshInstance3D)
	elif node is Label3D:
		labels.append(node as Label3D)
	for child: Node in node.get_children():
		_collect_visuals(child, meshes, labels)

func _set_planes(material: ShaderMaterial, normal: Vector3, minimum: float, maximum: float) -> void:
	material.set_shader_parameter("overflow_normal", normal)
	material.set_shader_parameter("overflow_min", minimum)
	material.set_shader_parameter("overflow_max", maximum)

func _clip_mesh(mesh: MeshInstance3D, normal: Vector3, minimum: float, maximum: float) -> void:
	var source: Material = null
	if _mesh_state.has(mesh):
		source = _mesh_state[mesh]["source"]
	else:
		source = mesh.material_override
		if not source:
			source = mesh.get_surface_override_material(0)
		if not source and mesh.mesh and mesh.mesh.get_surface_count() > 0:
			source = mesh.mesh.surface_get_material(0)
	if _mesh_fully_inside(mesh, source, normal, minimum, maximum):
		if _mesh_state.has(mesh):
			mesh.material_override = _mesh_state[mesh]["original"]
			_mesh_state.erase(mesh)
		return
	if not _mesh_state.has(mesh):
		var clip_material := ShaderMaterial.new()
		clip_material.shader = OUTLINE_SHADER if mesh == card.highlight_mesh else COLOR_SHADER
		_mesh_state[mesh] = {"original": mesh.material_override, "source": source, "material": clip_material}
		mesh.material_override = clip_material
	var state: Dictionary = _mesh_state[mesh]
	var material: ShaderMaterial = state["material"]
	if source is StandardMaterial3D:
		material.set_shader_parameter("tint", (source as StandardMaterial3D).albedo_color)
	_set_planes(material, normal, minimum, maximum)

func _mesh_fully_inside(mesh: MeshInstance3D, source: Material, normal: Vector3, minimum: float, maximum: float) -> bool:
	if not mesh.mesh:
		return true
	var bounds: AABB = mesh.mesh.get_aabb()
	if source is BaseMaterial3D and (source as BaseMaterial3D).grow:
		bounds = bounds.grow(maxf(0.0, (source as BaseMaterial3D).grow_amount))
	for index: int in range(8):
		var coordinate: float = mesh.to_global(bounds.get_endpoint(index)).dot(normal)
		if coordinate < minimum or coordinate > maximum:
			return false
	return true

func _clip_label(label: Label3D, normal: Vector3, minimum: float, maximum: float) -> void:
	var font: Font = label.font if label.font else ThemeDB.fallback_font
	var padding: int = label.outline_size + 4
	var measured: Vector2 = font.get_string_size(label.text, HORIZONTAL_ALIGNMENT_CENTER, -1, label.font_size)
	var pixels := Vector2i(maxi(1, ceili(measured.x) + 2 * padding),
		maxi(1, ceili(measured.y) + 2 * padding))
	var size: Vector2 = Vector2(pixels) * label.pixel_size
	var lower: float = INF
	var upper: float = -INF
	for x: float in [-size.x / 2.0, size.x / 2.0]:
		for y: float in [-size.y / 2.0, size.y / 2.0]:
			var coordinate: float = label.to_global(Vector3(x, y, 0.0)).dot(normal)
			lower = minf(lower, coordinate)
			upper = maxf(upper, coordinate)
	var inside: bool = lower >= minimum and upper <= maximum
	if inside:
		_restore_label(label)
		return
	var label_id: int = label.get_instance_id()
	if not _label_state.has(label_id):
		_label_state[label_id] = {"layers": label.layers, "label": weakref(label)}
	var state: Dictionary = _label_state[label_id]
	label.layers = 0
	var overlaps: bool = upper >= minimum and lower <= maximum
	if not overlaps or not label.visible or label.text.is_empty():
		if state.has("quad"):
			(state["quad"] as MeshInstance3D).hide()
		return
	if not state.has("quad"):
		_create_label_proxy(label, state)
	var viewport: SubViewport = state["viewport"]
	var control: Label = state["control"]
	var quad: MeshInstance3D = state["quad"]
	var signature: Array = [label.text, font, label.font_size, label.outline_size,
		label.modulate, label.outline_modulate, pixels]
	if state.get("signature", []) != signature:
		viewport.size = pixels
		control.size = Vector2(pixels)
		control.text = label.text
		control.add_theme_font_override("font", font)
		control.add_theme_font_size_override("font_size", label.font_size)
		control.add_theme_font_size_override("outline_size", label.outline_size)
		control.add_theme_color_override("font_color", label.modulate)
		control.add_theme_color_override("font_outline_color", label.outline_modulate)
		viewport.render_target_update_mode = SubViewport.UPDATE_ONCE
		state["signature"] = signature
	(quad.mesh as QuadMesh).size = size
	quad.transform = label.transform
	quad.layers = state["layers"]
	quad.visible = true
	var material: ShaderMaterial = quad.material_override as ShaderMaterial
	_set_planes(material, normal, minimum, maximum)

func _create_label_proxy(label: Label3D, state: Dictionary) -> void:
	var viewport := SubViewport.new()
	viewport.transparent_bg = true
	viewport.disable_3d = true
	viewport.render_target_update_mode = SubViewport.UPDATE_ONCE
	add_child(viewport)
	var control := Label.new()
	control.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	control.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	control.mouse_filter = Control.MOUSE_FILTER_IGNORE
	viewport.add_child(control)
	var quad := MeshInstance3D.new()
	quad.set_meta("overflow_label_proxy", true)
	quad.mesh = QuadMesh.new()
	var material := ShaderMaterial.new()
	material.shader = TEXTURE_SHADER
	material.set_shader_parameter("card_texture", viewport.get_texture())
	material.set_shader_parameter("overflow_clip_enabled", true)
	quad.material_override = material
	label.get_parent().add_child(quad)
	state["viewport"] = viewport
	state["control"] = control
	state["quad"] = quad

func _restore_label(label: Label3D) -> void:
	var label_id: int = label.get_instance_id()
	if not _label_state.has(label_id):
		return
	var state: Dictionary = _label_state[label_id]
	label.layers = state["layers"]
	_free_label_proxy(state)
	_label_state.erase(label_id)

func _free_label_proxy(state: Dictionary) -> void:
	if state.has("quad") and is_instance_valid(state["quad"]):
		(state["quad"] as MeshInstance3D).queue_free()
	if state.has("viewport") and is_instance_valid(state["viewport"]):
		(state["viewport"] as SubViewport).queue_free()

func _remove_stale_labels(labels: Array[Label3D]) -> void:
	for label_id: int in _label_state.keys():
		var state: Dictionary = _label_state[label_id]
		var label: Label3D = (state["label"] as WeakRef).get_ref() as Label3D
		if is_instance_valid(label) and label in labels:
			continue
		if is_instance_valid(label):
			_restore_label(label)
		else:
			_free_label_proxy(state)
			_label_state.erase(label_id)

func _restore() -> void:
	_active = false
	var surface: ShaderMaterial = card.card_representation.get_surface_override_material(0) as ShaderMaterial
	if surface:
		surface.set_shader_parameter("overflow_clip_enabled", false)
	var badge_material: ShaderMaterial = card.stats_badge.get_surface_override_material(0) as ShaderMaterial
	if badge_material:
		badge_material.set_shader_parameter("overflow_clip_enabled", false)
	for mesh: MeshInstance3D in _mesh_state:
		if is_instance_valid(mesh):
			mesh.material_override = _mesh_state[mesh]["original"]
	_mesh_state.clear()
	for label_id: int in _label_state.keys():
		var state: Dictionary = _label_state[label_id]
		var label: Label3D = (state["label"] as WeakRef).get_ref() as Label3D
		if is_instance_valid(label):
			_restore_label(label)
		else:
			_free_label_proxy(state)
			_label_state.erase(label_id)
