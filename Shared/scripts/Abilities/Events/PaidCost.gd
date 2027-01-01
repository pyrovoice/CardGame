extends RefCounted
class_name PaidCost

var _values: Dictionary = {}:
	set(value):
		if not _values.is_empty():
			push_warning("Paid costs are immutable")
			return
		_values = value

var gold: int:
	get: return _values["gold"]
	set(_value): push_warning("Paid costs are immutable")
var x: int:
	get: return _values["x"]
	set(_value): push_warning("Paid costs are immutable")
var sacrifices: Array[Dictionary]:
	get: return _values["sacrifices"].duplicate(true)
	set(_value): push_warning("Paid costs are immutable")
var replacements: Array[Dictionary]:
	get: return _values["replacements"].duplicate(true)
	set(_value): push_warning("Paid costs are immutable")
var recycled: Array[Dictionary]:
	get: return _values["recycled"].duplicate(true)
	set(_value): push_warning("Paid costs are immutable")

func _init(p_gold: int, p_x: int, p_sacrifices: Array[Dictionary],
		p_replacements: Array[Dictionary], p_recycled: Array[Dictionary]) -> void:
	var values: Dictionary = {
		"gold": p_gold, "x": p_x, "sacrifices": _freeze_entries(p_sacrifices),
		"replacements": _freeze_entries(p_replacements), "recycled": _freeze_entries(p_recycled),
	}
	values.make_read_only()
	_values = values

static func _freeze_entries(entries: Array[Dictionary]) -> Array[Dictionary]:
	var result: Array[Dictionary] = entries.duplicate(true)
	for entry: Dictionary in result:
		entry.make_read_only()
	result.make_read_only()
	return result
