extends Area3D
class_name CombatSlotIndicator

var column: int

func setup(slot_column: int, width: int) -> void:
	column = slot_column
	collision_layer = 1
	collision_mask = 0
	var outline := ImmediateMesh.new()
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_color = Color(1.0, 0.85, 0.2)
	var half_width: float = (0.55 + (width - 1) * 0.6) / 2.0
	var corners: Array[Vector3] = [Vector3(-half_width, 0, -0.445),
		Vector3(half_width, 0, -0.445), Vector3(half_width, 0, 0.445),
		Vector3(-half_width, 0, 0.445)]
	outline.surface_begin(Mesh.PRIMITIVE_LINES, material)
	for index: int in range(4):
		outline.surface_add_vertex(corners[index])
		outline.surface_add_vertex(corners[(index + 1) % 4])
	outline.surface_end()
	var visual := MeshInstance3D.new()
	visual.mesh = outline
	add_child(visual)
	var collision := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(half_width * 2, 0.08, 0.89)
	collision.shape = box
	add_child(collision)
