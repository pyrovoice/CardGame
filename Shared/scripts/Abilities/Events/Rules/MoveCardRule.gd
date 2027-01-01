extends "res://Shared/scripts/Abilities/Events/EventRule.gd"

func can_continue(game_context: MatchRuntime) -> bool:
	if not super.can_continue(game_context):
		return false
	var targets: Array = event.parameters.get("Targets", [])
	if targets.size() == 1 and targets[0] is CardData:
		var target_card: CardData = targets[0]
		if game_context.game_data.get_card_zone(target_card) == GameZone.e.EXTRA_DECK_PLAYER \
				and not game_context.movement.is_authorized_cast_move(event._cast_move_authorization, target_card):
			print("NOT IMPLEMENTED YET")
			return false
	var selector: GameZone.e = event.parameters.get("LogicalOriginZone", GameZone.e.UNKNOWN)
	if selector == GameZone.e.UNKNOWN:
		return true
	if targets.size() != 1 or not targets[0] is CardData:
		return false
	var card: CardData = targets[0]
	return card in game_context.game_data.get_cards_in_zone(selector) \
		and game_context.game_data.get_participation_revision(card) \
			== event.parameters.get("OriginParticipationRevision", -1)

func can_begin(game_context: MatchRuntime) -> bool:
	if not can_continue(game_context):
		return false
	var targets: Array = event.parameters.get("Targets", [])
	if targets.size() != 1 or not targets[0] is CardData:
		push_error("MoveCardEvent: expected exactly one valid target")
		return false
	var card: CardData = targets[0]
	var expected_origin: GameZone.e = event.parameters.get("OriginZone", GameZone.e.UNKNOWN)
	var actual_origin: GameZone.e = game_context.game_data.get_card_zone(card)
	if expected_origin == GameZone.e.UNKNOWN or actual_origin != expected_origin:
		push_warning("MoveCardEvent: stale origin for %s; expected %s, found %s" % [
			card.cardName, GameZone.get_as_string(expected_origin),
			GameZone.get_as_string(actual_origin)
		])
		return false
	var destination: GameZone.e = destination_zone(game_context)
	return destination != GameZone.e.UNKNOWN \
		and game_context.game_data.validate_card_destination(card, destination)

func destination_zone(game_context: MatchRuntime) -> GameZone.e:
	var destination: GameZone.e = event.parameters.get("DestinationZone", GameZone.e.UNKNOWN)
	if event.parameters.has("OwnerRelativeDestination") and destination == event.parameters.get("OwnerDestinationZone", destination):
		var recipient: Owner = GameEventScript.recipient_owner(event.parameters, event.eventOwner)
		var parsed: GameZone.e = Effect.parse_destination(event.parameters["OwnerRelativeDestination"], recipient == Owner.PLAYER)
		if GameZone.is_camp_zone(parsed) or GameZone.is_combat_zone(parsed):
			var index: int = GameZone.location_index_of(destination)
			if index < 0:
				return GameZone.e.UNKNOWN
			var side: bool = GameZone.is_player_zone(parsed)
			var origin: GameZone.e = event.parameters.get("OriginZone", GameZone.e.UNKNOWN)
			if str(event.parameters["OwnerRelativeDestination"]) in ["Camp", "Combat"] \
					and GameZone.is_battlefield_zone(origin):
				side = GameZone.is_player_zone(origin)
			destination = GameZone.combat_zone_for(index, side) if GameZone.is_combat_zone(parsed) \
				else GameZone.camp_zone_for(index, side)
		else:
			destination = parsed
	if event.parameters.get("OwnerHand", false) and destination == event.parameters.get("OwnerDestinationZone", destination):
		destination = owner_hand_zone(game_context)
	return destination

