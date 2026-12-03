extends RefCounted
class_name CombatLocationData

var player_capture_threshold = SignalInt.new(10)
var player_capture_current = SignalInt.new(0)
var opponent_capture_threshold = SignalInt.new(10)
var opponent_capture_current = SignalInt.new(0)
var isCombatResolved: SignalBool = SignalBool.new(false)
var isCombatStarted: bool = false
