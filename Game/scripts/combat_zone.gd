@tool
extends Node3D
class_name CombatZone

signal card_placement_requested(card: Card, grid: GridContainer3D)
signal grid_transforms_changed

@onready var opponent_total_strength: Label3D = $OpponentTotalStrength
@onready var ally_total_strength: Label3D = $AllyTotalStrength
@onready var location_danger_label: Label3D = $LocationDanger
@onready var lingering_label: Label3D = $LingeringEffects
@onready var location_fill_opponent: LocationFill = $LocationFillOpponent
@onready var location_fill_player: LocationFill = $LocationFillPlayer
@onready var resolve_fight_button: ResolveFightButton = $Button
@onready var ally_side: GridContainer3D = $AllySide
@onready var opponent_side: GridContainer3D = $OpponentSide
@onready var ally_camp: GridContainer3D = $AllyCamp
@onready var opponent_camp: GridContainer3D = $OpponentCamp
@onready var lieutenant_hand_count: MeshInstance3D = $LieutenantHandCount
@onready var lieutenant_hand_count_label: Label3D = $LieutenantHandCount/cardCount
@onready var lieutenant_deck: Deck = $LieutenantDeck
@onready var floor_mesh: MeshInstance3D = $combatZone
@onready var collision_shape: CollisionShape3D = $CollisionShape3D

## Overview mode narrows the floor and moves card grids to a shared local x anchor.
const COMPACT_WIDTH_SCALE := 0.33
const COMPACT_GRID_X := -1.105
const _DEFAULT_RESIZE_DURATION := 0.35
# One third of the standard CardRepresentation plane's 0.55-unit width.
const OVERFLOW_EDGE_MARGIN: float = 0.55 / 3.0

var is_compact: bool = false
var _base_mesh_size: Vector2
var _base_collision_size: Vector3
var _resize_tween: Tween = null
var _floor_material: BaseMaterial3D
var _highlight_floor_material: StandardMaterial3D
var _background_floor_material: BaseMaterial3D
var _location_highlighted: bool = false
var _background_model: GameData
var _background_location_index: int = -1
var _background_cards: Dictionary[CardData, bool] = {}
var _background_card: CardData
var _authored_grid_x: Dictionary[GridContainer3D, float] = {}
var location_data: CombatLocationData

## Observe committed model transitions, not animated Card node reparenting.
func bind_background_model(data: GameData, location_index: int) -> void:
	if _background_model == data and _background_location_index == location_index:
		return
	_unbind_background_model()
	_background_model = data
	_background_location_index = location_index
	if not data:
		return
	data.zone_card_changed.connect(_on_background_membership_changed)
	# Normal setup binds before cards enter. For an already populated model,
	# seed in zone/list order; the model does not retain historical entry order.
	for zone: GameZone.e in GameZone.zones_at_location(location_index):
		for card: CardData in data.get_cards_in_zone(zone):
			_track_background_card(card)

func _unbind_background_model() -> void:
	if _background_model:
		_background_model.zone_card_changed.disconnect(_on_background_membership_changed)
	_reset_background()
	_background_model = null
	_background_location_index = -1

func _reset_background() -> void:
	_set_background_card(null)
	for card: CardData in _background_cards:
		card.zone_changed.disconnect(_on_background_zone_changed.bind(card))
	_background_cards.clear()

func _on_background_membership_changed(zone: GameZone.e, card: CardData, added: bool, _deferred_draw: bool) -> void:
	# Removal notifications also occur halfway through moves. Wait for the
	# completed zone_changed signal before deciding whether this location was left.
	if added and GameZone.location_index_of(zone) == _background_location_index:
		_track_background_card(card)

func _track_background_card(card: CardData) -> void:
	if not card.location_background or _background_cards.has(card):
		return
	_background_cards[card] = true
	card.zone_changed.connect(_on_background_zone_changed.bind(card))
	_set_background_card(card)

func _on_background_zone_changed(_from_zone: GameZone.e, to_zone: GameZone.e, card: CardData) -> void:
	if GameZone.location_index_of(to_zone) == _background_location_index:
		return  # Same-location moves must not reclaim priority.
	if _background_card == card:
		_set_background_card(null)  # Deliberately never restore an older card.
	card.zone_changed.disconnect(_on_background_zone_changed.bind(card))
	_background_cards.erase(card)

