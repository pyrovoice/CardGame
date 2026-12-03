extends RefCounted
class_name PromptCoordinator

var _game_ref: WeakRef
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

func present_selection(session: InteractionCoordinator.Session, request: SelectionRequest) -> Variant:
	if request.casting_card and request.preselected.is_empty():
		var card: Card = _game.game_view.get_card_view(request.casting_card)
		if card:
			if not session.parent or session.parent.kind != InteractionCoordinator.Kind.CAST or session.parent.source != request.casting_card:
				_game.game_view.register_selection_presentation_cleanup(session, card)
			if not await _game.game_view.animate_card_selection_preparation(card):
				return null
			if not session.is_open:
				return null
	return await _game.selection_manager.start_selection_and_wait(_game, request, session)
