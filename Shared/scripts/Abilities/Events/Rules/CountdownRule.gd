extends "res://Shared/scripts/Abilities/Events/EventRule.gd"

static func numeric_parameters(_type: EffectType.Type) -> Dictionary:
	return {"Amount": 1}

func prepare_event(_game_context: MatchRuntime) -> GameEventScript:
	if event.source:
		event.parameters["Targets"] = [event.source]
	return null

func apply(game_context: MatchRuntime) -> Array[CardData]:
	var card: CardData = event.source
	if not card:
		push_error("CountdownRule: source card is required")
		application_succeeded = false
		return []
	if card.countdown <= 0 or not GameZone.is_in_play(game_context.game_data.get_card_zone(card)):
		application_succeeded = false
		failure_status = OperationResult.Status.DECLINED
		return []
	var requested: int = resolve_numeric(event.parameters.get("Amount", 1))
	if requested <= 0:
		application_succeeded = false
		failure_status = OperationResult.Status.DECLINED
		return []
	var before: int = card.countdown
	if event.event_type == EffectType.Type.RAISE_COUNTDOWN:
		card.countdown += requested
	else:
		card.countdown = max(0, card.countdown - requested)
	card.dirty_data.emit()
	applied_data = {"target": card, "amount": abs(card.countdown - before), "before": before, "after": card.countdown}
	if card.countdown == 0:
		await emit_game_event(game_context, TriggeredAbility.GameEventType.COUNTDOWN_REACHED_ZERO, card)
		var context: ResolutionContext = ResolutionContext.from_parameters(event.parameters).snapshot()
		context.lineage.assign(active_lineage)
		game_context.defer_countdown_sacrifice(card, context)
	return [card]
