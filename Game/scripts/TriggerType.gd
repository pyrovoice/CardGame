extends RefCounted
class_name TriggerType

# Unified enum for all trigger types in the game
enum Type {
	CARD_DRAWN,
	CARD_PLAYED,  # Card played from hand
	CARD_ENTERS,  # Card entering the battlefield (played from hand or created by effects)
	CARD_ATTACKS,  # Fighter declared during the first-click attacker declaration step
	CHANGED_ZONE,  # Card changing zones (with Origin/Destination filtering)
	PHASE,  # Phase-based triggers (beginning of turn, combat, end of turn)
	STRIKE,  # Creature strikes in combat
	Card_DIES,  # Card going to graveyard from battlefield
	WOULD_FIGHT,  # Once per location, before strikes
	RESTS,  # Creature rests in its location's camp
	CARD_HEALED,  # A creature has damage removed by a healing effect
	COUNTDOWN_ZERO,  # A card's Countdown charge counter reached zero
	CARD_CHANNELED,
	SUBTYPE_ADDED,
	DAMAGE_TAKEN,  # Positive applied damage; the event card is the victim
}

# Convert trigger type enum to string representation
static func type_to_string(trigger_type: Type) -> String:
	match trigger_type:
		Type.DAMAGE_TAKEN:
			return "DamageTaken"
		Type.SUBTYPE_ADDED:
			return "SubtypeAdded"
		Type.CARD_DRAWN:
			return "CardDraw"
		Type.CARD_PLAYED:
			return "CardPlayed"
		Type.CARD_ENTERS:
			return "CardEnters"
		Type.CARD_ATTACKS:
			return "AttackerDeclaration"
		Type.CHANGED_ZONE:
			return "ChangedZone"
		Type.PHASE:
			return "Phase"
		Type.STRIKE:
			return "Strikes"
		Type.Card_DIES:
			return "CardDies"
		Type.RESTS:
			return "Rests"
		Type.WOULD_FIGHT:
			return "WouldFight"
		Type.CARD_HEALED:
			return "CardHealed"
		Type.CARD_CHANNELED:
			return "CardChanneled"
		Type.COUNTDOWN_ZERO:
			return "CountdownZero"
		_:
			return "UNKNOWN"

# Convert string representation to trigger type enum
static func string_to_type(trigger_string: String) -> Type:
	match trigger_string:
		"DamageTaken":
			return Type.DAMAGE_TAKEN
		"SubtypeAdded":
			return Type.SUBTYPE_ADDED
		"CardDraw":
			return Type.CARD_DRAWN
		"CardPlayed":
			return Type.CARD_PLAYED
		"CardEnters":
			return Type.CARD_ENTERS
		"AttackerDeclaration", "StartAttack":
			return Type.CARD_ATTACKS
		"ChangedZone":
			return Type.CHANGED_ZONE
		"Phase":
			return Type.PHASE
		"Strikes":
			return Type.STRIKE
		"CardDies":
			return Type.Card_DIES
		"Rests":
			return Type.RESTS
		"WouldFight":
			return Type.WOULD_FIGHT
		"CardHealed":
			return Type.CARD_HEALED
		"CardChanneled":
			return Type.CARD_CHANNELED
		"CountdownZero":
			return Type.COUNTDOWN_ZERO
		# Support old format for backwards compatibility
		"ChangesZone":
			return Type.CHANGED_ZONE  # Legacy mapping
		"CARD_DRAWN":
			return Type.CARD_DRAWN
		"CARD_PLAYED":
			return Type.CARD_PLAYED
		"CARD_ENTERS":
			return Type.CARD_ENTERS
		"CARD_ATTACKS":
			return Type.CARD_ATTACKS
		_:
			push_warning("Unknown trigger type string: " + trigger_string)
			return Type.CARD_PLAYED  # Default fallback

# Get all available trigger type strings (in card file format)
static func get_all_strings() -> Array[String]:
	return ["CardDraw", "CardPlayed", "CardEnters", "AttackerDeclaration", "ChangedZone", "Phase", "Strikes", "CardDies", "Rests", "WouldFight", "CardHealed", "CardChanneled", "CountdownZero", "SubtypeAdded", "DamageTaken"]

static func is_valid_string(value: String) -> bool:
	return value in get_all_strings() or value in [
		"StartAttack", "ChangesZone", "CARD_DRAWN", "CARD_PLAYED", "CARD_ENTERS", "CARD_ATTACKS",
	]

# Check if a trigger type represents a card entering the battlefield
static func is_battlefield_entry(trigger_type: Type) -> bool:
	return trigger_type == Type.CARD_ENTERS

# Check if a trigger type represents a card being played from hand
static func is_card_played(trigger_type: Type) -> bool:
	return trigger_type == Type.CARD_PLAYED

# Check if a trigger type represents a card attacking
static func is_card_attacks(trigger_type: Type) -> bool:
	return trigger_type == Type.CARD_ATTACKS

# Check if a trigger type represents a card being drawn
static func is_card_drawn(trigger_type: Type) -> bool:
	return trigger_type == Type.CARD_DRAWN

# Check if a trigger type represents a phase trigger
static func is_phase_trigger(trigger_type: Type) -> bool:
	return trigger_type == Type.PHASE
