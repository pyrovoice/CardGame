extends Effect

func _init() -> void:
	super(EffectType.Type.LOSE_GOLD)

func create_events(parameters: Dictionary, context: EffectExecutionContext) -> Array[GameEventScript]:
	if parameters.has("AmountFrom") or parameters.has("Recipient") \
			or (parameters.has("Timing") and not parameters.get("_LingeringTimingResolved", false)):
		_event_creation_failed = true
		push_error("LoseGold: timing and value bindings must be handled by the delayed wrapper")
		return []
	var event_parameters: Dictionary = parameters.duplicate()
	if not event_parameters.has("LocationIndex"):
		if event_parameters.get("_EffectRecipient", "") in ["OpponentAtLocation", "LieutenantAtLocation"] \
				and int(event_parameters.get("_RecipientLocationIndex", -1)) >= 0:
			event_parameters["LocationIndex"] = event_parameters["_RecipientLocationIndex"]
		elif event_parameters.has("SourceLocationIndex"):
			event_parameters["LocationIndex"] = event_parameters["SourceLocationIndex"]
	return [context.event(EffectType.Type.LOSE_GOLD, event_parameters)]
