extends Effect
class_name AddGoldEffect

## Adds gold to the controlling player.
##
## Parameters:
##   Amount (int, optional): How much gold to add. Default: 1

func _init() -> void:
	super(EffectType.Type.ADD_GOLD)

func create_events(parameters: Dictionary, context: EffectExecutionContext) -> Array[GameEventScript]:
	if parameters.has("Recipient") or parameters.has("AmountFrom") \
			or (parameters.has("Timing") and not parameters.get("_LingeringTimingResolved", false)):
		_event_creation_failed = true
		push_error("AddGold: timing and value bindings must be handled by the delayed wrapper")
		return []
	return [context.event(EffectType.Type.ADD_GOLD, parameters)]

func get_description(parameters: Dictionary) -> String:
	var amount = parameters.get("Amount", 1)
	return "Add " + str(amount) + " gold"
