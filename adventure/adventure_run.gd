extends Node

var state: AdventureRunState
var player_data: PlayerData = PlayerDataAL

func start_run(archetype_id: String = "") -> bool:
	if archetype_id.is_empty() and player_data.is_archetype_unlocked(DeckConfigAL.current_archetype_id):
		archetype_id = DeckConfigAL.current_archetype_id
	var snapshot: Dictionary = MetaTrees.snapshot_run(player_data, archetype_id)
	if snapshot.is_empty():
		push_error("Adventure: selected archetype is not unlocked")
		return false
	var common: Dictionary = snapshot["common"]
	var archetype: Dictionary = snapshot["archetype"]
	var new_state: AdventureRunState = AdventureRunState.new(true)
	new_state.meta_snapshot = snapshot
	new_state.player_location_life_bonus = int(common["life_bonus"]) + int(archetype["life_bonus"])
	state = new_state
	return true

func clear_run() -> void:
	state = null
