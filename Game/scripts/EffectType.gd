extends RefCounted
class_name EffectType

# Unified enum for all effect types in the game
enum Type {
	# Spell effects
	DEAL_DAMAGE,  # Deal damage to target(s)
	PUMP,  # Temporarily boost creature power
	DRAW,  # Draw cards
	
	# Token/creature effects
	CREATE_TOKEN,  # Create token creatures
	CREATE_CARD,  # Create a card from a pool into hand
	CAST,  # Cast/play a card from any zone
	CREATE_DELAYED_EFFECT,  # Register a lingering wrapper that triggers at a configured time.
	
	# Modification effects
	ADD_TYPE,  # Add types/subtypes to cards
	ADD_KEYWORD,  # Grant keyword abilities (used by PumpAll)
	
	# Card movement effects
	MOVE_CARD,  # Move card from one zone to another
	SWITCH_POSITIONS,  # Switch positions between two cards (Elusive)
	SACRIFICE,  # Sacrifice permanents (move to owner's graveyard)
	REMOVE_CARD_FROM_PLAY,  # Completely remove a card from the game (not to any zone)
	
	# Artifact mechanics (legacy effect identifier)
	RELIC_DURABILITY_TICK,  # Decrement Artifact durability; sacrifice at zero
	
	# State-based event that can be intercepted by replacement effects
	DEATH,  # A permanent would die (move from battlefield to graveyard)
	CREATURE_ATTACK,  # Legacy unblocked-attack event identifier
	
	# Draft effects
	DRAFT,  # Draft a card from an archetype pool to hand

	# Resource effects
	ADD_GOLD,  # Add gold to the controlling player
	
	# Recycle mechanic
	RECYCLE,  # Exile X cards from graveyard at random (optional or mandatory)
	REDUCE_COST,  # Reduce a card's gold cost by N

	# Future effects
	DESTROY,  # Destroy permanents
	BOUNCE,  # Return to hand
	EXILE,  # Exile cards
	MILL,  # Mill cards from deck
	DISCARD,  # Discard cards
	SEARCH,  # Search library
	SHUFFLE,  # Shuffle deck
	WEAKEN,  # Reduce a creature's power
	HEAL,  # Heal damage off a resting creature
	NONE,
	REST,
	COUNTDOWN_TICK,  # Decrement Countdown; resolve its effect and sacrifice at zero
	RAISE_COUNTDOWN,  # Raise the source card's Countdown
	CHANNEL,
	RECYCLE_CARD,
	REDIRECT_DAMAGE,
	CHANGE_ART,
	SET_BASE_STATS,  # Static, self-only battlefield characteristic
	LOSE_GOLD,  # Lose gold from the recipient's pool
	REFRESH_COMBAT,  # Make another combat available at a location
	ADD_LOCATION_SHIELD,
	SPREAD_DAMAGE,
	ADD_CAST_DISCOUNT,
	SET_ALL_COLORS,  # Static, makes the source all colors while in play
	DUPLICATE,
	INCREASE_COST,
	ADD_COLOR,  # Permanently gain one currently absent color
}

# Convert effect type enum to string representation (for display/debugging)
static func type_to_string(effect_type: Type) -> String:
	match effect_type:
		Type.DEAL_DAMAGE:
			return "DealDamage"
		Type.HEAL:
			return "Heal"
		Type.REST:
			return "Rest"
		Type.PUMP:
			return "Pump"
		Type.SET_BASE_STATS:
			return "SetBaseStats"
		Type.DRAW:
			return "Draw"
		Type.CREATE_TOKEN:
			return "CreateToken"
		Type.CREATE_CARD:
			return "CreateCard"
		Type.CAST:
			return "Cast"
		Type.CREATE_DELAYED_EFFECT:
			return "CreateDelayedEffect"
		Type.ADD_TYPE:
			return "AddType"
		Type.ADD_COLOR:
			return "AddColor"
		Type.ADD_KEYWORD:
			return "AddKeyword"
		Type.CHANGE_ART:
			return "ChangeArt"
		Type.MOVE_CARD:
			return "MoveCard"
		Type.SWITCH_POSITIONS:
			return "SwitchPositions"
		Type.SACRIFICE:
			return "Sacrifice"
		Type.REMOVE_CARD_FROM_PLAY:
			return "RemoveCardFromPlay"
		Type.RELIC_DURABILITY_TICK:
			return "RelicDurabilityTick"
		Type.COUNTDOWN_TICK:
			return "CountdownTick"
		Type.RAISE_COUNTDOWN:
			return "RaiseCountdown"
		Type.DEATH:
			return "Death"
		Type.CREATURE_ATTACK:
			return "CreatureAttack"
		Type.WEAKEN:
			return "Weaken"
		Type.DRAFT:
			return "Draft"
		Type.ADD_GOLD:
			return "AddGold"
		Type.LOSE_GOLD:
			return "LoseGold"
		Type.REFRESH_COMBAT:
			return "RefreshCombat"
		Type.ADD_LOCATION_SHIELD:
			return "AddLocationShield"
		Type.SPREAD_DAMAGE:
			return "SpreadDamage"
		Type.ADD_CAST_DISCOUNT:
			return "AddCastDiscount"
		Type.DUPLICATE:
			return "Duplicate"
		Type.SET_ALL_COLORS:
			return "AllColors"
		Type.RECYCLE:
			return "Recycle"
		Type.CHANNEL:
			return "Channel"
		Type.RECYCLE_CARD:
			return "RecycleCard"
		Type.REDIRECT_DAMAGE:
			return "RedirectDamage"
		Type.REDUCE_COST:
			return "ReduceCost"
		Type.INCREASE_COST:
			return "IncreaseCost"
		Type.DESTROY:
			return "Destroy"
		Type.BOUNCE:
			return "Bounce"
		Type.EXILE:
			return "Exile"
		Type.MILL:
			return "Mill"
		Type.DISCARD:
			return "Discard"
		Type.SEARCH:
			return "Search"
		Type.SHUFFLE:
			return "Shuffle"
		_:
			return "UNKNOWN"

