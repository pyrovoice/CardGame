extends "res://Shared/scripts/Abilities/Events/EventRule.gd"

static func numeric_parameters(_type: EffectType.Type) -> Dictionary:
	return {"Amount": 1}

func apply(game_context: MatchRuntime) -> Array[CardData]:
	if not event.source:
		push_error("DurabilityEvent: source card is required")
		application_succeeded = false
		return []
	var source_view: SourceCardView = Effect.resolve_source_view(
		event.parameters, event.source, game_context)
	if not source_view:
		push_error("DurabilityEvent: source data is unavailable in permitted zones")
		application_succeeded = false
		return []
	if not source_view.has_subtype("Artifact") or not GameZone.is_in_play(
			game_context.game_data.get_card_zone(event.source)):
		application_succeeded = false
		failure_status = OperationResult.Status.DECLINED
		return []
	var amount: int = resolve_numeric(event.parameters.get("Amount", 1))
	event.source.durability -= amount
	event.source.dirty_data.emit()
	applied_data = {"amount": amount, "target": event.source}
	if event.source.durability <= 0:
		var context: ResolutionContext = ResolutionContext.from_parameters(event.parameters).snapshot()
		context.lineage.assign(active_lineage)
		var sacrifice: OperationResult = await EffectFactory.execute_effect(EffectType.Type.SACRIFICE, {
			"Defined": "Self", "ResolutionContext": context,
			"eventOwner": event.eventOwner, "eventOwnerRole": event.parameters.get("eventOwnerRole", "")
		}, event.source, game_context)
		additional_records.append_array(sacrifice.events)
	return [event.source]
