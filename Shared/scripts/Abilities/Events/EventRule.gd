extends RefCounted

const GameEventScript = preload("res://Shared/scripts/Abilities/Events/GameEvent.gd")
const Owner = GameEventScript.Owner

var event: GameEventScript
var resolver: EventResolver
var applied_data: Dictionary = {}
var additional_records: Array = []
var application_succeeded: bool = true
var failure_status: OperationResult.Status = OperationResult.Status.FAILED
## Replacements inherited from the enclosing operation, before this event's own replacements.
var inherited_lineage: Array = []
var active_lineage: Array = []
var rest_snapshot: Dictionary = {}
var combat_end_context: Dictionary = {}

func _init(p_event: GameEventScript) -> void:
	event = p_event
	rest_snapshot = event.parameters.get("RestSnapshot", {}).duplicate()
	combat_end_context = event.parameters.get("CombatEndContext", {}).duplicate()

static func numeric_parameters(_type: EffectType.Type) -> Dictionary:
	return {}

func resolve_numeric(value: Variant) -> int:
	return Effect.resolve_numeric(value, ResolutionContext.from_parameters(event.parameters))

func prepare_event(_game_context: MatchRuntime) -> GameEventScript:
	return null

func can_begin(_game_context: MatchRuntime) -> bool:
	return true

func can_continue(game_context: MatchRuntime) -> bool:
	return (rest_snapshot.is_empty() or CombatResolver.combat_end_is_current(game_context, rest_snapshot)) \
		and (combat_end_context.is_empty() or CombatResolver.combat_end_is_current(game_context, combat_end_context))

func rest_snapshot_is_current(game_context: MatchRuntime) -> bool:
	var snapshot: Dictionary = rest_snapshot
	if snapshot.is_empty():
		return true
	var card: CardData = snapshot["card"]
	return card.zone_revision == snapshot["revision"] \
		and game_context.game_data.get_card_zone(card) == snapshot["zone"] \
		and CombatResolver.combat_end_is_current(game_context, snapshot)

func apply(_game_context: MatchRuntime) -> Array[CardData]:
	push_error("EventRule.apply() must be implemented")
	application_succeeded = false
	return []

func require_owner() -> bool:
	if event.eventOwner == Owner.UNASSIGNED:
		push_error("GameEvent: this operation requires an event owner")
		application_succeeded = false
		return false
	return true

func owner_gold_pool(game_context: MatchRuntime) -> SignalInt:
	var recipient: Owner = GameEventScript.recipient_owner(event.parameters, event.eventOwner)
	if recipient == Owner.PLAYER:
		return game_context.game_data.player_gold
	var role: String = GameEventScript.recipient_role(event.parameters, event.eventOwner, game_context.data.lieutenant_datas)
	var lieutenant: LieutenantData = game_context.game_data.get_lieutenant_data_by_role(role)
	if lieutenant:
		return lieutenant.gold
	push_warning("Opponent gold effect has no Lieutenant role; using the leftmost budget")
	return game_context.game_data.lieutenant_datas[0].gold

func owner_hand_zone(game_context: MatchRuntime) -> GameZone.e:
	if GameEventScript.recipient_owner(event.parameters, event.eventOwner) == Owner.PLAYER:
		return GameZone.e.HAND_PLAYER
	var role: String = GameEventScript.recipient_role(event.parameters, event.eventOwner, game_context.data.lieutenant_datas)
	var lieutenant: LieutenantData = game_context.game_data.get_lieutenant_data_by_role(role)
	return lieutenant.hand_zone if lieutenant else GameZone.e.HAND_COMMANDER
