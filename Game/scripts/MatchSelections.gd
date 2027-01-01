extends RefCounted
class_name MatchSelections

const TARGET_BINDINGS: String = "_TargetBindings"

class SelectionResult:
	var status: OperationResult.Status
	var cards: Array[CardData] = []
	var success: bool:
		get:
			return status == OperationResult.Status.COMPLETED

	func _init(p_status: OperationResult.Status, p_cards: Array[CardData] = []) -> void:
		status = p_status
		cards = p_cards.duplicate()

class TargetBindings:
	var _selection: SelectionResult
	var status: OperationResult.Status:
		get:
			return _selection.status
		set(value):
			_selection.status = value
	# One slot per targeting effect; null preserves a skipped optional effect.
	var targets: Array[CardData]:
		get:
			return _selection.cards
		set(value):
			_selection.cards = value
	# Parallel slots for optional, independent source-power targets.
	var source_targets: Array[CardData] = []
	var target_groups: Array = []
	var target_parameters: Array[Dictionary] = []
	var success: bool:
		get:
			return _selection.success

	func _init(p_status: OperationResult.Status, p_targets: Array[CardData] = [],
			p_source_targets: Array[CardData] = [], p_target_groups: Array = [],
			p_target_parameters: Array[Dictionary] = []) -> void:
		_selection = SelectionResult.new(p_status, p_targets)
		source_targets = p_source_targets.duplicate()
		target_groups = p_target_groups.duplicate(true)
		target_parameters = p_target_parameters.duplicate(true)

	func append(other: TargetBindings) -> void:
		targets.append_array(other.targets)
		source_targets.append_array(other.source_targets)
		target_groups.append_array(other.target_groups)
		target_parameters.append_array(other.target_parameters)

	func parameters_for(index: int) -> Dictionary:
		var result: Dictionary = {}
		if index < target_groups.size():
			if index < target_parameters.size():
				result = target_parameters[index].duplicate(true)
			result["Targets"] = target_groups[index].duplicate()
		elif index < targets.size() and targets[index]:
			result["Targets"] = [targets[index]]
		if index < source_targets.size() and source_targets[index]:
			result["PowerSourceTarget"] = source_targets[index]
		return result

# Comprehensive selection data structure for pre-specifying all card play choices
class CardPlaySelections:
	var additional_cost_selections: Array[CardData] = []  # Cards to sacrifice/pay additional costs (deprecated - use specific arrays)
	var replace_target: CardData = null  # Target for Replace mechanism (if using Replace casting)
	var sacrifice_targets: Array[CardData] = []  # Explicit sacrifice choices for casting or activation
	var spell_targets: Array[CardData] = []  # Targeting-effect slots; null skips an optional effect.
	var spell_source_targets: Array[CardData] = []  # Independent source-power targets, parallel to spell_targets.
	var spell_target_groups: Array = []
	var spell_target_parameters: Array[Dictionary] = []
	var ability_targets: Array[CardData] = []
	var ability_source_targets: Array[CardData] = []
	var ability_target_groups: Array = []
	var ability_target_parameters: Array[Dictionary] = []
	## Distinguishes a deliberately empty target set from an unfilled selection.
	var ability_targets_chosen: bool = false
	var activation_cost_option: int = -1
	var x_value: int = -1
	var cancelled: bool = false
	var failure_status: OperationResult.Status = OperationResult.Status.DECLINED

	func _init():
		pass

	func set_replace_target(target: CardData):
		"""Set the card to replace (automatically enables Replace casting)"""
		replace_target = target

	func add_sacrifice_target(card_data: CardData):
		"""Add a card to sacrifice for additional costs"""
		sacrifice_targets.append(card_data)

	func add_additional_cost_selection(card_data: CardData):
		"""Add a card for additional cost payment (deprecated - use add_sacrifice_target instead)"""
		add_sacrifice_target(card_data)

	func add_spell_target(card_data: CardData):
		"""Add a spell target"""
		spell_targets.append(card_data)

	func add_spell_source_target(card_data: CardData):
		"""Add the independent source-power target for a spell instruction."""
		spell_source_targets.append(card_data)

	func has_selections() -> bool:
		"""Check if any selections have been made"""
		return (additional_cost_selections.size() > 0 or
				replace_target != null or
				activation_cost_option >= 0 or
				sacrifice_targets.size() > 0 or
				spell_targets.size() > 0 or
				spell_source_targets.size() > 0 or
				spell_target_groups.size() > 0 or
				ability_targets.size() > 0 or
				ability_source_targets.size() > 0 or
				ability_target_groups.size() > 0 or
				ability_targets_chosen)
