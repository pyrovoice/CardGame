extends "res://Shared/scripts/Abilities/Events/EventRule.gd"

static func numeric_parameters(_type: EffectType.Type) -> Dictionary:
	return {"Amount": 1}

func _init(p_event: GameEventScript) -> void:
	super(p_event)
	event.parameters["Amount"] = resolve_numeric(event.parameters.get("Amount", 1))

func apply(game_context: MatchRuntime) -> Array[CardData]:
	if not require_owner():
		return []
	var amount: int = resolve_numeric(event.parameters.get("Amount", 1))
	if amount < 0:
		push_error("LoseGoldEvent: loss cannot be negative")
		application_succeeded = false
		return []
	if GameEventScript.recipient_owner(event.parameters, event.eventOwner) == GameEventScript.Owner.PLAYER:
		game_context.game_data.lose_player_gold(amount)
	else:
		owner_gold_pool(game_context).value -= amount
	applied_data = {"amount": amount, "location_index": event.parameters.get("LocationIndex", -1),
		"timing": event.parameters.get("Timing", "")}
	if event.source:
		return [event.source]
	return []
