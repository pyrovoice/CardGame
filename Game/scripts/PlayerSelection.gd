extends RefCounted
class_name PlayerSelection

# The selection request that drives this selection
var request: SelectionRequest = null
var possible_cards: Array[CardData] = []
var selected_cards: Array[CardData] = []

# Selection state
var is_complete: bool = false
var selection_type: String = ""  # "sacrifice", "target", "choose", etc.

func _init(req: SelectionRequest, cards: Array[CardData], type: String = ""):
	request = req
	possible_cards = cards
	selection_type = type
	selected_cards = []
	is_complete = false
	_check_completion()  # Check initial completion state (handles optional requirements)

# Add a card to the selection if it's valid
func try_select_card(card_data: CardData) -> bool:
	if not card_data in possible_cards:
		return false
	
	# Toggle selection
	if card_data in selected_cards:
		selected_cards.erase(card_data)
	else:
		selected_cards.append(card_data)
	
	_check_completion()
	return true

# Check if the current selection meets the requirement
func _check_completion():
	is_complete = request.accepts(selected_cards)

func get_count_description() -> String:
	if not request.display_count_options.is_empty():
		return " or ".join(request.display_count_options)
	var minimum: int = request.display_min_count if request.display_min_count >= 0 else request.effective_min()
	var maximum: int = request.display_max_count if request.display_min_count >= 0 else request.effective_max()
	if maximum < 0:
		return str(minimum) + "+"
	if minimum == maximum:
		return str(minimum)
	if minimum == 0:
		return "up to " + str(maximum)
	return str(minimum) + " to " + str(maximum)

func get_requirement_description() -> String:
	var card_filter: String = request.description if not request.description.is_empty() else "Any"
	var count_description: String = get_count_description()
	match selection_type:
		"sacrifice":
			return "Sacrifice " + count_description + " " + card_filter
		"target":
			return "Target " + count_description + " " + card_filter
		_:
			return "Choose " + count_description + " " + card_filter
