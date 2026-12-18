extends RefCounted
class_name AdventureRunState

signal changed

enum Phase { EXPLORING, IN_COMBAT, WON, LOST }
enum EventKind { FIGHT, SHOP, REMOVAL, IMPROVEMENT, HEALING }
enum FightKind { NORMAL, MID_BOSS, ULTIMATE_BOSS }

const OFFER_SIZE: int = 3
const BOSS_THRESHOLD: int = 10
const TOTAL_BOSSES: int = 6
const STARTING_SOULFIRE: int = 3
const ENCOUNTER_PATH: String = "res://DeckData/Opponents/Necromancer.json"

var phase: Phase = Phase.EXPLORING
var exploration_points: int = 0
var boss_meter: int = 0
var bosses_won: int = 0
var soulfire: int = STARTING_SOULFIRE
# Captured at run start; subsequent profile changes must not change this run.
var meta_snapshot: Dictionary = {}
var player_location_life_bonus: int = 0
var offer: Array[EventKind] = []
var active_fight: FightKind = FightKind.NORMAL
var active_slot: int = -1
var _random: RandomNumberGenerator = RandomNumberGenerator.new()

func _init(start_in_combat: bool = false) -> void:
	_random.randomize()
	offer = [EventKind.FIGHT, _random_non_fight(), _random_non_fight()]
	offer.shuffle()
	if start_in_combat:
		phase = Phase.IN_COMBAT

func is_boss_pending() -> bool:
	return phase == Phase.EXPLORING and boss_meter >= BOSS_THRESHOLD

func can_spend_points(cost: int) -> bool:
	return cost >= 0 and phase == Phase.EXPLORING and (cost == 0 or not is_boss_pending()) and exploration_points >= cost

func spend_points(cost: int) -> bool:
	if not can_spend_points(cost):
		push_warning("Adventure: service cost cannot be paid")
		return false
	exploration_points -= cost
	changed.emit()
	return true

func destroy_event(slot: int) -> bool:
	if phase != Phase.EXPLORING or slot < 0 or slot >= offer.size():
		push_warning("Adventure: invalid event destruction")
		return false
	if offer[slot] == EventKind.FIGHT:
		push_warning("Adventure: fight events cannot be destroyed")
		return false
	_gain_points(1)
	_replace_event(slot)
	changed.emit()
	return true

func begin_fight(slot: int) -> bool:
	if phase != Phase.EXPLORING or slot < 0 or slot >= offer.size() or offer[slot] != EventKind.FIGHT:
		push_warning("Adventure: a fight event is required")
		return false
	active_fight = FightKind.NORMAL
	if is_boss_pending():
		active_fight = FightKind.MID_BOSS if bosses_won % 2 == 0 else FightKind.ULTIMATE_BOSS
	active_slot = slot
	phase = Phase.IN_COMBAT
	changed.emit()
	return true

func challenge_boss() -> bool:
	if phase != Phase.EXPLORING:
		push_warning("Adventure: a boss can only be challenged while exploring")
		return false
	active_fight = FightKind.MID_BOSS if bosses_won % 2 == 0 else FightKind.ULTIMATE_BOSS
	active_slot = -1
	phase = Phase.IN_COMBAT
	changed.emit()
	return true

func cancel_fight() -> void:
	if phase != Phase.IN_COMBAT:
		push_warning("Adventure: no fight to cancel")
		return
	active_slot = -1
	phase = Phase.EXPLORING
	changed.emit()

func finish_fight(won: bool, remaining_soulfire: int) -> bool:
	if phase != Phase.IN_COMBAT or remaining_soulfire < 0 or (won and remaining_soulfire == 0):
		push_warning("Adventure: invalid combat result")
		return false
	soulfire = remaining_soulfire
	if not won:
		phase = Phase.LOST
		active_slot = -1
		changed.emit()
		return true
	if active_fight == FightKind.NORMAL:
		_gain_points(1)
	else:
		_gain_points(5)
		boss_meter -= BOSS_THRESHOLD
		bosses_won += 1
	if bosses_won == TOTAL_BOSSES:
		phase = Phase.WON
	else:
		phase = Phase.EXPLORING
		if active_slot >= 0:
			_replace_event(active_slot)
	active_slot = -1
	changed.emit()
	return true

func _gain_points(amount: int) -> void:
	exploration_points += amount
	boss_meter += amount

func _replace_event(slot: int) -> void:
	var fight_count: int = offer.count(EventKind.FIGHT)
	if offer[slot] == EventKind.FIGHT:
		fight_count -= 1
	offer[slot] = EventKind.FIGHT if fight_count == 0 else _random.randi_range(0, EventKind.size() - 1) as EventKind

func _random_non_fight() -> EventKind:
	return _random.randi_range(EventKind.SHOP, EventKind.HEALING) as EventKind
