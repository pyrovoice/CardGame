extends RefCounted
class_name MoveRequest

var card: CardData
var destination: GameZone.e
var origin: GameZone.e = GameZone.e.UNKNOWN
var index: int = -1
var combat_column: int = -1
var player_assignment: bool = false
var player_placement_snapshot: Dictionary = {}
var cause: String = "Move"
var source: CardData = null
var context: ResolutionContext = null
var capture_sacrifice: bool = false
var combat_return: bool = false
var combat_end_context: Dictionary = {}

func _init(p_card: CardData, p_destination: GameZone.e) -> void:
	card = p_card
	destination = p_destination
