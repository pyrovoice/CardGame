extends MatchPresentation
class_name GameScenePresentation

var _game_ref: WeakRef
var _movement_batch_depth: int = 0
var _pending_movements: Dictionary[CardData, CardAnimator.Playback] = {}
var _movement_batch_scrolled: bool = false
var _flushing_movement_batch: bool = false
var _effect_scroll_stack: Array[bool] = []
var _effect_scrolled_before_flush: bool = false
var _game: Game:
	get:
		return _game_ref.get_ref() as Game

func _init(game: Game) -> void:
	_game_ref = weakref(game)

func choose_card(session: InteractionCoordinator.Session, items: Array[CardData], dismissible: bool) -> int:
	await _flush_movements()
	if not session.is_open:
		return -1
	return await _game.prompts.present_choice(session, items, dismissible)

func select_cards(session: InteractionCoordinator.Session, request: SelectionRequest) -> Variant:
	await _flush_movements()
	if not session.is_open:
		return null
	return await _game.prompts.present_selection(session, request)

func choose_combat_column(session: InteractionCoordinator.Session, card: CardData, zone: GameZone.e, columns: Array[int]) -> int:
	await _flush_movements()
	if not session.is_open:
		return -1
	if _game.game_view.headless:
		return columns.back()
	return await _game.prompts.present_combat_placement(session, card, zone, columns)

func queue_resolved_event(record: Dictionary) -> void:
	var record_data: Dictionary = record.get("data", {}).duplicate()
	var visual: Dictionary = record_data.get("presentation", {}).duplicate()
	if visual.has("card"):
		var card: CardData = visual["card"]
		var view: Card = _game.game_view.get_card_view(card)
		if is_instance_valid(view):
			visual["position"] = view.global_position
			record_data["presentation"] = visual
		else:
			record_data.erase("presentation")
		record = record.duplicate()
		record["data"] = record_data
	_game.game_view.queue_resolved_event(record)

func flush_resolved_events() -> void:
	var allow_auto_scroll: bool = not _effect_scrolled_before_flush \
		and (_effect_scroll_stack.is_empty() or not _effect_scroll_stack.back())
	_effect_scrolled_before_flush = false
	var scrolled: bool = await _game.game_view.flush_resolved_events(allow_auto_scroll)
	if scrolled and not _effect_scroll_stack.is_empty():
		_effect_scroll_stack[_effect_scroll_stack.size() - 1] = true

func defer_combat_damage(target: CardData, amount: int) -> void:
	_game.game_view.defer_combat_damage(target, amount)

func create_card(card: CardData, zone: GameZone.e) -> void:
	_game.game_view.create_card_view(card, zone)
	if not _effect_scroll_stack.is_empty():
		_maybe_scroll_to_movement(card)

func combat_location_started(index: int) -> void:
	if not _game.game_view.headless:
		var location: CombatLocationData = _game.game_data.get_combat_location(index)
		_game.game_view.combat_zones[index].update_resolve_fight_display(location.isCombatResolved.value)
		_game.game_view._refresh_end_turn_button()

func destroy_card(card: CardData) -> void:
	if not _effect_scroll_stack.is_empty():
		_maybe_scroll_to_movement(card)
	if _pending_movements.has(card):
		await _pending_movements[card].wait()
	_game.game_view.destroy_card_view(card)

func move_card(card: CardData, origin: GameZone.e, destination: GameZone.e, index: int) -> void:
	var cancellation: InteractionCoordinator.CancellationScope = _game.interactions.cancellation_scope()
	if _movement_batch_depth > 0 and GameZone.is_in_play(origin) \
			and (GameZone.is_in_play(destination) or destination in [
				GameZone.e.GRAVEYARD_PLAYER, GameZone.e.GRAVEYARD_OPPONENT]):
		# A second move of the same card must not replace its unfinished first move.
		if _pending_movements.has(card):
			await _pending_movements[card].wait()
		if cancellation.is_cancelled():
			return
		var completion := CardAnimator.Playback.new()
		_pending_movements[card] = completion
		_play_batched_move(card, origin, destination, index, completion)
	else:
		await _flush_movements()
		if not cancellation.is_cancelled():
			await _animate_move(card, origin, destination, index)

func begin_effect_presentation() -> void:
	_effect_scroll_stack.append(false)

func end_effect_presentation(completed: bool = true) -> void:
	if not _effect_scroll_stack.is_empty():
		var scrolled: bool = _effect_scroll_stack.pop_back()
		if scrolled and completed:
			if _effect_scroll_stack.is_empty():
				_effect_scrolled_before_flush = true
			else:
				_effect_scroll_stack[_effect_scroll_stack.size() - 1] = true

func begin_movement_batch() -> void:
	if _movement_batch_depth == 0:
		_movement_batch_scrolled = false
	_movement_batch_depth += 1

func finish_movement_batch() -> void:
	if _movement_batch_depth == 0:
		push_error("Movement batch finished without a matching begin")
		return
	_movement_batch_depth -= 1
	if _movement_batch_depth > 0:
		return
	_flushing_movement_batch = true
	await _flush_movements()
	_flushing_movement_batch = false

func _flush_movements() -> void:
	var pending: Dictionary[CardData, CardAnimator.Playback] = _pending_movements.duplicate()
	for card: CardData in pending:
		await pending[card].wait()
		if _pending_movements.get(card) == pending[card]:
			_pending_movements.erase(card)

func _play_batched_move(card: CardData, origin: GameZone.e, destination: GameZone.e, index: int, completion: CardAnimator.Playback) -> void:
	await _animate_move(card, origin, destination, index)
	completion.finish(CardAnimator.Playback.Status.COMPLETED)

