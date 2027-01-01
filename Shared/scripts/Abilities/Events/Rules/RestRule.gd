extends "res://Shared/scripts/Abilities/Events/EventRule.gd"

func apply(game_context: MatchRuntime) -> Array[CardData]:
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
	await emit_game_event(game_context, TriggeredAbility.GameEventType.ON_REST, card)
	return [card]
