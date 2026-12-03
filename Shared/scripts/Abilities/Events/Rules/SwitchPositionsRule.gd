extends "res://Shared/scripts/Abilities/Events/EventRule.gd"

func apply(game_context: MatchRuntime) -> Array[CardData]:
	var target: CardData = event.parameters.get("TargetCard")
	if not event.source or not target:
		push_error("SwitchPositionsEvent: both cards are required")
		application_succeeded = false
		return []
	if not game_context.exchange_card_positions_in_combat(event.source, target):
		application_succeeded = false
		return []
	applied_data["presentation"] = {"card": event.source, "text": "Elusive!", "color": Color.CYAN}
	return [event.source, target]
