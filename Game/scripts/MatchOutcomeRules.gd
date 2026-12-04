extends RefCounted
class_name MatchOutcomeRules

enum Result { ONGOING, VICTORY, DEFEAT }

## Emitted before rewards/reset, preserving the existing presentation ordering.
signal location_capturing(index: int, by_player: bool)

var _runtime_ref: WeakRef
var _data: GameData:
	get:
		return (_runtime_ref.get_ref() as MatchRuntime).data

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
	var progress: SignalInt = location.player_capture_current if by_player else location.opponent_capture_current
	progress.value += damage

func check_captures() -> void:
	for index: int in range(_data.combatLocationDatas.size()):
		var location: CombatLocationData = _data.get_combat_location(index)
		if location.opponent_capture_current.value >= location.opponent_capture_threshold.value:
			capture(index, false)
		elif location.player_capture_current.value >= location.player_capture_threshold.value:
			capture(index, true)

func capture(index: int, by_player: bool) -> void:
	var location: CombatLocationData = _data.get_combat_location(index)
	if not location:
		return
	location_capturing.emit(index, by_player)
	var lieutenant: LieutenantData = _data.get_lieutenant_data_by_role(_lieutenant_role(index))
	if by_player:
		_data.add_player_points(1)
		_data.increase_danger_level()
		location.player_capture_threshold.value += 5
		if lieutenant:
			lieutenant.reset_since_last_conquest()
			lieutenant.player_wins += 1
	else:
		_data.damage_player(1)
		_data.add_gold(1)
		location.opponent_capture_threshold.value += 5
		if lieutenant:
			lieutenant.lieutenant_wins += 1
	location.opponent_capture_current.value = 0
	location.player_capture_current.value = 0

static func _lieutenant_role(index: int) -> String:
	match index:
		0: return "aggro"
		1: return "control"
		2: return "combo"
		_: return ""
