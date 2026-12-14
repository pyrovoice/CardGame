extends Node
class_name SelectionManager

signal selection_completed(selection: RefCounted)
signal selection_cancelled()
signal selection_started()  # Emitted when selection UI is shown and ready
signal selection_updated(description: String, can_validate: bool)  # Emitted each time selection state changes

const SpellTargetSelection = MatchSelections.SpellTargetSelection
const CardPlaySelections = MatchSelections.CardPlaySelections

var current_selection: RefCounted = null  # PlayerSelection
var game_reference: Node = null
var casting_card: CardData = null  # Track the card being cast
var _interaction: InteractionCoordinator.Session

# Reference to container visualizer
var container_visualizer: CardContainerVizualizer = null

# Track if using visualizer for current selection
var using_visualizer: bool = false

# Start a new card selection process and wait for completion
func start_selection_and_wait(game_ref: Game, request: SelectionRequest, session: InteractionCoordinator.Session):
	if not game_ref.interactions.owns(session) or session.kind != InteractionCoordinator.Kind.SELECTION:
		push_error("Selection requires an active managed selection session")
		return null
	print("Starting selection and waiting for completion...")
	
	# Pre-selected cards bypass the UI entirely
	if not request.preselected.is_empty():
		print("Using pre-selected cards: ", request.preselected.size())
		return request.preselected
	_interaction = session
	session.add_cleanup(_cleanup_interaction.bind(session))
	
	# Store casting card for potential cancellation
	casting_card = request.casting_card
	
	# Initialize the selection
	var player_selection_script = load("res://Game/scripts/PlayerSelection.gd")
	current_selection = player_selection_script.new(request, request.pool, request.context)
	game_reference = game_ref
	if not game_ref.game_view.headless:
		game_ref.game_view.player_hand.set_grouping_suspended(true)
	
	# Check if all possible cards are in the same container zone
	var container_zone = _get_container_zone_if_all_same(request.pool, game_ref.game_data)
	var all_container_cards: bool = not request.pool.is_empty()
	for candidate: CardData in request.pool:
		if not _is_container_zone(game_ref.game_data.get_card_zone(candidate)):
			all_container_cards = false
			break
	var has_hidden_hand: bool = false
	for candidate: CardData in request.pool:
		if candidate.current_zone in GameView.LIEUTENANT_HAND_ZONES:
			has_hidden_hand = true
			break
	
	if (container_zone != null or all_container_cards or has_hidden_hand) and container_visualizer:
		# Use visualizer for container selection
		using_visualizer = true
		print("🗂️ [SELECTION] Using container visualizer")
		
		# Get all cards in the container zone from GameData
		var game = game_reference as Game
		if game and game.game_data:
			var all_cards_in_zone: Array[CardData] = request.pool
			if container_zone != null and container_zone not in [GameZone.e.EXILE_PLAYER, GameZone.e.EXILE_OPPONENT]:
				all_cards_in_zone = game.game_data.get_cards_in_zone(container_zone)
			
			# Setup visualizer with all cards and selectable cards
			container_visualizer.setContainer(all_cards_in_zone, request.pool)
			container_visualizer.set_selection_callback(_on_visualizer_card_clicked)
			container_visualizer.show()
	else:
		# Use 3D world highlighting for non-container selections
		using_visualizer = false
		print("🔍 [SELECTION] Highlighting ", request.pool.size(), " possible cards in 3D world")
		var hm := _get_highlight_manager()
		if hm:
			hm.clear_all()
			for card_data in request.pool:
				var card_node: Card = game_ref.game_view.get_card_view(card_data)
				if card_node:
					hm.set_card_highlight(card_node, HighlightManager.CardHighlightState.CASTABLE)
	
	var completion: Array = []
	var observer: Callable = func(value: Variant) -> void: completion.append(value)
	selection_completed.connect(observer)
	_update_ui(false)
	if completion.is_empty():
		selection_started.emit()
	if completion.is_empty() and _should_auto_validate():
		validate_selection()
	
	if completion.is_empty():
		await selection_completed
	selection_completed.disconnect(observer)
	var result: Variant = completion[0]
	
	if result:
		print("Selection completed with ", result.selected_cards.size(), " cards")
		return result.selected_cards
	else:
		print("Selection was cancelled or failed")
		return null  # null = explicitly rejected; [] = confirmed with no cards

func _get_container_zone_if_all_same(cards: Array[CardData], data: GameData) -> Variant:
	"""Check if all cards are in the same container zone. Returns zone enum or null."""
	if cards.is_empty():
		return null
	
	var first_zone: GameZone.e = data.get_card_zone(cards[0])
	if not _is_container_zone(first_zone):
		return null
	
	# Check if all cards are in the same zone
	for card_data in cards:
		if data.get_card_zone(card_data) != first_zone:
			return null  # Cards are in different zones
	
	return first_zone

