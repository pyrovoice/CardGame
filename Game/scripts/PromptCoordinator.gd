extends RefCounted
class_name PromptCoordinator

var _game_ref: WeakRef
signal combat_placement_settled
signal x_choice_settled(value: int)
var combat_slot_indicators: Array[CombatSlotIndicator] = []
## Manual presentations retain their source key; queued presentations use a
## distinct ticket/occurrence key and never replace another source occurrence.
var _trigger_cards: Dictionary = {}
var _pending_trigger_order: Array[RefCounted] = []
var _trigger_stack_order: Array[RefCounted] = []
var _pending_trigger_animations: Dictionary = {}
var _trigger_stack_targets: Dictionary = {}
var _direct_stack_triggers: Dictionary = {}
var _resolving_stack_triggers: Dictionary = {}
var _fading_trigger_cards: Array[Card] = []
var _queued_hidden_casts: Dictionary = {}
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

func present_choice(session: InteractionCoordinator.Session, items: Array[CardData], dismissible: bool,
		labels: Array[String] = []) -> int:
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
		{"text": "Cancel" if not labels.is_empty() else "Skip",
			"callback": _skip_choice.bind(session)} if dismissible else null, null)
	picker.show_choices(items, dismissible, labels)
	if completion.is_empty() and session.is_open:
		await picker.choice_made
	return completion[0] if not completion.is_empty() else -1

func _skip_choice(session: InteractionCoordinator.Session) -> void:
	if _game.interactions.owns(session):
		_game.game_view.card_choice_picker.skip()

func present_x_choice(session: InteractionCoordinator.Session, card: CardData, maximum: int) -> int:
	var minimum: int = card.min_x
	if maximum < minimum:
		return -1
	var view: GameView = _game.game_view
	var current: Array[int] = [minimum]
	var original_position: Vector2 = view.main_action_button.position
	view.main_action_button.position.x = 1032.0
	var confirm: Callable = func() -> void:
		if _game.interactions.owns(session):
			x_choice_settled.emit(current[0])
	var cancel_choice: Callable = func() -> void:
		if _game.interactions.owns(session):
			x_choice_settled.emit(-1)
	var connections: Array[Callable] = []
	var deltas: Array[int] = [-5, -1, 1, 5]
	for index: int in range(view.x_adjust_buttons.size()):
		var button: Button = view.x_adjust_buttons[index]
		var delta: int = deltas[index]
		var adjust: Callable = func() -> void:
			if _game.interactions.owns(session):
				current[0] = clampi(current[0] + delta, minimum, maximum)
				view.set_session_action_buttons(session,
					{"text": str(current[0]), "callback": confirm},
					{"text": "Cancel", "callback": cancel_choice})
		connections.append(adjust)
		button.pressed.connect(adjust)
		button.show()
	view.set_session_action_buttons(session,
		{"text": str(current[0]), "callback": confirm},
		{"text": "Cancel", "callback": cancel_choice})
	session.add_cleanup(func() -> void:
		for index: int in range(view.x_adjust_buttons.size()):
			var button: Button = view.x_adjust_buttons[index]
			button.pressed.disconnect(connections[index])
			button.hide()
		view.main_action_button.position = original_position
		x_choice_settled.emit(-1))
	return await x_choice_settled

func select_cards(request: SelectionRequest) -> Variant:
	return await _game.runtime.select_cards(request)

func queue_trigger_presentation(identity: RefCounted, source: CardData,
		text: Variant = null, origin: Variant = null) -> void:
	if _trigger_cards.has(identity):
		push_error("PromptCoordinator: duplicate queued trigger presentation")
		return
	if origin == null:
		origin = _game.game_view.get_trigger_presentation_origin(source)
	var card: Card = CardPresentation.create_view(_game, source, text)
	if origin is Vector3:
		card.global_position = origin
	else:
		card.position = GameView.QUEUE_STACK_POSITION
		_direct_stack_triggers[identity] = true
	_trigger_cards[identity] = card
	_pending_trigger_order.append(identity)
	_trigger_stack_order.append(identity)
	_layout_trigger_stack()

func reorder_queued_trigger(identity: RefCounted) -> void:
	if not _pending_trigger_order.has(identity):
		push_error("PromptCoordinator: cannot reorder missing queued trigger")
		return
	if _pending_trigger_order.back() == identity:
		return
	_pending_trigger_order.erase(identity)
	_pending_trigger_order.append(identity)
	_trigger_stack_order.erase(identity)
	_trigger_stack_order.append(identity)
	_layout_trigger_stack()

