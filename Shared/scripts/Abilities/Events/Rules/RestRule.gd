extends "res://Shared/scripts/Abilities/Events/EventRule.gd"

func can_begin(game_context: MatchRuntime) -> bool:
	return rest_snapshot_is_current(game_context)

func apply(game_context: MatchRuntime) -> Array[CardData]:
	if not rest_snapshot_is_current(game_context):
		return []
	var targets: Array = event.parameters.get("Targets", [])
	if targets.size() != 1 or not targets[0] is CardData:
		push_error("RestRule: expected exactly one valid target")
		application_succeeded = false
		return []
	var card: CardData = targets[0]
	for abilities: Array in [card.triggered_abilities, card.activated_abilities, card.replacement_abilities]:
		for ability: CardAbility in abilities:
			if not ability.refreshes_on_turn_start:
				ability.refresh()
	await game_context.emit_game_event(TriggeredAbility.GameEventType.ON_REST, card)
	return [card]
