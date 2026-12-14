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
	var was_in_play: bool = GameZone.is_in_play(game_context.game_data.get_card_zone(card))
	game_context.unregister_card_abilities(card)
	if not game_context.game_data.remove_card_from_zone(card):
		push_error("RemoveCardEvent: failed to remove " + card.cardName)
		application_succeeded = false
		return []
	var released_cards: Array[Dictionary] = game_context.game_data.take_compartment_cards(card) \
		if was_in_play else []
	if was_in_play:
		game_context.game_data.clear_tracked_exiles(card)
	game_context.presentation.destroy_card(card)
	await game_context.movement.release_compartment_cards(card, released_cards,
		ResolutionContext.from_parameters(event.parameters))
	return [card]
