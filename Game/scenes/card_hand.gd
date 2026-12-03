extends Node3D
class_name CardHand

signal layout_changed(exiting_node: Node)

func _ready() -> void:
	child_exiting_tree.connect(func(node: Node) -> void: layout_changed.emit(node))

func get_card_positions(exiting_node: Node = null, additional_cards: Array[Card] = []) -> Dictionary[Card, Vector3]:
	var cards: Array[Card] = []
	for child: Node in get_children():
		if child is Card and child != exiting_node:
			cards.append(child)
	for card: Card in additional_cards:
		if card not in cards:
			cards.append(card)
	var positions: Dictionary[Card, Vector3] = {}
	var spacing: float = 0.60
	var start_x: float = -spacing * (cards.size() - 1) / 2.0
	for index in range(cards.size()):
		var card: Card = cards[index]
		positions[card] = Vector3(start_x + spacing * index, card.position.y, card.position.z)
	return positions
