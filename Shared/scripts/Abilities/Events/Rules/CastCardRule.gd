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
		var source_targets: Array[CardData] = []
		source_targets.assign(event.parameters.get("SpellSourceTargets", []))
		var target_groups: Array = event.parameters.get("SpellTargetGroups", [])
		if not spell_targets.is_empty() or not source_targets.is_empty() or not target_groups.is_empty():
			selections = MatchSelections.CardPlaySelections.new()
			selections.spell_targets = spell_targets
			selections.spell_source_targets = source_targets
			selections.spell_target_groups = target_groups.duplicate(true)
			selections.spell_target_parameters.assign(event.parameters.get("SpellTargetParameters", []))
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
