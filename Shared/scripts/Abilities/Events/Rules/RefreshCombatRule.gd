extends "res://Shared/scripts/Abilities/Events/EventRule.gd"

func apply(game_context: MatchRuntime) -> Array[CardData]:
	var index: Variant = event.parameters.get("LocationIndex")
	var reward: Variant = event.parameters.get("RefreshReward", false)
	if not index is int or not reward is bool:
		push_error("RefreshCombat: invalid location or reward parameter")
		application_succeeded = false
		return []
	if not game_context.combat.refresh_combat(index, reward):
		push_error("RefreshCombat: could not refresh location " + str(index))
		application_succeeded = false
		return []
	applied_data = {"location_index": index, "refresh_reward": reward}
	return []
