extends RefCounted
class_name TurnCoordinator

const GameEventScript = preload("res://Shared/scripts/Abilities/Events/GameEvent.gd")

var _game_ref: WeakRef
var _game: MatchRuntime:
	get:
		return _game_ref.get_ref() as MatchRuntime

func _init(game: MatchRuntime) -> void:
	_game_ref = weakref(game)

func start_turn(skip_first_turn: bool = false) -> bool:
	var lock: PlayerControlLock.Lock = _game.playerControlLock.addLock()
	var completed: bool = await _run_turn(skip_first_turn)
	_game.playerControlLock.removeLock(lock)
	return completed

func _run_turn(skip_first_turn: bool) -> bool:
	if _game.is_gameplay_cancelled():
		return false
	if not skip_first_turn:
		if _game.finished or _game.combat.has_active_combat() or _game.combat.has_available_combat():
			return false
		await trigger_phase("EndOfTurn")
		if _game.is_gameplay_cancelled():
			return false
		_game._refill_decks_at_end_of_turn()
		await trigger_phase("BetweenTurns")
		if _game.is_gameplay_cancelled():
			return false
		_game.game_data.start_new_turn()
		_game.reset_all_card_turn_tracking()
		_game.game_data.reset_combat_resolution_flags()
		await _game.emit_timing_event(&"TurnResourcesReady", {"Recipient": GameEventScript.Owner.PLAYER})
		if _game.is_gameplay_cancelled():
			return false
	await _run_turn_start_draws(skip_first_turn)
	if _game.is_gameplay_cancelled():
		return false
	_game.game_data.setOpponentGold()
	if _game.is_gameplay_cancelled():
		return false
	await _game.emit_timing_event(&"TurnResourcesReady", {"Recipient": GameEventScript.Owner.OPPONENT})
	if _game.is_gameplay_cancelled():
		return false
	await _game.opponent_ai.execute_main_phase()
	if _game.is_gameplay_cancelled():
		return false
	_game.trigger_queue.begin_batch()
	_game.opponent_turn_ended.emit()
	await _game.resolution.resolve_immediate(_game.interactions.cancellation_scope())
	_game.trigger_queue.end_batch()
	if _game.is_gameplay_cancelled():
		return false
	await _game.resolve_queue()
	return not _game.is_gameplay_cancelled()

func _run_turn_start_draws(skip_first_turn: bool) -> void:
	_game.trigger_queue.begin_batch()
	if not skip_first_turn:
		await trigger_phase("BeginningOfTurn")
		if not _game.is_gameplay_cancelled():
			await _game.drawCard(3, true, "TurnStart")
	for lieutenant: LieutenantData in _game.game_data.lieutenant_datas:
		if _game.is_gameplay_cancelled():
			break
		await _game.drawLieutenantCards(lieutenant, 3)
	_game.trigger_queue.end_batch()
	if not _game.is_gameplay_cancelled():
		await _game.resolve_queue()

func trigger_phase(phase_name: String) -> void:
	if _game.is_gameplay_cancelled():
		return
	match phase_name:
		"BetweenTurns":
			_game.trigger_queue.begin_batch()
			_game.between_turns.emit()
			await _game.resolution.resolve_immediate(_game.interactions.cancellation_scope())
			_game.trigger_queue.end_batch()
			await _game.resolve_queue()
		"BeginningOfTurn":
			await _game.emit_game_event(TriggeredAbility.GameEventType.BEGINNING_OF_TURN, null)
		"EndOfTurn":
			await _game.emit_game_event(TriggeredAbility.GameEventType.END_OF_TURN, null)
			if _game.is_gameplay_cancelled():
				return
			await _game.emit_game_event(TriggeredAbility.GameEventType.END_OF_TURN_CLEANUP, null)
		"TurnStarted":
			await _game.emit_game_event(TriggeredAbility.GameEventType.TURN_STARTED, null)
