extends RefCounted
class_name MatchStatisticEvent

## Committed semantic facts, not action intent or an OperationResult history.
enum Kind { TOKEN_CREATED, CAST_COST_REPLACED, CREATURE_FOUGHT, CREATURE_DIED, LOCATION_RESET }

var kind: Kind
var location_index: int
var facts: Dictionary

func _init(event_kind: Kind, index: int = -1, event_facts: Dictionary = {}) -> void:
	kind = event_kind
	location_index = index
	facts = event_facts.duplicate(true)

static func card_facts(card: CardData) -> Dictionary:
	return {
		"card_name": card.cardName,
		"controller_is_player": card.playerControlled,
		"is_token": bool(card.isToken),
		"types": card.get("types").duplicate(),
		"subtypes": card.get("subtypes").duplicate(),
	}
