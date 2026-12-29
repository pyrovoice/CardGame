extends Node
class_name PlayerDataStorage

const SAVE_PATH: String = "user://player_data.json"

var player_data: PlayerData
var save_path: String = SAVE_PATH

# A failed load must never turn a later unlock into an overwrite of the save.
var _can_save: bool = false
var _skip_next_changed_save: bool = false

func _ready() -> void:
	if player_data == null:
		player_data = PlayerDataAL
	_can_save = load_data(player_data, save_path)
	player_data.changed.connect(_on_player_data_changed)

func load_data(player_data: PlayerData, path: String = SAVE_PATH) -> bool:
	var file: FileAccess = FileAccess.open(path, FileAccess.READ)
	if not file:
		var open_error: Error = FileAccess.get_open_error()
		if open_error == ERR_FILE_NOT_FOUND:
			return save_data(player_data, path)
		push_error("PlayerDataStorage: could not read %s: %s" % [path, error_string(open_error)])
		return false

	var text: String = file.get_as_text()
	var read_error: Error = file.get_error()
	file.close()
	if read_error != OK and read_error != ERR_FILE_EOF:
		push_error("PlayerDataStorage: error reading %s: %s" % [path, error_string(read_error)])
		return false

	var json: JSON = JSON.new()
	var parse_error: Error = json.parse(text)
	if parse_error != OK:
		push_error("PlayerDataStorage: JSON parse error in %s: %s" % [path, json.get_error_message()])
		return false

	var parsed: Variant = json.get_data()
	if typeof(parsed) != TYPE_DICTIONARY:
		push_error("PlayerDataStorage: expected an object in %s" % path)
		return false
	var data: Dictionary = parsed
	if typeof(data.get("unlocked_archetypes")) != TYPE_ARRAY:
		push_error("PlayerDataStorage: expected an unlocked_archetypes array in %s" % path)
		return false

	var archetypes: Array[String] = []
	for id: Variant in data["unlocked_archetypes"]:
		if typeof(id) != TYPE_STRING:
			push_error("PlayerDataStorage: expected string archetype IDs in %s" % path)
			return false
		archetypes.append(id)

	var earned: Variant = data.get("metadataResource", 5)
	# Legacy metadata_resource_spent is ignored: current node costs determine
	# spending, which may exceed lifetime earnings after definition changes.
	if not _is_nonnegative_integer(earned):
		push_error("PlayerDataStorage: invalid resource totals in %s" % path)
		return false
	var saved_nodes: Variant = data.get("unlocked_nodes", {})
	if typeof(saved_nodes) != TYPE_DICTIONARY:
		push_error("PlayerDataStorage: expected an unlocked_nodes object in %s" % path)
		return false
	var nodes: Dictionary = {}
	for tree_id: Variant in saved_nodes:
		if typeof(tree_id) != TYPE_STRING or typeof(saved_nodes[tree_id]) != TYPE_ARRAY:
			push_error("PlayerDataStorage: invalid tree data in %s" % path)
			return false
		var ids: Array = []
		for node_id: Variant in saved_nodes[tree_id]:
			if typeof(node_id) != TYPE_STRING or node_id in ids:
				push_error("PlayerDataStorage: invalid or duplicate node ID in %s" % path)
				return false
			ids.append(node_id)
		nodes[tree_id] = ids

	for default_id: String in PlayerData.DEFAULT_UNLOCKED_ARCHETYPES:
		if default_id not in archetypes:
			archetypes.append(default_id)
	player_data.unlocked_archetypes = archetypes
	player_data.metadataResource = int(earned)
	player_data.unlocked_nodes = nodes
	return true

func _on_player_data_changed() -> void:
	if _skip_next_changed_save:
		_skip_next_changed_save = false
		return
	if not _can_save:
		push_error("PlayerDataStorage: save disabled because player data could not be loaded")
		return
	save_data(player_data, save_path)

func save_current_data() -> bool:
	if not _can_save:
		push_error("PlayerDataStorage: save disabled because player data could not be loaded")
		return false
	return save_data(player_data, save_path)

func notify_saved_change() -> void:
	# Consume suppression in our handler before other listeners can make changes.
	_skip_next_changed_save = true
	player_data.changed.emit()
	_skip_next_changed_save = false

func _is_nonnegative_integer(value: Variant) -> bool:
	if typeof(value) != TYPE_INT and typeof(value) != TYPE_FLOAT:
		return false
	if typeof(value) == TYPE_INT:
		return value >= 0
	var number: float = value
	return is_finite(number) and number >= 0.0 and number < 9223372036854775808.0 and floor(number) == number

func save_data(player_data: PlayerData, path: String = SAVE_PATH) -> bool:
	var temp_path: String = path + ".tmp"
	var file: FileAccess = FileAccess.open(temp_path, FileAccess.WRITE)
	if not file:
		push_error("PlayerDataStorage: could not write %s: %s" % [temp_path, error_string(FileAccess.get_open_error())])
		return false

	var data: Dictionary = {
		"unlocked_archetypes": player_data.unlocked_archetypes,
		"metadataResource": player_data.metadataResource,
		"unlocked_nodes": player_data.unlocked_nodes,
	}
	file.store_string(JSON.stringify(data, "\t"))
	file.flush()
	var write_error: Error = file.get_error()
	file.close()
	if write_error != OK:
		push_error("PlayerDataStorage: error writing %s: %s" % [temp_path, error_string(write_error)])
		return false

	var rename_error: Error = DirAccess.rename_absolute(
		ProjectSettings.globalize_path(temp_path), ProjectSettings.globalize_path(path))
	if rename_error != OK:
		push_error("PlayerDataStorage: could not replace %s: %s" % [path, error_string(rename_error)])
		return false
	return true
