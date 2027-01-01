extends Resource
class_name HighlightManager

## Single source of truth for all 3D Card visual highlight state.
## External systems (SelectionManager, effects)

enum CardHighlightState {
	NONE,              ## Normal, no tint, no outline
	CASTABLE,           ## Blue outline, normal brightness
	SPECIAL_CAST,       ## Yellow outline - castable via a special condition (e.g. location discount) - "cast me!"
	DIMMED,             ## Greyed out (non-castable during a highlight pass)
	SELECTED,           ## Green tint, green outline (chosen during selection)
	DRAG_OUTSIDE,       ## Red outline (being dragged outside the hand zone)
}

var game: Game
var currently_dragged_card: Card = null
var drag_outside_hand: bool = false

## Registry of all card highlight states managed by this system.
var _highlight_states: Dictionary = {}  # Card -> CardHighlightState

## Combat zones currently highlighted as valid location-discount drop targets.
var _highlighted_zones: Array[CombatZone] = []
var _turn_highlights_active: bool = false

func _init(_game: Game) -> void:
	game = _game

# ─── Card animator connection ────────────────────────────────────────────────

func connect_to_card_animator(card: Card) -> void:
	if not card or not card.getAnimator():
		return
	var animator = card.getAnimator()
	animator.drag_started.connect(_on_card_drag_started)
	animator.drag_position_changed.connect(_on_card_drag_position_changed)
	animator.drag_ended.connect(_on_card_drag_ended)

# ─── Public API ──────────────────────────────────────────────────────────────

func set_card_highlight(card: Card, state: CardHighlightState) -> void:
	"""Set a card's highlight state and apply visuals immediately."""
	if not is_instance_valid(card):
		return
	if state == CardHighlightState.NONE:
		_highlight_states.erase(card)
	else:
		_highlight_states[card] = state
	_apply_visual(card, state)

func clear_card_highlight(card: Card) -> void:
	"""Remove highlight from a single card (resets to NONE)."""
	set_card_highlight(card, CardHighlightState.NONE)

func clear_all() -> void:
	"""Remove all tracked highlights and reset every card to NONE visuals."""
	_turn_highlights_active = false
	var cards: Array = _highlight_states.keys().duplicate()
	_highlight_states.clear()
	for card in cards:
		if is_instance_valid(card):
			_apply_visual(card, CardHighlightState.NONE)

# ─── Turn highlighting ────────────────────────────────────────────────────────

func onHighlight() -> void:
	"""Highlight castable cards in hand/extra deck; dim the rest."""
	var hand_cards = game.game_view.player_hand.get_children() if game and game.game_view.player_hand else []
	clear_all()
	_turn_highlights_active = true
	_highlightHandCards()
	_highlightExtraDeckDisplayCards()

func refresh_cost_dependencies() -> void:
	if currently_dragged_card:
		_update_drag_highlights()
	elif _turn_highlights_active:
		game.highlightCastableCards()

func _highlightHandCards() -> void:
	if not game or not game.game_view.player_hand:
		return
	for card in game.game_view.player_hand.get_children():
		if card is Card:
			set_card_highlight(card, _compute_castability_state(card.cardData))

func _highlightExtraDeckDisplayCards() -> void:
	if not game or not game.game_view.extra_hand:
		return
	for card in game.game_view.extra_hand.get_children():
		if card is Card:
			var slot: ExtraDeckSlot = (card as Card).extra_deck_slot
			set_card_highlight(card, _compute_castability_state(card.cardData) if slot \
				and slot.refresh_remaining == 0 and not slot.casting else CardHighlightState.DIMMED)

func _compute_castability_state(card_data: CardData) -> CardHighlightState:
	"""Blue if affordable at its printed cost; yellow if only affordable via a location discount; dimmed otherwise."""
	if game.runtime.payment.canPayCardAtBaseCost(card_data):
		return CardHighlightState.CASTABLE
	if game.runtime.payment.isCardCastable(card_data):
		return CardHighlightState.SPECIAL_CAST
	return CardHighlightState.DIMMED

