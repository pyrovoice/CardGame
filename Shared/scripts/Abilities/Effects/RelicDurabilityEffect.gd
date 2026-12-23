extends Effect
class_name RelicDurabilityEffect

## Decrements the durability of an Artifact card by 1.
## If durability reaches 0, the card is sacrificed.
## This effect is attached as a universal BEGINNING_OF_TURN trigger on every card,
## but only fires when the card currently has the Artifact subtype.

func create_events(parameters: Dictionary, context: EffectExecutionContext) -> Array[GameEventScript]:
	# Re-check subtype at resolution time: the card may have lost Artifact between
	# trigger and resolution (e.g., another effect removed the type this same turn).
	var source_view: SourceCardView = context.source_view()
	if not source_view:
		push_error("RelicDurabilityEffect: an original source is required")
		return []
	if not source_view.has_subtype("Artifact"):
		print("⚠️ [ARTIFACT] ", source_view.card_name, " is not an Artifact at resolution time")
		return []
	
	var event_params: Dictionary = parameters.duplicate()
	event_params["Amount"] = 1
	var event: GameEventScript = context.source_event(EffectType.Type.RELIC_DURABILITY_TICK, event_params)
	return [event]

func validate_parameters(_parameters: Dictionary) -> bool:
	return true

func get_description(_parameters: Dictionary) -> String:
	return "Lose 1 durability; sacrifice if depleted"
