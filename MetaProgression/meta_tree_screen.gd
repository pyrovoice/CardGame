extends Control

const GRAPH = preload("res://MetaProgression/meta_tree_graph.gd")
const MENU: String = "res://MainMenu/scenes/MainMenu.tscn"

@onready var balance: Label = $Layout/Balance
@onready var tree_selector: OptionButton = $Layout/TreeSelector
@onready var message: Label = $Layout/Message
@onready var graph: GRAPH = $Layout/Scroll/Graph
@onready var reset: Button = $Layout/Reset
@onready var back: Button = $Layout/Back

var _tree_ids: Array[String] = []
# Assign both before entering the scene tree to use an isolated profile/save.
var player_data: PlayerData = PlayerDataAL
var storage: PlayerDataStorage = PlayerDataStorageAL

func _ready() -> void:
	graph.player_data = player_data
	for tree_id: String in MetaTrees.tree_ids():
		if tree_id == "common" or player_data.is_archetype_unlocked(tree_id):
			_tree_ids.append(tree_id)
			tree_selector.add_item(MetaTrees.get_tree(tree_id)["title"])
	tree_selector.item_selected.connect(_on_tree_selected)
	reset.pressed.connect(_on_reset_pressed)
	back.pressed.connect(_on_back_pressed)
	graph.node_requested.connect(_on_node_requested)
	player_data.changed.connect(_refresh)
	_refresh()

func _refresh() -> void:
	balance.text = "Available: %d   |   Lifetime earned: %d   |   Spent: %d" % [
		player_data.available_metadata_resource(), player_data.metadataResource, player_data.metadata_resource_spent]
	reset.disabled = true
	if not _tree_ids.is_empty():
		var tree_id: String = _tree_ids[tree_selector.selected]
		var nodes: Array = player_data.unlocked_nodes.get(tree_id, [])
		reset.disabled = nodes.is_empty()
		graph.show_tree(tree_id)

func _on_tree_selected(_index: int) -> void:
	message.text = ""
	_refresh()

func _on_node_requested(tree_id: String, node_id: String) -> void:
	var error: String = MetaTrees.unlock_node(player_data, storage, tree_id, node_id)
	if error.is_empty():
		message.text = "Choice unlocked and saved."
	else:
		message.text = error
		_refresh()

func _on_reset_pressed() -> void:
	if _tree_ids.is_empty():
		return
	var tree_id: String = _tree_ids[tree_selector.selected]
	var previous_balance: int = player_data.available_metadata_resource()
	var error: String = MetaTrees.reset_tree(player_data, storage, tree_id)
	if error.is_empty():
		message.text = "%s tree reset and saved. Resource returned: %d." % [
			MetaTrees.get_tree(tree_id)["title"],
			player_data.available_metadata_resource() - previous_balance]
	else:
		message.text = error
		_refresh()

func _on_back_pressed() -> void:
	var result: Error = get_tree().change_scene_to_file(MENU)
	if result != OK:
		push_error("Meta progression: could not return to menu: %s" % error_string(result))
