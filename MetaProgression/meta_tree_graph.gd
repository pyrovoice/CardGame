extends Control

signal node_requested(tree_id: String, node_id: String)

const NODE_SIZE: Vector2 = Vector2(240, 90)
const PADDING: Vector2 = Vector2(20, 10)

var player_data: PlayerData = PlayerDataAL
var _tree_id: String = ""
var _nodes: Array = []
var _positions: Dictionary = {}

func show_tree(tree_id: String) -> void:
	_tree_id = tree_id
	_nodes = []
	_positions.clear()
	custom_minimum_size = Vector2.ZERO
	queue_redraw()
	for child: Node in get_children():
		remove_child(child)
		child.queue_free()
	var tree: Dictionary = MetaTrees.get_tree(tree_id)
	if tree.is_empty():
		return
	_nodes = tree["nodes"]
	var minimum: Vector2 = Vector2.ZERO
	var maximum: Vector2 = Vector2.ZERO
	for node: Dictionary in _nodes:
		var node_pos: Vector2 = node["position"]
		minimum = minimum.min(node_pos)
		maximum = maximum.max(node_pos + NODE_SIZE)
	var offset: Vector2 = -minimum
	custom_minimum_size = maximum - minimum + PADDING
	for node: Dictionary in _nodes:
		var node_pos: Vector2 = node["position"]
		_positions[node["id"]] = node_pos + offset
		_add_node(node, node_pos + offset)
	queue_redraw()

func _add_node(node: Dictionary, node_pos: Vector2) -> void:
	var node_id: String = node["id"]
	var parent: String = node["parent"]
	var unlocked: bool = player_data.is_node_unlocked(_tree_id, node_id)
	var visible_details: bool = unlocked or parent.is_empty() or player_data.is_node_unlocked(_tree_id, parent)
	var button: Button = Button.new()
	button.position = node_pos
	button.size = NODE_SIZE
	if visible_details:
		var status: String = "Unlocked" if unlocked else "Unlock" if MetaTrees.can_unlock_node(player_data, _tree_id, node_id) else "Need resource"
		button.text = "%s\n+%d player location base life\nCost: %d | %s" % [node["name"], node["life"], node["cost"], status]
		button.tooltip_text = button.text
		button.disabled = not MetaTrees.can_unlock_node(player_data, _tree_id, node_id)
	else:
		button.text = "???\nLocked"
		button.tooltip_text = "Unlock the previous node to reveal this choice."
		button.disabled = true
	button.pressed.connect(_on_node_pressed.bind(node_id))
	add_child(button)

func _on_node_pressed(node_id: String) -> void:
	node_requested.emit(_tree_id, node_id)

func _draw() -> void:
	var color: Color = Color(0.7, 0.8, 0.9)
	for node: Dictionary in _nodes:
		var parent_id: String = node["parent"]
		if parent_id.is_empty() or not _positions.has(parent_id):
			continue
		var parent_pos: Vector2 = _positions[parent_id]
		var child_pos: Vector2 = _positions[node["id"]]
		var start: Vector2 = parent_pos + NODE_SIZE / 2.0
		var end: Vector2 = child_pos + NODE_SIZE / 2.0
		# Use facing edges, retaining the current top-to-bottom branch appearance.
		if absf(child_pos.y - parent_pos.y) >= NODE_SIZE.y:
			var direction: float = signf(child_pos.y - parent_pos.y)
			start.y += direction * NODE_SIZE.y / 2.0
			end.y -= direction * NODE_SIZE.y / 2.0
		else:
			var direction: float = signf(child_pos.x - parent_pos.x)
			start.x += direction * NODE_SIZE.x / 2.0
			end.x -= direction * NODE_SIZE.x / 2.0
		draw_line(start, end, color, 3.0, true)
