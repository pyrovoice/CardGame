extends "res://Shared/scripts/Abilities/Events/EventRule.gd"

static func numeric_parameters(_type: EffectType.Type) -> Dictionary:
	return {"Amount": 1}

var requested_amount: int

func _init(p_event: GameEventScript) -> void:
	super(p_event)
	requested_amount = resolve_numeric(event.parameters.get("Amount", 1))

func can_begin(game_context: MatchRuntime) -> bool:
	return rest_snapshot_is_current(game_context)

func apply(game_context: MatchRuntime) -> Array[CardData]:
	if not rest_snapshot_is_current(game_context):
		return []
	var event_targets: Array = event.parameters.get("Targets", [])
	if event_targets.size() != 1 or not event_targets[0] is CardData:
		push_error("HealEvent: expected exactly one valid target")
		application_succeeded = false
		return []
	var target: CardData = event_targets[0]
	var heal_amount: int = resolve_numeric(event.parameters.get("Amount", 1))
	if heal_amount < 0:
		push_error("HealEvent: healing cannot be negative")
		application_succeeded = false
		return []
	print("💤 ", target.cardName, " heals ", heal_amount, " damage")
	var damage_before: int = target.getDamage()
	target.heal(heal_amount)
	applied_data = {"amount": damage_before - target.getDamage(), "target": target}
	applied_data["presentation"] = {"card": target, "text": "+" + str(heal_amount), "color": Color.GREEN}
	if target.getDamage() < damage_before:
		await game_context.emit_game_event(TriggeredAbility.GameEventType.CARD_HEALED, target, {
			"source": event.source, "cause": event.parameters.get("Cause", "Effect"),
			"eventOwner": event.eventOwner,
			"requested_amount": requested_amount,
			"actual_amount": damage_before - target.getDamage()
		})
	return [target]
