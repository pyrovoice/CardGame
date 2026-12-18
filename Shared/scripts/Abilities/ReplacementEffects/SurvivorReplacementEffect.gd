extends ReplacementEffect
class_name SurvivorReplacementEffect

func applies_to_specific(effect_context: Dictionary, _game_context: MatchRuntime) -> bool:
	var card: CardData = source_card_data
	var targets: Array = effect_context.get("Targets", [])
	return effect_context.get("CaptureSacrifice", false) \
		and card != null and targets.size() == 1 and targets[0] == card \
		and card.hasType(CardData.CardType.CREATURE) and card.has_keyword("Survivor")

func apply_modification(effect_context: Dictionary, _game_context: MatchRuntime) -> Dictionary:
	var modified: Dictionary = effect_context.duplicate()
	source_card_data.remove_keyword("Survivor")
	modified["event_was_replaced"] = true
	return modified

func replaced_event_status() -> OperationResult.Status:
	return OperationResult.Status.REPLACED
