extends RefCounted
class_name CombatLocationData

const STARTING_LIFE: int = 10

var player_base_life: int = STARTING_LIFE
var player_life: SignalInt = SignalInt.new(STARTING_LIFE)
var opponent_life: SignalInt = SignalInt.new(STARTING_LIFE)
var reset_revision: int = 0
var isCombatResolved: SignalBool = SignalBool.new(false)
var isCombatStarted: bool = false

# Set once during combat setup, before the location is bound to its view.
func configure_player_base_life(base_life: int) -> void:
	player_base_life = base_life
	player_life.value = base_life

func reset_life() -> void:
	reset_revision += 1
	player_life.value = player_base_life
	opponent_life.value = STARTING_LIFE

func serialize() -> Dictionary:
	return {
		"player_life": player_life.value,
		"player_base_life": player_base_life,
		"opponent_life": opponent_life.value,
		"isCombatStarted": isCombatStarted,
		"isCombatResolved": isCombatResolved.value,
	}

func duplicate_state() -> CombatLocationData:
	var copy: CombatLocationData = CombatLocationData.new()
	copy.player_base_life = player_base_life
	copy.player_life.value = player_life.value
	copy.opponent_life.value = opponent_life.value
	copy.isCombatStarted = isCombatStarted
	copy.isCombatResolved.value = isCombatResolved.value
	return copy
