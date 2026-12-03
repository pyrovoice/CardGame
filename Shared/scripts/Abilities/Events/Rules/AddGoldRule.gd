extends "res://Shared/scripts/Abilities/Events/EventRule.gd"

static func numeric_parameters(_type: EffectType.Type) -> Dictionary:
	return {"Amount": 1}

func _init(p_event: GameEventScript) -> void:
	super(p_event)
	event.parameters["Amount"] = resolve_numeric(event.parameters.get("Amount", event.parameters.get("NumCards", 1)))

func apply(game_context: MatchRuntime) -> Array[CardData]:
	if not require_owner():
		return []
	var amount: int = resolve_numeric(event.parameters.get("Amount", event.parameters.get("NumCards", 1)))
	owner_gold_pool(game_context).value += amount
	applied_data = {"amount": amount}
	if event.source:
		return [event.source]
	return []