func prepare_event(game_context: MatchRuntime) -> GameEventScript:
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
		"eventOwner": Owner.PLAYER if destination == GameZone.e.HAND_PLAYER else Owner.OPPONENT,
		"eventOwnerRole": "", "_EffectRecipient": "Controller"
	}
	draw_params["DrawMovementParameters"]["OwnerHand"] = true
	draw_params["DrawMovementParameters"]["DestinationZone"] = destination
	draw_params["DrawMovementParameters"]["OwnerDestinationZone"] = destination
	draw_params["DrawMovementOwner"] = draw_params["eventOwner"]
	for lieutenant: LieutenantData in game_context.game_data.lieutenant_datas:
		if lieutenant.hand_zone == destination:
			draw_params["eventOwnerRole"] = lieutenant.role
	draw_params["DrawMovementOwnerRole"] = draw_params.get("eventOwnerRole", "")
	return event.child_event(EffectType.Type.DRAW, draw_params)

func apply(game_context: MatchRuntime) -> Array[CardData]:
	if not can_continue(game_context):
		application_succeeded = false
		return []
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
	var deck_to_hand: bool = GameZone.is_deck_zone(origin) and GameZone.is_hand_zone(destination)
	var compartment_source: CardData = event.parameters.get("CompartmentSource") as CardData
	var columns: Variant = event.parameters.get("AllowedCombatColumns")
	var movement_context: ResolutionContext = ResolutionContext.from_parameters(event.parameters)
	var logical_origin: Dictionary = {}
	if event.parameters.has("LogicalOriginZone"):
		logical_origin = {
			"zone": event.parameters["LogicalOriginZone"],
			"revision": event.parameters.get("OriginParticipationRevision", -1),
		}
	var moved: bool = await game_context.apply_card_movement(card, destination, origin, event.parameters.get("Index", -1),
			deck_to_hand, columns, event.eventOwner, compartment_source, movement_context,
			event.parameters.get("CombatReturn", false), combat_end_context, logical_origin)
	if moved:
		if event.parameters.get("TrackExile", false) \
				and destination in [GameZone.e.EXILE_PLAYER, GameZone.e.EXILE_OPPONENT] \
				and game_context.game_data.get_card_zone(card) == destination \
				and event.source and GameZone.is_in_play(game_context.game_data.get_card_zone(event.source)):
			game_context.game_data.track_exiled_card(card, event.source)
		var applied_destination: GameZone.e = destination
		if GameZone.is_camp_zone(destination) or GameZone.is_combat_zone(destination):
			applied_destination = GameZone.battlefield_zone_for(
				GameZone.location_index_of(destination), GameZone.is_player_zone(destination))
		applied_data = {"origin_zone": origin, "destination_zone": applied_destination,
			"target": card}
		if applied_destination != destination:
			applied_data["logical_destination_zone"] = destination
		if deck_to_hand:
			applied_data["zone_revision"] = card.zone_revision
			for lieutenant: LieutenantData in game_context.game_data.lieutenant_datas:
				if lieutenant.hand_zone == destination:
					card.lieutenant_role = lieutenant.role
			await game_context.presentation.prepare_drawn_card(card, origin, destination)
			applied_data["deck_to_hand"] = true
		if deck_to_hand and event.parameters.get("DrawMovement", false) and event.parameters.get("Cause", "") != "Search":
			applied_data["draw"] = true
			await emit_game_event(game_context, TriggeredAbility.GameEventType.CARD_DRAWN, card, {
				"source": event.source, "cause": event.parameters.get("DrawCause", event.parameters.get("Cause", "Move")),
				"eventOwner": event.eventOwner, "eventOwnerRole": event.parameters.get("eventOwnerRole", ""),
				"origin_zone": origin, "destination_zone": destination,
				"controller_is_player": card.playerControlled
			})
		return [card]
	application_succeeded = false
	if ResolutionContext.from_parameters(event.parameters).is_cancelled() or game_context.is_gameplay_cancelled():
		failure_status = OperationResult.Status.CANCELLED
	return []
