extends "res://Shared/scripts/Abilities/Events/EventRule.gd"

func can_begin(game_context: MatchRuntime) -> bool:
	var targets: Array = event.parameters.get("Targets", [])
	if targets.size() != 1 or not targets[0] is CardData:
		push_error("RecycleCardEvent: expected exactly one valid target")
		return false
	var card: CardData = targets[0]
	var origin: GameZone.e = event.parameters.get("OriginZone", GameZone.e.UNKNOWN)
	if origin not in [GameZone.e.GRAVEYARD_PLAYER, GameZone.e.GRAVEYARD_OPPONENT] or game_context.game_data.get_card_zone(card) != origin:
		print("Cannot recycle a card outside its original graveyard")
		return false
	return true

func apply(game_context: MatchRuntime) -> Array[CardData]:
	if not can_begin(game_context):
		application_succeeded = false
		return []
	var card: CardData = event.parameters["Targets"][0]
	var origin: GameZone.e = event.parameters["OriginZone"]
	if game_context.game_data.add_card_to_zone(card, GameZone.e.RECYCLE_ZONE) < 0:
		push_error("RecycleCardEvent: failed to recycle " + card.cardName)
		application_succeeded = false
		return []
	game_context.unregister_card_abilities(card)
	game_context.presentation.destroy_card(card)
	applied_data = {"origin_zone": origin, "target": card}
	return [card]
