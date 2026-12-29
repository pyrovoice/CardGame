extends Effect
class_name DuplicateEffect

func _init() -> void:
	super(EffectType.Type.DUPLICATE)

func create_events(parameters: Dictionary, context: EffectExecutionContext) -> Array[GameEventScript]:
	var amount: int = int(parameters.get("Amount", 0))
	var duplicate_keyword: String = str(parameters.get("DuplicateKeyword", ""))
	if amount <= 0 or duplicate_keyword.is_empty() or not context.has_source():
		_event_creation_failed = true
		push_error("Duplicate: a source, positive Amount, and Duplicate keyword are required")
		return []
	return [context.event(EffectType.Type.DUPLICATE, parameters)]

func validate_parameters(parameters: Dictionary) -> bool:
	return int(parameters.get("Amount", 0)) > 0 \
		and not str(parameters.get("DuplicateKeyword", "")).is_empty()

func get_description(parameters: Dictionary) -> String:
	return "Create " + str(parameters.get("Amount", 0)) + " ephemeral copy/copies"