func _layout_trigger_stack() -> void:
	for index: int in range(_trigger_stack_order.size()):
		var identity: RefCounted = _trigger_stack_order[index]
		var card: Card = _trigger_cards.get(identity) as Card
		if not is_instance_valid(card):
			push_error("PromptCoordinator: missing pending trigger card")
			continue
		if _resolving_stack_triggers.has(identity):
			continue
		var target: Vector3 = _queue_stack_position(index)
		if _direct_stack_triggers.has(identity):
			card.position = target
			_pending_trigger_animations.erase(identity)
		elif not _trigger_stack_targets.has(identity):
			_pending_trigger_animations[identity] = card.getAnimator().present_cast_position(target)
		elif _trigger_stack_targets[identity] != target:
			var animation: CardAnimator.Playback = _pending_trigger_animations.get(identity)
			if animation and animation.status == CardAnimator.Playback.Status.RUNNING \
					and not animation.timeline_finished:
				_pending_trigger_animations[identity] = card.getAnimator().present_cast_position(target)
			else:
				card.position = target
		_trigger_stack_targets[identity] = target

func _queue_stack_position(index: int) -> Vector3:
	return GameView.QUEUE_STACK_POSITION + Vector3(-0.08 * index, 0.01 * index, -0.025 * index)

func discard_trigger_presentation(identity: RefCounted) -> void:
	var card: Card = _trigger_cards.get(identity) as Card
	_trigger_cards.erase(identity)
	_pending_trigger_order.erase(identity)
	_trigger_stack_order.erase(identity)
	_pending_trigger_animations.erase(identity)
	_trigger_stack_targets.erase(identity)
	_direct_stack_triggers.erase(identity)
	_resolving_stack_triggers.erase(identity)
	_fading_trigger_cards.erase(card)
	_restore_queued_casts(identity)
	CardPresentation.release_view(card)
	_layout_trigger_stack()

func clear_trigger_presentations() -> void:
	var cards: Array = _trigger_cards.values()
	for identity: RefCounted in _queued_hidden_casts.keys():
		_restore_queued_casts(identity)
	_trigger_cards.clear()
	_pending_trigger_order.clear()
	_trigger_stack_order.clear()
	_pending_trigger_animations.clear()
	_trigger_stack_targets.clear()
	_direct_stack_triggers.clear()
	_resolving_stack_triggers.clear()
	_fading_trigger_cards.clear()
	for card: Card in cards:
		CardPresentation.release_view(card)

func present_queued_trigger(session: InteractionCoordinator.Session, identity: RefCounted) -> bool:
	if not _pending_trigger_order.has(identity) or not is_instance_valid(_trigger_cards.get(identity)):
		push_error("PromptCoordinator: queued trigger presentation is missing")
		return false
	session.add_cleanup(func() -> void:
		if session.cancelled:
			discard_trigger_presentation(identity))
	_hide_queued_casts(session, identity)
	_game.game_view.set_session_action_buttons(session, null, null)
	# All triggers in this window must reach the visible stack before resolving.
	while session.is_open and not _pending_trigger_animations.is_empty():
		var animations: Dictionary = _pending_trigger_animations.duplicate()
		for key: RefCounted in animations:
			var pending_animation: CardAnimator.Playback = animations[key]
			var pending_completed: bool = await pending_animation.wait()
			if not session.is_open:
				return false
			if _pending_trigger_animations.get(key) != pending_animation:
				continue
			_pending_trigger_animations.erase(key)
			if not pending_completed:
				push_error("PromptCoordinator: queued trigger animation was interrupted")
				return false
	if not session.is_open or not _pending_trigger_order.has(identity):
		return false
	var card: Card = _trigger_cards.get(identity) as Card
	if not is_instance_valid(card):
		push_error("PromptCoordinator: resolving trigger card is missing")
		return false
	var stack_index: int = _trigger_stack_order.find(identity)
	if stack_index < 0:
		push_error("PromptCoordinator: resolving trigger is missing its stack slot")
		return false
	_pending_trigger_order.erase(identity)
	_resolving_stack_triggers[identity] = true
	var animation: CardAnimator.Playback = card.getAnimator().hold_presentation()
	return await animation.wait() and session.is_open

