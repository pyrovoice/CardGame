extends Effect
class_name AddGoldEffect

## Adds gold to the controlling player.
##
## Parameters:
##   Amount (int, optional): How much gold to add. Default: 1

func _init() -> void:
	super(EffectType.Type.ADD_GOLD)

func get_description(parameters: Dictionary) -> String:
	var amount = parameters.get("Amount", 1)
	return "Add " + str(amount) + " gold"
