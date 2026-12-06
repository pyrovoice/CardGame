extends RefCounted
class_name PromptCoordinator

var _game_ref: WeakRef
signal combat_placement_settled
var combat_slot_indicators: Array[CombatSlotIndicator] = []
var _game: Game:
	get:
		return _game_ref.get_ref() as Game

func _init(game: Game) -> void:
	_game_ref = weakref(game)

func setup() -> void:
	_game.selection_manager.container_visualizer = _game.game_view.container_visualizer
	_game.selection_manager.selection_started.connect(_game.player_control.cancel_player_drag)

func cancel() -> void:
	if _game.selection_manager.is_selecting():
		_game.selection_manager.cancel_selection()
	else:
		_game.interactions.cancel_current()

func choose_card(items: Array[CardData], dismissible: bool, source: CardData) -> Variant:
	return await _game.runtime.choose_card(items, dismissible, source)

func present_choice(session: InteractionCoordinator.Session, items: Array[CardData], dismissible: bool) -> int:
	var picker: CardChoicePicker = _game.game_view.card_choice_picker
	var completion: Array[int] = []
	var observer: Callable = func(index: int) -> void: completion.append(index)
	picker.choice_made.connect(observer)
	session.add_cleanup(func() -> void:
		if picker.choice_made.is_connected(observer):
			picker.choice_made.disconnect(observer))
	# Release buttons before dismissing on shutdown, which can resume this waiter.
	session.add_cleanup(picker.skip)
	_game.game_view.set_session_action_buttons(session,
		{"text": "Skip", "callback": _skip_choice.bind(session)} if dismissible else null, null)
	picker.show_choices(items, dismissible)
	if completion.is_empty() and session.is_open:
		await picker.choice_made
	return completion[0] if not completion.is_empty() else -1

func _skip_choice(session: InteractionCoordinator.Session) -> void:
	if _game.interactions.owns(session):
		_game.game_view.card_choice_picker.skip()

func select_cards(request: SelectionRequest) -> Variant:
	return await _game.runtime.select_cards(request)

func present_combat_placement(session: InteractionCoordinator.Session, card: CardData, zone: GameZone.e, columns: Array[int]) -> int:
	_game.player_control.cancel_player_drag()
	var location: CombatZone = _game.game_view.combat_zones[GameZone.location_index_of(zone)]
	var grid: GridContainer3D = location.ally_side if GameZone.is_player_zone(zone) else location.opponent_side
	var selected: Array[int] = []
	var click: Callable = func(target: Node3D) -> void:
		if target is CombatSlotIndicator and target in combat_slot_indicators and _game.interactions.owns(session):
			selected.append(target.column)
			combat_placement_settled.emit()
	session.add_cleanup(func() -> void:
		for indicator: CombatSlotIndicator in combat_slot_indicators:
			indicator.collision_layer = 0
			indicator.hide()
			indicator.queue_free()
		combat_slot_indicators.clear()
		_game.game_view.refresh_overflow_grid(grid)
		combat_placement_settled.emit())
	_game.player_control.leftClick.connect(click)
	session.add_cleanup(func() -> void:
		if _game.player_control.leftClick.is_connected(click):
			_game.player_control.leftClick.disconnect(click))
	_game.game_view.set_session_action_buttons(session, null, null)
	for column: int in columns:
		var indicator := CombatSlotIndicator.new()
		indicator.setup(column, card.get_combat_size())
		grid.add_child(indicator)
		indicator.position = Vector3((column + (card.get_combat_size() - 1) / 2.0) * grid.spacing,
			0.16, (column / grid.grid_size_x) * grid.spacing)
		indicator.update_overflow()
		combat_slot_indicators.append(indicator)
	_game.game_view.refresh_overflow_grid(grid)
	if selected.is_empty() and session.is_open:
		await combat_placement_settled
	return selected[0] if not selected.is_empty() and session.is_open else -1

func present_selection(session: InteractionCoordinator.Session, request: SelectionRequest) -> Variant:
	if request.casting_card and request.preselected.is_empty():
		var card: Card = _game.game_view.get_card_view(request.casting_card)
		if card:
			if not session.parent or session.parent.kind != InteractionCoordinator.Kind.CAST or session.parent.source != request.casting_card:
				_game.game_view.register_selection_presentation_cleanup(session, card)
			session.add_cleanup(_game.game_view.clear_selection_clip_exemption.bind(weakref(card)))
			if not await _game.game_view.animate_card_selection_preparation(card):
				return null
			if not session.is_open:
				return null
	return await _game.selection_manager.start_selection_and_wait(_game, request, session)
