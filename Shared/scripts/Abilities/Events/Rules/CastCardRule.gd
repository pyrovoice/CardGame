extends "res://Shared/scripts/Abilities/Events/EventRule.gd"

func apply(game_context: MatchRuntime) -> Array[CardData]:
	var context: ResolutionContext = ResolutionContext.from_parameters(event.parameters).snapshot()
	var card: CardData = event.parameters.get("TargetCard")
	if not card:
		push_error("CastCardEvent: target card is required")
		application_succeeded = false
		return []
	var selections: MatchSelections.CardPlaySelections
	if card.hasType(CardData.CardType.SPELL):
		var spell_targets: Array[CardData] = []
		spell_targets.assign(event.parameters.get("SpellTargets", []))
		if not spell_targets.is_empty():
			selections = MatchSelections.CardPlaySelections.new()
			selections.spell_targets = spell_targets
	context.lineage.assign(active_lineage)
	context.event_owner = event.eventOwner
	context.owner_role = event.parameters.get("eventOwnerRole", "")
	var result: OperationResult = await game_context.casting.cast(card, GameZone.e.UNKNOWN, selections,
		CardCastCoordinator.Mode.EFFECT, context, game_context.interactions.current())
	additional_records = result.events
	application_succeeded = result.success
	if not application_succeeded:
		failure_status = result.status
		return []
	return result.affected_cards
