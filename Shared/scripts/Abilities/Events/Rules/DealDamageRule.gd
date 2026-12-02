extends "res://Shared/scripts/Abilities/Events/EventRule.gd"

static func numeric_parameters(_type: EffectType.Type) -> Dictionary:
	return {"NumDamage": 0}

var requested_amount: int
var applied_amount: int = 0
var applied_target: CardData

func _init(p_event: GameEventScript) -> void:
	super(p_event)
	requested_amount = resolve_numeric(event.parameters.get("NumDamage", 0))

func apply(game_context: Game) -> Array[CardData]:
	var damage: int = resolve_numeric(event.parameters.get("NumDamage", 0))
	if damage < 0:
		push_error("DealDamageEvent: damage cannot be negative")
		application_succeeded = false
		return []
	var location: CombatZone = event.parameters.get("Location")
	if location:
		if not require_owner():
			return []
		game_context._apply_damage_to_location(damage, event.parameters.get("PlayerDamage", event.eventOwner == Owner.PLAYER), location)
		applied_amount = maxi(damage, 0)
		applied_data = {"amount": applied_amount, "location": location}
		return []
	var event_targets: Array = event.parameters.get("Targets", [])
	if event_targets.size() != 1 or not event_targets[0] is CardData:
		push_error("DealDamageEvent: expected exactly one valid target")
		application_succeeded = false
		return []
	var target: CardData = event_targets[0]
	applied_target = target
	print("⚡ ", event.source.cardName if event.source else "Game", " deals ", damage, " damage to ", target.cardName)
	target.receiveDamage(damage)
	applied_amount = damage
	applied_data = {"amount": damage, "target": target}
	var target_node: Card = target.get_card_object()
	if target_node and is_instance_valid(target_node):
		applied_data["presentation"] = {"position": target_node.global_position, "text": "-" + str(damage), "color": Color.RED}
	if damage > 0:
		await game_context.emit_game_event(TriggeredAbility.GameEventType.DAMAGE_DEALT, target, {
			"source": event.source, "cause": event.parameters.get("Cause", "Effect"),
			"eventOwner": event.eventOwner,
			"requested_amount": requested_amount, "actual_amount": damage,
			"controller_is_player": event.eventOwner == Owner.PLAYER
		})
	return [target]