func finish_queued_trigger(identity: RefCounted, effect_resolved: bool) -> void:
	var card: Card = _trigger_cards.get(identity) as Card
	if not is_instance_valid(card):
		push_error("PromptCoordinator: finishing unknown queued trigger")
		return
	_pending_trigger_order.erase(identity)
	_restore_queued_casts(identity)
	if not effect_resolved:
		_trigger_cards.erase(identity)
		_trigger_stack_order.erase(identity)
		_trigger_stack_targets.erase(identity)
		_direct_stack_triggers.erase(identity)
		_resolving_stack_triggers.erase(identity)
		_layout_trigger_stack()
		CardPresentation.release_view(card)
		return
	_fading_trigger_cards.append(card)
	var fade: Tween = card.getAnimator().fade_out(0.5)
	fade.finished.connect(func() -> void:
		_fading_trigger_cards.erase(card)
		_trigger_cards.erase(identity)
		_trigger_stack_order.erase(identity)
		_trigger_stack_targets.erase(identity)
		_direct_stack_triggers.erase(identity)
		_resolving_stack_triggers.erase(identity)
		_layout_trigger_stack()
		CardPresentation.release_view(card), CONNECT_ONE_SHOT)

func _hide_queued_casts(session: InteractionCoordinator.Session, identity: RefCounted) -> void:
	var hidden: Array[WeakRef] = []
	var parent_session: InteractionCoordinator.Session = session.parent
	while parent_session:
		if parent_session.kind == InteractionCoordinator.Kind.CAST:
			var casting: Card = _game.game_view.get_card_view(parent_session.source)
			if is_instance_valid(casting) and casting.visible and casting.get_parent() == _game:
				casting.hide()
				hidden.append(weakref(casting))
		parent_session = parent_session.parent
	_queued_hidden_casts[identity] = hidden

func _restore_queued_casts(identity: RefCounted) -> void:
	var hidden: Array = _queued_hidden_casts.get(identity, [])
	_queued_hidden_casts.erase(identity)
	for reference: WeakRef in hidden:
		var card: Card = reference.get_ref() as Card
		if is_instance_valid(card):
			card.show()

func _hide_enclosing_cast(session: InteractionCoordinator.Session) -> void:
	var parent_session: InteractionCoordinator.Session = session.parent
	while parent_session:
		if parent_session.kind == InteractionCoordinator.Kind.CAST:
			var casting: Card = _game.game_view.get_card_view(parent_session.source)
			if is_instance_valid(casting) and casting.visible and casting.get_parent() == _game:
				casting.hide()
				session.add_cleanup(func() -> void:
					if is_instance_valid(casting):
						casting.show())
		parent_session = parent_session.parent

func present_trigger(session: InteractionCoordinator.Session, source: CardData, text: Variant = null,
		origin: Variant = null) -> bool:
	# Capture before hiding an enclosing cast, which may itself be the source.
	if origin == null:
		origin = _game.game_view.get_trigger_presentation_origin(source)
	_hide_enclosing_cast(session)
	var card: Card = CardPresentation.create_view(_game, source, text)
	var retained: Array[bool] = [false]
	session.add_cleanup(func() -> void:
		if not retained[0]:
			CardPresentation.release_view(card))
	_game.game_view.set_session_action_buttons(session, null, null)
	if origin is Vector3:
		card.global_position = origin
		var animation: CardAnimator.Playback = card.getAnimator().present_cast_position(
			GameView.QUEUE_STACK_POSITION)
		if not await animation.wait() or not session.is_open:
			return false
	else:
		card.position = GameView.QUEUE_STACK_POSITION
	if not session.is_open:
		return false
	var previous: Card = _trigger_cards.get(source) as Card
	if is_instance_valid(previous):
		CardPresentation.release_view(previous)
	_trigger_cards[source] = card
	retained[0] = true
	return true

func finish_trigger_presentation(source: CardData, effect_resolved: bool = true) -> void:
	var card: Card = _trigger_cards.get(source) as Card
	_trigger_cards.erase(source)
	if not is_instance_valid(card):
		return
	if not effect_resolved:
		CardPresentation.release_view(card)
		return
	var fade: Tween = card.getAnimator().fade_out(0.5)
	fade.finished.connect(CardPresentation.release_view.bind(card), CONNECT_ONE_SHOT)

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
