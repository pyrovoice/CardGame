extends RefCounted
class_name PlayerCommandQueue

signal command_settled(command: PlayerCommand)

var _game_ref: WeakRef
var _game: Game:
	get:
		return _game_ref.get_ref() as Game
var _pending: Array[PlayerCommand] = []
var _executing: PlayerCommand
var _permit: PlayerCommand.ExecutionPermit
var _drain_scheduled: bool = false
var _stopped: bool = false

func _init(game: Game) -> void:
	_game_ref = weakref(game)

func connect_readiness_signals() -> void:
	_game.interactions.changed.connect(schedule)
	_game.playerControlLock.changed.connect(schedule)
	_game.game_view.blocking_presentation_changed.connect(schedule)

func pending_commands() -> Array[PlayerCommand]:
	return _pending.duplicate()

func is_stopped() -> bool:
	return _stopped

func has_pending(card: CardData) -> bool:
	if _executing and _executing.card == card:
		return true
	for command: PlayerCommand in _pending:
		if command.card == card and command.status == PlayerCommand.Status.QUEUED:
			return true
	return false

func can_issue_commands() -> bool:
	return not _stopped and _game.runtime.player_actions.can_issue_commands()

func can_prepare(card: CardData) -> bool:
	var slot: ExtraDeckSlot = _game.game_data.extra_deck_slot_for_template(card)
	if slot:
		return not _stopped and not _game.interactions.is_stopped() \
			and not _game.selection_manager.is_selecting() and not has_pending(card) \
			and _game.activeHand == _game.game_view.extra_hand and slot.player_owned \
			and not slot.casting and slot.refresh_remaining == 0
	if not _is_source_available(card):
		return false
	var zone: GameZone.e = _game.game_data.get_card_zone(card)
	return (zone != GameZone.e.HAND_PLAYER or _game.activeHand == _game.game_view.player_hand) \
		and (zone != GameZone.e.EXTRA_DECK_PLAYER or _game.activeHand == _game.game_view.extra_hand)

func _is_source_available(card: CardData) -> bool:
	if _stopped or _game.interactions.is_stopped() or _game.selection_manager.is_selecting():
		return false
	if has_pending(card):
		return false
	return _game.runtime.player_actions.is_source_available(card)

func submit(command: PlayerCommand) -> PlayerCommand:
	if _pending.has(command) or _executing == command:
		print("Player command already submitted: ", command.id)
		return command
	var rejection: String = _validate(command, false)
	if not rejection.is_empty():
		command.finish(PlayerCommand.Status.REJECTED, rejection)
		_game.game_view.show_command_rejection(command)
		command_settled.emit(command)
		return command
	_pending.append(command)
	if command.card == null:
		schedule()
		return command
	if command.kind != PlayerCommand.Kind.ACTIVATE:
		_game.game_view.hold_pending_command(command)
	var card: CardData = command.card
	var invalidated: Callable = _invalidate.bind(command)
	card.command_state_changed.connect(invalidated)
	command.settled.connect(func() -> void:
		if card.command_state_changed.is_connected(invalidated):
			card.command_state_changed.disconnect(invalidated), CONNECT_ONE_SHOT)
	schedule()
	return command

func _validate(command: PlayerCommand, executing: bool) -> String:
	if command.status != PlayerCommand.Status.QUEUED:
		return "Command has already been submitted or settled"
	if _stopped:
		return "Game stopped"
	if _game.selection_manager.is_selecting():
		return "Finish the current selection first"
	if _pending.has(command):
		return "Command already queued"
	if command.kind in [PlayerCommand.Kind.DECLARE_ATTACKERS, PlayerCommand.Kind.RESOLVE_COMBAT, PlayerCommand.Kind.END_TURN]:
		if command.card != null:
			return "Unexpected source card"
		for pending: PlayerCommand in _pending:
			if pending.kind == command.kind and pending.destination == command.destination:
				return "Action already queued"
		if _executing and _executing.kind == command.kind and _executing.destination == command.destination:
			return "Action is already executing"
		return _game.runtime.player_actions.validate(command, executing)
	var card: CardData = command.card
	if has_pending(card):
		return "Card already has a pending action"
	var rejection: String = _game.runtime.player_actions.validate(command, executing)
	if not rejection.is_empty():
		return rejection
	if command.extra_deck_slot:
		if not executing and not can_prepare(card):
			return "Extra deck slot is unavailable"
		return ""
	if command.kind in [PlayerCommand.Kind.PLAY, PlayerCommand.Kind.CHANNEL]:
		if not (_is_source_available(card) if executing else can_prepare(card)):
			return "Card is unavailable"
	return ""

