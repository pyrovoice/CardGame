extends Node3D
class_name DropTargetIndicator

enum Shape { RECTANGLE, ELLIPSE }

@export var shape: Shape = Shape.RECTANGLE
@export var size: Vector2 = Vector2(0.6, 0.95)
@export var follow_quad: NodePath
@export var tint: Color = Color(0.35, 0.8, 1.0, 0.55)
@export var fade_duration: float = 0.16

const HALO_SHADER: Shader = preload("res://Game/scripts/drop_target_indicator.gdshader")

var targeted: bool = false
var _mesh: MeshInstance3D
var _plane: PlaneMesh
var _material: ShaderMaterial
var _fade: Tween
var _opacity: float = 0.0
var _quad: MeshInstance3D

func _ready() -> void:
	_quad = get_node_or_null(follow_quad) as MeshInstance3D if not follow_quad.is_empty() else null
	_plane = PlaneMesh.new()
	_material = ShaderMaterial.new()
	_material.shader = HALO_SHADER
	_material.set_shader_parameter("tint", tint)
	_material.set_shader_parameter("ellipse", shape == Shape.ELLIPSE)
	_material.set_shader_parameter("opacity", 0.0)
	_mesh = MeshInstance3D.new()
	_mesh.mesh = _plane
	_mesh.material_override = _material
	_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_mesh.visible = false
	add_child(_mesh)
	_refresh_size()
	set_process(false)

func _process(_delta: float) -> void:
	if targeted or _opacity > 0.0:
		_refresh_size()

func _refresh_size() -> void:
	if is_instance_valid(_quad) and _quad.mesh is QuadMesh:
		_plane.size = (_quad.mesh as QuadMesh).size
	elif get_parent() is GridContainer3D:
		var grid: GridContainer3D = get_parent() as GridContainer3D
		var row_width: float = grid.get_overflow_width()
		if row_width <= 0.0:
			row_width = float(grid.grid_size_x) * grid.spacing
		_plane.size = Vector2(row_width, maxf(grid.spacing, 0.95))
		position.x = row_width / 2.0 - grid.spacing / 2.0
	else:
		_plane.size = size

func set_targeted(active: bool) -> void:
	if targeted == active:
		return
	targeted = active
	if _fade and _fade.is_valid():
		_fade.kill()
	if not is_inside_tree():
		return
	_mesh.visible = true
	set_process(true)
	_fade = create_tween()
	_fade.tween_method(_set_opacity, _opacity, 1.0 if active else 0.0, fade_duration)
	_fade.tween_callback(_finish_fade)

func _set_opacity(value: float) -> void:
	_opacity = value
	_material.set_shader_parameter("opacity", value)

func _finish_fade() -> void:
	if not targeted:
		_mesh.visible = false
		set_process(false)
