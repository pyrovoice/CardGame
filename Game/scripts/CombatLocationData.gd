extends RefCounted
class_name CombatLocationData

const STARTING_LIFE: int = 10

var player_base_life: int = STARTING_LIFE
var player_life: SignalInt = SignalInt.new(STARTING_LIFE)
var opponent_life: SignalInt = SignalInt.new(STARTING_LIFE)
var base_danger: SignalInt = SignalInt.new(0)
var accumulated_danger: SignalInt = SignalInt.new(0)
var reset_revision: int = 0
var isCombatResolved: SignalBool = SignalBool.new(false)
var isCombatStarted: bool = false
var lingering_effects: Array[CardData] = []
signal lingering_effects_changed

func add_lingering(card: CardData) -> void:
	lingering_effects.append(card)
	lingering_effects_changed.emit()

func remove_lingering(card: CardData) -> bool:
	if not lingering_effects.has(card):
		return false
	lingering_effects.erase(card)
	lingering_effects_changed.emit()
	return true

func clear_lingering() -> void:
	if not lingering_effects.is_empty():
		lingering_effects.clear()
		lingering_effects_changed.emit()

# Set once during combat setup, before the location is bound to its view.
func configure_player_base_life(base_life: int) -> void:
	player_base_life = base_life
	player_life.value = base_life

func reset_life() -> void:
	reset_revision += 1
	player_life.value = player_base_life
	opponent_life.value = STARTING_LIFE

func get_total_danger() -> int:
	return int(base_danger.value + accumulated_danger.value)

func increase_accumulated_danger(amount: int = 1) -> void:
	accumulated_danger.value += amount

func reset_accumulated_danger() -> void:
	accumulated_danger.value = 0

func increase_base_danger(amount: int = 1) -> void:
	base_danger.value += amount

func decrease_base_danger(amount: int = 1) -> void:
	base_danger.value = maxi(0, base_danger.value - amount)

func serialize() -> Dictionary:
	return {
		"player_life": player_life.value,
		"player_base_life": player_base_life,
		"opponent_life": opponent_life.value,
		"base_danger": base_danger.value,
		"accumulated_danger": accumulated_danger.value,
		"lingering_effects": lingering_effects.map(func(card: CardData) -> int: return card.get_instance_id()),
		"isCombatStarted": isCombatStarted,
		"isCombatResolved": isCombatResolved.value,
	}

func duplicate_state() -> CombatLocationData:
	var copy: CombatLocationData = CombatLocationData.new()
	copy.player_base_life = player_base_life
	copy.player_life.value = player_life.value
	copy.opponent_life.value = opponent_life.value
	copy.base_danger.value = base_danger.value
	copy.accumulated_danger.value = accumulated_danger.value
	copy.lingering_effects.assign(lingering_effects)
	copy.isCombatStarted = isCombatStarted
	copy.isCombatResolved.value = isCombatResolved.value
	return copy
