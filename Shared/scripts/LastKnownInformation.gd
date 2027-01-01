extends RefCounted
class_name LastKnownInformation

## Immutable effective characteristics captured immediately before a card leaves a zone.
var _values: Dictionary = {}:
	set(value):
		if not _values.is_empty():
			_reject_mutation()
			return
		_values = value

var power: int:
	get: return _values["power"]
	set(_value): _reject_mutation()
var toughness: int:
	get: return _values["toughness"]
	set(_value): _reject_mutation()
var cost: int:
	get: return _values["cost"]
	set(_value): _reject_mutation()
var countdown: int:
	get: return _values["countdown"]
	set(_value): _reject_mutation()
var attacked_this_turn: bool:
	get: return _values["attacked_this_turn"]
	set(_value): _reject_mutation()
var card_name: String:
	get: return _values["card_name"]
	set(_value): _reject_mutation()
var is_token: bool:
	get: return _values["is_token"]
	set(_value): _reject_mutation()
var has_replace: bool:
	get: return _values["has_replace"]
	set(_value): _reject_mutation()
var casting_location: int:
	get: return _values["casting_location"]
	set(_value): _reject_mutation()
var played_by_general: bool:
	get: return _values["played_by_general"]
	set(_value): _reject_mutation()
var was_combatant: bool:
	get: return _values["was_combatant"]
	set(_value): _reject_mutation()
var types: Array[int]:
	get: return _values["types"].duplicate()
	set(_value): _reject_mutation()
var subtypes: Array[String]:
	get: return _values["subtypes"].duplicate()
	set(_value): _reject_mutation()
var keywords: Array[String]:
	get: return _values["keywords"].duplicate()
	set(_value): _reject_mutation()
var colors: Array[int]:
	get: return _values["colors"].duplicate()
	set(_value): _reject_mutation()
var zone: GameZone.e:
	get: return _values["zone"]
	set(_value): _reject_mutation()
var battlefield_zone: GameZone.e:
	get: return _values["battlefield_zone"]
	set(_value): _reject_mutation()
var location_index: int:
	get: return _values["location_index"]
	set(_value): _reject_mutation()
var player_controlled: bool:
	get: return _values["player_controlled"]
	set(_value): _reject_mutation()
var player_owned: bool:
	get: return _values["player_owned"]
	set(_value): _reject_mutation()
var lieutenant_role: String:
	get: return _values["lieutenant_role"]
	set(_value): _reject_mutation()
var zone_revision: int:
	get: return _values["zone_revision"]
	set(_value): _reject_mutation()
var combat_column: int:
	get: return _values["combat_column"]
	set(_value): _reject_mutation()
var combat_size: int:
	get: return _values["combat_size"]
	set(_value): _reject_mutation()

func _init(values: Dictionary) -> void:
	var frozen: Dictionary = values.duplicate(true)
	# Keep older snapshot producers source-compatible until all history
	# producers populate these formation fields.
	if not frozen.has("combat_column"):
		frozen["combat_column"] = -1
	if not frozen.has("combat_size"):
		frozen["combat_size"] = 1
	for key: String in ["types", "subtypes", "keywords", "colors"]:
		var entries: Array = frozen[key]
		entries.make_read_only()
	frozen.make_read_only()
	_values = frozen

func duplicate_snapshot() -> LastKnownInformation:
	return LastKnownInformation.new(_values)

func _reject_mutation() -> void:
	push_warning("LastKnownInformation snapshots are immutable")
