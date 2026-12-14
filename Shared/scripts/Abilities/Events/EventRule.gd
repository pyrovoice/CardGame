extends RefCounted

const GameEventScript = preload("res://Shared/scripts/Abilities/Events/GameEvent.gd")
const Owner = GameEventScript.Owner

var event: GameEventScript
var resolver: EventResolver
var applied_data: Dictionary = {}
var additional_records: Array = []
var application_succeeded: bool = true
var failure_status: OperationResult.Status = OperationResult.Status.FAILED
var active_lineage: Array = []

func _init(p_event: GameEventScript) -> void:
	event = p_event

static func numeric_parameters(_type: EffectType.Type) -> Dictionary:
	return {}

func resolve_numeric(value: Variant) -> int:
	return Effect.resolve_numeric(value, ResolutionContext.from_parameters(event.parameters))

func prepare_event(_game_context: MatchRuntime) -> GameEventScript:
	return null

func can_begin(_game_context: MatchRuntime) -> bool:
	return true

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
	if event.eventOwner == Owner.PLAYER:
		return game_context.game_data.player_gold
	var lieutenant: LieutenantData = game_context.game_data.get_lieutenant_data_by_role(event.parameters.get("eventOwnerRole", ""))
	if lieutenant:
		return lieutenant.gold
	push_warning("Opponent gold effect has no Lieutenant role; using the leftmost budget")
	return game_context.game_data.lieutenant_datas[0].gold

func owner_hand_zone(game_context: MatchRuntime) -> GameZone.e:
	if event.eventOwner == Owner.PLAYER:
		return GameZone.e.HAND_PLAYER
	var lieutenant: LieutenantData = game_context.game_data.get_lieutenant_data_by_role(event.parameters.get("eventOwnerRole", ""))
	return lieutenant.hand_zone if lieutenant else GameZone.e.HAND_COMMANDER
