extends Node3D
class_name CardHand

signal layout_changed(exiting_node: Node)
signal overflow_scrolled

var grouping_enabled: bool = false
var grouping_suspended: bool = false
var group_exclusion: Callable
var _group_refresh_pending: bool = false
var _representatives: Dictionary[Card, Card] = {}
var _cancelled_layout_wait: Dictionary[Card, bool] = {}
var overflow_window: VisualOverflowWindow

func _ready() -> void:
	child_entered_tree.connect(_on_child_entered)
	child_exiting_tree.connect(_on_child_exiting)
	for child: Node in get_children():
		_on_child_entered(child)

func _on_child_entered(node: Node) -> void:
	if node is Card:
		_watch_card.call_deferred(weakref(node))

func _watch_card(card_ref: WeakRef) -> void:
	var card: Card = card_ref.get_ref() as Card
	if not is_instance_valid(card) or card.is_queued_for_deletion() or card.get_parent() != self or not card.is_node_ready():
		return
	var changed: Callable = request_group_refresh
	if card.cardData:
		if not card.cardData.dirty_data.is_connected(changed):
			card.cardData.dirty_data.connect(changed)
		if not card.cardData.command_state_changed.is_connected(changed):
			card.cardData.command_state_changed.connect(changed)
	var animator: CardAnimator = card.getAnimator()
	var gameplay: Callable = _on_gameplay_started.bind(card)
	if not animator.gameplay_started.is_connected(gameplay):
		animator.gameplay_started.connect(gameplay)
	if not animator.drag_started.is_connected(_on_drag_started):
		animator.drag_started.connect(_on_drag_started)
	if not animator.drag_ended.is_connected(_on_drag_ended):
		animator.drag_ended.connect(_on_drag_ended)
	if animator.current_animation and animator.current_animation_priority >= CardAnimator.Priority.GAMEPLAY:
		_watch_gameplay_settlement(animator.current_animation, card)
	request_group_refresh()

func _on_child_exiting(node: Node) -> void:
	if node is Card:
		var card: Card = node as Card
		_reveal_card(card)
		card.set_hand_group_count(0)
		if card.cardData:
			if card.cardData.dirty_data.is_connected(request_group_refresh):
				card.cardData.dirty_data.disconnect(request_group_refresh)
			if card.cardData.command_state_changed.is_connected(request_group_refresh):
				card.cardData.command_state_changed.disconnect(request_group_refresh)
		var animator: CardAnimator = card.getAnimator()
		if is_instance_valid(animator):
			var gameplay: Callable = _on_gameplay_started.bind(card)
			if animator.gameplay_started.is_connected(gameplay):
				animator.gameplay_started.disconnect(gameplay)
			if animator.drag_started.is_connected(_on_drag_started):
				animator.drag_started.disconnect(_on_drag_started)
			if animator.drag_ended.is_connected(_on_drag_ended):
				animator.drag_ended.disconnect(_on_drag_ended)
		_representatives.erase(card)
		_cancelled_layout_wait.erase(card)
		request_group_refresh()
	layout_changed.emit(node)

func _on_gameplay_started(playback: CardAnimator.Playback, card: Card) -> void:
	_reveal_card(card)
	refresh_groups()
	_watch_gameplay_settlement(playback, card)

func _watch_gameplay_settlement(playback: CardAnimator.Playback, card: Card) -> void:
	var callback: Callable = _on_gameplay_settled.bind(playback, weakref(card))
	if not playback.settled.is_connected(callback):
		playback.settled.connect(callback, CONNECT_ONE_SHOT | CONNECT_DEFERRED)

func _on_gameplay_settled(playback: CardAnimator.Playback, card_ref: WeakRef) -> void:
	if (playback.status == CardAnimator.Playback.Status.CANCELLED or playback.interruption_requested) \
			and is_inside_tree():
		var card: Card = card_ref.get_ref() as Card
		if not is_instance_valid(card) or card.get_parent() != self:
			return
		_cancelled_layout_wait[card] = true
		# Let the existing deferred busy-layout callback restore the card's slot
		# before regrouping can replace that layout.
		await get_tree().process_frame
		if is_instance_valid(card) and card.get_parent() == self:
			var animator: CardAnimator = card.getAnimator()
			if animator.current_animation and animator.current_animation_priority == CardAnimator.Priority.LAYOUT:
				await animator.current_animation.settled
		if is_instance_valid(card):
			_cancelled_layout_wait.erase(card)
	request_group_refresh()

func _on_drag_started(card: Card) -> void:
	_reveal_card(card)
	refresh_groups()

func _on_drag_ended(_card: Card) -> void:
	request_group_refresh()

