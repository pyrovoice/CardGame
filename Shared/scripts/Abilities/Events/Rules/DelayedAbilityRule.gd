extends "res://Shared/scripts/Abilities/Events/EventRule.gd"

const CoinCardsScript = preload("res://Game/scripts/CoinCards.gd")

func apply(game_context: MatchRuntime) -> Array[CardData]:
	if not event.source:
		push_error("DelayedAbilityEvent: an original source is required")
		application_succeeded = false
		return []
	var ability: LingeringEffect
	if event.parameters.has("DelayedConfiguration"):
		ability = LingeringEffect.from_configuration(event.source, event.parameters["DelayedConfiguration"])
		if ability and ability.source_zones.is_empty() and event.parameters.has(CardAbility.SOURCE_ZONES):
			ability.source_zones = event.parameters[CardAbility.SOURCE_ZONES].duplicate()
	else:
		ability = DelayedEffectAdapter.from_event(event, game_context)
	if ability and ability.timing_event == CoinCardsScript.HAND_EMPTY_TIMING \
			and int(ability.schedule_context.get("CoinTurn", -1)) != game_context.data.current_turn.value:
		return []
	application_succeeded = ability != null \
		and await game_context.abilities.prepare_lingering_targets(ability, game_context) \
		and game_context.lingering_controller.register(ability)
	if application_succeeded and ability.timing_event == CoinCardsScript.HAND_EMPTY_TIMING \
			and game_context.data.get_cards_in_zone(GameZone.e.HAND_PLAYER).is_empty():
		ability.on_timing_event(CoinCardsScript.HAND_EMPTY_TIMING, {})
	return []