func _invalidate(command: PlayerCommand) -> void:
	if command.status != PlayerCommand.Status.QUEUED:
		return
	if command.extra_deck_slot:
		return
	if command.card.zone_revision != command.source_revision or (
		not command.card.playerControlled and not (
			command.kind == PlayerCommand.Kind.ACTIVATE and command.ability.can_be_activated_by_any_player)):
		_reject(command, "Card moved or changed control")

func _reject(command: PlayerCommand, reason: String) -> void:
	_pending.erase(command)
	_game.game_view.release_pending_command(command, true)
	command.finish(PlayerCommand.Status.REJECTED, reason)
	_game.game_view.show_command_rejection(command)
	command_settled.emit(command)
	schedule()

func schedule() -> void:
	if not is_instance_valid(_game):
		return
	if _game.interactions.is_stopped() and not _stopped and _game.is_node_ready():
		cancel()
	if not _game.is_node_ready() or _stopped or _drain_scheduled:
		return
	if _pending.is_empty() or _executing:
		return
	_drain_scheduled = true
	_drain.call_deferred()

func _can_execute() -> bool:
	return not _stopped and _game.runtime.player_actions.can_execute() \
		and not _game.game_view.has_blocking_presentation()

func _drain() -> void:
	_drain_scheduled = false
	if _stopped or not is_instance_valid(_game) or _executing or not _can_execute():
		return
	while not _pending.is_empty() and _can_execute() and not _stopped:
		var command: PlayerCommand = _pending.pop_front()
		if command.status != PlayerCommand.Status.QUEUED:
			continue
		var rejection: String = _validate(command, true)
		if not rejection.is_empty():
			_reject(command, rejection)
			continue
		_executing = command
		command.status = PlayerCommand.Status.EXECUTING
		_game.game_view.release_pending_command(command, false)
		var permit := PlayerCommand.ExecutionPermit.new()
		permit.command = command
		_permit = permit
		var succeeded: bool = await _execute(command, permit)
		permit.active = false
		_permit = null
		if not _stopped:
			if succeeded:
				command.finish(PlayerCommand.Status.COMPLETED)
				command_settled.emit(command)
			else:
				if command.card and command.kind != PlayerCommand.Kind.ACTIVATE:
					_game.game_view.hold_pending_command(command)
				_reject(command, "Action is no longer legal or was cancelled")
		_executing = null
	if not _stopped and _can_execute():
		schedule()

func owns_execution(command: PlayerCommand, permit: PlayerCommand.ExecutionPermit) -> bool:
	return permit != null and permit == _permit and permit.active \
		and permit.command == command and _executing == command \
		and command.status == PlayerCommand.Status.EXECUTING and not _stopped

func _execute(command: PlayerCommand, permit: PlayerCommand.ExecutionPermit) -> bool:
	if not owns_execution(command, permit):
		push_error("PlayerCommandQueue: execution requires the active command permit")
		return false
	return await _game.runtime.player_actions.execute(command)

func cancel() -> void:
	_stopped = true
	if _permit:
		_permit.active = false
	var cancelled: Array[PlayerCommand] = _pending
	_pending = []
	for command: PlayerCommand in cancelled:
		_game.game_view.release_pending_command(command, true)
		command.finish(PlayerCommand.Status.CANCELLED, "Game stopped")
		command_settled.emit(command)
	if _executing:
		_executing.finish(PlayerCommand.Status.CANCELLED, "Game stopped")
		command_settled.emit(_executing)
