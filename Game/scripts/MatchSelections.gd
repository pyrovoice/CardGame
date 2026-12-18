extends RefCounted
class_name MatchSelections

class SpellTargetSelection:
	var status: OperationResult.Status
	# One slot per targeting effect; null preserves a skipped optional effect.
	var targets: Array[CardData] = []
	var success: bool:
		get:
			return status == OperationResult.Status.COMPLETED

	func _init(p_status: OperationResult.Status, p_targets: Array[CardData] = []) -> void:
		status = p_status
		targets = p_targets.duplicate()

# Comprehensive selection data structure for pre-specifying all card play choices
class CardPlaySelections:
	var additional_cost_selections: Array[CardData] = []  # Cards to sacrifice/pay additional costs (deprecated - use specific arrays)
	var replace_target: CardData = null  # Target for Replace mechanism (if using Replace casting)
	var sacrifice_targets: Array[CardData] = []  # Cards to sacrifice for SacrificePermanent costs
	var spell_targets: Array[CardData] = []  # Targeting-effect slots; null skips an optional effect.
	var ability_targets: Array[CardData] = []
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

	func has_selections() -> bool:
		"""Check if any selections have been made"""
		return (additional_cost_selections.size() > 0 or
				replace_target != null or
				sacrifice_targets.size() > 0 or
				spell_targets.size() > 0)
