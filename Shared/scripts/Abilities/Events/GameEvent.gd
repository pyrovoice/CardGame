extends RefCounted

enum Owner { UNASSIGNED, PLAYER, OPPONENT }

var event_type: EffectType.Type
var parameters: Dictionary
var source: CardData
var eventOwner: Owner
var result: OperationResult = OperationResult.new(OperationResult.Status.FAILED)
var resolution_started: bool = false

func _init(type: EffectType.Type, event_parameters: Dictionary, source_card: CardData) -> void:
	event_type = type
	parameters = event_parameters.duplicate()
	source = source_card
	parameters["SourceCard"] = source_card
	eventOwner = infer_owner(parameters, source)
	parameters["eventOwner"] = eventOwner
	if not parameters.has("eventOwnerRole") and eventOwner == Owner.OPPONENT:
		var owner_card: CardData = source if source else affected_card(parameters)
		if owner_card:
			parameters["eventOwnerRole"] = owner_card.lieutenant_role

static func infer_owner(event_parameters: Dictionary, source_card: CardData) -> Owner:
	if event_parameters.has("eventOwner"):
		var owner = event_parameters["eventOwner"]
		if owner is int and owner in Owner.values():
			return owner
		push_error("GameEvent: eventOwner must be a GameEvent.Owner value")
		return Owner.UNASSIGNED
	if source_card:
		return Owner.PLAYER if source_card.playerOwned else Owner.OPPONENT
	var target: CardData = affected_card(event_parameters)
	if target:
		return Owner.PLAYER if target.playerControlled else Owner.OPPONENT
	return Owner.UNASSIGNED

static func affected_card(event_parameters: Dictionary) -> CardData:
	var target: CardData = event_parameters.get("TargetCard", event_parameters.get("dying_card"))
	var targets: Array = event_parameters.get("Targets", [])
	if not target and targets.size() == 1 and targets[0] is CardData:
		target = targets[0]
	return target
