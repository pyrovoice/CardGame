extends RefCounted
class_name OperationResult

enum Status { COMPLETED, REPLACED, PREVENTED, DECLINED, FAILED, CANCELLED }

var status: Status
var events: Array = []
var affected_cards: Array[CardData] = []
var success: bool:
	get:
		return status in [Status.COMPLETED, Status.REPLACED]

func _init(p_status: Status = Status.COMPLETED, records: Array = [], cards: Array[CardData] = []) -> void:
	status = p_status
	events = records.duplicate()
	affected_cards = cards.duplicate()

func snapshot() -> OperationResult:
	return OperationResult.new(status, events.duplicate(true), affected_cards)

func to_dictionary() -> Dictionary:
	return {"status": status, "success": success, "events": events.duplicate(true), "affected_cards": affected_cards.duplicate()}

static func from_dictionary(data: Dictionary) -> OperationResult:
	var cards: Array[CardData] = []
	cards.assign(data.get("affected_cards", []))
	return OperationResult.new(data.get("status", Status.COMPLETED if data.get("success", true) else Status.FAILED), data.get("events", []), cards)
