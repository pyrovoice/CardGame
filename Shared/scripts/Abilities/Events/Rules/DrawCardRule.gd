extends "res://Shared/scripts/Abilities/Events/EventRule.gd"

static func numeric_parameters(_type: EffectType.Type) -> Dictionary:
	return {"Amount": 1}

func _init(p_event: GameEventScript) -> void:
	super(p_event)
	if not event.parameters.has("DrawStage"):
		event.parameters["DrawStage"] = "Instruction"

func apply(game_context: MatchRuntime) -> Array[CardData]:
	var count: int = resolve_numeric(event.parameters.get("Amount", 1))
	if count < 0:
		push_error("DrawCardEvent: draw amount cannot be negative")
		application_succeeded = false
		return []
	if not require_owner():
		return []
	if event.parameters["DrawStage"] == "Instruction":
		var cards: Array[CardData] = []
		for i in range(count):
			var child_params: Dictionary = event.parameters.duplicate()
			child_params["DrawStage"] = "Card"
			child_params["Amount"] = 1
			var child: GameEventScript = event.child_event(EffectType.Type.DRAW, child_params)
			cards.append_array(await resolver.resolve(child, game_context, active_lineage))
			additional_records.append_array(child.result.events)
			if not child.result.success:
				failure_status = child.result.status
			application_succeeded = application_succeeded and child.result.success
		var drawn: Array[CardData] = resolver.drawn_cards_from_records(additional_records)
		applied_data = {"draw_stage": "Instruction", "amount": drawn.size(), "requested_amount": count, "cards": drawn}
		return cards
	var hand_zone: GameZone.e = owner_hand_zone(game_context)
	var recipient: Owner = GameEventScript.recipient_owner(event.parameters, event.eventOwner)
	var role: String = GameEventScript.recipient_role(event.parameters, event.eventOwner, game_context.data.lieutenant_datas)
	var deck_zone: GameZone.e = GameZone.e.DECK_PLAYER if recipient == Owner.PLAYER else GameZone.e.DECK_OPPONENT
	var lieutenant: LieutenantData = game_context.game_data.get_lieutenant_data_by_role(role) if recipient == Owner.OPPONENT else null
	if lieutenant:
		deck_zone = lieutenant.deck_zone
	var move_params: Dictionary = event.parameters.get("DrawMovementParameters", {}).duplicate()
	if event.eventOwner != event.parameters.get("DrawMovementOwner", event.eventOwner) or event.parameters.get("eventOwnerRole", "") != event.parameters.get("DrawMovementOwnerRole", event.parameters.get("eventOwnerRole", "")):
		move_params.clear()
	if not move_params.is_empty():
		deck_zone = move_params["OriginZone"]
		hand_zone = move_params["DestinationZone"]
	var deck: Array[CardData] = game_context.game_data.get_cards_in_zone(deck_zone)
	if deck.is_empty():
		applied_data = {"draw_stage": "Card", "amount": 0, "cards": []}
		application_succeeded = false
		return []
	var card: CardData = deck[0]
	# The saved movement supplies payload, not stale execution bindings.
	for key: String in ResolutionContext.INSTRUCTION_BINDINGS:
		move_params.erase(key)
	move_params.merge({
		"Targets": [card], "OriginZone": deck_zone, "DestinationZone": hand_zone,
		"Cause": "Draw", "DrawCause": event.parameters.get("Cause", "Effect"),
		"eventOwner": event.eventOwner, "eventOwnerRole": event.parameters.get("eventOwnerRole", ""),
		"OwnerHand": move_params.get("OwnerHand", true),
		"OwnerDestinationZone": hand_zone, "DrawMovement": true,
		"dying_card": card, "from_zone": deck_zone
	}, true)
	var movement: GameEventScript = event.child_event(EffectType.Type.MOVE_CARD, move_params)
	var cards: Array[CardData] = await resolver.resolve(movement, game_context, active_lineage)
	additional_records = movement.result.events
	application_succeeded = movement.result.success
	failure_status = movement.result.status
	var drawn: Array[CardData] = resolver.drawn_cards_from_records(additional_records)
	applied_data = {"draw_stage": "Card", "amount": drawn.size(), "cards": drawn}
	return cards
