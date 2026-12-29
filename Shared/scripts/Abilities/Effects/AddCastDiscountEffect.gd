extends Effect
class_name AddCastDiscountEffect

func create_events(parameters: Dictionary, context: EffectExecutionContext) -> Array[GameEventScript]:
	var valid_cards: String = str(parameters.get("ValidCards", ""))
	var discount_amount: int = int(parameters.get("Amount", 1))
	if valid_cards.is_empty() or not CardFilter.is_valid(valid_cards) or discount_amount <= 0:
		_event_creation_failed = true
		push_error("AddCastDiscount: a valid ValidCards filter and positive Amount are required")
		return []
	return [context.event(EffectType.Type.ADD_CAST_DISCOUNT, parameters)]

func validate_parameters(parameters: Dictionary) -> bool:
	var valid_cards: String = str(parameters.get("ValidCards", ""))
	return not valid_cards.is_empty() and CardFilter.is_valid(valid_cards) \
		and int(parameters.get("Amount", 1)) > 0

func get_description(parameters: Dictionary) -> String:
	return "Reduce the next matching card's cost by " + str(parameters.get("Amount", 1))
