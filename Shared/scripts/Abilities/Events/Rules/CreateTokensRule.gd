extends "res://Shared/scripts/Abilities/Events/EventRule.gd"

static func numeric_parameters(_type: EffectType.Type) -> Dictionary:
	return {"tokens_to_create": 1}

func apply(game_context: MatchRuntime) -> Array[CardData]:
	var token_name: String = event.parameters.get("TokenScript", "")
	var template: CardData = CardLoaderAL.getCardByName(token_name)
	if not template:
		push_error("CreateTokensEvent: could not load token " + token_name)
		application_succeeded = false
		return []
	if not require_owner():
		return []
	var destination: GameZone.e = event.parameters.get("DestinationZone", GameZone.e.UNKNOWN)
	if event.parameters.has("OwnerRelativeDestination") and destination == event.parameters.get("OwnerDestinationZone", destination):
		destination = Effect.parse_destination(event.parameters["OwnerRelativeDestination"], event.eventOwner == Owner.PLAYER)
		var creator_location: int = event.parameters.get("CreatorLocationIndex", -1)
		if creator_location >= 0:
			destination = GameZone.camp_zone_for(creator_location, event.eventOwner == Owner.PLAYER)
	elif destination == GameZone.e.UNKNOWN:
		var creator_location: int = event.source.last_battlefield_location if event.source else -1
		destination = GameZone.camp_zone_for(maxi(0, creator_location), event.eventOwner == Owner.PLAYER)
	var count: int = resolve_numeric(event.parameters.get("tokens_to_create", 1))
	var compartment_source: CardData = event.parameters.get("CompartmentSource") as CardData
	var created: Array[CardData] = []
	for index in range(count):
		var token: CardData = game_context.createCardData(template, destination,
			event.eventOwner == Owner.PLAYER, compartment_source)
		if not token:
			application_succeeded = false
			continue
		token.isToken = true
		if destination in [GameZone.e.GRAVEYARD_PLAYER, GameZone.e.GRAVEYARD_OPPONENT]:
			await game_context.movement.publish_created_card(token)
		if GameZone.is_in_play(destination):
			game_context.presentation.reveal_card(token)
		created.append(token)
	applied_data = {"amount": created.size(), "cards": created.duplicate(), "destination_zone": destination}
	return created
