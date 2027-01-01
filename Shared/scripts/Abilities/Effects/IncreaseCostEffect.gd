extends Effect
class_name IncreaseCostEffect

## Increase the gold cost of selected cards, independently of their zone.
## Selection uses preselected targets, Affected, or Origin/ValidCard/Choice.

func validate_parameters(parameters: Dictionary) -> bool:
	if str(parameters.get("Duration", "Permanent")) not in ["Permanent", "EndOfTurn", "UntilPlayed"]:
		return false
	return parameters.has("Targets") or parameters.has("ValidTargets") \
		or parameters.has("Target") or parameters.has("Affected") \
		or parameters.get("Defined", "") == "LastDrafted" \
		or (parameters.has("Origin") and parameters.has("ValidCard"))

func create_events(parameters: Dictionary, context: EffectExecutionContext) -> Array[GameEventScript]:
	var candidates: Array[CardData] = []
	if parameters.has("Affected"):
		candidates = context.affected_cards(parameters)
	elif parameters.get("Defined", "") == "LastDrafted":
		var drafted: CardData = context.last_drafted_card()
		if drafted:
			candidates.append(drafted)
	elif parameters.get("Target", "") == "Self":
		return [context.source_event(EffectType.Type.INCREASE_COST, parameters)] if context.has_source() else []
	elif parameters.has("Targets"):
		candidates.assign(targets)
	elif parameters.has("Origin") and parameters.has("ValidCard"):
		var zone: GameZone.e = context.resolve_combat_selector(origin_zone, parameters)
		var pool: Array[CardData] = context.cards_for_effect(zone, parameters)
		var revisions: Dictionary = {}
		for card: CardData in pool:
			revisions[card] = [context.target_zone(card), card.zone_revision,
				context.participation_revision(card)]
		var selected: Array[CardData] = await context.filter_and_select(self, pool, parameters,
			parameters.get("Optional", false) or not parameters.get("Mandatory", true))
		var current: Array[CardData] = context.filter_cards(str(parameters["ValidCard"]),
			context.cards_for_effect(zone, parameters))
		for card: CardData in selected:
			var snapshot: Array = revisions.get(card, [])
			if not snapshot.is_empty() and card in current and context.target_zone(card) == snapshot[0] \
					and card.zone_revision == snapshot[1] \
					and (not (GameZone.is_camp_zone(zone) or GameZone.is_combat_zone(zone)) \
						or context.participation_revision(card) == snapshot[2]):
				candidates.append(card)
	else:
		candidates = context.resolved_targets(parameters)

	var events: Array[GameEventScript] = []
	var seen: Array[CardData] = []
	for card: CardData in candidates:
		if not card or card in seen:
			continue
		seen.append(card)
		var event_parameters: Dictionary = parameters.duplicate()
		event_parameters["Targets"] = [card]
		events.append(context.event(EffectType.Type.INCREASE_COST, event_parameters))
	return events

func get_description(parameters: Dictionary) -> String:
	return "Selected cards cost " + str(parameters.get("Amount", 1)) + " more"
