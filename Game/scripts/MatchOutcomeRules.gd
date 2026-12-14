extends RefCounted
class_name MatchOutcomeRules

enum Result { ONGOING, VICTORY, DEFEAT }

## Emitted after sacrifice triggers settle, before rewards/reset. A tie emits both sides.
signal location_capturing(index: int, by_player: bool)

const GameEventScript = preload("res://Shared/scripts/Abilities/Events/GameEvent.gd")

class CaptureResolution:
	var data: GameData
	var location: CombatLocationData
	var index: int
	var reset_revision: int
	var player_won: bool
	var opponent_won: bool
	var cleanup_complete: bool = false

var _captures: Array[CaptureResolution] = []
var _runtime_ref: WeakRef
var _runtime: MatchRuntime:
	get:
		return _runtime_ref.get_ref() as MatchRuntime
var _data: GameData:
	get:
		return _runtime.data

func _init(runtime: MatchRuntime) -> void:
	_runtime_ref = weakref(runtime)

func result() -> Result:
	if _data.player_life.value <= 0:
		return Result.DEFEAT
	if _data.player_points.value >= 6:
		return Result.VICTORY
	return Result.ONGOING

func apply_location_damage(index: int, damage: int, by_player: bool) -> void:
	if damage <= 0:
		return
	var location: CombatLocationData = _data.get_combat_location(index)
	if not location:
		return
	if _runtime.is_gameplay_cancelled():
		return
	var life: SignalInt = location.opponent_life if by_player else location.player_life
	life.value -= damage
	_runtime.request_state_based_actions()

func check_captures() -> void:
	_runtime.request_state_based_actions()
	await _runtime.resolve_queue()

## State checks only enqueue captures; the queue owns cleanup and completion.
func collect_captures() -> void:
	for index: int in range(_data.combatLocationDatas.size()):
		var location: CombatLocationData = _data.get_combat_location(index)
		if location.player_life.value > 0 and location.opponent_life.value > 0:
			continue
		_enqueue_capture(index, location.player_life.value >= location.opponent_life.value,
			location.opponent_life.value >= location.player_life.value)

func capture(index: int, by_player: bool) -> void:
	_enqueue_capture(index, by_player, not by_player)
	await _runtime.resolve_queue()

func has_pending_captures() -> bool:
	return not _captures.is_empty()

func needs_capture_cleanup() -> bool:
	var pending: CaptureResolution = _next_advanceable_capture()
	return pending != null and not pending.cleanup_complete

func has_advanceable_captures() -> bool:
	return _next_advanceable_capture() != null

func _next_advanceable_capture() -> CaptureResolution:
	for pending: CaptureResolution in _captures:
		if not _runtime.resolution.is_capture_cleanup_deferred(pending.index):
			return pending
	return null

func is_capture_pending(index: int) -> bool:
	for pending: CaptureResolution in _captures:
		if pending.data == _data and pending.index == index:
			return true
	return false

func cancel_pending_captures() -> void:
	_captures.clear()

func _enqueue_capture(index: int, player_won: bool, opponent_won: bool) -> void:
	var location: CombatLocationData = _data.get_combat_location(index)
	if not location or _runtime.is_gameplay_cancelled() or is_capture_pending(index):
		return
	var pending: CaptureResolution = CaptureResolution.new()
	pending.data = _data
	pending.location = location
	pending.index = index
	pending.reset_revision = location.reset_revision
	pending.player_won = player_won
	pending.opponent_won = opponent_won
	_captures.append(pending)

## Called only by ResolutionCoordinator. Cleanup is a movement batch; queued
## death/sacrifice triggers resolve before the queue calls this again to reward.
func advance_capture() -> void:
	if _runtime.is_gameplay_cancelled():
		return
	var pending: CaptureResolution = _next_advanceable_capture()
	if pending == null:
		return
	if pending.data != _data or pending.location != _data.get_combat_location(pending.index) \
			or pending.reset_revision != pending.location.reset_revision:
		_captures.erase(pending)
		_runtime.request_state_based_actions()
		return
	if not pending.cleanup_complete:
		pending.location.clear_lingering()
		var cards: Array[CardData] = []
		for zone: GameZone.e in GameZone.zones_at_location(pending.index):
			cards.append_array(_data.get_cards_in_zone(zone))
		_runtime.presentation.begin_movement_batch()
		_runtime.event_batch_depth += 1
		for card: CardData in cards:
			if _runtime.is_gameplay_cancelled():
				break
			var origin: GameZone.e = _data.get_card_zone(card)
			if not GameZone.is_in_play(origin) or GameZone.location_index_of(origin) != pending.index:
				continue
			var context: ResolutionContext = ResolutionContext.new()
			context.bind_interaction(_runtime.interactions)
			context.event_owner = GameEventScript.Owner.PLAYER if card.playerControlled else GameEventScript.Owner.OPPONENT
			context.owner_role = "" if card.playerControlled else card.lieutenant_role
			await _runtime.execute_move_card(card,
				GameZone.e.GRAVEYARD_PLAYER if card.playerOwned else GameZone.e.GRAVEYARD_OPPONENT,
				origin, -1, "Sacrifice", null, context)
		_runtime.event_batch_depth -= 1
		await _runtime.presentation.finish_movement_batch()
		pending.cleanup_complete = true
		return
	if pending.player_won:
		location_capturing.emit(pending.index, true)
	if pending.opponent_won:
		location_capturing.emit(pending.index, false)
	if _runtime.is_gameplay_cancelled() or pending.data != _data \
			or pending.location != _data.get_combat_location(pending.index) \
			or pending.reset_revision != pending.location.reset_revision:
		return
	var lieutenant: LieutenantData = _data.get_lieutenant_data_by_role(_lieutenant_role(pending.index))
	if pending.player_won:
		_data.add_player_points(1)
		if lieutenant:
			lieutenant.reset_since_last_conquest()
			lieutenant.player_wins += 1
	if pending.opponent_won:
		_data.damage_player(1)
		_data.add_gold(1)
		if lieutenant:
			lieutenant.lieutenant_wins += 1
	pending.location.reset_accumulated_danger()
	if pending.player_won:
		pending.location.increase_base_danger()
	pending.location.reset_life()
	_captures.erase(pending)
	_runtime.request_state_based_actions()

static func _lieutenant_role(index: int) -> String:
	match index:
		0: return "aggro"
		1: return "control"
		2: return "combo"
		_: return ""
