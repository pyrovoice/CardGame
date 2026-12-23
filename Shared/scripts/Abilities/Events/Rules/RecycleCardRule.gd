extends "res://Shared/scripts/Abilities/Events/EventRule.gd"

func can_begin(game_context: MatchRuntime) -> bool:
	var targets: Array = event.parameters.get("Targets", [])
	if targets.size() != 1 or not targets[0] is CardData:
		push_error("RecycleCardEvent: expected exactly one valid target")
		return false
	var card: CardData = targets[0]
	var origin: GameZone.e = event.parameters.get("OriginZone", GameZone.e.UNKNOWN)
	var actual_origin: GameZone.e = game_context.game_data.get_card_zone(card)
	if actual_origin != origin:
		print("Cannot recycle a card outside its original graveyard")
		return false
	if origin in [GameZone.e.EXILE_PLAYER, GameZone.e.EXILE_OPPONENT]:
		var graveyard: GameZone.e = event.parameters.get("RecycleFromZone", GameZone.e.UNKNOWN)
		return card in game_context.game_data.get_cards_for_effect(
			graveyard, event.source, event.parameters.get("GeneralControllerIsPlayer"),
			event.parameters.get(CardAbility.SOURCE_ZONES, Effect.default_source_zones()))
	if origin not in [GameZone.e.GRAVEYARD_PLAYER, GameZone.e.GRAVEYARD_OPPONENT]:
		print("Cannot recycle a card outside its original graveyard")
		return false
	return true

func apply(game_context: MatchRuntime) -> Array[CardData]:
	if not can_begin(game_context):
		application_succeeded = false
		return []
	var card: CardData = event.parameters["Targets"][0]
	var origin: GameZone.e = event.parameters["OriginZone"]
	if origin in [GameZone.e.EXILE_PLAYER, GameZone.e.EXILE_OPPONENT]:
		game_context.game_data.untrack_exiled_card(card)
	else:
		var exile: GameZone.e = GameZone.e.EXILE_PLAYER if origin == GameZone.e.GRAVEYARD_PLAYER \
			else GameZone.e.EXILE_OPPONENT
		var context: ResolutionContext = ResolutionContext.from_parameters(event.parameters).snapshot()
		context.lineage.assign(active_lineage)
		var request := MoveRequest.new(card, exile)
		request.origin = origin
		request.cause = "Recycle"
		request.source = event.source
		request.context = context
		var result: OperationResult = await game_context.movement.resolve_move(request)
		additional_records = result.events
		if not result.success or card not in result.affected_cards \
				or game_context.game_data.get_card_zone(card) not in [GameZone.e.EXILE_PLAYER, GameZone.e.EXILE_OPPONENT]:
			application_succeeded = false
			failure_status = OperationResult.Status.PREVENTED if result.success else result.status
			return []
	applied_data = {"origin_zone": origin, "target": card}
	return [card]
