extends "res://Shared/scripts/Abilities/Events/EventRule.gd"

func apply(game_context: MatchRuntime) -> Array[CardData]:
	var targets: Array = event.parameters.get("Targets", [])
	if targets.size() != 1 or not targets[0] is CardData or not event.source:
		push_error("RedirectDamageEvent: a source and one target are required")
		application_succeeded = false
		return []
	var target: CardData = targets[0]
	if event.parameters.get("Duration", "EndOfTurn") != "EndOfTurn":
		push_error("RedirectDamageEvent: only EndOfTurn duration is supported")
		application_succeeded = false
		return []
	if not GameZone.is_in_play(game_context.game_data.get_card_zone(event.source)) or not GameZone.is_in_play(game_context.game_data.get_card_zone(target)) or not target.hasType(CardData.CardType.CREATURE):
		application_succeeded = false
		return []
	var replacement: ReplacementEffect = preload("res://Shared/scripts/Abilities/ReplacementEffects/RedirectDamageReplacement.gd").new(event.source, target, game_context)
	game_context.replacements.register_replacement_effect(replacement)
	return [target]
