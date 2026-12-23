class_name ResolvableQueue extends RefCounted

## Collected entries become visible only when published; the newest resolves first.
signal resolvable_collected(resolvable: QueuedResolvable)
signal resolvable_added(resolvable: QueuedResolvable)
signal resolvable_discarded(resolvable: QueuedResolvable)
signal cleared

class QueuedResolvable:
	var source_card_data: CardData  # The card whose ability is resolving
	var ability  # The ability that is resolving (CardAbility or Dictionary for backward compatibility)
	var event_context: Dictionary  # Context about the triggering event (e.g., which card triggered it)
	var batch_id: int = -1
	var targets_prepared: bool = false
	var presentation_identity: RefCounted
	var showable: bool = true
	var presentation_snapshot: Dictionary = {}
	
	func _init(p_source: CardData, p_ability, p_context: Dictionary = {}):
		source_card_data = p_source
		ability = p_ability
		event_context = p_context.duplicate()
		for key: String in ["EventContext", "PreviousResult"]:
			if p_context.get(key) is Dictionary:
				event_context[key] = p_context[key].duplicate(true)
		for key: String in ["Targets", "TargetCards", "SpellTargets", "SpellSourceTargets"]:
			if p_context.get(key) is Array:
				event_context[key] = p_context[key].duplicate()
		for key: String in ["SpellTargetGroups", "SpellTargetParameters"]:
			if p_context.get(key) is Array:
				event_context[key] = p_context[key].duplicate(true)
		if p_context.get("ResolutionContext") is ResolutionContext:
			event_context["ResolutionContext"] = p_context["ResolutionContext"].snapshot()

class TriggerBatch:
	var id: int
	var pending: Array[QueuedResolvable] = []
	var immediate: Array[QueuedResolvable] = []

	func _init(batch_id: int) -> void:
		id = batch_id

var queue: Array[QueuedResolvable] = []
var _batches: Array[TriggerBatch] = []
var _current_batch: TriggerBatch
var _batch_depth: int = 0
var _next_batch_id: int = 0
var defer_immediate_depth: int = 0

func begin_batch() -> void:
	if _batch_depth == 0:
		_current_batch = TriggerBatch.new(_next_batch_id)
		_next_batch_id += 1
		_batches.append(_current_batch)
	_batch_depth += 1

func end_batch() -> void:
	if _batch_depth <= 0:
		push_error("ResolvableQueue: unbalanced trigger batch")
		return
	_batch_depth -= 1
	if _batch_depth == 0:
		_current_batch = null

func is_collecting() -> bool:
	return _batch_depth > 0

func current_batch_pending_count() -> int:
	if not _current_batch:
		push_error("ResolvableQueue: pending checkpoint requires an active batch")
		return -1
	return _current_batch.pending.size()

func add_immediate(source: CardData, ability: TriggeredAbility, context: Dictionary) -> void:
	if not _current_batch:
		push_error("ResolvableQueue: immediate trigger requires an active batch")
		return
	if defer_immediate_depth > 0:
		add_resolvable(source, ability, context, false)
		return
	var resolvable := QueuedResolvable.new(source, ability, context)
	resolvable.batch_id = _current_batch.id
	_current_batch.immediate.append(resolvable)

func next_immediate() -> QueuedResolvable:
	for batch: TriggerBatch in _batches:
		if not batch.immediate.is_empty():
			return batch.immediate.pop_front()
	return null

func next_unprepared_immediate() -> QueuedResolvable:
	for batch: TriggerBatch in _batches:
		for pending: QueuedResolvable in batch.immediate:
			if not pending.targets_prepared:
				pending.targets_prepared = true
				return pending
	return null

func next_unprepared_pending() -> QueuedResolvable:
	for batch: TriggerBatch in _batches:
		for pending: QueuedResolvable in batch.pending:
			if not pending.targets_prepared:
				pending.targets_prepared = true
				return pending
	for pending: QueuedResolvable in queue:
		if not pending.targets_prepared:
			pending.targets_prepared = true
			return pending
	return null

func discard_resolvable(resolvable: QueuedResolvable) -> void:
	var found: bool = resolvable in queue
	queue.erase(resolvable)
	for batch: TriggerBatch in _batches:
		found = found or resolvable in batch.pending or resolvable in batch.immediate
		batch.pending.erase(resolvable)
		batch.immediate.erase(resolvable)
	if found:
		resolvable_discarded.emit(resolvable)

func publish_batches() -> void:
	while not _batches.is_empty():
		var batch: TriggerBatch = _batches.front()
		if batch == _current_batch or not batch.immediate.is_empty():
			return
		queue.append_array(batch.pending)
		_batches.pop_front()
		for resolvable: QueuedResolvable in batch.pending:
			if resolvable.showable:
				resolvable_added.emit(resolvable)

func add_resolvable(source_card_data: CardData, ability, event_context: Dictionary = {},
		showable: bool = true, pending_index: int = -1) -> void:
	var resolvable: QueuedResolvable = QueuedResolvable.new(source_card_data, ability, event_context)
	resolvable.showable = showable
	if _current_batch:
		resolvable.batch_id = _current_batch.id
		if pending_index >= 0:
			_current_batch.pending.insert(mini(pending_index, _current_batch.pending.size()), resolvable)
		else:
			_current_batch.pending.append(resolvable)
	else:
		resolvable.batch_id = _next_batch_id
		_next_batch_id += 1
		var batch := TriggerBatch.new(resolvable.batch_id)
		batch.pending.append(resolvable)
		_batches.append(batch)
	if showable:
		resolvable_collected.emit(resolvable)

func has_resolvables() -> bool:
	if not queue.is_empty():
		return true
	for batch: TriggerBatch in _batches:
		if not batch.pending.is_empty() or not batch.immediate.is_empty():
			return true
	return false

func get_next_resolvable() -> QueuedResolvable:
	"""Get the most recently queued resolvable."""
	if queue.is_empty():
		return null
	return queue.pop_back()

func clear():
	"""Clear all resolvables from the queue"""
	queue.clear()
	for batch: TriggerBatch in _batches:
		batch.pending.clear()
		batch.immediate.clear()
	_batches.clear()
	# Suspended callers still own their matching end_batch() calls.
	if _current_batch:
		_batches.append(_current_batch)
	cleared.emit()

func size() -> int:
	"""Get the number of resolvables in the queue"""
	var count: int = queue.size()
	for batch: TriggerBatch in _batches:
		count += batch.pending.size()
	return count

func get_all_resolvables() -> Array[QueuedResolvable]:
	"""Get all resolvables in the queue (for inspection/debugging)"""
	var result: Array[QueuedResolvable] = queue.duplicate()
	for batch: TriggerBatch in _batches:
		result.append_array(batch.pending)
	return result
