extends Area3D
class_name CombatSlotIndicator

var column: int
var slot_width: int = 1
var is_drag_preview: bool = false
var is_unopposed: bool = false
var _visual: MeshInstance3D
var _clip_material: ShaderMaterial

func setup(slot_column: int, width: int) -> void:
	column = slot_column
	slot_width = maxi(1, width)
	collision_layer = 1
	collision_mask = 0
	var outline := ImmediateMesh.new()
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_color = Color(0.35, 0.8, 1.0, 0.55)
	var half_width: float = (0.55 + (width - 1) * 0.6) / 2.0
	var corners: Array[Vector3] = [Vector3(-half_width, 0, -0.445),
		Vector3(half_width, 0, -0.445), Vector3(half_width, 0, 0.445),
		Vector3(-half_width, 0, 0.445)]
	outline.surface_begin(Mesh.PRIMITIVE_LINES, material)
	for index: int in range(4):
		outline.surface_add_vertex(corners[index])
		outline.surface_add_vertex(corners[(index + 1) % 4])
	outline.surface_end()
	_visual = MeshInstance3D.new()
	_visual.mesh = outline
	add_child(_visual)
	var collision := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(half_width * 2, 0.08, 0.89)
	collision.shape = box
	add_child(collision)

func configure_drag_preview(unopposed: bool) -> void:
	is_drag_preview = true
	is_unopposed = unopposed
	var plane: PlaneMesh = PlaneMesh.new()
	plane.size = Vector2(0.55 + (slot_width - 1) * 0.6 + 0.12, 1.01)
	_visual.mesh = plane
	_clip_material = ShaderMaterial.new()
	_clip_material.shader = preload("res://Assets/shaders/combat_slot_glow.gdshader")
	_clip_material.set_shader_parameter("unopposed", unopposed)
	_clip_material.set_shader_parameter("rectangle_size", plane.size - Vector2.ONE * 0.12)
	_visual.material_override = _clip_material
	set_targeted(false)

func set_targeted(targeted: bool) -> void:
	if is_drag_preview and is_instance_valid(_visual):
		_visual.visible = targeted

func get_overflow_end_column() -> int:
	return column + slot_width

func is_overflow_point_visible(world_point: Vector3) -> bool:
	var grid: GridContainer3D = get_parent() as GridContainer3D
	return not grid or grid.is_overflow_point_visible(world_point)

func _process(_delta: float) -> void:
	update_overflow()

func update_overflow() -> void:
	var grid: GridContainer3D = get_parent() as GridContainer3D
	if is_drag_preview and _clip_material:
		_clip_material.set_shader_parameter("clip_enabled", grid != null and grid.overflow_window != null)
	if not grid or not grid.overflow_window or not is_instance_valid(_visual):
		return
	position.x = (column + (slot_width - 1) / 2.0 - grid.overflow_window.visual_offset) * grid.spacing
	position.z = 0.0
	if not _clip_material:
		_clip_material = ShaderMaterial.new()
		_clip_material.shader = load("res://Assets/shaders/card_overflow_color.gdshader")
		_clip_material.set_shader_parameter("tint", Color(0.35, 0.8, 1.0, 0.55))
		_visual.material_override = _clip_material
	var bounds: Vector2 = grid.get_overflow_bounds()
	var normal: Vector3 = (grid.global_basis.inverse().transposed() * Vector3.RIGHT).normalized()
	_clip_material.set_shader_parameter("overflow_normal", normal)
	_clip_material.set_shader_parameter("overflow_min", grid.to_global(Vector3(bounds.x, 0.0, 0.0)).dot(normal))
	_clip_material.set_shader_parameter("overflow_max", grid.to_global(Vector3(bounds.y, 0.0, 0.0)).dot(normal))