# Convert string representation to effect type enum
static func string_to_type(effect_string: String) -> Type:
	# Strip whitespace and normalize to handle variations
	var normalized = effect_string.strip_edges()
	
	match normalized:
		"DealDamage":
			return Type.DEAL_DAMAGE
		"Heal":
			return Type.HEAL
		"Rest":
			return Type.REST
		"Pump":
			return Type.PUMP
		"SetBaseStats":
			return Type.SET_BASE_STATS
		"Draw":
			return Type.DRAW
		"CreateToken":
			return Type.CREATE_TOKEN
		"CreateCard":
			return Type.CREATE_CARD
		"Cast":
			return Type.CAST
		"CreateDelayedEffect":
			return Type.CREATE_DELAYED_EFFECT
		"AddType":
			return Type.ADD_TYPE
		"AddColor":
			return Type.ADD_COLOR
		"AddKeyword", "PumpAll":  # PumpAll is alias for AddKeyword
			return Type.ADD_KEYWORD
		"ChangeArt":
			return Type.CHANGE_ART
		"MoveCard":
			return Type.MOVE_CARD
		"SwitchPositions":
			return Type.SWITCH_POSITIONS
		"Sacrifice":
			return Type.SACRIFICE
		"RemoveCardFromPlay":
			return Type.REMOVE_CARD_FROM_PLAY
		"RelicDurabilityTick":
			return Type.RELIC_DURABILITY_TICK
		"CountdownTick":
			return Type.COUNTDOWN_TICK
		"RaiseCountdown":
			return Type.RAISE_COUNTDOWN
		"Death":
			return Type.DEATH
		"CreatureAttack":
			return Type.CREATURE_ATTACK
		"Weaken":
			return Type.WEAKEN
		"Draft":
			return Type.DRAFT
		"AddGold":
			return Type.ADD_GOLD
		"LoseGold":
			return Type.LOSE_GOLD
		"RefreshCombat":
			return Type.REFRESH_COMBAT
		"AddLocationShield":
			return Type.ADD_LOCATION_SHIELD
		"SpreadDamage":
			return Type.SPREAD_DAMAGE
		"AddCastDiscount":
			return Type.ADD_CAST_DISCOUNT
		"Duplicate":
			return Type.DUPLICATE
		"AllColors":
			return Type.SET_ALL_COLORS
		"Recycle":
			return Type.RECYCLE
		"Channel":
			return Type.CHANNEL
		"RecycleCard":
			return Type.RECYCLE_CARD
		"RedirectDamage":
			return Type.REDIRECT_DAMAGE
		"ReduceCost":
			return Type.REDUCE_COST
		"IncreaseCost":
			return Type.INCREASE_COST
		"Destroy":
			return Type.DESTROY
		"Bounce":
			return Type.BOUNCE
		"Exile":
			return Type.EXILE
		"Mill":
			return Type.MILL
		"Discard":
			return Type.DISCARD
		"Search":
			return Type.SEARCH
		"Shuffle":
			return Type.SHUFFLE
		_:
			return Type.NONE  # Unknown string — caller should check with is_valid_string first

# Check if a string is a valid effect type (without emitting errors)
static func is_valid_string(s: String) -> bool:
	return string_to_type(s) != Type.NONE

# Get all available effect type strings
static func get_all_strings() -> Array[String]:
	return [
		"DealDamage", "Heal", "Pump", "Weaken", "Draw", "CreateToken", "CreateCard", "Cast", "RaiseCountdown", "AddType", "LoseGold", "RefreshCombat",
		"AddKeyword", "ChangeArt", "MoveCard", "SwitchPositions", "Channel", "Recycle", "RecycleCard", "RedirectDamage", "Destroy", "Bounce", "Exile", "Mill",
		"AddLocationShield", "SpreadDamage", "AddCastDiscount", "Duplicate", "IncreaseCost", "AddColor",
		"Discard", "Search", "Shuffle"
	]

# Check if an effect type requires targeting
static func requires_targeting(effect_type: Type) -> bool:
	match effect_type:
		Type.DEAL_DAMAGE, Type.PUMP, Type.DESTROY, Type.BOUNCE, Type.EXILE, Type.REDIRECT_DAMAGE:
			return true
		_:
			return false

# Check if an effect type is a spell effect
static func is_spell_effect(effect_type: Type) -> bool:
	match effect_type:
		Type.DEAL_DAMAGE, Type.PUMP, Type.DRAW, Type.DESTROY, Type.BOUNCE, Type.EXILE, Type.MILL, Type.DISCARD:
			return true
		_:
			return false

# Check if an effect type is a triggered ability effect
static func is_triggered_effect(effect_type: Type) -> bool:
	match effect_type:
		Type.CREATE_TOKEN, Type.DRAW, Type.ADD_TYPE, Type.ADD_KEYWORD, Type.CHANGE_ART, Type.WEAKEN, \
		Type.ADD_LOCATION_SHIELD, Type.SPREAD_DAMAGE, Type.ADD_CAST_DISCOUNT, Type.DUPLICATE, Type.INCREASE_COST, Type.ADD_COLOR:
			return true
		_:
			return false
