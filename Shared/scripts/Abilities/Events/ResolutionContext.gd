extends RefCounted
class_name ResolutionContext

const GameEventScript = preload("res://Shared/scripts/Abilities/Events/GameEvent.gd")

var remembered_cards: Array[CardData] = []
var previous_result: OperationResult = OperationResult.new()
var lineage: Array[ReplacementEffect] = []
var event_owner: GameEventScript.Owner = GameEventScript.Owner.UNASSIGNED
var owner_role: String = ""
# Shared by snapshots so suspended and queued work observes the same cancellation.
var cancellation: InteractionCoordinator.CancellationScope

func bind_interaction(coordinator: InteractionCoordinator) -> void:
	if cancellation == null:
		cancellation = coordinator.cancellation_scope()

func is_cancelled() -> bool:
	return cancellation != null and cancellation.is_cancelled()

func snapshot() -> ResolutionContext:
	var copy: ResolutionContext = ResolutionContext.new()
	copy.remembered_cards = remembered_cards.duplicate()
	copy.previous_result = previous_result.snapshot()
	copy.lineage = lineage.duplicate()
	copy.event_owner = event_owner
	copy.owner_role = owner_role
	copy.cancellation = cancellation
	return copy

static func from_parameters(parameters: Dictionary) -> ResolutionContext:
	var context: ResolutionContext = parameters.get("ResolutionContext")
	if context:
		return context
	context = ResolutionContext.new()
	if parameters.has("PreviousResult"):
		context.previous_result = OperationResult.from_dictionary(parameters["PreviousResult"])
	return context