func _set_background_card(card: CardData) -> void:
	if _background_card:
		_background_card.art_changed.disconnect(_update_background_art)
	_background_card = card
	if card:
		card.art_changed.connect(_update_background_art)
	_update_background_art()

func _update_background_art() -> void:
	if _background_card and _floor_material:
		if not _background_floor_material:
			_background_floor_material = _floor_material.duplicate() as BaseMaterial3D
			_background_floor_material.albedo_color = Color.WHITE
		_background_floor_material.albedo_texture = _background_card.getArt()
	elif _background_floor_material:
		_background_floor_material.albedo_texture = null
	_apply_floor_material()

func _apply_floor_material() -> void:
	if not is_instance_valid(floor_mesh) or not _floor_material:
		return
	if _location_highlighted:
		floor_mesh.material_override = _highlight_floor_material
	elif _background_card and _background_floor_material:
		floor_mesh.material_override = _background_floor_material
	else:
		floor_mesh.material_override = _floor_material
	if floor_mesh.mesh is QuadMesh:
		_set_floor_width((floor_mesh.mesh as QuadMesh).size.x)

func bind_location(data: CombatLocationData) -> void:
	if location_data:
		_unbind_location()
	location_data = data
	location_fill_player.setup_life_bar(data.player_life, CombatLocationData.STARTING_LIFE)
	location_fill_opponent.setup_life_bar(data.opponent_life, CombatLocationData.STARTING_LIFE)
	data.isCombatResolved.value_changed.connect(update_resolve_fight_display)
	data.base_danger.value_changed.connect(_update_location_danger)
	data.accumulated_danger.value_changed.connect(_update_location_danger)
	data.lingering_effects_changed.connect(_update_lingering)
	_update_location_danger()
	_update_lingering()
	update_resolve_fight_display(data.isCombatResolved.value)

func _unbind_location() -> void:
	location_data.player_life.value_changed.disconnect(location_fill_player.setCurrentValue)
	location_data.opponent_life.value_changed.disconnect(location_fill_opponent.setCurrentValue)
	location_data.isCombatResolved.value_changed.disconnect(update_resolve_fight_display)
	location_data.base_danger.value_changed.disconnect(_update_location_danger)
	location_data.accumulated_danger.value_changed.disconnect(_update_location_danger)
	location_data.lingering_effects_changed.disconnect(_update_lingering)
	location_data = null

func _update_location_danger(_new_value: int = 0, _old_value: int = 0) -> void:
	if location_data and is_instance_valid(location_danger_label):
		location_danger_label.text = str(location_data.get_total_danger())

func _update_lingering() -> void:
	if location_data and is_instance_valid(lingering_label):
		var names: PackedStringArray = []
		for effect: CardData in location_data.lingering_effects:
			names.append(effect.cardName)
		lingering_label.text = "\n".join(names)

func _exit_tree() -> void:
	_unbind_background_model()
	if location_data:
		_unbind_location()

func get_lieutenant_hand_count() -> MeshInstance3D:
	return lieutenant_hand_count

func get_lieutenant_deck() -> Deck:
	"""The deck belonging to the Lieutenant assigned to this location"""
	return lieutenant_deck

func get_ally_camp() -> GridContainer3D:
	"""The player's pre-combat staging area at this location"""
	return ally_camp

func get_opponent_camp() -> GridContainer3D:
	"""The opponent's pre-combat staging area at this location"""
	return opponent_camp

func set_location_highlight(active: bool) -> void:
	"""Simple yellow tint on the location floor to show it's a valid discounted drop target"""
	if not is_instance_valid(floor_mesh):
		return
	if not _floor_material:
		push_error("CombatZone.set_location_highlight: floor requires an active BaseMaterial3D")
		return
	if active:
		if not _highlight_floor_material:
			_highlight_floor_material = StandardMaterial3D.new()
			_highlight_floor_material.albedo_color = Color(1.0, 0.9, 0.2)
	_location_highlighted = active
	_apply_floor_material()

