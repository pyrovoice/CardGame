extends RefCounted
class_name OperationResult

enum Status { COMPLETED, REPLACED, PREVENTED, DECLINED, FAILED, CANCELLED }

var status: Status
var events: Array = []
var affected_cards: Array[CardData] = []
## True only when this operation itself was replaced, regardless of chain outcome.
var was_replaced: bool = false
var success: bool:
	get:
		return status in [Status.COMPLETED, Status.REPLACED]

func _init(p_status: Status = Status.COMPLETED, records: Array = [], cards: Array[CardData] = [],
		p_was_replaced: bool = false) -> void:
	status = p_status
	events = records.duplicate()
	affected_cards = cards.duplicate()
	was_replaced = p_was_replaced

func snapshot() -> OperationResult:
	return OperationResult.new(status, events.duplicate(true), affected_cards, was_replaced)

func to_dictionary() -> Dictionary:
	return {"status": status, "success": success, "events": events.duplicate(true),
		"affected_cards": affected_cards.duplicate(), "was_replaced": was_replaced}

static func from_dictionary(data: Dictionary) -> OperationResult:
	var cards: Array[CardData] = []
	cards.assign(data.get("affected_cards", []))
	return OperationResult.new(data.get("status", Status.COMPLETED if data.get("success", true) else Status.FAILED),
		data.get("events", []), cards, data.get("was_replaced", false))
