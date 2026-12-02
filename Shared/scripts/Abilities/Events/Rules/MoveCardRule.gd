extends "res://Shared/scripts/Abilities/Events/EventRule.gd"

func destination_zone(game_context: Game) -> GameZone.e:
	var destination: GameZone.e = event.parameters.get("DestinationZone", GameZone.e.UNKNOWN)
	if event.parameters.has("OwnerRelativeDestination") and destination == event.parameters.get("OwnerDestinationZone", destination):
		destination = Effect.parse_destination(event.parameters["OwnerRelativeDestination"], event.eventOwner == Owner.PLAYER)
	if event.parameters.get("OwnerHand", false) and destination == event.parameters.get("OwnerDestinationZone", destination):
		destination = owner_hand_zone(game_context)
	return destination

func prepare_event(game_context: Game) -> GameEventScript:
	if event.parameters.get("DrawMovement", false) or event.parameters.get("Cause", "") == "Search":
		return null
	var origin: GameZone.e = event.parameters.get("OriginZone", GameZone.e.UNKNOWN)
	var destination: GameZone.e = destination_zone(game_context)
	var targets: Array = event.parameters.get("Targets", [])
	if not GameZone.is_deck_zone(origin) or not GameZone.is_hand_zone(destination) or targets.size() != 1:
		return null
	var deck: Array[CardData] = game_context.game_data.get_cards_in_zone(origin)
	if deck.is_empty() or deck[0] != targets[0]:
		return null
	var draw_params: Dictionary = {
		"Amount": 1, "Cause": event.parameters.get("Cause", "Move"),
		"DrawMovementParameters": event.parameters.duplicate(),
		"ResolutionContext": ResolutionContext.from_parameters(event.parameters).snapshot(),
		"eventOwner": Owner.PLAYER if destination == GameZone.e.HAND_PLAYER else Owner.OPPONENT
	}
	draw_params["DrawMovementParameters"]["OwnerHand"] = true
	draw_params["DrawMovementParameters"]["DestinationZone"] = destination
	draw_params["DrawMovementParameters"]["OwnerDestinationZone"] = destination
	draw_params["DrawMovementOwner"] = draw_params["eventOwner"]
	for lieutenant: LieutenantData in game_context.game_data.lieutenant_datas:
		if lieutenant.hand_zone == destination:
			draw_params["eventOwnerRole"] = lieutenant.role
	draw_params["DrawMovementOwnerRole"] = draw_params.get("eventOwnerRole", "")
	var draw_script = GameEventScript
	return draw_script.new(EffectType.Type.DRAW, draw_params, event.source)

func apply(game_context: Game) -> Array[CardData]:
	var prepared: GameEventScript = prepare_event(game_context)
	if prepared:
		var cards: Array[CardData] = await resolver.resolve(prepared, game_context, active_lineage)
		additional_records = prepared.result.events
		application_succeeded = prepared.result.success
		failure_status = prepared.result.status
		return cards
	var event_targets: Array = event.parameters.get("Targets", [])
	if event_targets.size() != 1 or not event_targets[0] is CardData:
		push_error("MoveCardEvent: expected exactly one valid target")
		application_succeeded = false
		return []
	var card: CardData = event_targets[0]
	var destination: GameZone.e = destination_zone(game_context)
	var origin: GameZone.e = event.parameters.get("OriginZone", GameZone.e.UNKNOWN)
	if destination == GameZone.e.UNKNOWN:
		push_error("MoveCardEvent: destination zone is required")
		application_succeeded = false
		return []
	if event.parameters.get("RemoveFromGame", false) and destination == GameZone.e.RECYCLE_ZONE:
		if game_context.apply_recycle_removal(card):
			applied_data = {"origin_zone": origin, "destination_zone": destination, "target": card}
			return [card]
		application_succeeded = false
		return []
	var deck_to_hand: bool = GameZone.is_deck_zone(origin) and GameZone.is_hand_zone(destination)
	if await game_context.apply_card_movement(card, destination, origin, event.parameters.get("Index", -1), deck_to_hand):
		applied_data = {"origin_zone": origin, "destination_zone": destination, "target": card}
		if deck_to_hand:
			var cards: Array[CardData] = [card]
			var hand: CardHand = game_context.game_view.get_zone_container(destination) as CardHand
			var deck: Deck = game_context.game_view.get_zone_container(origin) as Deck
			for lieutenant: LieutenantData in game_context.game_data.lieutenant_datas:
				if lieutenant.hand_zone == destination:
					card.lieutenant_role = lieutenant.role
			await game_context.game_view.create_and_animate_drawn_cards(cards, destination == GameZone.e.HAND_PLAYER, hand, deck)
		if deck_to_hand and event.parameters.get("DrawMovement", false) and event.parameters.get("Cause", "") != "Search":
			applied_data["draw"] = true
			await game_context.emit_game_event(TriggeredAbility.GameEventType.CARD_DRAWN, card, {
				"source": event.source, "cause": event.parameters.get("DrawCause", event.parameters.get("Cause", "Move")),
				"eventOwner": event.eventOwner, "eventOwnerRole": event.parameters.get("eventOwnerRole", ""),
				"origin_zone": origin, "destination_zone": destination,
				"controller_is_player": card.playerControlled
			})
		return [card]
	application_succeeded = false
	return []
