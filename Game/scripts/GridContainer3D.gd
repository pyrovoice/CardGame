@tool
extends Node3D
class_name GridContainer3D

@export var grid_size_x := 5
@export var grid_size_z := 2
@export var spacing := 0.6

@onready var card_views: Node3D = $CardViews

signal layout_changed(exiting_node: Node)
var combat_column_provider: Callable
var position_provider: Callable
## Optional presentation-only window. Combat opponents may share the same one.
var overflow_window: VisualOverflowWindow
## When a grid's cards are previewed in another row, that row defines the
## window's coordinate system without changing the cards' physical parent.
var overflow_reference: GridContainer3D
## Cards not placed by position_provider can retain their own camp window.
var overflow_fallback_window: VisualOverflowWindow
## Current local clip width, animated alongside the zone's floor and grid anchors.
## Zero retains the legacy capacity bounds for grids outside a CombatZone.
var overflow_width: float = 0.0
## Extra visible space at each edge; does not change scrolling capacity.
var overflow_edge_margin: float = 0.0

func _ready() -> void:
	if Engine.is_editor_hint():
		return
	child_entered_tree.connect(_on_child_entered)
	child_exiting_tree.connect(_on_child_exiting)
	card_views.child_entered_tree.connect(_on_child_entered)
	card_views.child_exiting_tree.connect(_on_child_exiting)
	for child: Node in card_views.get_children():
		_on_child_entered(child)

## The identity-transformed card container keeps card-local coordinates in grid space.
static func grid_for_card(card: Card) -> GridContainer3D:
	if not is_instance_valid(card):
		return null
	var container: Node = card.get_parent()
	if not is_instance_valid(container):
		return null
	var grid: GridContainer3D = container.get_parent() as GridContainer3D
	return grid if grid and grid.card_views == container else null

func _on_child_entered(node: Node) -> void:
	if node is Card:
		_watch_card.call_deferred(weakref(node))

func _watch_card(card_ref: WeakRef) -> void:
	var card: Card = card_ref.get_ref() as Card
	if not is_instance_valid(card) or card.is_queued_for_deletion() or card.get_parent() != card_views or not card.cardData:
		return
	if not card.cardData.dirty_data.is_connected(_on_card_changed):
		card.cardData.dirty_data.connect(_on_card_changed)
	if not card.cardData.command_state_changed.is_connected(_on_card_changed):
		card.cardData.command_state_changed.connect(_on_card_changed)

func _on_card_changed() -> void:
	layout_changed.emit(null)

func _on_child_exiting(node: Node) -> void:
	if node is Card and (node as Card).cardData:
		var data: CardData = (node as Card).cardData
		if data.dirty_data.is_connected(_on_card_changed):
			data.dirty_data.disconnect(_on_card_changed)
		if data.command_state_changed.is_connected(_on_card_changed):
			data.command_state_changed.disconnect(_on_card_changed)
	layout_changed.emit(node)

func get_card_positions(exiting_node: Node = null) -> Dictionary[Card, Vector3]:
	var positions: Dictionary[Card, Vector3] = get_logical_card_positions(exiting_node)
	if overflow_window:
		for card: Card in positions:
			if card.is_node_ready():
				card.ensure_overflow_clipper()
			var visual_position: Vector3 = positions[card]
			var reference: GridContainer3D = get_card_overflow_reference(card)
			var window: VisualOverflowWindow = get_card_overflow_window(card)
			var shift: Vector3 = reference.global_basis * Vector3(-window.visual_offset * reference.spacing, 0.0, 0.0)
			visual_position += global_basis.inverse() * shift
			positions[card] = visual_position
	return positions

func get_logical_card_positions(exiting_node: Node = null) -> Dictionary[Card, Vector3]:
	var positions: Dictionary[Card, Vector3] = {}
	var slot_cursor := 0
	for child: Node in card_views.get_children():
		if not child is Card or child == exiting_node or not child.is_inside_tree() or child.is_queued_for_deletion():
			continue
		var card: Card = child as Card
		var width := 1
		if card.cardData:
			width = card.cardData.get_combat_size()
		var column: int = combat_column_provider.call(card.cardData) if combat_column_provider.is_valid() else -1
		if column < 0:
			column = slot_cursor
		var x = (column + (width - 1) / 2.0) * spacing
		var z: float = 0.0 if overflow_window else (column / grid_size_x) * spacing
		positions[card] = Vector3(x, 0.1, z)
		var overridden: bool = false
		if position_provider.is_valid():
			var override_position: Vector3 = position_provider.call(card.cardData)
			if override_position != Vector3.INF:
				positions[card] = override_position
				overridden = true
		if not overridden or not overflow_fallback_window:
			slot_cursor = maxi(slot_cursor, column + width)
	return positions

func get_required_columns(exiting_node: Node = null, window: VisualOverflowWindow = null) -> int:
	var required: int = 0
	if is_zero_approx(spacing):
		return required
	var positions: Dictionary[Card, Vector3] = get_logical_card_positions(exiting_node)
	for card: Card in positions:
		if window and get_card_overflow_window(card) != window:
			continue
		var width: int = card.cardData.get_combat_size() if card.cardData else 1
		var first_column: int = get_overflow_column(positions[card], width, get_card_overflow_reference(card))
		required = maxi(required, first_column + width)
	if not window or window == overflow_window:
		for child: Node in get_children():
			if child != exiting_node and not child.is_queued_for_deletion() and child.has_method("get_overflow_end_column"):
				required = maxi(required, int(child.call("get_overflow_end_column")))
	return required

func get_card_overflow_window(card: Card) -> VisualOverflowWindow:
	if overflow_fallback_window and position_provider.is_valid() \
			and position_provider.call(card.cardData) == Vector3.INF:
		return overflow_fallback_window
	return overflow_window

func get_card_overflow_reference(card: Card) -> GridContainer3D:
	return self if get_card_overflow_window(card) == overflow_fallback_window and overflow_fallback_window else get_overflow_reference()

func get_overflow_reference() -> GridContainer3D:
	return overflow_reference if is_instance_valid(overflow_reference) else self

func get_overflow_column(local_position: Vector3, width: int, reference: GridContainer3D = null) -> int:
	if not reference:
		reference = get_overflow_reference()
	var reference_position: Vector3 = reference.to_local(to_global(local_position))
	return roundi(reference_position.x / reference.spacing - (width - 1) / 2.0) if not is_zero_approx(reference.spacing) else -1

func is_overflow_point_visible(world_point: Vector3) -> bool:
	if not overflow_window:
		return true
	var reference: GridContainer3D = get_overflow_reference()
	var bounds: Vector2 = reference.get_overflow_bounds()
	var local_x: float = reference.to_local(world_point).x
	return local_x >= bounds.x and local_x <= bounds.y

func is_card_overflow_point_visible(card: Card, world_point: Vector3) -> bool:
	if not get_card_overflow_window(card):
		return true
	var reference: GridContainer3D = get_card_overflow_reference(card)
	var bounds: Vector2 = reference.get_overflow_bounds()
	var local_x: float = reference.to_local(world_point).x
	return local_x >= bounds.x and local_x <= bounds.y

func get_overflow_bounds() -> Vector2:
	if not overflow_window:
		return Vector2(-INF, INF)
	return Vector2(-spacing / 2.0 - overflow_edge_margin,
		get_overflow_width() - spacing / 2.0 + overflow_edge_margin)

func get_overflow_width() -> float:
	if overflow_width > 0.0:
		return overflow_width
	return float(overflow_window.capacity) * spacing if overflow_window else 0.0
