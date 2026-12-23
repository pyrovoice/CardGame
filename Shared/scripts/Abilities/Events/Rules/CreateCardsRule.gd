extends "res://Shared/scripts/Abilities/Events/EventRule.gd"

static func numeric_parameters(_type: EffectType.Type) -> Dictionary:
	return {"NumCard": 1}

func apply(game_context: MatchRuntime) -> Array[CardData]:
	var pool: Array = event.parameters.get("CardPool", [])
	var count: int = resolve_numeric(event.parameters.get("NumCard", 1))
	if pool.is_empty():
		push_error("CreateCardsEvent: card pool is required")
		application_succeeded = false
		return []
	if not require_owner():
		return []
	var destination: GameZone.e = event.parameters.get("DestinationZone", GameZone.e.HAND_PLAYER)
	if event.parameters.get("OwnerHand", false) and destination == event.parameters.get("OwnerDestinationZone", destination):
		destination = owner_hand_zone(game_context)
	var modifier: String = event.parameters.get("Modif", "")
	var compartment_source: CardData = event.parameters.get("CompartmentSource") as CardData
	var recipient: Owner = GameEventScript.recipient_owner(event.parameters, event.eventOwner)
	var owner_role: String = GameEventScript.recipient_role(event.parameters, event.eventOwner, game_context.data.lieutenant_datas) \
		if event.event_type == EffectType.Type.CREATE_CARD else ""
	if recipient == Owner.OPPONENT:
		for lieutenant: LieutenantData in game_context.game_data.lieutenant_datas:
			if lieutenant.hand_zone == destination:
				owner_role = lieutenant.role
				break
	var created: Array[CardData] = []
	for i in range(count):
		var template: CardData = pool[randi() % pool.size()]
		var card: CardData = game_context.createCardData(template, destination,
			recipient == Owner.PLAYER, compartment_source, owner_role)
		if not card:
			push_error("CreateCardsEvent: failed to create card")
			application_succeeded = false
			continue
		if not modifier.is_empty():
			card.add_keyword(modifier)
		if destination in [GameZone.e.GRAVEYARD_PLAYER, GameZone.e.GRAVEYARD_OPPONENT]:
			await game_context.movement.publish_created_card(card)
		if event.event_type == EffectType.Type.DRAFT:
			game_context.last_drafted_card = card
		created.append(card)
	applied_data = {"amount": created.size(), "cards": created.duplicate(), "destination_zone": destination}
	return created
