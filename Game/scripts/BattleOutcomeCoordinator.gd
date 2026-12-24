extends RefCounted
class_name BattleOutcomeCoordinator

var _game_ref: WeakRef
var _game: Game:
	get:
		return _game_ref.get_ref() as Game
var finished: bool = false
var _recorded_destination: String = ""

func _init(game: Game) -> void:
	_game_ref = weakref(game)
	game.runtime.outcomes.location_capturing.connect(_present_capture)
	game.runtime.battle_finished.connect(finish)

func disconnect_presentation() -> void:
	if _game.runtime.battle_finished.is_connected(finish):
		_game.runtime.battle_finished.disconnect(finish)
	if _game.runtime.outcomes.location_capturing.is_connected(_present_capture):
		_game.runtime.outcomes.location_capturing.disconnect(_present_capture)

func apply_location_damage(damage: int, player_damage: bool, view: CombatZone) -> void:
	if damage <= 0:
		return
	var index: int = _game.game_view.get_combat_zones().find(view)
	_game.runtime.apply_location_damage(index, damage, player_damage)

func check_battle_end() -> bool:
	if _game.runtime.outcomes.has_pending_captures():
		return false
	var result: MatchOutcomeRules.Result = _game.runtime.outcomes.result()
	if result == MatchOutcomeRules.Result.ONGOING:
		return false
	finish(result == MatchOutcomeRules.Result.VICTORY)
	return true

func check_captures() -> void:
	await _game.runtime.outcomes.check_captures()

func capture(view: CombatZone, by_player: bool) -> void:
	await _game.runtime.outcomes.capture(_game.game_view.get_combat_zones().find(view), by_player)

func _present_capture(index: int, by_player: bool) -> void:
	var view: CombatZone = _game.game_view.get_combat_zones()[index]
	AnimationsManagerAL.show_floating_text(_game, view.global_position,
		str(view.name) + " CAPTURED!", Color.GOLD if by_player else Color.PURPLE)

func finish(won: bool) -> void:
	if finished:
		return
	finished = true
	_game.runtime.finished = true
	var destination: String = record_result(won)
	if destination.is_empty():
		finished = false
		_game.runtime.finished = false
		return
	_game.call_deferred("_change_scene_after_combat", destination)

func record_result(won: bool) -> String:
	# Navigation may fail after the run has already consumed this result.
	# Keep that committed handoff stable, including for compatibility callers.
	if not _recorded_destination.is_empty():
		return _recorded_destination
	var destination: String = "res://MainMenu/scenes/MainMenu.tscn"
	if AdventureRunAL.state and AdventureRunAL.state.phase == AdventureRunState.Phase.IN_COMBAT:
		if not AdventureRunAL.state.finish_fight(won, maxi(0, _game.game_data.player_life.getValue())):
			push_error("Game: could not report the combat result")
			return ""
		destination = "res://adventure/adventure_ui.tscn"
	_recorded_destination = destination
	return destination