func _animate_move(card: CardData, origin: GameZone.e, destination: GameZone.e, index: int) -> void:
	if destination in [GameZone.e.EXILE_PLAYER, GameZone.e.EXILE_OPPONENT]:
		_maybe_scroll_to_movement(card)
		_game.game_view.destroy_card_view(card)
		return
	if not _game.game_view.headless and origin in GameView.LIEUTENANT_HAND_ZONES:
		_game.game_view._get_or_create_card_for_zone_move(card, origin)
	var scrolled: Array[bool] = [_maybe_scroll_to_movement(card)]
	var reveal_destination: Callable = func(data: CardData) -> void:
		if not scrolled[0]:
			scrolled[0] = _maybe_scroll_to_movement(data)
	_game.game_view.set_movement_reveal_callback(card, reveal_destination)
	if (origin == GameZone.e.DECK_PLAYER and destination == GameZone.e.HAND_PLAYER) or \
			(origin == GameZone.e.DECK_COMMANDER and destination == GameZone.e.HAND_COMMANDER):
		await _game.game_view.animate_deck_to_hand(card, destination)
	elif GameZone.is_combat_zone(destination):
		await _game.game_view.animate_card_to_combat(card, destination, index)
	elif GameZone.is_battlefield_zone(destination):
		await _game.game_view.animate_card_to_battlefield(card, destination)
	elif destination in [GameZone.e.GRAVEYARD_PLAYER, GameZone.e.GRAVEYARD_OPPONENT]:
		await _game.game_view.animate_card_to_graveyard(card, destination)
	else:
		await _game.game_view.move_card_to_zone(card, destination)
	_game.game_view.clear_movement_reveal_callback(card, reveal_destination)
	if not scrolled[0]:
		_maybe_scroll_to_movement(card)

func _maybe_scroll_to_movement(card: CardData) -> bool:
	if _game.game_view.headless or (is_instance_valid(_game.selection_manager) and _game.selection_manager.is_selecting()):
		return false
	if ((_movement_batch_depth > 0 or _flushing_movement_batch) and _movement_batch_scrolled) \
			or (not _effect_scroll_stack.is_empty() and _effect_scroll_stack.back()):
		return false
	if not _game.game_view.reveal_effect_card(card):
		return false
	if _movement_batch_depth > 0 or _flushing_movement_batch:
		_movement_batch_scrolled = true
	if not _effect_scroll_stack.is_empty():
		_effect_scroll_stack[_effect_scroll_stack.size() - 1] = true
	return true

func prepare_drawn_card(card: CardData, origin: GameZone.e, destination: GameZone.e) -> void:
	_game.game_view.prepare_drawn_card(card, origin, destination)

func channel_card(card: CardData) -> void:
	_game.game_view.channel_card_view(card)

func prepare_cast(session: InteractionCoordinator.Session, data: CardData, origin: GameZone.e) -> bool:
	var card: Card = _game.game_view.get_card_view(data)
	if _game.game_view.headless:
		return true
	if not card and origin in GameView.LIEUTENANT_HAND_ZONES:
		card = _game.game_view._get_or_create_card_for_zone_move(data, origin)
	if not card:
		push_error("Casting presentation requires a card view")
		return false
	var hand: Node = _game.game_view.get_zone_container(origin)
	session.add_cleanup(_game.game_view.cleanup_cast_presentation.bind(card, hand, origin))
	if not await _game.game_view.animate_casting_preparation(card, data.is_facedown) or not session.is_open:
		return false
	if not data.playerControlled:
		await _game.get_tree().create_timer(0.5).timeout
	return session.is_open

func refresh_highlights() -> void:
	_game._refresh_interaction_highlights()

func refresh_combat_strength_totals() -> void:
	if is_instance_valid(_game) and is_instance_valid(_game.game_view):
		_game.game_view.refresh_combat_strength_totals()

func begin_combat() -> void:
	_game.game_view.begin_combat()

func finish_combat() -> void:
	await _game.game_view.on_combat_finished()

func record_combat_hit(attacker: CardData, target: CardData) -> void:
	_game.game_view.record_combat_hit(attacker, target)

func exchange_positions(first: CardData, second: CardData, _first_index: int, _second_index: int) -> void:
	var first_view: Card = _game.game_view.get_card_view(first)
	var second_view: Card = _game.game_view.get_card_view(second)
	if is_instance_valid(first_view) and is_instance_valid(second_view):
		var parent: Node = first_view.get_parent()
		var grid: GridContainer3D = GridContainer3D.grid_for_card(first_view)
		if grid and second_view.get_parent() == parent:
			# Use the actual view indices, not model indices (views may be in flight).
			var first_index: int = first_view.get_index()
			var second_index: int = second_view.get_index()
			parent.move_child(first_view, second_index)
			parent.move_child(second_view, first_index)
			_game.game_view.refresh_overflow_grid(grid)

func location_damage(index: int, damage: int, by_player: bool) -> void:
	var view: CombatZone = _game.game_view.get_combat_zones()[index]
	queue_resolved_event({
		"event_type": EffectType.Type.DEAL_DAMAGE, "success": true,
		"data": {"combat_damage": true, "presentation": {"position": view.global_position,
			"text": "-" + str(damage) + " Location Life", "color": Color.BLUE if by_player else Color.RED}}
	})

func reveal_card(card: CardData) -> void:
	var view: Card = _game.game_view.get_card_view(card)
	if is_instance_valid(view):
		view.setFlip(true)

func automates_ability_choices() -> bool:
	return _game.game_view.headless
