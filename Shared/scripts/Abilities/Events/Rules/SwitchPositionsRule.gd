extends "res://Shared/scripts/Abilities/Events/EventRule.gd"

func apply(game_context: Game) -> Array[CardData]:
	var target: CardData = event.parameters.get("TargetCard")
	if not event.source or not target:
		push_error("SwitchPositionsEvent: both cards are required")
		application_succeeded = false
		return []
	if not game_context.exchange_card_positions_in_combat(event.source, target):
		application_succeeded = false
		return []
	var card_node: Card = event.source.get_card_object()
	if card_node and is_instance_valid(card_node):
		applied_data["presentation"] = {"position": card_node.global_position, "text": "Elusive!", "color": Color.CYAN}
	return [event.source, target]
