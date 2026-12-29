extends Node
class_name PlayerData

signal changed

const DEFAULT_UNLOCKED_ARCHETYPES: Array[String] = ["punglynd", "mamorigami"]

# Each ID matches the stem of a file in DeckData/.
var unlocked_archetypes: Array[String] = DEFAULT_UNLOCKED_ARCHETYPES.duplicate()
# Lifetime earned is never reduced by purchases.
var metadataResource: int = 5
# Derived on demand; never persisted or incremented by purchases.
var metadata_resource_spent: int:
	get:
		return MetaTrees.spent_resource(self)
# Tree and node IDs are retained even when their definitions are unavailable.
var unlocked_nodes: Dictionary = {}

func unlock_archetype(archetype_id: String) -> void:
	if archetype_id not in unlocked_archetypes:
		unlocked_archetypes.append(archetype_id)
		changed.emit()

func is_archetype_unlocked(archetype_id: String) -> bool:
	return archetype_id in unlocked_archetypes

func available_metadata_resource() -> int:
	return metadataResource - metadata_resource_spent

func is_node_unlocked(tree_id: String, node_id: String) -> bool:
	var nodes: Array = unlocked_nodes.get(tree_id, [])
	return node_id in nodes
