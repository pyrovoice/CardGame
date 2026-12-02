extends "res://Shared/scripts/Abilities/Events/EventRule.gd"

static func numeric_parameters(_type: EffectType.Type) -> Dictionary:
	return {"tokens_to_create": 1}

func apply(game_context: Game) -> Array[CardData]:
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
	var count: int = resolve_numeric(event.parameters.get("tokens_to_create", 1))
	var created: Array[CardData] = []
	for index in range(count):
		var token: CardData = game_context.createCardData(template, destination, event.eventOwner == Owner.PLAYER)
		if not token:
			application_succeeded = false
			continue
		token.isToken = true
		if GameZone.is_in_play(destination):
			var token_view: Card = token.get_card_object()
			if token_view:
				token_view.setFlip(true)
		created.append(token)
	applied_data = {"amount": created.size(), "cards": created.duplicate(), "destination_zone": destination}
	return created
