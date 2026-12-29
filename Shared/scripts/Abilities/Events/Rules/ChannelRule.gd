extends "res://Shared/scripts/Abilities/Events/EventRule.gd"

const CoinCardsScript = preload("res://Game/scripts/CoinCards.gd")

func can_begin(game_context: MatchRuntime) -> bool:
	var targets: Array = event.parameters.get("Targets", [])
	if targets.size() != 1 or not targets[0] is CardData:
		push_error("ChannelEvent: expected exactly one valid target")
		return false
	var card: CardData = targets[0]
	if game_context.game_data.get_card_zone(card) != GameZone.e.HAND_PLAYER:
		print("Cannot channel a card outside the player's hand")
		return false
	if card.hasType(CardData.CardType.COIN) and card.coin_bonus not in CardData.COIN_BONUSES:
		push_error("ChannelEvent: coin has an invalid bonus")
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
	var was_coin: bool = card.hasType(CardData.CardType.COIN)
	var coin_bonus: String = card.coin_bonus
	if not game_context.game_data.destroy_card(card):
		push_error("ChannelEvent: failed to remove " + card.cardName)
		application_succeeded = false
		return []
	if not game_context.game_data.consume_channel():
		push_error("ChannelEvent: failed to consume a channel")
		application_succeeded = false
		return []
	CoinCardsScript.queue_channel_bonus(game_context, card, was_coin, coin_bonus)
	game_context.presentation.channel_card(card)
	game_context.game_data.add_gold(1)
	applied_data = {"origin_zone": GameZone.e.HAND_PLAYER, "target": card}
	await game_context.emit_game_event(TriggeredAbility.GameEventType.CARD_CHANNELED, card)
	game_context.unregister_card_abilities(card)
	return [card]
