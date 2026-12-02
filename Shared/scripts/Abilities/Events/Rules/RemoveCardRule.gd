extends "res://Shared/scripts/Abilities/Events/EventRule.gd"

func apply(game_context: Game) -> Array[CardData]:
	var card: CardData = event.parameters.get("TargetCard")
	if not card:
		push_error("RemoveCardEvent: target card is required")
		application_succeeded = false
		return []
	if game_context.game_data.get_card_zone(card) == GameZone.e.UNKNOWN:
		application_succeeded = false
		return []
	for ability: TriggeredAbility in card.triggered_abilities:
		ability.unregister_from_game(game_context)
	for ability: ActivatedAbility in card.activated_abilities:
		ability.unregister_from_game(game_context)
	for ability: StaticAbility in card.static_abilities:
		ability.remove_from_game(game_context)
	for ability: ReplacementAbility in card.replacement_abilities:
		ability.remove_from_game(game_context)
	card.unsubscribe_from_game_signals(game_context)
	game_context.game_data.remove_card_from_zone(card)
	var card_node: Card = card.get_card_object()
	if card_node and is_instance_valid(card_node):
		card_node.queue_free()
	card.card_object = null
	return [card]