# ─── Drag handling ────────────────────────────────────────────────────────────

func _on_card_drag_started(card: Card) -> void:
	start_card_drag(card)

func _on_card_drag_position_changed(card: Card, is_outside_hand: bool) -> void:
	update_card_drag_position(card, is_outside_hand)

func _on_card_drag_ended(card: Card) -> void:
	end_card_drag(card)

func start_card_drag(card: Card) -> void:
	currently_dragged_card = card
	drag_outside_hand = false
	_update_drag_highlights()

func update_card_drag_position(card: Card, is_outside_hand: bool) -> void:
	if card != currently_dragged_card:
		return
	if drag_outside_hand != is_outside_hand:
		drag_outside_hand = is_outside_hand
		_update_drag_highlights()

func end_card_drag(card: Card) -> void:
	if card != currently_dragged_card:
		return
	currently_dragged_card = null
	drag_outside_hand = false
	_clear_zone_highlights()
	onHighlight()

func _update_drag_highlights() -> void:
	if not currently_dragged_card:
		return
	clear_all()
	var card_data = currently_dragged_card.cardData
	var state: CardHighlightState
	if drag_outside_hand:
		state = CardHighlightState.DRAG_OUTSIDE
	elif game.runtime.payment.canPayCardAtBaseCost(card_data):
		state = CardHighlightState.CASTABLE
	elif game.runtime.payment.isCardCastable(card_data):
		state = CardHighlightState.SPECIAL_CAST
	else:
		state = CardHighlightState.NONE
	set_card_highlight(currently_dragged_card, state)
	
	_update_zone_highlights(card_data)

func _update_zone_highlights(card_data: CardData) -> void:
	"""Highlight combat zones that would grant card_data's location-based discount right now."""
	_clear_zone_highlights()
	if not game or not game.runtime.payment.hasCastDiscount(card_data):
		return
	for i in range(game.game_view.get_combat_zones().size()):
		var combat_zone = game.game_view.get_combat_zones()[i]
		var zone_enum = (GameZone.e.COMBAT_PLAYER_1 + i) as GameZone.e
		if game.runtime.payment.castDiscountAppliesAt(card_data, zone_enum):
			combat_zone.set_location_highlight(true)
			_highlighted_zones.append(combat_zone)

func _clear_zone_highlights() -> void:
	for combat_zone in _highlighted_zones:
		if is_instance_valid(combat_zone):
			combat_zone.set_location_highlight(false)
	_highlighted_zones.clear()

# ─── Visual application ───────────────────────────────────────────────────────

func _apply_visual(card: Card, state: CardHighlightState) -> void:
	if not is_instance_valid(card):
		return

	# Modulate on Card2D
	if card.card_2d:
		var color: Color
		match state:
			CardHighlightState.DIMMED:       color = Color(0.6, 0.6, 0.6)
			CardHighlightState.SELECTED:     color = Color(0.7, 1.0, 0.7)
			_:                               color = Color.WHITE
		card.card_2d.set_base_modulate(color)

	# Outline mesh
	var show_outline := state in [CardHighlightState.CASTABLE, CardHighlightState.SPECIAL_CAST, CardHighlightState.SELECTED, CardHighlightState.DRAG_OUTSIDE]
	if card.highlight_mesh:
		card.highlight_mesh.visible = show_outline
		if show_outline:
			var outline_color: Color
			match state:
				CardHighlightState.CASTABLE:           outline_color = Color.BLUE
				CardHighlightState.SPECIAL_CAST:  outline_color = Color.YELLOW
				CardHighlightState.SELECTED:           outline_color = Color.GREEN
				CardHighlightState.DRAG_OUTSIDE:       outline_color = Color.RED
				_:                                      outline_color = Color.WHITE
			card.set_outline_color(outline_color)