func set_compact(compact: bool, duration: float = _DEFAULT_RESIZE_DURATION) -> void:
	"""Smoothly shrink (or restore) this zone's floor and collision width for the overview.
	Grid positions animate in sync; a zero duration also snaps an in-progress transition."""
	if compact == is_compact and duration > 0.0 and not (_resize_tween and _resize_tween.is_valid()):
		return
	is_compact = compact

	var scale_x := COMPACT_WIDTH_SCALE if compact else 1.0
	var target_mesh_width := _base_mesh_size.x * scale_x
	var target_collision_width := _base_collision_size.x * scale_x

	if _resize_tween and _resize_tween.is_valid():
		_resize_tween.kill()
	_resize_tween = null
	var starting_grid_x: Dictionary[GridContainer3D, float] = {}
	var starting_grid_width: Dictionary[GridContainer3D, float] = {}
	for grid: GridContainer3D in _authored_grid_x:
		starting_grid_x[grid] = grid.position.x
		starting_grid_width[grid] = grid.overflow_width
	if duration <= 0.0:
		_set_grid_positions(1.0, starting_grid_x, starting_grid_width, compact)
		if floor_mesh.mesh is QuadMesh:
			_set_floor_width(target_mesh_width)
		if collision_shape.shape is BoxShape3D:
			collision_shape.shape.size.x = target_collision_width
		return
	_resize_tween = create_tween().set_parallel(true).set_ease(Tween.EASE_IN_OUT).set_trans(Tween.TRANS_CUBIC)

	if floor_mesh.mesh is QuadMesh:
		_resize_tween.tween_method(_set_floor_width, (floor_mesh.mesh as QuadMesh).size.x, target_mesh_width, duration)

	if collision_shape.shape is BoxShape3D:
		_resize_tween.tween_property(collision_shape.shape, "size:x", target_collision_width, duration)
	_resize_tween.tween_method(_set_grid_positions.bind(starting_grid_x, starting_grid_width, compact), 0.0, 1.0, duration)

func _set_floor_width(width: float) -> void:
	var quad: QuadMesh = floor_mesh.mesh as QuadMesh
	if not quad:
		push_error("CombatZone: floor must use a QuadMesh for centered cropping")
		return
	quad.size.x = width
	var scale_x: float = width / _base_mesh_size.x
	if _floor_material:
		_set_floor_uv(_floor_material, scale_x)
	if _highlight_floor_material:
		_set_floor_uv(_highlight_floor_material, scale_x)
	if _background_floor_material:
		_set_floor_uv(_background_floor_material, scale_x)

func _set_floor_uv(material: BaseMaterial3D, scale_x: float) -> void:
	# Only the horizontal transform changes; retain authored vertical/depth UVs.
	material.uv1_scale.x = scale_x
	material.uv1_offset.x = (1.0 - scale_x) / 2.0

func _set_grid_positions(progress: float, starting_grid_x: Dictionary[GridContainer3D, float], starting_grid_width: Dictionary[GridContainer3D, float], compact: bool) -> void:
	for grid: GridContainer3D in _authored_grid_x:
		var target_x: float = COMPACT_GRID_X if compact else _authored_grid_x[grid]
		grid.position.x = lerpf(starting_grid_x[grid], target_x, progress)
		var target_width: float = (4.0 if compact else 10.0) * grid.spacing
		grid.overflow_width = lerpf(starting_grid_width[grid], target_width, progress)
	grid_transforms_changed.emit()

func get_compact_width() -> float:
	"""Floor width this zone shrinks to when compact - i.e. the width of one third of the screen."""
	return _base_mesh_size.x * COMPACT_WIDTH_SCALE

