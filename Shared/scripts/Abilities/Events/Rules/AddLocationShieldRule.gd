extends "res://Shared/scripts/Abilities/Events/EventRule.gd"

static func numeric_parameters(_type: EffectType.Type) -> Dictionary:
	return {"NumDamage": 0}

func apply(game_context: MatchRuntime) -> Array[CardData]:
	var index: int = int(event.parameters.get("LocationIndex", -1))
	var amount: int = resolve_numeric(event.parameters.get("NumDamage", 0))
	if not require_owner():
		return []
	if not game_context.outcomes or index < 0 or index >= game_context.data.combatLocationDatas.size() \
			or amount < 0:
		push_error("AddLocationShieldEvent: invalid location or amount")
		application_succeeded = false
		return []
	var player_side: bool = event.eventOwner == Owner.PLAYER
	game_context.data.combatLocationDatas[index].add_location_shield(player_side, amount)
	applied_data = {"amount": amount, "location_index": index, "player_side": player_side}
	return []
