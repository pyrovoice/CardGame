extends "res://Shared/scripts/Abilities/Events/EventRule.gd"

func apply(game_context: MatchRuntime) -> Array[CardData]:
	if not event.source:
		push_error("DelayedAbilityEvent: an original source is required for a triggered ability")
		application_succeeded = false
		return []
	var ability = TriggeredAbility.new(event.source, event.parameters["TriggerEvent"], event.parameters["NestedEffectType"])
	ability.effect_parameters = event.parameters["NestedParameters"].duplicate()
	ability.effect_parameters["eventOwner"] = event.eventOwner
	ability.effect_parameters["eventOwnerRole"] = event.parameters.get("eventOwnerRole", "")
	ability.one_shot = true
	ability.cleanup_at_end_of_turn = true
	game_context.register_orphaned_ability(ability)
	return []
