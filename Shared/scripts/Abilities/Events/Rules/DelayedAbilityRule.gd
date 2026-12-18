extends "res://Shared/scripts/Abilities/Events/EventRule.gd"

func apply(game_context: MatchRuntime) -> Array[CardData]:
	if not event.source:
		push_error("DelayedAbilityEvent: an original source is required for a triggered ability")
		application_succeeded = false
		return []
	var source: CardData = event.source
	var source_controlled_by_player: bool = source.playerControlled
	var lingering_text: String = event.parameters.get("LingeringText", "")
	if not lingering_text.is_empty():
		var index: int = source.last_battlefield_location
		var location: CombatLocationData = game_context.data.get_combat_location(index)
		if not location:
			push_error("DelayedAbilityEvent: lingering effect requires a location")
			application_succeeded = false
			return []
		source = CardLoaderAL.duplicateCardScript(source)
		source._types.clear()
		source.addType(CardData.CardType.LINGERING)
		source.text_box = lingering_text
		source.text_box_small = lingering_text
		source.playerControlled = source_controlled_by_player
		source.last_battlefield_location = index
		location.add_lingering(source)
	elif event.parameters["NestedParameters"].get("Location", "") == "Source":
		var index: int = source.last_battlefield_location
		source = CardLoaderAL.duplicateCardScript(source)
		source.playerControlled = source_controlled_by_player
		source.last_battlefield_location = index
	var ability = TriggeredAbility.new(source, event.parameters["TriggerEvent"], event.parameters["NestedEffectType"])
	# The registry and then the queued resolvable own this delayed source even
	# after the original spell or its lingering display has gone away.
	ability.retained_source = source
	ability.description = lingering_text
	ability.effect_parameters = event.parameters["NestedParameters"].duplicate()
	ability.effect_parameters["eventOwner"] = (
		GameEventScript.Owner.PLAYER if source_controlled_by_player else GameEventScript.Owner.OPPONENT
	) if source != event.source else event.eventOwner
	ability.effect_parameters["eventOwnerRole"] = event.parameters.get("eventOwnerRole", "")
	ability.one_shot = lingering_text.is_empty()
	ability.cleanup_at_end_of_turn = true
	if not lingering_text.is_empty():
		ability.exhausts_on_use = false
		ability.owns_lingering_display = true
		ability.trigger_conditions[TriggeredAbility.TriggerCondition.VALID_CARD] = event.parameters["TriggerValid"]
		ability.trigger_conditions[TriggeredAbility.TriggerCondition.ORIGIN_LOCATION] = event.parameters["TriggerLocation"]
	game_context.register_orphaned_ability(ability)
	return []
