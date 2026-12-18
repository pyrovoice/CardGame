extends RefCounted
class_name MetaTrees

const COMMON = preload("res://MetaProgression/common_tree.gd")
const PUNGLYND = preload("res://MetaProgression/punglynd_tree.gd")
# Register additional independently defined trees here.
const TREES: Array[Dictionary] = [
	{"id": COMMON.ID, "title": COMMON.TITLE, "nodes": COMMON.NODES},
	{"id": PUNGLYND.ID, "title": PUNGLYND.TITLE, "nodes": PUNGLYND.NODES},
]

static func tree_ids() -> Array[String]:
	var ids: Array[String] = []
	for tree: Dictionary in TREES:
		ids.append(tree["id"])
	return ids

static func get_tree(tree_id: String) -> Dictionary:
	for tree: Dictionary in TREES:
		if tree["id"] == tree_id:
			return tree
	return {}

static func get_node_definition(tree_id: String, node_id: String) -> Dictionary:
	var tree: Dictionary = get_tree(tree_id)
	if not tree.is_empty():
		for node: Dictionary in tree["nodes"]:
			if node["id"] == node_id:
				return node
	return {}

static func can_unlock_node(player: PlayerData, tree_id: String, node_id: String) -> bool:
	var node: Dictionary = get_node_definition(tree_id, node_id)
	if node.is_empty() or (tree_id != "common" and not player.is_archetype_unlocked(tree_id)):
		return false
	if player.is_node_unlocked(tree_id, node_id) or player.available_metadata_resource() < int(node["cost"]):
		return false
	var parent: String = node["parent"]
	return parent.is_empty() or player.is_node_unlocked(tree_id, parent)

# An empty error means the purchase was committed and notified successfully.
static func unlock_node(player: PlayerData, storage: PlayerDataStorage, tree_id: String, node_id: String) -> String:
	if not can_unlock_node(player, tree_id, node_id):
		return "Cannot unlock this node: check prerequisites, archetype and available resource."
	if storage == null or storage.player_data != player:
		return "Progress storage is unavailable; nothing was spent."
	var previous_nodes: Dictionary = player.unlocked_nodes.duplicate(true)
	var previous_spent: int = player.metadata_resource_spent
	var nodes: Array = player.unlocked_nodes.get(tree_id, []).duplicate()
	nodes.append(node_id)
	player.unlocked_nodes[tree_id] = nodes
	player.metadata_resource_spent += int(get_node_definition(tree_id, node_id)["cost"])
	if not storage.save_current_data():
		player.unlocked_nodes = previous_nodes
		player.metadata_resource_spent = previous_spent
		return "Could not save progress; nothing was spent."
	storage.notify_saved_change()
	return ""

static func snapshot_tree(player: PlayerData, tree_id: String) -> Dictionary:
	var nodes: Array = player.unlocked_nodes.get(tree_id, []).duplicate()
	var location_life_bonus: int = 0
	for node_id: Variant in nodes:
		var definition: Dictionary = get_node_definition(tree_id, str(node_id))
		if not definition.is_empty():
			location_life_bonus += int(definition["life"])
	return {"tree_id": tree_id, "node_ids": nodes, "life_bonus": location_life_bonus}

static func snapshot_run(player: PlayerData, archetype_id: String) -> Dictionary:
	if archetype_id == "common" or (not archetype_id.is_empty() and not player.is_archetype_unlocked(archetype_id)):
		return {}
	return {
		"archetype_id": archetype_id,
		"common": snapshot_tree(player, "common"),
		"archetype": snapshot_tree(player, archetype_id),
	}
