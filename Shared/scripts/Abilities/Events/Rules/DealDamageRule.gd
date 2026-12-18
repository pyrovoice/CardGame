extends "res://Shared/scripts/Abilities/Events/EventRule.gd"

static func numeric_parameters(_type: EffectType.Type) -> Dictionary:
	return {"NumDamage": 0}

var requested_amount: int
var applied_amount: int = 0
var applied_target: CardData

func _init(p_event: GameEventScript) -> void:
	super(p_event)
	requested_amount = resolve_numeric(event.parameters.get("NumDamage", 0))

func apply(game_context: MatchRuntime) -> Array[CardData]:
	var damage: int = resolve_numeric(event.parameters.get("NumDamage", 0))
	if damage < 0:
		push_error("DealDamageEvent: damage cannot be negative")
		application_succeeded = false
		return []
	if event.parameters.has("LocationIndex"):
		var location_index: int = event.parameters["LocationIndex"]
		if location_index < 0 or location_index >= game_context.data.combatLocationDatas.size():
			push_error("DealDamageEvent: invalid location index")
			application_succeeded = false
			return []
		if not require_owner():
			return []
		game_context.apply_location_damage(location_index, damage, event.parameters.get("PlayerDamage", event.eventOwner == Owner.PLAYER),
			event.source, event.parameters.get("Cause", "Effect") == "Combat")
		applied_amount = maxi(damage, 0)
		if event.parameters.get("Cause", "Effect") == "Combat":
			game_context.combat.record_location_combat_damage(location_index,
				event.parameters.get("PlayerDamage", event.eventOwner == Owner.PLAYER), applied_amount)
		applied_data = {"amount": applied_amount, "location_index": location_index}
		return []
	var event_targets: Array = event.parameters.get("Targets", [])
	if event_targets.size() != 1 or not event_targets[0] is CardData:
		push_error("DealDamageEvent: expected exactly one valid target")
		application_succeeded = false
		return []
	var target: CardData = event_targets[0]
	applied_target = target
	print("⚡ ", event.source.cardName if event.source else "Game", " deals ", damage, " damage to ", target.cardName)
	var combat_damage: bool = event.parameters.get("Cause", "Effect") == "Combat"
	if combat_damage:
		game_context.presentation.defer_combat_damage(target, damage)
	var remaining_life: int = target.get_remaining_life()
	target.receiveDamage(damage)
	applied_amount = damage
	applied_data = {"amount": damage, "target": target, "combat_damage": combat_damage}
	# Identify this hit, not damage from a redirect or replacement instruction.
	applied_data["damage_event_id"] = event.get_instance_id()
	applied_data["remaining_life_before_damage"] = remaining_life
	applied_data["presentation"] = {"card": target, "text": "-" + str(damage), "color": Color.RED}
	if damage > 0:
		await game_context.emit_game_event(TriggeredAbility.GameEventType.DAMAGE_DEALT, target, {
			"source": event.source, "cause": event.parameters.get("Cause", "Effect"),
			"eventOwner": event.eventOwner,
			"requested_amount": requested_amount, "actual_amount": damage,
			"controller_is_player": event.eventOwner == Owner.PLAYER
		})
	return [target]
