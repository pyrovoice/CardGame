extends Node3D
class_name GridContainer3D

@export var grid_size_x := 5
@export var grid_size_z := 2
@export var spacing := 0.6

signal layout_changed(exiting_node: Node)
var combat_column_provider: Callable
var position_provider: Callable

func _ready() -> void:
	child_exiting_tree.connect(func(node: Node) -> void: layout_changed.emit(node))

func get_card_positions(exiting_node: Node = null) -> Dictionary[Card, Vector3]:
	var positions: Dictionary[Card, Vector3] = {}
	var slot_cursor := 0
	for child: Node in get_children():
		if not child is Card or child == exiting_node or not child.is_inside_tree():
			continue
		var card: Card = child as Card
		var width := 1
		if card.cardData:
			width = card.cardData.get_combat_size()
		var column: int = combat_column_provider.call(card.cardData) if combat_column_provider.is_valid() else -1
		if column < 0:
			column = slot_cursor
		var x = (column + (width - 1) / 2.0) * spacing
		var z = (column / grid_size_x) * spacing
		positions[card] = Vector3(x, 0.1, z)
		if position_provider.is_valid():
			var override_position: Vector3 = position_provider.call(card.cardData)
			if override_position != Vector3.INF:
				positions[card] = override_position
		slot_cursor = maxi(slot_cursor, column + width)
	return positions
