extends RefCounted

enum Owner { UNASSIGNED, PLAYER, OPPONENT }

var event_type: EffectType.Type
var parameters: Dictionary
var source: CardData
var eventOwner: Owner
var result: OperationResult = OperationResult.new(OperationResult.Status.FAILED)
var resolution_started: bool = false
# Attribution may be another creature; the bound instruction source is distinct.
var _instruction_source: CardData
# Private operation capability, never part of effect parameters or continuations.
var _cast_move_authorization: RefCounted

func _init(type: EffectType.Type, event_parameters: Dictionary, source_card: CardData,
		take_parameters: bool = false) -> void:
	event_type = type
	# The execution context supplies its own isolated graph. Taking ownership
	# preserves references back to its root; other callers retain copy semantics.
	parameters = event_parameters if take_parameters else event_parameters.duplicate()
	source = source_card
	_instruction_source = parameters.get("BoundSourceCardData", source_card)
	parameters["SourceCard"] = source_card
	eventOwner = infer_owner(parameters, source)
	parameters["eventOwner"] = eventOwner
	if not parameters.has("eventOwnerRole") and eventOwner == Owner.OPPONENT \
			and not parameters.has(CardAbility.SOURCE_ZONES):
		var owner_card: CardData = source if source else affected_card(parameters)
		if owner_card:
			parameters["eventOwnerRole"] = owner_card.lieutenant_role

## Patch the existing operation without resetting its result or resolution guard.
func patch(changes: Dictionary) -> void:
	var previous_role: String = parameters.get("eventOwnerRole", "")
	var previous_destination: Variant = parameters.get("DestinationZone")
	var compartment: Variant = parameters.get("CompartmentSource")
	parameters.merge(changes, true)
	if compartment != null and parameters.get("DestinationZone") != previous_destination \
			and parameters.get("CompartmentSource") == compartment:
		parameters.erase("CompartmentSource")
	parameters["SourceCard"] = source
	var modified_owner: Owner = infer_owner(parameters, source)
	if modified_owner != eventOwner and parameters.get("eventOwnerRole", "") == previous_role:
		parameters["eventOwnerRole"] = ""
	eventOwner = modified_owner

## Make a fresh instruction, not a mutated already-resolving event. Resolve it
## through resolve_instruction(), which runs the complete Effect lifecycle.
func replaced_with(type: EffectType.Type, new_arguments: Dictionary) -> Variant:
	if new_arguments.has("BoundSourceCardData") \
			and new_arguments["BoundSourceCardData"] != _instruction_source:
		push_error("GameEvent: replacement source does not match the bound instruction source")
		return null
	var derived: Dictionary = ResolutionContext.derive_instruction(parameters, new_arguments, true)
	var replacement: Variant = get_script().new(type, derived, _instruction_source, true)
	if event_type == EffectType.Type.MOVE_CARD and type == EffectType.Type.MOVE_CARD:
		replacement._cast_move_authorization = _cast_move_authorization
	return replacement

## Rules that split an operation into lower-level events retain attribution as
## well as the separate logical instruction source.
func child_event(type: EffectType.Type, arguments: Dictionary) -> Variant:
	var derived: Dictionary = ResolutionContext.derive_instruction(parameters, arguments, true)
	if parameters.has("BoundSourceCardData"):
		derived["BoundSourceCardData"] = _instruction_source
	return get_script().new(type, derived, source, true)

func resolve_instruction(game: MatchRuntime) -> OperationResult:
	if resolution_started:
		push_error("GameEvent: an instruction can only be resolved once")
		return OperationResult.new(OperationResult.Status.FAILED)
	resolution_started = true
	var effect: Effect = EffectFactory.create_effect(event_type)
	if not effect:
		result = OperationResult.new(OperationResult.Status.FAILED)
		return result
	result = await effect._resolve(parameters, _instruction_source, game, _cast_move_authorization)
	return result

static func infer_owner(event_parameters: Dictionary, source_card: CardData) -> Owner:
	if event_parameters.has("eventOwner"):
		var owner = event_parameters["eventOwner"]
		if owner is int and owner in Owner.values():
			return owner
		push_error("GameEvent: eventOwner must be a GameEvent.Owner value")
		return Owner.UNASSIGNED
	if event_parameters.has(CardAbility.SOURCE_ZONES):
		return Owner.UNASSIGNED
	if source_card:
		return Owner.PLAYER if source_card.playerOwned else Owner.OPPONENT
	var target: CardData = affected_card(event_parameters)
	if target:
		return Owner.PLAYER if target.playerControlled else Owner.OPPONENT
	return Owner.UNASSIGNED

## Recipient is independent of the event's controller. Location-based
## recipients are resolved when the event is applied, not when it is scheduled.
static func recipient_owner(event_parameters: Dictionary, controller: Owner) -> Owner:
	match str(event_parameters.get("_EffectRecipient", "Controller")):
		"Controller":
			return controller
		"Player":
			return Owner.PLAYER
		"LieutenantAtLocation":
			return Owner.OPPONENT
		"OpponentAtLocation":
			if controller == Owner.PLAYER:
				return Owner.OPPONENT
			if controller == Owner.OPPONENT:
				return Owner.PLAYER
	push_error("GameEvent: recipient requires a valid controller and selector")
	return Owner.UNASSIGNED

static func recipient_role(event_parameters: Dictionary, controller: Owner, lieutenants: Array[LieutenantData]) -> String:
	if recipient_owner(event_parameters, controller) != Owner.OPPONENT:
		return ""
	var selector: String = str(event_parameters.get("_EffectRecipient", "Controller"))
	if selector in ["OpponentAtLocation", "LieutenantAtLocation"]:
		var index: int = int(event_parameters.get("_RecipientLocationIndex", -1))
		if index >= 0 and index < lieutenants.size():
			return lieutenants[index].role
		return ""
	return str(event_parameters.get("eventOwnerRole", ""))

static func affected_card(event_parameters: Dictionary) -> CardData:
	var target: CardData = event_parameters.get("TargetCard", event_parameters.get("dying_card"))
	var targets: Array = event_parameters.get("Targets", [])
	if not target and targets.size() == 1 and targets[0] is CardData:
		target = targets[0]
	return target
