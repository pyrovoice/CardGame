extends MatchPresentation
class_name GameScenePresentation

enum TriggerPolicy { SHOW, AUTO_RESOLVE }
var trigger_policy: TriggerPolicy = TriggerPolicy.SHOW

var _game_ref: WeakRef
var _movement_batch_depth: int = 0
var _pending_movements: Dictionary[CardData, CardAnimator.Playback] = {}
var _movement_cancellations: Dictionary[CardData, InteractionCoordinator.CancellationScope] = {}
var _movement_batch_scrolled: bool = false
var _movement_batch_stagger: int = 0
var _flushing_movement_batch: bool = false
var _effect_scroll_stack: Array[bool] = []
var _effect_scrolled_before_flush: bool = false
var _unshown_triggers: Dictionary = {}
var _game: Game:
	get:
		return _game_ref.get_ref() as Game

func _init(game: Game) -> void:
	_game_ref = weakref(game)

func _cancel_interrupted_movements() -> void:
	for card: CardData in _movement_cancellations.keys():
		var scope: InteractionCoordinator.CancellationScope = _movement_cancellations.get(card)
		if not scope or not scope.is_cancelled():
			continue
		var view: Card = _game.game_view.get_card_view(card)
		if is_instance_valid(view):
			view.getAnimator().cancel_animation()

func choose_card(session: InteractionCoordinator.Session, items: Array[CardData], dismissible: bool) -> int:
	await _flush_movements()
	if not session.is_open:
		return -1
	return await _game.prompts.present_choice(session, items, dismissible)

func choose_x(session: InteractionCoordinator.Session, card: CardData, maximum: int) -> int:
	await _flush_movements()
	if not session.is_open:
		return -1
	return await _game.prompts.present_x_choice(session, card, maximum)

func select_cards(session: InteractionCoordinator.Session, request: SelectionRequest) -> Variant:
	await _flush_movements()
	if not session.is_open:
		return null
	return await _game.prompts.present_selection(session, request)

func choose_payment(session: InteractionCoordinator.Session, options: Array[String]) -> int:
	await _flush_movements()
	if not session.is_open:
		return -1
	return await _game.prompts.present_choice(session, [], true, options)

func choose_combat_column(session: InteractionCoordinator.Session, card: CardData, zone: GameZone.e, columns: Array[int]) -> int:
	await _flush_movements()
	if not session.is_open or columns.is_empty():
		return -1
	if not GameZone.is_player_zone(zone):
		return columns.front()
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
		_game.player_control.cancel_player_drag()
		_game.game_view.project_formation(index)
		var location: CombatLocationData = _game.game_data.get_combat_location(index)
		_game.game_view.combat_zones[index].update_resolve_fight_display(location.isCombatResolved.value)
		_game.game_view._refresh_end_turn_button()

func combatants_changed(index: int) -> void:
	_game.game_view.project_formation(index)
	_game.game_view.refresh_combat_strength_totals()

func destroy_card(card: CardData) -> void:
	var revision: int = card.zone_revision
	if not _effect_scroll_stack.is_empty():
		_maybe_scroll_to_movement(card)
	if card.zone_revision != revision:
		return
	if _pending_movements.has(card):
		await _pending_movements[card].wait()
	if card.zone_revision != revision:
		return
	_game.game_view.destroy_card_view(card)

func move_card(card: CardData, origin: GameZone.e, destination: GameZone.e, index: int) -> void:
	var cancellation: InteractionCoordinator.CancellationScope = _game.interactions.cancellation_scope()
	var graveyard_transfer: bool = origin in [GameZone.e.GRAVEYARD_PLAYER, GameZone.e.GRAVEYARD_OPPONENT] \
		and destination in [GameZone.e.GRAVEYARD_PLAYER, GameZone.e.GRAVEYARD_OPPONENT]
	# Only another move of this card is a prerequisite; other cards can play concurrently.
	while _pending_movements.has(card):
		var previous: CardAnimator.Playback = _pending_movements[card]
		await previous.wait()
		if _pending_movements.get(card) == previous:
			_pending_movements.erase(card)
			_movement_cancellations.erase(card)
	if cancellation.is_cancelled():
		return
	if not _game.interactions.changed.is_connected(_cancel_interrupted_movements):
		_game.interactions.changed.connect(_cancel_interrupted_movements)
	var completion := CardAnimator.Playback.new()
	_pending_movements[card] = completion
	_movement_cancellations[card] = cancellation
	if _movement_batch_depth > 0 and (graveyard_transfer or (GameZone.is_in_play(origin) \
			and (GameZone.is_in_play(destination) or destination in [
				GameZone.e.GRAVEYARD_PLAYER, GameZone.e.GRAVEYARD_OPPONENT]))):
		var delay: float = 0.0
		if graveyard_transfer and not _game.game_view.headless:
			delay = _movement_batch_stagger * 0.1
			_movement_batch_stagger += 1
		_play_batched_move(card, origin, destination, index, completion, cancellation, delay)
	else:
		await _animate_move(card, origin, destination, index, cancellation)
		completion.finish(CardAnimator.Playback.Status.COMPLETED)
		if _pending_movements.get(card) == completion:
			_pending_movements.erase(card)
			_movement_cancellations.erase(card)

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
		_movement_batch_stagger = 0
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
			_movement_cancellations.erase(card)

