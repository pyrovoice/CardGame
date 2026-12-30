extends RefCounted
class_name OpponentPower

const PENDULUM: String = "Pendulum"

var power_type: String
var location_index: int = 0
var direction: int = 1

func _init(type: String) -> void:
	power_type = type

static func is_supported(type: String) -> bool:
	return type == PENDULUM

func advance_turn() -> void:
	if power_type == PENDULUM:
		location_index += direction
		if location_index == 0 or location_index == 2:
			direction = -direction

func player_capture_damage(index: int) -> int:
	if power_type == PENDULUM and index == location_index:
		return 3
	return 1

func status_text() -> String:
	if power_type == PENDULUM:
		return "Pendulum: " + ["Left", "Middle", "Right"][location_index]
	return ""

func reset() -> void:
	location_index = 0
	direction = 1

func serialize() -> Dictionary:
	return {"type": power_type, "location_index": location_index, "direction": direction}