func _ready() -> void:
	# Duplicate shared mesh/collision resources so resizing this zone doesn't affect its siblings
	# (all three CombatZone instances come from the same PackedScene sub-resources).
	if floor_mesh.mesh:
		floor_mesh.mesh = floor_mesh.mesh.duplicate()
		_base_mesh_size = (floor_mesh.mesh as QuadMesh).size
		# Cache the authored active appearance, including overrides, rather than
		# revealing the potentially different mesh material after highlighting.
		var active_material: Material = floor_mesh.get_active_material(0)
		if active_material is BaseMaterial3D:
			_floor_material = active_material.duplicate() as BaseMaterial3D
			floor_mesh.material_override = _floor_material
			_set_floor_width(_base_mesh_size.x)
		else:
			push_error("CombatZone: floor surface 0 requires an active BaseMaterial3D for centered cropping")
	else:
		push_error("CombatZone: floor mesh is missing; cannot initialize centered cropping")
	if collision_shape.shape:
		collision_shape.shape = collision_shape.shape.duplicate()
		_base_collision_size = (collision_shape.shape as BoxShape3D).size

	for grid: GridContainer3D in [ally_side, opponent_side, ally_camp, opponent_camp]:
		_authored_grid_x[grid] = grid.position.x
		grid.overflow_width = 10.0 * grid.spacing
		grid.overflow_edge_margin = OVERFLOW_EDGE_MARGIN

	# Connect to child changes for both sides
	ally_side.card_views.child_entered_tree.connect(_on_child_change)
	ally_side.card_views.child_exiting_tree.connect(_on_child_exiting)
	opponent_side.card_views.child_entered_tree.connect(_on_child_change)
	opponent_side.card_views.child_exiting_tree.connect(_on_child_exiting)
	_update_background_art()
	
func _on_child_exiting(node: Node) -> void:
	_update_total_strength(node)

func _on_child_change(_node: Node = null) -> void:
	_update_total_strength()

func _update_total_strength(exiting_node: Node = null) -> void:
	# Don't update if we're being destroyed or not in the tree
	if not is_inside_tree() or is_queued_for_deletion():
		return
		
	# Check if the UI elements are still valid before updating them
	if is_instance_valid(ally_total_strength):
		ally_total_strength.text = str(getTotalStrengthForSide(true, exiting_node))
	if is_instance_valid(opponent_total_strength):
		opponent_total_strength.text = str(getTotalStrengthForSide(false, exiting_node))

func getFirstEmptyLocation(playerSide: bool) -> GridContainer3D:
	"""Returns the GridContainer3D for the specified side to add cards to"""
	return ally_side if playerSide else opponent_side
	
func getTotalStrengthForSide(playerSide: bool, exiting_node: Node = null) -> int:
	var total: int = 0
	var container: GridContainer3D = ally_side if playerSide else opponent_side
	
	if not is_instance_valid(container):
		return 0
	
	for child: Node in container.card_views.get_children():
		# Check if child is a valid Card instance
		if child != exiting_node and child is Card and is_instance_valid(child) and is_instance_valid(child.cardData):
			total += child.cardData.power
	
	return total

func _place_in_grid(card: Card, target_container: GridContainer3D) -> void:
	if not card or not is_instance_valid(card):
		push_error("CombatZone._place_in_grid: card is null or invalid")
		return
	if not is_instance_valid(target_container):
		push_error("CombatZone._place_in_grid: Target container is invalid")
		return

	card_placement_requested.emit(card, target_container)

func set_card(card: Card, _target_position: int = -1) -> void:
	"""Request placement in the active combat grid; GameView applies the layout."""
	if not card or not is_instance_valid(card) or not card.cardData or not is_instance_valid(card.cardData):
		push_error("CombatZone.set_card: card has no valid cardData")
		return

	var ally_team: bool = card.cardData.playerControlled
	_place_in_grid(card, ally_side if ally_team else opponent_side)

func place_in_camp(card: Card) -> void:
	"""Add a card to the pre-combat Camp for its controller's side at this location"""
	if not card or not is_instance_valid(card) or not card.cardData or not is_instance_valid(card.cardData):
		push_error("CombatZone.place_in_camp: card has no valid cardData")
		return

	var ally_team: bool = card.cardData.playerControlled
	_place_in_grid(card, ally_camp if ally_team else opponent_camp)

func update_resolve_fight_display(is_resolved: bool):
	"""Update the fight label for the location's current combat state."""
	resolve_fight_button.set_state(location_data.isCombatStarted, is_resolved)