func request_group_refresh() -> void:
	if not grouping_enabled or _group_refresh_pending:
		return
	_group_refresh_pending = true
	refresh_groups.call_deferred()

func set_grouping_suspended(suspended: bool) -> void:
	grouping_suspended = suspended
	refresh_groups()

func _reveal_card(card: Card) -> void:
	var representative: Card = _representatives.get(card)
	if card.hand_group_hidden and is_instance_valid(representative) and representative.get_parent() == self:
		card.position = representative.position
		card.card_representation.position = Vector3.ZERO
	card.set_hand_group_hidden(false)
	_representatives.erase(card)

func reveal_card_for_presentation(card: Card) -> void:
	if card.get_parent() == self:
		_reveal_card(card)

func refresh_groups() -> void:
	_group_refresh_pending = false
	if not grouping_enabled or not is_inside_tree() or is_queued_for_deletion():
		return
	var cards: Array[Card] = []
	for child: Node in get_children():
		if child is Card and child.is_node_ready() and not child.is_queued_for_deletion():
			cards.append(child as Card)
	for card: Card in cards:
		_reveal_card(card)
		card.set_hand_group_count(0)
	if not grouping_suspended:
		var leaders: Array[Card] = []
		var counts: Dictionary[Card, int] = {}
		for card: Card in cards:
			if not _can_group(card):
				continue
			var leader: Card = null
			for candidate: Card in leaders:
				if candidate.cardData.is_equal(card.cardData):
					leader = candidate
					break
			if leader == null:
				leaders.append(card)
				counts[card] = 1
			else:
				_representatives[card] = leader
				card.position = leader.position
				card.set_hand_group_hidden(true)
				counts[leader] += 1
		for leader: Card in leaders:
			leader.set_hand_group_count(counts[leader])
	layout_changed.emit(null)

func _can_group(card: Card) -> bool:
	if not card.cardData or card.cardData.current_zone != GameZone.e.HAND_PLAYER:
		return false
	if card.hand_presentation_count > 0:
		return false
	if _cancelled_layout_wait.has(card):
		return false
	if group_exclusion.is_valid() and group_exclusion.call(card):
		return false
	var animator: CardAnimator = card.getAnimator()
	return not animator.is_being_dragged() and animator.current_animation_priority < CardAnimator.Priority.GAMEPLAY

func get_card_positions(exiting_node: Node = null, additional_cards: Array[Card] = []) -> Dictionary[Card, Vector3]:
	var cards: Array[Card] = []
	for child: Node in get_children():
		if child is Card and child != exiting_node and not (child as Card).hand_group_hidden:
			cards.append(child)
	for card: Card in additional_cards:
		if card not in cards:
			cards.append(card)
	var positions: Dictionary[Card, Vector3] = {}
	var spacing: float = 0.60
	var displayed_count: int = cards.size()
	var offset: float = 0.0
	if overflow_window:
		overflow_window.configure(overflow_window.capacity, cards.size())
		displayed_count = mini(cards.size(), overflow_window.capacity)
		offset = overflow_window.visual_offset
	var start_x: float = -spacing * (displayed_count - 1) / 2.0
	for index in range(cards.size()):
		var card: Card = cards[index]
		if overflow_window and card.is_node_ready():
			card.ensure_overflow_clipper()
		positions[card] = Vector3(start_x + spacing * (index - offset), card.position.y, card.position.z)
	return positions

func scroll_overflow(columns: int) -> bool:
	if not overflow_window:
		return false
	# Recompute the extent before clamping a wheel event.
	var old_offset: float = overflow_window.offset
	get_card_positions()
	overflow_window.scroll(columns)
	if overflow_window.offset == old_offset:
		return false
	overflow_scrolled.emit()
	return true

func reveal_overflow_card(card: Card) -> bool:
	if not overflow_window or not is_instance_valid(card):
		return false
	var representative: Card = _representatives.get(card, card)
	var old_offset: float = overflow_window.offset
	var positions: Dictionary[Card, Vector3] = get_card_positions()
	var index: int = positions.keys().find(representative)
	if index >= 0:
		overflow_window.reveal(index)
	if overflow_window.offset == old_offset:
		return false
	overflow_scrolled.emit()
	return true

func is_overflow_point_visible(world_point: Vector3) -> bool:
	if not overflow_window:
		return true
	var bounds: Vector2 = get_overflow_bounds()
	var local_x: float = to_local(world_point).x
	return local_x >= bounds.x and local_x <= bounds.y

func get_overflow_bounds() -> Vector2:
	if not overflow_window:
		return Vector2(-INF, INF)
	var half_width: float = overflow_window.capacity * 0.60 / 2.0
	return Vector2(-half_width, half_width)
