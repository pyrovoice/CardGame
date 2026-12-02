class_name ResolvableQueue extends RefCounted

## Stack of resolvable abilities and effects. The newest resolvable resolves first.

class QueuedResolvable:
	var source_card_data: CardData  # The card whose ability is resolving
	var ability  # The ability that is resolving (CardAbility or Dictionary for backward compatibility)
	var event_context: Dictionary  # Context about the triggering event (e.g., which card triggered it)
	
	func _init(p_source: CardData, p_ability, p_context: Dictionary = {}):
		source_card_data = p_source
		ability = p_ability
		event_context = p_context.duplicate()
		for key: String in ["EventContext", "PreviousResult"]:
			if p_context.get(key) is Dictionary:
				event_context[key] = p_context[key].duplicate(true)
		for key: String in ["Targets", "TargetCards", "SpellTargets"]:
			if p_context.get(key) is Array:
				event_context[key] = p_context[key].duplicate()
		if p_context.get("ResolutionContext") is ResolutionContext:
			event_context["ResolutionContext"] = p_context["ResolutionContext"].snapshot()

var queue: Array[QueuedResolvable] = []

func add_resolvable(source_card_data: CardData, ability, event_context: Dictionary = {}):
	var resolvable = QueuedResolvable.new(source_card_data, ability, event_context)
	queue.append(resolvable)

func has_resolvables() -> bool:
	return queue.size() > 0

func get_next_resolvable() -> QueuedResolvable:
	"""Get the most recently queued resolvable."""
	if queue.is_empty():
		return null
	return queue.pop_back()

func clear():
	"""Clear all resolvables from the queue"""
	queue.clear()

func size() -> int:
	"""Get the number of resolvables in the queue"""
	return queue.size()

func get_all_resolvables() -> Array[QueuedResolvable]:
	"""Get all resolvables in the queue (for inspection/debugging)"""
	return queue.duplicate()
