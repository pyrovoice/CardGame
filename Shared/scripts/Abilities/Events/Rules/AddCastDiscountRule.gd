extends "res://Shared/scripts/Abilities/Events/EventRule.gd"

static func numeric_parameters(_type: EffectType.Type) -> Dictionary:
	return {"Amount": 1}

func _init(p_event: GameEventScript) -> void:
	super(p_event)
	event.parameters["Amount"] = resolve_numeric(event.parameters.get("Amount", 1))

func apply(game_context: MatchRuntime) -> Array[CardData]:
	if not require_owner():
		return []
	var valid_cards: String = str(event.parameters.get("ValidCards", ""))
	var amount: int = resolve_numeric(event.parameters.get("Amount", 1))
	if amount <= 0 or not CardFilter.is_valid(valid_cards):
		push_error("AddCastDiscountEvent: invalid card filter or amount")
		application_succeeded = false
		return []
	var discount_id: int = game_context.data.add_next_cast_cost_discount(
		event.eventOwner == Owner.PLAYER, valid_cards, amount)
	if discount_id < 0:
		application_succeeded = false
		return []
	applied_data = {"discount_id": discount_id, "amount": amount, "valid_cards": valid_cards}
	return []
