extends RefCounted
class_name MatchOutcomeRules

enum Result { ONGOING, VICTORY, DEFEAT }

## Emitted after sacrifice cleanup, before rewards/reset. A tie emits both sides.
signal location_capturing(index: int, by_player: bool)

const GameEventScript = preload("res://Shared/scripts/Abilities/Events/GameEvent.gd")
const MAX_CAPTURE_WAVES: int = 100

class CaptureResolution:
	var data: GameData
	var location: CombatLocationData
	var index: int
	var reset_revision: int
	var player_won: bool
	var opponent_won: bool
	var cleanup_complete: bool = false

var _captures: Array[CaptureResolution] = []
var capture_step_active: bool = false
var _post_combat_check_pending: bool = false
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

func apply_location_damage(index: int, damage: int, by_player: bool, combat_damage: bool = false) -> int:
	if damage <= 0:
		return 0
	var location: CombatLocationData = _data.get_combat_location(index)
	if not location:
		return 0
	if _runtime.is_gameplay_cancelled():
		return 0
	var player_side: bool = not by_player
	var applied_damage: int = location.prevent_location_damage(damage, player_side)
	if applied_damage <= 0:
		return 0
	var life: SignalInt = location.player_life if player_side else location.opponent_life
	location.record_damage(applied_damage, by_player, combat_damage)
	life.value -= applied_damage
	_runtime.request_state_based_actions()
	return applied_damage

func check_captures() -> void:
	await resolve_capture_step()

## Nested combat can finish inside an effect or trigger. The outer queue must
## settle first; an active capture step already takes another snapshot.
func request_post_combat_captures() -> void:
	if _runtime.is_gameplay_cancelled() or capture_step_active:
		return
	_post_combat_check_pending = true
	await flush_post_combat_captures()

func flush_post_combat_captures() -> void:
	if not _post_combat_check_pending or _runtime.is_gameplay_cancelled() \
			or capture_step_active or _runtime.combat.is_resolving_combat() \
			or _runtime.resolution.is_resolving_triggers or _runtime.resolution.is_checking_state \
			or _runtime.resolution.effect_depth > 0 or _runtime.event_batch_depth > 0 \
			or _runtime.state_based_defer_depth > 0:
		return
	_post_combat_check_pending = false
	await resolve_capture_step()

## Ordinary state checks never capture locations.
func resolve_capture_step() -> bool:
	if _runtime.is_gameplay_cancelled():
		return false
	# The current step will take another snapshot after its triggers settle.
	if capture_step_active:
		return false
	if _runtime.resolution.is_resolving_triggers or _runtime.resolution.is_checking_state \
			or _runtime.resolution.effect_depth > 0 \
			or _runtime.event_batch_depth > 0 or _runtime.state_based_defer_depth > 0:
		push_error("Cannot begin a capture step while resolution is busy")
		return false
	capture_step_active = true
	var completed: bool = true
	var waves: int = 0
	while not _runtime.is_gameplay_cancelled():
		collect_captures()
		if not has_pending_captures():
			break
		if waves >= MAX_CAPTURE_WAVES:
			push_error("Capture step exceeded %d waves; stopping the match" % MAX_CAPTURE_WAVES)
			_runtime.shutdown()
			completed = false
			break
		waves += 1
		await _runtime.resolve_queue()
		if has_pending_captures() and not _runtime.is_gameplay_cancelled():
			push_error("Capture step could not advance its pending wave; stopping the match")
			_runtime.shutdown()
			completed = false
			break
	capture_step_active = false
	if _runtime.is_gameplay_cancelled():
		return false
	if completed:
		_runtime.request_state_based_actions()
		await _runtime.resolve_queue()
	return completed and not _runtime.is_gameplay_cancelled()

## Snapshot eligible locations and their winners; the queue owns completion.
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
	_post_combat_check_pending = false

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

## Called only by ResolutionCoordinator. Sacrifice triggers remain queued until
## every capture in the current wave has completed its cleanup and rewards.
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
		_runtime.lingering_controller.cleanup_capture(pending.index)
		var cards: Array[CardData] = []
		for zone: GameZone.e in GameZone.zones_at_location(pending.index):
			cards.append_array(_data.get_cards_in_zone(zone))
		_runtime.presentation.begin_movement_batch()
		_runtime.event_batch_depth += 1
		for card: CardData in cards:
			if not _capture_is_current(pending):
				break
			var origin: GameZone.e = _data.get_card_zone(card)
			if not GameZone.is_in_play(origin) or GameZone.location_index_of(origin) != pending.index:
				continue
			if card.hasType(CardData.CardType.CREATURE) and card.has_keyword("Survivor"):
				KeywordRegistry.on_keyword_applied(card, "Survivor", _runtime)
			var context: ResolutionContext = ResolutionContext.new()
			context.bind_interaction(_runtime.interactions)
			context.event_owner = GameEventScript.Owner.PLAYER if card.playerControlled else GameEventScript.Owner.OPPONENT
			context.owner_role = "" if card.playerControlled else card.lieutenant_role
			var request := MoveRequest.new(card,
				GameZone.e.GRAVEYARD_PLAYER if card.playerOwned else GameZone.e.GRAVEYARD_OPPONENT)
			request.origin = origin
			request.cause = "Sacrifice"
			request.context = context
			request.capture_sacrifice = true
			await _runtime.execute_move_request(request)
		_runtime.event_batch_depth -= 1
		await _runtime.presentation.finish_movement_batch()
		pending.cleanup_complete = true
		return
	if pending.player_won:
		location_capturing.emit(pending.index, true)
	if pending.opponent_won and not _runtime.is_gameplay_cancelled():
		location_capturing.emit(pending.index, false)
	if _runtime.is_gameplay_cancelled() or pending.data != _data \
			or pending.location != _data.get_combat_location(pending.index) \
			or pending.reset_revision != pending.location.reset_revision:
		_captures.erase(pending)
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
	if pending.opponent_won:
		pending.location.decrease_base_danger()
	pending.location.reset_life()
	_captures.erase(pending)
	_runtime.request_state_based_actions()

static func _lieutenant_role(index: int) -> String:
	match index:
		0: return "aggro"
		1: return "control"
		2: return "combo"
		_: return ""

func _capture_is_current(pending: CaptureResolution) -> bool:
	return not _runtime.is_gameplay_cancelled() and pending in _captures and pending.data == _data \
		and pending.location == _data.get_combat_location(pending.index) \
		and pending.reset_revision == pending.location.reset_revision