func _play_batched_move(card: CardData, origin: GameZone.e, destination: GameZone.e, index: int, completion: CardAnimator.Playback, cancellation: InteractionCoordinator.CancellationScope, delay: float) -> void:
	await _animate_move(card, origin, destination, index, cancellation, delay)
	completion.finish(CardAnimator.Playback.Status.COMPLETED)

func _animate_move(card: CardData, origin: GameZone.e, destination: GameZone.e, index: int, cancellation: InteractionCoordinator.CancellationScope, delay: float = 0.0) -> void:
	var movement_revision: int = card.zone_revision
	if destination in [GameZone.e.EXILE_PLAYER, GameZone.e.EXILE_OPPONENT]:
		_maybe_scroll_to_movement(card)
		_game.game_view.destroy_card_view(card)
		return
	if not _game.game_view.headless and origin in [GameZone.e.EXILE_PLAYER, GameZone.e.EXILE_OPPONENT] \
			and not is_instance_valid(_game.game_view.get_card_view(card)):
		# There is no exile anchor from which to start a flight.
		if not _game.game_view._is_container_zone(destination):
			_game.game_view.create_card_view(card, destination)
		_maybe_scroll_to_movement(card)
		return
	var public_graveyard: bool = origin in [GameZone.e.GRAVEYARD_PLAYER, GameZone.e.GRAVEYARD_OPPONENT] \
		or destination in [GameZone.e.GRAVEYARD_PLAYER, GameZone.e.GRAVEYARD_OPPONENT]
	if not _game.game_view.headless and (_game.game_view._is_visible_container_zone(origin) or public_graveyard) \
			and not _game.game_view.get_card_view(card):
		_game.game_view._get_or_create_card_for_zone_move(card, origin)
	var movement_view: Card = _game.game_view.get_card_view(card)
	if is_instance_valid(movement_view):
		if not await _game.game_view.finish_card_animations(movement_view):
			return
		if not is_instance_valid(_game) or not is_instance_valid(_game.game_view) \
				or not is_instance_valid(movement_view) or _game.game_view.get_card_view(card) != movement_view:
			return
	if cancellation.is_cancelled():
		_cancel_interrupted_movements.call_deferred()
	if card.zone_revision != movement_revision or card.current_zone != destination:
		var actual_index: int = GameZone.location_index_of(card.current_zone)
		if actual_index >= 0:
			_game.game_view.project_formation(actual_index)
		return
	if public_graveyard and is_instance_valid(movement_view):
		# Graveyards are public, but revealing this flight must not change the
		# card's stored face-down state or expose other hidden-zone cards.
		movement_view.set_movement_face_up(true)
	var emerge: bool = not _game.game_view.headless and _game.game_view._card_at_container_anchor(
		movement_view, origin)
	var scrolled: Array[bool] = [_maybe_scroll_to_movement(card)]
	var reveal_destination: Callable = func(data: CardData) -> void:
		if not scrolled[0]:
			scrolled[0] = _maybe_scroll_to_movement(data)
	_game.game_view.set_movement_reveal_callback(card, reveal_destination)
	var extra_duration: float = _game.game_view.container_movement_duration(origin, destination)
	if (origin == GameZone.e.DECK_PLAYER and destination == GameZone.e.HAND_PLAYER) or \
			(origin == GameZone.e.DECK_COMMANDER and destination == GameZone.e.HAND_COMMANDER):
		await _game.game_view.animate_deck_to_hand(card, destination)
	elif GameZone.is_battlefield_zone(destination):
		await _game.game_view.animate_card_to_battlefield(card, destination, extra_duration, emerge)
	elif destination in [GameZone.e.GRAVEYARD_PLAYER, GameZone.e.GRAVEYARD_OPPONENT]:
		await _game.game_view.animate_card_to_graveyard(card, destination, extra_duration, delay, emerge)
	else:
		await _game.game_view.move_card_to_zone(card, destination, 0.5 + extra_duration,
			Vector3.INF, true, false, delay, emerge)
	if public_graveyard and is_instance_valid(movement_view):
		movement_view.set_movement_face_up(false)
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
	var revision: int = card.zone_revision
	var scope: InteractionCoordinator.CancellationScope = _game.interactions.cancellation_scope()
	var view: Card = _game.game_view.get_card_view(card)
	if destination != GameZone.e.HAND_PLAYER and is_instance_valid(view):
		view.conceal_draw()
	while _pending_movements.has(card):
		var previous: CardAnimator.Playback = _pending_movements[card]
		await previous.wait()
		if not is_instance_valid(_game) or card.zone_revision != revision \
				or card.current_zone != destination:
			return
		if _pending_movements.get(card) == previous:
			_pending_movements.erase(card)
			_movement_cancellations.erase(card)
	await _game.game_view.prepare_drawn_card(card, origin, destination, scope)

func channel_card(card: CardData) -> void:
	_game.game_view.channel_card_view(card)

