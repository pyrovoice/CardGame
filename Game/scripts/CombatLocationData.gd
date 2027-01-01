extends RefCounted
class_name CombatLocationData

const STARTING_LIFE: int = 10

var player_base_life: int = STARTING_LIFE
var player_life: SignalInt = SignalInt.new(STARTING_LIFE)
var opponent_life: SignalInt = SignalInt.new(STARTING_LIFE)
var base_danger: SignalInt = SignalInt.new(0)
var accumulated_danger: SignalInt = SignalInt.new(0)
var player_combat_damage_received: int = 0
var player_effect_damage_received: int = 0
var opponent_combat_damage_received: int = 0
var opponent_effect_damage_received: int = 0
var player_location_shield: int = 0
var opponent_location_shield: int = 0
var reset_revision: int = 0
signal location_reset
var isCombatResolved: SignalBool = SignalBool.new(false)
## Availability is consumed at declaration; refreshing it never interrupts a fight.
var combat_available: bool = true
var combat_reward_charges: int = 1
var _fight_player_damage_start: int = 0
var _fight_opponent_damage_start: int = 0
## Identifies each start independently of captures and turn resets.
var combat_generation: int = 0
signal combat_started_changed
var isCombatStarted: bool = false:
	set(value):
		if value == isCombatStarted:
			return
		if value and not isCombatStarted:
			combat_generation += 1
			snapshot_fight_damage()
		isCombatStarted = value
		if not value and combat_available and isCombatResolved.value:
			isCombatResolved.value = false
		combat_started_changed.emit()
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
	location_reset.emit()
	player_life.value = player_base_life
	opponent_life.value = STARTING_LIFE

func record_damage(amount: int, by_player: bool, combat_damage: bool) -> void:
	if by_player:
		if combat_damage:
			opponent_combat_damage_received += amount
		else:
			opponent_effect_damage_received += amount
	elif combat_damage:
		player_combat_damage_received += amount
	else:
		player_effect_damage_received += amount

func damage_received(player_side: bool) -> int:
	if player_side:
		return player_combat_damage_received + player_effect_damage_received
	return opponent_combat_damage_received + opponent_effect_damage_received

func snapshot_fight_damage() -> void:
	_fight_player_damage_start = damage_received(true)
	_fight_opponent_damage_start = damage_received(false)

func fight_damage_received(player_side: bool) -> int:
	return damage_received(player_side) - (_fight_player_damage_start if player_side else _fight_opponent_damage_start)

func reset_turn_damage() -> void:
	player_combat_damage_received = 0
	player_effect_damage_received = 0
	opponent_combat_damage_received = 0
	opponent_effect_damage_received = 0
	snapshot_fight_damage()

func add_location_shield(player_side: bool, amount: int) -> void:
	if amount <= 0:
		return
	if player_side:
		player_location_shield += amount
	else:
		opponent_location_shield += amount

func prevent_location_damage(amount: int, player_side: bool) -> int:
	var shield: int = player_location_shield if player_side else opponent_location_shield
	var prevented: int = mini(maxi(0, amount), shield)
	if player_side:
		player_location_shield -= prevented
	else:
		opponent_location_shield -= prevented
	return amount - prevented

func reset_location_shields() -> void:
	player_location_shield = 0
	opponent_location_shield = 0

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
		"player_combat_damage_received": player_combat_damage_received,
		"player_effect_damage_received": player_effect_damage_received,
		"opponent_combat_damage_received": opponent_combat_damage_received,
		"opponent_effect_damage_received": opponent_effect_damage_received,
		"player_location_shield": player_location_shield,
		"opponent_location_shield": opponent_location_shield,
		"lingering_effects": lingering_effects.map(func(card: CardData) -> int: return card.get_instance_id()),
		"isCombatStarted": isCombatStarted,
		"isCombatResolved": isCombatResolved.value,
		"combat_available": combat_available,
		"combat_reward_charges": combat_reward_charges,
		"combat_generation": combat_generation,
		"reset_revision": reset_revision,
		"fight_player_damage_start": _fight_player_damage_start,
		"fight_opponent_damage_start": _fight_opponent_damage_start,
	}

func duplicate_state() -> CombatLocationData:
	var copy: CombatLocationData = CombatLocationData.new()
	copy.player_base_life = player_base_life
	copy.player_life.value = player_life.value
	copy.opponent_life.value = opponent_life.value
	copy.base_danger.value = base_danger.value
	copy.accumulated_danger.value = accumulated_danger.value
	copy.player_combat_damage_received = player_combat_damage_received
	copy.player_effect_damage_received = player_effect_damage_received
	copy.opponent_combat_damage_received = opponent_combat_damage_received
	copy.opponent_effect_damage_received = opponent_effect_damage_received
	copy.player_location_shield = player_location_shield
	copy.opponent_location_shield = opponent_location_shield
	copy.lingering_effects.assign(lingering_effects)
	copy.isCombatStarted = isCombatStarted
	copy.combat_generation = combat_generation
	copy.reset_revision = reset_revision
	copy.combat_available = combat_available
	copy.combat_reward_charges = combat_reward_charges
	copy._fight_player_damage_start = _fight_player_damage_start
	copy._fight_opponent_damage_start = _fight_opponent_damage_start
	copy.isCombatResolved.value = isCombatResolved.value
	return copy
