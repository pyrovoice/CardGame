extends RefCounted
class_name InteractionCoordinator

signal changed

## Owns input restrictions and synchronous cleanup for asynchronous interactions.
## Operations register cleanup before side effects and check is_open after awaits.
enum Kind { CAST, ABILITY, SELECTION, CHOICE, PLACEMENT, TRIGGER }

class CancellationScope extends RefCounted:
	var cancelled: bool = false
	var parent: CancellationScope

	func is_cancelled() -> bool:
		return cancelled or (parent != null and parent.is_cancelled())

class Session extends RefCounted:
	signal settled
	var kind: Kind
	var parent: Session
	var source: CardData
	var result: Variant = null
	var is_open: bool = true
	var cancelled: bool = false
	var cancellation := CancellationScope.new()
	var cancellation_target: CancellationScope
	## One-shot gate for a real prompt opened by an immediate child session.
	## Return false to abort presentation. Automatic choices never consume it.
	var before_prompt: Callable
	## Gate failure is distinct from a child's normal decline/cancellation.
	var before_prompt_failed: bool = false
	var _cleanups: Array[Callable] = []

	func add_cleanup(cleanup: Callable) -> void:
		if not is_open:
			push_error("Cannot register cleanup on a closed interaction")
			return
		_cleanups.append(cleanup)

var _sessions: Array[Session] = []
var _stopped: bool = false
var _lifetime := CancellationScope.new()

func cancellation_scope() -> CancellationScope:
	return current().cancellation if current() else _lifetime

func is_stopped() -> bool:
	return _stopped

func is_busy() -> bool:
	return not _sessions.is_empty()

func owns(session: Session) -> bool:
	return session != null and session.is_open and current() == session

func current() -> Session:
	return _sessions.back() if not _sessions.is_empty() else null

func casting_card_data() -> CardData:
	for index: int in range(_sessions.size() - 1, -1, -1):
		var session: Session = _sessions[index]
		if session.kind == Kind.CAST and is_instance_valid(session.source):
			return session.source
	return null

func run(kind: Kind, operation: Callable, source: CardData = null, parent: Session = null) -> Variant:
	if _stopped or (is_busy() and (parent != current() or not parent.is_open)) \
			or (parent != null and (not parent.is_open or parent != current())):
		print("Interaction rejected: another interaction owns player input")
		return null
	if parent and parent.kind in [Kind.SELECTION, Kind.CHOICE, Kind.PLACEMENT]:
		print("Interaction rejected: a prompt cannot start another interaction")
		return null
	var session := Session.new()
	session.kind = kind
	session.source = source
	session.parent = parent
	session.cancellation.parent = parent.cancellation if parent else _lifetime
	_sessions.append(session)
	changed.emit()
	_execute(session, operation)
	if session.is_open:
		await session.settled
	return session.result

func _execute(session: Session, operation: Callable) -> void:
	var result: Variant = await operation.call(session)
	if session.is_open:
		_close(session, false, result)

func cancel_current() -> void:
	if current():
		_close(current(), true)

func shutdown() -> void:
	_stopped = true
	_lifetime.cancelled = true
	if not _sessions.is_empty():
		_close(_sessions.front(), true)
	changed.emit()

func _close(session: Session, cancelled: bool, result: Variant = null) -> void:
	if not session.is_open:
		return
	session.is_open = false
	# A bound hook can reference its own session; release it even if never used.
	session.before_prompt = Callable()
	session.cancelled = cancelled
	session.cancellation.cancelled = cancelled
	if cancelled and session.cancellation_target:
		session.cancellation_target.cancelled = true
	while current() != session:
		_close(current(), true)
	for index: int in range(session._cleanups.size() - 1, -1, -1):
		var cleanup: Callable = session._cleanups[index]
		if cleanup.is_valid():
			cleanup.call()
	session._cleanups.clear()
	session.result = result
	_sessions.erase(session)
	session.settled.emit()
	changed.emit()
