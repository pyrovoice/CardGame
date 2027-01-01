extends "res://Shared/scripts/Abilities/Events/EventRule.gd"

func can_begin(game_context: MatchRuntime) -> bool:
	var targets: Array = event.parameters.get("Targets", [])
	if targets.size() != 1 or not targets[0] is CardData:
		push_error("ChannelEvent: expected exactly one valid target")
		return false
	var card: CardData = targets[0]
	if game_context.game_data.get_card_zone(card) != GameZone.e.HAND_PLAYER:
		print("Cannot channel a card outside the player's hand")
		return false
	if card.has_keyword("Ephemeral"):
		print("Cannot channel an Ephemeral card")
		return false
	if game_context.game_data.channeling_remaining.value <= 0:
		print("Cannot channel a card with no uses remaining")
		return false
	return true

func apply(game_context: MatchRuntime) -> Array[CardData]:
	if not can_begin(game_context):
		application_succeeded = false
		return []
	var card: CardData = event.parameters["Targets"][0]
	if not game_context.game_data.destroy_card(card):
		push_error("ChannelEvent: failed to remove " + card.cardName)
		application_succeeded = false
		return []
	game_context.presentation.channel_card(card)
	game_context.game_data.channeling_remaining.value -= 1
	game_context.game_data.add_gold(1)
	applied_data = {"origin_zone": GameZone.e.HAND_PLAYER, "target": card}
	await emit_game_event(game_context, TriggeredAbility.GameEventType.CARD_CHANNELED, card)
	game_context.unregister_card_abilities(card)
	return [card]
