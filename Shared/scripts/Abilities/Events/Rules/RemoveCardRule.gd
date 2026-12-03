extends "res://Shared/scripts/Abilities/Events/EventRule.gd"

func apply(game_context: MatchRuntime) -> Array[CardData]:
	var card: CardData = event.parameters.get("TargetCard")
	if not card:
		push_error("RemoveCardEvent: target card is required")
		application_succeeded = false
		return []
	if game_context.game_data.get_card_zone(card) == GameZone.e.UNKNOWN:
		application_succeeded = false
		return []
	game_context.unregister_card_abilities(card)
	game_context.game_data.remove_card_from_zone(card)
	game_context.presentation.destroy_card(card)
	return [card]
