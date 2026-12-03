extends "res://Shared/scripts/Abilities/Events/EventRule.gd"

func apply(game_context: MatchRuntime) -> Array[CardData]:
	var context: ResolutionContext = ResolutionContext.from_parameters(event.parameters).snapshot()
	var card: CardData = event.parameters.get("TargetCard")
	if not card:
		push_error("CastCardEvent: target card is required")
		application_succeeded = false
		return []
	var selections = MatchSelections.CardPlaySelections.new()
	if card.hasType(CardData.CardType.SPELL):
		var spell_targets: Array[CardData] = []
		spell_targets.assign(event.parameters.get("SpellTargets", []))
		var target_result: MatchSelections.SpellTargetSelection = await game_context._getSpellTargetsIfRequired(card, spell_targets)
		if context.is_cancelled():
			application_succeeded = false
			failure_status = OperationResult.Status.CANCELLED
			return []
		if not target_result.success:
			application_succeeded = false
			failure_status = target_result.status
			return []
		selections.spell_targets = target_result.targets
	context.lineage.assign(active_lineage)
	context.event_owner = event.eventOwner
	context.owner_role = event.parameters.get("eventOwnerRole", "")
	var result: OperationResult = await game_context.tryPayAndSelectsForCardPlay(card, selections, false, GameZone.e.UNKNOWN, context)
	additional_records = result.events
	application_succeeded = result.success
	if not application_succeeded:
		failure_status = result.status
		return []
	return [card]
