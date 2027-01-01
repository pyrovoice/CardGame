extends RefCounted
class_name ResolutionContext

const GameEventScript = preload("res://Shared/scripts/Abilities/Events/GameEvent.gd")
const PaidCostScript = preload("res://Shared/scripts/Abilities/Events/PaidCost.gd")

var remembered_cards: Array[CardData] = []
var previous_result: OperationResult = OperationResult.new()
var lineage: Array[ReplacementEffect] = []
var event_owner: GameEventScript.Owner = GameEventScript.Owner.UNASSIGNED
var owner_role: String = ""
var paid_cost: PaidCostScript
var paid_card: CardData
var iteration_entry: Dictionary = {}
var preserve_null_cast_source: bool = false
# Shared by snapshots so suspended and queued work observes the same cancellation.
var cancellation: InteractionCoordinator.CancellationScope

# Only execution bindings belong in this schema, never operation payloads or source views.
const INSTRUCTION_BINDINGS: Array[String] = [
	"eventOwner", "eventOwnerRole", "_SourceControllerMetadataUnavailable",
	"_EffectRecipient", "_RecipientLocationIndex",
	"EventContext", "TriggeredCardData", "ReplacedCard", "Cause",
	"GeneralControllerIsPlayer", "SourceLocationIndex", CardAbility.SOURCE_ZONES,
	"CombatEndingContext", "CombatEndContext",
]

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
	copy.paid_cost = paid_cost
	copy.paid_card = paid_card
	copy.iteration_entry = iteration_entry.duplicate(true)
	copy.preserve_null_cast_source = preserve_null_cast_source
	copy.cancellation = cancellation
	return copy

func for_trigger() -> ResolutionContext:
	var copy := ResolutionContext.new()
	copy.paid_cost = paid_cost
	copy.paid_card = paid_card
	copy.cancellation = cancellation
	return copy

func for_queued_continuation() -> ResolutionContext:
	var copy: ResolutionContext = snapshot()
	copy.lineage.clear()
	return copy

## Capture one instruction's bindings, then project them onto fresh arguments.
## Immediate sequences share their result context; detached work requests a snapshot.
static func derive_instruction(parent: Dictionary, arguments: Dictionary,
		detached: bool = false) -> Dictionary:
	var context: ResolutionContext = from_parameters(parent)
	if detached:
		context = context.snapshot()
	var bindings: Dictionary = {}
	for key: String in INSTRUCTION_BINDINGS:
		if parent.has(key):
			bindings[key] = parent[key]
	if parent.has("DrawCause"):
		bindings["Cause"] = parent["DrawCause"]
	var derived: Dictionary = EffectExecutionContext._copy_graph(arguments, false)
	derived.merge(EffectExecutionContext._copy_graph(bindings, false), false)
	derived["ResolutionContext"] = context
	return derived

static func from_parameters(parameters: Dictionary) -> ResolutionContext:
	var context: ResolutionContext = parameters.get("ResolutionContext")
	if context:
		return context
	context = ResolutionContext.new()
	if parameters.has("PreviousResult"):
		context.previous_result = OperationResult.from_dictionary(parameters["PreviousResult"])
	return context
