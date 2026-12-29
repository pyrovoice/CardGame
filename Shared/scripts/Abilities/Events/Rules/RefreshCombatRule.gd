extends "res://Shared/scripts/Abilities/Events/EventRule.gd"

func apply(game_context: MatchRuntime) -> Array[CardData]:
	var index: Variant = event.parameters.get("LocationIndex")
	if not index is int:
		push_error("RefreshCombat: invalid location")
		application_succeeded = false
		return []
	if not game_context.combat.refresh_combat(index):
		push_error("RefreshCombat: could not refresh location " + str(index))
		application_succeeded = false
		return []
	applied_data = {"location_index": index}
	return []