func _is_container_zone(zone: GameZone.e) -> bool:
	"""Check if a zone is a container zone (hand, deck, graveyard) vs battlefield"""
	return GameZone.is_hand_zone(zone) or zone in [
		GameZone.e.DECK_PLAYER,
		GameZone.e.DECK_OPPONENT,
		GameZone.e.DECK_AGGRO,
		GameZone.e.DECK_CONTROL,
		GameZone.e.DECK_COMBO,
		GameZone.e.DECK_COMMANDER,
		GameZone.e.GRAVEYARD_PLAYER,
		GameZone.e.GRAVEYARD_OPPONENT,
		GameZone.e.EXILE_PLAYER,
		GameZone.e.EXILE_OPPONENT,
		GameZone.e.EXTRA_DECK_PLAYER
	]

func _on_visualizer_card_clicked(card_data: CardData):
	"""Handle card click from visualizer during selection"""
	if not current_selection:
		return
	
	if current_selection.try_select_card(card_data):
		_update_ui()

# Create a new empty selection set
func create_card_play_selections() -> CardPlaySelections:
	"""Factory method to create a new CardPlaySelections instance"""
	return CardPlaySelections.new()

# Handle card click during selection
func handle_card_click(card_node: Card):
	if not current_selection:
		return
	var card_data = card_node.cardData
	if not card_data:
		return
	
	if current_selection.try_select_card(card_data):
		var hm := _get_highlight_manager()
		if hm and not using_visualizer:
			var state = HighlightManager.CardHighlightState.SELECTED if card_data in current_selection.selected_cards else HighlightManager.CardHighlightState.CASTABLE
			hm.set_card_highlight(card_node, state)
		_update_ui()

func _update_ui(auto_validate: bool = true):
	if not current_selection:
		return
	
	var desc: String = ""
	
	# Custom confirm label takes priority over the auto-generated description
	if not current_selection.request.confirm_text.is_empty():
		desc = current_selection.request.confirm_text
	else:
		# Build description text with count
		desc = current_selection.get_requirement_description()
		desc += " (" + str(current_selection.selected_cards.size()) + "/" + str(current_selection.request.count) + ")"
	var game: Game = game_reference as Game
	game.game_view.set_session_action_buttons(_interaction,
		{"text": desc, "callback": validate_selection.bind(_interaction), "disabled": not current_selection.is_complete},
		{"text": "Cancel", "callback": cancel_selection.bind(_interaction)})
	
	# Update visualizer selection states if using it
	if using_visualizer and container_visualizer:
		container_visualizer.update_card_selection_states(current_selection.selected_cards)
	
	# Notify any UI listening (SelectionUI connects to this signal via link())
	selection_updated.emit(desc, current_selection.is_complete)
	
	# Auto-validate when selection is mandatory and full (optional selections require explicit confirmation)
	if auto_validate and _should_auto_validate():
		validate_selection()

func _should_auto_validate() -> bool:
	"""Returns true when a mandatory selection is full and should auto-confirm without user clicking Validate."""
	if not current_selection or not current_selection.is_complete:
		return false
	if current_selection.request.is_optional:
		return false
	var max_count = current_selection.request.effective_max()
	return current_selection.selected_cards.size() >= max_count

func validate_selection(owner: InteractionCoordinator.Session = null):
	"""Public method for controller to validate selection"""
	if owner != null and owner != _interaction:
		return
	if current_selection and current_selection.is_complete:
		selection_completed.emit(current_selection)

func cancel_selection(owner: InteractionCoordinator.Session = null):
	"""Public method for controller to cancel selection"""
	if owner != null and owner != _interaction:
		return
	if not current_selection or not is_instance_valid(game_reference):
		return
	# A player's decline is a normal result; teardown cancels the session itself.
	selection_completed.emit(null)
	selection_cancelled.emit()

func _cleanup_interaction(session: InteractionCoordinator.Session) -> void:
	if _interaction != session:
		return
	_interaction = null
	_end_selection()
	if session.cancelled:
		selection_cancelled.emit()
		selection_completed.emit(null)

func _end_selection():
	# Restore card states
	if current_selection:
		if using_visualizer:
			# Clear visualizer selection states
			if container_visualizer:
				container_visualizer.update_card_selection_states([])
				container_visualizer.hide()
		# Always refresh highlights - visualizer selections leave hand cards in a stale state
		var hm := _get_highlight_manager()
		if hm:
			hm.onHighlight()
	
	# Clear selection state
	var game: Game = game_reference as Game
	if game and not game.game_view.headless:
		game.game_view.player_hand.set_grouping_suspended(false)
	current_selection = null
	game_reference = null
	casting_card = null
	using_visualizer = false

# Helper to get the HighlightManager from game_reference
func _get_highlight_manager() -> HighlightManager:
	var game := game_reference as Game
	if game:
		return game.highlightManager
	return null

# Check if we're currently in a selection process
func is_selecting() -> bool:
	return current_selection != null

# Get the current casting card
func get_casting_card() -> CardData:
	return casting_card
