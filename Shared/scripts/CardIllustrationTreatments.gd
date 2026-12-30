extends RefCounted

## Independent, multiplicative illustration tints. Keys let effects be removed
## without disturbing other treatments; fade opacity remains on self_modulate.
signal changed

const CORRUPTED_TINT: Color = Color(0.82, 0.82, 0.82)
const CORRUPTED_KEY: StringName = &"keyword:corrupted"

var _tints: Dictionary = {}

func set_tint(key: StringName, color: Color) -> void:
	# Treatments affect color only, never the artwork transition's opacity.
	var tint: Color = Color(color.r, color.g, color.b, 1.0)
	if _tints.get(key) == tint:
		return
	_tints[key] = tint
	changed.emit()

func remove_tint(key: StringName) -> void:
	if _tints.erase(key):
		changed.emit()

func sync_keywords(keywords: Array) -> void:
	var corrupted: bool = false
	for keyword: String in keywords:
		if keyword.to_lower() == "corrupted":
			corrupted = true
			break
	if corrupted:
		set_tint(CORRUPTED_KEY, CORRUPTED_TINT)
	else:
		remove_tint(CORRUPTED_KEY)

func apply_to(art: TextureRect) -> void:
	if not is_instance_valid(art):
		return
	var color: Color = Color.WHITE
	for tint: Color in _tints.values():
		color *= tint
	art.modulate = color
