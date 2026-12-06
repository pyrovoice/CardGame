extends Node2D
class_name StatsBadgeSurface

## One cached canvas for the existing badge plane. Native labels remain API/style
## references only; moving through an overflow edge never changes this surface.
const PIXELS_PER_UNIT: float = 1000.0

var badge: MeshInstance3D
var labels: Array[Label3D] = []
var background: StandardMaterial3D
var _signature: Array = []
var _draw_labels: Array[Dictionary] = []
var _background_color: Color

func _process(_delta: float) -> void:
	sync()

func sync() -> void:
	var viewport: SubViewport = get_viewport() as SubViewport
	var world_size: Vector2 = (badge.mesh as PlaneMesh).size
	var pixels := Vector2i(maxi(1, ceili(world_size.x * PIXELS_PER_UNIT)),
		maxi(1, ceili(world_size.y * PIXELS_PER_UNIT)))
	var signature: Array = [world_size, background.albedo_color]
	var snapshots: Array[Dictionary] = []
	for label: Label3D in labels:
		# Never restore native drawing, even when clipping is disabled.
		label.layers = 0
		var font: Font = label.font if label.font else ThemeDB.fallback_font
		if not font.changed.is_connected(_on_font_changed):
			font.changed.connect(_on_font_changed)
		signature.append([label.text, font, label.font_size,
			label.pixel_size, label.outline_size, label.modulate,
			label.outline_modulate, label.position, label.offset, label.scale, label.visible])
		snapshots.append({"text": label.text, "font": font, "font_size": label.font_size,
			"pixel_size": label.pixel_size, "outline_size": label.outline_size,
			"color": label.modulate, "outline_color": label.outline_modulate,
			"position": Vector2(label.position.x, label.position.z),
			"offset": label.offset, "scale": Vector2(label.scale.x, label.scale.y),
			"visible": label.visible})
	if signature == _signature:
		return
	_signature = signature
	_draw_labels = snapshots
	_background_color = background.albedo_color
	viewport.size = pixels
	viewport.render_target_update_mode = SubViewport.UPDATE_ONCE
	queue_redraw()

func _on_font_changed() -> void:
	_signature.clear()

func _draw() -> void:
	var pixels: Vector2 = Vector2((get_viewport() as SubViewport).size)
	var density: Vector2 = pixels / (badge.mesh as PlaneMesh).size
	draw_rect(Rect2(Vector2.ZERO, pixels), _background_color)
	for state: Dictionary in _draw_labels:
		if not state["visible"] or (state["text"] as String).is_empty():
			continue
		var font: Font = state["font"]
		var font_size: int = state["font_size"]
		var text: String = state["text"]
		var scale_factor: Vector2 = density * float(state["pixel_size"]) * (state["scale"] as Vector2)
		var offset: Vector2 = state["offset"]
		var center: Vector2 = pixels / 2.0 + (state["position"] as Vector2) * density
		center += Vector2(offset.x, -offset.y) * scale_factor
		draw_set_transform(center, 0.0, scale_factor)
		var width: float = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
		var baseline := Vector2(-width / 2.0,
			font.get_ascent(font_size) - font.get_height(font_size) / 2.0)
		if int(state["outline_size"]) > 0:
			draw_string_outline(font, baseline, text, HORIZONTAL_ALIGNMENT_LEFT, -1,
				font_size, state["outline_size"], state["outline_color"])
		draw_string(font, baseline, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, state["color"])
		draw_set_transform(Vector2.ZERO)