func prepare_cast(session: InteractionCoordinator.Session, data: CardData, origin: GameZone.e) -> bool:
	var revision: int = data.zone_revision
	await _flush_movements()
	if not session.is_open or data.zone_revision != revision or data.current_zone != origin:
		return false
	var card: Card = _game.game_view.get_card_view(data)
	if _game.game_view.headless:
		return true
	if not card and _game.game_view._is_container_zone(origin) \
			and origin not in [GameZone.e.EXILE_PLAYER, GameZone.e.EXILE_OPPONENT]:
		card = _game.game_view._get_or_create_card_for_zone_move(data, origin)
	if not card:
		# Exile is a legal effect origin with no scene anchor.
		if origin in [GameZone.e.EXILE_PLAYER, GameZone.e.EXILE_OPPONENT]:
			return true
		push_error("GameScenePresentation.prepare_cast: missing card view for '%s' from %s" \
			% [data.cardName, GameZone.get_as_string(origin)])
		return false
	session.add_cleanup(_game.game_view.cleanup_cast_presentation.bind(card, card.get_parent(), origin, card.position))
	var emerge: bool = _game.game_view._card_at_container_anchor(card, origin)
	if not await _game.game_view.animate_casting_preparation(card, data.is_facedown, emerge) \
			or not session.is_open or data.zone_revision != revision or data.current_zone != origin:
		return false
	if not data.playerControlled:
		await _game.get_tree().create_timer(0.5).timeout
	return session.is_open and data.zone_revision == revision and data.current_zone == origin

func should_present_triggers() -> bool:
	return not _game.game_view.headless and trigger_policy == TriggerPolicy.SHOW

func capture_combat_lingering_origin(source: CardData, location_index: int) -> Variant:
	if not should_present_triggers() or location_index < 0 \
			or location_index >= _game.game_view.combat_zones.size():
		return null
	return _game.game_view.get_lingering_presentation_origin(source, location_index)

func capture_trigger_presentation(source: CardData, text: Variant, origin: Variant) -> Dictionary:
	if not should_present_triggers() or not source:
		return {}
	if origin == null:
		origin = _game.game_view.get_trigger_presentation_origin(source)
	return {"source": CardPresentation.snapshot(source, text), "origin": origin}

func queue_trigger_presentation(identity: RefCounted, source: CardData,
		text: Variant = null, origin: Variant = null) -> void:
	if not should_present_triggers():
		_unshown_triggers[identity] = true
		return
	_game.prompts.queue_trigger_presentation(identity, source, text, origin)

func reorder_queued_trigger(identity: RefCounted) -> void:
	if not _unshown_triggers.has(identity):
		_game.prompts.reorder_queued_trigger(identity)

func discard_trigger_presentation(identity: RefCounted) -> void:
	if _unshown_triggers.erase(identity):
		return
	_game.prompts.discard_trigger_presentation(identity)

func clear_trigger_presentations() -> void:
	_unshown_triggers.clear()
	_game.prompts.clear_trigger_presentations()

func present_queued_trigger(session: InteractionCoordinator.Session, identity: RefCounted,
		_source: CardData, _text: Variant = null, _origin: Variant = null) -> bool:
	await _flush_movements()
	if not session.is_open:
		return false
	if _unshown_triggers.has(identity):
		return true
	if not should_present_triggers():
		_game.prompts.discard_trigger_presentation(identity)
		_unshown_triggers[identity] = true
		return true
	return await _game.prompts.present_queued_trigger(session, identity)

func finish_queued_trigger(identity: RefCounted, _source: CardData, effect_resolved: bool) -> void:
	if _unshown_triggers.erase(identity):
		return
	_game.prompts.finish_queued_trigger(identity, effect_resolved)

func present_trigger(session: InteractionCoordinator.Session, source: CardData, text: Variant = null,
		origin: Variant = null) -> bool:
	await _flush_movements()
	if not session.is_open:
		return false
	if not should_present_triggers():
		return true
	return await _game.prompts.present_trigger(session, source, text, origin)

func finish_trigger_presentation(source: CardData, effect_resolved: bool = true) -> void:
	_game.prompts.finish_trigger_presentation(source, effect_resolved)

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
	_present_location_damage(index, damage, by_player, null)

func combat_location_damage(index: int, damage: int, by_player: bool, source: CardData) -> void:
	_present_location_damage(index, damage, by_player, source)

func _present_location_damage(index: int, damage: int, by_player: bool, source: CardData) -> void:
	var view: CombatZone = _game.game_view.get_combat_zones()[index]
	queue_resolved_event({
		"event_type": EffectType.Type.DEAL_DAMAGE, "success": true, "source": source,
		"data": {"combat_damage": true, "presentation": {"position": view.global_position,
			"text": "-" + str(damage) + " Location Life", "color": Color.BLUE if by_player else Color.RED}}
	})

func reveal_card(card: CardData) -> void:
	var view: Card = _game.game_view.get_card_view(card)
	if is_instance_valid(view):
		view.setFlip(true)

func automates_ability_choices() -> bool:
	return _game.game_view.headless
