extends BaseTestManager
class_name ViewTestManager

# No @onready - UI references will be set by TestGameRunner

class SceneTransitionProbe extends RefCounted:
	var next_error: Error = ERR_CANT_OPEN
	var destinations: Array[String] = []
	var observed_runs: Array[AdventureRunState] = []

	func change_scene(destination: String) -> Error:
		destinations.append(destination)
		observed_runs.append(AdventureRunAL.state)
		return next_error

class LingeringOriginProbe extends GameScenePresentation:
	var origins: Array = []

	func capture_combat_lingering_origin(source: CardData, location_index: int) -> Variant:
		var origin: Variant = super.capture_combat_lingering_origin(source, location_index)
		origins.append(origin)
		return origin

class FormationSelectionProbe extends CombatController:
	var requests: int = 0

	func get_declaration_snapshot(index: int) -> Dictionary:
		requests += 1
		return super.get_declaration_snapshot(index)

class CastingPresentationProbe extends GameScenePresentation:
	var preparations: Array[CardData] = []
	var origins: Array[GameZone.e] = []
	var moves: Array[Array] = []
	var records: Array[Dictionary] = []

	func prepare_cast(session: InteractionCoordinator.Session, data: CardData, origin: GameZone.e) -> bool:
		preparations.append(data)
		origins.append(origin)
		return await super.prepare_cast(session, data, origin)

	func move_card(card: CardData, origin: GameZone.e, destination: GameZone.e, index: int) -> void:
		moves.append([card, origin, destination])
		await super.move_card(card, origin, destination, index)

	func queue_resolved_event(record: Dictionary) -> void:
		records.append(record)
		super.queue_resolved_event(record)

func _casting_presentation_probe() -> CastingPresentationProbe:
	var probe := CastingPresentationProbe.new(game)
	# Replacing the scene port must retain the harness's explicit policy.
	probe.trigger_policy = (game.runtime.presentation as GameScenePresentation).trigger_policy
	game.runtime.presentation = probe
	return probe

func _run_payment_choice(completed: Array) -> void:
	completed.append(await game.runtime.choose_payment(
		["Pay 1 gold", "Sacrifice this card", "Pay 2 gold", "Sacrifice 2 creatures"], null))

func test_payment_choice_buttons_cancel_and_shutdown_release_modal() -> bool:
	for scenario: String in ["choose", "cancel", "shutdown"]:
		var completed: Array = []
		_run_payment_choice(completed)
		await game.get_tree().process_frame
		var picker: CardChoicePicker = game.game_view.card_choice_picker
		if not assert_test_true(picker.visible and completed.is_empty()
				and game.interactions.is_busy(), "Payment choice must remain visible and own input until settled"):
			return false
		var first: Button = picker._text_options.get_child(0) as Button
		var second: Button = picker._text_options.get_child(1) as Button
		if not assert_test_true(first.text == "Pay 1 gold" and second.text == "Sacrifice this card"
				and picker._text_options.get_child_count() == 4
				and game.game_view.main_action_button.text == "Cancel",
				"The existing picker must support text options beyond its three-card layout and offer cancellation"):
			return false
		match scenario:
			"choose":
				second.pressed.emit()
			"cancel":
				game.game_view.main_action_button.pressed.emit()
			"shutdown":
				game.runtime.shutdown()
		await game.get_tree().process_frame
		var expected: Array = [1] if scenario == "choose" else ([-1] if scenario == "cancel" else [null])
		if not assert_test_true(completed == expected and not game.interactions.is_busy()
				and not picker.visible, "Settling or cancelling payment must release its picker and waiter"):
			return false
	return true

func _trigger_presentation_fixture(name: String, description: String, split: bool) -> CardData:
	var execute: String = "A & B" if split else "C"
	var description_field: String = " | TriggerDescription$ " + description if not description.is_empty() else ""
	return CardLoaderAL.parse_card_data(
		"Name:" + name + "\nTypes:Creature\nPower:1\nToughness:10\n" +
		"T:Mode$ DamageTaken | ValidCard$ Card.Self | ExhaustsOnUse$ False | Execute$ " + execute + description_field + "\n" +
		"SVar:A$ AddGold | Amount$ 1\nSVar:B$ AddGold | Amount$ 10\nSVar:C$ AddGold | Amount$ 100\n" +
		"CardText:Full text of " + name + ".\nSecond line.")

func _trigger_display(previous: Card = null) -> Card:
	for index: int in range(game.get_child_count() - 1, -1, -1):
		var child: Node = game.get_child(index)
		if child is Card and child != previous and child.has_meta("presentation_only") \
				and not child.is_queued_for_deletion():
			return child as Card
	return null

func _wait_for_trigger_display(previous: Card = null) -> Card:
	for attempt: int in range(300):
		# Resolving occurrences leave the pending order but keep their stack slot
		# until their presentation fades.
		var order: Array[RefCounted] = game.prompts._pending_trigger_order
		var resolving: bool = false
		for identity: RefCounted in game.prompts._trigger_cards:
			var active: Card = game.prompts._trigger_cards[identity]
			if identity not in order and active not in game.prompts._fading_trigger_cards:
				resolving = true
				if active != previous:
					return active
		if not resolving and not order.is_empty():
			var top: Card = game.prompts._trigger_cards.get(order.back()) as Card
			if is_instance_valid(top) and top != previous:
				return top
		await game.get_tree().create_timer(0.01).timeout
	return null

func _wait_for_trigger_release() -> bool:
	for attempt: int in range(200):
		if _trigger_display() == null:
			return true
		await game.get_tree().create_timer(0.01).timeout
	return _trigger_display() == null

func _start_trigger_drain(completed: Array[bool]) -> void:
	await game.resolve_queue()
	completed.append(true)

func test_turn_start_window_shows_phase_and_draw_triggers_together() -> bool:
	var port: GameScenePresentation = game.runtime.presentation as GameScenePresentation
	port.trigger_policy = GameScenePresentation.TriggerPolicy.SHOW
	var template: CardData = CardLoaderAL.parse_card_data(
		"Name:Turn window witness\nTypes:Creature\nPower:1\nToughness:10")
	var source: CardData = game.runtime.createCardData(template, GameZone.e.LOCATION_1_PLAYER_CAMP, true)
	var beginning := TriggeredAbility.new(source, TriggeredAbility.GameEventType.BEGINNING_OF_TURN, EffectType.Type.ADD_GOLD)
	beginning.effect_parameters = {"Amount": 1}
	var drawn := TriggeredAbility.new(source, TriggeredAbility.GameEventType.CARD_DRAWN, EffectType.Type.ADD_GOLD)
	drawn.effect_parameters = {"Amount": 10}
	for ability: TriggeredAbility in [beginning, drawn]:
		source.triggered_abilities.append(ability)
		ability.register_to_game(game)
	clear_test_zone(GameZone.e.DECK_PLAYER)
	game.runtime.createCardData(template, GameZone.e.DECK_PLAYER, true)
	for location: CombatLocationData in game.game_data.combatLocationDatas:
		location.isCombatResolved.value = true
	var gold_at_beginning: Array[int] = []
	game.beginning_of_turn.connect(func(_card: CardData) -> void:
		gold_at_beginning.append(game.game_data.player_gold.value))
	var snapshots: Array = []
	game.trigger_queue.resolvable_added.connect(func(entry: ResolvableQueue.QueuedResolvable) -> void:
		if entry.ability != drawn:
			return
		var phase_entry: ResolvableQueue.QueuedResolvable
		for candidate: ResolvableQueue.QueuedResolvable in game.trigger_queue.get_all_resolvables():
			if candidate.ability == beginning:
				phase_entry = candidate
		var phase_view: Card = game.prompts._trigger_cards.get(
			phase_entry.presentation_identity if phase_entry else null) as Card
		var draw_view: Card = game.prompts._trigger_cards.get(entry.presentation_identity) as Card
		snapshots.append([
			is_instance_valid(phase_view) and phase_view.visible,
			is_instance_valid(draw_view) and draw_view.visible,
			phase_view != draw_view,
			game.game_data.player_gold.value,
		]))
	await game.onTurnStart()
	if not assert_test_equal(gold_at_beginning.size(), 1, "The turn must reach its beginning phase once"):
		return false
	if not assert_test_equal(snapshots, [[true, true, true, gold_at_beginning[0]]],
			"Both distinct visible triggers must coexist before either effect resolves"):
		return false
	return assert_test_true(await _wait_for_trigger_release(),
		"The completed turn must release its trigger presentations")

func test_trigger_presentation_animates_from_source() -> bool:
	var port: GameScenePresentation = game.runtime.presentation as GameScenePresentation
	port.trigger_policy = GameScenePresentation.TriggerPolicy.SHOW
	var source: CardData = game.runtime.createCardData(
		_trigger_presentation_fixture("Animated source", "Gain gold", false),
		GameZone.e.LOCATION_1_PLAYER_CAMP, true)
	var source_view: Card = game.game_view.get_card_view(source)
	if not assert_test_not_null(source_view, "The trigger source must have a visible card"):
		return false
	var source_position: Vector3 = source_view.global_position
	var before: int = game.game_data.player_gold.value
	game.runtime.event_batch_depth += 1
	await game.runtime.emit_game_event(TriggeredAbility.GameEventType.DAMAGE_DEALT, source, {"actual_amount": 1})
	game.runtime.event_batch_depth -= 1
	var completed: Array[bool] = []
	_start_trigger_drain(completed)
	var display: Card = _trigger_display()
	if not assert_test_not_null(display, "A separate trigger card must be created"):
		return false
	if not assert_test_true(display.global_position.is_equal_approx(source_position),
			"The trigger card must start at its source, without moving the source"):
		return false
	var animation: CardAnimator.Playback = display.getAnimator().current_animation
	if not assert_test_not_null(animation, "The trigger card must animate toward the queue stack"):
		return false
	var resolving: Array[CardAnimator.Playback] = []
	display.getAnimator().gameplay_started.connect(func(playback: CardAnimator.Playback) -> void:
		playback.tween.set_speed_scale(1.0)
		playback.tween.pause()
		resolving.append(playback))
	animation.tween.set_speed_scale(1.0)
	animation.tween.pause()
	animation.tween.custom_step(0.05)
	if not assert_test_true(display.global_position.distance_to(source_position) > 0.001
			and display.position.distance_to(GameView.QUEUE_STACK_POSITION) > 0.001
			and source_view.global_position.is_equal_approx(source_position),
			"The trigger card must travel independently between source and the queue stack"):
		return false
	animation.tween.custom_step(0.6)
	for attempt: int in range(120):
		if not resolving.is_empty():
			break
		await game.get_tree().process_frame
	if not assert_test_equal(resolving.size(), 1, "The trigger must pause once at its queue position"):
		return false
	if not assert_test_true(display.position.is_equal_approx(GameView.QUEUE_STACK_POSITION),
			"A single trigger must reach its resolving position in its initial movement"):
		return false
	resolving[0].tween.custom_step(0.3)
	if not assert_test_true(display.position.is_equal_approx(GameView.QUEUE_STACK_POSITION)
			and completed.is_empty() and game.game_data.player_gold.value == before,
			"The trigger must remain stationary and unresolved during its presentation"):
		return false
	resolving[0].tween.custom_step(0.31)
	for attempt: int in range(300):
		if not completed.is_empty():
			break
		await game.get_tree().create_timer(0.01).timeout
	if not assert_test_equal([completed, game.game_data.player_gold.value], [[true], before + 100],
			"The trigger must resolve automatically after its presentation"):
		return false
	if not assert_test_true(completed == [true] and is_instance_valid(display)
			and not display.is_queued_for_deletion(),
			"Effect resolution must continue without waiting for the trigger card's fade"):
		return false
	return await _wait_for_trigger_release()

func test_stack_relayout_does_not_reanimate_arrived_triggers() -> bool:
	var source: CardData = _trigger_presentation_fixture("Stack layout source", "Pending", false)
	var origin: Vector3 = game.to_global(Vector3(-2, 1, 0))
	var first_id := RefCounted.new()
	var second_id := RefCounted.new()
	var third_id := RefCounted.new()
	game.prompts.queue_trigger_presentation(first_id, source, null, origin)
	var first: Card = game.prompts._trigger_cards[first_id]
	var first_arrival: CardAnimator.Playback = first.getAnimator().current_animation
	first_arrival.tween.set_speed_scale(1.0)
	first_arrival.tween.pause()
	game.prompts.queue_trigger_presentation(second_id, source, null, origin)
	var second: Card = game.prompts._trigger_cards[second_id]
	var second_arrival: CardAnimator.Playback = second.getAnimator().current_animation
	second_arrival.tween.set_speed_scale(1.0)
	second_arrival.tween.pause()
	if not assert_test_true(first.getAnimator().current_animation == first_arrival
			and first_arrival.status == CardAnimator.Playback.Status.RUNNING,
			"Adding another trigger must not restart an unchanged arrival"):
		return false
	first_arrival.tween.custom_step(0.61)
	second_arrival.tween.custom_step(0.61)
	game.prompts.queue_trigger_presentation(third_id, source, null, origin)
	var third: Card = game.prompts._trigger_cards[third_id]
	var third_arrival: CardAnimator.Playback = third.getAnimator().current_animation
	third_arrival.tween.set_speed_scale(1.0)
	third_arrival.tween.pause()
	third.getAnimator().gameplay_started.connect(func(playback: CardAnimator.Playback) -> void:
		if playback != third_arrival:
			playback.tween.set_speed_scale(1.0)
			playback.tween.pause())
	game.prompts.reorder_queued_trigger(first_id)
	if not assert_test_true(first.getAnimator().current_animation == first_arrival
			and second.getAnimator().current_animation == second_arrival
			and first.position.is_equal_approx(game.prompts._queue_stack_position(2))
			and second.position.is_equal_approx(game.prompts._queue_stack_position(0)),
			"Arrived triggers must move to their new slots without another animation"):
		return false
	if not assert_test_true(await first_arrival.wait() and await second_arrival.wait(),
			"Arrived triggers must settle without being restarted"):
		return false
	var retargeted: CardAnimator.Playback = third.getAnimator().current_animation
	if not assert_test_true(retargeted != third_arrival and retargeted != null,
			"An arrival still in flight must follow its changed stack slot"):
		return false
	for _attempt: int in range(120):
		if retargeted.configured or retargeted.status != CardAnimator.Playback.Status.RUNNING:
			break
		await game.get_tree().process_frame
	if not assert_test_true(retargeted.configured and retargeted.tween != null
			and third_arrival.status == CardAnimator.Playback.Status.COMPLETED,
			"The retargeted arrival must start after its predecessor finishes"):
		return false
	retargeted.tween.set_speed_scale(1.0)
	retargeted.tween.pause()
	retargeted.tween.custom_step(0.61)
	if not assert_test_true(third.position.is_equal_approx(game.prompts._queue_stack_position(1)),
			"The retargeted arrival must reach its new slot"):
		return false
	game.prompts.discard_trigger_presentation(third_id)
	if not assert_test_true(first.getAnimator().current_animation == null
			and first.position.is_equal_approx(game.prompts._queue_stack_position(1)),
			"Removing an entry must reposition arrived triggers without animating them"):
		return false
	game.prompts.clear_trigger_presentations()
	return assert_test_true(game.prompts._trigger_stack_targets.is_empty(),
		"Clearing presentations must release their stored stack targets")

func test_resolved_trigger_fades_in_half_a_second() -> bool:
	var source: CardData = _trigger_presentation_fixture("Fade source", "Gain gold", false)
	var identity := RefCounted.new()
	game.prompts.queue_trigger_presentation(identity, source)
	var display: Card = game.prompts._trigger_cards[identity]
	game.prompts._pending_trigger_order.erase(identity)
	var before: Array[Tween] = game.get_tree().get_processed_tweens()
	game.prompts.finish_queued_trigger(identity, true)
	var fades: Array[Tween] = []
	for tween: Tween in game.get_tree().get_processed_tweens():
		if tween not in before:
			fades.append(tween)
	if not assert_test_equal(fades.size(), 1, "Resolving a trigger must start one fade"):
		return false
	var fade: Tween = fades[0]
	fade.pause()
	fade.custom_step(0.25)
	var material: ShaderMaterial = display.card_representation.get_surface_override_material(0) as ShaderMaterial
	if not assert_test_true(is_instance_valid(display) and not display.is_queued_for_deletion()
			and is_equal_approx(float(material.get_shader_parameter("opacity")), 0.5),
			"The resolved ability must be half faded after 0.25 seconds"):
		return false
	fade.custom_step(0.26)
	if not assert_test_true(is_zero_approx(float(material.get_shader_parameter("opacity")))
			and not game.prompts._trigger_cards.has(identity) and not display.visible,
			"The fade must finish at 0.5 seconds and immediately hide and unregister the ability"):
		return false
	for _attempt: int in range(120):
		if not is_instance_valid(display) or display.is_queued_for_deletion():
			break
		await game.get_tree().process_frame
	return assert_test_true(not is_instance_valid(display) or display.is_queued_for_deletion(),
			"The resolved ability must be released after 0.5 seconds")

func test_trigger_presentation_shutdown_during_animation() -> bool:
	var port: GameScenePresentation = game.runtime.presentation as GameScenePresentation
	port.trigger_policy = GameScenePresentation.TriggerPolicy.SHOW
	var source: CardData = game.runtime.createCardData(
		_trigger_presentation_fixture("Cancelled animation", "Pending effect", false),
		GameZone.e.LOCATION_1_PLAYER_CAMP, true)
	var before: int = game.game_data.player_gold.value
	game.runtime.event_batch_depth += 1
	await game.runtime.emit_game_event(TriggeredAbility.GameEventType.DAMAGE_DEALT, source, {"actual_amount": 1})
	game.runtime.event_batch_depth -= 1
	var completed: Array[bool] = []
	_start_trigger_drain(completed)
	var display: Card = _trigger_display()
	if not assert_test_not_null(display, "The trigger card must be created before shutdown"):
		return false
	var animation: CardAnimator.Playback = display.getAnimator().current_animation
	if not assert_test_not_null(animation, "Shutdown must interrupt an active trigger animation"):
		return false
	animation.tween.pause()
	game.runtime.shutdown()
	await game.get_tree().process_frame
	return assert_test_true(completed == [true] and game.game_data.player_gold.value == before
			and _trigger_display() == null and not game.interactions.is_busy(),
			"Shutdown must release the animation, snapshot and waiter without resolving the effect")

func test_trigger_presentation_retains_enqueue_origin_after_source_moves() -> bool:
	var port: GameScenePresentation = game.runtime.presentation as GameScenePresentation
	port.trigger_policy = GameScenePresentation.TriggerPolicy.SHOW
	var source: CardData = game.runtime.createCardData(
		_trigger_presentation_fixture("Graveyard source", "Gain gold", false),
		GameZone.e.LOCATION_1_PLAYER_CAMP, true)
	var source_view: Card = game.game_view.get_card_view(source)
	var origin: Vector3 = source_view.card_representation.global_position
	var origins: Array[Vector3] = []
	var displays: Array[Card] = []
	game.trigger_queue.resolvable_added.connect(func(entry: ResolvableQueue.QueuedResolvable) -> void:
		if entry.source_card_data == source and entry.presentation_identity:
			var display: Card = game.prompts._trigger_cards.get(entry.presentation_identity) as Card
			if display:
				displays.append(display)
				origins.append(display.global_position))
	game.runtime.event_batch_depth += 1
	await game.runtime.emit_game_event(TriggeredAbility.GameEventType.DAMAGE_DEALT, source, {"actual_amount": 1})
	if not assert_test_true(game.trigger_queue.size() == 1 and _trigger_display() == null,
			"Collection must retain the origin without creating a visible card"):
		return false
	await game.runtime.execute_move_card(source, GameZone.e.GRAVEYARD_PLAYER)
	game.runtime.event_batch_depth -= 1
	if not assert_test_null(game.game_view.get_card_view(source), "The source must no longer have a battlefield view"):
		return false
	if not assert_test_null(_trigger_display(), "A closed batch must remain invisible until its checkpoint"):
		return false
	var completed: Array[bool] = []
	_start_trigger_drain(completed)
	for attempt: int in range(300):
		if not origins.is_empty():
			break
		await game.get_tree().create_timer(0.01).timeout
	if not assert_test_true(origins.size() == 1 and origins[0].is_equal_approx(origin)
			and displays.size() == 1 and is_instance_valid(displays[0]),
			"Publication must use the source's collected battlefield origin after it moves"):
		return false
	for attempt: int in range(300):
		if not completed.is_empty():
			break
		await game.get_tree().create_timer(0.01).timeout
	if not assert_test_equal(completed, [true], "The graveyard trigger must finish resolving automatically"):
		return false
	return await _wait_for_trigger_release()

func test_own_death_trigger_starts_at_graveyard_anchor() -> bool:
	var port: GameScenePresentation = game.runtime.presentation as GameScenePresentation
	port.trigger_policy = GameScenePresentation.TriggerPolicy.SHOW
	var source: CardData = game.runtime.createCardData(CardLoaderAL.parse_card_data(
		"Name:Own death origin\nTypes:Creature\nPower:1\nToughness:1\n" +
		"T:Mode$ CardDies | ValidCard$ Card.Self | Execute$ Reward\n" +
		"SVar:Reward$ AddGold | Amount$ 1\nCardText:On death gain gold."),
		GameZone.e.LOCATION_1_PLAYER_CAMP, true)
	var anchor: Node3D = game.game_view.get_target_node_for_zone(GameZone.e.GRAVEYARD_PLAYER)
	var origins: Array[Vector3] = []
	game.trigger_queue.resolvable_added.connect(func(entry: ResolvableQueue.QueuedResolvable) -> void:
		if entry.source_card_data == source and entry.presentation_identity:
			var display: Card = game.prompts._trigger_cards.get(entry.presentation_identity) as Card
			if display:
				origins.append(display.global_position))
	var before: int = game.game_data.player_gold.value
	game.runtime.event_batch_depth += 1
	await game.runtime.execute_move_card(source, GameZone.e.GRAVEYARD_PLAYER)
	game.runtime.event_batch_depth -= 1
	if not assert_test_true(origins.is_empty() and _trigger_display() == null,
			"The collected death trigger must remain invisible before the checkpoint"):
		return false
	await game.resolve_queue()
	if not assert_test_true(origins.size() == 1 and origins[0].is_equal_approx(anchor.global_position),
			"An own-death occurrence must start at the completed graveyard movement anchor"):
		return false
	if not assert_test_equal(game.game_data.player_gold.value, before + 1,
			"The own-death trigger must still resolve"):
		return false
	return await _wait_for_trigger_release()

func test_trigger_presentation_animates_from_expiring_lingering() -> bool:
	var port := LingeringOriginProbe.new(game)
	port.trigger_policy = GameScenePresentation.TriggerPolicy.SHOW
	game.runtime.presentation = port
	var source: CardData = game.runtime.createCardData(CardLoaderAL.parse_card_data(
		"Name:Expiring lingering\nTypes:Spell\n" +
		"E:$ CreateDelayedEffect | TriggerEvent$ ControllerWinsCombat | Location$ Source | Lifetime$ Once | LingeringText$ Gain gold. | Effect$ AddGold | Amount$ 1"),
		GameZone.e.HAND_PLAYER, true)
	var location: CombatLocationData = game.game_data.get_combat_location(0)
	if not assert_test_true(await game.runtime.tryPlayCard(source, GameZone.e.COMBAT_PLAYER_1, null, false),
			"The spell must cast through the ordinary coordinator"):
		return false
	if not assert_test_true(location.lingering_effects.size() == 1 and source.current_zone == GameZone.e.GRAVEYARD_PLAYER,
			"The spell must create a display and enter its graveyard"):
		return false
	var lingering: CardData = location.lingering_effects[0]
	if not assert_test_true(lingering != source and lingering._types.is_empty(),
			"The display must be separate and have no gameplay types"):
		return false
	var source_view: Card = game.game_view.combat_zones[0].get_lingering_view(lingering)
	if not assert_test_not_null(source_view, "The lingering must have a visible source card"):
		return false
	var origins: Array[Vector3] = []
	game.trigger_queue.resolvable_added.connect(func(entry: ResolvableQueue.QueuedResolvable) -> void:
		if entry.source_card_data == lingering and entry.presentation_identity:
			var display: Card = game.prompts._trigger_cards.get(entry.presentation_identity) as Card
			if display:
				origins.append(display.global_position))
	var before: int = game.game_data.player_gold.value
	var fighter: CardData = createCardFromName("Goblin", GameZone.e.COMBAT_PLAYER_1)
	fighter.power = 1
	fighter.toughness = 1
	var completed: Array[bool] = []
	_run_post_combat_presentation(completed)
	var display: Card = await _wait_for_trigger_display()
	if not assert_test_true(lingering not in location.lingering_effects and display != null
			and port.origins.size() == 1 and port.origins[0] is Vector3
			and origins.size() == 1 and origins[0].is_equal_approx(port.origins[0])
			and display.getAnimator().current_animation != null and completed.is_empty()
			and game.game_data.player_gold.value == before,
			"The removed lingering must animate from its visible origin while combat and its effect are suspended"):
		return false
	for attempt: int in range(300):
		if not completed.is_empty():
			break
		await game.get_tree().create_timer(0.01).timeout
	if not assert_test_equal([completed, game.game_data.player_gold.value], [[true], before + 1],
			"The queued lingering effect and combat must finish automatically"):
		return false
	return assert_test_true(await _wait_for_trigger_release() and not game.interactions.is_busy(),
			"The lingering presentation and its interaction must be released")

func test_unanchored_trigger_presents_directly_at_queue_stack() -> bool:
	var port: GameScenePresentation = game.runtime.presentation as GameScenePresentation
	port.trigger_policy = GameScenePresentation.TriggerPolicy.SHOW
	var source: CardData = CardData.new()
	source.cardName = "Unanchored archetype power"
	var identity: RefCounted = RefCounted.new()
	game.prompts.queue_trigger_presentation(identity, source)
	var display: Card = game.prompts._trigger_cards.get(identity) as Card
	if not assert_test_not_null(display, "The queued trigger must have a presentation card"):
		return false
	if not assert_test_true(display.position.is_equal_approx(GameView.QUEUE_STACK_POSITION),
			"An unanchored trigger must appear directly at the queue stack"):
		return false
	if not assert_test_false(game.prompts._pending_trigger_animations.has(identity),
			"An unanchored trigger must not animate from an arbitrary position"):
		return false
	game.prompts.discard_trigger_presentation(identity)
	return assert_test_true(_trigger_display() == null,
			"Discarding the direct-stack trigger must release its presentation")

func test_trigger_presentation_split_batch_and_snapshot() -> bool:
	var port: GameScenePresentation = game.runtime.presentation as GameScenePresentation
	port.trigger_policy = GameScenePresentation.TriggerPolicy.SHOW
	var art: Texture2D = _location_background_test_texture(Color.RED)
	var first_template: CardData = _trigger_presentation_fixture("Split source", "A distinct trigger.", true)
	first_template.cardArt = art
	var first: CardData = game.runtime.createCardData(first_template, GameZone.e.LOCATION_1_PLAYER_CAMP, true)
	var other: CardData = game.runtime.createCardData(
		_trigger_presentation_fixture("Other source", "", false), GameZone.e.LOCATION_2_PLAYER_CAMP, true)
	var before: int = game.game_data.player_gold.value
	game.runtime.event_batch_depth += 1
	await game.runtime.emit_game_event(TriggeredAbility.GameEventType.DAMAGE_DEALT, first, {"actual_amount": 1})
	await game.runtime.emit_game_event(TriggeredAbility.GameEventType.DAMAGE_DEALT, first, {"actual_amount": 1})
	await game.runtime.emit_game_event(TriggeredAbility.GameEventType.DAMAGE_DEALT, other, {"actual_amount": 1})
	game.runtime.event_batch_depth -= 1
	if not assert_test_equal(game.trigger_queue.size(), 5, "Three firings must retain all five queued instructions"):
		return false
	var entries: Array[ResolvableQueue.QueuedResolvable] = game.trigger_queue.get_all_resolvables()
	if not assert_test_true(game.prompts._trigger_cards.is_empty()
			and entries.all(func(entry: ResolvableQueue.QueuedResolvable) -> bool:
				return entry.presentation_identity == null),
			"Collected instructions must not publish cards before the checkpoint"):
		return false
	first.cardName = "Changed after collection"
	first.cardArt = _location_background_test_texture(Color.BLUE)
	first.text_box = "Changed source text"
	# This lifecycle test publishes the closed, untargeted batch without draining it.
	game.trigger_queue.publish_batches()
	var first_id: RefCounted = entries[0].presentation_identity
	var second_id: RefCounted = entries[2].presentation_identity
	var other_id: RefCounted = entries[4].presentation_identity
	if not assert_test_true(first_id == entries[1].presentation_identity
			and second_id == entries[3].presentation_identity and first_id != second_id
			and second_id != other_id and game.prompts._trigger_cards.size() == 3,
			"Each printed multi-instruction firing shares one card, but separate emissions do not"):
		return false
	var expected_first: Card = game.prompts._trigger_cards[first_id]
	var expected_second: Card = game.prompts._trigger_cards[second_id]
	var expected_other: Card = game.prompts._trigger_cards[other_id]
	if not assert_test_equal(game.game_data.player_gold.value, before,
			"All three snapshots must exist before any instruction resolves"):
		return false
	var completed: Array[bool] = []
	_start_trigger_drain(completed)
	var display: Card = await _wait_for_trigger_display()
	if not assert_test_true(display == expected_other, "The newest pre-existing card must resolve first"):
		return false
	if not assert_test_equal([display.cardData.cardName, display.cardData.text_box, game.game_data.player_gold.value],
			["Other source", "Full text of Other source.\nSecond line.", before],
			"Newest trigger must display full fallback text before resolving"):
		return false
	for attempt: int in range(300):
		if other_id not in game.prompts._pending_trigger_order:
			break
		await game.get_tree().create_timer(0.01).timeout
	var current_animation: CardAnimator.Playback = display.getAnimator().current_animation
	if current_animation:
		await current_animation.wait()
	if not assert_test_true(display.position.distance_to(GameView.QUEUE_STACK_POSITION) < 0.5
			and display.position.distance_to(expected_first.position) > 0.01
			and display.position.distance_to(expected_second.position) > 0.01
			and display.collision_layer == 0
			and display.collision_mask == 0 and not display.input_ray_pickable
			and game.game_view.get_card_view(display.cardData) == null,
			"Resolving trigger must keep its distinct queue-stack slot without becoming targetable"):
		return false
	if not assert_test_true(completed.is_empty() and not game.can_player_issue_commands(),
			"Resolution and player commands must remain blocked during trigger presentation"):
		return false
	var second: Card = await _wait_for_trigger_display(display)
	if not assert_test_true(second == expected_second and game.prompts._trigger_cards.get(first_id) == expected_first,
			"The newer split firing must reuse its card while the older occurrence remains pending"):
		return false
	if not assert_test_equal([game.game_data.player_gold.value, second.cardData.cardName,
			second.cardData.text_box, second.cardData.cardArt],
			[before + 100, "Split source", "A distinct trigger.", art],
			"Stack order and described source snapshot must be preserved"):
		return false
	if not assert_test_equal([expected_first.cardData.cardName, expected_first.cardData.text_box, expected_first.cardData.cardArt],
			["Split source", "A distinct trigger.", art], "The older firing must also retain its pre-mutation snapshot"):
		return false
	var third: Card = await _wait_for_trigger_display(second)
	if not assert_test_true(third == expected_first, "The older split firing must reuse its own pending card"):
		return false
	if not assert_test_equal(game.game_data.player_gold.value, before + 111,
			"Both split instructions must resolve once before the next firing; got %d" % game.game_data.player_gold.value):
		return false
	for attempt: int in range(300):
		if not completed.is_empty():
			break
		await game.get_tree().create_timer(0.01).timeout
	if not assert_test_equal([completed, game.game_data.player_gold.value, game.trigger_queue.size()],
			[[true], before + 122, 0], "Automatic trigger resolution must drain all instructions without duplication"):
		return false
	if not await _wait_for_trigger_release():
		return assert_test_true(false, "All trigger snapshots must fade and release")
	return assert_test_true(_trigger_display() == null and not game.interactions.is_busy(),
			"Completed trigger drain must release its snapshots and interaction")

func test_queued_graveyard_deaths_reuse_distinct_cards_in_lifo_order() -> bool:
	var port: GameScenePresentation = game.runtime.presentation as GameScenePresentation
	port.trigger_policy = GameScenePresentation.TriggerPolicy.SHOW
	var source: CardData = game.runtime.createCardData(get_test_card_template("Graveyard"),
		GameZone.e.LOCATION_1_OPPONENT_CAMP, false)
	var victims: Array[CardData] = []
	for index: int in range(4):
		var template: CardData = CardLoaderAL.parse_card_data(
			"Name:Simultaneous death %d\nTypes:Creature\nPower:1\nToughness:1" % index)
		victims.append(create_combat_fixture(template,
			GameZone.e.COMBAT_PLAYER_1 if index < 2 else GameZone.e.COMBAT_OPPONENT_1, index < 2))
	var arrivals: Array[Card] = []
	var playbacks: Array[CardAnimator.Playback] = []
	var collected_before_publication: Array[bool] = []
	var published: Array[ResolvableQueue.QueuedResolvable] = []
	game.trigger_queue.resolvable_collected.connect(func(entry: ResolvableQueue.QueuedResolvable) -> void:
		if entry.source_card_data == source:
			collected_before_publication.append(game.trigger_queue.is_collecting()
				and game.prompts._trigger_cards.is_empty()))
	game.trigger_queue.resolvable_added.connect(func(entry: ResolvableQueue.QueuedResolvable) -> void:
		if entry.source_card_data != source:
			return
		published.append(entry)
		var identity: RefCounted = entry.presentation_identity
		var display: Card = game.prompts._trigger_cards.get(identity) as Card
		if display:
			display.getAnimator().gameplay_started.connect(func(playback: CardAnimator.Playback) -> void:
				if identity not in game.prompts._pending_trigger_order:
					playback.tween.pause()
					arrivals.append(display)
					playbacks.append(playback))
		# Each enqueue can relayout all earlier cards. Hold the latest stack
		# animations until all simultaneous deaths have published their entries.
		for pending: CardAnimator.Playback in game.prompts._pending_trigger_animations.values():
			if pending.status == CardAnimator.Playback.Status.RUNNING:
				pending.tween.pause())
	var completed: Array[bool] = []
	_run_graveyard_batch_scenario(false, completed)
	for attempt: int in range(500):
		if published.size() == 4:
			break
		await game.get_tree().create_timer(0.01).timeout
	if not assert_test_equal(collected_before_publication, [true, true, true, true],
			"All death triggers must be collected without visible cards before the checkpoint"):
		return false
	if not assert_test_equal(published.size(), 4, "The checkpoint must publish all four Graveyard occurrences"):
		return false
	var ids: Array[RefCounted] = []
	var displays: Array[Card] = []
	var affected: Array[CardData] = []
	for entry: ResolvableQueue.QueuedResolvable in published:
		var identity: RefCounted = entry.presentation_identity
		if not assert_test_true(entry.source_card_data == source and identity != null and identity not in ids,
				"Each death from the same source must have a distinct occurrence identity"):
			return false
		ids.append(identity)
		var victim: CardData = entry.event_context.get("TriggeredCardData") as CardData
		if not assert_test_true(victim in victims and victim not in affected,
				"Each occurrence must retain a different simultaneous death"):
			return false
		affected.append(victim)
		var card: Card = game.prompts._trigger_cards.get(identity) as Card
		if not assert_test_true(is_instance_valid(card) and card.visible and card.get_parent() == game,
				"Every occurrence must already have a visible scene card"):
			return false
		displays.append(card)
	if not assert_test_true(victims.all(func(victim: CardData) -> bool:
			return victim.current_zone in [GameZone.e.GRAVEYARD_PLAYER, GameZone.e.GRAVEYARD_OPPONENT]),
			"All queued cards must be visible before any exile effect"):
		return false
	# Finish the stack arrivals and check positions, not just queue entries.
	for identity: RefCounted in ids:
		var animation: CardAnimator.Playback = game.prompts._pending_trigger_animations[identity]
		animation.tween.custom_step(0.61)
		await animation.wait()
	for index: int in range(displays.size()):
		for other: int in range(index):
			if not assert_test_true(displays[index].position.distance_to(displays[other].position) > 0.01
					and displays[index].position.distance_to(GameView.QUEUE_STACK_POSITION) < 0.5
					and displays[other].position.distance_to(GameView.QUEUE_STACK_POSITION) < 0.5,
					"Pending snapshots must form a visible stack at the queue location"):
				return false
	for step: int in range(4):
		for attempt: int in range(300):
			if arrivals.size() > step:
				break
			await game.get_tree().create_timer(0.01).timeout
		var expected: int = 3 - step
		if not assert_test_true(arrivals.size() == step + 1 and arrivals[step] == displays[expected]
				and game.prompts._trigger_cards.get(ids[expected]) == displays[expected],
				"LIFO resolution must animate the exact previously queued view"):
			return false
		for older: int in range(expected):
			if not assert_test_true(game.prompts._trigger_cards.get(ids[older]) == displays[older]
					and affected[older].current_zone in [GameZone.e.GRAVEYARD_PLAYER, GameZone.e.GRAVEYARD_OPPONENT],
					"Older occurrences and their victims must remain pending"):
				return false
		if not assert_test_true(affected[expected].current_zone in [GameZone.e.GRAVEYARD_PLAYER, GameZone.e.GRAVEYARD_OPPONENT],
				"The selected victim cannot be exiled before its card arrives"):
			return false
		playbacks[step].tween.custom_step(0.61)
	for attempt: int in range(300):
		if not completed.is_empty():
			break
		await game.get_tree().create_timer(0.01).timeout
	if not assert_test_true(completed == [true] and game.trigger_queue.size() == 0
			and victims.all(func(victim: CardData) -> bool:
				return victim.current_zone == GameZone.e.EXILE_OPPONENT),
			"All four effects must resolve exactly once to the controller's exile"):
		return false
	return assert_test_true(await _wait_for_trigger_release(), "All resolved cards must fade and release")

func test_queued_trigger_discard_and_clear_release_views() -> bool:
	var port: GameScenePresentation = game.runtime.presentation as GameScenePresentation
	port.trigger_policy = GameScenePresentation.TriggerPolicy.SHOW
	var source: CardData = game.runtime.createCardData(
		_trigger_presentation_fixture("Discard group", "Grouped", true),
		GameZone.e.LOCATION_1_PLAYER_CAMP, true)
	game.runtime.event_batch_depth += 1
	await game.runtime.emit_game_event(TriggeredAbility.GameEventType.DAMAGE_DEALT, source, {"actual_amount": 1})
	await game.runtime.emit_game_event(TriggeredAbility.GameEventType.DAMAGE_DEALT, source, {"actual_amount": 1})
	game.runtime.event_batch_depth -= 1
	var entries: Array[ResolvableQueue.QueuedResolvable] = game.trigger_queue.get_all_resolvables()
	if not assert_test_equal(entries.size(), 4, "Two grouped firings must enqueue four instructions"):
		return false
	if not assert_test_true(game.prompts._trigger_cards.is_empty(),
			"Closed collection must not publish cards before the checkpoint"):
		return false
	game.trigger_queue.publish_batches()
	var first_id: RefCounted = entries[0].presentation_identity
	var second_id: RefCounted = entries[2].presentation_identity
	var first: Card = game.prompts._trigger_cards.get(first_id) as Card
	var second: Card = game.prompts._trigger_cards.get(second_id) as Card
	if not assert_test_true(is_instance_valid(first) and is_instance_valid(second) and first != second,
			"Both grouped firings must have distinct pending cards"):
		return false
	var animation: CardAnimator.Playback = second.getAnimator().current_animation
	if not assert_test_true(animation != null and animation.tween != null,
			"The second group must have a configured arrival"):
		return false
	animation.tween.pause()
	second.getAnimator().gameplay_started.connect(func(playback: CardAnimator.Playback) -> void:
		playback.tween.pause())
	game.trigger_queue.discard_resolvable(entries[0])
	if not assert_test_true(game.prompts._trigger_cards.get(first_id) == first
			and not first.is_queued_for_deletion(),
			"Discarding one member must retain its group's card"):
		return false
	game.trigger_queue.discard_resolvable(entries[1])
	for _attempt: int in range(120):
		if not is_instance_valid(first) or first.is_queued_for_deletion():
			break
		await game.get_tree().process_frame
	if not assert_test_true((not is_instance_valid(first) or first.is_queued_for_deletion())
			and not game.prompts._trigger_cards.has(first_id)
			and is_instance_valid(second) and not second.is_queued_for_deletion()
			and game.prompts._trigger_cards.get(second_id) == second,
			"Discarding the final member must release only its own card"):
		return false
	animation = second.getAnimator().current_animation
	if not assert_test_not_null(animation, "The remaining card must retain its in-flight arrival"):
		return false
	for _attempt: int in range(120):
		if animation.configured or animation.status != CardAnimator.Playback.Status.RUNNING:
			break
		await game.get_tree().process_frame
	if not assert_test_true(animation.configured and animation.tween != null
			and animation.status == CardAnimator.Playback.Status.RUNNING,
			"The remaining card's arrival must be paused before queue clear"):
		return false
	game.trigger_queue.clear()
	for _attempt: int in range(120):
		if (not is_instance_valid(second) or second.is_queued_for_deletion()) \
				and animation.status != CardAnimator.Playback.Status.RUNNING:
			break
		await game.get_tree().process_frame
	if not assert_test_true((not is_instance_valid(second) or second.is_queued_for_deletion())
			and animation.status == CardAnimator.Playback.Status.COMPLETED
			and game.prompts._trigger_cards.is_empty() and game.prompts._pending_trigger_order.is_empty()
			and game.prompts._trigger_stack_order.is_empty()
			and game.prompts._resolving_stack_triggers.is_empty(),
			"Queue clear must finish pending animations and release every snapshot"):
		return false
	await game.get_tree().process_frame
	return assert_test_true(_trigger_display() == null and game.trigger_queue.size() == 0,
			"Clear must leave neither scene cards nor queued instructions")

func test_queued_trigger_clear_releases_animation_waiter() -> bool:
	var port: GameScenePresentation = game.runtime.presentation as GameScenePresentation
	port.trigger_policy = GameScenePresentation.TriggerPolicy.SHOW
	var source: CardData = game.runtime.createCardData(
		_trigger_presentation_fixture("Clear waiter", "Pending", false),
		GameZone.e.LOCATION_1_PLAYER_CAMP, true)
	var before: int = game.game_data.player_gold.value
	game.runtime.event_batch_depth += 1
	await game.runtime.emit_game_event(TriggeredAbility.GameEventType.DAMAGE_DEALT, source, {"actual_amount": 1})
	game.runtime.event_batch_depth -= 1
	if not assert_test_null(_trigger_display(), "Collection must not create a visible trigger card"):
		return false
	game.trigger_queue.publish_batches()
	var display: Card = _trigger_display()
	if not assert_test_not_null(display, "The queued card must exist before draining"):
		return false
	var animation: CardAnimator.Playback = display.getAnimator().current_animation
	animation.tween.pause()
	var completed: Array[bool] = []
	_start_trigger_drain(completed)
	if not assert_test_true(completed.is_empty(), "Drain must be waiting for the paused stack animation"):
		return false
	game.trigger_queue.clear()
	for attempt: int in range(120):
		if not completed.is_empty():
			break
		await game.get_tree().process_frame
	return assert_test_true(completed == [true] and animation.status == CardAnimator.Playback.Status.COMPLETED
			and game.game_data.player_gold.value == before and not game.interactions.is_busy()
			and _trigger_display() == null,
			"Clear must release the animation waiter without applying the popped effect")

func test_queued_trigger_cancellation_releases_active_and_pending_views() -> bool:
	var port: GameScenePresentation = game.runtime.presentation as GameScenePresentation
	port.trigger_policy = GameScenePresentation.TriggerPolicy.SHOW
	var source: CardData = game.runtime.createCardData(
		_trigger_presentation_fixture("Cancelled occurrences", "Pending", false),
		GameZone.e.LOCATION_1_PLAYER_CAMP, true)
	var before: int = game.game_data.player_gold.value
	game.runtime.event_batch_depth += 1
	for index: int in range(2):
		await game.runtime.emit_game_event(TriggeredAbility.GameEventType.DAMAGE_DEALT, source, {"actual_amount": 1})
	game.runtime.event_batch_depth -= 1
	if not assert_test_true(game.prompts._trigger_cards.is_empty(),
			"Neither occurrence may be visible before publication"):
		return false
	game.trigger_queue.publish_batches()
	var displays: Array = game.prompts._trigger_cards.values()
	for card: Card in displays:
		card.getAnimator().current_animation.tween.pause()
	var completed: Array[bool] = []
	_start_trigger_drain(completed)
	if not assert_test_true(displays.size() == 2 and completed.is_empty() and game.interactions.is_busy(),
			"Both occurrences must be visible while the active trigger waits"):
		return false
	game.interactions.cancel_current()
	await game.get_tree().process_frame
	return assert_test_true(completed == [true] and game.prompts._trigger_cards.is_empty()
			and game.prompts._pending_trigger_order.is_empty() and not game.interactions.is_busy()
			and game.game_data.player_gold.value == before
			and displays.all(func(card: Variant) -> bool:
				return not is_instance_valid(card) or card.is_queued_for_deletion()),
			"Cancelling presentation must release active and pending views without applying either effect")

func test_queued_trigger_no_show_and_headless_create_no_views() -> bool:
	var port: GameScenePresentation = game.runtime.presentation as GameScenePresentation
	var source: CardData = game.runtime.createCardData(
		_trigger_presentation_fixture("Hidden occurrence", "Hidden", false),
		GameZone.e.LOCATION_1_PLAYER_CAMP, true)
	var before: int = game.game_data.player_gold.value
	for headless: bool in [false, true]:
		game.game_view.headless = headless
		port.trigger_policy = GameScenePresentation.TriggerPolicy.SHOW if headless \
			else GameScenePresentation.TriggerPolicy.AUTO_RESOLVE
		game.runtime.event_batch_depth += 1
		await game.runtime.emit_game_event(TriggeredAbility.GameEventType.DAMAGE_DEALT, source, {"actual_amount": 1})
		game.runtime.event_batch_depth -= 1
		if not assert_test_true(game.trigger_queue.size() == 1 and _trigger_display() == null
				and game.prompts._trigger_cards.is_empty(),
				"Headless and no-show policies must keep queued effects invisible"):
			return false
		await game.resolve_queue()
		if not assert_test_true(_trigger_display() == null and game.trigger_queue.size() == 0,
				"Hidden effects must resolve without creating snapshots"):
			return false
	game.game_view.headless = false
	return assert_test_equal(game.game_data.player_gold.value, before + 200,
			"Both hidden occurrences must still apply their effects")

func test_trigger_presentation_internal_ticks_do_not_pause() -> bool:
	var port: GameScenePresentation = game.runtime.presentation as GameScenePresentation
	port.trigger_policy = GameScenePresentation.TriggerPolicy.SHOW
	var template: CardData = CardLoaderAL.parse_card_data(
		"Name:Tick fixture\nTypes:Creature Artifact\nPower:1\nToughness:10\nCardText:Tick fixture text.")
	var source: CardData = game.runtime.createCardData(template, GameZone.e.LOCATION_1_PLAYER_CAMP, true)
	source.countdown = 3
	source.durability = 3
	var initial_art: Texture2D = _location_background_test_texture(Color.BLUE)
	source.cardArt = initial_art
	var cosmetic := TriggeredAbility.new(source, TriggeredAbility.GameEventType.BEGINNING_OF_TURN, EffectType.Type.CHANGE_ART)
	cosmetic.effect_parameters = {"Art": "Punglynd Child", "Target": "Self"}
	cosmetic.exhausts_on_use = false
	source.triggered_abilities.append(cosmetic)
	cosmetic.register_to_game(game)
	var visible := TriggeredAbility.new(source, TriggeredAbility.GameEventType.BEGINNING_OF_TURN, EffectType.Type.ADD_GOLD)
	visible.effect_parameters = {"Amount": 7}
	visible.description = "Visible beginning trigger"
	visible.exhausts_on_use = false
	source.triggered_abilities.append(visible)
	visible.register_to_game(game)
	var before: int = game.game_data.player_gold.value
	game.runtime.event_batch_depth += 1
	await game.runtime.emit_game_event(TriggeredAbility.GameEventType.BEGINNING_OF_TURN, null)
	game.runtime.event_batch_depth -= 1
	for queued: ResolvableQueue.QueuedResolvable in game.trigger_queue.get_all_resolvables():
		if not assert_test_true(queued.ability != cosmetic and (not queued.ability is TriggeredAbility
				or queued.ability.effect_type not in [EffectType.Type.COUNTDOWN_TICK, EffectType.Type.RELIC_DURABILITY_TICK]),
				"Artwork and automatic ticks must not remain on the player-facing stack"):
			return false
	if not assert_test_true(game.prompts._trigger_cards.is_empty(),
			"Collected visible triggers must wait for publication"):
		return false
	game.trigger_queue.publish_batches()
	if not assert_test_equal(game.prompts._trigger_cards.size(), 1,
			"Only the player-facing trigger may create a pending scene card"):
		return false
	var completed: Array[bool] = []
	_start_trigger_drain(completed)
	var display: Card = await _wait_for_trigger_display()
	if not assert_test_not_null(display, "Visible trigger must be presented alongside internal ticks"):
		return false
	if not assert_test_equal([source.countdown, source.durability, source.cardArt != initial_art, game.game_data.player_gold.value],
			[2, 2, true, before], "Bookkeeping must finish before the visible trigger pauses"):
		return false
	for attempt: int in range(300):
		if not completed.is_empty():
			break
		await game.get_tree().create_timer(0.01).timeout
	if not assert_test_equal([completed, source.countdown, source.durability, source.cardArt != initial_art,
			game.game_data.player_gold.value, game.trigger_queue.size()],
			[[true], 2, 2, true, before + 7, 0],
			"Artwork and both ticks must resolve automatically without dropped work"):
		return false
	return await _wait_for_trigger_release()

func _bookkeeping_countdown_source(name: String, zone: GameZone.e, gold: int) -> CardData:
	var template: CardData = CardLoaderAL.parse_card_data("Name:" + name + "\nTypes:Relic\nCardText:Countdown fixture.")
	var zero := TriggeredAbility.new(template, TriggeredAbility.GameEventType.COUNTDOWN_REACHED_ZERO, EffectType.Type.ADD_GOLD)
	zero.trigger_conditions[TriggeredAbility.TriggerCondition.VALID_CARD] = "Card.Self"
	zero.effect_parameters = {"Amount": gold}
	template.triggered_abilities.append(zero)
	var card: CardData = game.runtime.createCardData(template, zone, true)
	card.countdown = 1
	return card

func test_bookkeeping_two_countdowns_before_any_trigger_presentation() -> bool:
	var port: GameScenePresentation = game.runtime.presentation as GameScenePresentation
	port.trigger_policy = GameScenePresentation.TriggerPolicy.SHOW
	var first: CardData = _bookkeeping_countdown_source("First clock", GameZone.e.LOCATION_1_PLAYER_CAMP, 1)
	var second: CardData = _bookkeeping_countdown_source("Second clock", GameZone.e.LOCATION_2_PLAYER_CAMP, 10)
	var ordinary: CardData = game.runtime.createCardData(
		CardLoaderAL.parse_card_data("Name:Ordinary clock observer\nTypes:Relic\nCardText:Ordinary trigger."),
		GameZone.e.LOCATION_3_PLAYER_CAMP, true)
	var ability := TriggeredAbility.new(ordinary, TriggeredAbility.GameEventType.BEGINNING_OF_TURN, EffectType.Type.ADD_GOLD)
	ability.effect_parameters = {"Amount": 100}
	ability.exhausts_on_use = false
	ordinary.triggered_abilities.append(ability)
	ability.register_to_game(game)
	var before: int = game.game_data.player_gold.value
	var zero_zones: Dictionary = {}
	game.game_data.player_gold.value_changed.connect(func(new_value: int, old_value: int) -> void:
		if new_value - old_value == 1:
			zero_zones["first"] = first.current_zone
		elif new_value - old_value == 10:
			zero_zones["second"] = second.current_zone)
	game.runtime.event_batch_depth += 1
	await game.runtime.emit_game_event(TriggeredAbility.GameEventType.BEGINNING_OF_TURN, null)
	game.runtime.event_batch_depth -= 1
	if not assert_test_equal([first.countdown, second.countdown, game.game_data.player_gold.value],
			[0, 0, before], "Both independent ticks must complete while all three normal triggers remain unresolved"):
		return false
	var completed: Array[bool] = []
	_start_trigger_drain(completed)
	var previous: Card = null
	var seen: Array[String] = []
	for index: int in range(3):
		var display: Card = await _wait_for_trigger_display(previous)
		if not assert_test_not_null(display, "Each zero and ordinary trigger must receive its own presentation"):
			return false
		if not assert_test_equal([first.countdown, second.countdown], [0, 0],
				"No normal trigger may start before both ticks finish"):
			return false
		seen.append(display.cardData.cardName)
		if display.cardData.cardName == first.cardName:
			if not assert_test_equal(first.current_zone, GameZone.e.BATTLEFIELD_PLAYER_1,
					"First zero effect must be presented while its source is still in play"):
				return false
		if display.cardData.cardName == second.cardName:
			if not assert_test_equal(second.current_zone, GameZone.e.BATTLEFIELD_PLAYER_2,
					"Second zero effect must be presented while its source is still in play"):
				return false
		previous = display
	for attempt: int in range(300):
		if not completed.is_empty():
			break
		await game.get_tree().create_timer(0.01).timeout
	seen.sort()
	if not assert_test_equal(seen, ["First clock", "Ordinary clock observer", "Second clock"],
			"Each distinct trigger must be presented exactly once; got " + str(seen)):
		return false
	if not assert_test_equal(zero_zones, {"first": GameZone.e.BATTLEFIELD_PLAYER_1,
			"second": GameZone.e.BATTLEFIELD_PLAYER_2},
			"Each zero effect must actually apply while its own source is still in play"):
		return false
	if not await _wait_for_trigger_release():
		return assert_test_true(false, "All countdown trigger snapshots must fade and release")
	return assert_test_equal([completed, game.game_data.player_gold.value, first.current_zone, second.current_zone],
			[[true], before + 111, GameZone.e.GRAVEYARD_PLAYER, GameZone.e.GRAVEYARD_PLAYER],
			"Both zero effects resolve before their sources are sacrificed, and the ordinary effect resolves once")

func test_bookkeeping_art_only_is_immediate_without_prompt() -> bool:
	var port: GameScenePresentation = game.runtime.presentation as GameScenePresentation
	port.trigger_policy = GameScenePresentation.TriggerPolicy.SHOW
	var source: CardData = game.runtime.createCardData(
		CardLoaderAL.parse_card_data("Name:Art only fixture\nTypes:Relic"),
		GameZone.e.LOCATION_1_PLAYER_CAMP, true)
	var initial_art: Texture2D = _location_background_test_texture(Color.BLUE)
	source.cardArt = initial_art
	var art := TriggeredAbility.new(source, TriggeredAbility.GameEventType.BEGINNING_OF_TURN, EffectType.Type.CHANGE_ART)
	art.effect_parameters = {"Art": "Punglynd Child", "Target": "Self"}
	source.triggered_abilities.append(art)
	art.register_to_game(game)
	game.runtime.event_batch_depth += 1
	await game.runtime.emit_game_event(TriggeredAbility.GameEventType.BEGINNING_OF_TURN, null)
	game.runtime.event_batch_depth -= 1
	if not assert_test_true(source.cardArt != initial_art, "Art-only trigger must apply during event bookkeeping"):
		return false
	if not assert_test_equal(game.trigger_queue.size(), 0, "Art-only event must not leave a stack entry"):
		return false
	await game.resolve_queue()
	return assert_test_true(_trigger_display() == null and not game.interactions.is_busy(),
			"Art-only work must not create a trigger presentation")

func test_bookkeeping_art_with_gameplay_continuation_remains_visible() -> bool:
	var port: GameScenePresentation = game.runtime.presentation as GameScenePresentation
	port.trigger_policy = GameScenePresentation.TriggerPolicy.SHOW
	var source: CardData = game.runtime.createCardData(
		CardLoaderAL.parse_card_data("Name:Art with gold\nTypes:Relic\nCardText:Change art and gain gold."),
		GameZone.e.LOCATION_1_PLAYER_CAMP, true)
	var initial_art: Texture2D = _location_background_test_texture(Color.BLUE)
	source.cardArt = initial_art
	var art := TriggeredAbility.new(source, TriggeredAbility.GameEventType.BEGINNING_OF_TURN, EffectType.Type.CHANGE_ART)
	art.effect_parameters = {"Art": "Punglynd Child", "Target": "Self",
		"subAbility_effect_type": "AddGold", "subAbility_parameters": {"Amount": 7}}
	source.triggered_abilities.append(art)
	art.register_to_game(game)
	var before: int = game.game_data.player_gold.value
	game.runtime.event_batch_depth += 1
	await game.runtime.emit_game_event(TriggeredAbility.GameEventType.BEGINNING_OF_TURN, null)
	game.runtime.event_batch_depth -= 1
	var completed: Array[bool] = []
	_start_trigger_drain(completed)
	var display: Card = await _wait_for_trigger_display()
	if not assert_test_not_null(display, "A gameplay continuation must keep the trigger player-facing"):
		return false
	if not assert_test_equal([source.cardArt, game.game_data.player_gold.value], [initial_art, before],
			"Neither instruction in a player-facing chain resolves before its presentation"):
		return false
	for attempt: int in range(300):
		if not completed.is_empty():
			break
		await game.get_tree().create_timer(0.01).timeout
	if not assert_test_equal([completed, source.cardArt != initial_art, game.game_data.player_gold.value],
			[[true], true, before + 7], "Trigger presentation resolves both instructions once"):
		return false
	return await _wait_for_trigger_release()

func test_trigger_presentation_lingering_end_of_turn() -> bool:
	var port: GameScenePresentation = game.runtime.presentation as GameScenePresentation
	port.trigger_policy = GameScenePresentation.TriggerPolicy.SHOW
	# Test-owned Wrath-shaped effect; no dependency on the editable real card.
	var source: CardData = game.runtime.createCardData(CardLoaderAL.parse_card_data(
		"Name:End turn storm\nTypes:Spell\n" +
		"E:$ CreateDelayedEffect | TriggerEvent$ EndOfTurn | Location$ Source | LingeringText$ At end of turn, destroy creatures here. | Effect$ Destroy | Affected$ Card.AllCreaturesAtSourceLocation"),
		GameZone.e.HAND_PLAYER, true)
	var location: CombatLocationData = game.game_data.get_combat_location(0)
	if not assert_test_true(await game.runtime.tryPlayCard(source, GameZone.e.COMBAT_PLAYER_1, null, false),
			"The storm must cast through the ordinary coordinator"):
		return false
	if not assert_test_true(location.lingering_effects.size() == 1 and source.current_zone == GameZone.e.GRAVEYARD_PLAYER,
			"The storm spell must create its display and enter the graveyard"):
		return false
	var lingering: CardData = location.lingering_effects[0]
	var victim: CardData = game.runtime.createCardData(
		_trigger_presentation_fixture("Storm victim", "", false), GameZone.e.LOCATION_1_PLAYER_CAMP, true)
	var neighbor: CardData = game.runtime.createCardData(
		_trigger_presentation_fixture("Storm neighbor", "", false), GameZone.e.LOCATION_2_PLAYER_CAMP, true)
	game.runtime.event_batch_depth += 1
	await game.runtime.emit_game_event(TriggeredAbility.GameEventType.END_OF_TURN, null)
	game.runtime.event_batch_depth -= 1
	var completed: Array[bool] = []
	_start_trigger_drain(completed)
	var display: Card = await _wait_for_trigger_display()
	if not assert_test_not_null(display, "End-of-turn lingering must receive a trigger presentation"):
		return false
	if not assert_test_equal([display.cardData.cardName, display.cardData.text_box, victim.current_zone,
			lingering in location.lingering_effects],
			["End turn storm", "At end of turn, destroy creatures here.", GameZone.e.BATTLEFIELD_PLAYER_1, true],
			"Lingering text and effect must remain intact during presentation"):
		return false
	for attempt: int in range(300):
		if not completed.is_empty():
			break
		await game.get_tree().create_timer(0.01).timeout
	if not await _wait_for_trigger_release():
		return assert_test_true(false, "Lingering trigger presentation must fade and release")
	return assert_test_equal([completed, victim.current_zone, neighbor.current_zone,
			lingering in location.lingering_effects, _trigger_display() == null],
			[[true], GameZone.e.GRAVEYARD_PLAYER, GameZone.e.BATTLEFIELD_PLAYER_2, false, true],
			"Automatic resolution must remove only the local lingering effect")

func test_trigger_presentation_cascaded_damage() -> bool:
	var port: GameScenePresentation = game.runtime.presentation as GameScenePresentation
	port.trigger_policy = GameScenePresentation.TriggerPolicy.SHOW
	var source: CardData = game.runtime.createCardData(
		CardLoaderAL.parse_card_data("Name:Cascade source\nTypes:Creature\nPower:1\nToughness:10\nCardText:Deal damage."),
		GameZone.e.LOCATION_1_PLAYER_CAMP, true)
	var target: CardData = game.runtime.createCardData(
		_trigger_presentation_fixture("Cascade target", "Damage response", false),
		GameZone.e.LOCATION_2_PLAYER_CAMP, true)
	var ability := TriggeredAbility.new(source, TriggeredAbility.GameEventType.DAMAGE_DEALT, EffectType.Type.DEAL_DAMAGE)
	ability.trigger_conditions[TriggeredAbility.TriggerCondition.VALID_CARD] = "Card.Self"
	ability.effect_parameters = {"NumDamage": 1, "Targets": [target]}
	ability.description = "Deal one damage"
	ability.exhausts_on_use = false
	source.triggered_abilities.append(ability)
	ability.register_to_game(game)
	var before: int = game.game_data.player_gold.value
	game.runtime.event_batch_depth += 1
	await game.runtime.emit_game_event(TriggeredAbility.GameEventType.DAMAGE_DEALT, source, {"actual_amount": 1})
	game.runtime.event_batch_depth -= 1
	var completed: Array[bool] = []
	_start_trigger_drain(completed)
	var first: Card = await _wait_for_trigger_display()
	if not assert_test_not_null(first, "Initial damage trigger must pause"):
		return false
	if not assert_test_equal([first.cardData.cardName, target.damage, game.game_data.player_gold.value],
			["Cascade source", 0, before], "Initial damage must not resolve during its presentation"):
		return false
	var second: Card = await _wait_for_trigger_display(first)
	if not assert_test_not_null(second, "Damage caused by the first trigger must open a new presentation"):
		return false
	if not assert_test_equal([second.cardData.cardName, second.cardData.text_box, target.damage,
			game.game_data.player_gold.value, completed.is_empty()],
			["Cascade target", "Damage response", 1, before, true],
			"Cascaded response must pause after damage but before its own effect"):
		return false
	for attempt: int in range(300):
		if not completed.is_empty():
			break
		await game.get_tree().create_timer(0.01).timeout
	if not await _wait_for_trigger_release():
		return assert_test_true(false, "Cascaded trigger presentations must fade and release")
	return assert_test_equal([completed, target.damage, game.game_data.player_gold.value, game.trigger_queue.size()],
			[[true], 1, before + 100, 0], "Cascade must finish each effect exactly once")

func test_trigger_presentation_delayed_text_and_fallback() -> bool:
	var port: GameScenePresentation = game.runtime.presentation as GameScenePresentation
	port.trigger_policy = GameScenePresentation.TriggerPolicy.SHOW
	var source: CardData = game.runtime.createCardData(
		CardLoaderAL.parse_card_data("Name:Delayed fixture\nTypes:Creature\nPower:1\nToughness:10\nCardText:Original full text."),
		GameZone.e.LOCATION_1_PLAYER_CAMP, true)
	source.last_battlefield_location = 0
	var art: Texture2D = _location_background_test_texture(Color.GREEN)
	source.cardArt = art
	for text: String in ["", "Lingering reminder."]:
		var result: OperationResult = await EffectFactory.execute_effect(EffectType.Type.CREATE_DELAYED_EFFECT, {
			"TriggerEvent": TriggeredAbility.GameEventType.END_OF_TURN,
			"NestedEffectType": EffectType.Type.ADD_GOLD,
			"NestedParameters": {"Amount": 3},
			"LingeringText": text, "TriggerValid": "", "TriggerLocation": "",
		}, source, game.runtime)
		if not assert_test_true(result.success, "Delayed fixture must register successfully"):
			return false
		var before: int = game.game_data.player_gold.value
		game.runtime.event_batch_depth += 1
		await game.runtime.emit_game_event(TriggeredAbility.GameEventType.END_OF_TURN, null)
		game.runtime.event_batch_depth -= 1
		var completed: Array[bool] = []
		_start_trigger_drain(completed)
		var display: Card = await _wait_for_trigger_display()
		if not assert_test_not_null(display, "Delayed ability must pause"):
			return false
		if not assert_test_equal([display.cardData.cardName, display.cardData.cardArt, display.cardData.text_box,
				game.game_data.player_gold.value],
				["Delayed fixture", art, "Original full text." if text.is_empty() else text, before],
				"Delayed source must preserve name and art and choose lingering text or full text"):
			return false
		for attempt: int in range(300):
			if not completed.is_empty():
				break
			await game.get_tree().create_timer(0.01).timeout
		if not assert_test_equal([completed, game.game_data.player_gold.value, game.trigger_queue.size()],
				[[true], before + 3, 0], "Delayed effect must resolve once automatically"):
			return false
	return true

func test_trigger_presentation_during_cast() -> bool:
	var port: GameScenePresentation = game.runtime.presentation as GameScenePresentation
	port.trigger_policy = GameScenePresentation.TriggerPolicy.SHOW
	var template: CardData = CardLoaderAL.parse_card_data(
		"Name:Cast trigger fixture\nManaCost:0\nTypes:Creature\nPower:1\nToughness:2\n" +
		"T:Mode$ CardEnters | ValidCard$ Card.Self | Execute$ A | TriggerDescription$ Enter reward.\n" +
		"SVar:A$ AddGold | Amount$ 4\nCardText:Full cast source text.")
	var source: CardData = game.runtime.createCardData(template, GameZone.e.HAND_PLAYER, true)
	var before: int = game.game_data.player_gold.value
	var completed: Array = []
	_capture_cast_result(source, GameZone.e.LOCATION_1_PLAYER_CAMP, completed)
	var display: Card = await _wait_for_trigger_display()
	if not assert_test_not_null(display, "Casting must suspend at its enter trigger"):
		return false
	if not assert_test_equal([display.cardData.cardName, display.cardData.text_box, source.current_zone,
			game.game_data.player_gold.value, completed.is_empty()],
			["Cast trigger fixture", "Enter reward.", GameZone.e.BATTLEFIELD_PLAYER_1, before, true],
			"Entry must be visible while its reward and parent cast remain suspended"):
		return false
	for attempt: int in range(300):
		if not completed.is_empty():
			break
		await game.get_tree().create_timer(0.01).timeout
	if not await _wait_for_trigger_release():
		return assert_test_true(false, "Cast trigger presentation must fade and release")
	return assert_test_equal([completed, game.game_data.player_gold.value, game.interactions.is_busy(),
			_trigger_display() == null],
			[[true], before + 4, false, true], "Automatic trigger resolution must finish the cast and release both interactions")

func _hand_presentation_creature(name: String) -> CardData:
	return CardLoaderAL.parse_card_data(
		"Name:" + name + "\nTypes:Creature\nPower:2\nToughness:10\nCardText:Combat fixture.")

func _verify_hand_trigger_presentation(outcome: int, cancel: bool = false) -> bool:
	var port: GameScenePresentation = game.runtime.presentation as GameScenePresentation
	port.trigger_policy = GameScenePresentation.TriggerPolicy.SHOW
	var hand: CardData = game.runtime.createCardData(CardLoaderAL.parse_card_data(
		"Name:Postcombat Hand fixture\nTypes:Spell\n" +
		"E:$ CreateDelayedEffect | TriggerEvent$ CombatCompleted | TriggerLocation$ Source | Location$ Source | Lifetime$ Once | ResolutionCondition$ ControllerWonCombat | LingeringText$ After an opponent combat win, steal three cards. | Effect$ MoveCard | Origin$ Graveyard.Opponent | Destination$ Graveyard.Controller | Choice$ Random | ValidCard$ Card | NumCard$ 3"),
		GameZone.e.HAND_AGGRO, false)
	var location: CombatLocationData = game.game_data.get_combat_location(0)
	if not assert_test_true(await game.runtime.tryPlayCard(hand, GameZone.e.COMBAT_OPPONENT_1, null, false),
			"The Hand must cast through the ordinary coordinator"):
		return false
	if not assert_test_true(location.lingering_effects.size() == 1 and hand.current_zone == GameZone.e.GRAVEYARD_OPPONENT,
			"The Hand spell must create its display and enter the graveyard"):
		return false
	var hand_display: CardData = location.lingering_effects[0]
	var cards: Array[CardData] = []
	for index: int in range(3):
		cards.append(game.runtime.createCardData(_hand_presentation_creature("Stealable %d" % index),
			GameZone.e.GRAVEYARD_PLAYER, true))
	if outcome <= 0:
		create_combat_fixture(_hand_presentation_creature("Opponent fighter"),
			GameZone.e.COMBAT_OPPONENT_1, false)
	if outcome >= 0:
		create_combat_fixture(_hand_presentation_creature("Player fighter"),
			GameZone.e.COMBAT_PLAYER_1, true)
	# A winning opponent's unblocked hit is lethal to the location. The Hand
	# must finish before this deferred capture is allowed to clean up.
	if outcome == -1:
		location.player_life.value = 1
	var captures: Array[Array] = []
	game.runtime.outcomes.location_capturing.connect(func(index: int, by_player: bool) -> void:
		captures.append([index, by_player, cards.all(func(card: CardData) -> bool:
			return card.current_zone == GameZone.e.GRAVEYARD_OPPONENT)]))
	var completed: Array[bool] = []
	_run_post_combat_presentation(completed)
	var display: Card = await _wait_for_trigger_display()
	if not assert_test_not_null(display, "Hand must be presented after every combat outcome"):
		return false
	if not assert_test_equal([display.cardData.cardName, display.cardData.text_box, completed.is_empty(),
			captures.is_empty(), location.reset_revision, game.game_data.fight_result(0)],
			["Postcombat Hand fixture", hand_display.text_box, true, true, 0, outcome],
			"Combat completion must be presented before the conditional effect resolves"):
		return false
	if not assert_test_true(cards.all(func(card: CardData) -> bool:
			return card.current_zone == GameZone.e.GRAVEYARD_PLAYER),
			"Every stealable card must remain in the player's graveyard during presentation"):
		return false
	for attempt: int in range(400):
		if not completed.is_empty():
			break
		await game.get_tree().create_timer(0.01).timeout
	if not assert_test_equal(completed, [true], "Combat must complete after automatic trigger resolution"):
		return false
	if not await _wait_for_trigger_release():
		return assert_test_true(false, "Combat trigger presentation must fade and release")
	if not assert_test_true(_trigger_display() == null and not game.interactions.is_busy()
			and not game.playerControlLock.isLocked() and hand_display not in location.lingering_effects,
			"Combat must expire the Hand and release its prompt, snapshot and locks"):
		return false
	if outcome == -1:
		return assert_test_equal(captures, [[0, false, true]],
			"Exactly one deferred opponent capture must occur, only after all three steals")
	if not assert_test_true(cards.all(func(card: CardData) -> bool:
			return card.current_zone == GameZone.e.GRAVEYARD_PLAYER) and captures.is_empty(),
			"Loss or tie must neither steal nor run deferred capture"):
		return false
	return assert_test_equal(game.game_data.fight_result(0), outcome,
		"Nonwinning cases must exercise the intended recorded combat result")

func test_trigger_presentation_hand_win_precedes_steal_and_capture() -> bool:
	return await _verify_hand_trigger_presentation(-1)

func test_trigger_presentation_hand_loss_resolves_without_stealing() -> bool:
	return await _verify_hand_trigger_presentation(1)

func test_trigger_presentation_hand_tie_resolves_without_stealing() -> bool:
	return await _verify_hand_trigger_presentation(0)

func _verify_conditional_continuation_presentation(queued: bool) -> bool:
	var port: GameScenePresentation = game.runtime.presentation as GameScenePresentation
	port.trigger_policy = GameScenePresentation.TriggerPolicy.SHOW
	var mode: String = "WhenYouDo" if queued else "IfYouDo"
	var template: CardData = CardLoaderAL.parse_card_data(
		"Name:Continuation fixture\nTypes:Creature\nPower:1\nToughness:10\n" +
		"T:Mode$ DamageTaken | ValidCard$ Card.Self | Execute$ Older | TriggerDescription$ Older activation.\n" +
		"T:Mode$ DamageTaken | ValidCard$ Card.Self | Execute$ Start | TriggerDescription$ Initial activation.\n" +
		"SVar:Older$ AddGold | Amount$ 100\n" +
		"SVar:Start$ AddGold | Amount$ 1 | " + mode + "$ Follow\n" +
		"SVar:Follow$ AddGold | Amount$ 10\nCardText:Full continuation source text.")
	var source: CardData = game.runtime.createCardData(template, GameZone.e.LOCATION_1_PLAYER_CAMP, true)
	var before: int = game.game_data.player_gold.value
	game.runtime.event_batch_depth += 1
	await game.runtime.emit_game_event(TriggeredAbility.GameEventType.DAMAGE_DEALT, source, {"actual_amount": 1})
	game.runtime.event_batch_depth -= 1
	var completed: Array[bool] = []
	_start_trigger_drain(completed)
	var first: Card = await _wait_for_trigger_display()
	if not assert_test_not_null(first, "Initial activation must receive a presentation"):
		return false
	if not assert_test_equal([first.cardData.text_box, game.game_data.player_gold.value],
			["Initial activation.", before], "Initial instruction must remain unresolved during presentation"):
		return false
	var next: Card = await _wait_for_trigger_display(first)
	if not assert_test_not_null(next, "Next queued activation must be presented independently"):
		return false
	if queued:
		if not assert_test_equal([next.cardData.cardName, next.cardData.text_box, game.game_data.player_gold.value,
				completed.is_empty()],
				["Continuation fixture", source.text_box, before + 1, true],
				"WhenYouDo must show full source text and resolve its own effect after the initial trigger; got %s" % str([
					next.cardData.cardName, next.cardData.text_box, game.game_data.player_gold.value, completed.is_empty()])):
			return false
		next = await _wait_for_trigger_display(next)
		if not assert_test_not_null(next, "Older activation must still receive its own presentation"):
			return false
	if not assert_test_equal([next.cardData.text_box, game.game_data.player_gold.value, completed.is_empty()],
			["Older activation.", before + 11, true],
			"Both continuation modes must finish in order before the older activation; got %s" % str([
				next.cardData.text_box, game.game_data.player_gold.value, completed.is_empty()])):
		return false
	for attempt: int in range(300):
		if not completed.is_empty():
			break
		await game.get_tree().create_timer(0.01).timeout
	if not await _wait_for_trigger_release():
		return assert_test_true(false, "Conditional trigger presentations must fade and release")
	return assert_test_equal([completed, game.game_data.player_gold.value, game.trigger_queue.size(),
			_trigger_display() == null, game.interactions.is_busy()],
			[[true], before + 111, 0, true, false],
			"All instructions must resolve once in stack order and release presentation ownership")

func test_trigger_presentation_when_you_do_pauses_independently() -> bool:
	return await _verify_conditional_continuation_presentation(true)

func test_trigger_presentation_if_you_do_has_no_extra_pause() -> bool:
	return await _verify_conditional_continuation_presentation(false)
func requires_game(test_method: String) -> bool:
	return test_method not in [
		"test_meta_tree_screen_hides_locked_nodes_and_selects_trees",
		"test_meta_tree_screen_selected_reset_and_failure",
		"test_progression_combat_bars_and_soulfire_labels",
	]

func is_headless_mode() -> bool:
	"""View tests always run in non-headless mode (with animations)"""
	return false

func runTests():
	"""Automatically discovers and runs all view tests with animations"""
	print("=== Starting View Test Suite (with animations) ===")
	test_results.clear()
	
	var test_methods = _discover_test_methods()
	var passed = 0
	var failed = 0
	
	for test_method in test_methods:
		var result = await _run_single_test(test_method, false)  # Always with animations
		test_results.append(result)
		session_test_results[test_method] = result
		
		if result.passed:
			passed += 1
			print("✅ PASSED: ", test_method, " (", result.duration_ms, "ms)")
		else:
			failed += 1
			print("❌ FAILED: ", test_method, " - ", result.error)
	
	print("\n=== View Test Results ===")
	print("Passed: ", passed)
	print("Failed: ", failed)
	print("Total: ", passed + failed)
	
	return {"passed": passed, "failed": failed, "results": test_results}

func _location_background_template(card_name: String, art: Texture2D,
		is_location_background: bool = true) -> CardData:
	var template := CardData.new()
	template.cardName = card_name
	template.addType(CardData.CardType.CREATURE)
	template._power = 2
	template._toughness = 2
	template.location_background = is_location_background
	template.cardArt = art
	return template

func _location_background_test_texture(color: Color) -> Texture2D:
	var image: Image = Image.create(2, 2, false, Image.FORMAT_RGBA8)
	image.fill(color)
	return ImageTexture.create_from_image(image)

func _location_floor_material(zone: CombatZone) -> BaseMaterial3D:
	return zone.floor_mesh.material_override as BaseMaterial3D

func _location_floor_texture(zone: CombatZone) -> Texture2D:
	var material: BaseMaterial3D = _location_floor_material(zone)
	return material.albedo_texture if material else null

func _location_layer_material(zone: CombatZone, index: int) -> BaseMaterial3D:
	return zone._background_layers[index].material_override as BaseMaterial3D

func test_location_background_fade_progress_and_art_change() -> bool:
	var zone: CombatZone = game.game_view.combat_zones[0]
	var art_a: Texture2D = _location_background_test_texture(Color.RED)
	var art_b: Texture2D = _location_background_test_texture(Color.GREEN)
	var card: CardData = game.runtime.createCardData(_location_background_template(
		"Fade progression", art_a), GameZone.e.LOCATION_1_PLAYER_CAMP, true)
	var fade: Tween = zone._background_fade
	if not assert_test_true(card != null and fade != null and zone._background_layers.size() == 2,
			"Entering a background must start a fade from the authored floor"):
		return false
	fade.pause()
	var old: BaseMaterial3D = _location_layer_material(zone, 0)
	var incoming: BaseMaterial3D = _location_layer_material(zone, 1)
	if not assert_test_true(old.albedo_texture == zone._floor_material.albedo_texture
			and incoming.albedo_texture == art_a and is_zero_approx(incoming.albedo_color.a),
			"At zero, the authored floor must cover the transparent incoming art"):
		return false
	fade.custom_step(0.175)
	if not assert_test_true(is_equal_approx(incoming.albedo_color.a, 0.5)
			and is_equal_approx(old.albedo_color.a, zone._floor_material.albedo_color.a),
			"Halfway through the cubic fade the incoming art must be half opaque"):
		return false
	card.art_changed.emit()
	if not assert_test_true(zone._background_fade == fade and fade.is_valid()
			and zone._background_layers.size() == 2 and is_equal_approx(incoming.albedo_color.a, 0.5),
			"Refreshing unchanged art must not restart or discard an active fade"):
		return false
	fade.custom_step(0.176)
	if not assert_test_true(zone._background_fade == null and zone._background_layers.is_empty()
			and not fade.is_valid() and _location_floor_texture(zone) == art_a,
			"Completion must remove the temporary layers and reveal the new floor"):
		return false
	card.cardArt = art_b
	fade = zone._background_fade
	if not assert_test_true(fade != null and zone._background_layers.size() == 2,
			"Changing the winning card's art must start another fade"):
		return false
	fade.pause()
	old = _location_layer_material(zone, 0)
	incoming = _location_layer_material(zone, 1)
	if not assert_test_true(old.albedo_texture == art_a and incoming.albedo_texture == art_b
			and is_zero_approx(incoming.albedo_color.a),
			"Art replacement must fade from the old texture to the new texture"):
		return false
	fade.custom_step(0.175)
	if not assert_test_true(is_equal_approx(incoming.albedo_color.a, 0.5),
			"Art replacement must also progress at the midpoint"):
		return false
	fade.custom_step(0.176)
	return assert_test_true(zone._background_layers.is_empty() and zone._background_fade == null
			and _location_floor_texture(zone) == art_b,
			"Art replacement must finish on the updated texture")

func test_location_background_fade_interrupt_and_zone_isolation() -> bool:
	var first_zone: CombatZone = game.game_view.combat_zones[0]
	var neighbor: CombatZone = game.game_view.combat_zones[1]
	var art_a: Texture2D = _location_background_test_texture(Color.RED)
	var art_b: Texture2D = _location_background_test_texture(Color.GREEN)
	var art_c: Texture2D = _location_background_test_texture(Color.BLUE)
	var first: CardData = game.runtime.createCardData(_location_background_template(
		"Interrupted A", art_a), GameZone.e.LOCATION_1_PLAYER_CAMP, true)
	var neighbor_card: CardData = game.runtime.createCardData(_location_background_template(
		"Independent fade", art_c), GameZone.e.LOCATION_2_PLAYER_CAMP, true)
	var first_fade: Tween = first_zone._background_fade
	var neighbor_fade: Tween = neighbor._background_fade
	if not assert_test_true(first != null and neighbor_card != null and first_fade != null
			and neighbor_fade != null, "Both locations must start independent fades"):
		return false
	first_fade.pause()
	neighbor_fade.pause()
	first_fade.custom_step(0.175)
	neighbor_fade.custom_step(0.0875)
	var retained: BaseMaterial3D = _location_layer_material(first_zone, 1)
	var retained_alpha: float = retained.albedo_color.a
	var neighbor_alpha: float = _location_layer_material(neighbor, 1).albedo_color.a
	var second: CardData = game.runtime.createCardData(_location_background_template(
		"Interrupted B", art_b), GameZone.e.LOCATION_1_OPPONENT_CAMP, false)
	var second_fade: Tween = first_zone._background_fade
	if not assert_test_true(second != null and second_fade != null and second_fade != first_fade
			and not first_fade.is_valid() and first_zone._background_layers.size() == 3
			and _location_layer_material(first_zone, 1) == retained
			and is_equal_approx(retained.albedo_color.a, retained_alpha)
			and _location_layer_material(first_zone, 2).albedo_texture == art_b
			and is_zero_approx(_location_layer_material(first_zone, 2).albedo_color.a),
			"Interrupting must preserve the visible composite and append a transparent new image"):
		return false
	second_fade.pause()
	second_fade.custom_step(0.175)
	if not assert_test_true(is_equal_approx(_location_layer_material(first_zone, 2).albedo_color.a, 0.5)
			and neighbor._background_fade == neighbor_fade and neighbor_fade.is_valid()
			and is_equal_approx(_location_layer_material(neighbor, 1).albedo_color.a, neighbor_alpha),
			"Stepping a replacement must not advance or cancel its neighbor"):
		return false
	second.cardArt = art_c
	var third_fade: Tween = first_zone._background_fade
	if not assert_test_true(third_fade != null and not second_fade.is_valid()
			and first_zone._background_layers.size() == 4
			and is_equal_approx(_location_layer_material(first_zone, 2).albedo_color.a, 0.5)
			and _location_layer_material(first_zone, 3).albedo_texture == art_c
			and is_zero_approx(_location_layer_material(first_zone, 3).albedo_color.a),
			"A second rapid interruption must retain both prior contributions"):
		return false
	third_fade.pause()
	third_fade.custom_step(0.351)
	if not assert_test_true(first_zone._background_layers.is_empty()
			and _location_floor_texture(first_zone) == art_c and neighbor_fade.is_valid(),
			"Finishing the interrupted fade must not disturb the neighbor"):
		return false
	neighbor_fade.custom_step(0.263)
	return assert_test_true(neighbor._background_layers.is_empty()
			and _location_floor_texture(neighbor) == art_c,
			"The neighbor must finish independently")

func test_location_background_fade_highlight_and_compact_uv() -> bool:
	var zone: CombatZone = game.game_view.combat_zones[0]
	var neighbor: CombatZone = game.game_view.combat_zones[1]
	var neighbor_uv: Vector3 = neighbor._floor_material.uv1_scale
	var card: CardData = game.runtime.createCardData(_location_background_template(
		"Hidden fade", _location_background_test_texture(Color.RED)),
		GameZone.e.LOCATION_1_PLAYER_CAMP, true)
	var fade: Tween = zone._background_fade
	if not assert_test_true(card != null and fade != null and zone._background_layers.size() == 2,
			"The highlight fixture must have an active fade"):
		return false
	fade.pause()
	zone.set_location_highlight(true)
	zone.set_compact(true, 0.0)
	var scale: float = CombatZone.COMPACT_WIDTH_SCALE
	for layer: MeshInstance3D in zone._background_layers:
		var material: BaseMaterial3D = layer.material_override as BaseMaterial3D
		if not assert_test_true(not layer.visible and layer.mesh == zone.floor_mesh.mesh
				and is_equal_approx(material.uv1_scale.x, scale)
				and is_equal_approx(material.uv1_offset.x, (1.0 - scale) / 2.0),
				"Hidden fade layers must share the compact mesh and centered UV crop"):
			return false
	if not assert_test_true(zone.floor_mesh.material_override == zone._highlight_floor_material
			and is_equal_approx(zone._background_floor_material.uv1_scale.x, scale)
			and neighbor._floor_material.uv1_scale == neighbor_uv,
			"Compact highlight must crop its hidden target without resizing the neighbor"):
		return false
	fade.custom_step(0.175)
	zone.set_location_highlight(false)
	if not assert_test_true(zone._background_layers.all(func(layer: MeshInstance3D) -> bool: return layer.visible)
			and is_equal_approx(_location_layer_material(zone, 1).albedo_color.a, 0.5),
			"Revealing the highlight must show the fade at its progressed opacity"):
		return false
	zone.set_compact(false, 0.0)
	for layer: MeshInstance3D in zone._background_layers:
		var material: BaseMaterial3D = layer.material_override as BaseMaterial3D
		if not assert_test_true(is_equal_approx(material.uv1_scale.x, 1.0)
				and is_zero_approx(material.uv1_offset.x),
				"Restoring full width must restore every active layer's UVs"):
			return false
	zone.set_location_highlight(true)
	fade.custom_step(0.176)
	if not assert_test_true(zone._background_layers.is_empty() and zone._background_fade == null
			and zone.floor_mesh.material_override == zone._highlight_floor_material,
			"A fade may finish behind a highlight without revealing it early"):
		return false
	zone.set_location_highlight(false)
	return assert_test_equal(_location_floor_texture(zone), card.getArt(),
			"Removing the highlight after completion must reveal the final art")

func test_location_background_fade_removal_reset_and_teardown() -> bool:
	var zone: CombatZone = game.game_view.combat_zones[0]
	var data: GameData = game.runtime.data
	var card: CardData = game.runtime.createCardData(_location_background_template(
		"Removal fade", _location_background_test_texture(Color.RED)),
		GameZone.e.LOCATION_1_PLAYER_CAMP, true)
	var fade: Tween = zone._background_fade
	if not assert_test_true(card != null and fade != null, "Removal fixture must start a fade"):
		return false
	fade.pause()
	fade.custom_step(0.175)
	var layers: Array[MeshInstance3D] = zone._background_layers.duplicate()
	data.reset_game()
	if not assert_test_true(zone._background_fade == fade and fade.is_valid()
			and zone._background_card == card and zone._background_layers.size() == 2,
			"GameData reset preserves membership and must not cancel its active background"):
		return false
	if not assert_test_true(data.remove_card_from_zone(card) and not fade.is_valid()
			and zone._background_fade == null and zone._background_layers.is_empty()
			and zone.floor_mesh.material_override == zone._floor_material
			and layers.all(func(layer: MeshInstance3D) -> bool: return not layer.visible and layer.is_queued_for_deletion()),
			"Removing the owner must cancel the fade, hide and free layers, and restore the floor"):
		return false
	var next: CardData = game.runtime.createCardData(_location_background_template(
		"Explicit reset fade", _location_background_test_texture(Color.BLUE)),
		GameZone.e.LOCATION_1_PLAYER_CAMP, true)
	fade = zone._background_fade
	if not assert_test_true(next != null and fade != null, "Reset fixture must start a fresh fade"):
		return false
	fade.pause()
	zone._reset_background()
	if not assert_test_true(not fade.is_valid() and zone._background_fade == null
			and zone._background_layers.is_empty() and zone._background_card == null
			and zone._background_cards.is_empty() and zone.floor_mesh.material_override == zone._floor_material,
			"Explicit background reset must cancel and clear all fade and ownership state"):
		return false
	var standalone: CombatZone = preload("res://Game/scenes/combat_zone.tscn").instantiate()
	game.add_child(standalone)
	standalone.bind_background_model(data, 0)
	fade = standalone._background_fade
	if not assert_test_not_null(fade, "Binding an already populated location must start a fade"):
		return false
	fade.pause()
	layers = standalone._background_layers.duplicate()
	var layer_refs: Array[WeakRef] = []
	for layer: MeshInstance3D in layers:
		layer_refs.append(weakref(layer))
	standalone.queue_free()
	await test_runner.get_tree().process_frame
	if not assert_test_true(not is_instance_valid(standalone) and not fade.is_valid()
			and layer_refs.all(func(ref: WeakRef) -> bool: return ref.get_ref() == null),
			"Zone teardown must kill its tween and free every temporary layer"):
		return false
	return assert_test_false(next.art_changed.is_connected(zone._update_background_art),
			"Reset must disconnect the former owner's art subscription")

func test_generic_x_cost_prompt_controls_and_cancellation() -> bool:
	var probe: CastingPresentationProbe = _casting_presentation_probe()
	var template: CardData = CardLoaderAL.parse_card_data(
		"Name:View X fixture\nManaCost:1X\nTypes:Creature\nPower:1\nToughness:1")
	if not assert_test_not_null(template, "The 1X view fixture must parse"):
		return false
	setPlayerGold(6)
	var card: CardData = game.createCardData(template, GameZone.e.HAND_PLAYER, true)
	if not assert_test_not_null(card, "The 1X view fixture must enter the player hand"):
		return false
	var card_view: Card = game.game_view.get_card_view(card)
	if not assert_test_not_null(card_view, "The player-hand fixture must have a rendered card"):
		return false
	if not assert_test_not_null(card_view.card_2d, "The rendered card must have its Card2D surface"):
		return false
	if not assert_test_equal(card_view.card_2d.cost_label.text, "1X",
			"The rendered card must display its printed 1X cost"):
		return false

	var cancelled_results: Array[bool] = []
	_capture_cast_result(card, GameZone.e.LOCATION_1_PLAYER_CAMP, cancelled_results)
	var ready: bool = false
	for _frame: int in range(120):
		if game.game_view.x_adjust_buttons.all(func(button: Button) -> bool: return button.visible):
			ready = true
			break
		await test_runner.get_tree().process_frame
	if not assert_test_true(ready, "Casting an X-cost card must show all four adjustment buttons"):
		game.cancelSelection()
		return false
	var view: GameView = game.game_view
	if not assert_test_equal([probe.preparations, probe.origins, card_view.get_parent()],
			[[card], [GameZone.e.HAND_PLAYER], view.get_parent()],
			"The X prompt must prepare exactly its source from hand"):
		game.cancelSelection()
		return false
	if not assert_test_equal([
			view.x_adjust_buttons.map(func(button: Button) -> String: return button.text),
			view.main_action_button.text,
			view.secondary_action_button.text,
		], [["-5", "-1", "+1", "+5"], "0", "Cancel"],
			"X selection must offer the requested increments, default to zero, and expose validation and cancellation"):
		return false
	view.secondary_action_button.pressed.emit()
	for _frame: int in range(120):
		if not cancelled_results.is_empty():
			break
		await test_runner.get_tree().process_frame
	if not assert_test_equal([
			cancelled_results, card.current_zone, game.game_data.player_gold.getValue(),
			view.x_adjust_buttons.any(func(button: Button) -> bool: return button.visible),
			game.interactions.is_busy(),
		], [[false], GameZone.e.HAND_PLAYER, 6, false, false],
			"Cancellation must leave the card and gold unchanged and clean up the X prompt; got %s" % str([
				cancelled_results, card.current_zone, game.game_data.player_gold.getValue(),
				view.x_adjust_buttons.any(func(button: Button) -> bool: return button.visible),
				game.interactions.is_busy(),
			])):
		return false

	var cast_results: Array[bool] = []
	_capture_cast_result(card, GameZone.e.LOCATION_1_PLAYER_CAMP, cast_results)
	ready = false
	for _frame: int in range(120):
		if view.x_adjust_buttons.all(func(button: Button) -> bool: return button.visible):
			ready = true
			break
		await test_runner.get_tree().process_frame
	if not assert_test_true(ready, "A subsequent cast must open a fresh X prompt"):
		game.cancelSelection()
		return false
	if not assert_test_equal(view.main_action_button.text, "0", "A fresh X selection must start at zero"):
		return false
	view.x_adjust_buttons[0].pressed.emit()
	view.x_adjust_buttons[1].pressed.emit()
	if not assert_test_equal(view.main_action_button.text, "0", "Negative adjustments must clamp at zero"):
		return false
	view.x_adjust_buttons[3].pressed.emit()
	if not assert_test_equal(view.main_action_button.text, "5", "+5 must update the validation button's displayed value"):
		return false
	view.x_adjust_buttons[2].pressed.emit()
	if not assert_test_equal(view.main_action_button.text, "5", "Positive adjustments must clamp at the affordable maximum"):
		return false
	view.x_adjust_buttons[1].pressed.emit()
	if not assert_test_equal(view.main_action_button.text, "4", "-1 must decrement the displayed value"):
		return false
	view.x_adjust_buttons[2].pressed.emit()
	view.x_adjust_buttons[0].pressed.emit()
	view.x_adjust_buttons[1].pressed.emit()
	view.x_adjust_buttons[2].pressed.emit()
	if not assert_test_equal(view.main_action_button.text, "1", "Each increment and decrement must update the value consistently"):
		return false
	view.x_adjust_buttons[3].pressed.emit()
	if not assert_test_equal(view.main_action_button.text, "5", "The final +5 value must be visible before validation"):
		return false
	view.main_action_button.pressed.emit()
	for _frame: int in range(120):
		if not cast_results.is_empty():
			break
		await test_runner.get_tree().process_frame
	if not assert_test_equal([
			cast_results, card.current_zone, game.game_data.player_gold.getValue(),
			view.x_adjust_buttons.any(func(button: Button) -> bool: return button.visible),
			game.interactions.is_busy(),
		], [[true], GameZone.e.BATTLEFIELD_PLAYER_1, 0, false, false],
			"Confirming the displayed X must pay 1+X and release the prompt controls"):
		return false
	return true

func test_ritualist_minimum_x_prompt_and_selection() -> bool:
	var template: CardData = get_test_card_template("Grave powered Ritualist")
	if not assert_test_not_null(template, "The Ritualist fixture must parse"):
		return false
	setPlayerGold(3)
	var card: CardData = game.createCardData(template, GameZone.e.HAND_PLAYER, true)
	for _index: int in range(5):
		createCardFromName("Goblin", GameZone.e.GRAVEYARD_PLAYER)
	var view: GameView = game.game_view
	var results: Array[bool] = []
	_capture_cast_result(card, GameZone.e.LOCATION_2_PLAYER_CAMP, results)
	var ready: bool = false
	for _frame: int in range(120):
		if view.x_adjust_buttons.all(func(button: Button) -> bool: return button.visible):
			ready = true
			break
		await test_runner.get_tree().process_frame
	if not assert_test_true(ready, "A payable Ritualist must show the X prompt"):
		game.cancelSelection()
		return false
	view.x_adjust_buttons[0].pressed.emit()
	view.x_adjust_buttons[1].pressed.emit()
	if not assert_test_equal(view.main_action_button.text, "1",
			"The prompt starts at MinX and both negative adjustments clamp there"):
		game.cancelSelection()
		return false
	view.x_adjust_buttons[3].pressed.emit()
	if not assert_test_equal(view.main_action_button.text, "1",
			"Five recyclable cards cap the choice at X=1 even with more gold"):
		game.cancelSelection()
		return false
	view.main_action_button.pressed.emit()
	for _frame: int in range(120):
		if not results.is_empty():
			break
		await test_runner.get_tree().process_frame
	if not assert_test_equal([results, card.power, card.toughness, card.current_zone,
			game.game_data.player_gold.value, game.game_data.get_cards_in_zone(GameZone.e.GRAVEYARD_PLAYER).size(),
			game.game_data.get_cards_in_zone(GameZone.e.EXILE_PLAYER).size(),
			view.x_adjust_buttons.any(func(button: Button) -> bool: return button.visible),
			game.interactions.is_busy()],
			[[true], 2, 2, GameZone.e.BATTLEFIELD_PLAYER_2, 2, 0, 5, false, false],
			"Confirming the minimum casts the real card, pays both costs, and closes the prompt"):
		return false
	for _index: int in range(10):
		createCardFromName("Goblin", GameZone.e.GRAVEYARD_PLAYER)
	var second: CardData = game.createCardData(template, GameZone.e.HAND_PLAYER, true)
	var second_results: Array[bool] = []
	_capture_cast_result(second, GameZone.e.LOCATION_3_PLAYER_CAMP, second_results)
	ready = false
	for _frame: int in range(120):
		if view.x_adjust_buttons.all(func(button: Button) -> bool: return button.visible):
			ready = true
			break
		await test_runner.get_tree().process_frame
	if not assert_test_true(ready, "Another Ritualist must open a fresh X prompt"):
		game.cancelSelection()
		return false
	view.x_adjust_buttons[3].pressed.emit()
	if not assert_test_equal(view.main_action_button.text, "2", "The prompt may select above the minimum"):
		game.cancelSelection()
		return false
	view.main_action_button.pressed.emit()
	for _frame: int in range(120):
		if not second_results.is_empty():
			break
		await test_runner.get_tree().process_frame
	return assert_test_equal([second_results, second.power, second.toughness,
			second.current_zone, game.game_data.player_gold.value,
			game.game_data.get_cards_in_zone(GameZone.e.GRAVEYARD_PLAYER).size(),
			game.game_data.get_cards_in_zone(GameZone.e.EXILE_PLAYER).size(), game.interactions.is_busy()],
			[[true], 4, 4, GameZone.e.BATTLEFIELD_PLAYER_3, 0, 0, 15, false],
			"Selecting X=2 in the prompt pays its full gold and Recycle costs")

# === VIEW TESTS (Animation and visual feedback tests) ===

func test_location_background_tracks_real_runtime_transitions_and_reset() -> bool:
	var runtime: MatchRuntime = game.runtime
	var zones: Array[CombatZone] = game.game_view.combat_zones
	if not assert_test_equal(zones.size(), 3, "The GameView must expose all three actual CombatZones"):
		return false
	var first_zone: CombatZone = zones[0]
	var second_zone: CombatZone = zones[1]
	var third_zone: CombatZone = zones[2]
	var original_materials: Array[BaseMaterial3D] = [
		first_zone._floor_material, second_zone._floor_material, third_zone._floor_material,
	]
	var original_textures: Array[Texture2D] = [
		first_zone._floor_material.albedo_texture,
		second_zone._floor_material.albedo_texture,
		third_zone._floor_material.albedo_texture,
	]

	# Explicitly omit art so this exercises the standard CardData placeholder.
	var graveyard_template: CardData = get_test_card_template("Graveyard")
	graveyard_template.cardArt = null
	var graveyard: CardData = runtime.createCardData(graveyard_template,
		GameZone.e.LOCATION_1_PLAYER_CAMP, true)
	if not assert_test_true(graveyard != null and graveyard.cardArt == null
			and graveyard.location_background
			and _location_floor_texture(first_zone) == graveyard.getArt()
			and _location_floor_material(first_zone) != original_materials[0],
			"Directly creating the Graveyard fixture must show getArt()'s placeholder on only its location"):
		return false
	var ordinary_template: CardData = _location_background_template("Ordinary no-background",
		_location_background_test_texture(Color.BLUE), false)
	var ordinary: CardData = runtime.createCardData(ordinary_template,
		GameZone.e.LOCATION_3_PLAYER_CAMP, true)
	if not assert_test_true(ordinary != null and not ordinary.location_background
			and _location_floor_material(third_zone) == original_materials[2]
			and _location_floor_texture(third_zone) == original_textures[2],
			"An ordinary card's art must not replace another location's original floor"):
		return false

	var art_a: Texture2D = _location_background_test_texture(Color.RED)
	var art_b: Texture2D = _location_background_test_texture(Color.GREEN)
	var first: CardData = runtime.createCardData(
		_location_background_template("Background A", art_a), GameZone.e.LOCATION_1_PLAYER_CAMP, true)
	var second: CardData = runtime.createCardData(
		_location_background_template("Background B", art_b), GameZone.e.LOCATION_1_OPPONENT_CAMP, false)
	if not assert_test_true(first != null and second != null
			and _location_floor_texture(first_zone) == art_b
			and _location_floor_material(second_zone) == original_materials[1],
			"The latest qualifying entry must win only at its actual location"):
		return false
	graveyard.cardArt = _location_background_test_texture(Color.YELLOW)
	if not assert_test_equal(_location_floor_texture(first_zone), art_b,
			"Updating an overwritten nonwinner must not reclaim the floor"):
		return false
	var updated_winner_art: Texture2D = _location_background_test_texture(Color.CYAN)
	second.cardArt = updated_winner_art
	if not assert_test_equal(_location_floor_texture(first_zone), updated_winner_art,
			"Changing the current owner's art must refresh its floor image"):
		return false
	if not assert_test_true(await runtime.execute_move_card(graveyard, GameZone.e.HAND_PLAYER,
			GameZone.e.LOCATION_1_PLAYER_CAMP)
			and _location_floor_texture(first_zone) == updated_winner_art,
			"A nonwinning card leaving play must not clear the current owner's override"):
		return false
	if not assert_test_true(await runtime.execute_move_card(second, GameZone.e.HAND_COMMANDER,
			GameZone.e.LOCATION_1_OPPONENT_CAMP)
			and _location_floor_material(first_zone) == original_materials[0]
			and _location_floor_texture(first_zone) == original_textures[0],
			"Leaving as winner must restore the authored floor without resurrecting an overwritten card"):
		return false

	var identical_art: Texture2D = _location_background_test_texture(Color.PURPLE)
	var identical_first: CardData = runtime.createCardData(_location_background_template(
		"Identical background A", identical_art), GameZone.e.LOCATION_1_PLAYER_CAMP, true)
	var identical_second: CardData = runtime.createCardData(_location_background_template(
		"Identical background B", identical_art), GameZone.e.LOCATION_1_OPPONENT_CAMP, false)
	if not assert_test_true(identical_first != null and identical_second != null
			and _location_floor_texture(first_zone) == identical_art,
			"Later entry must own the override even when two cards share one texture"):
		return false
	if not assert_test_true(await runtime.execute_move_card(identical_second, GameZone.e.HAND_COMMANDER,
			GameZone.e.LOCATION_1_OPPONENT_CAMP)
			and _location_floor_material(first_zone) == original_materials[0]
			and _location_floor_texture(first_zone) == original_textures[0],
			"An identical-texture contender leaving must restore the original, not the earlier card's art"):
		return false

	var moving_art: Texture2D = _location_background_test_texture(Color.ORANGE)
	var moving: CardData = runtime.createCardData(_location_background_template(
		"Moving background", moving_art), GameZone.e.LOCATION_1_PLAYER_CAMP, true)
	var independent_art: Texture2D = _location_background_test_texture(Color.BROWN)
	var independent: CardData = runtime.createCardData(_location_background_template(
		"Independent background", independent_art), GameZone.e.LOCATION_3_PLAYER_CAMP, true)
	if not assert_test_true(moving != null and independent != null
			and _location_floor_texture(first_zone) == moving_art
			and _location_floor_texture(third_zone) == independent_art,
			"Two locations must maintain independent current background owners"):
		return false
	if not assert_test_true(await runtime.execute_move_card(moving,
			GameZone.battlefield_zone_for(1, true), GameZone.battlefield_zone_for(0, true))
			and _location_floor_material(first_zone) == original_materials[0]
			and _location_floor_texture(second_zone) == moving_art
			and _location_floor_texture(third_zone) == independent_art,
			"Cross-location battlefield movement must clear the old owner, set the new one, and isolate neighbors"):
		return false
	var moved_art: Texture2D = _location_background_test_texture(Color.DEEP_SKY_BLUE)
	moving.cardArt = moved_art
	if not assert_test_equal(_location_floor_texture(second_zone), moved_art,
			"The new location must refresh the moved card's current art"):
		return false
	if not assert_test_true(runtime.data.remove_card_from_zone(moving)
			and _location_floor_material(second_zone) == original_materials[1]
			and _location_floor_texture(second_zone) == original_textures[1],
			"Raw model removal must clear the current override"):
		return false

	# Reset is not a membership reset: ownership and its subscription must
	# persist until this still-in-play card actually leaves its location.
	if not assert_test_true(independent in runtime.data.get_cards_in_zone(GameZone.e.LOCATION_3_PLAYER_CAMP),
			"The reset fixture must still be a member of its location"):
		return false
	runtime.data.reset_game()
	if not assert_test_true(independent in runtime.data.get_cards_in_zone(GameZone.e.LOCATION_3_PLAYER_CAMP)
			and _location_floor_texture(third_zone) == independent_art
			and _location_floor_material(third_zone) != original_materials[2],
			"GameData.reset_game() must preserve the background override while the card remains in play"):
		return false
	if not assert_test_true(await runtime.execute_move_card(independent, GameZone.e.HAND_PLAYER,
			GameZone.e.LOCATION_3_PLAYER_CAMP)
			and _location_floor_material(third_zone) == original_materials[2]
			and _location_floor_texture(third_zone) == original_textures[2],
			"The retained owner must remain tracked across reset and restore the floor when it later leaves"):
		return false
	return assert_test_true(identical_first in runtime.data.get_cards_in_zone(GameZone.e.LOCATION_1_PLAYER_CAMP),
		"Reset must leave unrelated card membership intact as well")

func test_location_background_material_highlight_and_compact_isolation() -> bool:
	var runtime: MatchRuntime = game.runtime
	var zones: Array[CombatZone] = game.game_view.combat_zones
	var first_zone: CombatZone = zones[0]
	var second_zone: CombatZone = zones[1]
	var first_original: BaseMaterial3D = first_zone._floor_material
	var second_original: BaseMaterial3D = second_zone._floor_material
	var first_art: Texture2D = _location_background_test_texture(Color.RED)
	var second_art: Texture2D = _location_background_test_texture(Color.GREEN)
	var first: CardData = runtime.createCardData(_location_background_template(
		"Highlight isolation background", first_art), GameZone.e.LOCATION_1_PLAYER_CAMP, true)
	var second: CardData = runtime.createCardData(_location_background_template(
		"Neighbor background", second_art), GameZone.e.LOCATION_2_PLAYER_CAMP, true)
	if not assert_test_true(first != null and second != null
			and first_zone._background_floor_material != second_zone._background_floor_material
			and first_zone._background_floor_material != first_original
			and second_zone._background_floor_material != second_original,
			"Location background materials must be isolated from each other and authored materials"):
		return false

	first_zone.set_location_highlight(true)
	if not assert_test_true(first_zone.floor_mesh.material_override == first_zone._highlight_floor_material
			and first_zone._highlight_floor_material.albedo_texture != first_art
			and first_zone._background_floor_material.albedo_texture == first_art
			and _location_floor_texture(second_zone) == second_art,
			"Highlighting must isolate the highlight material without mutating either background texture"):
		return false
	var refreshed_art: Texture2D = _location_background_test_texture(Color.CYAN)
	first.cardArt = refreshed_art
	if not assert_test_true(first_zone.floor_mesh.material_override == first_zone._highlight_floor_material
			and first_zone._background_floor_material.albedo_texture == refreshed_art,
			"An art refresh while highlighted must update the hidden background material only"):
		return false
	first_zone.set_location_highlight(false)
	if not assert_test_equal(_location_floor_texture(first_zone), refreshed_art,
			"Removing the highlight must reveal the refreshed card art"):
		return false

	var base_width: float = first_zone._base_mesh_size.x
	first_zone.set_compact(true, 0.0)
	if not assert_test_true(is_equal_approx((first_zone.floor_mesh.mesh as QuadMesh).size.x,
			base_width * CombatZone.COMPACT_WIDTH_SCALE)
			and _location_floor_texture(first_zone) == refreshed_art,
			"Compact sizing must retain the correct image while cropping the actual location floor"):
		return false
	first_zone.set_compact(false, 0.0)
	return assert_test_true(is_equal_approx((first_zone.floor_mesh.mesh as QuadMesh).size.x, base_width)
			and _location_floor_texture(first_zone) == refreshed_art
			and _location_floor_texture(second_zone) == second_art,
			"Restoring full width must retain both independent location textures")

func test_for_those_who_come_after_scene_shows_only_repeat_effect_reminder() -> bool:
	var runtime: MatchRuntime = game.runtime
	runtime.data.player_gold.value = 5
	var spell: CardData = runtime.createCardData(
		get_test_card_template("For those who come after"), GameZone.e.HAND_PLAYER, true)
	if not assert_test_not_null(spell, "The test-owned spell must enter the player's hand"):
		return false
	spell.cardArt = load("res://Assets/CardArts/For those who come after.png") as Texture2D
	if not assert_test_true(await runtime.tryPlayCard(spell, GameZone.e.LOCATION_1_PLAYER_CAMP),
			"The spell must cast at the rendered location"):
		return false
	await test_runner.get_tree().process_frame
	var zone: CombatZone = game.game_view.combat_zones[0]
	var location: CombatLocationData = runtime.data.get_combat_location(0)
	if not assert_test_equal([location.lingering_effects.size(), zone._lingering_cards.size()],
			[1, 1], "Only the repeated death effect should create a visible Lingering card"):
		return false
	var reminder: String = "Until the end of turn, whenever a creature you control at this location dies, create a Punglynd Child at this location."
	var displayed: Card = zone._lingering_cards[0]
	var camp: GridContainer3D = zone.ally_camp if displayed.cardData.playerControlled else zone.opponent_camp
	var positions: Dictionary[Card, Vector3] = camp.get_card_positions()
	if not assert_test_true(displayed.get_parent() == camp.card_views and displayed.is_small
			and positions.has(displayed) and displayed.position.is_equal_approx(positions[displayed]),
			"The Lingering card must use the back camp grid and small-card presentation"):
		return false
	if not assert_test_true(spell.cardArt != null and displayed.cardData.cardArt == spell.cardArt
			and displayed.cardData.cardName == spell.cardName and not displayed.cardData.is_facedown
			and displayed.card_2d.visible and game.player_control._can_preview_card(displayed)
			and displayed.cardData.text_box == reminder
			and displayed.cardData.text_box_small == reminder
			and not displayed.cardData.text_box.contains("At the end of turn")
			and displayed.card_2d.format_text_with_keywords(displayed.cardData) == reminder,
			"The face-up preview must retain the spell's name and art and show only the repeat-effect reminder"):
		return false
	await test_runner.get_tree().physics_frame
	var screen_position: Vector2 = game.player_control.camera.unproject_position(displayed.global_position)
	if not assert_test_true(game.player_control._lingering_card_at_screen_position(screen_position) == displayed
			and game.player_control.getObjectAtScreenPosition(screen_position, Card) != displayed,
			"The reminder must be inspectable without becoming a selectable permanent"):
		return false
	return true

func test_capture_keeps_default_lingering_visible_but_removes_wrath() -> bool:
	var runtime: MatchRuntime = game.runtime
	var wrath_location: CombatLocationData = runtime.data.get_combat_location(0)
	wrath_location.base_danger.value = 5
	for index: int in range(4):
		var creature: CardData = CardData.new()
		creature.cardName = "Capture policy creature %d" % index
		creature.addType(CardData.CardType.CREATURE)
		creature._power = 1
		creature._toughness = 1
		runtime.createCardData(creature, GameZone.e.LOCATION_1_PLAYER_CAMP, true)
	runtime.data.encounter_deck_list.general_deck = DeckList.new([
		get_test_card_template("Wrath of Above")])
	for lieutenant: LieutenantData in runtime.data.lieutenant_datas:
		lieutenant.gold.setValue(3)
	await runtime.opponent_ai._execute_general_responses()
	var wrath: CardData = wrath_location.lingering_effects[0] \
		if not wrath_location.lingering_effects.is_empty() else null
	if not assert_test_not_null(wrath, "The qualifying General response must place Wrath at the location"):
		return false
	var hand: CardData = runtime.createCardData(get_test_card_template("Necromancer's Hand"),
		GameZone.e.HAND_AGGRO, false)
	if not assert_test_not_null(hand, "The Hand fixture must enter the Lieutenant's hand"):
		return false
	if not assert_test_true(await runtime.tryPlayCard(hand, GameZone.e.COMBAT_OPPONENT_2, null, false),
			"The Hand must cast through the ordinary coordinator"):
		return false
	var hand_location: CombatLocationData = runtime.data.get_combat_location(1)
	if not assert_test_true(hand_location.lingering_effects.size() == 1 and hand_location.lingering_effects[0] != hand,
			"Necromancer's Hand must create a separate display at its selected location before capture"):
		return false
	var hand_reminder: CardData = hand_location.lingering_effects[0]
	await runtime.outcomes.capture(0, true)
	await runtime.outcomes.capture(1, true)
	await test_runner.get_tree().process_frame
	var wrath_view: CombatZone = game.game_view.combat_zones[0]
	var hand_view: CombatZone = game.game_view.combat_zones[1]
	if not assert_test_true(wrath not in wrath_location.lingering_effects
			and hand_reminder in hand_location.lingering_effects
			and wrath_view._lingering_cards.is_empty()
			and hand_view._lingering_cards.size() == 1,
			"Capture removes Wrath by its explicit opt-in but retains default Lingering effects in the scene"):
		return false
	var hand_display: Card = hand_view._lingering_cards[0]
	var opponent_camp_positions: Dictionary[Card, Vector3] = hand_view.opponent_camp.get_card_positions()
	if not assert_test_true(hand_display.get_parent() == hand_view.opponent_camp.card_views
			and hand_display.is_small and opponent_camp_positions.has(hand_display)
			and hand_display.position.is_equal_approx(opponent_camp_positions[hand_display]),
			"Opponent Lingering cards must use the same back-row placement as other permanents"):
		return false
	return true

func test_graveyard_card_counts_follow_zone_contents() -> bool:
	var data: GameData = game.game_data
	var player: Graveyard = game.game_view.get_graveyard(true)
	var opponent: Graveyard = game.game_view.get_graveyard(false)
	var player_count: int = data.get_cards_in_zone(GameZone.e.GRAVEYARD_PLAYER).size()
	var opponent_count: int = data.get_cards_in_zone(GameZone.e.GRAVEYARD_OPPONENT).size()
	if not assert_test_equal([player.card_count.text, opponent.card_count.text],
			[str(player_count), str(opponent_count)], "Both graveyard labels must start with their current counts"):
		return false
	var card: CardData = _graveyard_view_creature("Graveyard count fixture", GameZone.e.GRAVEYARD_PLAYER, true)
	if not assert_test_equal([player.card_count.text, opponent.card_count.text],
			[str(player_count + 1), str(opponent_count)], "Creating a card updates only its graveyard's count"):
		return false
	if not assert_test_true(await game.runtime.execute_move_card(card, GameZone.e.GRAVEYARD_OPPONENT),
			"The synthetic card must transfer to the other graveyard"):
		return false
	if not assert_test_equal([player.card_count.text, opponent.card_count.text],
			[str(player_count), str(opponent_count + 1)], "A transfer updates both graveyard labels"):
		return false
	if not assert_test_true(data.remove_card_from_zone(card), "The synthetic card must leave its graveyard"):
		return false
	return assert_test_equal([player.card_count.text, opponent.card_count.text],
		[str(player_count), str(opponent_count)], "Removing a card restores the original graveyard counts")

func test_graveyard_tracked_exiles_stay_out_of_graveyard_views() -> bool:
	var runtime: MatchRuntime = game.runtime
	var graveyard_template: CardData = get_test_card_template("Graveyard")
	var player_source: CardData = runtime.createCardData(graveyard_template,
		GameZone.e.LOCATION_1_PLAYER_CAMP, true)
	var opponent_source: CardData = runtime.createCardData(graveyard_template,
		GameZone.e.LOCATION_2_OPPONENT_CAMP, false)
	var player_tracked: CardData = await _create_view_graveyard_card(runtime, player_source,
		GameZone.e.GRAVEYARD_PLAYER)
	var opponent_tracked: CardData = await _create_view_graveyard_card(runtime, opponent_source,
		GameZone.e.GRAVEYARD_OPPONENT)
	if not assert_test_true(player_tracked != null and opponent_tracked != null,
			"Both controller-discard creations must produce cards"):
		return false
	await runtime.resolve_queue()
	var player_ordinary: CardData = _graveyard_view_creature("Ordinary player discard card",
		GameZone.e.GRAVEYARD_PLAYER, true)
	var opponent_ordinary: CardData = _graveyard_view_creature("Ordinary opponent discard card",
		GameZone.e.GRAVEYARD_OPPONENT, false)
	if not assert_test_equal([
			player_tracked.current_zone, opponent_tracked.current_zone,
			runtime.data.resolve_display_value(player_source, {"Query": "TrackedExileCount"}),
			runtime.data.resolve_display_value(opponent_source, {"Query": "TrackedExileCount"}),
			game.game_view.get_graveyard(true).card_count.text,
			game.game_view.get_graveyard(false).card_count.text,
		], [GameZone.e.EXILE_PLAYER, GameZone.e.EXILE_OPPONENT, "1", "1", "1", "1"],
			"Each Graveyard must move its creation into controller exile and display one tracked exile"):
		return false
	if not assert_test_true(player_tracked in runtime.data.get_cards_in_zone(GameZone.e.EXILE_PLAYER)
			and opponent_tracked in runtime.data.get_cards_in_zone(GameZone.e.EXILE_OPPONENT)
			and player_tracked not in runtime.data.get_cards_in_zone(GameZone.e.GRAVEYARD_PLAYER)
			and opponent_tracked not in runtime.data.get_cards_in_zone(GameZone.e.GRAVEYARD_OPPONENT),
			"Tracked cards must physically occupy exile, not the ordinary graveyard zones"):
		return false
	await test_runner.get_tree().process_frame
	var player_source_view: Card = game.game_view.get_card_view(player_source)
	var opponent_source_view: Card = game.game_view.get_card_view(opponent_source)
	if not assert_test_true(is_instance_valid(player_source_view) and player_source_view.is_small
			and is_instance_valid(opponent_source_view) and opponent_source_view.is_small,
			"Both Graveyard permanents must remain in their normal battlefield views"):
		return false
	game.game_view.show_container_visualizer(game.game_view.get_graveyard(true))
	await test_runner.get_tree().process_frame
	var player_viewer_cards: Array[CardData] = []
	for child: Node in game.game_view.container_visualizer.h_box_container.get_children():
		if child is Card2D and not child.is_queued_for_deletion():
			player_viewer_cards.append((child as Card2D).cardData)
	game.game_view.hide_container_visualizer()
	if not assert_test_equal(player_viewer_cards, [player_ordinary],
			"The player graveyard viewer must show natural discard only, not a tracked exile"):
		return false
	game.game_view.show_container_visualizer(game.game_view.get_graveyard(false))
	await test_runner.get_tree().process_frame
	var opponent_viewer_cards: Array[CardData] = []
	for child: Node in game.game_view.container_visualizer.h_box_container.get_children():
		if child is Card2D and not child.is_queued_for_deletion():
			opponent_viewer_cards.append((child as Card2D).cardData)
	game.game_view.hide_container_visualizer()
	return assert_test_equal(opponent_viewer_cards, [opponent_ordinary],
		"The opponent graveyard viewer must also show only natural discard")

func test_graveyard_display_count_refreshes_on_events_in_small_card_and_popup() -> bool:
	var runtime: MatchRuntime = game.runtime
	var graveyard_template: CardData = get_test_card_template("Graveyard")
	var source: CardData = runtime.createCardData(graveyard_template,
		GameZone.e.LOCATION_1_PLAYER_CAMP, true)
	source.text_box_small = "Compact graveyard text"
	source.is_facedown = false
	await test_runner.get_tree().process_frame
	await test_runner.get_tree().process_frame
	var source_view: Card = game.game_view.get_card_view(source)
	if not assert_test_not_null(source_view, "The Graveyard must have a small battlefield card view"):
		return false
	var small_card: Card2D = source_view.card_2d
	var popup: CardPopupManager = game.player_control.card_popup_manager
	popup.show_card_popup(source_view)
	var popup_card: Card2D = popup.card_in_popup
	await test_runner.get_tree().process_frame
	if not assert_test_false(_card2d_declares_process_polling(small_card),
			"Display-value cards must not use a per-frame _process polling callback"):
		return false
	if not assert_test_not_null(popup_card, "Opening the popup must create a popup Card2D"):
		return false
	if not _assert_display_state(small_card, popup_card, "GY 0", "GY 0", false, false,
			"initial zero tracked-exile count"):
		return false
	small_card.text_display_context = Card2D.TextDisplayContext.COMPACT_HAND
	small_card.update_display()
	if not assert_test_true(small_card.small_text_background.visible
			and small_card.small_text_label.text.contains("Compact graveyard text")
			and small_card._display_value_panel.visible
			and small_card._display_value_label.text == "GY 0",
			"Compact rules text and the tracked-exile badge must display together"):
		return false
	small_card.text_display_context = Card2D.TextDisplayContext.COMPACT_PLAY
	small_card.update_display()
	if not assert_test_false(small_card.small_text_background.visible,
			"Compact rules text must remain hidden in play"):
		return false

	var tracked: CardData = await _create_view_graveyard_card(runtime, source,
		GameZone.e.GRAVEYARD_PLAYER)
	if not assert_test_not_null(tracked, "A new controller-discard card must be created"):
		return false
	await runtime.resolve_queue()
	if not assert_test_equal(_tracked_exile_display(runtime, source), "1",
			"The triggered movement must add one tracked exile"):
		return false
	if not _assert_display_state(small_card, popup_card, "GY 0", "GY 0", true, true,
			"tracked add before deferred refresh"):
		return false
	await test_runner.get_tree().process_frame
	if not _assert_display_state(small_card, popup_card, "GY 1", "GY 1", false, false,
			"tracked add after deferred refresh"):
		return false
	if not assert_test_equal(tracked.current_zone, GameZone.e.EXILE_PLAYER,
			"The display counter must represent a card physically in exile"):
		return false

	var recycled: OperationResult = await EffectFactory.execute_effect(
		EffectType.Type.RECYCLE, {
			"Num": 1, "eventOwner": Effect.GameEventScript.Owner.PLAYER,
		}, source, runtime)
	if not assert_test_true(recycled.success and recycled.affected_cards == [tracked]
			and tracked.current_zone == GameZone.e.EXILE_PLAYER
			and _tracked_exile_display(runtime, source) == "0",
			"Recycling a tracked exile must untrack it without moving it from exile"):
		return false
	if not _assert_display_state(small_card, popup_card, "GY 1", "GY 1", true, true,
			"tracked removal before deferred refresh"):
		return false
	await test_runner.get_tree().process_frame
	if not _assert_display_state(small_card, popup_card, "GY 0", "GY 0", false, false,
			"tracked removal after deferred refresh"):
		return false

	popup.hide_popup()
	await test_runner.get_tree().process_frame
	source.is_facedown = true
	popup.show_card_popup(source_view)
	var hidden_popup_card: Card2D = popup.card_in_popup
	await test_runner.get_tree().process_frame
	await test_runner.get_tree().process_frame
	var badge_leaks: bool = is_instance_valid(hidden_popup_card) \
		and is_instance_valid(hidden_popup_card._display_value_panel) \
		and hidden_popup_card._display_value_panel.is_visible_in_tree()
	popup.hide_popup()
	source.is_facedown = false
	return assert_test_false(badge_leaks,
		"Hiding a face-down popup's Background must also hide its display-value badge")

func test_ritualist_dynamic_stats_refresh_in_rendered_card_views() -> bool:
	var runtime: MatchRuntime = game.runtime
	var ritualist_template: CardData = CardLoaderAL.parse_card_data(
		"Name:Grave powered Ritualist\nManaCost:5\nPower:0\nToughness:0\nTypes:Creature Human Ritualist\n" +
		"S:AB$ SetBaseStats | Zone$ Graveyard.Controller | CountValid$ Creature")
	_graveyard_view_creature("Rendered Ritualist first grave creature",
		GameZone.e.GRAVEYARD_PLAYER, true)
	_graveyard_view_creature("Rendered Ritualist second grave creature",
		GameZone.e.GRAVEYARD_PLAYER, true)
	var ritualist: CardData = runtime.createCardData(ritualist_template,
		GameZone.e.LOCATION_1_PLAYER_CAMP, true)
	ritualist.is_facedown = false
	ritualist.dirty_data.emit()
	await test_runner.get_tree().process_frame
	await test_runner.get_tree().process_frame
	var card_view: Card = game.game_view.get_card_view(ritualist)
	if not assert_test_not_null(card_view, "The SetBaseStats fixture must have its rendered Card view"):
		return false
	var popup: CardPopupManager = game.player_control.card_popup_manager
	popup.show_card_popup(card_view)
	var rendered_card: Card2D = popup.card_in_popup
	if not assert_test_not_null(rendered_card, "The Ritualist popup must have an actual Card2D"):
		return false
	await test_runner.get_tree().process_frame
	var initial_rendered_stats: Array[String] = [
		card_view.power_value.text, card_view.life_value.text,
		rendered_card.power_label.text, rendered_card.toughness_label.text,
	]

	_graveyard_view_creature("Rendered Ritualist third grave creature",
		GameZone.e.GRAVEYARD_PLAYER, true)
	await test_runner.get_tree().process_frame
	await test_runner.get_tree().process_frame
	var refreshed_rendered_stats: Array[String] = [
		card_view.power_value.text, card_view.life_value.text,
		rendered_card.power_label.text, rendered_card.toughness_label.text,
	]
	var base_colors: Array[Color] = [
		card_view.power_value.modulate,
		rendered_card.power_label.get_theme_color("font_color"),
		rendered_card.toughness_label.get_theme_color("font_color"),
	]
	CardModifier.modify_card(ritualist, "power_boost", {"amount": 2}, "EndOfTurn")
	await test_runner.get_tree().process_frame
	var boosted_power: Array = [
		card_view.power_value.text, rendered_card.power_label.text,
		card_view.power_value.modulate, rendered_card.power_label.get_theme_color("font_color"),
	]
	popup.hide_popup()
	if not assert_test_equal([initial_rendered_stats, refreshed_rendered_stats],
		[["2", "2", "2", "2"], ["3", "3", "3", "3"]],
		"Rendered Card and Card2D stats must initialize and refresh; observed %s" % str([
			initial_rendered_stats, refreshed_rendered_stats])):
		return false
	if not assert_test_equal(base_colors, [Color.WHITE, Color.WHITE, Color.WHITE],
			"Computed base stats must not be displayed as bonuses"):
		return false
	return assert_test_equal(boosted_power, ["5", "5", Color.GREEN, Color.GREEN],
		"A power bonus on the computed base must be displayed as a bonus")

func test_graveyard_selection_offers_ordinary_and_tracked_exile_cards() -> bool:
	var runtime: MatchRuntime = game.runtime
	var graveyard_template: CardData = get_test_card_template("Graveyard")
	var source: CardData = runtime.createCardData(graveyard_template,
		GameZone.e.LOCATION_1_OPPONENT_CAMP, false)
	var ordinary: CardData = _graveyard_view_creature("Ordinary selectable discard",
		GameZone.e.GRAVEYARD_OPPONENT, false)
	var tracked: CardData = await _create_view_graveyard_card(runtime, source,
		GameZone.e.GRAVEYARD_OPPONENT)
	var unrelated_exile: CardData = _graveyard_view_creature("Untracked exile",
		GameZone.e.EXILE_OPPONENT, false)
	if not assert_test_not_null(tracked, "The controller-discard card must be created"):
		return false
	await runtime.resolve_queue()
	var logical_pool: Array[CardData] = runtime.data.get_cards_for_effect(
		GameZone.e.GRAVEYARD_OPPONENT, source)
	if not assert_test_true(ordinary in logical_pool and tracked in logical_pool
			and unrelated_exile not in logical_pool
			and tracked.current_zone == GameZone.e.EXILE_OPPONENT,
			"Same-location effects must see natural discard and tracked exile, but not unrelated exile"):
		return false
	await test_runner.get_tree().process_frame

	var results: Array = []
	_run_managed_selection(results, SelectionRequest.new().with_pool(logical_pool).with_count(1))
	if not await waitForSelectionStart(30):
		return false
	await test_runner.get_tree().process_frame
	var visualizer: CardContainerVizualizer = game.selection_manager.container_visualizer
	if not assert_test_true(game.selection_manager.using_visualizer and visualizer.visible,
			"A logical graveyard pool containing a tracked exile must open the selection visualizer"):
		game.cancelSelection()
		return false
	var shown: Dictionary = {}
	for child: Node in visualizer.h_box_container.get_children():
		if child is Card2D and not child.is_queued_for_deletion():
			shown[(child as Card2D).cardData] = child
	if not assert_test_true(shown.has(ordinary) and shown.has(tracked)
			and not shown.has(unrelated_exile),
			"The selection visualizer must display only natural discard and eligible tracked exile"):
		game.cancelSelection()
		return false
	if not assert_test_true((shown[ordinary] as Card2D).is_selectable
			and (shown[tracked] as Card2D).is_selectable,
			"Both logical graveyard candidates must be selectable"):
		game.cancelSelection()
		return false
	(shown[tracked] as Card2D).card_clicked.emit(shown[tracked])
	game.selection_manager.validate_selection()
	for _frame: int in range(3):
		if not results.is_empty():
			break
		await test_runner.get_tree().process_frame
	if not assert_test_equal(results, [[tracked]],
			"Selecting the tracked exile must return that exact CardData"):
		return false
	await test_runner.get_tree().process_frame

	var transitions: Array[Array] = []
	var callback: Callable = func(card: CardData, origin: GameZone.e, destination: GameZone.e) -> void:
		if card == tracked:
			transitions.append([origin, destination])
	runtime.card_changed_zones.connect(callback)
	var moved: bool = await runtime.execute_move_card(tracked, GameZone.e.DECK_OPPONENT,
		GameZone.e.EXILE_OPPONENT, -1, "Move", source)
	runtime.card_changed_zones.disconnect(callback)
	if not assert_test_true(moved and tracked.current_zone == GameZone.e.DECK_OPPONENT
			and transitions == [[GameZone.e.EXILE_OPPONENT, GameZone.e.DECK_OPPONENT]],
			"Moving a selected logical-graveyard card must use its physical exile origin"):
		return false

	game.game_view.show_container_visualizer(game.game_view.get_graveyard(false))
	await test_runner.get_tree().process_frame
	var viewer_cards: Array[CardData] = []
	for child: Node in game.game_view.container_visualizer.h_box_container.get_children():
		if child is Card2D and not child.is_queued_for_deletion():
			viewer_cards.append((child as Card2D).cardData)
	game.game_view.hide_container_visualizer()
	return assert_test_equal(viewer_cards, [ordinary],
		"Moving the tracked exile must leave natural discard as the only graveyard-view card")

func _assert_display_state(small_card: Card2D, popup_card: Card2D, small_text: String, popup_text: String,
		small_pending: bool, popup_pending: bool, phase: String) -> bool:
	if not assert_test_equal(small_card._display_value_label.text, small_text,
			"Small card label text (%s)" % phase):
		return false
	if not assert_test_equal(popup_card._display_value_label.text, popup_text,
			"Popup label text (%s)" % phase):
		return false
	if not assert_test_equal(small_card._display_update_pending, small_pending,
			"Small card pending refresh flag (%s)" % phase):
		return false
	return assert_test_equal(popup_card._display_update_pending, popup_pending,
		"Popup pending refresh flag (%s)" % phase)

func _card2d_declares_process_polling(card: Card2D) -> bool:
	if not card or not card.get_script():
		return false
	for method: Dictionary in card.get_script().get_script_method_list():
		if method.get("name", "") == "_process":
			return true
	return false

func _graveyard_view_creature(card_name: String, zone: GameZone.e, player_side: bool) -> CardData:
	var template: CardData = CardData.new()
	template.cardName = card_name
	template.addType(CardData.CardType.CREATURE)
	template._power = 2
	template._toughness = 2
	return game.runtime.createCardData(template, zone, player_side)

func _create_view_graveyard_card(runtime: MatchRuntime, source: CardData,
		destination: GameZone.e) -> CardData:
	var template := CardData.new()
	template.cardName = "Created view Graveyard card"
	template.addType(CardData.CardType.CREATURE)
	var event_owner: Effect.GameEventScript.Owner = Effect.GameEventScript.Owner.PLAYER \
		if source.playerControlled else Effect.GameEventScript.Owner.OPPONENT
	var event := Effect.GameEventScript.new(EffectType.Type.CREATE_CARD, {
		"CardPool": [template], "NumCard": 1, "DestinationZone": destination,
		"eventOwner": event_owner,
	}, source)
	await runtime.event_resolver.resolve(event, runtime)
	if event.result.affected_cards.is_empty():
		return null
	return event.result.affected_cards[0]

func _tracked_exile_display(runtime: MatchRuntime, source: CardData) -> String:
	return runtime.data.resolve_display_value(source, {"Query": "TrackedExileCount"})
class RejectingViewMetaStorage extends PlayerDataStorage:
	func save_current_data() -> bool:
		return false

var _meta_view_change_count: int = 0

func _on_meta_view_changed() -> void:
	_meta_view_change_count += 1

func test_meta_tree_screen_selected_reset_and_failure() -> bool:
	var path: String = "user://meta_tree_reset_view_%d_%d.json" % [OS.get_process_id(), Time.get_ticks_usec()]
	var passed: bool = assert_test_true(not FileAccess.file_exists(path) and not FileAccess.file_exists(path + ".tmp"),
			"View reset must use a new isolated fixture")
	var player_data: PlayerData = PlayerData.new()
	player_data.unlocked_nodes = {"common": ["root", "old"], "punglynd": ["root"], "missing": ["old"]}
	var storage: PlayerDataStorage = null
	var rejecting: RejectingViewMetaStorage = RejectingViewMetaStorage.new()
	rejecting.player_data = player_data
	var screen: Control = null
	var fixture_created: bool = false
	_meta_view_change_count = 0
	if passed:
		storage = PlayerDataStorage.new()
		storage.player_data = player_data
		storage.save_path = path
		test_runner.add_child(storage)
		fixture_created = FileAccess.file_exists(path) or FileAccess.file_exists(path + ".tmp")
		passed = assert_test_true(storage._can_save, "Isolated view storage must initialize")
	if passed:
		var packed: PackedScene = load("res://MetaProgression/meta_tree_screen.tscn") as PackedScene
		passed = assert_test_not_null(packed, "Meta-tree screen must load")
		if passed:
			screen = packed.instantiate() as Control
			screen.set("player_data", player_data)
			screen.set("storage", storage)
			test_runner.add_child(screen)
			player_data.changed.connect(_on_meta_view_changed)
	if passed:
		var selector: OptionButton = screen.get_node("Layout/TreeSelector") as OptionButton
		var reset: Button = screen.get_node("Layout/Reset") as Button
		var balance: Label = screen.get_node("Layout/Balance") as Label
		var message: Label = screen.get_node("Layout/Message") as Label
		var graph: Control = screen.get_node("Layout/Scroll/Graph") as Control
		passed = assert_test_true(not reset.disabled and balance.text.contains("Available: 3")
				and balance.text.contains("Lifetime earned: 5") and balance.text.contains("Spent: 2"),
				"Initial reset and balance must reflect the selected common tree")
		selector.select(1)
		selector.item_selected.emit(1)
		if passed:
			passed = assert_test_true(not reset.disabled and graph.get("_tree_id") == "punglynd",
					"Selecting Punglynd must enable reset for that tree")
		if passed:
			screen.set("storage", rejecting)
			reset.pressed.emit()
			passed = assert_test_true(message.text.contains("Could not save")
					and not reset.disabled and _meta_view_change_count == 0
					and player_data.unlocked_nodes == {"common": ["root", "old"], "punglynd": ["root"], "missing": ["old"]}
					and balance.text.contains("Available: 3"),
					"Failed reset must report the error, keep the UI and profile unchanged, and not notify")
		if passed:
			screen.set("storage", storage)
			reset.pressed.emit()
			passed = assert_test_true(message.text.contains("Punglynd")
					and message.text.contains("Resource returned: 1") and reset.disabled
					and balance.text.contains("Available: 4") and balance.text.contains("Lifetime earned: 5")
					and balance.text.contains("Spent: 1") and _meta_view_change_count == 1
					and player_data.unlocked_nodes == {"common": ["root", "old"], "missing": ["old"]},
					"Successful reset must refund only the selected tree and refresh its UI once")
		if passed:
			selector.select(0)
			selector.item_selected.emit(0)
			passed = assert_test_true(not reset.disabled and message.text.is_empty()
					and graph.get("_tree_id") == "common",
					"Selecting the still-unlocked tree must clear the message and enable reset")
	if is_instance_valid(screen):
		screen.free()
	rejecting.free()
	if storage != null:
		storage.free()
	player_data.free()
	_meta_view_change_count = 0
	var cleanup_passed: bool = true
	if fixture_created:
		for fixture_path: String in [path, path + ".tmp"]:
			if FileAccess.file_exists(fixture_path):
				var cleanup_error: Error = DirAccess.remove_absolute(ProjectSettings.globalize_path(fixture_path))
				if not assert_test_equal(cleanup_error, OK, "Only the isolated view fixture may be removed"):
					cleanup_passed = false
	return passed and cleanup_passed

func test_meta_tree_screen_hides_locked_nodes_and_selects_trees() -> bool:
	var path: String = "user://meta_tree_view_test_%d_%d.json" % [
		OS.get_process_id(), Time.get_ticks_usec()]
	var passed: bool = assert_test_false(FileAccess.file_exists(path)
			or FileAccess.file_exists(path + ".tmp"),
			"Meta-tree screen must use a new isolated profile fixture")
	var player_data: PlayerData = PlayerData.new()
	var storage: PlayerDataStorage = null
	var screen: Control = null
	var fixture_created: bool = false
	if passed:
		storage = PlayerDataStorage.new()
		storage.player_data = player_data
		storage.save_path = path
		test_runner.add_child(storage)
		fixture_created = FileAccess.file_exists(path) or FileAccess.file_exists(path + ".tmp")
		passed = assert_test_true(storage._can_save,
				"Isolated view storage must be ready without accessing the global profile")
	if passed:
		var packed: PackedScene = load("res://MetaProgression/meta_tree_screen.tscn") as PackedScene
		passed = assert_test_not_null(packed, "Meta-tree screen scene must load")
		if passed:
			screen = packed.instantiate() as Control
			screen.set("player_data", player_data)
			screen.set("storage", storage)
			test_runner.add_child(screen)
	if passed:
		var selector: OptionButton = screen.get_node("Layout/TreeSelector") as OptionButton
		var graph: Control = screen.get_node("Layout/Scroll/Graph") as Control
		var root_button: Button = graph.get_child(0) as Button
		var hidden_child: Button = graph.get_child(1) as Button
		passed = assert_test_true(selector.item_count == 2 and not root_button.disabled
				and root_button.text.contains("Foundation")
				and root_button.text.contains("Unlock")
				and hidden_child.disabled and hidden_child.text.begins_with("???"),
				"Screen must list only the common and unlocked archetype trees and hide locked descendants")
		if passed:
			root_button.pressed.emit()
			var revealed_child: Button = graph.get_child(1) as Button
			var still_hidden: Button = graph.get_child(2) as Button
			passed = assert_test_true(player_data.is_node_unlocked("common", "root")
					and player_data.metadata_resource_spent == 1
					and not revealed_child.disabled and revealed_child.text.contains("Fortitude")
					and revealed_child.text.contains("Unlock")
					and still_hidden.text.begins_with("???"),
					"Purchasing an affordable root must reveal an unlockable child, not its deeper descendant")
		if passed:
			selector.select(1)
			selector.item_selected.emit(1)
			var selected_root: Button = graph.get_child(0) as Button
			passed = assert_test_true(selector.selected == 1 and graph.get("_tree_id") == "punglynd"
					and selected_root.text.contains("Punglynd Roots"),
					"Selecting another available tree must redraw its own root and prerequisites")

	if is_instance_valid(screen):
		screen.free()
	if storage != null:
		storage.free()
	player_data.free()
	var cleanup_passed: bool = true
	if fixture_created:
		for fixture_path: String in [path, path + ".tmp"]:
			if FileAccess.file_exists(fixture_path):
				var cleanup_error: Error = DirAccess.remove_absolute(
					ProjectSettings.globalize_path(fixture_path))
				if not assert_test_equal(cleanup_error, OK,
						"View test may remove only its own isolated fixture"):
					cleanup_passed = false
	return passed and cleanup_passed

func _transition_run_snapshot(run: AdventureRunState) -> Array:
	if run == null:
		return []
	return [run.phase, run.soulfire, run.exploration_points, run.boss_meter,
		run.bosses_won, run.active_slot, run.offer.duplicate()]

func _verify_combat_transition_recovery(run: AdventureRunState, won: bool, expected: Array) -> bool:
	var previous_state: AdventureRunState = AdventureRunAL.state
	AdventureRunAL.state = run
	game.game_data.player_life.value = 2 if won else 0
	var probe: SceneTransitionProbe = SceneTransitionProbe.new()
	game.scene_transition = probe.change_scene
	var changes: Array[int] = [0]
	if run:
		run.changed.connect(func() -> void: changes[0] += 1)
	var destination: String = "res://adventure/adventure_ui.tscn" if run else "res://MainMenu/scenes/MainMenu.tscn"
	game._finish_combat(won)
	game._finish_combat(won)
	var committed: Array = _transition_run_snapshot(run)
	await test_runner.get_tree().process_frame
	await test_runner.get_tree().process_frame
	var passed: bool = assert_test_equal(probe.destinations, [destination],
			"Finishing combat twice must schedule only one navigation attempt")
	passed = assert_test_true(game.combat_finished and game.outcomes.finished,
			"Failed navigation must leave combat finished, not playable again") and passed
	if run:
		passed = assert_test_equal(committed.slice(0, 5), expected,
				"The combat result must commit its expected resources and phase before navigation") and passed
	passed = assert_test_true(is_instance_valid(game._combat_transition_overlay)
			and game._combat_transition_overlay.visible
			and game._combat_transition_error.text.contains("Could not open")
			and not game._combat_transition_retry.disabled,
			"A failed transition must show a visible error and an enabled retry") and passed
	if is_instance_valid(game._combat_transition_retry):
		game._combat_transition_retry.pressed.emit()
		passed = assert_test_equal(probe.destinations, [destination, destination],
				"A second failed attempt must retry the same destination") and passed
		passed = assert_test_false(game._combat_transition_retry.disabled,
				"Another failure must leave retry available") and passed
		probe.next_error = OK
		game._combat_transition_retry.pressed.emit()
		game._combat_transition_retry.pressed.emit()
		passed = assert_test_equal(probe.destinations, [destination, destination, destination],
				"A successful retry must stop further navigation attempts") and passed
		passed = assert_test_true(not game._combat_transition_overlay.visible
				and game._combat_transition_retry.disabled,
				"A successful retry must dismiss recovery and disable repeat activation") and passed
	# Even compatibility callers must not re-record a conflicting result.
	passed = assert_test_equal(game._record_combat_result(not won), destination,
			"The committed result must retain its destination") and passed
	game._finish_combat(not won)
	passed = assert_test_equal(_transition_run_snapshot(run), committed,
			"Repeated failures and successful retry must preserve Soulfire, rewards, boss progress and offer") and passed
	passed = assert_test_equal(changes[0], 1 if run else 0,
			"Navigation retries must never report another combat result") and passed
	game.scene_transition = Callable()
	AdventureRunAL.state = previous_state
	return passed

func test_combat_transition_retry_preserves_normal_victory_rewards() -> bool:
	var run: AdventureRunState = AdventureRunState.new()
	if not assert_test_true(run.begin_fight(run.offer.find(AdventureRunState.EventKind.FIGHT)),
			"The normal fight fixture must consume an offered encounter"):
		return false
	return await _verify_combat_transition_recovery(run, true,
		[AdventureRunState.Phase.EXPLORING, 2, 1, 1, 0])

func test_combat_transition_retry_preserves_boss_victory_rewards() -> bool:
	var run: AdventureRunState = AdventureRunState.new(true)
	run.active_fight = AdventureRunState.FightKind.MID_BOSS
	run.boss_meter = 10
	return await _verify_combat_transition_recovery(run, true,
		[AdventureRunState.Phase.EXPLORING, 2, 5, 5, 1])

func test_combat_transition_retry_preserves_final_boss_victory() -> bool:
	var run: AdventureRunState = AdventureRunState.new(true)
	run.active_fight = AdventureRunState.FightKind.ULTIMATE_BOSS
	run.bosses_won = 5
	run.boss_meter = 10
	return await _verify_combat_transition_recovery(run, true,
		[AdventureRunState.Phase.WON, 2, 5, 5, 6])

func test_combat_transition_retry_preserves_defeat() -> bool:
	return await _verify_combat_transition_recovery(AdventureRunState.new(true), false,
		[AdventureRunState.Phase.LOST, 0, 0, 0, 0])

func test_standalone_combat_transition_retry_returns_to_menu() -> bool:
	return await _verify_combat_transition_recovery(null, true, [])

func test_adventure_menu_transition_failure_keeps_run_until_retry_succeeds() -> bool:
	var previous_state: AdventureRunState = AdventureRunAL.state
	var passed: bool = true
	for phase: AdventureRunState.Phase in [AdventureRunState.Phase.WON, AdventureRunState.Phase.LOST]:
		var run: AdventureRunState = AdventureRunState.new()
		run.phase = phase
		run.exploration_points = 7
		AdventureRunAL.state = run
		var committed: Array = _transition_run_snapshot(run)
		var packed: PackedScene = load("res://adventure/adventure_ui.tscn")
		var screen: Control = packed.instantiate()
		var probe: SceneTransitionProbe = SceneTransitionProbe.new()
		screen.set("scene_transition", probe.change_scene)
		test_runner.add_child(screen)
		var menu: Button = screen.get_node("Layout/Menu")
		var message: Label = screen.get_node("Layout/Message")
		menu.pressed.emit()
		passed = assert_test_true(AdventureRunAL.state == run
				and _transition_run_snapshot(run) == committed,
				"Failed menu exit must retain the completed run and all resources") and passed
		passed = assert_test_true(menu.visible and not menu.disabled
				and menu.text.contains("Retry") and message.text.contains("Could not open"),
				"The existing menu exit must present its error and allow retry") and passed
		probe.next_error = OK
		menu.pressed.emit()
		menu.pressed.emit()
		passed = assert_test_null(AdventureRunAL.state,
				"Successful menu retry must clear the completed run") and passed
		passed = assert_test_equal(probe.destinations,
				["res://MainMenu/scenes/MainMenu.tscn", "res://MainMenu/scenes/MainMenu.tscn"],
				"Menu retry must navigate once more, ignoring activation after success") and passed
		passed = assert_test_equal(probe.observed_runs, [run, run],
				"Run ownership must remain intact until the transition accepts the exit") and passed
		screen.queue_free()
		await test_runner.get_tree().process_frame
	AdventureRunAL.state = previous_state
	return passed

func test_adventure_failed_combat_entry_retries_without_active_run_menu_exit() -> bool:
	var previous_state: AdventureRunState = AdventureRunAL.state
	var run: AdventureRunState = AdventureRunState.new()
	AdventureRunAL.state = run
	var packed: PackedScene = load("res://adventure/adventure_ui.tscn")
	var screen: Control = packed.instantiate()
	var probe: SceneTransitionProbe = SceneTransitionProbe.new()
	screen.set("scene_transition", probe.change_scene)
	test_runner.add_child(screen)
	var committed: Array = _transition_run_snapshot(run)
	var menu: Button = screen.get_node("Layout/Menu")
	# The handler must also reject direct invocation, not merely hide the button.
	screen.call("_return_to_menu")
	var passed: bool = assert_test_true(not menu.visible and probe.destinations.is_empty()
			and AdventureRunAL.state == run,
			"Exploration must not expose or accept an active-run abandon action")
	var slot: int = run.offer.find(AdventureRunState.EventKind.FIGHT)
	screen.call("_enter_event", slot)
	passed = assert_test_equal(_transition_run_snapshot(run), committed,
			"Failed combat entry must restore exploration without consuming the event or resources") and passed
	var message: Label = screen.get_node("Layout/Message")
	passed = assert_test_true(message.text.contains("Could not open combat") and not menu.visible,
			"Failed entry must explain recovery without adding an active-run menu exit") and passed
	probe.next_error = OK
	screen.call("_enter_event", slot)
	passed = assert_test_true(run.phase == AdventureRunState.Phase.IN_COMBAT
			and run.active_slot == slot and AdventureRunAL.state == run,
			"Retrying the fight must hand the same run to combat") and passed
	passed = assert_test_equal(probe.destinations,
			["res://Game/scenes/game_controller.tscn", "res://Game/scenes/game_controller.tscn"],
			"The fight choice must allow one successful retry after entry fails") and passed
	screen.queue_free()
	await test_runner.get_tree().process_frame
	AdventureRunAL.state = previous_state
	return passed

func test_progression_combat_bars_and_soulfire_labels() -> bool:
	var previous_state: AdventureRunState = AdventureRunAL.state
	var player_data: PlayerData = PlayerData.new()
	player_data.unlocked_nodes = {"common": ["root"], "punglynd": ["root"]}
	var isolated_run: Variant = load("res://adventure/adventure_run.gd").new()
	isolated_run.player_data = player_data
	var passed: bool = assert_test_true(isolated_run.start_run("punglynd"),
			"An isolated progressed profile must start a run")
	if passed:
		var run: AdventureRunState = isolated_run.state
		AdventureRunAL.state = run
		var combat: Game = await test_runner.ensure_game_loaded()
		passed = assert_test_equal(combat.game_view.game_ui.player_life_label.text, "Soulfire: 3",
				"Combat UI labels initial Soulfire separately from location life") and passed
		passed = assert_test_equal(combat.game_view.get_combat_zones().size(), 3,
				"All three combat locations must have views") and passed
		for zone: CombatZone in combat.game_view.get_combat_zones():
			passed = assert_test_equal([zone.location_fill_player.control.current_value,
					zone.location_fill_player.control.max_value,
					zone.location_fill_opponent.control.current_value,
					zone.location_fill_opponent.control.max_value],
					[12.0, 12.0, 10.0, 10.0],
					"Each bound location bar starts full at its own side's baseline") and passed
		var first: CombatZone = combat.game_view.get_combat_zones()[0]
		first.location_data.player_life.value = 5
		passed = assert_test_equal([first.location_fill_player.control.current_value,
				first.location_fill_player.control.max_value], [5.0, 12.0],
				"Damage changes the displayed value without changing the boosted maximum") and passed
		first.location_data.opponent_life.value = 0
		await combat.runtime.outcomes.check_captures()
		passed = assert_test_equal([first.location_fill_player.control.current_value,
				first.location_fill_player.control.max_value,
				first.location_fill_opponent.control.current_value,
				first.location_fill_opponent.control.max_value], [12.0, 12.0, 10.0, 10.0],
				"Capture reset restores the bars without losing their distinct maxima") and passed
		combat.game_data.player_life.value = 2
		passed = assert_test_equal(combat.game_view.game_ui.player_life_label.text, "Soulfire: 2",
				"Combat Soulfire label follows changes") and passed
		combat._record_combat_result(true)
		await test_runner.cleanup_game()
		var scene: PackedScene = load("res://adventure/adventure_ui.tscn")
		var screen: Control = scene.instantiate()
		test_runner.add_child(screen)
		var status: Label = screen.get_node("Layout/Status")
		passed = assert_test_true(status.text.begins_with("Soulfire: 2"),
				"Adventure status displays carried Soulfire by name") and passed
		screen.free()
		passed = assert_test_true(run.begin_fight(run.offer.find(AdventureRunState.EventKind.FIGHT)),
				"A later fight must begin") and passed
		var later: Game = await test_runner.ensure_game_loaded()
		passed = assert_test_equal(later.game_view.game_ui.player_life_label.text, "Soulfire: 2",
				"Later combat displays carried Soulfire") and passed
		for zone: CombatZone in later.game_view.get_combat_zones():
			passed = assert_test_equal([zone.location_fill_player.control.current_value,
					zone.location_fill_player.control.max_value,
					zone.location_fill_opponent.control.max_value], [12.0, 12.0, 10.0],
					"Later combat bars retain the run's distinct baselines") and passed
			zone.location_data.player_life.value = 4
		later.game_data.reset_game()
		for zone: CombatZone in later.game_view.get_combat_zones():
			passed = assert_test_equal([zone.location_fill_player.control.current_value,
					zone.location_fill_player.control.max_value], [12.0, 12.0],
					"Game reset restores the configured player bar baseline and maximum") and passed
		await test_runner.cleanup_game()
	AdventureRunAL.state = previous_state
	isolated_run.clear_run()
	isolated_run.free()
	player_data.free()
	return passed

func _wait_for_hand_groups() -> void:
	# CardHand connects its card signals and refreshes groups deferred.
	for index: int in range(3):
		await test_runner.get_tree().process_frame

func test_hand_group_card_data_comparison_preserves_identity() -> bool:
	var first := CardData.new()
	var second := CardData.new()
	if not assert_test_true(first != second and first.is_equal(second)
			and second.is_equal(first),
			"Equivalent card data must remain distinct game objects"):
		return false
	if not assert_test_false(first.is_equal(null),
			"A missing card cannot be grouped"):
		return false
	second.damage = 1
	if not assert_test_false(first.is_equal(second),
			"Different game state must prevent grouping"):
		return false
	second.damage = 0
	first.spell_effects = [{"unsupported": first}]
	second.spell_effects = [{"unsupported": first}]
	return assert_test_false(first.is_equal(second),
			"Unrecognized object-bearing data must prevent grouping")

func test_hand_group_card_data_compares_ability_state() -> bool:
	var first := CardData.new()
	var second := CardData.new()
	var first_ability := TriggeredAbility.new(first, TriggeredAbility.GameEventType.CARD_DRAWN, EffectType.Type.ADD_GOLD)
	var second_ability := TriggeredAbility.new(second, TriggeredAbility.GameEventType.CARD_DRAWN, EffectType.Type.ADD_GOLD)
	first_ability.effect_parameters = {"Amount": 1}
	second_ability.effect_parameters = {"Amount": 1}
	first.triggered_abilities.append(first_ability)
	second.triggered_abilities.append(second_ability)
	if not assert_test_true(first.is_equal(second), "Equivalent ability definitions should group"):
		return false
	second_ability.effect_parameters["Amount"] = 2
	if not assert_test_false(first.is_equal(second), "Different ability effects must prevent grouping"):
		return false
	second_ability.effect_parameters["Amount"] = 1
	second_ability.trigger_conditions[TriggeredAbility.TriggerCondition.ORIGIN] = GameZone.e.HAND_PLAYER
	if not assert_test_false(first.is_equal(second), "Different trigger conditions must prevent grouping"):
		return false
	second_ability.trigger_conditions.clear()
	second_ability.exhausted = true
	return assert_test_false(first.is_equal(second), "Different ability availability must prevent grouping")

func test_hand_group_card_data_compares_effective_state() -> bool:
	var first := CardData.new()
	var second := CardData.new()
	first.power = 1
	second.power = 2
	if not assert_test_false(first.is_equal(second), "Different effective power must prevent grouping"):
		return false
	second.power = 1
	second.countdown = 1
	return assert_test_false(first.is_equal(second), "Different countdown state must prevent grouping")

func test_hand_group_updates_when_ability_availability_changes() -> bool:
	var first: CardData = createCardFromName("Goblin", GameZone.e.HAND_PLAYER)
	var second: CardData = createCardFromName("Goblin", GameZone.e.HAND_PLAYER)
	var first_ability := TriggeredAbility.new(first, TriggeredAbility.GameEventType.CARD_DRAWN, EffectType.Type.ADD_GOLD)
	var second_ability := TriggeredAbility.new(second, TriggeredAbility.GameEventType.CARD_DRAWN, EffectType.Type.ADD_GOLD)
	first.triggered_abilities.append(first_ability)
	second.triggered_abilities.append(second_ability)
	await _wait_for_hand_groups()
	var second_view: Card = game.game_view.get_card_view(second)
	if not assert_test_true(second_view.hand_group_hidden, "Equal abilities should initially group"):
		return false
	second_ability.mark_exhausted()
	await _wait_for_hand_groups()
	if not assert_test_false(second_view.hand_group_hidden, "Exhaustion should reveal the distinct card"):
		return false
	second_ability.refresh()
	await _wait_for_hand_groups()
	return assert_test_true(second_view.hand_group_hidden, "Refreshing the ability should regroup equal cards")

func test_hand_group_registered_abilities_with_matching_state() -> bool:
	var template: CardData = CardLoaderAL.parse_card_data(
		"Name:Hand ability fixture\nTypes:Creature\nPower:1\nToughness:1\n" +
		"T:Mode$ DamageTaken | ValidCard$ Card.Self | Execute$ Gain\n" +
		"SVar:Gain$ AddGold | Amount$ 1")
	var first: CardData = game.runtime.createCardData(template, GameZone.e.HAND_PLAYER, true)
	var second: CardData = game.runtime.createCardData(template, GameZone.e.HAND_PLAYER, true)
	await _wait_for_hand_groups()
	var second_view: Card = game.game_view.get_card_view(second)
	if not assert_test_true(first.is_equal(second) and second_view.hand_group_hidden,
			"Equivalent cards with registered abilities must group"):
		return false
	second.triggered_abilities[0].mark_exhausted()
	await _wait_for_hand_groups()
	return assert_test_false(second_view.hand_group_hidden,
			"An exhausted registered ability must separate the cards")

func test_hand_group_split_trigger_copies_and_move() -> bool:
	var template: CardData = CardLoaderAL.parse_card_data(
		"Name:Hand split fixture\nTypes:Creature Punglynd\nPower:2\nToughness:2\n" +
		"AC:$ CastDiscount | Amount$ 1\n" +
		"T:Mode$ CardEnters | ValidCard$ Card.Self | Condition$ Self.AloneAtLocation+Now | Execute$ A & B\n" +
		"SVar:A$ Pump | Target$ Self | PowerBonus$ 2 | ToughnessBonus$ 2 | Duration$ EndOfTurn\n" +
		"SVar:B$ AddKeyword | Target$ Self | KW$ Giant | Duration$ EndOfTurn")
	var first: CardData = game.runtime.createCardData(
		template, GameZone.e.HAND_PLAYER, true)
	var second: CardData = game.runtime.createCardData(
		template, GameZone.e.HAND_PLAYER, true)
	await _wait_for_hand_groups()
	var leader: Card = game.game_view.get_card_view(first)
	var hidden: Card = game.game_view.get_card_view(second)
	if not assert_test_true(first != second and leader != null and hidden != null and leader != hidden,
			"Equivalent split triggers must retain distinct card instances and views"):
		return false
	if not assert_test_true(first.triggered_abilities.size() >= 2 and second.triggered_abilities.size() >= 2
			and first.triggered_abilities[0].presentation_group != second.triggered_abilities[0].presentation_group,
			"Each copy must have its own split-trigger presentation group"):
		return false
	if not assert_test_true(first.is_equal(second) and second.is_equal(first) and hidden.hand_group_hidden
			and leader._hand_group_label.visible and leader._hand_group_label.text == "x2",
			"Equivalent split triggers must group distinct card instances and views"):
		return false
	second.triggered_abilities[1].effect_parameters["KW"] = "Flying"
	second.dirty_data.emit()
	await _wait_for_hand_groups()
	if not assert_test_true(not first.is_equal(second) and hidden.visible and not hidden.hand_group_hidden,
			"A changed split instruction must make the card visible separately"):
		return false
	second.triggered_abilities[1].effect_parameters["KW"] = first.triggered_abilities[1].effect_parameters["KW"]
	var original_group: TriggeredAbility.PresentationGroup = second.triggered_abilities[1].presentation_group
	second.triggered_abilities[1].presentation_group = TriggeredAbility.PresentationGroup.new()
	second.triggered_abilities[1].presentation_member = 0
	second.dirty_data.emit()
	await _wait_for_hand_groups()
	if not assert_test_true(not first.is_equal(second) and hidden.visible and not hidden.hand_group_hidden,
			"Different presentation relationships must make the card visible separately"):
		return false
	second.triggered_abilities[1].presentation_group = original_group
	second.triggered_abilities[1].presentation_member = 1
	second.dirty_data.emit()
	await _wait_for_hand_groups()
	if not assert_test_true(first.is_equal(second) and hidden.hand_group_hidden,
			"Restoring split trigger data and relationships must regroup the copies"):
		return false
	var moved: bool = await game.execute_move_card(second, GameZone.e.GRAVEYARD_PLAYER)
	await _wait_for_hand_groups()
	return assert_test_true(moved and second.current_zone == GameZone.e.GRAVEYARD_PLAYER
			and first.current_zone == GameZone.e.HAND_PLAYER and is_instance_valid(leader)
			and leader.visible and not leader.hand_group_hidden and not leader._hand_group_label.visible,
			"Moving the hidden real copy must leave the other copy visible in hand")

func test_hand_group_presentation_topology_is_bijective() -> bool:
	var fixture: String = "Name:Hand topology fixture\nTypes:Creature\nPower:1\nToughness:1\n" + \
		"T:Mode$ DamageTaken | ValidCard$ Card.Self | Execute$ A & B\n" + \
		"T:Mode$ DamageTaken | ValidCard$ Card.Self | Execute$ C & D\n" + \
		"SVar:A$ AddGold | Amount$ 1\nSVar:B$ AddGold | Amount$ 2\n" + \
		"SVar:C$ AddGold | Amount$ 3\nSVar:D$ AddGold | Amount$ 4"
	var first: CardData = CardLoaderAL.parse_card_data(fixture)
	var second: CardData = CardLoaderAL.parse_card_data(fixture)
	if not assert_test_true(first.triggered_abilities.size() == 4 and second.triggered_abilities.size() == 4,
			"The topology fixture must contain four instructions"):
		return false
	if not assert_test_true(first.is_equal(second), "Corresponding separate groups must match"):
		return false
	# Keep the same member indices on both cards while crossing the group edges.
	for card: CardData in [first, second]:
		var group_a: TriggeredAbility.PresentationGroup = TriggeredAbility.PresentationGroup.new()
		var group_b: TriggeredAbility.PresentationGroup = TriggeredAbility.PresentationGroup.new()
		for index: int in range(4):
			card.triggered_abilities[index].presentation_member = 0 if index < 2 else 1
			card.triggered_abilities[index].presentation_group = group_a if index % 2 == 0 else group_b
	second.triggered_abilities[2].presentation_group = second.triggered_abilities[1].presentation_group
	second.triggered_abilities[3].presentation_group = second.triggered_abilities[0].presentation_group
	if not assert_test_true(not first.is_equal(second) and not second.is_equal(first),
			"Crossed group relationships must not match even when member indices do"):
		return false
	second.triggered_abilities[2].presentation_group = second.triggered_abilities[0].presentation_group
	second.triggered_abilities[3].presentation_group = second.triggered_abilities[1].presentation_group
	if not assert_test_true(first.is_equal(second), "Matching interleaved relationships must group"):
		return false
	second.triggered_abilities[2].presentation_group = null
	return assert_test_false(first.is_equal(second), "A missing presentation group must not match")

func test_hand_group_presentation_ticket_state() -> bool:
	var first: CardData = _trigger_presentation_fixture("Hand ticket fixture", "Gain gold", true)
	var second: CardData = _trigger_presentation_fixture("Hand ticket fixture", "Gain gold", true)
	var group_a: TriggeredAbility.PresentationGroup = first.triggered_abilities[0].presentation_group
	var group_b: TriggeredAbility.PresentationGroup = second.triggered_abilities[0].presentation_group
	group_a.for_member(0)
	group_b.for_member(0)
	if not assert_test_false(first.is_equal(second),
			"In-progress tickets must not group even when their member positions match"):
		return false
	var completed_ticket: TriggeredAbility.PresentationTicket = group_a.for_member(1)
	completed_ticket.acknowledged = true
	if not assert_test_false(first.is_equal(second), "A completed group must not match an in-progress group"):
		return false
	group_b.for_member(1)
	if not assert_test_true(first.is_equal(second), "Completed tickets reset before the next member"):
		return false
	group_b.last_member = -1
	group_b.ticket = null
	if not assert_test_true(first.is_equal(second), "A completed group and a fresh group both reset"):
		return false
	group_b.last_member = 0
	if not assert_test_false(first.is_equal(second), "Inconsistent ticket state must not group"):
		return false
	var single_a: CardData = _trigger_presentation_fixture("Hand single fixture", "Gain gold", false)
	var single_b: CardData = _trigger_presentation_fixture("Hand single fixture", "Gain gold", false)
	var single_ticket: TriggeredAbility.PresentationTicket = single_a.triggered_abilities[0].presentation_group.for_member(0)
	single_ticket.acknowledged = true
	return assert_test_true(single_a.is_equal(single_b),
			"A used single-member group must retain its existing grouping behavior")

func test_hand_group_equivalent_copies_and_hidden_input() -> bool:
	var first: CardData = createCardFromName("Goblin", GameZone.e.HAND_PLAYER)
	var second: CardData = createCardFromName("Goblin", GameZone.e.HAND_PLAYER)
	var third: CardData = createCardFromName("Goblin", GameZone.e.HAND_PLAYER)
	await _wait_for_hand_groups()
	var leader: Card = game.game_view.get_card_view(first)
	var hidden: Card = game.game_view.get_card_view(second)
	var other_hidden: Card = game.game_view.get_card_view(third)
	if not assert_test_true(is_instance_valid(leader) and is_instance_valid(hidden) and is_instance_valid(other_hidden),
			"Every copy must retain its own card view"):
		return false
	if not assert_test_true(leader.visible and not leader.hand_group_hidden, "First copy must represent the group"):
		return false
	if not assert_test_true(leader._hand_group_label.visible and leader._hand_group_label.text == "x3",
			"Representative must display the number of real copies"):
		return false
	var background: MeshInstance3D = leader._hand_group_background
	var circle: CylinderMesh = background.mesh as CylinderMesh
	var material: StandardMaterial3D = background.material_override as StandardMaterial3D
	if not assert_test_true(background.visible and circle != null and material != null
			and is_equal_approx(circle.top_radius, circle.bottom_radius)
			and material.albedo_color == Color.WHITE and leader._hand_group_label.modulate == Color.BLACK,
			"Group count must have black text on a white circular background"):
		return false
	for card: Card in [hidden, other_hidden]:
		if not assert_test_true(card.hand_group_hidden and not card.visible and not card._hand_group_label.visible,
				"Other copies must be hidden without their own count"):
			return false
		var body: CollisionObject3D = card.get_node(".") as CollisionObject3D
		if not assert_test_true(body.collision_layer == 0 and not body.input_ray_pickable,
				"Hidden copies must not intercept physics picking"):
			return false
		if not assert_test_false(game.game_view.is_card_available_for_player_interaction(card),
				"Hidden copies must not be available for player interaction"):
			return false
	var positions: Dictionary[Card, Vector3] = game.game_view.player_hand.get_card_positions()
	if not assert_test_true(positions.has(leader) and not positions.has(hidden) and not positions.has(other_hidden),
			"Only the representative should occupy a hand layout slot"):
		return false
	var control: PlayerControl = game.player_control
	control.cardInHandUnderMouse = hidden
	control._pressed_target = hidden
	control._pressed_movable_card = hidden
	control._unhandled_input(InputEventKey.new())
	return assert_test_true(control.cardInHandUnderMouse == null and control._pressed_target == null
			and control._pressed_movable_card == null, "Stale hidden hover and press targets must be cleared")

func test_hand_group_unequal_gameplay_state_stays_separate() -> bool:
	var first: CardData = createCardFromName("Goblin", GameZone.e.HAND_PLAYER)
	var second: CardData = createCardFromName("Goblin", GameZone.e.HAND_PLAYER)
	await _wait_for_hand_groups()
	var first_view: Card = game.game_view.get_card_view(first)
	var second_view: Card = game.game_view.get_card_view(second)
	if not assert_test_true(second_view.hand_group_hidden, "Identical copies should initially group"):
		return false
	second.receiveDamage(1)
	await _wait_for_hand_groups()
	if not assert_test_true(first_view.visible and second_view.visible and not second_view.hand_group_hidden,
			"Copies with different damage must remain individually visible"):
		return false
	if not assert_test_true(not first_view._hand_group_label.visible and not second_view._hand_group_label.visible,
			"Unequal copies must not show a group count"):
		return false
	var positions: Dictionary[Card, Vector3] = game.game_view.player_hand.get_card_positions()
	return assert_test_true(positions.has(first_view) and positions.has(second_view)
			and not is_equal_approx(positions[first_view].x, positions[second_view].x),
			"Unequal copies must have separate hand slots")

func test_hand_group_selection_exposes_copies_and_regroups() -> bool:
	var first: CardData = createCardFromName("Goblin", GameZone.e.HAND_PLAYER)
	var second: CardData = createCardFromName("Goblin", GameZone.e.HAND_PLAYER)
	await _wait_for_hand_groups()
	var leader: Card = game.game_view.get_card_view(first)
	var hidden: Card = game.game_view.get_card_view(second)
	if not assert_test_true(hidden.hand_group_hidden, "Selection test must start with grouped copies"):
		return false
	var original_layer: int = hidden._hand_group_collision_layer
	var original_pickable: bool = hidden._hand_group_ray_pickable
	var results: Array = []
	var request: SelectionRequest = SelectionRequest.new().with_pool([first, second]).with_count(1).optional()
	_run_managed_selection(results, request)
	if not await waitForSelectionStart(30):
		return false
	var exposed: bool = game.game_view.player_hand.grouping_suspended and leader.visible and hidden.visible \
		and not leader.hand_group_hidden and not hidden.hand_group_hidden \
		and not leader._hand_group_label.visible
	var body: CollisionObject3D = hidden.get_node(".") as CollisionObject3D
	var restored_input: bool = body.collision_layer == original_layer and body.input_ray_pickable == original_pickable
	var visualizer: bool = game.selection_manager.using_visualizer
	var shown_copies: Array[CardData] = []
	var chosen_view: Card2D = null
	for child: Node in game.selection_manager.container_visualizer.h_box_container.get_children():
		if child is Card2D and not child.is_queued_for_deletion():
			var card_2d: Card2D = child as Card2D
			shown_copies.append(card_2d.cardData)
			if card_2d.cardData == second:
				chosen_view = card_2d
	if chosen_view:
		chosen_view.card_clicked.emit(chosen_view)
	game.selection_manager.validate_selection()
	await _wait_for_hand_groups()
	if not assert_test_true(exposed and restored_input, "Selection must expose every copy and restore its input settings"):
		return false
	if not assert_test_true(visualizer, "Hand selection must expose real copies in the container visualizer"):
		return false
	if not assert_test_true(first in shown_copies and second in shown_copies,
			"Visualizer must show each real copy separately"):
		return false
	if not assert_test_equal(results, [[second]], "Selection must return the specifically chosen copy"):
		return false
	return assert_test_true(not game.game_view.player_hand.grouping_suspended and leader.visible
			and hidden.hand_group_hidden and body.collision_layer == 0 and not body.input_ray_pickable
			and leader._hand_group_label.visible
			and leader._hand_group_label.text == "x2", "Copies must regroup after selection cleanup")

func test_hand_group_move_one_real_copy() -> bool:
	var first: CardData = createCardFromName("Goblin", GameZone.e.HAND_PLAYER)
	var second: CardData = createCardFromName("Goblin", GameZone.e.HAND_PLAYER)
	await _wait_for_hand_groups()
	var leader: Card = game.game_view.get_card_view(first)
	var chosen: Card = game.game_view.get_card_view(second)
	if not assert_test_true(chosen.hand_group_hidden, "The moved copy must start hidden in a group"):
		return false
	var moved: bool = await game.execute_move_card(second, GameZone.e.GRAVEYARD_PLAYER)
	await _wait_for_hand_groups()
	if not assert_test_true(moved, "Moving the chosen copy must succeed"):
		return false
	if not assert_test_equal(second.current_zone, GameZone.e.GRAVEYARD_PLAYER, "The chosen copy must move to the graveyard"):
		return false
	if not assert_test_equal(first.current_zone, GameZone.e.HAND_PLAYER, "The other copy must stay in hand"):
		return false
	return assert_test_true(is_instance_valid(leader) and leader.visible and not leader.hand_group_hidden
			and not leader._hand_group_label.visible and not leader._hand_group_background.visible
			and leader.get_parent() == game.game_view.player_hand,
			"The remaining real card must be visible without a count")

func test_hand_group_individual_animation_then_regroup() -> bool:
	var first: CardData = createCardFromName("Goblin", GameZone.e.HAND_PLAYER)
	var second: CardData = createCardFromName("Goblin", GameZone.e.HAND_PLAYER)
	await _wait_for_hand_groups()
	var leader: Card = game.game_view.get_card_view(first)
	var animated: Card = game.game_view.get_card_view(second)
	if not assert_test_true(animated.hand_group_hidden, "Animated copy must start hidden in a group"):
		return false
	var playback: CardAnimator.Playback = animated.getAnimator().draw_card(
			animated.global_position, Vector3(0, 2, 1), animated.global_position)
	var exposed: bool = animated.visible and not animated.hand_group_hidden and leader.visible \
		and not leader._hand_group_label.visible
	var completed: bool = await playback.wait()
	await _wait_for_hand_groups()
	if not assert_test_true(exposed, "Individual gameplay animation must reveal the actual hidden copy"):
		return false
	if not assert_test_true(completed, "Individual draw animation must complete"):
		return false
	return assert_test_true(animated.hand_group_hidden and leader._hand_group_label.visible
			and leader._hand_group_label.text == "x2", "Animated copy must regroup once settled")

func test_hand_group_draw_copy_animates_before_regrouping() -> bool:
	clear_test_zone(GameZone.e.DECK_PLAYER)
	var first: CardData = createCardFromName("Goblin", GameZone.e.HAND_PLAYER)
	var drawn: CardData = createCardFromName("Goblin", GameZone.e.DECK_PLAYER)
	await _wait_for_hand_groups()
	var results: Array = []
	_start_draw_for_view_test(1, results)
	var drawn_view: Card = game.game_view.get_card_view(drawn)
	var animated_separately: bool = is_instance_valid(drawn_view) and drawn_view.visible \
		and not drawn_view.hand_group_hidden and drawn_view.getAnimator()._current_animation_name == "draw_card"
	var deadline: int = Time.get_ticks_msec() + 5000
	while results.is_empty() and Time.get_ticks_msec() < deadline:
		await test_runner.get_tree().process_frame
	await _wait_for_hand_groups()
	if not assert_test_false(results.is_empty(), "Draw must finish within the test deadline"):
		return false
	if not assert_test_true(animated_separately, "Drawn copy must be individually visible during its draw"):
		return false
	if not assert_test_equal(drawn.current_zone, GameZone.e.HAND_PLAYER, "Drawn copy must reach the player hand"):
		return false
	var first_view: Card = game.game_view.get_card_view(first)
	return assert_test_true(first_view.visible and drawn_view.hand_group_hidden
			and first_view._hand_group_label.visible and first_view._hand_group_label.text == "x2",
			"Drawn copy must join the group after its animation")

func _send_overflow_wheel(world_position: Vector3, button_index: int) -> void:
	var control: PlayerControl = game.player_control
	var event := InputEventMouseButton.new()
	event.button_index = button_index
	event.pressed = true
	event.position = control.camera.unproject_position(world_position)
	Input.warp_mouse(event.position)
	await test_runner.get_tree().process_frame
	control._unhandled_input(event)

func _overflow_pick_at(world_position: Vector3, target_class: Variant = Card) -> Node3D:
	await test_runner.get_tree().physics_frame
	await test_runner.get_tree().physics_frame
	var screen_position: Vector2 = game.player_control.camera.unproject_position(world_position)
	return game.player_control.getObjectAtScreenPosition(screen_position, target_class)

func test_precombat_preview_scroll_extent_clip_and_wheel() -> bool:
	var view: GameView = game.game_view
	var zone: CombatZone = view.combat_zones[0]
	var allied_data: CardData = createCardFromName("Goblin", GameZone.combat_zone_for(0, true), true)
	createCardFromName("Goblin", GameZone.combat_zone_for(0, false), false)
	var preview_data: Array[CardData] = []
	for index: int in range(4):
		var data: CardData = createCardFromName("Goblin", GameZone.camp_zone_for(0, false), false)
		if index == 0:
			data._keywords.append("Giant")
		preview_data.append(data)
	await test_runner.get_tree().create_timer(0.5).timeout
	view.refresh_overflow_grid(zone.opponent_side)
	var window: VisualOverflowWindow = zone.ally_side.overflow_window
	var allied: Card = view.get_card_view(allied_data)
	var giant: Card = view.get_card_view(preview_data[0])
	if not assert_test_true(zone.opponent_side.overflow_window == window
			and zone.opponent_camp.overflow_window != window
			and zone.opponent_camp.get_overflow_reference() == zone.opponent_camp
			and window.content_columns == 6 and window.capacity == 4
			and is_equal_approx(window.get_maximum_offset(), 2.0),
			"Projected frontline cards, including the Giant, must determine shared extent without expanding capacity"):
		return false
	for data: CardData in preview_data:
		if not assert_test_true(data.current_zone == GameZone.battlefield_zone_for(0, false)
				and view.get_card_view(data).get_parent() == zone.opponent_side.card_views
				and GridContainer3D.grid_for_card(view.get_card_view(data)) == zone.opponent_side,
				"Preview must retain battlefield models while projecting fighter views into the frontline"):
			return false
	view.set_process(false)
	var allied_start: Vector3 = allied.global_position
	var giant_start: Vector3 = giant.global_position
	await _send_overflow_wheel(zone.ally_side.to_global(Vector3(0.0, 0.1, 0.0)), MOUSE_BUTTON_WHEEL_DOWN)
	if not assert_test_equal(window.offset, 1.0, "Wheel over allied combat must target the shared window"):
		return false
	view._advance_overflow_windows(0.03)
	var forward: float = window.visual_offset
	var expected_shift: Vector3 = zone.opponent_side.global_basis * Vector3(-forward * zone.opponent_side.spacing, 0, 0)
	if not assert_test_true(forward > 0.0 and forward < 1.0
			and (giant.global_position - giant_start).is_equal_approx(expected_shift)
			and (allied.global_position - allied_start).is_equal_approx(expected_shift),
			"Allied and opposing preview slots must advance together through a fractional offset"):
		return false
	var pick: Node3D = await _overflow_pick_at(giant.card_representation.global_position, Card)
	if not assert_test_equal(pick, giant, "The visible preview must be physically pickable over the opponent row"):
		return false
	await _send_overflow_wheel(giant.card_representation.global_position, MOUSE_BUTTON_WHEEL_UP)
	if not assert_test_equal(window.offset, 0.0, "Wheel over a preview card must route to the combat window"):
		return false
	view._advance_overflow_windows(0.03)
	var backward: float = window.visual_offset
	expected_shift = zone.opponent_side.global_basis * Vector3(-backward * zone.opponent_side.spacing, 0, 0)
	if not assert_test_true(backward > 0.0 and backward < forward
			and (giant.global_position - giant_start).is_equal_approx(expected_shift)
			and (allied.global_position - allied_start).is_equal_approx(expected_shift),
			"Reversed fractional motion must keep both rows aligned without double shifting"):
		return false
	var bounds: Vector2 = zone.opponent_side.get_overflow_bounds()
	var peek: float = (giant.card_representation.mesh as PlaneMesh).size.x / 3.0
	if not assert_test_true(is_equal_approx(bounds.x, -zone.opponent_side.spacing / 2.0 - peek)
			and is_equal_approx(bounds.y, zone.opponent_side.get_overflow_width() - zone.opponent_side.spacing / 2.0 + peek),
			"Preview mask must include exactly one-third card width at both edges"):
		return false
	var clipper: CardOverflowClip = giant.get_node("CardOverflowClip") as CardOverflowClip
	var normal: Vector3 = (zone.opponent_side.global_basis.inverse().transposed() * Vector3.RIGHT).normalized()
	var minimum: float = zone.opponent_side.to_global(Vector3(bounds.x, 0, 0)).dot(normal)
	var maximum: float = zone.opponent_side.to_global(Vector3(bounds.y, 0, 0)).dot(normal)
	for edge: float in [bounds.x, bounds.y]:
		giant.card_representation.global_position = zone.opponent_side.to_global(Vector3(edge, 0.1, 0))
		clipper._process(0.0)
		var surface: ShaderMaterial = giant.card_representation.get_surface_override_material(0) as ShaderMaterial
		var badge: ShaderMaterial = giant.stats_badge.get_surface_override_material(0) as ShaderMaterial
		for material: ShaderMaterial in [surface, badge]:
			if not assert_test_true(material != null and material.get_shader_parameter("overflow_clip_enabled")
					and material.get_shader_parameter("overflow_normal") == normal
					and is_equal_approx(material.get_shader_parameter("overflow_min"), minimum)
					and is_equal_approx(material.get_shader_parameter("overflow_max"), maximum),
					"Preview surface and badge must use opponent-row clip planes"):
				return false
		var direction: float = -1.0 if edge == bounds.x else 1.0
		var inside: Vector3 = zone.opponent_side.to_global(Vector3(edge - direction * 0.05, 0.1, 0))
		var outside: Vector3 = zone.opponent_side.to_global(Vector3(edge + direction * 0.05, 0.1, 0))
		var ray: Vector3 = giant.card_representation.global_basis * Vector3.UP
		if not assert_test_true(zone.opponent_side.is_card_overflow_point_visible(giant, inside)
				and not zone.opponent_side.is_card_overflow_point_visible(giant, outside)
				and giant.get_overflow_ray_hit(inside + ray, -ray) != null
				and giant.get_overflow_ray_hit(outside + ray, -ray) == null,
				"Preview picking must accept the extended margin and reject beyond either edge"):
			return false
	giant.card_representation.position = Vector3.ZERO
	view.scroll_grid_overflow(zone.ally_side, 100)
	view._advance_overflow_windows(2.0)
	await game.execute_move_card(preview_data[3], GameZone.e.GRAVEYARD_OPPONENT)
	view.refresh_overflow_grid(zone.opponent_side)
	view._advance_overflow_windows(0.0)
	return assert_test_true(window.content_columns == 5 and is_equal_approx(window.offset, 1.0)
			and is_equal_approx(window.visual_offset, 1.0),
			"Removing the last preview must clamp both target and visual offset to the combined extent")

func test_precombat_preview_restores_independent_camp_window() -> bool:
	var view: GameView = game.game_view
	var zone: CombatZone = view.combat_zones[0]
	var location: CombatLocationData = game.game_data.get_combat_location(0)
	location.isCombatStarted = true
	for index: int in range(6):
		createCardFromName("Goblin", GameZone.combat_zone_for(0, true), true)
		createCardFromName("Goblin", GameZone.camp_zone_for(0, false), false)
		var relic: CardData = CardLoaderAL.parse_card_data("Name:Camp relic %d\nTypes:Relic" % index)
		game.createCardData(relic, GameZone.camp_zone_for(0, false), false)
	await test_runner.get_tree().create_timer(0.5).timeout
	var camp: GridContainer3D = zone.opponent_camp
	var saved: VisualOverflowWindow = camp.overflow_window
	if not assert_test_true(saved != zone.ally_side.overflow_window and view.scroll_grid_overflow(camp, 2),
			"Started combat must provide an independently scrollable camp"):
		return false
	view._advance_grid_overflow(camp, [camp], 2.0)
	location.isCombatStarted = false
	await test_runner.get_tree().create_timer(0.4).timeout
	var combat: VisualOverflowWindow = zone.ally_side.overflow_window
	if not assert_test_true(camp.overflow_window == saved and camp.overflow_reference == null
			and camp.overflow_window != combat
			and is_equal_approx(saved.offset, 2.0) and is_equal_approx(saved.visual_offset, 2.0)
			and view.scroll_grid_overflow(zone.ally_side, 1)
			and is_equal_approx(combat.offset, 1.0),
			"Precombat fighter projection must use the combat window without replacing the saved Camp window"):
		return false
	await test_runner.get_tree().create_timer(0.4).timeout
	location.isCombatStarted = true
	await test_runner.get_tree().create_timer(0.5).timeout
	if not assert_test_true(camp.overflow_window == saved and camp.overflow_reference == null
			and is_equal_approx(saved.offset, 2.0) and is_equal_approx(saved.visual_offset, 2.0)
			and is_equal_approx(combat.offset, 1.0),
			"Starting combat must preserve the independent Camp window and its saved offset"):
		return false
	for card: Card in camp.get_card_positions():
		if not assert_test_true(card.position.is_equal_approx(camp.get_card_positions()[card])
				and card.card_representation.position.is_zero_approx(),
				"Restored real camp cards must settle at their saved slots without a double shift"):
			return false
	location.isCombatStarted = false
	location.isCombatResolved.value = true
	await test_runner.get_tree().create_timer(0.2).timeout
	return assert_test_true(camp.overflow_window == saved and camp.overflow_reference == null
			and is_equal_approx(saved.offset, 2.0) and is_zero_approx(combat.offset),
			"Resolved combat retains the camp offset and clamps the empty combat window")

func test_visual_overflow_wheel_focus_and_independent_windows() -> bool:
	var view: GameView = game.game_view
	var zone: CombatZone = view.combat_zones[0]
	game.game_data.get_combat_location(0).isCombatStarted = true
	var allied_side: GridContainer3D = zone.ally_side
	var opposing_side: GridContainer3D = zone.opponent_side
	var allied_camp: GridContainer3D = zone.ally_camp
	var opposing_camp: GridContainer3D = zone.opponent_camp
	for index: int in range(7):
		createCardFromName("Goblin", GameZone.combat_zone_for(0, true), true)
		createCardFromName("Goblin", GameZone.combat_zone_for(0, false), false)
	for index: int in range(5):
		createCardFromName("Goblin", GameZone.camp_zone_for(0, true), true)
		createCardFromName("Goblin", GameZone.camp_zone_for(0, false), false)
	view.refresh_overflow_grid(allied_side)
	view.refresh_overflow_grid(opposing_side)
	view.refresh_overflow_grid(allied_camp)
	view.refresh_overflow_grid(opposing_camp)
	await test_runner.get_tree().create_timer(0.2).timeout

	if not assert_test_equal(allied_side.overflow_window, opposing_side.overflow_window,
			"Combat sides must share one scroll window"):
		return false
	if not assert_test_true(allied_camp.overflow_window != opposing_camp.overflow_window
			and allied_camp.overflow_window != allied_side.overflow_window,
			"Camps and combat sides must use independent scroll windows"):
		return false
	if not assert_test_true(is_equal_approx(allied_side.get_overflow_width(), 4.0 * allied_side.spacing),
			"Wide battlefield view must expose four combat columns"):
		return false
	if not assert_test_true(allied_side.overflow_window.content_columns >= 7,
			"Grid extent must be calculated from actual card formation"):
		return false

	await _send_overflow_wheel(allied_side.to_global(Vector3(0.0, 0.1, 0.0)), MOUSE_BUTTON_WHEEL_DOWN)
	if not assert_test_equal(allied_side.overflow_window.offset, 1,
			"Wheel-down over a combat side must scroll one column"):
		return false
	if not assert_test_equal(opposing_side.overflow_window.offset, 1,
			"Scrolling either combat side must move its shared opponent window"):
		return false
	if not assert_test_true(view.scroll_grid_overflow(allied_side, 100),
			"Scrolling past the end must clamp to the final legal offset"):
		return false
	var last_side_offset: float = maxf(0.0, float(allied_side.overflow_window.content_columns)
			- allied_side.get_overflow_width() / allied_side.spacing)
	if not assert_test_equal(allied_side.overflow_window.offset, last_side_offset,
			"Combat overflow offset must clamp to the last complete window"):
		return false
	await _send_overflow_wheel(allied_camp.to_global(Vector3(0.0, 0.1, 0.0)), MOUSE_BUTTON_WHEEL_DOWN)
	if not assert_test_equal(allied_camp.overflow_window.offset, 1,
			"Wheel-down over a Camp must scroll that Camp"):
		return false
	if not assert_test_equal(opposing_camp.overflow_window.offset, 0,
			"Scrolling one Camp must not move the other Camp"):
		return false
	if not assert_test_equal(allied_side.overflow_window.offset, last_side_offset,
			"Scrolling a Camp must not move the shared combat sides"):
		return false

	var focus_key := InputEventKey.new()
	focus_key.pressed = true
	focus_key.keycode = KEY_1
	game.player_control._unhandled_input(focus_key)
	await test_runner.get_tree().create_timer(0.5).timeout
	for focused_zone: CombatZone in view.combat_zones:
		for grid: GridContainer3D in [focused_zone.ally_side, focused_zone.opponent_side,
				focused_zone.ally_camp, focused_zone.opponent_camp]:
			if not assert_test_true(is_equal_approx(grid.get_overflow_width(), 10.0 * grid.spacing),
					"Keyboard focus must expand every battlefield window to ten columns"):
				return false
	var wide_key := InputEventKey.new()
	wide_key.pressed = true
	wide_key.keycode = KEY_4
	game.player_control._unhandled_input(wide_key)
	await test_runner.get_tree().create_timer(0.5).timeout
	for overview_zone: CombatZone in view.combat_zones:
		for grid: GridContainer3D in [overview_zone.ally_side, overview_zone.opponent_side,
				overview_zone.ally_camp, overview_zone.opponent_camp]:
			if not assert_test_true(is_equal_approx(grid.get_overflow_width(), 4.0 * grid.spacing),
					"Returning to overview must restore every four-column window"):
				return false
	return true

func _step_focus_for_overflow(view: GameView, delta: float) -> void:
	# Manual stepping gives exact tween samples without depending on frame rate.
	if view._focus_tween and view._focus_tween.is_valid():
		view._focus_tween.pause()
		view._focus_tween.custom_step(delta)
	for zone: CombatZone in view.combat_zones:
		if zone._resize_tween and zone._resize_tween.is_valid():
			zone._resize_tween.pause()
			zone._resize_tween.custom_step(delta)

func _assert_progressive_overflow_sample(view: GameView, card: Card, columns: float, stage: String) -> bool:
	var peek_width: float = (card.card_representation.mesh as PlaneMesh).size.x / 3.0
	for zone: CombatZone in view.combat_zones:
		for grid: GridContainer3D in [zone.ally_side, zone.opponent_side, zone.ally_camp, zone.opponent_camp]:
			var bounds: Vector2 = grid.get_overflow_bounds()
			var expected_width: float = columns * grid.spacing
			if not assert_test_true(is_equal_approx(grid.get_overflow_width(), expected_width)
					and is_equal_approx(bounds.x, -grid.spacing / 2.0 - peek_width)
					and is_equal_approx(bounds.y, expected_width - grid.spacing / 2.0 + peek_width)
					and is_equal_approx(grid.overflow_window.get_maximum_offset(),
						maxf(0.0, float(grid.overflow_window.content_columns) - columns)),
					"%s must reveal one-third of a card at both edges without changing scroll limits" % stage):
				return false
			for edge: float in [-grid.spacing / 2.0, expected_width - grid.spacing / 2.0]:
				var direction: float = -1.0 if edge < 0.0 else 1.0
				if not assert_test_true(grid.is_overflow_point_visible(
						grid.to_global(Vector3(edge + direction * peek_width * 0.9, 0.1, 0.0))),
						"%s must allow picking inside the added edge reveal" % stage):
					return false
				if not assert_test_false(grid.is_overflow_point_visible(
						grid.to_global(Vector3(edge + direction * peek_width * 1.1, 0.1, 0.0))),
						"%s must still reject picking beyond the extended mask" % stage):
					return false
	var card_grid: GridContainer3D = GridContainer3D.grid_for_card(card)
	var card_bounds: Vector2 = card_grid.get_overflow_bounds()
	# Put the card across the moving edge so both visible and clipped portions
	# are tested at the same sample, independent of formation animations.
	card.card_representation.global_position = card_grid.to_global(Vector3(card_bounds.y, 0.1, 0.0))
	var clipper: CardOverflowClip = card.get_node("CardOverflowClip") as CardOverflowClip
	if not assert_test_not_null(clipper, "%s requires a card overflow clipper" % stage):
		return false
	clipper._process(0.0)
	var surface: ShaderMaterial = card.card_representation.get_surface_override_material(0) as ShaderMaterial
	var badge: ShaderMaterial = card.stats_badge.get_surface_override_material(0) as ShaderMaterial
	if not assert_test_true(surface != null and badge != null, "%s requires both card and badge materials" % stage):
		return false
	var normal: Vector3 = (card_grid.global_basis.inverse().transposed() * Vector3.RIGHT).normalized()
	var minimum: float = card_grid.to_global(Vector3(card_bounds.x, 0.0, 0.0)).dot(normal)
	var maximum: float = card_grid.to_global(Vector3(card_bounds.y, 0.0, 0.0)).dot(normal)
	for material: ShaderMaterial in [surface, badge]:
		if not assert_test_true(material.get_shader_parameter("overflow_clip_enabled")
				and material.get_shader_parameter("overflow_normal") == normal
				and is_equal_approx(material.get_shader_parameter("overflow_min"), minimum)
				and is_equal_approx(material.get_shader_parameter("overflow_max"), maximum),
				"%s card and integrated badge shaders must use the moving clip planes" % stage):
			return false
	var inside: Vector3 = card_grid.to_global(Vector3(card_bounds.y - 0.05, 0.1, 0.0))
	var outside: Vector3 = card_grid.to_global(Vector3(card_bounds.y + 0.05, 0.1, 0.0))
	var ray_delta: Vector3 = card.card_representation.global_basis * Vector3.UP
	if not assert_test_true(card_grid.is_overflow_point_visible(inside)
			and not card_grid.is_overflow_point_visible(outside)
			and card.is_overflow_point_visible(inside) and not card.is_overflow_point_visible(outside)
			and card.get_overflow_ray_hit(inside + ray_delta, -ray_delta) != null
			and card.get_overflow_ray_hit(outside + ray_delta, -ray_delta) == null,
			"%s geometry and card ray hits must agree with the moving edge" % stage):
		return false
	return true

func test_focus_overflow_halfway_tracks_resize_and_clip_planes() -> bool:
	var view: GameView = game.game_view
	var grid: GridContainer3D = view.combat_zones[0].ally_side
	var data: CardData = null
	for index: int in range(8):
		data = createCardFromName("Goblin", GameZone.combat_zone_for(0, true), true)
	view.refresh_overflow_grid(grid)
	await test_runner.get_tree().create_timer(0.3).timeout
	var card: Card = view.get_card_view(data)
	if not assert_test_not_null(card, "Overflow sample must have a card view"):
		return false
	card.ensure_overflow_clipper()
	view.set_battlefield_focus(0, 1.0)
	_step_focus_for_overflow(view, 0.5)
	var zone: CombatZone = view.combat_zones[0]
	var floor: QuadMesh = zone.floor_mesh.mesh as QuadMesh
	var floor_progress: float = (floor.size.x - zone.get_compact_width()) \
			/ (zone._base_mesh_size.x - zone.get_compact_width())
	if not assert_test_true(is_equal_approx(floor_progress, 0.5),
			"Expansion sample must be halfway through the floor resize"):
		return false
	if not _assert_progressive_overflow_sample(view, card, 4.0 + 6.0 * floor_progress, "Halfway expansion"):
		return false
	_step_focus_for_overflow(view, 0.5)
	view.set_battlefield_focus(-1, 1.0)
	_step_focus_for_overflow(view, 0.5)
	floor_progress = (zone._base_mesh_size.x - floor.size.x) \
			/ (zone._base_mesh_size.x - zone.get_compact_width())
	if not assert_test_true(is_equal_approx(floor_progress, 0.5),
			"Shrink sample must be halfway through the floor resize"):
		return false
	return _assert_progressive_overflow_sample(view, card, 10.0 - 6.0 * floor_progress, "Halfway shrink")

func _assert_focus_hand_unchanged(hand: CardHand, bounds: Vector2, positions: Dictionary[Card, Vector3], stage: String) -> bool:
	if not assert_test_true(hand.overflow_window.capacity == 7 and hand.overflow_window.offset == 1
			and is_equal_approx(hand.overflow_window.visual_offset, 1.0)
			and hand.get_overflow_bounds().is_equal_approx(bounds)
			and hand.get_card_positions() == positions,
			"%s must not alter the scrolled hand window or layout" % stage):
		return false
	for card: Card in positions:
		if not assert_test_true(card.position.is_equal_approx(positions[card]),
				"%s must keep hand cards at their independent scrolled positions" % stage):
			return false
	return true

func test_focus_overflow_reversal_preserves_scrolled_windows_and_hand() -> bool:
	var view: GameView = game.game_view
	var zone: CombatZone = view.combat_zones[0]
	game.game_data.get_combat_location(0).isCombatStarted = true
	var allied: Array[Card] = []
	var opposing: Array[Card] = []
	for index: int in range(12):
		allied.append(view.get_card_view(createCardFromName("Goblin", GameZone.combat_zone_for(0, true), true)))
		opposing.append(view.get_card_view(createCardFromName("Goblin", GameZone.combat_zone_for(0, false), false)))
	for index: int in range(11):
		createCardFromName("Goblin", GameZone.camp_zone_for(0, true), true)
		createCardFromName("Goblin", GameZone.camp_zone_for(0, false), false)
	for index: int in range(9):
		createTestCard("Focus hand %d" % index)
	await _wait_for_hand_groups()
	await test_runner.get_tree().create_timer(0.5).timeout
	var hand: CardHand = view.player_hand
	var window: VisualOverflowWindow = zone.ally_side.overflow_window
	if not assert_test_true(window == zone.opponent_side.overflow_window
			and view.scroll_grid_overflow(zone.opponent_side, 100)
			and view.scroll_grid_overflow(zone.ally_camp, 2)
			and view.scroll_grid_overflow(zone.opponent_camp, 1)
			and hand.scroll_overflow(1), "Each window must start independently scrolled"):
		return false
	view._advance_grid_overflow(zone.ally_side, [zone.ally_side, zone.opponent_side], 2.0)
	view._advance_grid_overflow(zone.ally_camp, [zone.ally_camp], 2.0)
	view._advance_grid_overflow(zone.opponent_camp, [zone.opponent_camp], 2.0)
	view.snap_hand_overflow(hand)
	var hand_bounds: Vector2 = hand.get_overflow_bounds()
	var hand_positions: Dictionary[Card, Vector3] = hand.get_card_positions()
	if not assert_test_true(is_equal_approx(window.offset, 8.0) and is_equal_approx(window.visual_offset, 8.0),
			"Shared combat must begin at its settled overview end"):
		return false
	view.set_battlefield_focus(0, 1.0)
	_step_focus_for_overflow(view, 0.5)
	if not assert_test_true(is_equal_approx(window.offset, 5.0)
			and is_equal_approx(window.visual_offset, 5.0)
			and is_equal_approx(zone.ally_camp.overflow_window.offset, 2.0)
			and is_equal_approx(zone.opponent_camp.overflow_window.offset, 1.0),
			"Expansion must clamp the shared scrolled end fractionally without coupling camps"):
		return false
	if not _assert_focus_hand_unchanged(hand, hand_bounds, hand_positions, "Halfway expansion"):
		return false
	view.set_battlefield_focus(-1, 1.0)
	_step_focus_for_overflow(view, 0.5)
	if not assert_test_true(is_equal_approx(zone.ally_side.get_overflow_width(), 5.5 * zone.ally_side.spacing)
			and is_equal_approx(window.offset, 5.0) and is_equal_approx(window.visual_offset, 5.0)
			and is_equal_approx(window.get_maximum_offset(), 6.5),
			"Reversing expansion must resize from the current width without restoring a discarded offset"):
		return false
	if not _assert_focus_hand_unchanged(hand, hand_bounds, hand_positions, "Interrupted shrink"):
		return false
	view.set_battlefield_focus(2, 1.0)
	_step_focus_for_overflow(view, 0.5)
	if not assert_test_true(is_equal_approx(zone.ally_side.get_overflow_width(), 7.75 * zone.ally_side.spacing)
			and is_equal_approx(window.offset, 4.25) and is_equal_approx(window.visual_offset, 4.25),
			"Reversing shrink must continue from its sampled width and reclamp both offsets"):
		return false
	if not _assert_focus_hand_unchanged(hand, hand_bounds, hand_positions, "Reversed expansion"):
		return false
	_step_focus_for_overflow(view, 0.5)
	if not assert_test_true(is_equal_approx(window.offset, 2.0) and is_equal_approx(window.visual_offset, 2.0)
			and is_equal_approx(zone.ally_camp.overflow_window.offset, 1.0)
			and is_equal_approx(zone.opponent_camp.overflow_window.offset, 1.0),
			"Completed expansion must clamp each window to its own final extent"):
		return false
	for focused_zone: CombatZone in view.combat_zones:
		for grid: GridContainer3D in [focused_zone.ally_side, focused_zone.opponent_side,
				focused_zone.ally_camp, focused_zone.opponent_camp]:
			if not assert_test_true(is_equal_approx(grid.get_overflow_width(), 10.0 * grid.spacing),
					"Interrupted expansion must settle every grid at its full width"):
				return false
	view.set_battlefield_focus(-1, 1.0)
	_step_focus_for_overflow(view, 1.0)
	await test_runner.get_tree().create_timer(0.5).timeout
	if not assert_test_true(is_equal_approx(zone.ally_side.get_overflow_width(), 4.0 * zone.ally_side.spacing)
			and is_equal_approx(window.offset, 2.0) and is_equal_approx(window.visual_offset, 2.0)
			and zone.opponent_side.overflow_window == window
			and is_equal_approx(zone.ally_camp.overflow_window.offset, 1.0)
			and is_equal_approx(zone.opponent_camp.overflow_window.offset, 1.0),
			"Completed shrink must retain coherent shared and independent window offsets"):
		return false
	for overview_zone: CombatZone in view.combat_zones:
		for grid: GridContainer3D in [overview_zone.ally_side, overview_zone.opponent_side,
				overview_zone.ally_camp, overview_zone.opponent_camp]:
			if not assert_test_true(is_equal_approx(grid.get_overflow_width(), 4.0 * grid.spacing),
					"Completed shrink must restore every compact grid width"):
				return false
	for index: int in range(allied.size()):
		if not assert_test_true(allied[index].position.is_equal_approx(zone.ally_side.get_card_positions()[allied[index]])
				and opposing[index].position.is_equal_approx(zone.opponent_side.get_card_positions()[opposing[index]])
				and allied[index].card_representation.position.is_zero_approx()
				and opposing[index].card_representation.position.is_zero_approx(),
				"Both previously scrolled combat rows must settle at current window slots"):
			return false
	return _assert_focus_hand_unchanged(hand, hand_bounds, hand_positions, "Completed shrink")

func test_visual_overflow_giant_clipping_and_collision_isolation() -> bool:
	var grid: GridContainer3D = game.game_view.combat_zones[0].ally_side
	for index: int in range(3):
		createCardFromName("Goblin", GameZone.combat_zone_for(0, true), true)
	var giant_data: CardData = createCardFromName("Goblin", GameZone.combat_zone_for(0, true), true)
	giant_data._keywords.append("Giant")
	for index: int in range(3):
		createCardFromName("Goblin", GameZone.combat_zone_for(0, true), true)
	game.game_view.refresh_overflow_grid(grid)
	await test_runner.get_tree().create_timer(0.2).timeout
	var giant: Card = game.game_view.get_card_view(giant_data)
	if not assert_test_not_null(giant, "Giant must have a battlefield view"):
		return false
	if not assert_test_equal(giant_data.get_combat_size(), 2,
			"Giant must occupy two logical combat columns"):
		return false
	if not assert_test_true(grid.get_required_columns() >= 8,
			"Grid extent must account for both Giant columns"):
		return false

	var bounds: Vector2 = grid.get_overflow_bounds()
	var visible_piece: Vector3 = giant.card_representation.to_global(Vector3(-0.2, 0.0, 0.0))
	var clipped_piece: Vector3 = giant.card_representation.to_global(Vector3(0.2, 0.0, 0.0))
	if not assert_test_true(giant.is_overflow_point_visible(visible_piece),
			"The visible portion of a partially clipped Giant must remain pickable"):
		return false
	if not assert_test_false(giant.is_overflow_point_visible(clipped_piece),
			"The portion of a Giant beyond the window edge must not be pickable"):
		return false
	if not assert_test_false(grid.is_overflow_point_visible(
			grid.to_global(Vector3(bounds.y + 0.05, 0.1, 0.0))),
			"Geometry beyond the visual window must be rejected by the container hit test"):
		return false

	var clipper: CardOverflowClip = giant.get_node("CardOverflowClip") as CardOverflowClip
	var other: Card = game.game_view.get_card_view(
			game.game_data.get_cards_in_zone(GameZone.combat_zone_for(0, true))[0])
	var other_clipper: CardOverflowClip = other.get_node("CardOverflowClip") as CardOverflowClip
	clipper._process(0.016)
	other_clipper._process(0.016)
	var surface: ShaderMaterial = giant.card_representation.get_surface_override_material(0) as ShaderMaterial
	var normal: Vector3 = (grid.global_basis.inverse().transposed() * Vector3.RIGHT).normalized()
	var clip_min: float = surface.get_shader_parameter("overflow_min")
	var clip_max: float = surface.get_shader_parameter("overflow_max")
	if not assert_test_true(surface.get_shader_parameter("overflow_clip_enabled")
			and clip_max > clip_min
			and is_equal_approx(clip_min, grid.to_global(Vector3(bounds.x, 0.0, 0.0)).dot(normal))
			and is_equal_approx(clip_max, grid.to_global(Vector3(bounds.y, 0.0, 0.0)).dot(normal)),
			"Card surface shader bounds must match the actual transformed overflow window"):
		return false

	var label := Label3D.new()
	label.text = "CLIP"
	label.font_size = 64
	label.pixel_size = 0.002
	label.position = Vector3(0.0, 0.1, 0.0)
	giant.card_representation.add_child(label)
	clipper._process(0.016)
	var label_state: Dictionary = clipper._label_state.get(label.get_instance_id(), {})
	if not assert_test_true(label.layers == 0 and label_state.has("quad")
			and label_state.has("viewport") and label_state.has("control")
			and (label_state["quad"] as MeshInstance3D).visible,
			"An edge-crossing Label3D must be hidden and rendered through its clipped proxy"):
		return false
	var proxy_material: ShaderMaterial = (label_state["quad"] as MeshInstance3D).material_override as ShaderMaterial
	if not assert_test_true(proxy_material.get_shader_parameter("overflow_clip_enabled")
			and is_equal_approx(proxy_material.get_shader_parameter("overflow_min"), clip_min)
			and is_equal_approx(proxy_material.get_shader_parameter("overflow_max"), clip_max),
			"Label proxy must use the same clipping bounds as card geometry"):
		return false
	var visible_pick: Node3D = await _overflow_pick_at(visible_piece, Card)
	if not assert_test_equal(visible_pick, giant,
			"Physics hit-testing must still pick the visible portion of a partially clipped card"):
		return false
	var backing := StaticBody3D.new()
	backing.collision_layer = 1
	backing.collision_mask = 0
	var backing_shape := CollisionShape3D.new()
	var backing_box := BoxShape3D.new()
	backing_box.size = Vector3(2.0, 0.002, 2.0)
	backing_shape.shape = backing_box
	backing.add_child(backing_shape)
	game.game_view.add_child(backing)
	var camera: Camera3D = game.player_control.camera
	var ray_direction: Vector3 = camera.project_ray_normal(camera.unproject_position(clipped_piece))
	backing.global_position = clipped_piece + ray_direction * 0.02
	backing.global_basis = grid.global_basis
	var clipped_pick: Node3D = await _overflow_pick_at(clipped_piece, Card)
	var ray_origin: Vector3 = camera.project_ray_origin(camera.unproject_position(clipped_piece))
	var query: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(
			ray_origin, ray_origin + ray_direction * 1000.0, 1)
	query.collide_with_areas = true
	var raw_hit: Dictionary = camera.get_world_3d().direct_space_state.intersect_ray(query)
	if not assert_test_equal(raw_hit.get("collider"), giant,
			"The clipped Giant must be the first raw physics hit"):
		return false
	var behind_pick: Node3D = await _overflow_pick_at(clipped_piece, Node3D)
	if not assert_test_null(clipped_pick,
			"Physics hit-testing must reject the Giant's clipped portion"):
		return false
	if not assert_test_equal(behind_pick, backing,
			"Rejecting a clipped card hit must continue the ray to objects behind it (got %s)" % behind_pick):
		return false

	var giant_shape: BoxShape3D = giant.collision_shape_3d.shape as BoxShape3D
	var other_shape: BoxShape3D = other.collision_shape_3d.shape as BoxShape3D
	if not assert_test_true(giant_shape != other_shape,
			"Each card view must own a distinct collision-shape resource"):
		return false
	var other_size: Vector3 = other_shape.size
	var restored_base: BoxShape3D = clipper._base_collision_shape as BoxShape3D
	var other_base_shape: BoxShape3D = other_clipper._base_collision_shape as BoxShape3D
	var other_base_size: Vector3 = other_base_shape.size
	var changed_base_size := Vector3(0.8, 0.03, 0.92)
	clipper.set_base_collision_size(changed_base_size)
	if not assert_test_equal(other_shape.size, other_size,
			"Changing one overflow card's saved pick shape must not resize another card"):
		return false
	grid.overflow_window = null
	clipper._process(0.016)
	other_clipper._process(0.016)
	return assert_test_true(giant.collision_shape_3d.shape == restored_base
			and (giant.collision_shape_3d.shape as BoxShape3D).size == changed_base_size
			and other.collision_shape_3d.shape == other_base_shape and other_base_shape.size == other_base_size,
			"Leaving overflow must restore only this card's saved pick shape")

func test_visual_overflow_integrated_badge_continuous_lifetime_and_clipping() -> bool:
	var grid: GridContainer3D = game.game_view.combat_zones[0].ally_side
	game.game_data.get_combat_location(0).isCombatStarted = true
	var data: CardData = createCardFromName("Goblin", GameZone.combat_zone_for(0, true), true)
	data._keywords.append("Giant")
	game.game_view.refresh_overflow_grid(grid)
	await test_runner.get_tree().create_timer(0.2).timeout
	var card: Card = game.game_view.get_card_view(data)
	card.ensure_overflow_clipper()
	var clipper: CardOverflowClip = card.get_node("CardOverflowClip") as CardOverflowClip
	grid.rotation.y += 0.23
	grid.scale = Vector3(1.3, 1.0, 0.8)
	card.card_representation.scale = Vector3(1.8, 1.0, 1.5)
	var bounds: Vector2 = grid.get_overflow_bounds()
	card.card_representation.global_position = grid.to_global(Vector3((bounds.x + bounds.y) / 2.0, 0.1, 0.0))
	clipper._process(0.016)
	var labels: Array[Label3D] = [card.power_value, card.stats_separator, card.life_value]
	var viewport: SubViewport = card._stats_badge_viewport
	var canvas: StatsBadgeSurface = card._stats_badge_surface
	var material: ShaderMaterial = card.stats_badge.get_surface_override_material(0) as ShaderMaterial
	var texture: Texture2D = material.get_shader_parameter("card_texture")
	var signature: Array = canvas._signature.duplicate(true)
	viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
	if not assert_test_true(viewport != null and canvas != null
			and texture == viewport.get_texture() and material.shader == Card.STATS_BADGE_SHADER,
			"Badge must be prepared as one cached textured surface before edge movement"):
		return false
	card.stats_badge.show()
	var surface: ShaderMaterial = card.card_representation.get_surface_override_material(0) as ShaderMaterial
	var normal: Vector3 = (grid.global_basis.inverse().transposed() * Vector3.RIGHT).normalized()
	var minimum: float = grid.to_global(Vector3(bounds.x, 0.0, 0.0)).dot(normal)
	var maximum: float = grid.to_global(Vector3(bounds.y, 0.0, 0.0)).dot(normal)
	for side: int in [-1, 1]:
		var edge: float = bounds.x if side == -1 else bounds.y
		# Sweep the badge itself through both edges, including tiny overlap.
		var badge_bounds: AABB = card.stats_badge.mesh.get_aabb()
		var badge_min: float = INF
		var badge_max: float = -INF
		for index: int in range(8):
			var endpoint: float = grid.to_local(card.stats_badge.to_global(
				badge_bounds.get_endpoint(index))).x
			badge_min = minf(badge_min, endpoint)
			badge_max = maxf(badge_max, endpoint)
		var badge_half_width: float = (badge_max - badge_min) / 2.0
		for offset: float in [badge_half_width + 0.02, badge_half_width - 0.001,
				0.0, -badge_half_width - 0.02, badge_half_width + 0.02]:
			var center: float = grid.to_local(card.stats_badge.global_position).x
			card.card_representation.global_position += grid.global_basis * Vector3(
				edge + float(side) * offset - center, 0.0, 0.0)
			clipper._process(0.016)
			canvas.sync()
			if not assert_test_true(card._stats_badge_viewport == viewport
					and card._stats_badge_surface == canvas
					and card.stats_badge.get_surface_override_material(0) == material
					and material.get_shader_parameter("card_texture") == texture
					and canvas._signature == signature
					and viewport.render_target_update_mode == SubViewport.UPDATE_DISABLED
					and not clipper._mesh_state.has(card.stats_badge),
					"Edge crossing must not create, replace or dirty the integrated badge"):
				return false
			for label: Label3D in labels:
				if not assert_test_true(label.layers == 0
						and not clipper._label_state.has(label.get_instance_id()),
						"Native stats must never draw or acquire per-edge proxies"):
					return false
			var badge_clip_enabled: bool = bool(material.get_shader_parameter("overflow_clip_enabled"))
			var badge_normal: Vector3 = material.get_shader_parameter("overflow_normal")
			var badge_minimum: float = material.get_shader_parameter("overflow_min")
			var badge_maximum: float = material.get_shader_parameter("overflow_max")
			var surface_clip_enabled: bool = bool(surface.get_shader_parameter("overflow_clip_enabled"))
			var clipping_matches: bool = badge_clip_enabled and badge_normal == normal \
				and is_equal_approx(badge_minimum, minimum) \
				and is_equal_approx(badge_maximum, maximum) and surface_clip_enabled
			var clipping_details: String = " (side=%d offset=%s active=%s; badge enabled=%s normal=%s min=%s max=%s; expected normal=%s min=%s max=%s; surface enabled=%s)" % [
				side, str(offset), str(clipper._active), str(badge_clip_enabled),
				str(badge_normal), str(badge_minimum), str(badge_maximum),
				str(normal), str(minimum), str(maximum), str(surface_clip_enabled)]
			if not assert_test_true(clipping_matches,
					"Integrated badge must continuously use the transformed card clip planes" + clipping_details):
				return false
	card.stats_badge.hide()
	card.overflow_clip_exempt = true
	clipper._process(0.016)
	if not assert_test_true(not material.get_shader_parameter("overflow_clip_enabled")
			and not card.stats_badge.visible and card.power_value.layers == 0,
			"Exemption must disable clipping without revealing hidden badges or native stats"):
		return false
	card.overflow_clip_exempt = false
	card.stats_badge.show()
	var animator: CardAnimator = card.getAnimator()
	var saved_state: CardAnimator.AnimationState = animator.current_state
	animator.current_state = CardAnimator.AnimationState.PLAYER_CONTROLLED
	clipper._process(0.016)
	if not assert_test_true(not material.get_shader_parameter("overflow_clip_enabled")
			and card.stats_badge.get_surface_override_material(0) == material,
			"Detached presentation must keep the same badge while disabling clipping"):
		animator.current_state = saved_state
		return false
	var selection_clipped: bool = await game.interactions.run(InteractionCoordinator.Kind.SELECTION,
		func(_session: InteractionCoordinator.Session) -> bool:
			clipper._process(0.016)
			return material.get_shader_parameter("overflow_clip_enabled"), data)
	animator.current_state = saved_state
	if not assert_test_true(selection_clipped and card.power_value.layers == 0,
			"Selection must clip detached badges without restoring native text"):
		return false
	grid.overflow_window = null
	clipper._process(0.016)
	return assert_test_true(card._stats_badge_viewport == viewport
			and card.stats_badge.get_surface_override_material(0) == material
			and not material.get_shader_parameter("overflow_clip_enabled"),
			"Leaving overflow must retain exactly the same prepared badge surface")

func test_integrated_badge_content_style_updates_and_cleanup() -> bool:
	var data: CardData = createCardFromName("Goblin", GameZone.camp_zone_for(0, true))
	await test_runner.get_tree().create_timer(0.2).timeout
	var card: Card = game.game_view.get_card_view(data)
	var viewport: SubViewport = card._stats_badge_viewport
	var canvas: StatsBadgeSurface = card._stats_badge_surface
	var material: ShaderMaterial = card.stats_badge.get_surface_override_material(0) as ShaderMaterial
	var texture: Texture2D = material.get_shader_parameter("card_texture")
	data.power = 123
	card.pending_combat_damage = 1
	card.updateDisplay()
	if not assert_test_true(canvas._draw_labels[0]["text"] == "123"
			and canvas._draw_labels[2]["text"] == card.life_value.text
			and canvas._draw_labels[0]["color"] == card.power_value.modulate
			and canvas._draw_labels[0]["position"] == Vector2(card.power_value.position.x, card.power_value.position.z)
			and viewport.size.x == ceili((card.stats_badge.mesh as PlaneMesh).size.x * StatsBadgeSurface.PIXELS_PER_UNIT)
			and material.get_shader_parameter("card_texture") == texture
			and viewport.render_target_update_mode == SubViewport.UPDATE_ONCE,
			"Stat updates must redraw all content and stat colors together"):
		return false
	card.power_value.font_size += 4
	card.life_value.modulate = Color.GREEN
	card.stats_separator.visible = false
	# The scene's original background material may be shared by other cards.
	canvas.background = canvas.background.duplicate() as StandardMaterial3D
	canvas.background.albedo_color = Color(0.3, 0.1, 0.1)
	canvas.sync()
	if not assert_test_true(canvas._draw_labels[0]["font_size"] == card.power_value.font_size
			and canvas._draw_labels[0]["pixel_size"] == card.power_value.pixel_size
			and canvas._draw_labels[0]["outline_size"] == card.power_value.outline_size
			and canvas._draw_labels[2]["color"] == Color.GREEN
			and not canvas._draw_labels[1]["visible"]
			and canvas._background_color == canvas.background.albedo_color,
			"Style and reference visibility changes must update the same cached canvas"):
		return false
	viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
	canvas.sync()
	if not assert_test_equal(viewport.render_target_update_mode, SubViewport.UPDATE_DISABLED,
			"Unchanged badges must not request another viewport render"):
		return false
	data.is_facedown = true
	card.updateDisplay()
	if not assert_test_true(not card.stats_badge.visible
			and card.power_value.layers == 0
			and card.stats_badge.get_surface_override_material(0) == material,
			"Face-down updates must hide the complete surface without replacing it"):
		return false
	# A standalone card verifies ownership without disrupting the game's view map.
	var scene: PackedScene = load("res://Game/scenes/Card.tscn")
	var disposable: Card = scene.instantiate() as Card
	game.game_view.add_child(disposable)
	if not assert_test_true(disposable._stats_badge_viewport != null
			and not disposable.has_node("CardOverflowClip")
			and disposable.power_value.layers == 0
			and disposable._stats_badge_viewport.render_target_update_mode == SubViewport.UPDATE_ONCE,
			"A badge must be prepared during card readiness, before entering overflow"):
		disposable.queue_free()
		return false
	var owned_viewport: WeakRef = weakref(disposable._stats_badge_viewport)
	var owned_canvas: WeakRef = weakref(disposable._stats_badge_surface)
	disposable.queue_free()
	await test_runner.get_tree().process_frame
	await test_runner.get_tree().process_frame
	return assert_test_true(owned_viewport.get_ref() == null and owned_canvas.get_ref() == null,
			"Freeing a card must free its persistent badge viewport and canvas")

func test_visual_overflow_hand_groups_effect_scroll_and_selection() -> bool:
	var hand: CardHand = game.game_view.player_hand
	var cards: Array[CardData] = []
	for index: int in range(11):
		cards.append(createTestCard("Overflow %02d" % index))
	var duplicate: CardData = createTestCard("Overflow 00")
	await _wait_for_hand_groups()
	await test_runner.get_tree().create_timer(0.2).timeout
	var group_leader: Card = game.game_view.get_card_view(cards[0])
	var offscreen: Card = game.game_view.get_card_view(cards[10])
	var positions: Dictionary[Card, Vector3] = hand.get_card_positions()
	if not assert_test_true(hand.overflow_window != null and hand.overflow_window.capacity == 7,
			"Player hand must show seven columns at a time"):
		return false
	if not assert_test_equal(positions.size(), 11,
			"Overflow must retain each unique hand group while equivalent copies remain grouped"):
		return false
	var visible_group_count: int = 0
	for data: CardData in cards:
		var representative: Card = game.game_view.get_card_view(data)
		if hand.is_overflow_point_visible(representative.global_position):
			visible_group_count += 1
	if not assert_test_equal(visible_group_count, 7,
			"Exactly seven hand-group representatives must have visible centers in the initial window"):
		return false
	if not assert_test_true(group_leader._hand_group_label.visible
			and group_leader._hand_group_label.text == "x2",
			"Hand grouping must coexist with overflow and retain the actual copy count"):
		return false
	if not assert_test_false(offscreen.is_overflow_point_visible(offscreen.global_position),
			"A fully offscreen hand card must not pass the window geometry hit test"):
		return false
	var offscreen_pick: Node3D = await _overflow_pick_at(offscreen.global_position, Card)
	if not assert_test_null(offscreen_pick,
			"Physics picking for hover/click must not return a fully offscreen hand card"):
		return false

	await _send_overflow_wheel(hand.to_global(Vector3.ZERO), MOUSE_BUTTON_WHEEL_DOWN)
	if not assert_test_equal(hand.overflow_window.offset, 1,
			"Wheel-down over the hand must advance its independent window"):
		return false
	if not assert_test_equal(game.game_view.combat_zones[0].ally_side.overflow_window.offset, 0,
			"Hand scrolling must not move battlefield overflow"):
		return false
	hand.overflow_window.set_offset(0)
	game.game_view.snap_hand_overflow(hand)

	var presentation: GameScenePresentation = game.presentation as GameScenePresentation
	presentation._effect_scroll_stack.append(false)
	var first_effect_scroll: bool = presentation._maybe_scroll_to_movement(cards[8])
	var second_effect_scroll: bool = presentation._maybe_scroll_to_movement(cards[10])
	var effect_offset: int = hand.overflow_window.offset
	presentation._effect_scroll_stack.pop_back()
	if not assert_test_true(first_effect_scroll and not second_effect_scroll and effect_offset == 2,
			"An effect must reveal its first offscreen hand card only, without advancing for later affected cards"):
		return false

	hand.overflow_window.set_offset(0)
	game.game_view.snap_hand_overflow(hand)
	var results: Array = []
	var request: SelectionRequest = SelectionRequest.new().with_pool([cards[0], cards[10]]).with_count(1)
	_run_managed_selection(results, request)
	if not await waitForSelectionStart(30):
		return false
	if not assert_test_equal(hand.overflow_window.offset, 0,
			"Opening a player selection must not automatically scroll to its offscreen card"):
		game.cancelSelection()
		return false
	var selected_view: Card2D = null
	for child: Node in game.selection_manager.container_visualizer.h_box_container.get_children():
		if child is Card2D and (child as Card2D).cardData == cards[10]:
			selected_view = child as Card2D
			break
	if not assert_test_not_null(selected_view,
			"Selection UI must expose the actual offscreen hand card without moving the hand window"):
		game.cancelSelection()
		return false
	selected_view.card_clicked.emit(selected_view)
	game.selection_manager.validate_selection()
	await test_runner.get_tree().process_frame
	if not assert_test_true(results == [[cards[10]]] and hand.overflow_window.offset == 0,
			"Selecting an offscreen real copy must resolve without auto-scrolling"):
		return false
	var moved_offscreen_card: bool = await game.execute_move_card(cards[10], GameZone.e.GRAVEYARD_PLAYER)
	return assert_test_true(moved_offscreen_card
			and cards[10].current_zone == GameZone.e.GRAVEYARD_PLAYER
			and duplicate.current_zone == GameZone.e.HAND_PLAYER,
			"Gameplay movement must still affect the real offscreen card without moving its grouped copy")

func test_visual_overflow_scroll_moves_both_combat_sides_smoothly() -> bool:
	var view: GameView = game.game_view
	var zone: CombatZone = view.combat_zones[0]
	var allied_side: GridContainer3D = zone.ally_side
	var opposing_side: GridContainer3D = zone.opponent_side
	var allied_cards: Array[Card] = []
	var opposing_cards: Array[Card] = []
	for index: int in range(6):
		var allied_data: CardData = createCardFromName(
				"Goblin", GameZone.combat_zone_for(0, true), true)
		var opposing_data: CardData = createCardFromName(
				"Goblin", GameZone.combat_zone_for(0, false), false)
		allied_cards.append(view.get_card_view(allied_data))
		opposing_cards.append(view.get_card_view(opposing_data))
	view.refresh_overflow_grid(allied_side)
	view.refresh_overflow_grid(opposing_side)
	await test_runner.get_tree().create_timer(0.5).timeout

	var window: VisualOverflowWindow = allied_side.overflow_window
	if not assert_test_true(window != null and opposing_side.overflow_window == window
			and window.content_columns >= 6
			and is_equal_approx(allied_side.get_overflow_width(), 4.0 * allied_side.spacing),
			"Combat overflow must have a shared, scrollable window"):
		return false
	var allied_start: Vector3 = allied_cards[0].position
	var opposing_start: Vector3 = opposing_cards[0].position
	if not assert_test_true(view.scroll_grid_overflow(allied_side, 1),
			"Initial combat-window movement must change the integer target"):
		return false
	# The timer above resumes after node processing; process_frame is emitted
	# before the next _process, so wait for that processing to finish.
	await test_runner.get_tree().process_frame
	await test_runner.get_tree().process_frame
	var intermediate_offset: float = window.visual_offset
	if not assert_test_true(intermediate_offset > 0.0 and intermediate_offset < 1.0,
			"Combat visual offset must pass through an intermediate position rather than snap"):
		return false
	var allied_delta: float = allied_cards[0].position.x - allied_start.x
	var opposing_delta: float = opposing_cards[0].position.x - opposing_start.x
	var expected_delta: float = -intermediate_offset * allied_side.spacing
	if not assert_test_true(is_equal_approx(allied_delta, expected_delta)
			and is_equal_approx(opposing_delta, -intermediate_offset * opposing_side.spacing),
			"Both opposing card rows must follow the same intermediate window motion"):
		return false

	if not assert_test_true(view.scroll_grid_overflow(allied_side, 2),
			"Rapidly retargeting the combat window forward must be accepted"):
		return false
	var waited_frames: int = 0
	while window.visual_offset < 1.5 and waited_frames < 60:
		await test_runner.get_tree().process_frame
		waited_frames += 1
	if not assert_test_true(window.visual_offset >= 1.5,
			"Combat window must make visible progress toward its latest scroll target"):
		return false
	var before_reverse: float = window.visual_offset
	if not assert_test_true(view.scroll_grid_overflow(opposing_side, -3),
			"Retargeting from the opposing side must update the shared combat window"):
		return false
	await test_runner.get_tree().process_frame
	if not assert_test_true(window.visual_offset < before_reverse,
			"An in-flight combat scroll must reverse smoothly toward a new target"):
		return false

	await test_runner.get_tree().create_timer(0.7).timeout
	var allied_positions: Dictionary[Card, Vector3] = allied_side.get_card_positions()
	var opposing_positions: Dictionary[Card, Vector3] = opposing_side.get_card_positions()
	if not assert_test_true(is_zero_approx(window.visual_offset) and window.offset == 0,
			"Rapid combat-scroll retargeting must settle at the final integer target"):
		return false
	for index: int in range(allied_cards.size()):
		if not assert_test_true(allied_cards[index].position.is_equal_approx(allied_positions[allied_cards[index]])
				and opposing_cards[index].position.is_equal_approx(opposing_positions[opposing_cards[index]]),
				"Both combat sides must settle at their final logical slot positions (card %d)" % index):
			return false
	return true

func test_hand_overflow_scroll_during_regroup_layout_animation() -> bool:
	var hand: CardHand = game.game_view.player_hand
	var first_copy: CardData = createTestCard("Layout duplicate")
	var second_copy: CardData = createTestCard("Layout duplicate")
	var later_cards: Array[CardData] = []
	for index: int in range(7):
		later_cards.append(createTestCard("Layout card %02d" % index))
	await _wait_for_hand_groups()
	await test_runner.get_tree().create_timer(0.2).timeout
	var second_view: Card = game.game_view.get_card_view(second_copy)
	if not assert_test_true(second_view.hand_group_hidden,
			"Equivalent hand copies must start grouped before the layout change"):
		return false
	second_view.receiveDamage(1)
	for index: int in range(3):
		await test_runner.get_tree().process_frame
	var hand_animating: bool = false
	for data: CardData in later_cards:
		var card: Card = game.game_view.get_card_view(data)
		if card.getAnimator().current_animation_priority == CardAnimator.Priority.LAYOUT:
			hand_animating = true
			break
	if not assert_test_true(hand_animating,
			"Ungrouping a copy must start a hand layout animation for following cards"):
		return false
	if not assert_test_true(hand.scroll_overflow(1),
			"Hand scrolling must be accepted while regrouping layout animation is running"):
		return false
	await test_runner.get_tree().process_frame
	var intermediate_offset: float = hand.overflow_window.visual_offset
	if not assert_test_true(intermediate_offset > 0.0 and intermediate_offset < 1.0,
			"Hand overflow must visibly move through an intermediate offset during layout animation"):
		return false

	await test_runner.get_tree().create_timer(0.8).timeout
	var final_positions: Dictionary[Card, Vector3] = hand.get_card_positions()
	if not assert_test_true(hand.overflow_window.offset == 1
			and is_equal_approx(hand.overflow_window.visual_offset, 1.0),
			"Hand overflow must finish at the latest scroll target after layout settles"):
		return false
	for card: Card in final_positions:
		if not assert_test_true(card.position.is_equal_approx(final_positions[card])
				and card.card_representation.position.is_zero_approx(),
				"Every hand card must settle at its current window slot without a leftover layout offset"):
			return false
	return assert_test_true(game.game_view._pending_card_layouts.is_empty(),
			"Hand layout follow-up work must not remain pending")

func test_hand_layout_interrupting_rest_keeps_rest_destination() -> bool:
	var data: CardData = createTestCard("Layout rest")
	await _wait_for_hand_groups()
	await test_runner.get_tree().create_timer(0.2).timeout
	var card: Card = game.game_view.get_card_view(data)
	var animator: CardAnimator = card.getAnimator()
	card.card_representation.position = Vector3(0.4, 0.1, 0.0)
	var rest: CardAnimator.Playback = animator.go_to_rest()
	if not assert_test_true(await rest.wait_until_configured(), "Rest must be configured before stepping"):
		return false
	rest.tween.pause()
	rest.tween.custom_step(0.001)
	if not assert_test_true(not card.card_representation.position.is_zero_approx(),
			"Rest must still be in flight before layout interrupts it"):
		return false
	var layout: CardAnimator.Playback = animator.slide_to_position(card.position + Vector3(0.6, 0.0, 0.0))
	if not assert_test_true(await layout.wait_until_configured(), "Layout must start after rest is interrupted"):
		return false
	if not assert_test_equal(rest.status, CardAnimator.Playback.Status.CANCELLED, "Interrupting rest must cancel it without fast-forwarding"):
		return false
	layout.tween.pause()
	layout.tween.custom_step(0.001)
	var first_layout: CardAnimator.Playback = layout
	layout = animator.slide_to_position(card.position + Vector3(0.6, 0.0, 0.0))
	if not assert_test_true(await layout.wait_until_configured(), "Retargeted layout must be configured"):
		return false
	if not assert_test_equal(first_layout.status, CardAnimator.Playback.Status.COMPLETED, "The first layout must finish before its successor starts"):
		return false
	layout.tween.pause()
	layout.tween.custom_step(1.0)
	if not assert_test_true(await layout.wait(), "Retargeted layout must finish"):
		return false
	return assert_test_true(card.card_representation.position.is_zero_approx(),
			"Retargeted layout interrupting rest must still settle the representation at its slot")

func test_initial_battlefield_layout_matches_global_view() -> bool:
	var view: GameView = game.game_view
	var initial_transforms: Array[Transform3D] = []
	var initial_world_bases: Array[Basis] = []
	if not assert_test_true(view.combat_zones[1].position.is_equal_approx(Vector3(-0.112, -0.001, 0.5769086)),
			"Initial overview must center the middle location at the intended battlefield center"):
		return false
	for index: int in range(view.combat_zones.size()):
		var zone: CombatZone = view.combat_zones[index]
		if not assert_test_true(zone.is_compact, "Every location must start in compact overview mode"):
			return false
		var expected: Vector3 = view.battlefield_center + Vector3((index - 1) * (zone.get_compact_width() + GameView._GLOBAL_LOCATION_GAP), 0, 0)
		if not assert_test_true(zone.position.is_equal_approx(expected), "Initial overview locations must include the configured gap"):
			return false
		if not assert_test_true(is_equal_approx((zone.floor_mesh.mesh as QuadMesh).size.x, zone.get_compact_width()), "Initial overview floors must have compact width"):
			return false
		if index > 0:
			var previous: CombatZone = view.combat_zones[index - 1]
			var half_widths: float = ((previous.floor_mesh.mesh as QuadMesh).size.x
				+ (zone.floor_mesh.mesh as QuadMesh).size.x) / 2.0
			if not assert_test_true(is_equal_approx(zone.position.x - previous.position.x - half_widths, GameView._GLOBAL_LOCATION_GAP),
					"Adjacent overview floor edges must have the configured gap without resizing the floors"):
				return false
		if not assert_test_true(is_equal_approx((zone.collision_shape.shape as BoxShape3D).size.x,
				zone._base_collision_size.x * CombatZone.COMPACT_WIDTH_SCALE),
				"Initial overview collisions must have compact width"):
			return false
		for grid: GridContainer3D in [zone.ally_side, zone.opponent_side, zone.ally_camp, zone.opponent_camp]:
			initial_transforms.append(grid.transform)
			initial_world_bases.append(grid.global_transform.basis)
			if not assert_test_true(is_equal_approx(grid.position.x, -1.105),
					"Every combat/camp grid must be shifted 0.5 units left in wide view"):
				return false
	view.set_battlefield_focus(1)
	await game.get_tree().create_timer(0.4).timeout
	if not _assert_battlefield_grid_geometry(view, initial_transforms, initial_world_bases, false, "Focused view"):
		return false
	for zone: CombatZone in view.combat_zones:
		for grid: GridContainer3D in [zone.ally_side, zone.opponent_side, zone.ally_camp, zone.opponent_camp]:
			if not assert_test_true(is_equal_approx(grid.position.x, -4.0),
					"Every combat/camp grid must retain the authored focused x of -4"):
				return false
	if not _assert_battlefield_zone_widths(view, false, "Focused view"):
		return false
	view.set_battlefield_focus(-1)
	await game.get_tree().create_timer(0.4).timeout
	return _assert_battlefield_grid_geometry(view, initial_transforms, initial_world_bases, true,
		"Returning to wide view") and _assert_battlefield_zone_widths(view, true, "Returning to wide view")

func _assert_combat_floor_crop(zone: CombatZone, authored: StandardMaterial3D, stage: String,
		expected_ratio: float = -1.0) -> bool:
	var quad: QuadMesh = zone.floor_mesh.mesh as QuadMesh
	var active: BaseMaterial3D = zone.floor_mesh.get_active_material(0) as BaseMaterial3D
	var cached: BaseMaterial3D = zone._floor_material
	if not assert_test_true(quad != null and active != null and cached != null,
			"%s requires a real floor mesh and active/cached materials" % stage):
		return false
	# Use the scene's actual width, not the production compact constant, as the density oracle.
	if not assert_test_true(is_equal_approx(zone._base_mesh_size.x, 9.5),
			"%s must retain the authored 9.5-unit floor width" % stage):
		return false
	if expected_ratio >= 0.0 and not assert_test_true(is_equal_approx(quad.size.x, 9.5 * expected_ratio),
			"%s must reach the requested mesh width" % stage):
		return false
	for material: BaseMaterial3D in [active, cached]:
		if not assert_test_true(is_equal_approx(material.uv1_scale.x / quad.size.x, 1.0 / 9.5)
				and is_equal_approx(material.uv1_offset.x + material.uv1_scale.x * 0.5, 0.5),
				"%s must keep texture density and UV center synchronized with the mesh" % stage):
			return false
		if expected_ratio >= 0.0 and not assert_test_true(
				is_equal_approx(material.uv1_scale.x, expected_ratio)
				and is_equal_approx(material.uv1_offset.x, (1.0 - expected_ratio) / 2.0),
				"%s must reach the centered crop endpoint" % stage):
			return false
	for property: String in ["albedo_texture", "albedo_color", "roughness", "metallic", "texture_filter",
			"transparency", "cull_mode"]:
		if not assert_test_equal(cached.get(property), authored.get(property),
				"%s must preserve authored %s on the cached textured material" % [stage, property]):
			return false
	return assert_test_true(is_equal_approx(cached.uv1_scale.y, authored.uv1_scale.y)
			and is_equal_approx(cached.uv1_scale.z, authored.uv1_scale.z)
			and is_equal_approx(cached.uv1_offset.y, authored.uv1_offset.y)
			and is_equal_approx(cached.uv1_offset.z, authored.uv1_offset.z),
			"%s must preserve authored UV y/z" % stage)

func test_combat_floor_centered_crop_tracks_focus_and_interruption() -> bool:
	var view: GameView = game.game_view
	var scene: PackedScene = load("res://Game/scenes/combat_zone.tscn")
	var source: CombatZone = scene.instantiate() as CombatZone
	var authored: StandardMaterial3D = (source.get_node("combatZone") as MeshInstance3D).material_override as StandardMaterial3D
	source.free()
	if not assert_test_not_null(authored, "Crop regression requires the scene's authored active override"):
		return false
	if not assert_test_not_null(authored.albedo_texture, "The authored override must retain its source texture"):
		return false
	for zone: CombatZone in view.combat_zones:
		if not _assert_combat_floor_crop(zone, authored, "Initial global view", 0.33):
			return false
		for sibling: CombatZone in view.combat_zones:
			if sibling != zone and not assert_test_true(zone._floor_material != sibling._floor_material,
					"Each scene instance must own an independent active floor material"):
				return false

	view.set_battlefield_focus(1, 1.0)
	for delta: float in [0.25, 0.25]:
		_step_focus_for_overflow(view, delta)
		for zone: CombatZone in view.combat_zones:
			if not assert_test_true((zone.floor_mesh.mesh as QuadMesh).size.x > 9.5 * 0.33
					and (zone.floor_mesh.mesh as QuadMesh).size.x < 9.5,
					"Paused custom_step must sample a genuinely intermediate expansion"):
				return false
			if not _assert_combat_floor_crop(zone, authored, "Expanding floor"):
				return false
	var interrupted_width: float = (view.combat_zones[1].floor_mesh.mesh as QuadMesh).size.x
	var interrupted_scale: Vector3 = view.combat_zones[1]._floor_material.uv1_scale
	var interrupted_offset: Vector3 = view.combat_zones[1]._floor_material.uv1_offset
	var discarded: Tween = view.combat_zones[1]._resize_tween
	view.set_battlefield_focus(-1, 1.0)
	if not assert_test_true(not discarded.is_valid()
			and is_equal_approx((view.combat_zones[1].floor_mesh.mesh as QuadMesh).size.x, interrupted_width)
			and view.combat_zones[1]._floor_material.uv1_scale == interrupted_scale
			and view.combat_zones[1]._floor_material.uv1_offset == interrupted_offset,
			"Reversing focus must kill the old tween without jumping mesh or crop"):
		return false
	_step_focus_for_overflow(view, 0.25)
	for zone: CombatZone in view.combat_zones:
		if not assert_test_true((zone.floor_mesh.mesh as QuadMesh).size.x < interrupted_width
				and (zone.floor_mesh.mesh as QuadMesh).size.x > 9.5 * 0.33,
				"Replacement tween must shrink from the interrupted width"):
			return false
		if not _assert_combat_floor_crop(zone, authored, "Interrupted shrink"):
			return false
	_step_focus_for_overflow(view, 0.76)
	for zone: CombatZone in view.combat_zones:
		if not _assert_combat_floor_crop(zone, authored, "Completed global crop", 0.33):
			return false
	view.set_battlefield_focus(2, 1.0)
	_step_focus_for_overflow(view, 1.01)
	for zone: CombatZone in view.combat_zones:
		if not _assert_combat_floor_crop(zone, authored, "Completed focused crop", 1.0):
			return false

	view.set_battlefield_focus(-1, 1.0)
	_step_focus_for_overflow(view, 0.5)
	var snapped_tween: Tween = view.combat_zones[1]._resize_tween
	# EditorPreviewHelper uses this same zero-duration entry point.
	view.set_battlefield_focus(0, 0.0)
	if not assert_test_true(not snapped_tween.is_valid() and view._focus_tween == null,
			"Instant/editor focus must cancel an in-flight transition"):
		return false
	for zone: CombatZone in view.combat_zones:
		if not _assert_combat_floor_crop(zone, authored, "Instant/editor focused crop", 1.0):
			return false
	view.set_battlefield_focus(-1, 0.0)
	_step_focus_for_overflow(view, 2.0)
	for zone: CombatZone in view.combat_zones:
		if not assert_test_null(zone._resize_tween, "Zero-duration overview must leave no stale resize tween"):
			return false
		if not _assert_combat_floor_crop(zone, authored, "Stable instant/editor global crop", 0.33):
			return false
	return true

func test_combat_floor_crop_isolates_material_and_survives_highlight() -> bool:
	var scene: PackedScene = load("res://Game/scenes/combat_zone.tscn")
	var zone: CombatZone = scene.instantiate() as CombatZone
	var sibling: CombatZone = scene.instantiate() as CombatZone
	var floor: MeshInstance3D = zone.get_node("combatZone") as MeshInstance3D
	var authored: StandardMaterial3D = (floor.material_override as StandardMaterial3D).duplicate() as StandardMaterial3D
	# A shared pre-ready override with distinctive settings detects destructive UV/material resets.
	authored.uv1_scale = Vector3(1.0, 1.7, 0.8)
	authored.uv1_offset = Vector3(0.0, 0.2, 0.3)
	authored.roughness = 0.37
	authored.metallic = 0.21
	floor.material_override = authored
	(sibling.get_node("combatZone") as MeshInstance3D).material_override = authored
	# Parent both fixtures to the fresh game so harness cleanup also handles assertion failures.
	game.add_child(zone)
	game.add_child(sibling)
	if not assert_test_not_null(authored.albedo_texture, "Isolation fixture must use the real scene texture"):
		return false
	if not assert_test_true(zone._floor_material != authored and sibling._floor_material != authored
			and zone._floor_material != sibling._floor_material
			and zone.floor_mesh.mesh != sibling.floor_mesh.mesh,
			"Ready must duplicate each instance's active override and mesh"):
		return false
	var cached: BaseMaterial3D = zone._floor_material
	var sibling_material: Material = sibling.floor_mesh.get_active_material(0)
	zone.set_compact(true, 0.0)
	if not _assert_combat_floor_crop(zone, authored, "Isolated instant crop", 0.33):
		return false
	if not _assert_combat_floor_crop(sibling, authored, "Sibling during isolated compact crop", 1.0):
		return false
	zone.set_location_highlight(true)
	if not assert_test_true(zone.floor_mesh.get_active_material(0) != cached,
			"Highlight must actually switch the active floor material"):
		return false
	if not _assert_combat_floor_crop(zone, authored, "Highlighted compact crop", 0.33):
		return false
	zone.set_compact(false, 1.0)
	zone._resize_tween.pause()
	zone._resize_tween.custom_step(0.5)
	if not _assert_combat_floor_crop(zone, authored, "Highlighted animated crop", 0.665):
		return false
	if not _assert_combat_floor_crop(sibling, authored, "Sibling during highlighted animation", 1.0):
		return false
	zone.set_location_highlight(false)
	if not assert_test_equal(zone.floor_mesh.get_active_material(0), cached,
			"Highlight off must restore the same cached authored override, not the mesh material"):
		return false
	if not _assert_combat_floor_crop(zone, authored, "Restored intermediate texture", 0.665):
		return false
	zone.set_location_highlight(true)
	zone.set_compact(true, 0.0)
	zone.set_location_highlight(false)
	if not _assert_combat_floor_crop(zone, authored, "Restored interrupted crop", 0.33):
		return false
	zone.set_compact(false, 0.0)
	zone.set_location_highlight(true)
	zone.set_location_highlight(false)
	if not _assert_combat_floor_crop(zone, authored, "Restored focused texture", 1.0):
		return false
	if not assert_test_equal(sibling.floor_mesh.get_active_material(0), sibling_material,
			"Resizing/highlighting one instance must not replace its sibling's active material"):
		return false
	if not _assert_combat_floor_crop(sibling, authored, "Untouched sibling", 1.0):
		return false
	return assert_test_true(authored.uv1_scale == Vector3(1.0, 1.7, 0.8)
			and authored.uv1_offset == Vector3(0.0, 0.2, 0.3),
			"Cropping instances must never mutate their shared source material")

func _assert_battlefield_grid_geometry(
	view: GameView,
	expected_transforms: Array[Transform3D],
	expected_world_bases: Array[Basis],
	compact: bool,
	stage: String
) -> bool:
	var grid_index: int = 0
	for zone: CombatZone in view.combat_zones:
		for grid: GridContainer3D in [zone.ally_side, zone.opponent_side, zone.ally_camp, zone.opponent_camp]:
			var expected_transform: Transform3D = expected_transforms[grid_index]
			expected_transform.origin.x = CombatZone.COMPACT_GRID_X if compact else float(zone._authored_grid_x[grid])
			if not assert_test_true(grid.transform.is_equal_approx(expected_transform),
					"%s must use the correct local grid x while preserving its authored y/z and basis" % stage):
				return false
			if not assert_test_true(grid.global_transform.basis.is_equal_approx(expected_world_bases[grid_index]),
					"%s must preserve each combat/camp grid's world size" % stage):
				return false
			if not assert_test_true(is_equal_approx(grid.spacing, 0.6),
					"%s must preserve normal card spacing in every combat/camp grid" % stage):
				return false
			if not assert_test_true(grid.global_position.is_equal_approx(zone.to_global(expected_transform.origin)),
					"%s must position each grid at the expected origin relative to its zone" % stage):
				return false
			grid_index += 1
	return true

func _assert_battlefield_resize_intermediate(view: GameView, target_compact: bool, stage: String) -> bool:
	var reference_progress: float = -1.0
	for zone: CombatZone in view.combat_zones:
		for grid: GridContainer3D in [zone.ally_side, zone.opponent_side, zone.ally_camp, zone.opponent_camp]:
			var start_x: float = float(zone._authored_grid_x[grid]) if target_compact else CombatZone.COMPACT_GRID_X
			var target_x: float = CombatZone.COMPACT_GRID_X if target_compact else float(zone._authored_grid_x[grid])
			var progress: float = (grid.position.x - start_x) / (target_x - start_x)
			if not assert_test_true(progress > 0.02 and progress < 0.98,
					"%s must move each grid between authored and compact x" % stage):
				return false
			if not assert_test_true(is_equal_approx(grid.spacing, 0.6),
					"%s must not change card spacing" % stage):
				return false
			if reference_progress < 0.0:
				reference_progress = progress
			elif not assert_test_true(abs(progress - reference_progress) < 0.15,
					"%s must synchronize all twelve grid animations" % stage):
				return false

		var floor_start: float = zone._base_mesh_size.x * (CombatZone.COMPACT_WIDTH_SCALE if not target_compact else 1.0)
		var floor_target: float = zone._base_mesh_size.x * (1.0 if not target_compact else CombatZone.COMPACT_WIDTH_SCALE)
		var floor_progress: float = ((zone.floor_mesh.mesh as QuadMesh).size.x - floor_start) / (floor_target - floor_start)
		var collision_start: float = zone._base_collision_size.x * (CombatZone.COMPACT_WIDTH_SCALE if not target_compact else 1.0)
		var collision_target: float = zone._base_collision_size.x * (1.0 if not target_compact else CombatZone.COMPACT_WIDTH_SCALE)
		var collision_progress: float = ((zone.collision_shape.shape as BoxShape3D).size.x - collision_start) / (collision_target - collision_start)
		if not assert_test_true(floor_progress > 0.02 and floor_progress < 0.98
				and collision_progress > 0.02 and collision_progress < 0.98,
				"%s must animate floor and collision widths during grid motion" % stage):
			return false
		if not assert_test_true(abs(floor_progress - reference_progress) < 0.2
				and abs(collision_progress - reference_progress) < 0.2,
				"%s must synchronize grids, floors, and collisions" % stage):
			return false
	return true

func _assert_battlefield_zone_positions(view: GameView, focus_index: int, stage: String) -> bool:
	for index: int in range(view.combat_zones.size()):
		var offset: float = (index - 1) * (view.combat_zones[1].get_compact_width() + GameView._GLOBAL_LOCATION_GAP) \
			if focus_index == -1 else (index - focus_index) * GameView._FOCUS_SPACING
		var expected: Vector3 = view.battlefield_center + Vector3(offset, 0.0, 0.0)
		if not assert_test_true(view.combat_zones[index].position.is_equal_approx(expected),
				"%s must position location %d at %s relative to the battlefield center, got %s" \
				% [stage, index, expected, view.combat_zones[index].position]):
			return false
	return true

func _assert_battlefield_zone_widths(view: GameView, compact: bool, stage: String) -> bool:
	for zone: CombatZone in view.combat_zones:
		var floor_width: float = (zone.floor_mesh.mesh as QuadMesh).size.x
		var collision_width: float = (zone.collision_shape.shape as BoxShape3D).size.x
		var compact_floor_width: float = zone._base_mesh_size.x * CombatZone.COMPACT_WIDTH_SCALE
		var compact_collision_width: float = zone._base_collision_size.x * CombatZone.COMPACT_WIDTH_SCALE
		if compact:
			if not assert_test_true(is_equal_approx(floor_width, compact_floor_width),
					"%s must keep the floor narrowed in wide view" % stage):
				return false
			if not assert_test_true(is_equal_approx(collision_width, compact_collision_width),
					"%s must keep collision narrowed in wide view" % stage):
				return false
		else:
			if not assert_test_true(is_equal_approx(floor_width, zone._base_mesh_size.x),
					"%s must restore the focused floor width" % stage):
				return false
			if not assert_test_true(is_equal_approx(collision_width, zone._base_collision_size.x),
					"%s must restore focused collision width" % stage):
				return false
	return true

func _assert_battlefield_card_sizes(cards: Array[Card], expected_bases: Array[Basis], stage: String) -> bool:
	for index: int in range(cards.size()):
		if not assert_test_true(cards[index].card_representation.global_transform.basis.is_equal_approx(expected_bases[index]),
				"%s must not change combat/camp card world size" % stage):
			return false
		if not assert_test_true(is_equal_approx(cards[index].scale.x, cards[index].cardData.get_combat_size()),
				"%s must preserve each card's combat size" % stage):
			return false
	return true

func test_battlefield_grids_keep_focused_geometry_through_animated_focus() -> bool:
	var view: GameView = game.game_view
	var cards: Array[Card] = []
	for player_side: bool in [true, false]:
		for zone: GameZone.e in [GameZone.combat_zone_for(1, player_side), GameZone.camp_zone_for(1, player_side)]:
			var data: CardData = createCardFromName("Goblin", zone, player_side)
			var card: Card = view.get_card_view(data)
			if not assert_test_not_null(card, "Each combat and camp card must have a view"):
				return false
			cards.append(card)
	await game.get_tree().create_timer(0.3).timeout
	var initial_card_bases: Array[Basis] = []
	for card: Card in cards:
		initial_card_bases.append(card.card_representation.global_transform.basis)
	var authored_local_transforms: Array[Transform3D] = []
	var initial_world_bases: Array[Basis] = []
	for zone: CombatZone in view.combat_zones:
		if not assert_test_true(zone.is_compact, "Battlefield must initialize in wide view"):
			return false
		for grid: GridContainer3D in [zone.ally_side, zone.opponent_side, zone.ally_camp, zone.opponent_camp]:
			var authored_transform: Transform3D = grid.transform
			authored_transform.origin.x = float(zone._authored_grid_x[grid])
			authored_local_transforms.append(authored_transform)
			initial_world_bases.append(grid.global_transform.basis)

	if not _assert_battlefield_zone_widths(view, true, "Initial wide view"):
		return false
	if not _assert_battlefield_zone_positions(view, -1, "Initial wide view"):
		return false
	if not _assert_battlefield_grid_geometry(view, authored_local_transforms, initial_world_bases, true, "Initial wide view"):
		return false

	for focus_index: int in range(view.combat_zones.size()):
		view.set_battlefield_focus(focus_index)
		# Sample the real focus and resize tweens at the same times as the
		# original timers, while still allowing physics and scene processing.
		_step_focus_for_overflow(view, 0.12)
		await game.get_tree().physics_frame
		await game.get_tree().process_frame
		var stage: String = "Animated transition to focus %d" % focus_index
		if not _assert_battlefield_resize_intermediate(view, false, stage):
			return false
		if not _assert_battlefield_card_sizes(cards, initial_card_bases, stage):
			return false
		_step_focus_for_overflow(view, 0.28)
		await game.get_tree().physics_frame
		await game.get_tree().process_frame
		stage = "Focused view %d" % focus_index
		if not _assert_battlefield_zone_positions(view, focus_index, stage):
			return false
		if not _assert_battlefield_grid_geometry(view, authored_local_transforms, initial_world_bases, false, stage):
			return false
		if not _assert_battlefield_zone_widths(view, false, stage):
			return false
		if not _assert_battlefield_card_sizes(cards, initial_card_bases, stage):
			return false
		view.set_battlefield_focus(focus_index, 0.0)
		if not _assert_battlefield_zone_positions(view, focus_index, "Repeated focus %d" % focus_index):
			return false

		view.set_battlefield_focus(-1)
		_step_focus_for_overflow(view, 0.12)
		await game.get_tree().physics_frame
		await game.get_tree().process_frame
		stage = "Animated return to wide view from focus %d" % focus_index
		if not _assert_battlefield_resize_intermediate(view, true, stage):
			return false
		if not _assert_battlefield_card_sizes(cards, initial_card_bases, stage):
			return false
		_step_focus_for_overflow(view, 0.28)
		await game.get_tree().physics_frame
		await game.get_tree().process_frame
		stage = "Wide view after focus %d" % focus_index
		if not _assert_battlefield_zone_positions(view, -1, stage):
			return false
		if not _assert_battlefield_grid_geometry(view, authored_local_transforms, initial_world_bases, true, stage):
			return false
		if not _assert_battlefield_zone_widths(view, true, stage):
			return false
		if not _assert_battlefield_card_sizes(cards, initial_card_bases, stage):
			return false

	# Interrupt an in-flight transition and verify the replacement tween settles cleanly.
	view.set_battlefield_focus(0)
	await game.get_tree().create_timer(0.12).timeout
	if not _assert_battlefield_resize_intermediate(view, false, "Interrupted focus transition"):
		return false
	view.set_battlefield_focus(-1)
	await game.get_tree().create_timer(0.4).timeout
	if not _assert_battlefield_grid_geometry(view, authored_local_transforms, initial_world_bases, true, "After interrupted transition"):
		return false
	if not _assert_battlefield_zone_widths(view, true, "After interrupted transition"):
		return false
	if not _assert_battlefield_zone_positions(view, -1, "After interrupted transition"):
		return false

	# A zero-duration change must snap immediately and cancel the active transition.
	view.set_battlefield_focus(0)
	await game.get_tree().create_timer(0.12).timeout
	view.set_battlefield_focus(2, 0.0)
	if not _assert_battlefield_grid_geometry(view, authored_local_transforms, initial_world_bases, false, "Instant focused snap"):
		return false
	if not _assert_battlefield_zone_widths(view, false, "Instant focused snap"):
		return false
	if not _assert_battlefield_zone_positions(view, 2, "Instant focused snap"):
		return false
	await game.get_tree().create_timer(0.4).timeout
	if not _assert_battlefield_zone_positions(view, 2, "After instant focused snap"):
		return false
	view.set_battlefield_focus(-1, 0.0)
	if not _assert_battlefield_grid_geometry(view, authored_local_transforms, initial_world_bases, true, "Instant wide snap"):
		return false
	if not _assert_battlefield_zone_widths(view, true, "Instant wide snap"):
		return false
	if not _assert_battlefield_zone_positions(view, -1, "Instant wide snap"):
		return false
	await game.get_tree().create_timer(0.4).timeout
	if not _assert_battlefield_grid_geometry(view, authored_local_transforms, initial_world_bases, true, "After instant snap"):
		return false
	if not _assert_battlefield_zone_positions(view, -1, "After instant wide snap"):
		return false
	return true

func _wait_for_formation_preview() -> void:
	await game.get_tree().create_timer(0.15).timeout

func _preview_matches_frontline(card: CardData, index: int, column: int) -> bool:
	var zone: CombatZone = game.game_view.combat_zones[index]
	var view: Card = game.game_view.get_card_view(card)
	var expected := Vector3((column + (card.get_combat_size() - 1) / 2.0) * zone.opponent_side.spacing,
		0.1, 0.0)
	return view.global_position.is_equal_approx(zone.opponent_side.to_global(expected)) \
		and view.card_representation.position.is_zero_approx()

func _formation_test_relic(name: String, zone: GameZone.e) -> CardData:
	var template: CardData = CardLoaderAL.parse_card_data(
		"Name:%s\nManaCost:0\nTypes:Relic\nCardText:Test relic." % name)
	return game.createCardData(template, zone, false)

func _formation_test_graveyard(zone: GameZone.e) -> CardData:
	var template: CardData = get_test_card_template("Graveyard")
	return game.createCardData(template, zone, false)

func _formation_test_camp_slot(card: CardData, index: int, column: int) -> bool:
	var camp: GridContainer3D = game.game_view.combat_zones[index].opponent_camp
	var view: Card = game.game_view.get_card_view(card)
	return view.get_parent() == camp.card_views \
		and view.global_position.is_equal_approx(camp.to_global(Vector3(column * camp.spacing, 0.1, 0.0)))

func _formation_test_frontline_slot(card: CardData, index: int, column: int) -> bool:
	var row: GridContainer3D = game.game_view.combat_zones[index].opponent_side
	var view: Card = game.game_view.get_card_view(card)
	var x: float = (column + (card.get_combat_size() - 1) / 2.0 - row.overflow_window.visual_offset) * row.spacing
	return view.global_position.is_equal_approx(row.to_global(Vector3(x, 0.1, 0.0)))

func test_mixed_formation_preview_matches_actual_deployment() -> bool:
	var battlefield: GameZone.e = GameZone.battlefield_zone_for(0, false)
	var goblin_template: CardData = get_test_card_template("goblin")
	var existing: CardData = game.createCardData(goblin_template, battlefield, false)
	var graveyard: CardData = _formation_test_graveyard(battlefield)
	var first: CardData = game.createCardData(goblin_template, battlefield, false)
	var relic: CardData = _formation_test_relic("Formation relic", battlefield)
	var giant: CardData = game.createCardData(goblin_template, battlefield, false)
	giant._keywords.append("Giant")
	var hybrid: CardData = game.createCardData(goblin_template, battlefield, false)
	hybrid._types.append(CardData.CardType.RELIC)
	var tail: CardData = _formation_test_relic("Formation tail", battlefield)
	var other: CardData = game.createCardData(goblin_template,
		GameZone.battlefield_zone_for(1, false), false)
	var changes: Array = []
	game.card_changed_zones.connect(func(card: CardData, from: GameZone.e, to: GameZone.e) -> void:
		changes.append([card, from, to]))
	var original: Array = game.game_data.get_cards_in_zone(battlefield).duplicate()
	await _wait_for_formation_preview()
	var columns: Dictionary = game.game_view.get_formation_draft(0).opponent_columns
	if not assert_test_equal(columns, {existing: 0, first: 1, giant: 2, hybrid: 4},
			"Draft formation must include every creature and creature-relic in order"):
		return false
	if not assert_test_true(_preview_matches_frontline(existing, 0, 0)
			and _preview_matches_frontline(first, 0, 1)
			and _preview_matches_frontline(giant, 0, 2) and _preview_matches_frontline(hybrid, 0, 4)
			and _preview_matches_frontline(other, 1, 0),
			"Preview must follow existing occupants and creature widths, independently at each location"):
		return false
	for pair: Array in [[graveyard, 0], [relic, 1], [tail, 2]]:
		if not assert_test_true(_formation_test_camp_slot(pair[0], 0, pair[1]),
				"Interspersed noncreatures must remain compact in their physical camp"):
			return false
	for card: CardData in original:
		if not assert_test_true(card.current_zone == battlefield,
				"Preview must retain every card in its single battlefield zone"):
			return false
	if not assert_test_true(changes.is_empty() and game.game_data.get_cards_in_zone(battlefield) == original,
			"Preview must not reorder or move the model or emit zone changes"):
		return false
	var predicted: Array[Vector3] = []
	var row: GridContainer3D = game.game_view.combat_zones[0].opponent_side
	for fighter: CardData in [existing, first, giant, hybrid]:
		var logical: Vector3 = row.to_local(game.game_view.get_card_view(fighter).global_position)
		logical.x += row.overflow_window.visual_offset * row.spacing
		predicted.append(logical)
	await game.declare_attackers_for_zone(GameZone.battlefield_zone_for(0, true))
	await _wait_for_formation_preview()
	for i: int in range(4):
		var fighter: CardData = [existing, first, giant, hybrid][i]
		var logical: Vector3 = row.to_local(game.game_view.get_card_view(fighter).global_position)
		logical.x += row.overflow_window.visual_offset * row.spacing
		if not assert_test_true(fighter.current_zone == battlefield
				and game.runtime.combat.get_combatants(0, false).get(fighter) == [0, 1, 2, 4][i]
				and logical.is_equal_approx(predicted[i]),
				"Committed combatant must occupy previewed column %d: zone %s, column %d, logical position %s versus %s" % [
					[0, 1, 2, 4][i], fighter.current_zone, game.runtime.combat.get_combatants(0, false).get(fighter),
					logical, predicted[i]]):
			return false
	return assert_test_true(existing.current_zone == battlefield and graveyard.current_zone == battlefield
		and relic.current_zone == battlefield and tail.current_zone == battlefield
		and other.current_zone == GameZone.battlefield_zone_for(1, false)
		and game.runtime.combat.get_combatants(0, false).size() == 4
		and game.runtime.combat.get_combatants(1, false).is_empty()
		and changes.is_empty()
		and _formation_test_camp_slot(graveyard, 0, 0) and _formation_test_camp_slot(relic, 0, 1)
		and _formation_test_camp_slot(tail, 0, 2) and _preview_matches_frontline(other, 1, 0),
		"Declaration commits only eligible local fighters; noncreatures and other locations stay in place")

func test_mixed_formation_preview_uses_snapshot_and_deploys_all_eligible_opponents() -> bool:
	var camp_zone: GameZone.e = GameZone.battlefield_zone_for(0, false)
	var relic: CardData = _formation_test_relic("Selection relic", camp_zone)
	var first: CardData = _assignment_view_fixture(camp_zone, false)
	var fighter: CardData = _assignment_view_fixture(camp_zone, false)
	first.power = 0
	fighter.power = 0
	var original: CombatController = game.runtime.combat
	var probe := FormationSelectionProbe.new(game.runtime)
	game.runtime.combat = probe
	await _wait_for_formation_preview()
	var initial: bool = _formation_test_camp_slot(relic, 0, 0) \
		and _preview_matches_frontline(first, 0, 0) and _preview_matches_frontline(fighter, 0, 1)
	var requested: bool = probe.requests > 0
	var reordered: bool = game.game_view.reorder_draft_opponent(first, fighter)
	var attacks: Array[CardData] = []
	game.attack_declared.connect(func(card: CardData) -> void: attacks.append(card))
	var command: PlayerCommand = game.submit_player_combat(GameZone.battlefield_zone_for(0, true))
	await _wait_for_formation_command(command)
	var deployed: bool = str(command.formation_result.get("status")) == "COMMITTED" \
		and attacks == [fighter, first] and first.current_zone == camp_zone \
		and fighter.current_zone == camp_zone and relic.current_zone == camp_zone
	game.runtime.combat = original
	if not assert_test_true(initial and requested and reordered,
			"Preview must read the authoritative eligible roster while keeping its arrangement local"):
		return false
	return assert_test_true(deployed,
		"Declaration must deploy every eligible opponent in the submitted order without moving physical zones")

func test_mixed_formation_preview_silent_type_changes_and_combat_states() -> bool:
	var camp_zone: GameZone.e = GameZone.camp_zone_for(2, false)
	var graveyard: CardData = _formation_test_graveyard(camp_zone)
	var first: CardData = createCardFromName("Goblin", camp_zone, false)
	var relic: CardData = _formation_test_relic("Changing relic", camp_zone)
	var last: CardData = createCardFromName("Goblin", camp_zone, false)
	await _wait_for_formation_preview()
	if not assert_test_true(_preview_matches_frontline(first, 2, 0) and _preview_matches_frontline(last, 2, 1)
			and _formation_test_camp_slot(graveyard, 2, 0) and _formation_test_camp_slot(relic, 2, 1),
			"Initial mixed formation must compact both rows"):
		return false
	# Mutate the backing type arrays without dirty_data or zone notifications.
	relic._types.append(CardData.CardType.CREATURE)
	first._types.erase(CardData.CardType.CREATURE)
	first._types.append(CardData.CardType.RELIC)
	await _wait_for_formation_preview()
	if not assert_test_true(_preview_matches_frontline(relic, 2, 0) and _preview_matches_frontline(last, 2, 1)
			and _formation_test_camp_slot(graveyard, 2, 0) and _formation_test_camp_slot(first, 2, 1),
			"Silent type changes must compact both projected fighters and retained camp cards"):
		return false
	relic._types.erase(CardData.CardType.CREATURE)
	first._types.append(CardData.CardType.CREATURE)
	await _wait_for_formation_preview()
	if not assert_test_true(_preview_matches_frontline(first, 2, 0) and _preview_matches_frontline(last, 2, 1)
			and _formation_test_camp_slot(graveyard, 2, 0) and _formation_test_camp_slot(relic, 2, 1),
			"Reversing silent type changes must restore compact rows"):
		return false
	var location: CombatLocationData = game.game_data.get_combat_location(2)
	location.isCombatStarted = true
	await _wait_for_formation_preview()
	for pair: Array in [[graveyard, 0], [first, 1], [relic, 2], [last, 3]]:
		if not assert_test_true(_formation_test_camp_slot(pair[0], 2, pair[1]),
				"Started combat must retain all mixed camp cards in normal order"):
			return false
	location.isCombatStarted = false
	location.isCombatResolved.value = true
	await _wait_for_formation_preview()
	for pair: Array in [[graveyard, 0], [first, 1], [relic, 2], [last, 3]]:
		if not assert_test_true(_formation_test_camp_slot(pair[0], 2, pair[1]),
				"Resolved combat must not project any mixed camp card"):
			return false
	return assert_test_equal(game.game_data.get_cards_in_zone(camp_zone), [graveyard, first, relic, last],
		"Type changes and preview state changes must not change camp model membership")

func test_mixed_formation_preview_independent_overflow_and_wheel() -> bool:
	var view: GameView = game.game_view
	var zone: CombatZone = view.combat_zones[0]
	var camp: GridContainer3D = zone.opponent_camp
	var camp_zone: GameZone.e = GameZone.camp_zone_for(0, false)
	var allied: CardData = createCardFromName("Goblin", GameZone.combat_zone_for(0, true), true)
	var fighters: Array[CardData] = []
	var relics: Array[CardData] = []
	for i: int in range(6):
		relics.append(_formation_test_graveyard(camp_zone) if i == 0 else _formation_test_relic("Overflow relic %d" % i, camp_zone))
		fighters.append(createCardFromName("Goblin", camp_zone, false))
	await game.get_tree().create_timer(0.5).timeout
	view.refresh_overflow_grid(camp)
	view.refresh_overflow_grid(zone.opponent_side)
	var combat_window: VisualOverflowWindow = zone.ally_side.overflow_window
	var camp_window: VisualOverflowWindow = camp.get_card_overflow_window(view.get_card_view(relics[0]))
	var fighter: Card = view.get_card_view(fighters[0])
	var retained: Card = view.get_card_view(relics[0])
	var ally: Card = view.get_card_view(allied)
	var fighter_grid: GridContainer3D = GridContainer3D.grid_for_card(fighter)
	if not assert_test_true(camp_window != combat_window and camp_window.content_columns == 6
			and combat_window.content_columns == 6 and camp.overflow_window == camp_window
			and fighter_grid == zone.opponent_side
			and fighter_grid.get_card_overflow_window(fighter) == combat_window
			and camp.get_card_overflow_reference(retained) == camp
			and fighter_grid.get_card_overflow_reference(fighter) == zone.opponent_side,
			"Retained Camp cards and projected frontline cards must use separate six-column windows"):
		return false
	for i: int in range(6):
		if not assert_test_true(_formation_test_camp_slot(relics[i], 0, i)
				and _formation_test_frontline_slot(fighters[i], 0, i),
				"Interspersed rows must have no empty columns before scrolling"):
			return false
	for card: Card in [retained, fighter]:
		var card_grid: GridContainer3D = GridContainer3D.grid_for_card(card)
		var reference: GridContainer3D = card_grid.get_card_overflow_reference(card)
		var bounds: Vector2 = reference.get_overflow_bounds()
		var normal: Vector3 = (reference.global_basis.inverse().transposed() * Vector3.RIGHT).normalized()
		(card.get_node("CardOverflowClip") as CardOverflowClip)._process(0.0)
		var material: ShaderMaterial = card.card_representation.get_surface_override_material(0) as ShaderMaterial
		if not assert_test_true(material != null and material.get_shader_parameter("overflow_clip_enabled")
				and material.get_shader_parameter("overflow_normal") == normal
				and is_equal_approx(material.get_shader_parameter("overflow_min"), reference.to_global(Vector3(bounds.x, 0, 0)).dot(normal))
				and is_equal_approx(material.get_shader_parameter("overflow_max"), reference.to_global(Vector3(bounds.y, 0, 0)).dot(normal))
				and card_grid.is_card_overflow_point_visible(card, reference.to_global(Vector3(bounds.x + 0.05, 0.1, 0)))
				and not card_grid.is_card_overflow_point_visible(card, reference.to_global(Vector3(bounds.x - 0.05, 0.1, 0))),
				"Each card must clip and hit-test against its own row's boundaries"):
			return false
	view.set_process(false)
	var retained_start: Vector3 = retained.global_position
	var fighter_start: Vector3 = fighter.global_position
	var ally_start: Vector3 = ally.global_position
	await _send_overflow_wheel(retained.card_representation.global_position, MOUSE_BUTTON_WHEEL_DOWN)
	view._advance_overflow_windows(2.0)
	if not assert_test_true(is_equal_approx(camp_window.offset, 1.0) and is_zero_approx(combat_window.offset)
			and not retained.global_position.is_equal_approx(retained_start)
			and fighter.global_position.is_equal_approx(fighter_start) and ally.global_position.is_equal_approx(ally_start),
			"Wheel on retained relic must move only the independent camp row"):
		return false
	var retained_scrolled: Vector3 = retained.global_position
	await _send_overflow_wheel(fighter.card_representation.global_position, MOUSE_BUTTON_WHEEL_DOWN)
	view._advance_overflow_windows(2.0)
	return assert_test_true(is_equal_approx(camp_window.offset, 1.0) and is_equal_approx(combat_window.offset, 1.0)
		and retained.global_position.is_equal_approx(retained_scrolled)
		and (fighter.global_position - fighter_start).is_equal_approx(ally.global_position - ally_start),
		"Wheel on projected creature must move both frontlines together, not retained camp cards")

func test_ai_formation_preview_moves_with_battlefield_resize() -> bool:
	var cards: Array[CardData] = []
	for index: int in range(3):
		var card: CardData = createCardFromName("Goblin", GameZone.camp_zone_for(index, false), false)
		if index == 1:
			card._keywords.append("Giant")
		cards.append(card)
	await _wait_for_formation_preview()
	game.game_view.set_battlefield_focus(1)
	await game.get_tree().create_timer(0.4).timeout
	for focus: int in [-1, 1]:
		game.game_view.set_battlefield_focus(focus)
		for sample: int in range(3):
			await game.get_tree().create_timer(0.08).timeout
			for index: int in range(cards.size()):
				if not assert_test_true(_preview_matches_frontline(cards[index], index, 0), "AI units must stay aligned with the moving frontline throughout overview/focus resizing"):
					return false
				if not assert_test_null(game.game_view.get_card_view(cards[index]).getAnimator().current_animation, "Battlefield resizing must not start a trailing unit-layout animation"):
					return false
		await game.get_tree().create_timer(0.15).timeout
	for index: int in range(cards.size()):
		if not assert_test_equal(cards[index].current_zone, GameZone.battlefield_zone_for(index, false), "Synchronized resizing must leave Camp models unchanged"):
			return false
	return true

func test_battlefield_resize_preserves_gameplay_animation_ownership() -> bool:
	var card: CardData = createCardFromName("Goblin", GameZone.e.LOCATION_2_OPPONENT_CAMP, false)
	await _wait_for_formation_preview()
	var view: Card = game.game_view.get_card_view(card)
	var before: Vector3 = view.position
	var animation: CardAnimator.Playback = view.getAnimator().move_to_position(before, 0.5)
	animation.tween.pause()
	game.game_view.set_battlefield_focus(-1)
	await game.get_tree().create_timer(0.4).timeout
	if not assert_test_equal(view.getAnimator().current_animation, animation, "Resizing must not interrupt gameplay animation"):
		return false
	if not assert_test_equal(view.position, before, "Resize layout must defer the anchor of a gameplay-owned card"):
		return false
	animation.tween.play()
	await animation.wait()
	await _wait_for_formation_preview()
	return assert_test_true(_preview_matches_frontline(card, 1, 0), "Deferred preview must align after gameplay animation settles")

func test_ai_formation_preview_reconciles_membership_order_and_width_without_events() -> bool:
	var first: CardData = createCardFromName("Goblin", GameZone.e.LOCATION_2_OPPONENT_CAMP, false)
	var last: CardData = createCardFromName("Goblin", GameZone.e.LOCATION_2_OPPONENT_CAMP, false)
	var changes: Array[CardData] = []
	game.card_changed_zones.connect(func(card: CardData, _from: GameZone.e, _to: GameZone.e) -> void: changes.append(card))
	await _wait_for_formation_preview()
	if not assert_test_true(_preview_matches_frontline(first, 1, 0) and _preview_matches_frontline(last, 1, 1), "AI Camp creatures must preview the same columns where combat start will put them"):
		return false
	if not assert_test_true(changes.is_empty() and first.current_zone == GameZone.e.BATTLEFIELD_OPPONENT_2, "Previewing must not move models or emit movement events"):
		return false
	if not assert_test_true(game.game_view.get_card_view(first).get_parent()
			== game.game_view.combat_zones[1].opponent_side.card_views
			and GridContainer3D.grid_for_card(game.game_view.get_card_view(first))
			== game.game_view.combat_zones[1].opponent_side,
			"AI attacker preview must project its view to the frontline without moving its battlefield model"):
		return false
	# Reorder the battlefield through a same-zone move without zone or dirty signals. The
	# declaration snapshot deliberately keeps opponent order deterministic by
	# instance ID, so a later Giant still expands its original roster position.
	var opponent_battlefield: GameZone.e = GameZone.battlefield_zone_for(1, false)
	if not assert_test_true(game.game_data.move_card(last, opponent_battlefield, 0) >= 0,
			"Same-zone movement must reorder battlefield membership"):
		return false
	last._keywords.append("Giant")
	await _wait_for_formation_preview()
	if not assert_test_true(game.game_data.get_cards_in_zone(opponent_battlefield) == [last, first]
			and _preview_matches_frontline(first, 1, 0)
			and _preview_matches_frontline(last, 1, 1),
			"Silent model reordering must not override deterministic preview order, while a Giant size change updates its span"):
		return false
	var newcomer: CardData = createCardFromName("Goblin", GameZone.e.LOCATION_2_OPPONENT_CAMP, false)
	await _wait_for_formation_preview()
	if not assert_test_true(_preview_matches_frontline(newcomer, 1, 3), "Newly created units must join the projected formation"):
		return false
	await game.execute_move_card(last, GameZone.e.GRAVEYARD_OPPONENT)
	await _wait_for_formation_preview()
	if not assert_test_true(_preview_matches_frontline(first, 1, 0) and _preview_matches_frontline(newcomer, 1, 1), "Deaths before combat must compact the preview from the remaining authoritative lineup"):
		return false
	return assert_test_equal(first.current_zone, GameZone.e.BATTLEFIELD_OPPONENT_2, "Reconciliation must preserve Camp rules throughout")

func test_ai_formation_preview_respects_started_resolved_and_next_turn_states() -> bool:
	var first: CardData = createCardFromName("Goblin", GameZone.e.LOCATION_1_OPPONENT_CAMP, false)
	var last: CardData = createCardFromName("Goblin", GameZone.e.LOCATION_1_OPPONENT_CAMP, false)
	first.power = 0
	first.toughness = 0
	last.power = 0
	last.toughness = 0
	await _wait_for_formation_preview()
	var frontline: GridContainer3D = game.game_view.combat_zones[0].opponent_side
	var before: Vector3 = frontline.to_local(game.game_view.get_card_view(last).global_position)
	await game.declare_attackers_for_zone(GameZone.e.COMBAT_PLAYER_1)
	if not assert_test_true(frontline.to_local(game.game_view.get_card_view(last).global_position).is_equal_approx(before), 	"Real combat entry must match the predicted frontline position without changing the battlefield view"):
		return false
	await game.execute_move_card(first, GameZone.e.GRAVEYARD_OPPONENT)
	var late: CardData = createCardFromName("Goblin", GameZone.e.LOCATION_1_OPPONENT_CAMP, false)
	late.power = 0
	late.toughness = 0
	await _wait_for_formation_preview()
	var late_view: Card = game.game_view.get_card_view(late)
	if not assert_test_true(late_view.position.is_equal_approx(Vector3(0, 0.1, 0)), "New Camp units must not preview into an already-started fight"):
		return false
	if not assert_test_true(frontline.to_local(game.game_view.get_card_view(last).global_position).is_equal_approx(before), "Preview updates must not compact locked combat slots"):
		return false
	await game.resolve_combat_for_zone(GameZone.e.COMBAT_PLAYER_1)
	await _wait_for_formation_preview()
	var camp: GridContainer3D = game.game_view.combat_zones[0].opponent_camp
	var resolved_positions: Dictionary[Card, Vector3] = camp.get_card_positions()
	if not assert_test_true(late_view.get_parent() == camp.card_views
			and resolved_positions.has(late_view)
			and late_view.position.is_equal_approx(resolved_positions[late_view]),
			"Resolved locations must return all unassigned units to their normal Camp layout slots"):
		return false
	var token: CardData = createCardFromName("Goblin", GameZone.e.LOCATION_1_OPPONENT_CAMP, false)
	await _wait_for_formation_preview()
	if not assert_test_false(_preview_matches_frontline(token, 0, 2), "A new unit must not reactivate the preview after this turn's combat resolved"):
		return false
	game.game_data.reset_combat_resolution_flags()
	await _wait_for_formation_preview()
	var next_turn_columns: Dictionary = game.runtime.combat.get_declaration_snapshot(0)["opponent_columns"]
	return assert_test_true(next_turn_columns.get(last) == 0 and next_turn_columns.get(late) == 1
		and next_turn_columns.get(token) == 2
		and _preview_matches_frontline(last, 0, 0) and _preview_matches_frontline(late, 0, 1)
		and _preview_matches_frontline(token, 0, 2),
		"Next-turn reset must restore the full lineup in deterministic snapshot order")

func test_ai_formation_preview_waits_for_gameplay_and_is_idempotent() -> bool:
	var card: CardData = createCardFromName("Goblin", GameZone.e.LOCATION_3_OPPONENT_CAMP, false)
	await _wait_for_formation_preview()
	var view: Card = game.game_view.get_card_view(card)
	var animation: CardAnimator.Playback = view.getAnimator().move_to_position(view.position, 0.5)
	animation.tween.pause()
	var newcomer: CardData = createCardFromName("Goblin", GameZone.e.LOCATION_3_OPPONENT_CAMP, false)
	var opponent_battlefield: GameZone.e = GameZone.battlefield_zone_for(2, false)
	if not assert_test_true(game.game_data.move_card(newcomer, opponent_battlefield, 0) >= 0,
			"Same-zone movement must reorder membership while gameplay animation is busy"):
		return false
	await _wait_for_formation_preview()
	if not assert_test_equal(view.getAnimator().current_animation, animation, "Formation reconciliation must not interrupt gameplay animation ownership"):
		return false
	animation.tween.play()
	await animation.wait()
	await _wait_for_formation_preview()
	if not assert_test_true(game.game_data.get_cards_in_zone(opponent_battlefield) == [newcomer, card]
			and _preview_matches_frontline(card, 2, 0)
			and _preview_matches_frontline(newcomer, 2, 1),
			"Changes made while busy must reconcile after gameplay settles using deterministic preview order"):
		return false
	await _wait_for_formation_preview()
	return assert_test_null(view.getAnimator().current_animation, "An unchanged formation must not restart layout animations every frame")

func test_ai_formation_preview_after_ai_turn_and_cross_location_movement() -> bool:
	var frontline: CardData = createCardFromName("Goblin", GameZone.e.COMBAT_OPPONENT_2, false)
	var camped: CardData = createCardFromName("Goblin", GameZone.e.LOCATION_2_OPPONENT_CAMP, false)
	var player: CardData = createCardFromName("Goblin", GameZone.e.LOCATION_2_PLAYER_CAMP)
	var player_position: Vector3 = game.game_view.get_card_view(player).position
	await game.runtime.turns.start_turn(true)
	await _wait_for_formation_preview()
	if not assert_test_true(_preview_matches_frontline(camped, 1, 1), "After the real AI turn, Camp previews must follow already deployed frontline creatures"):
		return false
	if not assert_test_equal(camped.current_zone, GameZone.e.BATTLEFIELD_OPPONENT_2, "AI turn preview must not start combat or advance the model"):
		return false
	await game.execute_move_card(camped, GameZone.e.LOCATION_3_OPPONENT_CAMP)
	await _wait_for_formation_preview()
	if not assert_test_true(_preview_matches_frontline(camped, 2, 0), "Movement effects must recompute the destination location's preview"):
		return false
	if not assert_test_true(GridContainer3D.grid_for_card(game.game_view.get_card_view(frontline)) == game.game_view.combat_zones[1].opponent_side,
			"Preview reconciliation must not reparent actual frontline creatures"):
		return false
	return assert_test_equal(game.game_view.get_card_view(player).position, player_position, "AI previews must leave player Camp layouts unchanged")

func _wait_for_combat_slot_indicators() -> void:
	for attempt: int in range(120):
		if not game.prompts.combat_slot_indicators.is_empty():
			break
		await game.get_tree().process_frame

func test_visual_draft_placement_and_bench_do_not_move_model_or_publish_events() -> bool:
	var battlefield: GameZone.e = GameZone.battlefield_zone_for(0, true)
	var card: CardData = _assignment_view_fixture(battlefield)
	_assignment_view_fixture(GameZone.battlefield_zone_for(0, false), false)
	await _wait_for_formation_preview()
	var view: Card = game.game_view.get_card_view(card)
	var revision: int = card.zone_revision
	var changes: Array = []
	var observer: Callable = func(moved: CardData, from_zone: GameZone.e, to_zone: GameZone.e) -> void:
		if moved == card:
			changes.append([from_zone, to_zone])
	game.card_changed_zones.connect(observer)
	var placed: bool = game.game_view.place_draft_player(card, 0, 0)
	if not assert_test_true(view.get_parent() == game.game_view.combat_zones[0].ally_side.card_views,
			"Draft placement must move only the view into the combat row"):
		game.card_changed_zones.disconnect(observer)
		return false
	var benched: bool = game.game_view.bench_draft_player(card, 0)
	if not assert_test_true(view.get_parent() == game.game_view.combat_zones[0].ally_camp.card_views,
			"Removing a draft combatant must return only its view to the bench"):
		game.card_changed_zones.disconnect(observer)
		return false
	game.card_changed_zones.disconnect(observer)
	return assert_test_true(placed and benched and changes.is_empty() and card.current_zone == battlefield
		and card.zone_revision == revision and not card.hasAttackedThisTurn
		and game.runtime.combat.get_combatants(0, true).is_empty()
		and not game.has_pending_player_command(card),
		"Editing a draft must not move the model, publish events, mark attacks or queue a command")

func test_declaration_projects_backend_combatants_not_later_local_draft_changes() -> bool:
	var battlefield: GameZone.e = GameZone.battlefield_zone_for(0, true)
	var incoming: CardData = _assignment_view_fixture(battlefield)
	_assignment_view_fixture(GameZone.battlefield_zone_for(0, false), false)
	await _wait_for_formation_preview()
	var view: Card = game.game_view.get_card_view(incoming)
	if not assert_test_true(game.game_view.place_draft_player(incoming, 0, 0),
			"The fixture must draft its player combatant"):
		return false
	var command: PlayerCommand = game.submit_player_combat(battlefield)
	await _wait_for_formation_command(command)
	if not assert_test_true(str(command.formation_result.get("status")) == "COMMITTED"
			and command.formation["player_columns"].get(incoming) == 0,
			"Declaration must submit the copied local formation through the command queue"):
		return false
	# A stale local layout must never override committed backend combatants.
	game.game_view.get_formation_draft(0).player_columns.clear()
	game.game_view.project_formation(0)
	await _wait_for_formation_preview()
	return assert_test_true(is_instance_valid(view) and game.game_view.get_card_view(incoming) == view
			and incoming.current_zone == battlefield
			and game.runtime.combat.get_combatants(0, true).get(incoming) == 0
			and view.get_parent() == game.game_view.combat_zones[0].ally_side.card_views,
			"The final view must follow committed combatants, while the physical battlefield stays unchanged")

func test_player_drag_assigns_specific_opponent_before_combat() -> bool:
	var template: CardData = CardLoaderAL.parse_card_data(
		"Name:Formation fighter\nTypes:Creature\nPower:1\nToughness:10")
	var battlefield: GameZone.e = GameZone.battlefield_zone_for(1, true)
	var incoming: CardData = game.runtime.createCardData(template, battlefield, true)
	game.runtime.createCardData(template, GameZone.battlefield_zone_for(1, false), false)
	game.runtime.createCardData(template, GameZone.battlefield_zone_for(1, false), false)
	await _wait_for_formation_preview()
	var input: PlayerControl = game.player_control
	var view: Card = game.game_view.get_card_view(incoming)
	input._begin_press(view, Vector2.ZERO)
	input._try_start_drag(Vector2(20, 0))
	var selected: CombatSlotIndicator
	var grid: GridContainer3D = game.game_view.combat_zones[1].ally_side
	for indicator: CombatSlotIndicator in input._assignment_indicators:
		if indicator.get_parent() == grid and indicator.column == 1:
			selected = indicator
			break
	if not assert_test_not_null(selected, "Dragging must expose a position in front of the second opponent"):
		input.cancel_player_drag()
		return false
	var screen_position: Vector2 = input.camera.unproject_position(selected.global_position)
	for indicator: CombatSlotIndicator in input._assignment_indicators:
		if not assert_test_false(indicator._visual.visible,
				"Valid destinations must not show persistent outlines during dragging"):
			input.cancel_player_drag()
			return false
	input._update_drop_preview(screen_position, true)
	if not assert_test_true(selected._visual.visible and not selected.is_unopposed,
			"Hovering a precise opposed destination must show its rectangular glow"):
		input.cancel_player_drag()
		return false
	for indicator: CombatSlotIndicator in input._assignment_indicators:
		if indicator != selected and not assert_test_false(indicator._visual.visible,
				"Only the precisely hovered destination may glow"):
			input.cancel_player_drag()
			return false
	input._update_drop_preview(Vector2(-100, -100), true)
	if not assert_test_false(selected._visual.visible,
			"Leaving valid destinations must clear the hover glow"):
		input.cancel_player_drag()
		return false
	if not assert_test_equal(input._assignment_indicator_at_screen_position(screen_position), selected,
			"The projected position must select the matching slot"):
		input.cancel_player_drag()
		return false
	var release := InputEventMouseButton.new()
	release.button_index = MOUSE_BUTTON_LEFT
	release.position = screen_position
	input._unhandled_input(release)
	for attempt: int in range(120):
		if not game.has_pending_player_command(incoming):
			break
		await game.get_tree().process_frame
	if not assert_test_true(incoming.current_zone == battlefield
			and game.game_view.get_formation_draft(1).player_columns.get(incoming) == 1
			and game.runtime.combat.get_combatants(1, true).is_empty()
			and not game.has_pending_player_command(incoming),
			"One drag must change only the local draft and its view"):
		return false
	return assert_test_true(input._assignment_indicators.is_empty() and not game.interactions.is_busy(),
		"Finishing the drag must remove its indicators without opening a placement prompt")

func _assignment_view_fixture(zone: GameZone.e, player_side: bool = true) -> CardData:
	var template: CardData = CardLoaderAL.parse_card_data(
		"Name:Assignment view fixture\nTypes:Creature\nPower:1\nToughness:10")
	return game.runtime.createCardData(template, zone, player_side)

func _wait_for_formation_command(command: PlayerCommand) -> void:
	for attempt: int in range(240):
		if command.status not in [PlayerCommand.Status.QUEUED, PlayerCommand.Status.EXECUTING]:
			break
		await game.get_tree().process_frame

func _begin_assignment_view_drag(card: CardData, column: int) -> CombatSlotIndicator:
	var input: PlayerControl = game.player_control
	input._begin_press(game.game_view.get_card_view(card), Vector2.ZERO)
	input._try_start_drag(Vector2(20, 0))
	var grid: GridContainer3D = game.game_view.combat_zones[
		GameZone.location_index_of(card.current_zone)].ally_side
	for indicator: CombatSlotIndicator in input._assignment_indicators:
		if indicator.get_parent() == grid and indicator.column == column:
			return indicator
	return null

func _release_assignment_view_drag(card: CardData, target: CombatSlotIndicator) -> void:
	var release := InputEventMouseButton.new()
	release.button_index = MOUSE_BUTTON_LEFT
	release.position = game.player_control.camera.unproject_position(target.global_position)
	game.player_control._unhandled_input(release)
	for attempt: int in range(120):
		if not game.has_pending_player_command(card):
			break
		await game.get_tree().process_frame

func test_unopposed_drag_destination_uses_hover_only_blue_line_and_preserves_prompts() -> bool:
	var scout: CardData = _assignment_view_fixture(GameZone.battlefield_zone_for(0, true))
	await _wait_for_formation_preview()
	var slot: CombatSlotIndicator = _begin_assignment_view_drag(scout, 0)
	if not assert_test_not_null(slot, 	"The unit must have a direct-attack destination when no opponents are present"):
		game.player_control.cancel_player_drag()
		return false
	if not assert_test_true(slot.is_unopposed and not slot._visual.visible
			and slot._clip_material.get_shader_parameter("unopposed") == true,
			"An unopposed destination must use the blue-line shader mode, initially hidden"):
		game.player_control.cancel_player_drag()
		return false
	game.player_control._update_drop_preview(
		game.player_control.camera.unproject_position(slot.global_position), true)
	if not assert_test_true(slot._visual.visible,
			"The destination rectangle and additional direct-attack line must appear only on hover"):
		game.player_control.cancel_player_drag()
		return false
	game.player_control.cancel_player_drag()
	var prompt := CombatSlotIndicator.new()
	prompt.setup(0, 1)
	var visible_prompt: bool = prompt._visual.visible and not prompt.is_drag_preview
	prompt.set_targeted(false)
	visible_prompt = visible_prompt and prompt._visual.visible
	prompt.queue_free()
	return assert_test_true(visible_prompt,
		"Ordinary non-drag placement prompts must retain their visible clickable outlines")

func test_giant_drag_replaces_both_occupied_friendly_positions() -> bool:
	var battlefield: GameZone.e = GameZone.battlefield_zone_for(0, true)
	var first: CardData = _assignment_view_fixture(battlefield)
	var second: CardData = _assignment_view_fixture(battlefield)
	var giant: CardData = _assignment_view_fixture(battlefield)
	giant.add_keyword("Giant")
	_assignment_view_fixture(GameZone.battlefield_zone_for(0, false), false)
	_assignment_view_fixture(GameZone.battlefield_zone_for(0, false), false)
	await _wait_for_formation_preview()
	if not assert_test_true(game.game_view.place_draft_player(first, 0, 0)
			and game.game_view.place_draft_player(second, 0, 1),
			"The fixture must draft both occupied destinations"):
		return false
	await _wait_for_formation_preview()
	var slot: CombatSlotIndicator = _begin_assignment_view_drag(giant, 0)
	if not assert_test_not_null(slot, "A Giant must expose a destination spanning both friendly occupants"):
		game.player_control.cancel_player_drag()
		return false
	if not assert_test_equal(slot.slot_width, 2, "The replacement destination must span both columns"):
		game.player_control.cancel_player_drag()
		return false
	await _release_assignment_view_drag(giant, slot)
	var columns: Dictionary = game.game_view.get_formation_draft(0).player_columns
	if not assert_test_true(giant.current_zone == battlefield and first.current_zone == battlefield
			and second.current_zone == battlefield and columns.get(giant) == 0
			and not columns.has(first) and not columns.has(second)
			and game.runtime.combat.get_combatants(0, true).is_empty(),
			"One precise drag must draft the Giant and bench both overlapped units without moving the model"):
		return false
	return assert_test_true(
		game.game_view.get_card_view(first).get_parent() == game.game_view.combat_zones[0].ally_camp.card_views
		and game.game_view.get_card_view(second).get_parent() == game.game_view.combat_zones[0].ally_camp.card_views
		and game.player_control._assignment_indicators.is_empty() and not game.interactions.is_busy(),
		"Replacement must update both displaced views and finish without a placement prompt")

func test_assigned_unit_drag_moves_to_occupied_friendly_position() -> bool:
	var battlefield: GameZone.e = GameZone.battlefield_zone_for(1, true)
	var moving: CardData = _assignment_view_fixture(battlefield)
	var displaced: CardData = _assignment_view_fixture(battlefield)
	_assignment_view_fixture(GameZone.battlefield_zone_for(1, false), false)
	_assignment_view_fixture(GameZone.battlefield_zone_for(1, false), false)
	await _wait_for_formation_preview()
	if not assert_test_true(game.game_view.place_draft_player(moving, 1, 0)
			and game.game_view.place_draft_player(displaced, 1, 1), "The fixture must draft both units"):
		return false
	await _wait_for_formation_preview()
	var slot: CombatSlotIndicator = _begin_assignment_view_drag(moving, 1)
	if not assert_test_not_null(slot, "Dragging an assigned unit must expose occupied replacement destinations"):
		game.player_control.cancel_player_drag()
		return false
	await _release_assignment_view_drag(moving, slot)
	var columns: Dictionary = game.game_view.get_formation_draft(1).player_columns
	if not assert_test_true(moving.current_zone == battlefield and displaced.current_zone == battlefield
			and columns.get(moving) == 1 and not columns.has(displaced)
			and not game.has_pending_player_command(moving),
			"A drafted combat-row drag must replace the occupant locally rather than submit movement"):
		return false
	return assert_test_true(
		game.game_view.get_card_view(moving).get_parent() == game.game_view.combat_zones[1].ally_side.card_views
		and game.game_view.get_card_view(displaced).get_parent() == game.game_view.combat_zones[1].ally_camp.card_views,
		"Reassignment must preserve the moving unit's combat-row view and retreat the displaced view")

func test_invalid_formation_start_shows_floating_error_over_combat_button() -> bool:
	var battlefield: GameZone.e = GameZone.battlefield_zone_for(2, true)
	var blocker: CardData = _assignment_view_fixture(battlefield)
	var direct: CardData = _assignment_view_fixture(battlefield)
	_assignment_view_fixture(GameZone.battlefield_zone_for(2, false), false)
	await _wait_for_formation_preview()
	if not assert_test_true(game.game_view.place_draft_player(blocker, 2, 0)
			and game.game_view.place_draft_player(direct, 2, 1)
			and game.game_view.bench_draft_player(blocker, 2),
			"Draft editing must permit removing a blocker while leaving a direct attacker"):
		return false
	var before: Dictionary = game.game_view.capture_formation(2)
	var command: PlayerCommand = game.submit_player_combat(battlefield)
	await _wait_for_formation_command(command)
	if not assert_test_true(command.status == PlayerCommand.Status.REJECTED
			and str(command.formation_result.get("status")) == "RULE_INVALID"
			and not game.game_data.get_combat_location(2).isCombatStarted
			and game.game_view.capture_formation(2) == before
			and game.game_view.get_card_view(direct).get_parent() == game.game_view.combat_zones[2].ally_side.card_views,
			"Rule-invalid declaration must reject without starting combat or discarding its visual draft"):
		return false
	var button_position: Vector3 = game.game_view.combat_zones[2].resolve_fight_button.global_position
	for child: Node in game.get_children():
		if child is Label3D and (child as Label3D).text == str(command.formation_result.get("reason", command.reason)):
			var position: Vector3 = (child as Label3D).global_position
			if absf(position.x - button_position.x) < 0.01 \
					and absf(position.z - button_position.z) < 0.01 and position.y > button_position.y:
				return assert_test_false(game.game_view.has_blocking_presentation(),
					"Floating rejection feedback must not block correction of the formation")
	return assert_test_true(false, "The rejection must display floating error text over the combat button")

func test_stale_declaration_refreshes_only_affected_location_from_authoritative_state() -> bool:
	var first: CardData = _assignment_view_fixture(GameZone.battlefield_zone_for(0, true))
	var other: CardData = _assignment_view_fixture(GameZone.battlefield_zone_for(1, true))
	_assignment_view_fixture(GameZone.battlefield_zone_for(0, false), false)
	_assignment_view_fixture(GameZone.battlefield_zone_for(1, false), false)
	await _wait_for_formation_preview()
	if not assert_test_true(game.game_view.place_draft_player(first, 0, 0)
			and game.game_view.place_draft_player(other, 1, 0), "Both locations must have independent drafts"):
		return false
	var old_revision: Variant = game.game_view.get_formation_draft(0).revision
	var other_formation: Dictionary = game.game_view.capture_formation(1)
	var newcomer: CardData = _assignment_view_fixture(GameZone.battlefield_zone_for(0, false), false)
	# Simulate submission racing a roster invalidation, without changing model data.
	var draft: GameView.FormationDraft = game.game_view.get_formation_draft(0)
	draft.revision = old_revision
	draft.player_columns[first] = 0
	var command: PlayerCommand = game.submit_player_combat(GameZone.battlefield_zone_for(0, true))
	await _wait_for_formation_command(command)
	var snapshot: Dictionary = game.runtime.combat.get_declaration_snapshot(0)
	var refreshed: Dictionary = game.game_view.capture_formation(0)
	return assert_test_true(str(command.formation_result.get("status")) == "STALE_OR_IMPOSSIBLE"
			and refreshed["revision"] == snapshot["revision"] and refreshed["player_columns"].is_empty()
			and refreshed["opponent_columns"] == snapshot["opponent_columns"]
			and refreshed["opponent_columns"].has(newcomer)
			and game.game_view.get_card_view(first).get_parent() == game.game_view.combat_zones[0].ally_camp.card_views
			and game.game_view.capture_formation(1) == other_formation
			and not game.game_data.get_combat_location(0).isCombatStarted,
			"A stale declaration must rebuild from the model without preserving stale selections or erasing another location")

func test_player_drag_reorders_opponent_preview_before_combat() -> bool:
	var template: CardData = CardLoaderAL.parse_card_data(
		"Name:Opponent fighter\nTypes:Creature\nPower:1\nToughness:10")
	var first: CardData = game.runtime.createCardData(template, GameZone.battlefield_zone_for(0, false), false)
	var second: CardData = game.runtime.createCardData(template, GameZone.battlefield_zone_for(0, false), false)
	await _wait_for_formation_preview()
	var input: PlayerControl = game.player_control
	var first_view: Card = game.game_view.get_card_view(first)
	var second_view: Card = game.game_view.get_card_view(second)
	input._begin_press(first_view, Vector2.ZERO)
	input._try_start_drag(Vector2(20, 0))
	if not assert_test_equal(input.dragged_card, first_view, "An opponent preview must be draggable"):
		return false
	await game.get_tree().physics_frame
	var release := InputEventMouseButton.new()
	release.button_index = MOUSE_BUTTON_LEFT
	release.position = input.camera.unproject_position(second_view.card_representation.global_position)
	input._unhandled_input(release)
	var columns: Dictionary = game.game_view.get_formation_draft(0).opponent_columns
	if not assert_test_true(columns.get(second) == 0 and columns.get(first) == 1
			and game.runtime.combat.get_combatants(0, false).is_empty(),
			"Dropping on another opponent must reorder only the local formation"):
		return false
	return assert_test_true(game.runtime.combat.get_declaration_snapshot(0)["opponent_columns"].get(first) == 0,
		"Reordering the opponent draft must leave the backend's default formation unchanged")

func test_elusive_assignment_preview_reserves_space_to_the_left() -> bool:
	var template: CardData = CardLoaderAL.parse_card_data(
		"Name:Formation fighter\nTypes:Creature\nPower:1\nToughness:10")
	var scout: CardData = game.runtime.createCardData(template, GameZone.battlefield_zone_for(0, true), true)
	scout.add_keyword("Elusive")
	var opponent: CardData = game.runtime.createCardData(template, GameZone.battlefield_zone_for(0, false), false)
	await _wait_for_formation_preview()
	var input: PlayerControl = game.player_control
	input._begin_press(game.game_view.get_card_view(scout), Vector2.ZERO)
	input._try_start_drag(Vector2(20, 0))
	var left_slot: bool = false
	for indicator: CombatSlotIndicator in input._assignment_indicators:
		if indicator.get_parent() == game.game_view.combat_zones[0].ally_side and indicator.column == 0:
			left_slot = true
	input.cancel_player_drag()
	if not assert_test_true(left_slot, "An Elusive creature must have an unopposed slot to the left"):
		return false
	return assert_test_true(game.game_view.get_formation_draft(0).opponent_columns.get(opponent) == 1,
		"The opponent preview must show the reserved left slot rather than visually occupying it")

func _choose_join_column_for_view_test(card: CardData, columns: Array[int], results: Array) -> void:
	results.append(await game.runtime.choose_combat_column(card, card.current_zone, columns, true))

func test_midcombat_player_join_prompt_preserves_draft_and_chooses_legal_column() -> bool:
	var battlefield: GameZone.e = GameZone.battlefield_zone_for(0, true)
	var fighter: CardData = _assignment_view_fixture(battlefield)
	var joining: CardData = _assignment_view_fixture(battlefield)
	_assignment_view_fixture(GameZone.battlefield_zone_for(0, false), false)
	await _wait_for_formation_preview()
	if not assert_test_true(game.game_view.place_draft_player(fighter, 0, 0), "The fixture must draft its initial fighter"):
		return false
	var command: PlayerCommand = game.submit_player_combat(battlefield)
	await _wait_for_formation_command(command)
	if not assert_test_true(str(command.formation_result.get("status")) == "COMMITTED"
			and game.game_data.get_combat_location(0).isCombatStarted,
			"The join prompt must occur during a committed fight"):
		return false
	var before: Dictionary = game.game_view.capture_formation(0)
	var results: Array = []
	_choose_join_column_for_view_test(joining, [1, 3], results)
	await _wait_for_combat_slot_indicators()
	var indicators: Array[CombatSlotIndicator] = game.prompts.combat_slot_indicators.duplicate()
	var columns: Array[int] = []
	for indicator: CombatSlotIndicator in indicators:
		columns.append(indicator.column)
	if not assert_test_true(columns == [1, 3] and results.is_empty()
			and game.interactions.is_busy() and not game.game_view.can_draft_card(joining),
			"A mid-fight player join must prompt only with the model-supplied legal columns and block draft editing"):
		game.prompts.cancel()
		return false
	game.player_control.leftClick.emit(indicators[1])
	for attempt: int in range(120):
		if not results.is_empty():
			break
		await game.get_tree().process_frame
	return assert_test_true(results == [3] and game.prompts.combat_slot_indicators.is_empty()
			and not game.interactions.is_busy() and game.game_view.capture_formation(0) == before
			and joining.current_zone == battlefield
			and not game.runtime.combat.get_combatants(0, true).has(joining),
			"Choosing a join position must clean up its prompt without editing the draft or preempting the backend join commit")

func _choose_opponent_join_for_view_test(card: CardData, results: Array) -> void:
	results.append(await game.interactions.run(InteractionCoordinator.Kind.PLACEMENT,
		func(session: InteractionCoordinator.Session) -> int:
			return await game.runtime.presentation.choose_combat_column(
				session, card, card.current_zone, [1, 3]), card))

func test_opponent_join_presentation_chooses_first_legal_without_player_prompt() -> bool:
	var card: CardData = _assignment_view_fixture(GameZone.battlefield_zone_for(0, false), false)
	var results: Array = []
	_choose_opponent_join_for_view_test(card, results)
	for attempt: int in range(120):
		if not results.is_empty():
			break
		await game.get_tree().process_frame
	return assert_test_true(results == [1] and game.prompts.combat_slot_indicators.is_empty()
			and not game.interactions.is_busy(),
			"The scene presentation must choose the first legal opponent join position without prompting the player")

func test_movement_slot_prompt_cancellation_preserves_card_and_cleans_ui() -> bool:
	var incoming: CardData = createCardFromName("Goblin", GameZone.e.LOCATION_1_PLAYER_CAMP)
	createCardFromName("Goblin", GameZone.e.COMBAT_PLAYER_1)
	createCardFromName("Goblin", GameZone.e.LOCATION_1_OPPONENT_CAMP, false)
	await game.declare_attackers_for_zone(GameZone.e.COMBAT_PLAYER_1)
	var results: Array[bool] = []
	_move_card_for_batch_test(incoming, GameZone.e.COMBAT_PLAYER_1, results)
	await _wait_for_combat_slot_indicators()
	if not assert_test_equal(game.prompts.combat_slot_indicators.size(), 1, "Even a single available rightmost slot must be indicated"):
		return false
	game.prompts.cancel()
	for attempt: int in range(60):
		if not results.is_empty():
			break
		await game.get_tree().process_frame
	if not assert_test_equal(results, [false], "Cancelling the effect movement must settle without moving"):
		return false
	if not assert_test_equal(incoming.current_zone, GameZone.e.BATTLEFIELD_PLAYER_1, "Cancelled slot selection must leave the creature in Camp"):
		return false
	if not assert_test_false(incoming.hasAttackedThisTurn, "Cancelling placement must not change attack tracking"):
		return false
	return assert_test_true(game.prompts.combat_slot_indicators.is_empty() and not game.interactions.is_busy(), "Cancellation must remove outlines and release the prompt")

func _move_effect_for_slot_test(card: CardData, restrictions: Array[int], results: Array[OperationResult]) -> void:
	results.append(await EffectFactory.execute_effect(EffectType.Type.MOVE_CARD, {
		"Origin": "Battlefield", "Destination": "Battlefield", "Targets": [card],
		"DestinationZone": GameZone.e.COMBAT_PLAYER_1, "AllowedCombatColumns": restrictions
	}, card, game))

func test_move_ability_shows_only_allowed_fitting_slots_and_selects_rightmost() -> bool:
	var removed: CardData = createCardFromName("Goblin", GameZone.e.COMBAT_PLAYER_1)
	var existing: CardData = createCardFromName("Goblin", GameZone.e.COMBAT_PLAYER_1)
	var incoming: CardData = createCardFromName("Goblin", GameZone.e.LOCATION_1_PLAYER_CAMP)
	incoming.add_keyword("Giant")
	createCardFromName("Goblin", GameZone.e.LOCATION_1_OPPONENT_CAMP, false)
	createCardFromName("Goblin", GameZone.e.LOCATION_1_OPPONENT_CAMP, false)
	await game.declare_attackers_for_zone(GameZone.e.COMBAT_PLAYER_1)
	await game.execute_move_card(removed, GameZone.e.GRAVEYARD_PLAYER)
	var results: Array[OperationResult] = []
	_move_effect_for_slot_test(incoming, [0, 2], results)
	await _wait_for_combat_slot_indicators()
	var indicators: Array[CombatSlotIndicator] = game.prompts.combat_slot_indicators.duplicate()
	if not assert_test_equal(indicators.size(), 1, "Ability restrictions intersected with Giant width must hide the too-small gap"):
		return false
	if not assert_test_equal(indicators[0].column, 2, "The allowed rightmost span must remain selectable"):
		return false
	game.player_control.leftClick.emit(indicators[0])
	for attempt: int in range(120):
		if not results.is_empty():
			break
		await game.get_tree().process_frame
	if not assert_test_true(results.size() == 1 and results[0].success, "A movement ability must resolve after clicking its legal slot"):
		return false
	if not assert_test_equal(game.game_data.get_combat_column(incoming), 2, "The ability must occupy the clicked rightmost span"):
		return false
	return assert_test_equal(game.game_data.get_combat_column(existing), 1, "Ability placement must not compact the frontline")

func test_combat_slot_prompt_teardown_settles_without_movement() -> bool:
	var incoming: CardData = createCardFromName("Goblin", GameZone.e.LOCATION_1_PLAYER_CAMP)
	createCardFromName("Goblin", GameZone.e.COMBAT_PLAYER_1)
	createCardFromName("Goblin", GameZone.e.LOCATION_1_OPPONENT_CAMP, false)
	await game.declare_attackers_for_zone(GameZone.e.COMBAT_PLAYER_1)
	var results: Array[bool] = []
	_move_card_for_batch_test(incoming, GameZone.e.COMBAT_PLAYER_1, results)
	await _wait_for_combat_slot_indicators()
	if not assert_test_equal(game.prompts.combat_slot_indicators.size(), 1, "Teardown test must suspend in an actual slot prompt"):
		return false
	var prompts: PromptCoordinator = game.prompts
	var game_ref: WeakRef = weakref(game)
	await test_runner.cleanup_game()
	await test_runner.get_tree().process_frame
	if not assert_test_equal(results, [false], "Teardown must settle the waiting move exactly once without applying it"):
		return false
	if not assert_test_equal(incoming.current_zone, GameZone.e.BATTLEFIELD_PLAYER_1, "Teardown during placement must not move the card"):
		return false
	if not assert_test_true(prompts.combat_slot_indicators.is_empty(), "Teardown must remove all slot markers"):
		return false
	return assert_test_null(game_ref.get_ref(), "The placement prompt must not retain the destroyed Game")

func test_slot_selection_restores_graveyard_view_and_repositions_frontline() -> bool:
	var removed: CardData = createCardFromName("Goblin", GameZone.e.COMBAT_PLAYER_1)
	var existing: CardData = createCardFromName("Goblin", GameZone.e.COMBAT_PLAYER_1)
	await game.declare_attackers_for_zone(GameZone.e.COMBAT_PLAYER_1)
	await game.execute_move_card(removed, GameZone.e.GRAVEYARD_PLAYER)
	var results: Array[bool] = []
	_move_card_for_batch_test(removed, GameZone.e.COMBAT_PLAYER_1, results)
	await _wait_for_combat_slot_indicators()
	if not assert_test_equal(game.prompts.combat_slot_indicators.size(), 2, "Returning from the graveyard must offer gap and rightmost placement"):
		return false
	game.player_control.leftClick.emit(game.prompts.combat_slot_indicators[0])
	for attempt: int in range(120):
		if not results.is_empty():
			break
		await game.get_tree().process_frame
	var view: Card = game.game_view.get_card_view(removed)
	if not assert_test_true(results == [true] and is_instance_valid(view), "Returning from a container must recreate the view and settle movement"):
		return false
	if not assert_test_true(view.get_parent() == game.game_view.combat_zones[0].ally_side.card_views
			and GridContainer3D.grid_for_card(view) == game.game_view.combat_zones[0].ally_side,
			"Recreated view must use the chosen frontline grid's CardViews container"):
		return false
	results.clear()
	_move_card_for_batch_test(removed, GameZone.e.COMBAT_PLAYER_1, results)
	await _wait_for_combat_slot_indicators()
	if not assert_test_equal(game.prompts.combat_slot_indicators.size(), 2, "Repositioning must exclude the moving creature from occupancy checks"):
		return false
	game.player_control.leftClick.emit(game.prompts.combat_slot_indicators[-1])
	for attempt: int in range(120):
		if not results.is_empty():
			break
		await game.get_tree().process_frame
	if not assert_test_equal(results, [true], "Movement within the frontline must also settle through slot selection"):
		return false
	if not assert_test_true(view.position.is_equal_approx(Vector3(1.2, 0.1, 0)), "Same-frontline movement must animate to the chosen column instead of the CombatZone root"):
		return false
	return assert_test_equal(game.game_data.get_combat_column(existing), 1, "Repositioning must leave other fighters in place")

func test_started_combat_death_preserves_visual_slots_until_resolution() -> bool:
	var first: CardData = createCardFromName("Goblin", GameZone.e.COMBAT_PLAYER_2)
	var last: CardData = createCardFromName("Goblin", GameZone.e.COMBAT_PLAYER_2)
	var opponent_first: CardData = createCardFromName("Goblin", GameZone.e.LOCATION_2_OPPONENT_CAMP, false)
	var opponent_last: CardData = createCardFromName("Goblin", GameZone.e.LOCATION_2_OPPONENT_CAMP, false)
	for card: CardData in [first, last, opponent_first, opponent_last]:
		card.power = 0
		card.toughness = 0
	await game.declare_attackers_for_zone(GameZone.e.COMBAT_PLAYER_2)
	await game.get_tree().create_timer(0.1).timeout
	var last_view: Card = game.game_view.get_card_view(last)
	var opponent_last_view: Card = game.game_view.get_card_view(opponent_last)
	var before: Vector3 = last_view.position
	var opponent_before: Vector3 = opponent_last_view.position
	await game.execute_move_card(first, GameZone.e.GRAVEYARD_PLAYER)
	await game.execute_move_card(opponent_first, GameZone.e.GRAVEYARD_OPPONENT)
	await game.get_tree().create_timer(0.1).timeout
	if not assert_test_equal(last_view.position, before, "Player frontline must not slide sideways to fill a dead unit's gap"):
		return false
	if not assert_test_equal(opponent_last_view.position, opponent_before, "Opponent frontline must preserve the same fixed-slot behavior"):
		return false
	if not assert_test_true(last_view.card_representation.position.is_zero_approx() and opponent_last_view.card_representation.position.is_zero_approx(), "Survivor representations must remain at their original anchors"):
		return false
	await game.resolve_combat_for_zone(GameZone.e.COMBAT_PLAYER_2)
	if not assert_test_true(last_view.get_parent() == game.game_view.combat_zones[1].ally_camp.card_views
			and GridContainer3D.grid_for_card(last_view) == game.game_view.combat_zones[1].ally_camp,
			"Resolution must still return survivors to Camp"):
		return false
	await game.execute_move_card(last, GameZone.e.COMBAT_PLAYER_2)
	await game.get_tree().create_timer(0.1).timeout
	return assert_test_true(last_view.position.is_equal_approx(Vector3(0, 0.1, 0)), "After resolution the frontline must use normal compact layout again")

func test_pointholder_zero_gold_ui_drop_at_empty_location() -> bool:
	setPlayerGold(0)
	var card: CardData = createCardFromName("Punglynd Pointholder", GameZone.e.HAND_PLAYER)
	var command: PlayerCommand = game.submit_player_drop(card, game.game_view.combat_zones[2])
	for attempt: int in range(120):
		if command.status not in [PlayerCommand.Status.QUEUED, PlayerCommand.Status.EXECUTING]:
			break
		await game.get_tree().process_frame
	if not assert_test_equal(command.destination, GameZone.e.BATTLEFIELD_PLAYER_3, "A UI drop targets its physical battlefield"):
		return false
	if not assert_test_equal(command.status, PlayerCommand.Status.COMPLETED, "Pointholder must be playable through the UI at zero gold with no friendly creatures at the destination"):
		return false
	if not assert_test_equal(card.current_zone, GameZone.e.BATTLEFIELD_PLAYER_3, "The real card must enter the selected location"):
		return false
	if not assert_test_equal(card.power, 4, "Playing Pointholder alone must resolve its real entry power bonus"):
		return false
	if not assert_test_true(card.has_keyword("Giant"), "Playing Pointholder alone must resolve its parsed entry keyword"):
		return false
	return assert_test_equal(game.game_data.player_gold.value, 0, "A fully discounted Pointholder must not spend gold")

func test_elder_token_view_appears_at_cast_battlefield() -> bool:
	var elder: CardData = createCardFromName("Punglynd Elder", GameZone.e.HAND_PLAYER)
	var command: PlayerCommand = game.submit_player_drop(elder, game.game_view.combat_zones[1])
	for attempt: int in range(120):
		if command.status not in [PlayerCommand.Status.QUEUED, PlayerCommand.Status.EXECUTING]:
			break
		await game.get_tree().process_frame
	if not assert_test_equal(command.status, PlayerCommand.Status.COMPLETED, "Playing Elder into the middle battlefield must complete through the UI command path"):
		return false
	var children: Array[CardData] = game.game_data.get_cards_in_play().filter(
		func(card: CardData) -> bool: return card.cardName == "Punglynd Child")
	if not assert_test_equal(children.size(), 1, "Elder must create its fallback token through the real triggered ability"):
		return false
	if not assert_test_equal(children[0].current_zone, GameZone.e.BATTLEFIELD_PLAYER_2, "The child model must belong to Elder's middle battlefield"):
		return false
	var child_view: Card = game.game_view.get_card_view(children[0])
	if not assert_test_not_null(child_view, "Token creation must create a visible card"):
		return false
	return assert_test_true(child_view.get_parent() == game.game_view.combat_zones[1].ally_camp.card_views
			and GridContainer3D.grid_for_card(child_view) == game.game_view.combat_zones[1].ally_camp,
			"The token view must appear in the middle camp CardViews container, not merely have the correct model zone")

func test_token_view_settles_from_casting_position() -> bool:
	var source: CardData = createCardFromName("Goblin", GameZone.e.LOCATION_1_PLAYER_CAMP)
	var result: OperationResult = await EffectFactory.execute_effect(EffectType.Type.CREATE_TOKEN, {
		"TokenScript": "Punglynd Child",
		"DestinationZone": GameZone.e.LOCATION_1_PLAYER_CAMP,
	}, source, game.runtime)
	if not assert_test_true(result.success, "The token effect must create its token"):
		return false
	var tokens: Array[CardData] = game.game_data.get_cards_in_zone(GameZone.e.LOCATION_1_PLAYER_CAMP).filter(
		func(card: CardData) -> bool: return card.cardName == "Punglynd Child" and card.isToken)
	if not assert_test_equal(tokens.size(), 1, "The token model must enter its requested camp"):
		return false
	var token_view: Card = game.game_view.get_card_view(tokens[0])
	if not assert_test_not_null(token_view, "Token creation must create its view"):
		return false
	var animator: CardAnimator = token_view.getAnimator()
	if not assert_test_equal(animator._current_animation_name, "settle_to_slot",
			"A newly created in-play token must use the normal slot-settling animation"):
		return false
	if not assert_test_true(token_view.card_representation.global_position.is_equal_approx(
			game.to_global(GameView.QUEUE_STACK_POSITION)),
			"The token representation must begin at the queue stack"):
		return false
	await animator.current_animation.wait()
	return assert_test_true(token_view.card_representation.position.is_zero_approx()
			and (token_view.card_representation.mesh as PlaneMesh).size.is_equal_approx(CardAnimator.CARD_MESH_SIZE_SMALL),
			"The token must settle into its slot and shrink like other permanents")

func _verify_combat_declaration_keeps_battlefield_views(resolve_after_declaration: bool) -> bool:
	var battlefield: GameZone.e = GameZone.battlefield_zone_for(0, true)
	var attacker: CardData = _assignment_view_fixture(battlefield)
	var defender: CardData = _assignment_view_fixture(GameZone.battlefield_zone_for(0, false), false)
	await _wait_for_formation_preview()
	if not assert_test_true(game.game_view.place_draft_player(attacker, 0, 0),
			"The fixture must draft its attacker before declaration"):
		return false
	var command: PlayerCommand = game.submit_player_combat(battlefield)
	await _wait_for_formation_command(command)
	var attacker_view: Card = game.game_view.get_card_view(attacker)
	var defender_view: Card = game.game_view.get_card_view(defender)
	if not assert_test_true(str(command.formation_result.get("status")) == "COMMITTED"
			and attacker.current_zone == battlefield
			and defender.current_zone == GameZone.battlefield_zone_for(0, false)
			and game.runtime.combat.get_combatants(0, true).get(attacker) == 0
			and attacker_view.get_parent() == game.game_view.combat_zones[0].ally_side.card_views
			and defender_view.get_parent() == game.game_view.combat_zones[0].opponent_side.card_views,
			"Declaration must project combatants into their rows without moving physical battlefield cards"):
		return false
	if not resolve_after_declaration:
		return true
	await game.resolve_combat_for_zone(GameZone.e.COMBAT_PLAYER_1)
	await _wait_for_formation_preview()
	return assert_test_true(attacker.current_zone == battlefield
			and defender.current_zone == GameZone.battlefield_zone_for(0, false)
			and attacker_view.get_parent() == game.game_view.combat_zones[0].ally_camp.card_views
			and defender_view.get_parent() == game.game_view.combat_zones[0].opponent_camp.card_views,
			"Resolved combat must retain battlefield membership and restore the normal camp layout")

func test_combat_start_preserves_battlefield_membership_and_projects_attackers() -> bool:
	return await _verify_combat_declaration_keeps_battlefield_views(false)

func test_combat_end_preserves_battlefield_membership_and_camp_layout() -> bool:
	return await _verify_combat_declaration_keeps_battlefield_views(true)

class _GraveyardBatchSacrificeObserver extends ReplacementEffect:
	var events: Array = []

	func applies_to_specific(context: Dictionary, _runtime: MatchRuntime) -> bool:
		return context.get("Cause") == "Sacrifice"

	func apply_modification(context: Dictionary, _runtime: MatchRuntime) -> Dictionary:
		events.append([context.get("Targets", [])[0], context.get("OriginZone"),
			context.get("eventOwner"), context.get("eventOwnerRole")])
		return context

func _run_graveyard_batch_scenario(capture: bool, results: Array[bool]) -> void:
	if capture:
		await game.runtime.outcomes.check_captures()
	else:
		await game.resolveCombatInZone(GameZone.e.COMBAT_PLAYER_1)
	results.append(true)

func _verify_graveyard_batch(capture: bool, cancel: bool = false) -> bool:
	var zones: Array[GameZone.e] = [
		GameZone.e.COMBAT_PLAYER_1, GameZone.e.COMBAT_PLAYER_1,
		GameZone.e.COMBAT_OPPONENT_1, GameZone.e.COMBAT_OPPONENT_1]
	if capture:
		zones.assign([GameZone.e.COMBAT_PLAYER_1, GameZone.e.LOCATION_1_PLAYER_CAMP,
			GameZone.e.COMBAT_OPPONENT_1, GameZone.e.LOCATION_1_OPPONENT_CAMP])
	var cards: Array[CardData] = []
	var views: Array[Card] = []
	var animators: Array[CardAnimator] = []
	var playbacks: Dictionary[CardData, CardAnimator.Playback] = {}
	for index: int in range(zones.size()):
		# The plain 1/1 Goblin fixture makes two opposing pairs kill each other.
		var card: CardData = createCardFromName("Goblin", zones[index], index < 2)
		zones[index] = card.current_zone
		cards.append(card)
		var view: Card = game.game_view.get_card_view(card)
		views.append(view)
		var animator: CardAnimator = view.getAnimator()
		animators.append(animator)
		animator.gameplay_started.connect(func(playback: CardAnimator.Playback) -> void:
			if animator._current_animation_name == "move_to_position":
				# The suite normally accelerates animations. Advance these 0.8s moves
				# manually at real speed, so no wall-clock threshold is involved.
				playback.tween.set_speed_scale(1.0)
				playback.tween.pause()
				playbacks[card] = playback)
	await game.get_tree().process_frame
	var outside: CardData = null
	var observer: _GraveyardBatchSacrificeObserver = null
	if capture:
		# Ownership determines the graveyard, while control determines event owner.
		cards[2].playerControlled = true
		cards[3].lieutenant_role = "aggro"
		outside = createCardFromName("Goblin", GameZone.e.LOCATION_2_PLAYER_CAMP)
		observer = _GraveyardBatchSacrificeObserver.new(outside, {"EventType": EffectType.Type.MOVE_CARD}, {})
		game.runtime.replacements.register_replacement_effect(observer)
	var gold: int = game.game_data.player_gold.value
	var death := TriggeredAbility.new(cards[0], TriggeredAbility.GameEventType.CARD_DIED, EffectType.Type.ADD_GOLD)
	death.trigger_conditions[TriggeredAbility.TriggerCondition.VALID_CARD] = "Card.Self"
	death.effect_parameters = {"Amount": 2}
	cards[0].triggered_abilities.append(death)
	death.register_to_game(game.runtime)
	var deaths: Array[CardData] = []
	game.runtime.card_died.connect(func(card: CardData) -> void: deaths.append(card))
	var notices: Array = []
	game.runtime.outcomes.location_capturing.connect(func(index: int, by_player: bool) -> void:
		notices.append([index, by_player, game.game_data.player_gold.value, game.game_data.player_points.value]))
	if capture:
		# Player captures location 1; the other location must remain untouched.
		game.runtime.outcomes.apply_location_damage(0, 10, true)
	var results: Array[bool] = []
	_run_graveyard_batch_scenario(capture, results)
	for attempt: int in range(120):
		if playbacks.size() == cards.size():
			break
		await game.get_tree().process_frame
	if not assert_test_equal(playbacks.size(), cards.size(), "All graveyard moves must start concurrently while every tween is paused"):
		return false
	var presentation: GameScenePresentation = game.runtime.presentation as GameScenePresentation
	if not assert_test_true(results.is_empty() and presentation._pending_movements.size() == cards.size(),
			"Resolution must wait for every pooled graveyard animation"):
		return false
	if not assert_test_equal(deaths.size(), cards.size(), "Each movement must publish exactly one death event before the batch settles"):
		return false
	if capture:
		if not assert_test_equal(observer.events.size(), cards.size(), "Each capture sacrifice must undergo replacement checks once"):
			return false
		for index: int in range(cards.size()):
			var matching: Array = observer.events.filter(func(event: Array) -> bool: return event[0] == cards[index])
			if not assert_test_equal(matching, [[cards[index], zones[index],
					Effect.GameEventScript.Owner.PLAYER if index < 3 else Effect.GameEventScript.Owner.OPPONENT,
					"" if index < 3 else "aggro"]], "Sacrifice replacement context must preserve origin and controller"):
				return false
		if not assert_test_equal(outside.current_zone, GameZone.e.BATTLEFIELD_PLAYER_2,
				"Capture must leave other locations untouched"):
			return false
	for index: int in range(cards.size()):
		var card: CardData = cards[index]
		if not assert_test_equal(card.current_zone, GameZone.e.GRAVEYARD_PLAYER if card.playerOwned else GameZone.e.GRAVEYARD_OPPONENT,
				"Each victim must move to its owner's graveyard"):
			return false
		if not assert_test_true(deaths.count(card) == 1 and is_instance_valid(views[index])
				and not views[index].is_queued_for_deletion() and game.game_view.get_card_view(card) == views[index]
				and playbacks[card].status == CardAnimator.Playback.Status.RUNNING,
				"Each victim's original view must remain alive during its graveyard animation"):
			return false
	var gold_after_sacrifices: int = gold
	if not assert_test_true(game.game_data.player_gold.value == gold_after_sacrifices and notices.is_empty(),
			"Sacrifices award no gold; death triggers and capture notification must wait for animations"):
		return false
	if cancel:
		game.interactions.shutdown()
		for animator: CardAnimator in animators:
			animator.cancel_animation()
	else:
		# Four 0.8s animations advance together, including one container endpoint.
		for card: CardData in cards:
			playbacks[card].tween.custom_step(0.4)
		for index: int in range(cards.size()):
			if not assert_test_true(playbacks[cards[index]].status == CardAnimator.Playback.Status.RUNNING
					and is_instance_valid(views[index]) and not views[index].is_queued_for_deletion(),
					"Halfway through the shared timeline, all views must still be moving"):
				return false
		for index: int in range(cards.size() - 1):
			playbacks[cards[index]].tween.custom_step(0.41)
		if not assert_test_true(results.is_empty() and game.game_data.player_gold.value == gold_after_sacrifices
				and is_instance_valid(views[-1]) and not views[-1].is_queued_for_deletion(),
				"The last unfinished movement must hold the batch and its triggers"):
			return false
		playbacks[cards[-1]].tween.custom_step(0.41)
	for attempt: int in range(120):
		if not results.is_empty():
			break
		await game.get_tree().process_frame
	if not assert_test_equal(results, [true], "Graveyard batch must settle exactly once, including cancellation"):
		return false
	if not assert_test_true(presentation._movement_batch_depth == 0 and presentation._pending_movements.is_empty()
			and game.runtime.event_batch_depth == 0,
			"Settled graveyard batches must release movement and event state"):
		return false
	for index: int in range(cards.size()):
		if not assert_test_equal(playbacks[cards[index]].status,
				CardAnimator.Playback.Status.COMPLETED,
				"Every graveyard playback must settle with the correct status"):
			return false
		if not assert_test_true(not is_instance_valid(views[index]) or views[index].is_queued_for_deletion(),
				"Settled or cancelled graveyard movement must remove its view"):
			return false
	if capture:
		game.runtime.replacements.unregister_replacement_effect(observer)
	if cancel:
		return assert_test_true(game.game_data.player_gold.value == gold_after_sacrifices and notices.is_empty()
				and game.game_data.player_points.value == 0,
				"Cancellation must not resolve queued triggers or capture rewards")
	if not assert_test_equal(game.game_data.player_gold.value, gold_after_sacrifices + 2, "Death trigger must resolve once after all movements"):
		return false
	if capture:
		if not assert_test_equal(notices, [[0, true, gold_after_sacrifices, 0]],
				"Capture notification must precede the reward and queued death triggers"):
			return false
		return assert_test_equal(game.game_data.player_points.value, 1, "Capture must award its point exactly once")
	return assert_test_true(not game.playerControlLock.isLocked(), "Combat must release its control lock")

func test_lethal_combat_graveyard_movements_overlap() -> bool:
	return await _verify_graveyard_batch(false)

func test_capture_four_zone_graveyard_movements_overlap() -> bool:
	return await _verify_graveyard_batch(true)

func test_capture_graveyard_movement_cancellation_cleans_up() -> bool:
	return await _verify_graveyard_batch(true, true)

class _PostCombatDeathObserver extends ReplacementEffect:
	var survivor: CardData
	var snapshots: Array = []

	func apply_modification(context: Dictionary, runtime: MatchRuntime) -> Dictionary:
		snapshots.append([context.get("Amount"), survivor.current_zone, runtime.data.player_points.value])
		return context

func test_post_combat_capture_waits_for_death_animation_trigger_and_draw() -> bool:
	return await _verify_post_combat_capture_presentation(false)

func test_post_combat_death_animation_cancellation_prevents_capture() -> bool:
	return await _verify_post_combat_capture_presentation(true)

func _run_post_combat_presentation(results: Array[bool]) -> void:
	await game.runtime.combat.resolve_combat(GameZone.e.COMBAT_PLAYER_1)
	results.append(true)

func _verify_post_combat_capture_presentation(cancel: bool) -> bool:
	var dead: CardData = createCardFromName("Goblin", GameZone.e.COMBAT_PLAYER_1)
	createCardFromName("Goblin", GameZone.e.COMBAT_OPPONENT_1, false)
	var survivor: CardData = createCardFromName("Goblin", GameZone.e.COMBAT_PLAYER_1)
	var drawn: CardData = createCardFromName("Goblin", GameZone.e.DECK_PLAYER)
	var death := TriggeredAbility.new(dead, TriggeredAbility.GameEventType.CARD_DIED, EffectType.Type.ADD_GOLD)
	death.trigger_conditions[TriggeredAbility.TriggerCondition.VALID_CARD] = "Card.Self"
	death.effect_parameters = {"Amount": 2}
	dead.triggered_abilities.append(death)
	death.register_to_game(game.runtime)
	var observer := _PostCombatDeathObserver.new(survivor, {"EventType": EffectType.Type.ADD_GOLD}, {})
	observer.survivor = survivor
	game.runtime.replacements.register_replacement_effect(observer)
	var captures: Array = []
	game.runtime.outcomes.location_capturing.connect(func(index: int, by_player: bool) -> void:
		var draw_view: Card = game.game_view.get_card_view(drawn)
		captures.append([index, by_player, drawn.current_zone, is_instance_valid(draw_view)
			and draw_view.get_parent() == game.game_view.player_hand, observer.snapshots.size()]))
	game.game_data.get_combat_location(0).opponent_life.value = 1
	var gold: int = game.game_data.player_gold.value
	var paused: Array[CardAnimator.Playback] = []
	var animator: CardAnimator = game.game_view.get_card_view(dead).getAnimator()
	animator.gameplay_started.connect(func(playback: CardAnimator.Playback) -> void:
		if dead.current_zone == GameZone.e.GRAVEYARD_PLAYER and animator._current_animation_name == "move_to_position":
			playback.tween.pause()
			paused.append(playback))
	var results: Array[bool] = []
	_run_post_combat_presentation(results)
	for attempt: int in range(120):
		if not paused.is_empty():
			break
		await game.get_tree().process_frame
	if not assert_test_equal(paused.size(), 1, "Combat death movement must pause before its trigger and capture"):
		return false
	if not assert_test_true(results.is_empty() and captures.is_empty() and observer.snapshots.is_empty()
			and survivor.current_zone == GameZone.e.BATTLEFIELD_PLAYER_1
			and drawn.current_zone == GameZone.e.DECK_PLAYER and game.prompts._trigger_cards.is_empty(),
			"Death animation must finish before the win draw, trigger publication and capture"):
		return false
	if cancel:
		game.interactions.shutdown()
		animator.cancel_animation()
	else:
		paused[0].tween.set_speed_scale(1.0)
		paused[0].tween.custom_step(1.0)
	for attempt: int in range(240):
		if not results.is_empty():
			break
		await game.get_tree().process_frame
	game.runtime.replacements.unregister_replacement_effect(observer)
	if not assert_test_equal(results, [true], "Combat must settle after animation completion or cancellation"):
		return false
	if cancel:
		return assert_test_true(captures.is_empty() and observer.snapshots.is_empty()
			and game.game_data.player_gold.value == gold and game.game_data.player_points.value == 0
			and not game.playerControlLock.isLocked(),
			"Cancellation must release the lock without death effects or capture rewards")
	if not assert_test_equal(observer.snapshots, [[2, GameZone.e.BATTLEFIELD_PLAYER_1, 0]],
			"The death trigger resolves after combat cleanup, but before capture"):
		return false
	if not assert_test_equal(captures, [[0, true, GameZone.e.HAND_PLAYER, true, 1]],
			"The combat draw must be presented and the death trigger resolved before capture: " + str(captures)):
		return false
	return assert_test_equal([survivor.current_zone, game.game_data.player_gold.value,
			game.game_data.player_points.value], [GameZone.e.GRAVEYARD_PLAYER, gold + 2, 1],
			"Capture sacrifices the survivor without awarding additional gold")

func test_repeated_batched_move_to_graveyard_keeps_view_until_own_playback() -> bool:
	var card: CardData = createCardFromName("Goblin", GameZone.e.LOCATION_1_PLAYER_CAMP)
	await game.get_tree().process_frame
	var view: Card = game.game_view.get_card_view(card)
	var animator: CardAnimator = view.getAnimator()
	var paused: Array[CardAnimator.Playback] = []
	animator.gameplay_started.connect(func(playback: CardAnimator.Playback) -> void:
		playback.tween.set_speed_scale(1.0)
		playback.tween.pause()
		paused.append(playback))
	var presentation: GameScenePresentation = game.runtime.presentation as GameScenePresentation
	presentation.begin_movement_batch()
	# Match death/capture's event guard while both model moves are collected.
	game.runtime.event_batch_depth += 1
	var moved: Array[bool] = []
	_move_card_for_batch_test(card, GameZone.e.BATTLEFIELD_PLAYER_2, moved)
	_move_card_for_batch_test(card, GameZone.e.GRAVEYARD_PLAYER, moved)
	for attempt: int in range(120):
		if not paused.is_empty():
			break
		await game.get_tree().process_frame
	if not assert_test_true(paused.size() == 1 and moved == [true]
			and is_instance_valid(view) and not view.is_queued_for_deletion(),
			"Second move must wait for the first without removing or replacing the view"):
		return false
	paused[0].tween.custom_step(0.6)
	for attempt: int in range(60):
		if paused.size() == 2:
			break
		await game.get_tree().process_frame
	if not assert_test_true(paused.size() == 2 and paused[0].status == CardAnimator.Playback.Status.COMPLETED
			and moved == [true, true] and card.current_zone == GameZone.e.GRAVEYARD_PLAYER,
			"Graveyard movement must start only after the preceding movement completes"):
		return false
	game.runtime.event_batch_depth -= 1
	var finished: Array[bool] = []
	_finish_movement_batch_for_test(finished)
	paused[1].tween.custom_step(0.4)
	if not assert_test_true(finished.is_empty() and paused[1].status == CardAnimator.Playback.Status.RUNNING
			and is_instance_valid(view) and not view.is_queued_for_deletion()
			and game.game_view.get_card_view(card) == view,
			"Destroy must wait for this card's second, still-running graveyard animation"):
		return false
	paused[1].tween.custom_step(0.41)
	for attempt: int in range(60):
		if not finished.is_empty():
			break
		await game.get_tree().process_frame
	if not assert_test_true(finished == [true] and paused[1].status == CardAnimator.Playback.Status.COMPLETED
			and presentation._pending_movements.is_empty() and presentation._movement_batch_depth == 0,
			"Finishing the graveyard playback must settle and clear the batch"):
		return false
	return assert_test_true(not is_instance_valid(view) or view.is_queued_for_deletion(),
			"The view must be destroyed after its own graveyard movement completes")

func _move_card_for_batch_test(card: CardData, destination: GameZone.e, results: Array[bool]) -> void:
	results.append(await game.execute_move_card(card, destination))

func _finish_movement_batch_for_test(results: Array[bool]) -> void:
	await game.runtime.presentation.finish_movement_batch()
	results.append(true)

func test_movement_batch_serializes_repeated_card_and_preserves_single_moves() -> bool:
	var card: CardData = createCardFromName("Goblin", GameZone.e.LOCATION_1_PLAYER_CAMP)
	await game.get_tree().process_frame
	var animator: CardAnimator = game.game_view.get_card_view(card).getAnimator()
	var paused: Array[CardAnimator.Playback] = []
	animator.gameplay_started.connect(func(playback: CardAnimator.Playback) -> void:
		playback.tween.pause()
		paused.append(playback))
	game.runtime.presentation.begin_movement_batch()
	await game.execute_move_card(card, GameZone.e.BATTLEFIELD_PLAYER_2)
	for attempt: int in range(120):
		if not paused.is_empty():
			break
		await game.get_tree().process_frame
	var moved: Array[bool] = []
	_move_card_for_batch_test(card, GameZone.e.LOCATION_1_PLAYER_CAMP, moved)
	if not assert_test_true(paused.size() == 1 and moved.is_empty(), "A repeated card move must wait instead of replacing its first animation"):
		return false
	paused[0].tween.play()
	for attempt: int in range(60):
		if paused.size() == 2:
			break
		await game.get_tree().process_frame
	if not assert_test_equal(paused.size(), 2, "Second animation must start after the first settles"):
		return false
	if not assert_test_equal(paused[0].status, CardAnimator.Playback.Status.COMPLETED, "Repeated movement must not cancel the first animation"):
		return false
	var finished: Array[bool] = []
	_finish_movement_batch_for_test(finished)
	if not assert_test_true(finished.is_empty(), "Batch completion must await the repeated card's latest animation"):
		return false
	paused[1].tween.play()
	for attempt: int in range(60):
		if not finished.is_empty():
			break
		await game.get_tree().process_frame
	if not assert_test_equal(finished, [true], "Repeated card movement must not leave the batch waiting"):
		return false
	moved.clear()
	_move_card_for_batch_test(card, GameZone.e.BATTLEFIELD_PLAYER_2, moved)
	for attempt: int in range(120):
		if paused.size() >= 3:
			break
		await game.get_tree().process_frame
	if not assert_test_true(paused.size() == 3 and moved.is_empty(), "Outside a batch, individual movement must still wait for its animation"):
		return false
	paused[2].tween.play()
	for attempt: int in range(60):
		if not moved.is_empty():
			break
		await game.get_tree().process_frame
	return assert_test_equal(moved, [true], "Single-card movement must preserve its completion result")

func test_movement_batch_flushes_before_choice_prompt() -> bool:
	var card: CardData = createCardFromName("Goblin", GameZone.e.LOCATION_1_PLAYER_CAMP)
	await game.get_tree().process_frame
	var paused: Array[CardAnimator.Playback] = []
	game.game_view.get_card_view(card).getAnimator().gameplay_started.connect(
		func(playback: CardAnimator.Playback) -> void:
			playback.tween.pause()
			paused.append(playback), CONNECT_ONE_SHOT)
	game.runtime.presentation.begin_movement_batch()
	await game.execute_move_card(card, GameZone.e.BATTLEFIELD_PLAYER_2)
	for attempt: int in range(120):
		if not paused.is_empty():
			break
		await game.get_tree().process_frame
	var choices: Array = []
	_wait_runtime_bridge_choice(choices)
	if not assert_test_true(paused.size() == 1 and not game.game_view.card_choice_picker.visible, "Choices must not open over unfinished pooled movements"):
		return false
	paused[0].tween.play()
	for attempt: int in range(60):
		if game.game_view.card_choice_picker.visible:
			break
		await game.get_tree().process_frame
	if not assert_test_true(game.game_view.card_choice_picker.visible, "Choice prompt must open once pending movements finish"):
		return false
	game.interactions.shutdown()
	await game.runtime.presentation.finish_movement_batch()
	return assert_test_equal(choices, [null], "Prompt cancellation must still settle after a movement batch flush")

func test_movement_batch_teardown_releases_pending_followup() -> bool:
	var card: CardData = createCardFromName("Goblin", GameZone.e.LOCATION_1_PLAYER_CAMP)
	await game.get_tree().process_frame
	var paused: Array[CardAnimator.Playback] = []
	game.game_view.get_card_view(card).getAnimator().gameplay_started.connect(
		func(playback: CardAnimator.Playback) -> void:
			playback.tween.pause()
			paused.append(playback), CONNECT_ONE_SHOT)
	var presentation: GameScenePresentation = game.runtime.presentation as GameScenePresentation
	var game_ref: WeakRef = weakref(game)
	presentation.begin_movement_batch()
	await game.execute_move_card(card, GameZone.e.BATTLEFIELD_PLAYER_2)
	for attempt: int in range(120):
		if not paused.is_empty():
			break
		await game.get_tree().process_frame
	var results: Array[bool] = []
	_move_card_for_batch_test(card, GameZone.e.LOCATION_1_PLAYER_CAMP, results)
	if not assert_test_true(paused.size() == 1 and results.is_empty(), "Followup must actually be waiting for pooled presentation"):
		return false
	await test_runner.cleanup_game()
	await test_runner.get_tree().process_frame
	await presentation.finish_movement_batch()
	if not assert_test_equal(results.size(), 1, "Scene teardown must settle the pending movement continuation once"):
		return false
	if not assert_test_true(presentation._pending_movements.is_empty(), "Teardown must not retain pooled cards or waiters"):
		return false
	return assert_test_null(game_ref.get_ref(), "Pending movement and its adapter must not retain the freed game")

func test_match_local_card_view_mapping_survives_replacement_and_recreation() -> bool:
	var card_data := CardData.new()
	card_data.cardName = "View Mapping Regression"
	var first_view: Card = game.game_view.create_card_view(card_data)
	game.game_view.add_child(first_view)
	var replacement_view: Card = game.game_view.create_card_view(card_data)
	game.game_view.add_child(replacement_view)
	if not assert_test_equal(game.game_view.get_card_view(card_data), replacement_view,
			"Game-owned view creation must register the newest match-local view"):
		return false
	game.game_view._unregister_card_view(card_data, first_view)
	if not assert_test_equal(game.game_view.get_card_view(card_data), replacement_view,
			"Unregistering an old view must not remove its replacement"):
		return false

	var standalone_view: Card = load("res://Game/scenes/Card.tscn").instantiate() as Card
	standalone_view.setData(card_data)
	add_child(standalone_view)
	if not assert_test_equal(game.game_view.get_card_view(card_data), replacement_view,
			"Standalone cards must not override a game-owned mapping"):
		return false
	standalone_view.free()
	first_view.free()

	game.game_view.destroy_card_view(card_data)
	if not assert_test_null(game.game_view.get_card_view(card_data),
			"Destroying the mapped view must clear the match-local mapping"):
		return false
	await test_runner.get_tree().process_frame
	var recreated_view: Card = game.game_view.create_card_view(card_data)
	game.game_view.add_child(recreated_view)
	if not assert_test_equal(game.game_view.get_card_view(card_data), recreated_view,
			"A recreated view must register after destruction"):
		return false
	if not assert_test_true(recreated_view != replacement_view,
			"Recreation must produce a distinct live view"):
		return false
	recreated_view.queue_free()
	if not assert_test_null(game.game_view.get_card_view(card_data),
			"A queued-for-deletion view must not remain observable"):
		return false
	await test_runner.get_tree().process_frame
	var final_view: Card = game.game_view.create_card_view(card_data)
	game.game_view.add_child(final_view)
	return assert_test_equal(game.game_view.get_card_view(card_data), final_view,
			"A view must be registerable again after external destruction")

func test_match_outcome_rules_scene_adapter_releases_capture_subscription() -> bool:
	var runtime: MatchRuntime = game.runtime
	var location: CombatLocationData = runtime.data.get_combat_location(0)
	runtime.outcomes.apply_location_damage(0, 3, true)
	if not assert_test_equal(game.game_view.combat_zones[0].location_fill_opponent.control.current_value, 7.0, "Runtime location damage must decrease the opposing scene bar"):
		return false
	location.opponent_life.value = 0
	await runtime.outcomes.check_captures()
	if not assert_test_equal([runtime.data.player_points.value, location.opponent_life.value, game.game_view.combat_zones[0].location_fill_opponent.control.current_value], [1, 10, 10.0], "Capture must reward and reset the bound life bar"):
		return false
	var game_ref: WeakRef = weakref(game)
	await test_runner.cleanup_game()
	await test_runner.get_tree().process_frame
	if not assert_test_true(runtime.outcomes.location_capturing.get_connections().is_empty(), "Scene exit must detach capture presentation from a retained runtime"):
		return false
	return assert_test_null(game_ref.get_ref(), "Runtime outcome signals must not retain the scene")

func test_combat_strength_totals_refresh_after_state_checks() -> bool:
	var template: CardData = CardData.new()
	template.cardName = "Strength test"
	template._power = 3
	template._toughness = 3
	template.addType(CardData.CardType.CREATURE)
	var player: CardData = create_combat_fixture(template, GameZone.e.COMBAT_PLAYER_1, true)
	var opponent: CardData = create_combat_fixture(template, GameZone.e.COMBAT_OPPONENT_2, false)
	if not assert_test_true(player != null and opponent != null, "Both combat creatures must be created"):
		return false
	var first: CombatZone = game.game_view.combat_zones[0]
	var second: CombatZone = game.game_view.combat_zones[1]
	if not assert_test_equal([first.ally_total_strength.text, second.opponent_total_strength.text],
			["3", "3"], "Each location must show its own frontline power"):
		return false
	player.temporary_effects.append(TemporaryEffect.create_power_boost_effect(
			2, TemporaryEffect.Duration.PERMANENT, player))
	opponent.temporary_effects.append(TemporaryEffect.create_power_boost_effect(
			1, TemporaryEffect.Duration.PERMANENT, opponent))
	await game.resolveStateBasedAction()
	if not assert_test_equal([first.ally_total_strength.text, second.opponent_total_strength.text],
			["5", "4"], "State checks must refresh both sides using current effective power"):
		return false
	if not await game.execute_move_card(player, GameZone.e.GRAVEYARD_PLAYER):
		return assert_test_true(false, "The creature must leave the battlefield")
	return assert_test_equal(first.ally_total_strength.text, "0",
			"Moving a combatant out of play must remove its power from the total")

func test_combat_location_view_binding_rebinds_and_releases_runtime_state() -> bool:
	var view: CombatZone = game.game_view.combat_zones[1]
	var original: CombatLocationData = game.runtime.data.get_combat_location(1)
	if not assert_test_equal(view.location_data, original, "Combat view must bind the runtime's indexed location"):
		return false
	original.player_life.value = 4
	original.opponent_life.value = 7
	original.base_danger.value = 2
	if not assert_test_equal(view.location_danger_label.text, "2", "Base danger changes must update the numeric display"):
		return false
	original.accumulated_danger.value = 3
	original.isCombatResolved.value = true
	if not assert_test_equal([view.player_life_label.text, view.opponent_life_label.text],
			["4", "7"], "Both life labels must follow their bound location"):
		return false
	if not assert_test_equal(view.location_danger_label.text, "5", "Danger display follows the bound location's base and accumulated danger"):
		return false
	if not assert_test_equal(view.location_fill_player.control.current_value, 4.0, "Bound player capture bar must follow runtime state"):
		return false
	if not assert_test_equal([view.location_fill_opponent.control.current_value, view.location_fill_opponent.control.max_value], [7.0, 10.0], "Bound opponent life bar must follow runtime state"):
		return false
	if not assert_test_equal(view.resolve_fight_button.resolve_fight.text, "Done", "Bound completion button must follow runtime state"):
		return false
	original.isCombatResolved.value = false
	original.isCombatStarted = true
	game.presentation.combat_location_started(1)
	if not assert_test_equal(view.resolve_fight_button.resolve_fight.text, "Resolve", "A started fight must show the resolve action"):
		return false
	var replacement := CombatLocationData.new()
	replacement.player_life.value = 2
	replacement.base_danger.value = 1
	view.bind_location(replacement)
	view.bind_location(replacement)
	original.player_life.value = 9
	original.base_danger.value = 8
	original.isCombatResolved.value = true
	if not assert_test_equal(view.location_danger_label.text, "1", "Rebinding disconnects the previous location's danger"):
		return false
	if not assert_test_equal([view.player_life_label.text, view.opponent_life_label.text],
			["2", "10"], "Rebinding must display the new location's life values"):
		return false
	if not assert_test_equal(view.location_fill_player.control.current_value, 2.0, "Rebinding must initialize the new model and disconnect the old capture bar"):
		return false
	if not assert_test_equal(view.resolve_fight_button.resolve_fight.text, "Fight", "Rebinding must initialize unresolved button state"):
		return false
	if not assert_test_false(original.player_life.value_changed.is_connected(view.location_fill_player.setCurrentValue), "Old model must not retain view subscriptions"):
		return false
	if not assert_test_false(original.opponent_life.value_changed.is_connected(view.location_fill_opponent.setCurrentValue), "Old model must release the opponent bar"):
		return false
	view.bind_location(original)
	var runtime: MatchRuntime = game.runtime
	await test_runner.cleanup_game()
	await test_runner.get_tree().process_frame
	for location: CombatLocationData in runtime.data.combatLocationDatas:
		for observable: Variant in [location.player_life, location.opponent_life, location.isCombatResolved, location.base_danger, location.accumulated_danger]:
			if not assert_test_true(observable.value_changed.get_connections().is_empty(), "Retained runtime location must release all scene subscriptions on exit"):
				return false
	return true

func test_match_runtime_scene_bridge_shares_state_and_releases_on_teardown() -> bool:
	var runtime: MatchRuntime = game.runtime
	if not assert_test_equal(game.game_data, runtime.data, "Game must expose runtime state, not maintain a second model"):
		return false
	if not assert_test_equal(game.interactions, runtime.interactions, "Runtime and scene prompts must share one cancellation owner"):
		return false
	var card: CardData = createCardFromName("Goblin", GameZone.e.HAND_PLAYER)
	if not assert_test_true(card in runtime.data.get_cards_in_zone(GameZone.e.HAND_PLAYER), "Legacy card creation must update the runtime-owned model"):
		return false
	var results: Array = []
	_wait_runtime_bridge_choice(results)
	if not assert_test_true(game.game_view.card_choice_picker.visible, "Runtime choice must reach the existing scene picker"):
		return false
	var game_ref: WeakRef = weakref(game)
	await test_runner.cleanup_game()
	await test_runner.get_tree().process_frame
	if not assert_test_equal(results, [null], "Scene exit must cancel a prompt requested through the runtime"):
		return false
	if not assert_test_true(runtime.interactions.is_stopped(), "Scene exit must shut down its runtime"):
		return false
	if not assert_test_false(runtime.interactions.is_busy(), "Runtime shutdown must release scene-backed prompts"):
		return false
	if not assert_test_null(await runtime.choose_card([], true, null), "Retained stopped runtime must not reopen freed scene controls"):
		return false
	return assert_test_null(game_ref.get_ref(), "Retained runtime and presentation adapter must not retain the Game scene")

func _wait_runtime_bridge_choice(results: Array) -> void:
	results.append(await game.runtime.choose_card([get_test_card_template("Goblin")], true, null))

func test_combat_controller_position_exchange_updates_model_and_view() -> bool:
	var first: CardData = createCardFromName("Goblin", GameZone.e.COMBAT_PLAYER_1)
	var middle: CardData = createCardFromName("Goblin", GameZone.e.COMBAT_PLAYER_1)
	var last: CardData = createCardFromName("Goblin", GameZone.e.COMBAT_PLAYER_1)
	var opponent: CardData = createCardFromName("Goblin", GameZone.e.COMBAT_OPPONENT_1, false)
	var camped: CardData = createCardFromName("Goblin", GameZone.e.LOCATION_1_PLAYER_CAMP)
	var grid: GridContainer3D = game.game_view.combat_zones[0].ally_side
	var indicator: DropTargetIndicator = grid.get_node("DropTargetIndicator") as DropTargetIndicator
	if not assert_test_true(game.exchange_card_positions_in_combat(first, last), "Game facade must delegate same-zone exchanges to the combat owner"):
		return false
	var first_view: Card = game.game_view.get_card_view(first)
	var middle_view: Card = game.game_view.get_card_view(middle)
	var last_view: Card = game.game_view.get_card_view(last)
	var expected_order: Array[Card] = [last_view, middle_view, first_view]
	if not assert_test_true(indicator != null and indicator.get_parent() == grid,
			"The row's drop indicator must remain a non-card sibling of CardViews"):
		return false
	var sibling := Node3D.new()
	sibling.name = "TestNonCardGridSibling"
	grid.add_child(sibling)
	for card_view: Card in [first_view, middle_view, last_view]:
		if not assert_test_true(card_view.get_parent() == grid.card_views and GridContainer3D.grid_for_card(card_view) == grid,
				"Every combat card view must be owned by the grid's dedicated CardViews child"):
			return false
	if not assert_test_equal(grid.card_views.get_children(), expected_order,
			"CardViews must contain only cards, in model order after the first/last exchange"):
		return false
	if not assert_test_equal(game.game_data.get_combatants(0, true),
			{last: 0, middle: 1, first: 2},
			"Exchange must swap backend combat columns without reordering physical battlefield membership"):
		return false
	if not assert_test_true(game.combat.exchange_positions(middle, first), "Combat owner must exchange the second and third cards"):
		return false
	expected_order = [last_view, first_view, middle_view]
	if not assert_test_true(game.game_data.get_combatants(0, true) == {last: 0, first: 1, middle: 2}
			and grid.card_views.get_children() == expected_order,
			"Swapping the second and third combat columns must update combat membership and CardViews consistently"):
		return false
	if not assert_test_true(game.combat.exchange_positions(first, middle), "Combat owner must accept the same second/third swap in reversed argument order"):
		return false
	expected_order = [last_view, middle_view, first_view]
	if not assert_test_true(game.game_data.get_combatants(0, true) == {last: 0, middle: 1, first: 2}
			and grid.card_views.get_children() == expected_order,
			"Reversing swap arguments must preserve backend columns and the correct view ordering"):
		return false
	if not assert_test_true(grid.get_node_or_null("TestNonCardGridSibling") == sibling
			and sibling.get_parent() == grid and grid.card_views.get_child_count() == 3
			and grid.card_views.get_children() == expected_order
			and grid.get_card_positions().size() == 3,
			"Non-card grid siblings must not change card count, layout count, or CardViews ordering"):
		return false
	sibling.free()
	if not assert_test_equal(game.combat.get_creatures_in_front(last), [opponent], "Front targeting must immediately use the exchanged order"):
		return false
	if not assert_test_false(game.combat.exchange_positions(last, opponent), "Combat owner must reject exchanges across opposing sides"):
		return false
	if not assert_test_false(game.combat.exchange_positions(last, camped), "Combat owner must reject exchanges with camp cards"):
		return false
	if not assert_test_equal(game.game_data.get_combatants(0, true),
			{last: 0, middle: 1, first: 2},
			"Rejected exchanges must not mutate backend combat columns"):
		return false
	var controller: CombatController = game.combat
	var game_ref: WeakRef = weakref(game)
	await test_runner.cleanup_game()
	await test_runner.get_tree().process_frame
	if not assert_test_not_null(controller, "Test must retain the combat owner across teardown"):
		return false
	return assert_test_null(game_ref.get_ref(), "Neither the retained combat owner nor its internal resolver may retain Game")

func test_orphaned_registry_clears_on_teardown_without_retaining_game() -> bool:
	var registry: LingeringEffectController = game.lingering_controller
	var game_ref: WeakRef = weakref(game)
	var source := CardData.new()
	source.cardName = "Persistent Teardown Source"
	var ability := LingeringEffect.new(source, TriggeredAbility.GameEventType.END_OF_TURN, EffectType.Type.ADD_GOLD)
	game.lingering_controller.register(ability)
	if not assert_test_equal(registry.effects, [ability], "Controller must own the live ability before teardown"):
		return false
	await test_runner.cleanup_game()
	await test_runner.get_tree().process_frame
	if not assert_test_true(registry.effects.is_empty(), "Game exit must detach even persistent abilities from a retained controller"):
		return false
	if not assert_test_null(ability.game_ref.get_ref(), "Retained ability must not keep Game alive"):
		return false
	return assert_test_null(game_ref.get_ref(), "Retained registry must not keep Game alive")

func test_battle_outcome_coordinator_does_not_retain_game() -> bool:
	var coordinator: BattleOutcomeCoordinator = game.outcomes
	var game_ref: WeakRef = weakref(game)
	var view: CombatZone = game.game_view.combat_zones[0]
	var location: CombatLocationData = view.location_data
	var before: int = location.opponent_life.value
	game._apply_damage_to_location(0, true, view)
	if not assert_test_equal(location.opponent_life.value, before, "Nonpositive location damage must leave life unchanged"):
		return false
	game._apply_damage_to_location(1, true, view)
	await game.game_view.flush_resolved_events()
	if not assert_test_equal(location.opponent_life.value, before - 1, "Location damage facade must reduce opposing life"):
		return false
	game.combat_finished = true
	if not assert_test_true(coordinator.finished, "Game's compatibility property must share the outcome owner's completion flag"):
		return false
	await test_runner.cleanup_game()
	await test_runner.get_tree().process_frame
	if not assert_test_true(coordinator.finished, "Retained outcome owner must remain available for the lifetime check"):
		return false
	return assert_test_null(game_ref.get_ref(), "Outcome owner must not retain Game after teardown")

func test_deck_coordinator_creates_drawable_views_and_releases_with_game() -> bool:
	var template: CardData = get_test_card_template("Goblin")
	game.game_data.playerDeckList.deck_cards = [template]
	var coordinator: DeckCoordinator = game.decks
	var game_ref: WeakRef = weakref(game)
	game.replenish_deck_zone(GameZone.e.DECK_PLAYER)
	var card: CardData = game.game_data.get_cards_in_zone(GameZone.e.DECK_PLAYER)[0]
	if not assert_test_true(card != template and card.playerOwned and card.playerControlled, "Deck owner must use the shared owned-card creation path"):
		return false
	if not assert_test_null(game.game_view.get_card_view(card), "Deck containers must retain lazy view creation until a card is drawn"):
		return false
	await game.drawCard(1, true)
	if not assert_test_equal(card.current_zone, GameZone.e.HAND_PLAYER, "Replenished card must pass through the normal draw pipeline"):
		return false
	if not assert_test_not_null(game.game_view.get_card_view(card), "Drawing a replenished card must create its view"):
		return false
	if not assert_test_equal(game.game_view.get_card_view(card).get_parent(), game.game_view.player_hand, "Draw must finish with its view in the player's hand"):
		return false
	await test_runner.cleanup_game()
	await test_runner.get_tree().process_frame
	if not assert_test_not_null(coordinator, "Test must retain the collaborator across teardown"):
		return false
	return assert_test_null(game_ref.get_ref(), "Retaining the deck coordinator must not retain Game")

func test_player_movement_permission_uses_current_control() -> bool:
	var card_data: CardData = createCardFromName("Goblin", GameZone.e.LOCATION_1_PLAYER_CAMP)
	card_data.playerOwned = false
	if not assert_test_true(game.can_player_move_card(card_data), "An opponent-owned card controlled by the player can move"):
		return false
	card_data.playerOwned = true
	card_data.playerControlled = false
	if not assert_test_false(game.can_player_move_card(card_data), "Owning a card does not grant movement after losing control"):
		return false
	var origin: GameZone.e = card_data.current_zone
	await game.tryMoveCard(card_data, game.game_view.combat_zones[0])
	if not assert_test_equal(card_data.current_zone, origin, "Direct user movement must enforce the same permission"):
		return false
	card_data.playerControlled = true
	if not assert_test_true(game.can_player_move_card(card_data), "Restoring control must restore movement without a unit exhaustion state"):
		return false
	var lock = game.playerControlLock.addLock()
	var locked: bool = game.can_player_move_card(card_data)
	game.playerControlLock.removeLock(lock)
	if not assert_test_false(locked, "Game locks prevent manual movement"):
		return false
	var pool: Array[CardData] = [card_data]
	var request: SelectionRequest = SelectionRequest.new().with_pool(pool).optional()
	var results: Array = []
	_run_managed_selection(results, request)
	if not await waitForSelectionStart(30):
		return false
	var selecting: bool = game.can_player_move_card(card_data)
	game.cancelSelection()
	return assert_test_false(selecting, "Target selection must not start a drag")

func _run_managed_selection(results: Array, request: SelectionRequest) -> void:
	results.append(await game.start_card_selection(request))

func test_prompt_coordinator_uses_independent_explicit_requests() -> bool:
	var first: CardData = createCardFromName("Goblin", GameZone.e.LOCATION_1_PLAYER_CAMP)
	var other: CardData = createCardFromName("Goblin", GameZone.e.LOCATION_2_PLAYER_CAMP)
	var request: SelectionRequest = SelectionRequest.new().with_pool([first]).with_preselected([first])
	var other_request: SelectionRequest = SelectionRequest.new().with_pool([other]).with_preselected([other])
	var result: Variant = await game.prompts.select_cards(request)
	if not assert_test_equal(result, [first], "Prompt coordinator must use the request passed to this invocation"):
		return false
	var other_result: Variant = await game.prompts.select_cards(other_request)
	if not assert_test_equal(other_result, [other], "A second prompt must use its own explicit request"):
		return false
	var invalid: SelectionRequest = SelectionRequest.new().with_pool([first]).with_preselected([first]) \
		.with_selection_validator(func(_cards: Array) -> bool: return false)
	if not assert_test_null(await game.prompts.select_cards(invalid), "Direct prompts must reject invalid preselected cards"):
		return false
	if not assert_test_null(await game.start_card_selection(invalid), "Runtime selections must reject invalid preselected cards"):
		return false
	if not assert_test_false(game.interactions.is_busy(), "Direct prompt entry must release the shared session"):
		return false
	return assert_test_equal(game.game_view._btn_stack.size(), 1, "Preselected prompt must not acquire persistent controls")

func test_prompt_coordinator_releases_active_choice_on_game_teardown() -> bool:
	var coordinator_ref: WeakRef = weakref(game.prompts)
	var interactions: InteractionCoordinator = game.interactions
	var results: Array[OperationResult] = []
	_run_draft_for_ui_shutdown({"Archetype": "Punglynd", "Mandatory": false}, results)
	if not assert_test_true(game.game_view.card_choice_picker.visible, "Test must tear down an active picker"):
		return false
	await test_runner.cleanup_game()
	await test_runner.get_tree().process_frame
	if not assert_test_equal(results.size(), 1, "Teardown must release the caller awaiting the extracted coordinator"):
		return false
	if not assert_test_equal(results[0].status, OperationResult.Status.CANCELLED, "Teardown must preserve shutdown rather than player-decline semantics"):
		return false
	if not assert_test_false(interactions.is_busy(), "No prompt session may survive game teardown"):
		return false
	return assert_test_null(coordinator_ref.get_ref(), "Prompt callbacks must not keep the extracted coordinator or game alive")

func test_cast_coordinator_releases_pending_cast_on_game_teardown() -> bool:
	var probe: CastingPresentationProbe = _casting_presentation_probe()
	var source: CardData = createCardFromName("Bolt", GameZone.e.HAND_PLAYER)
	createCardFromName("Goblin", GameZone.e.LOCATION_1_PLAYER_CAMP)
	createCardFromName("Goblin", GameZone.e.LOCATION_2_PLAYER_CAMP)
	setPlayerGold(5)
	var coordinator_ref: WeakRef = weakref(game.casting)
	var game_ref: WeakRef = weakref(game)
	var interactions: InteractionCoordinator = game.interactions
	var completed: Array = []
	_capture_cast_result(source, GameZone.e.LOCATION_2_PLAYER_CAMP, completed)
	if not await waitForSelectionStart(30):
		return false
	if not assert_test_true(interactions.is_busy(), "Teardown must exercise a suspended cast and its nested target prompt"):
		return false
	if not assert_test_equal([probe.preparations, probe.origins, game.game_view.get_card_view(source).get_parent()],
			[[source], [GameZone.e.HAND_PLAYER], game.game_view.get_parent()],
			"The suspended target choice must display its casting source exactly once"):
		return false
	await test_runner.cleanup_game()
	await test_runner.get_tree().process_frame
	if not assert_test_equal(completed, [false], "Teardown must release the casting caller exactly once without playing"):
		return false
	if not assert_test_false(interactions.is_busy(), "Cast and nested prompt sessions must both close during teardown"):
		return false
	if not assert_test_null(game_ref.get_ref(), "Pending cast callbacks must not retain Game after shutdown"):
		return false
	return assert_test_null(coordinator_ref.get_ref(), "Suspended cast must not retain its extracted coordinator")

func _capture_cast_result(card: CardData, destination: GameZone.e, results: Array) -> void:
	results.append(await game.tryPlayCard(card, destination))

func test_resolution_coordinator_releases_active_trigger_on_game_teardown() -> bool:
	var source: CardData = createCardFromName("Goblin", GameZone.e.LOCATION_1_PLAYER_CAMP)
	var coordinator_ref: WeakRef = weakref(game.resolution)
	var game_ref: WeakRef = weakref(game)
	var interactions: InteractionCoordinator = game.interactions
	game.trigger_queue.add_resolvable(source, {
		"type": "InstructionContinuation", "effect_type": EffectType.Type.DRAFT
	}, {"Archetype": "Punglynd", "Mandatory": false})
	var completed: Array = []
	_capture_resolution_guard_after_drain(completed)
	if not assert_test_true(game.game_view.card_choice_picker.visible, "Queued instruction must suspend in a real choice prompt"):
		return false
	if not assert_test_true(game.is_resolving_triggers, "The extracted drain must retain its guard while awaiting UI"):
		return false
	await test_runner.cleanup_game()
	await test_runner.get_tree().process_frame
	if not assert_test_equal(completed, [false], "Shutdown must release the drain exactly once and unwind its guard"):
		return false
	if not assert_test_false(interactions.is_busy(), "No trigger-owned prompt session may survive shutdown"):
		return false
	if not assert_test_null(game_ref.get_ref(), "The suspended resolution must not retain Game"):
		return false
	return assert_test_null(coordinator_ref.get_ref(), "Resolution callbacks must release their owner after teardown")

func _capture_resolution_guard_after_drain(results: Array) -> void:
	await game.resolve_queue()
	results.append(game.is_resolving_triggers)

func test_managed_selection_restores_source_and_releases_commands() -> bool:
	var source: CardData = createCardFromName("Goblin", GameZone.e.LOCATION_1_PLAYER_CAMP)
	var target: CardData = createCardFromName("Goblin", GameZone.e.LOCATION_1_PLAYER_CAMP)
	var card: Card = game.game_view.get_card_view(source)
	var position_before: Vector3 = card.position
	var pool: Array[CardData] = [target, source]
	var request: SelectionRequest = SelectionRequest.new().with_pool(pool).with_casting_card(source)
	var results: Array = []
	_run_managed_selection(results, request)
	if not await waitForSelectionStart(30):
		return false
	if not assert_test_false(game.can_player_issue_commands(), "Selection owns input until cleanup completes"):
		return false
	game.selection_manager.handle_card_click(game.game_view.get_card_view(target))
	game.selection_manager.validate_selection()
	if not assert_test_equal(results, [[target]], "Selection should return its chosen cards"):
		return false
	if not assert_test_false(game.interactions.is_busy(), "A standalone selection must release its session"):
		return false
	if not assert_test_true(game.can_player_issue_commands(), "An ability/effect selection must not leave the command gate locked"):
		return false
	for _frame: int in range(120):
		if card.position == position_before and card.card_representation.position.is_zero_approx():
			break
		await test_runner.get_tree().process_frame
	if not assert_test_equal(card.position, position_before, "Selection preview must restore the source's layout position"):
		return false
	return assert_test_true(card.card_representation.position.is_zero_approx(), "Selection cleanup restores the source's visual position")

func test_managed_cast_cancellation_during_preparation_restores_hand() -> bool:
	var probe: CastingPresentationProbe = _casting_presentation_probe()
	var source: CardData = createCardFromName("Bolt", GameZone.e.HAND_PLAYER)
	createCardFromName("Goblin", GameZone.e.LOCATION_1_PLAYER_CAMP)
	createCardFromName("Goblin", GameZone.e.LOCATION_2_PLAYER_CAMP)
	setPlayerGold(5)
	var completed: Array = []
	_play_card_for_view_test(source, GameZone.e.LOCATION_1_PLAYER_CAMP, completed)
	for _frame: int in range(120):
		if game.game_view.get_card_view(source).get_parent() == game.game_view.get_parent():
			break
		await game.get_tree().process_frame
	if not assert_test_equal([probe.preparations, game.game_view.get_card_view(source).get_parent()],
			[[source], game.game_view.get_parent()], "Cancellation must interrupt actual cast preparation"):
		game.cancelSelection()
		return false
	game.cancelSelection()
	await test_runner.get_tree().process_frame
	if not assert_test_false(game.interactions.is_busy(), "Cancelling casting preparation must release the session"):
		return false
	if not assert_test_equal(completed.size(), 1, "Cancellation should release the cast waiter"):
		return false
	if not assert_test_equal(game.game_view.get_card_view(source).get_parent(), game.game_view.player_hand, "Cancelled cast returns to its hand"):
		return false
	if not assert_test_equal(game.game_data.player_gold.getValue(), 5.0, "Cancelled preparation must not spend gold"):
		return false
	return assert_test_false(game.selection_manager.is_selecting(), "Cancelled preparation must not open a later selection")

func test_managed_cast_cleanup_does_not_restore_forcibly_moved_card() -> bool:
	var probe: CastingPresentationProbe = _casting_presentation_probe()
	var template: CardData = CardLoaderAL.parse_card_data(
		"Name:Movement X fixture\nManaCost:1X\nTypes:Creature\nPower:1\nToughness:1")
	var source: CardData = game.createCardData(template, GameZone.e.HAND_PLAYER, true)
	setPlayerGold(5)
	var completed: Array = []
	_play_card_for_view_test(source, GameZone.e.LOCATION_1_PLAYER_CAMP, completed)
	for _frame: int in range(120):
		if game.game_view.get_card_view(source).get_parent() == game.game_view.get_parent():
			break
		await game.get_tree().process_frame
	if not assert_test_equal([probe.preparations, game.game_view.get_card_view(source).get_parent()],
			[[source], game.game_view.get_parent()], "Forced movement must supersede actual cast preparation"):
		game.cancelSelection()
		return false
	await game.execute_move_card(source, GameZone.e.LOCATION_2_PLAYER_CAMP)
	for _frame: int in range(120):
		if not game.interactions.is_busy():
			break
		await test_runner.get_tree().process_frame
	if not assert_test_true(game.game_view.get_card_view(source).get_parent() == game.game_view.combat_zones[1].ally_camp.card_views
			and GridContainer3D.grid_for_card(game.game_view.get_card_view(source)) == game.game_view.combat_zones[1].ally_camp,
			"Cancelled cast must not restore a newer forced move"):
		return false
	return assert_test_false(game.interactions.is_busy(), "Superseded preparation releases the cast session")

func test_managed_cast_failed_payment_restores_hand() -> bool:
	var probe: CastingPresentationProbe = _casting_presentation_probe()
	var source: CardData = createCardFromName("Bolt", GameZone.e.HAND_PLAYER)
	var target: CardData = createCardFromName("Goblin", GameZone.e.LOCATION_1_PLAYER_CAMP)
	createCardFromName("Goblin", GameZone.e.LOCATION_2_PLAYER_CAMP)
	setPlayerGold(0)
	var results: Array = []
	_capture_cast_result(source, GameZone.e.LOCATION_1_PLAYER_CAMP, results)
	if not assert_test_true(await waitForSelectionStart(120), "Payment failure must follow a genuine target choice"):
		game.cancelSelection()
		return false
	if not assert_test_equal([probe.preparations, game.game_view.get_card_view(source).get_parent()],
			[[source], game.game_view.get_parent()], "Payment failure must exercise a staged card"):
		game.cancelSelection()
		return false
	game.selection_manager.handle_card_click(game.game_view.get_card_view(target))
	game.selection_manager.validate_selection()
	for _frame: int in range(120):
		if not results.is_empty():
			break
		await test_runner.get_tree().process_frame
	if not assert_test_equal(results, [false], "Insufficient gold must reject the selected spell"):
		return false
	for _frame: int in range(120):
		if game.game_view.get_card_view(source).get_parent() == game.game_view.player_hand:
			break
		await test_runner.get_tree().process_frame
	if not assert_test_equal(game.game_view.get_card_view(source).get_parent(), game.game_view.player_hand, "Payment failure must restore the cast preview"):
		return false
	return assert_test_true(game.can_player_issue_commands(), "Payment failure cannot leave player input restricted")

func test_forced_selections_skip_ui_but_optional_single_target_can_decline() -> bool:
	var first: CardData = createCardFromName("Goblin", GameZone.e.LOCATION_1_PLAYER_CAMP)
	var second: CardData = createCardFromName("Goblin", GameZone.e.LOCATION_2_PLAYER_CAMP)
	var prompts: Array[bool] = []
	game.selection_manager.selection_started.connect(func() -> void:
		prompts.append(true)
		game.cancelSelection())
	var forced: Variant = await game.start_card_selection(SelectionRequest.new().with_pool([first, second]).with_count(2))
	if not assert_test_equal(forced, [first, second], "A single possible target set must auto-select all required cards"):
		return false
	var empty: Variant = await game.start_card_selection(SelectionRequest.new().optional())
	if not assert_test_equal(empty, [], "An optional selection with no candidates must skip with no selected cards"):
		return false
	var impossible: Variant = await game.start_card_selection(SelectionRequest.new().with_pool([first]).with_count(2))
	if not assert_test_null(impossible, "An impossible required selection must fail without prompting"):
		return false
	if not assert_test_true(prompts.is_empty(), "Forced, empty, and impossible selections must not open UI"):
		return false
	var optional: Variant = await game.start_card_selection(SelectionRequest.new().with_pool([first]).optional())
	if not assert_test_null(optional, "A lone optional target must retain the player's choice to decline"):
		return false
	return assert_test_equal(prompts.size(), 1, "Only the meaningful optional decision must be presented")

func test_bolt_with_single_legal_target_skips_target_prompt() -> bool:
	var probe: CastingPresentationProbe = _casting_presentation_probe()
	var bolt: CardData = createCardFromName("Bolt", GameZone.e.HAND_PLAYER)
	var target: CardData = createCardFromName("Goblin", GameZone.e.LOCATION_1_OPPONENT_CAMP, false)
	var cast_events: Array[CardData] = []
	game.runtime.spell_cast.connect(func(card: CardData) -> void: cast_events.append(card))
	var prompts: Array[bool] = []
	game.selection_manager.selection_started.connect(func() -> void:
		prompts.append(true)
		game.cancelSelection())
	if not assert_test_true(await game.tryPlayCard(bolt, GameZone.e.LOCATION_1_PLAYER_CAMP), "Bolt must automatically target the sole legal unit"):
		return false
	if not assert_test_true(prompts.is_empty(), "Bolt must not ask to confirm a forced target"):
		return false
	if not assert_test_true(probe.preparations.is_empty(), "A forced target must not stage the spell"):
		return false
	if not assert_test_equal(bolt.current_zone, GameZone.e.GRAVEYARD_PLAYER, "The automatically targeted spell must still be cast"):
		return false
	if not assert_test_equal(cast_events, [bolt], "The forced cast must emit exactly one spell-cast event"):
		return false
	return assert_test_equal(target.current_zone, GameZone.e.GRAVEYARD_OPPONENT, "The forced target must receive Bolt's damage")

func test_lazy_cast_direct_creature_and_preselected_spell() -> bool:
	var probe: CastingPresentationProbe = _casting_presentation_probe()
	setPlayerGold(10)
	var creature: CardData = createCardFromName("Goblin", GameZone.e.HAND_PLAYER)
	var changes: Array[Array] = []
	creature.zone_changed.connect(func(origin: GameZone.e, destination: GameZone.e) -> void:
		changes.append([origin, destination]))
	var entries: Array[CardData] = []
	game.runtime.card_entered_play.connect(func(card: CardData) -> void: entries.append(card))
	if not assert_test_true(await game.tryPlayCard(creature, GameZone.e.LOCATION_2_PLAYER_CAMP),
			"Ordinary creature must cast successfully"):
		return false
	if not assert_test_equal([creature.current_zone, changes, entries],
			[GameZone.e.BATTLEFIELD_PLAYER_2, [[GameZone.e.HAND_PLAYER, GameZone.e.BATTLEFIELD_PLAYER_2]], [creature]],
			"Creature must move directly and emit its usual single entry and zone events"):
		return false
	if not assert_test_true([creature, GameZone.e.HAND_PLAYER, GameZone.e.BATTLEFIELD_PLAYER_2] in probe.moves,
			"The presentation must animate the direct hand-to-camp movement"):
		return false
	var bolt: CardData = createCardFromName("Bolt", GameZone.e.HAND_PLAYER)
	var target: CardData = createCardFromName("Goblin", GameZone.e.LOCATION_1_OPPONENT_CAMP, false)
	var selections := MatchSelections.CardPlaySelections.new()
	selections.add_spell_target(target)
	var casts: Array[CardData] = []
	game.runtime.spell_cast.connect(func(card: CardData) -> void: casts.append(card))
	if not assert_test_true(await game.tryPlayCard(bolt, GameZone.e.LOCATION_1_PLAYER_CAMP, selections),
			"Preselected Bolt must resolve successfully"):
		return false
	if not assert_test_equal([bolt.current_zone, target.current_zone, casts],
			[GameZone.e.GRAVEYARD_PLAYER, GameZone.e.GRAVEYARD_OPPONENT, [bolt]],
			"Preselected Bolt must deal lethal damage and emit one spell-cast event"):
		return false
	if not assert_test_true([bolt, GameZone.e.HAND_PLAYER, GameZone.e.GRAVEYARD_PLAYER] in probe.moves,
			"The resolved spell must move directly from hand to graveyard"):
		return false
	if not assert_test_true(probe.records.any(func(record: Dictionary) -> bool:
			return record.get("event_type") == EffectType.Type.DEAL_DAMAGE),
			"The spell must still publish its damage presentation event"):
		return false
	return assert_test_equal([probe.preparations.size(), game.interactions.is_busy()], [0, false],
			"Neither automatic cast may prepare the casting zone or leak a session")

func test_lazy_cast_target_prompt_cancellation_restores_source() -> bool:
	var probe: CastingPresentationProbe = _casting_presentation_probe()
	var bolt: CardData = createCardFromName("Bolt", GameZone.e.HAND_PLAYER)
	createCardFromName("Goblin", GameZone.e.LOCATION_1_PLAYER_CAMP)
	createCardFromName("Goblin", GameZone.e.LOCATION_2_PLAYER_CAMP)
	setPlayerGold(5)
	var results: Array = []
	var casts: Array[CardData] = []
	game.runtime.spell_cast.connect(func(card: CardData) -> void: casts.append(card))
	_capture_cast_result(bolt, GameZone.e.LOCATION_1_PLAYER_CAMP, results)
	if not assert_test_true(await waitForSelectionStart(120), "Two legal targets must open a real prompt"):
		game.cancelSelection()
		return false
	if not assert_test_equal([probe.preparations, probe.origins, game.game_view.get_card_view(bolt).get_parent()],
			[[bolt], [GameZone.e.HAND_PLAYER], game.game_view.get_parent()],
			"Target choice must prepare exactly once and display the correct source"):
		game.cancelSelection()
		return false
	game.cancelSelection()
	await test_runner.get_tree().process_frame
	return assert_test_equal([results, bolt.current_zone, game.game_view.get_card_view(bolt).get_parent(),
			game.game_data.player_gold.value, casts, game.interactions.is_busy()],
			[[false], GameZone.e.HAND_PLAYER, game.game_view.player_hand, 5, [], false],
			"Cancelling must restore the card, avoid payment and cast events, and release both sessions")

func test_free_effect_cast_from_deck_and_graveyard_uses_real_target_prompt() -> bool:
	var probe: CastingPresentationProbe = _casting_presentation_probe()
	var target_template := CardData.new()
	target_template.cardName = "Free cast prompt target"
	target_template.addType(CardData.CardType.CREATURE)
	target_template._power = 10
	target_template._toughness = 10
	var first_target: CardData = game.createCardData(target_template, GameZone.e.LOCATION_1_OPPONENT_CAMP, false)
	var second_target: CardData = game.createCardData(target_template, GameZone.e.LOCATION_2_OPPONENT_CAMP, false)
	for origin: GameZone.e in [GameZone.e.DECK_PLAYER, GameZone.e.GRAVEYARD_PLAYER]:
		first_target.damage = 0
		second_target.damage = 0
		var spell: CardData = createCardFromName("Bolt", origin)
		var parent_results: Array = []
		var cast_results: Array = []
		_capture_nested_free_effect_cast(spell, parent_results, cast_results)
		if not await waitForSelectionStart(120):
			game.interactions.cancel_current()
			return false
		var prompt: InteractionCoordinator.Session = game.interactions.current()
		if not assert_test_true(prompt.kind == InteractionCoordinator.Kind.SELECTION
				and prompt.parent.kind == InteractionCoordinator.Kind.CAST
				and prompt.parent.parent.kind == InteractionCoordinator.Kind.ABILITY,
				"Effect cast must open a real target prompt beneath its cast and parent sessions"):
			game.interactions.cancel_current()
			return false
		var request: SelectionRequest = game.selection_manager.current_selection.request
		if not assert_test_true(request.pool.has(first_target) and request.pool.has(second_target)
				and request.casting_card == spell,
				"Target prompt must offer the actual legal battlefield targets for the container spell"):
			game.interactions.cancel_current()
			return false
		if not assert_test_true(not probe.preparations.is_empty()
				and probe.preparations.size() == probe.origins.size(),
				"Free cast must enter source preparation before presenting target selection"):
			game.interactions.cancel_current()
			return false
		if not assert_test_equal([probe.preparations.back(), probe.origins.back()],
				[spell, origin], "Free effect cast must prepare its source from its actual deck or graveyard origin"):
			game.interactions.cancel_current()
			return false
		game.selection_manager.handle_card_click(game.game_view.get_card_view(first_target))
		game.selection_manager.validate_selection()
		var deadline: int = Time.get_ticks_msec() + 4000
		while parent_results.is_empty() and Time.get_ticks_msec() < deadline:
			await test_runner.get_tree().process_frame
		if not assert_test_equal(parent_results.size(), 1, "Selecting a target must settle the enclosing parent operation"):
			return false
		if not assert_test_true(parent_results[0] is OperationResult
				and parent_results[0].status == OperationResult.Status.COMPLETED,
				"Completed nested cast result must propagate through the parent interaction"):
			return false
		if not assert_test_true(cast_results.size() == 1 and cast_results[0] is OperationResult
				and cast_results[0].status == OperationResult.Status.COMPLETED,
				"Nested free cast must propagate its completed result through the parent"):
			return false
		var damage_records: Array = cast_results[0].events.filter(func(record: Dictionary) -> bool:
			return record.get("event_type") == EffectType.Type.DEAL_DAMAGE)
		if not assert_test_equal([spell.current_zone, first_target.damage, second_target.damage,
				damage_records.size(), game.interactions.is_busy()],
				[GameZone.e.GRAVEYARD_PLAYER, 3, 0, 1, false],
				"Interactive effect cast must resolve its selected target and return nested event records"):
			return false
	return assert_test_equal([probe.preparations.size(), probe.origins],
		[2, [GameZone.e.DECK_PLAYER, GameZone.e.GRAVEYARD_PLAYER]],
		"Each interactive free cast must prepare exactly once from its source zone")

func _capture_nested_free_effect_cast(card: CardData, parent_results: Array, cast_results: Array) -> void:
	parent_results.append(await game.interactions.run(InteractionCoordinator.Kind.ABILITY,
		_resolve_nested_free_effect_cast.bind(card, cast_results), card))

func _resolve_nested_free_effect_cast(_session: InteractionCoordinator.Session, card: CardData,
		cast_results: Array) -> OperationResult:
	var result: OperationResult = await EffectFactory.execute_effect(
		EffectType.Type.CAST, {"Target": "Self"}, card, game)
	cast_results.append(result)
	return result

func test_nested_effect_cast_parent_cancellation_and_shutdown() -> bool:
	_casting_presentation_probe()
	var target_template := CardData.new()
	target_template.cardName = "Cancelled free cast target"
	target_template.addType(CardData.CardType.CREATURE)
	target_template._power = 10
	target_template._toughness = 10
	var target: CardData = game.createCardData(target_template, GameZone.e.LOCATION_1_OPPONENT_CAMP, false)
	game.createCardData(target_template, GameZone.e.LOCATION_2_OPPONENT_CAMP, false)
	var spell: CardData = createCardFromName("Bolt", GameZone.e.DECK_PLAYER)
	var parent_results: Array = []
	var cast_results: Array = []
	_capture_nested_free_effect_cast(spell, parent_results, cast_results)
	if not await waitForSelectionStart(120):
		game.interactions.shutdown()
		return false
	var selection: InteractionCoordinator.Session = game.interactions.current()
	if not assert_test_not_null(selection.parent, "Target prompt must retain its cast parent"):
		game.interactions.shutdown()
		return false
	if not assert_test_not_null(selection.parent.parent, "Cast must retain the enclosing ability parent"):
		game.interactions.shutdown()
		return false
	var root: InteractionCoordinator.Session = selection.parent.parent
	if not assert_test_equal(root.kind, InteractionCoordinator.Kind.ABILITY,
			"Cancellation scenario must have an active parent above the cast and target prompt"):
		game.interactions.shutdown()
		return false
	game.interactions._close(root, true)
	var cancel_deadline: int = Time.get_ticks_msec() + 2000
	while (cast_results.is_empty() or parent_results.is_empty()) and Time.get_ticks_msec() < cancel_deadline:
		await test_runner.get_tree().process_frame
	if not assert_test_true(cast_results.size() == 1 and cast_results[0].status == OperationResult.Status.CANCELLED,
			"Cancelling a nested parent must settle the in-flight effect cast as cancelled"):
		return false
	if not assert_test_equal([spell.current_zone, target.damage, parent_results, game.interactions.is_busy()],
			[GameZone.e.DECK_PLAYER, 0, [null], false],
			"Parent cancellation must leave the deck spell uncast and close every nested session"):
		return false

	target.damage = 0
	var shutdown_spell: CardData = createCardFromName("Bolt", GameZone.e.GRAVEYARD_PLAYER)
	parent_results.clear()
	cast_results.clear()
	_capture_nested_free_effect_cast(shutdown_spell, parent_results, cast_results)
	if not await waitForSelectionStart(120):
		game.interactions.shutdown()
		return false
	game.runtime.shutdown()
	var shutdown_deadline: int = Time.get_ticks_msec() + 2000
	while (cast_results.is_empty() or parent_results.is_empty()) and Time.get_ticks_msec() < shutdown_deadline:
		await test_runner.get_tree().process_frame
	if not assert_test_true(cast_results.size() == 1 and cast_results[0].status == OperationResult.Status.CANCELLED,
			"Runtime shutdown must settle a nested free cast as cancelled"):
		return false
	return assert_test_equal([shutdown_spell.current_zone, target.damage, parent_results,
			game.interactions.is_busy(), game.selection_manager.is_selecting()],
			[GameZone.e.GRAVEYARD_PLAYER, 0, [null], false, false],
			"Shutdown must not consume the graveyard spell or leave nested target UI/session state")

func test_free_effect_cast_moves_no_choice_permanents_directly() -> bool:
	var probe: CastingPresentationProbe = _casting_presentation_probe()
	for origin: GameZone.e in [GameZone.e.DECK_PLAYER, GameZone.e.GRAVEYARD_PLAYER]:
		var template := CardData.new()
		template.cardName = "Direct free permanent " + str(origin)
		template.goldCost = 8
		template.addType(CardData.CardType.CREATURE)
		template._power = 2
		template._toughness = 2
		var permanent: CardData = game.createCardData(template, origin, true)
		var result: OperationResult = await EffectFactory.execute_effect(
			EffectType.Type.CAST, {"Target": "Self"}, permanent, game)
		if not assert_test_true(result.success, "A no-choice permanent must complete a free effect cast"):
			return false
		if not assert_test_true(permanent.current_zone == GameZone.e.BATTLEFIELD_PLAYER_1
				and [permanent, origin, GameZone.e.BATTLEFIELD_PLAYER_1] in probe.moves,
				"Permanent must move directly from its source container to the battlefield"):
			return false
		if not assert_test_true(probe.preparations.is_empty(),
				"A cast with no player decisions must not stage the permanent for casting"):
			return false
	return assert_test_false(game.interactions.is_busy() or game.selection_manager.is_selecting(),
		"Direct no-choice permanent casts must not leave a cast session or target prompt")

func test_lazy_cast_replace_then_x_prepares_only_once() -> bool:
	var probe: CastingPresentationProbe = _casting_presentation_probe()
	var target: CardData = create_replace_test_target()
	var template: CardData = CardLoaderAL.parse_card_data(
		"Name:Replace X fixture\nManaCost:1X\nTypes:Creature\nPower:2\nToughness:2\n" +
		"AC:$ Replace | ValidCard$ Card.YouCtrl+Cost.1+Creature")
	if not assert_test_not_null(template, "Replace/X fixture must parse"):
		return false
	var source: CardData = game.createCardData(template, GameZone.e.HAND_PLAYER, true)
	setPlayerGold(5)
	var results: Array = []
	_capture_cast_result(source, GameZone.e.LOCATION_1_PLAYER_CAMP, results)
	if not assert_test_true(await waitForSelectionStart(120), "Optional Replace must prompt even for one target"):
		game.cancelSelection()
		return false
	if not assert_test_equal([probe.preparations, game.game_view.get_card_view(source).get_parent(),
			game.selection_manager.current_selection.request.is_optional],
			[[source], game.game_view.get_parent(), true],
			"Replace must present the correct casting source exactly once"):
		game.cancelSelection()
		return false
	game.game_view.main_action_button.pressed.emit()
	var ready: bool = false
	for _frame: int in range(120):
		if game.game_view.x_adjust_buttons.all(func(button: Button) -> bool: return button.visible):
			ready = true
			break
		await test_runner.get_tree().process_frame
	if not assert_test_true(ready, "Declining Replace must proceed to the X prompt"):
		game.cancelSelection()
		return false
	if not assert_test_equal([probe.preparations, probe.origins, game.game_view.get_card_view(source).get_parent()],
			[[source], [GameZone.e.HAND_PLAYER], game.game_view.get_parent()],
			"The later X prompt must reuse the same prepared source"):
		game.cancelSelection()
		return false
	game.game_view.main_action_button.pressed.emit()
	for _frame: int in range(120):
		if not results.is_empty():
			break
		await test_runner.get_tree().process_frame
	return assert_test_equal([results, source.current_zone, target.current_zone,
			game.game_data.player_gold.value, game.interactions.is_busy()],
			[[true], GameZone.e.BATTLEFIELD_PLAYER_1, GameZone.e.BATTLEFIELD_PLAYER_1, 4, false],
			"Declining Replace and confirming X=0 must cast normally and release the session")

func test_lazy_cast_does_not_restage_for_enter_play_ability_prompt() -> bool:
	var probe: CastingPresentationProbe = _casting_presentation_probe()
	create_replace_test_target()
	var merchant: CardData = createCardFromName("Punglynd Merchant", GameZone.e.HAND_PLAYER)
	setPlayerGold(2)
	var results: Array[bool] = []
	_capture_cast_result(merchant, GameZone.e.LOCATION_2_PLAYER_CAMP, results)
	if not assert_test_true(await waitForSelectionStart(120),
			"Merchant's optional Replace cost must open the first casting prompt"):
		game.cancelSelection()
		return false
	if not assert_test_equal([probe.preparations, probe.origins],
			[[merchant], [GameZone.e.HAND_PLAYER]],
			"The first real casting prompt must stage Merchant exactly once from hand"):
		game.cancelSelection()
		return false
	game.game_view.main_action_button.pressed.emit()

	var picker: CardChoicePicker = game.game_view.card_choice_picker
	var draft_ready: bool = false
	for _frame: int in range(120):
		if picker.visible:
			draft_ready = true
			break
		await test_runner.get_tree().process_frame
	if not assert_test_true(draft_ready, "Merchant's enter-play ability must open its later Draft prompt"):
		game.cancelSelection()
		return false
	var merchant_view: Card = game.game_view.get_card_view(merchant)
	if not assert_test_not_null(merchant_view, "Played Merchant must keep a rendered battlefield card"):
		game.cancelSelection()
		return false
	if not assert_test_equal([probe.preparations, merchant.current_zone, merchant_view.get_parent()],
			[[merchant], GameZone.e.BATTLEFIELD_PLAYER_2,
				game.game_view.combat_zones[1].ally_camp.card_views],
			"The later ability prompt must not restage the played Merchant"):
		game.cancelSelection()
		return false
	picker.call_deferred("_on_card_clicked", picker.h_box_container.get_child(0))
	for _frame: int in range(120):
		if not results.is_empty():
			break
		await test_runner.get_tree().process_frame
	return assert_test_equal([results, probe.preparations, merchant.current_zone,
			picker.visible, game.interactions.is_busy()],
			[[true], [merchant], GameZone.e.BATTLEFIELD_PLAYER_2, false, false],
			"Resolving the ability prompt must finish the cast without another staging pass or leaked session")

func test_lazy_cast_admin_hidden_lieutenant_spell() -> bool:
	var probe: CastingPresentationProbe = _casting_presentation_probe()
	var bolt: CardData = createCardFromName("Bolt", GameZone.e.HAND_CONTROL, false)
	bolt.lieutenant_role = "control"
	var target: CardData = createCardFromName("Goblin", GameZone.e.LOCATION_1_PLAYER_CAMP)
	var casts: Array[CardData] = []
	game.runtime.spell_cast.connect(func(card: CardData) -> void: casts.append(card))
	if not assert_test_true(game.game_view.get_card_view(bolt) == null, "Lieutenant hand starts hidden"):
		return false
	if not assert_test_true(await game.runtime.casting.play_admin(bolt, GameZone.e.LOCATION_2_OPPONENT_CAMP, false),
			"Automatic admin Bolt must resolve"):
		return false
	return assert_test_equal([probe.preparations, bolt.current_zone, target.current_zone, casts,
			game.interactions.is_busy()],
			[[], GameZone.e.GRAVEYARD_OPPONENT, GameZone.e.GRAVEYARD_PLAYER, [bolt], false],
			"Admin must select and resolve without staging, preserving spell events and cleanup")

func test_merchant_skips_unpayable_optional_recycle() -> bool:
	for index: int in range(2):
		createCardFromName("Goblin", GameZone.e.GRAVEYARD_PLAYER)
	var merchant: CardData = createCardFromName("Punglynd Merchant", GameZone.e.HAND_PLAYER)
	setPlayerGold(99)
	var picker: CardChoicePicker = game.game_view.card_choice_picker
	picker.visibility_changed.connect(func() -> void:
		if picker.visible:
			picker.call_deferred("_on_card_clicked", picker.h_box_container.get_child(0)))
	var prompts: Array[bool] = []
	game.selection_manager.selection_started.connect(func() -> void:
		prompts.append(true)
		game.cancelSelection())
	if not assert_test_true(await game.tryPlayCard(merchant, GameZone.e.LOCATION_2_PLAYER_CAMP), "Merchant must complete its play when optional Recycle cannot be paid"):
		return false
	if not assert_test_true(prompts.is_empty(), "Insufficient graveyard cards must skip the Recycle payment offer"):
		return false
	if not assert_test_not_null(game.last_drafted_card, "Non-payment must retain the drafted card"):
		return false
	var drafted: CardData = game.last_drafted_card
	if not assert_test_equal(drafted.goldCost, drafted.get_original_stat("goldCost"), "Skipped Recycle must not apply the paid cost reduction"):
		return false
	return assert_test_equal(game.game_data.get_cards_in_zone(GameZone.e.GRAVEYARD_PLAYER).size(), 2, "Unpayable Recycle must not consume any cards")

func test_managed_selection_requires_explicit_confirmation_and_releases_session() -> bool:
	var card: CardData = createCardFromName("Goblin", GameZone.e.LOCATION_1_PLAYER_CAMP)
	var request: SelectionRequest = SelectionRequest.new().with_pool([card]).optional()
	var results: Array = []
	_run_managed_selection(results, request)
	if not await waitForSelectionStart(30):
		return assert_test_true(false, "An optional selection with a candidate must present Validate and Cancel controls")
	if not assert_test_true(game.game_view.main_action_button.visible
			and not game.game_view.main_action_button.disabled
			and game.game_view.secondary_action_button.visible
			and game.game_view.secondary_action_button.text == "Cancel"
			and results.is_empty(),
			"A complete empty choice must stay open with both Validate and Cancel available"):
		game.cancelSelection()
		return false
	game.game_view.main_action_button.pressed.emit()
	for _frame: int in range(30):
		if not results.is_empty():
			break
		await test_runner.get_tree().process_frame
	if not assert_test_equal(results, [[]], "Explicit Validate must publish the empty selection"):
		return false
	if not assert_test_false(game.selection_manager.is_selecting(), "Immediate completion must clean up selection UI"):
		return false
	return assert_test_true(game.can_player_issue_commands(), "Immediate completion releases its session")

func test_selection_prompt_displays_configured_count_bounds() -> bool:
	var pool: Array[CardData] = []
	for index: int in range(4):
		pool.append(createCardFromName("Goblin", GameZone.e.LOCATION_1_PLAYER_CAMP))
	var effect: Effect = EffectFactory.create_effect(EffectType.Type.ADD_TYPE)
	var cases: Array[Dictionary] = [
		{"parameters": {"Choice": "Player", "NumCard": 2}, "count": "2"},
		{"parameters": {"Choice": "Player", "NumCard": 3, "ChoiceMin": 1, "ChoiceMode": "UpTo"},
			"count": "1 to 3"},
		{"parameters": {"Choice": "Player", "NumCard": 5, "ChoiceMode": "UpTo"},
			"count": "up to 5"},
		{"parameters": {"Choice": "Player", "NumCard": 3, "ChoiceMode": "AtLeast"},
			"count": "3+"},
	]
	for spec: Dictionary in cases:
		var request: SelectionRequest = effect.make_selection_request(pool, spec["parameters"])
		var results: Array = []
		_run_managed_selection(results, request)
		if not await waitForSelectionStart(30):
			return assert_test_true(false, "Count-bounded selection must open")
		var expected: String = "Choose %s Card (0/%s)" % [spec["count"], spec["count"]]
		if not assert_test_equal(game.game_view.main_action_button.text, expected,
				"Selection prompt must show the configured count rather than the available pool size"):
			game.cancelSelection()
			return false
		game.selection_manager.handle_card_click(game.game_view.get_card_view(pool[0]))
		expected = "Choose %s Card (1/%s)" % [spec["count"], spec["count"]]
		if not assert_test_equal(game.game_view.main_action_button.text, expected,
				"Selection progress must retain the configured count"):
			game.cancelSelection()
			return false
		game.cancelSelection()
		for _frame: int in range(30):
			if not results.is_empty():
				break
			await test_runner.get_tree().process_frame
		if not assert_test_equal(results, [null], "Cancelling each selection must release its session"):
			return false
	var requirement := TargetRequirement.new("target", "Creature",
		{"NumCard": 1, "ChoiceMode": "AtLeast", "ChoiceMax": 5})
	var target_request: SelectionRequest = requirement.make_request(pool[0], game.runtime)
	var target_selection := PlayerSelection.new(target_request, target_request.pool, "target")
	return assert_test_equal(target_selection.get_requirement_description(), "Target 1 to 5 Creature",
		"Target selections must preserve an explicit maximum even when the pool is smaller")

func test_selection_validator_disables_invalid_composite_choice_until_explicit_decision() -> bool:
	var first: CardData = createCardFromName("Goblin", GameZone.e.LOCATION_1_PLAYER_CAMP)
	var second: CardData = createCardFromName("Goblin", GameZone.e.LOCATION_1_PLAYER_CAMP)
	var third: CardData = createCardFromName("Goblin", GameZone.e.LOCATION_2_PLAYER_CAMP)
	var validator: Callable = func(cards: Array) -> bool:
		return not (first in cards and second in cards)
	var request: SelectionRequest = SelectionRequest.new().with_pool([first, second, third]) \
		.with_count(2).with_selection_validator(validator).with_context("composite_sacrifice")
	var results: Array = []
	_run_managed_selection(results, request)
	if not await waitForSelectionStart(30):
		return assert_test_true(false, "Composite sacrifice choice must start interactively")
	if not assert_test_true(game.game_view.main_action_button.disabled
			and game.game_view.secondary_action_button.visible
			and game.game_view.secondary_action_button.text == "Cancel",
			"Validate begins disabled while preserving the Cancel action"):
		game.cancelSelection()
		return false
	game.selection_manager.handle_card_click(game.game_view.get_card_view(first))
	game.selection_manager.handle_card_click(game.game_view.get_card_view(second))
	if not assert_test_true(game.selection_manager.current_selection.selected_cards.size() == 2
			and not request.accepts(game.selection_manager.current_selection.selected_cards)
			and game.game_view.main_action_button.disabled
			and results.is_empty(),
			"A full but compositionally invalid sacrifice set must remain open and non-validatable"):
		game.cancelSelection()
		return false
	game.selection_manager.handle_card_click(game.game_view.get_card_view(second))
	game.selection_manager.handle_card_click(game.game_view.get_card_view(third))
	if not assert_test_true(request.accepts(game.selection_manager.current_selection.selected_cards)
			and not game.game_view.main_action_button.disabled
			and results.is_empty(),
			"A valid complete set must enable Validate without resolving automatically"):
		game.cancelSelection()
		return false
	game.game_view.secondary_action_button.pressed.emit()
	for _frame: int in range(30):
		if not game.selection_manager.is_selecting():
			break
		await test_runner.get_tree().process_frame
	return assert_test_true(results.size() == 1 and results[0] == null
			and not game.selection_manager.is_selecting()
			and game.can_player_issue_commands(),
			"Cancel remains available after the selection becomes valid and releases input")

func test_managed_selection_can_cancel_when_it_starts() -> bool:
	var source: CardData = createCardFromName("Goblin", GameZone.e.HAND_PLAYER)
	var pool: Array[CardData] = [source]
	var request: SelectionRequest = SelectionRequest.new().with_pool(pool).optional()
	game.selection_manager.selection_started.connect(game.cancelSelection, CONNECT_ONE_SHOT)
	var result: Variant = await game.start_card_selection(request)
	if not assert_test_null(result, "Immediate cancellation returns rejection"):
		return false
	if not assert_test_false(game.game_view.secondary_action_button.visible, "Cancelled setup must not reopen selection buttons"):
		return false
	return assert_test_true(game.can_player_issue_commands(), "Cancellation during setup must release input")

func test_managed_ability_selection_success_releases_parent() -> bool:
	var source: CardData = createCardFromName("Inevitable Doom", GameZone.e.LOCATION_1_PLAYER_CAMP)
	var victim: CardData = createCardFromName("Goblin", GameZone.e.LOCATION_1_PLAYER_CAMP)
	createCardFromName("Goblin", GameZone.e.LOCATION_1_PLAYER_CAMP)
	var results: Array[bool] = []
	_run_managed_ability(source, results)
	if not await waitForSelectionStart(30):
		return false
	game.selection_manager.handle_card_click(game.game_view.get_card_view(victim))
	if not assert_test_true(not game.game_view.main_action_button.disabled and results.is_empty(),
			"A valid sacrifice must wait for explicit confirmation"):
		game.cancelSelection()
		return false
	game.game_view.main_action_button.pressed.emit()
	var deadline: int = Time.get_ticks_msec() + 2000
	while results.is_empty() and Time.get_ticks_msec() < deadline:
		await test_runner.get_tree().process_frame
	if not assert_test_equal(results, [true], "Ability should resolve after its nested selection"):
		return false
	if not assert_test_equal(victim.current_zone, GameZone.e.GRAVEYARD_PLAYER, "Successful activation pays its selected sacrifice"):
		return false
	return assert_test_true(game.can_player_issue_commands(), "Completed activation releases both sessions")

func test_managed_ability_selection_cancellation_cleans_parent() -> bool:
	var source: CardData = createCardFromName("Inevitable Doom", GameZone.e.LOCATION_1_PLAYER_CAMP)
	createCardFromName("Goblin", GameZone.e.LOCATION_1_PLAYER_CAMP)
	createCardFromName("Goblin", GameZone.e.LOCATION_1_PLAYER_CAMP)
	var results: Array[bool] = []
	_run_managed_ability(source, results)
	if not await waitForSelectionStart(30):
		return false
	var session: InteractionCoordinator.Session = game.interactions.current()
	if not assert_test_equal(session.kind, InteractionCoordinator.Kind.SELECTION, "Ability must own a nested selection session"):
		return false
	if not assert_test_equal(session.parent.kind, InteractionCoordinator.Kind.ABILITY, "Selection must retain its ability owner"):
		return false
	game.cancelSelection()
	if not assert_test_equal(results, [false], "Cancelled ability reports failure"):
		return false
	if not assert_test_true(game.can_player_issue_commands(), "Cancelling ability selection must release both sessions"):
		return false
	return assert_test_false(source.activated_abilities[0].exhausted, "Cancelled ability must not exhaust")

func _run_managed_ability(source: CardData, results: Array[bool]) -> void:
	results.append(await AbilityManagerAL.activateAbility(source, source.activated_abilities[0], game))

func test_merchant_draft_releases_ui_before_recycle_cancel() -> bool:
	for index: int in range(3):
		createCardFromName("Goblin", GameZone.e.GRAVEYARD_PLAYER)
	var merchant: CardData = createCardFromName("Punglynd Merchant", GameZone.e.HAND_PLAYER)
	setPlayerGold(99)
	var picker: CardChoicePicker = game.game_view.card_choice_picker
	var draft_sessions: Array[InteractionCoordinator.Session] = []
	var handoff: Array[bool] = []
	picker.visibility_changed.connect(func() -> void:
		if picker.visible:
			draft_sessions.append(game.interactions.current())
			picker.call_deferred("_on_card_clicked", picker.h_box_container.get_child(0)))
	game.selection_manager.selection_started.connect(func() -> void:
		if game.selection_manager.current_selection.request.context.begins_with("replace_for_"):
			game.game_view.main_action_button.call_deferred("emit_signal", "pressed")
		else:
			handoff.append(not picker.visible)
			handoff.append(not draft_sessions.is_empty() and not draft_sessions[0].is_open)
			handoff.append(game.game_view.secondary_action_button.visible)
			handoff.append(game.game_view.main_action_button.text == "Recycle 3")
			if not draft_sessions.is_empty():
				game.game_view.release_session_action_buttons(draft_sessions[0])
			game.game_view.secondary_action_button.call_deferred("emit_signal", "pressed"))
	var played: bool = await game.tryPlayCard(merchant, GameZone.e.LOCATION_2_PLAYER_CAMP)
	if not assert_test_true(played, "Cancelling optional Recycle must not cancel Merchant's completed play"):
		return false
	if not assert_test_equal(handoff, [true, true, true, true], "Recycle must acquire controls only after Draft hides and releases its session"):
		return false
	if not assert_test_not_null(game.last_drafted_card, "The chosen draft must be retained after declining Recycle"):
		return false
	if not assert_test_equal(merchant.current_zone, GameZone.e.BATTLEFIELD_PLAYER_2, "Merchant must stay at the played location"):
		return false
	if not assert_test_false(game.interactions.is_busy(), "Actual Cancel button must release all interactions"):
		return false
	if not assert_test_false(game.game_view.secondary_action_button.visible, "No stale Cancel button may remain after completion"):
		return false
	return assert_test_equal(game.game_view._btn_stack.size(), 1, "Only default button ownership may remain")

func _run_draft_for_ui_shutdown(parameters: Dictionary, results: Array[OperationResult]) -> void:
	results.append(await EffectFactory.execute_effect(EffectType.Type.DRAFT, parameters, null, game))

func test_draft_shutdown_hides_ui_before_completion_without_fallback() -> bool:
	var picker: CardChoicePicker = game.game_view.card_choice_picker
	var before: int = game.game_data.player_gold.value
	var results: Array[OperationResult] = []
	_run_draft_for_ui_shutdown({
		"Archetype": "Punglynd", "Mandatory": true,
		"alternativeResolve_effect_type": "AddGold",
		"alternativeResolve_parameters": {"Amount": 7}
	}, results)
	if not assert_test_true(picker.visible, "Mandatory Draft must open its picker"):
		return false
	if not assert_test_false(game.game_view.main_action_button.visible or game.game_view.secondary_action_button.visible, "Mandatory picker must exclusively own and hide shared action buttons"):
		return false
	game.interactions.shutdown()
	picker.skip()
	if not assert_test_equal(results.size(), 1, "Shutdown and duplicate dismissal must complete the effect only once"):
		return false
	if not assert_test_equal(results[0].status, OperationResult.Status.CANCELLED, "Shutdown must remain distinct from declining"):
		return false
	if not assert_test_false(picker.visible or game.interactions.is_busy(), "Shutdown result must only be published after UI is hidden and ownership released"):
		return false
	if not assert_test_equal(game.game_view._btn_stack.size(), 1, "Shutdown must release its exact button token"):
		return false
	return assert_test_equal(game.game_data.player_gold.value, before, "Shutdown must not execute a decline fallback")

func test_choice_hides_before_publishing_and_ignores_duplicate_clicks() -> bool:
	var picker: CardChoicePicker = game.game_view.card_choice_picker
	var source: CardData = createCardFromName("Goblin", GameZone.e.HAND_PLAYER)
	var hidden_at_choice: Array[bool] = []
	picker.choice_made.connect(func(_index: int) -> void: hidden_at_choice.append(not picker.visible))
	picker.visibility_changed.connect(func() -> void:
		if picker.visible:
			picker.call_deferred("_on_card_clicked", picker.h_box_container.get_child(0)))
	var index: Variant = await game.choose_card([source], true, source)
	picker.skip()
	picker._on_card_clicked(picker.h_box_container.get_child(0))
	if not assert_test_equal(index, 0, "Chosen card must propagate after UI closure"):
		return false
	if not assert_test_equal(hidden_at_choice, [true], "Choice must emit only once, after hiding"):
		return false
	return assert_test_equal(game.game_view._btn_stack.size(), 1, "Choice completion must release its controls before resuming the caller")

func test_shutdown_while_draft_is_closing_does_not_start_next_prompt() -> bool:
	var picker: CardChoicePicker = game.game_view.card_choice_picker
	var results: Array[OperationResult] = []
	var selections: Array[bool] = []
	game.selection_manager.selection_started.connect(func() -> void: selections.append(true))
	var closing: Callable = func() -> void:
		if not picker.visible:
			game.interactions.shutdown()
	picker.visibility_changed.connect(closing)
	_run_draft_for_ui_shutdown({
		"Archetype": "Punglynd", "Mandatory": false,
		"subAbility_effect_type": "Recycle",
		"subAbility_parameters": {"Num": 3, "Mandatory": false}
	}, results)
	picker._on_card_clicked(picker.h_box_container.get_child(0))
	if not assert_test_equal(results.size(), 1, "Shutdown during hide must settle the awaiting effect once"):
		return false
	if not assert_test_equal(results[0].status, OperationResult.Status.CANCELLED, "A stored choice must not become success after shutdown while closing"):
		return false
	if not assert_test_true(selections.is_empty(), "Shutdown while closing must prevent subsequent prompts"):
		return false
	if not assert_test_false(picker.visible or game.interactions.is_busy(), "Closing shutdown must release all presentation ownership"):
		return false
	return assert_test_equal(game.game_view._btn_stack.size(), 1, "Closing cleanup must leave only defaults")

func test_enter_play_recycle_prompt_keeps_merchant_in_its_battlefield_slot() -> bool:
	for index: int in range(3):
		createCardFromName("Goblin", GameZone.e.GRAVEYARD_PLAYER)
	var source: CardData = createCardFromName("Punglynd Merchant", GameZone.e.LOCATION_2_PLAYER_CAMP)
	var card: Card = game.game_view.get_card_view(source)
	await game.get_tree().create_timer(0.1).timeout
	var parent: Node = card.get_parent()
	var position_before: Vector3 = card.position
	var visual_before: Vector3 = card.card_representation.global_position
	var observations: Array[bool] = []
	game.selection_manager.selection_started.connect(func() -> void:
		observations.append(game.selection_manager.current_selection.request.source_card == source)
		observations.append(game.selection_manager.current_selection.request.casting_card == null)
		observations.append(card.position.is_equal_approx(position_before))
		observations.append(card.card_representation.global_position.is_equal_approx(visual_before))
		game.selection_manager.call_deferred("cancel_selection"), CONNECT_ONE_SHOT)
	await game.interactions.run(InteractionCoordinator.Kind.CAST,
		func(_session: InteractionCoordinator.Session) -> bool:
			var result: OperationResult = await EffectFactory.execute_effect(
				EffectType.Type.RECYCLE, {"Num": 3, "Mandatory": false}, source, game)
			return result.success,
		source)
	if not assert_test_equal(observations, [true, true, true, true], "Enter-play confirmation must retain source identity without moving it into a casting display"):
		return false
	if not assert_test_equal(card.get_parent(), parent, "Prompt must not reparent the Merchant"):
		return false
	if not assert_test_equal(source.current_zone, GameZone.e.BATTLEFIELD_PLAYER_2, "Prompt must not change its battlefield location"):
		return false
	return assert_test_true(card.position.is_equal_approx(position_before) and card.card_representation.global_position.is_equal_approx(visual_before), "Merchant must stay in its original slot after declining Recycle")

func _start_optional_recycle_for_cancellation_test(parameters: Dictionary, results: Array[bool]) -> CardData:
	var source: CardData = createCardFromName("Goblin", GameZone.e.LOCATION_1_PLAYER_CAMP)
	source.activated_abilities.clear()
	var ability := ActivatedAbility.new(source, EffectType.Type.RECYCLE)
	ability.effect_parameters = parameters
	source.activated_abilities.append(ability)
	createCardFromName("Goblin", GameZone.e.GRAVEYARD_PLAYER)
	_run_managed_ability(source, results)
	return source

func test_shutdown_during_ability_selection_does_not_run_failure_fallback() -> bool:
	var before: float = game.game_data.player_gold.getValue()
	var results: Array[bool] = []
	var source: CardData = _start_optional_recycle_for_cancellation_test({
		"Num": 1, "Mandatory": false,
		"alternativeResolve_effect_type": "AddGold",
		"alternativeResolve_parameters": {"Amount": 7}
	}, results)
	if not await waitForSelectionStart(30):
		return false
	game.interactions.shutdown()
	await test_runner.get_tree().process_frame
	if not assert_test_equal(results, [false], "Shutdown must cancel the activation"):
		return false
	if not assert_test_equal(game.game_data.player_gold.getValue(), before, "Shutdown must not treat cancellation as declining and award fallback gold"):
		return false
	if not assert_test_false(source.activated_abilities[0].exhausted, "Shutdown must not finish the activation"):
		return false
	if not assert_test_false(game.interactions.is_busy(), "Shutdown releases all sessions"):
		return false
	if not assert_test_equal(game.effect_resolution_depth, 0, "Cancelled resolution must unwind its depth"):
		return false
	return assert_test_false(game.can_player_issue_commands(), "A stopped game must not accept commands")

func test_player_decline_still_runs_ability_failure_fallback() -> bool:
	var before: float = game.game_data.player_gold.getValue()
	var results: Array[bool] = []
	_start_optional_recycle_for_cancellation_test({
		"Num": 1, "Mandatory": false,
		"alternativeResolve_effect_type": "AddGold",
		"alternativeResolve_parameters": {"Amount": 7}
	}, results)
	if not await waitForSelectionStart(30):
		return false
	game.cancelSelection()
	await test_runner.get_tree().process_frame
	if not assert_test_equal(results, [true], "Declining an optional instruction is not shutting down its ability"):
		return false
	if not assert_test_equal(game.game_data.player_gold.getValue(), before + 7, "Player decline must retain the intended fallback"):
		return false
	return assert_test_true(game.can_player_issue_commands(), "Normal decline releases input without stopping the game")

func test_shutdown_during_selection_does_not_run_failure_continuation() -> bool:
	var before: float = game.game_data.player_gold.getValue()
	var results: Array[bool] = []
	_start_optional_recycle_for_cancellation_test({
		"Num": 1, "Mandatory": false, "subAbility_mode": "if_failure",
		"subAbility_effect_type": "AddGold", "subAbility_parameters": {"Amount": 5}
	}, results)
	if not await waitForSelectionStart(30):
		return false
	game.interactions.shutdown()
	await test_runner.get_tree().process_frame
	if not assert_test_equal(game.game_data.player_gold.getValue(), before, "Shutdown cannot execute instruction continuations"):
		return false
	if not assert_test_false(game.trigger_queue.has_resolvables(), "Shutdown cannot enqueue instruction continuations"):
		return false
	return assert_test_equal(results, [false], "Cancelled continuation releases the activation waiter")

func test_game_teardown_during_ability_selection_does_not_mutate_gold() -> bool:
	var results: Array[bool] = []
	_start_optional_recycle_for_cancellation_test({
		"Num": 1, "Mandatory": false,
		"alternativeResolve_effect_type": "AddGold",
		"alternativeResolve_parameters": {"Amount": 7}
	}, results)
	if not await waitForSelectionStart(30):
		return false
	var gold_pool: SignalInt = game.game_data.player_gold
	var before: float = gold_pool.getValue()
	await test_runner.cleanup_game()
	if not assert_test_equal(gold_pool.getValue(), before, "Leaving the game cannot execute fallback effects"):
		return false
	return assert_test_equal(results, [false], "Teardown releases the suspended ability caller")

func test_managed_interaction_teardown_releases_waiters() -> bool:
	var source: CardData = createCardFromName("Bolt", GameZone.e.HAND_PLAYER)
	createCardFromName("Goblin", GameZone.e.LOCATION_1_PLAYER_CAMP)
	createCardFromName("Goblin", GameZone.e.LOCATION_2_PLAYER_CAMP)
	setPlayerGold(5)
	var completed: Array = []
	_play_card_for_view_test(source, GameZone.e.LOCATION_1_PLAYER_CAMP, completed)
	if not await waitForSelectionStart(30):
		return false
	var coordinator: InteractionCoordinator = game.interactions
	var cast: InteractionCoordinator.Session = coordinator.current().parent
	var selection: InteractionCoordinator.Session = coordinator.current()
	await test_runner.cleanup_game()
	if not assert_test_false(coordinator.is_busy(), "Game teardown closes parent and child sessions"):
		return false
	if not assert_test_true(cast.cancelled and selection.cancelled, "Teardown cancels both sessions"):
		return false
	return assert_test_equal(completed.size(), 1, "Teardown must release the cast's waiter")

func test_player_command_queue_does_not_outlive_game_teardown() -> bool:
	var source: CardData = createCardFromName("Goblin", GameZone.e.HAND_PLAYER)
	var lock: PlayerControlLock.Lock = game.playerControlLock.addLock()
	var queue_ref: WeakRef = weakref(game.player_commands)
	var command: PlayerCommand = game.submit_player_drop(source, null)
	await test_runner.cleanup_game()
	await test_runner.get_tree().process_frame
	if not assert_test_equal(command.status, PlayerCommand.Status.CANCELLED, "Game teardown must cancel the extracted owner's queued work"):
		return false
	if not assert_test_false(source.command_state_changed.has_connections(), "Teardown must disconnect command invalidation listeners"):
		return false
	if not assert_test_null(queue_ref.get_ref(), "Queue must not retain itself or the destroyed game through readiness subscriptions"):
		return false
	return assert_test_not_null(lock, "Keeping a lock token must not keep the queue alive")

func test_player_drop_waits_for_unrelated_animation_and_preserves_pending_preview() -> bool:
	var first: CardData = createCardFromName("Goblin", GameZone.e.LOCATION_1_PLAYER_CAMP)
	var second: CardData = createCardFromName("Goblin", GameZone.e.HAND_PLAYER)
	var moving: Card = game.game_view.get_card_view(first)
	var card: Card = game.game_view.get_card_view(second)
	await game.get_tree().create_timer(0.1).timeout
	var active: CardAnimator.Playback = moving.getAnimator().move_to_position(moving.position, 10.0)
	active.tween.pause()
	if not assert_test_true(game.game_view.can_start_player_card_movement(card), "Unrelated gameplay animation cannot block dragging an idle hand card"):
		return false
	game.game_view.set_player_card_hover(card, true)
	await card.getAnimator().current_animation.wait()
	if not assert_test_true(game.game_view.try_start_player_card_drag(card), "Hover and drag must remain available during other gameplay"):
		return false
	card.card_representation.global_position = Vector3(1, 1, 0)
	game.game_view.finish_player_card_drag(card, false)
	var preview: Vector3 = card.card_representation.global_position
	var command: PlayerCommand = game.submit_player_drop(second, game.game_view.combat_zones[1])
	game.game_view.set_player_card_hover(card, false)
	await game.get_tree().process_frame
	if not assert_test_equal(command.status, PlayerCommand.Status.QUEUED, "Drop must wait for the active gameplay animation"):
		return false
	if not assert_test_equal(card.card_representation.global_position, preview, "Pending preview must stay at the dropped position"):
		return false
	if not assert_test_false(game.game_view.can_start_player_card_movement(card), "A pending card cannot be dragged again"):
		return false
	moving.getAnimator().cancel_animation()
	for attempt: int in range(100):
		if command.status not in [PlayerCommand.Status.QUEUED, PlayerCommand.Status.EXECUTING]:
			break
		await game.get_tree().create_timer(0.02).timeout
	if not assert_test_equal(command.status, PlayerCommand.Status.COMPLETED, "Settling gameplay must wake the queue and execute exactly once"):
		return false
	return assert_test_equal(game.game_data.get_card_zone(second), GameZone.e.BATTLEFIELD_PLAYER_2, "Queued drop must reach its destination")

func test_ability_click_waits_for_other_gameplay_animation() -> bool:
	var source: CardData = createCardFromName("Goblin", GameZone.e.LOCATION_1_PLAYER_CAMP)
	var moving: CardData = createCardFromName("Goblin", GameZone.e.LOCATION_2_PLAYER_CAMP)
	var ability := ActivatedAbility.new(source, EffectType.Type.ADD_GOLD)
	ability.effect_parameters = {"Amount": 7}
	source.activated_abilities.append(ability)
	await game.get_tree().create_timer(0.1).timeout
	var animator: CardAnimator = game.game_view.get_card_view(moving).getAnimator()
	var blocking: CardAnimator.Playback = animator.move_to_position(game.game_view.get_card_view(moving).position, 10.0)
	blocking.tween.pause()
	var before: int = game.game_data.player_gold.value
	game._on_left_click(game.game_view.get_card_view(source))
	await game.get_tree().process_frame
	if not assert_test_equal(game.game_data.player_gold.value, before, "Ability click must not execute while another card's gameplay blocks the queue"):
		return false
	if not assert_test_equal(game.pending_player_commands.size(), 1, "Ability click must submit exactly one queued command"):
		return false
	var command: PlayerCommand = game.pending_player_commands[0]
	animator.cancel_animation()
	for attempt: int in range(100):
		if command.status not in [PlayerCommand.Status.QUEUED, PlayerCommand.Status.EXECUTING]:
			break
		await game.get_tree().create_timer(0.02).timeout
	if not assert_test_equal(command.status, PlayerCommand.Status.COMPLETED, "Settled gameplay must release the queued activation"):
		return false
	return assert_test_equal(game.game_data.player_gold.value, before + 7, "Queued ability must resolve once")

func test_shutdown_during_strike_prompt_releases_combat_collection() -> bool:
	var player: CardData = createCardFromName("Goblin", GameZone.e.COMBAT_PLAYER_1)
	var opponent: CardData = createCardFromName("Goblin", GameZone.e.COMBAT_OPPONENT_1, false)
	var ability := TriggeredAbility.new(player, TriggeredAbility.GameEventType.STRIKE, EffectType.Type.DRAFT)
	ability.effect_parameters = {"Archetype": "Punglynd", "Mandatory": false}
	player.triggered_abilities.append(ability)
	ability.register_to_game(game)
	var completed: Array[bool] = []
	_resolve_buffered_combat(completed)
	for attempt: int in range(300):
		if game.game_view.card_choice_picker.visible or not completed.is_empty():
			break
		await game.get_tree().create_timer(0.01).timeout
	if not assert_test_true(game.game_view.card_choice_picker.visible and completed.is_empty()
			and game.interactions.is_busy() and game.playerControlLock.isLocked(),
			"Combat must suspend in the strike trigger's checkpoint prompt"):
		return false
	if not assert_test_true(not game.game_view._collecting_combat and not game.game_view._playing_combat
			and game.game_view._combat_hits.is_empty() and game.game_view._combat_presentations.is_empty(),
			"Combat animation and its buffers must finish before the strike prompt"):
		return false
	if not assert_test_equal([player.damage, opponent.damage, player.current_zone, opponent.current_zone,
			game.state_based_defer_depth],
			[1, 1, GameZone.e.GRAVEYARD_PLAYER, GameZone.e.GRAVEYARD_OPPONENT, 0],
			"Combat damage and deaths must settle before the strike prompt"):
		return false
	game.interactions.shutdown()
	for attempt: int in range(120):
		if not completed.is_empty():
			break
		await game.get_tree().process_frame
	if not assert_test_equal(completed, [true], "Cancelled prompt must let combat unwind"):
		return false
	if not assert_test_false(game.game_view._collecting_combat or game.game_view._playing_combat or
			game.game_view.has_blocking_presentation(), "Cancelled combat must release collection and playback ownership"):
		return false
	if not assert_test_true(game.game_view._combat_hits.is_empty() and game.game_view._combat_presentations.is_empty(),
			"Cancelled combat must discard buffered hits and event records"):
		return false
	if not assert_test_equal([player.damage, opponent.damage, game.state_based_defer_depth], [1, 1, 0],
			"Cancellation must preserve already-applied damage and release deferred state checks"):
		return false
	return assert_test_false(game.playerControlLock.isLocked(), "Cancelled combat must release its control lock")

func test_shutdown_during_combat_animation_unwinds_without_finishing_turn() -> bool:
	var player: CardData = createCardFromName("Goblin", GameZone.e.COMBAT_PLAYER_1)
	var opponent: CardData = createCardFromName("Goblin", GameZone.e.COMBAT_OPPONENT_1, false)
	await game.declare_attackers_for_zone(GameZone.e.COMBAT_PLAYER_1)
	await game.get_tree().create_timer(0.1).timeout
	var animators: Array[CardAnimator] = [
		game.game_view.get_card_view(player).getAnimator(), game.game_view.get_card_view(opponent).getAnimator()
	]
	var paused: Array[CardAnimator.Playback] = []
	for animator: CardAnimator in animators:
		animator.gameplay_started.connect(func(playback: CardAnimator.Playback) -> void:
			playback.tween.pause()
			paused.append(playback), CONNECT_ONE_SHOT)
	var before: int = game.game_data.current_turn.value
	var command: PlayerCommand = game.submit_player_combat(GameZone.e.COMBAT_PLAYER_1)
	for attempt: int in range(100):
		if paused.size() == 2:
			break
		await game.get_tree().process_frame
	if not assert_test_equal(paused.size(), 2, "Combat must actually be suspended in its paired strike animation"):
		return false
	if not assert_test_equal(command.status, PlayerCommand.Status.EXECUTING, "Manual combat resolution must be running, not merely queued"):
		return false
	game.interactions.shutdown()
	for animator: CardAnimator in animators:
		animator.cancel_animation()
	await game.get_tree().process_frame
	await game.get_tree().process_frame
	if not assert_test_equal(command.status, PlayerCommand.Status.CANCELLED, "Shutdown must cancel the executing command"):
		return false
	if not assert_test_equal(game.game_data.current_turn.value, before, "Resumed animation must not advance the turn"):
		return false
	if not assert_test_equal(player.current_zone, GameZone.e.BATTLEFIELD_PLAYER_1, "Cancelled combat must not run deferred deaths or return fighters to camp"):
		return false
	if not assert_test_false(game.game_data.combatLocationDatas[0].isCombatResolved.value, "Cancelled presentation must not mark combat resolved"):
		return false
	if not assert_test_equal(game.state_based_defer_depth, 0, "Cancellation must unwind deferred state checks"):
		return false
	if not assert_test_false(game.game_view.has_blocking_presentation(), "Cancelled combat must release presentation ownership"):
		return false
	return assert_test_false(game.playerControlLock.isLocked(), "Cancelled presentation must release combat and turn locks")

func test_combat_controller_releases_suspended_combat_on_game_teardown() -> bool:
	var source: CardData = createCardFromName("Goblin", GameZone.e.COMBAT_PLAYER_1)
	var ability := TriggeredAbility.new(source, TriggeredAbility.GameEventType.ATTACK_DECLARED, EffectType.Type.DRAFT)
	ability.effect_parameters = {"Archetype": "Punglynd", "Mandatory": false}
	source.triggered_abilities.append(ability)
	ability.register_to_game(game)
	var controller_ref: WeakRef = weakref(game.combat)
	var game_ref: WeakRef = weakref(game)
	var lock: PlayerControlLock = game.playerControlLock
	var interactions: InteractionCoordinator = game.interactions
	var completed: Array[bool] = []
	_resolve_buffered_combat(completed)
	if not assert_test_true(game.game_view.card_choice_picker.visible, "Combat must suspend in its attack-declared trigger's prompt"):
		return false
	if not assert_test_true(lock.isLocked(), "The combat resolver must retain input ownership while a trigger awaits UI"):
		return false
	await test_runner.cleanup_game()
	await test_runner.get_tree().process_frame
	if not assert_test_equal(completed, [true], "Teardown must release the combat caller exactly once"):
		return false
	if not assert_test_false(lock.isLocked() or interactions.is_busy(), "Teardown must release combat input and nested prompt ownership"):
		return false
	if not assert_test_null(game_ref.get_ref(), "Suspended combat must not retain Game after teardown"):
		return false
	return assert_test_null(controller_ref.get_ref(), "Combat owner and its internal resolver must be released with their game")

func test_movement_coordinator_releases_enter_play_prompt_on_game_teardown() -> bool:
	var source: CardData = createCardFromName("Goblin", GameZone.e.HAND_PLAYER)
	var ability := TriggeredAbility.new(source, TriggeredAbility.GameEventType.CARD_ENTERED_PLAY, EffectType.Type.DRAFT)
	ability.effect_parameters = {"Archetype": "Punglynd", "Mandatory": false}
	source.triggered_abilities.append(ability)
	ability.register_to_game(game)
	var coordinator_ref: WeakRef = weakref(game.movement)
	var game_ref: WeakRef = weakref(game)
	var interactions: InteractionCoordinator = game.interactions
	var completed: Array[bool] = []
	_capture_movement_result(source, completed)
	for attempt: int in range(100):
		if game.game_view.card_choice_picker.visible:
			break
		await game.get_tree().create_timer(0.01).timeout
	if not assert_test_true(game.game_view.card_choice_picker.visible, "Movement must suspend in its enter-play trigger's real choice prompt"):
		return false
	if not assert_test_equal(source.current_zone, GameZone.e.BATTLEFIELD_PLAYER_2, "Model movement must precede its entry trigger"):
		return false
	if not assert_test_true(game.game_view.get_card_view(source).get_parent() == game.game_view.combat_zones[1].ally_camp.card_views
			and GridContainer3D.grid_for_card(game.game_view.get_card_view(source)) == game.game_view.combat_zones[1].ally_camp,
			"Entry trigger must wait for the view to reach the new camp"):
		return false
	await test_runner.cleanup_game()
	await test_runner.get_tree().process_frame
	if not assert_test_equal(completed, [true], "Teardown must release movement once while preserving its already-applied zone change"):
		return false
	if not assert_test_false(interactions.is_busy(), "Movement-owned trigger prompt must close during teardown"):
		return false
	if not assert_test_null(game_ref.get_ref(), "Suspended movement must not retain Game after teardown"):
		return false
	return assert_test_null(coordinator_ref.get_ref(), "Movement callbacks must release their coordinator")

func _capture_movement_result(card: CardData, results: Array[bool]) -> void:
	results.append(await game.execute_move_card(card, GameZone.e.LOCATION_2_PLAYER_CAMP))

func test_rejected_pending_preview_does_not_cancel_new_gameplay() -> bool:
	var data: CardData = createCardFromName("Goblin", GameZone.e.HAND_PLAYER)
	var card: Card = game.game_view.get_card_view(data)
	await game.get_tree().create_timer(0.1).timeout
	var lock: PlayerControlLock.Lock = game.playerControlLock.addLock()
	var command: PlayerCommand = game.submit_player_drop(data, null)
	var replacement: CardAnimator.Playback = card.getAnimator().move_to_position(Vector3(2, 1, 0), 0.1)
	data.playerControlled = false
	if not assert_test_equal(command.status, PlayerCommand.Status.REJECTED, "Losing control must invalidate the pending preview"):
		return false
	if not assert_test_equal(card.getAnimator().current_animation, replacement, "Old preview cleanup must not replace a newer gameplay animation"):
		return false
	await replacement.wait()
	game.playerControlLock.removeLock(lock)
	return assert_test_equal(replacement.status, CardAnimator.Playback.Status.COMPLETED, "New gameplay must complete normally")

func test_selection_interrupts_drag_and_blocks_new_queued_drops() -> bool:
	var data: CardData = createCardFromName("Goblin", GameZone.e.HAND_PLAYER)
	var alternative: CardData = createCardFromName("Goblin", GameZone.e.HAND_PLAYER)
	var card: Card = game.game_view.get_card_view(data)
	await _wait_for_hand_groups()
	var layout: CardAnimator.Playback = card.getAnimator().current_animation
	if layout and layout.status == CardAnimator.Playback.Status.RUNNING:
		await layout.wait()
	if not assert_test_true(game.game_view.try_start_player_card_drag(card), "Idle hand card must be draggable"):
		return false
	game.player_control.dragged_card = card
	var observations: Array[bool] = []
	game.selection_manager.selection_started.connect(func() -> void:
		observations.append(not card.getAnimator().is_being_dragged())
		observations.append(not game.game_view.can_start_player_card_movement(card))
		game.cancelSelection(), CONNECT_ONE_SHOT)
	var request: SelectionRequest = SelectionRequest.new().with_pool([data, alternative]).with_count(1).with_description("card").with_context("drag_priority")
	await game.start_card_selection(request)
	return assert_test_equal(observations, [true, true], "Mandatory selection input must interrupt and prevent unrelated dragging")

func test_immediately_rejected_drop_restores_layout_without_overriding_owners() -> bool:
	var data: CardData = createCardFromName("Goblin", GameZone.e.LOCATION_1_PLAYER_CAMP)
	var card: Card = game.game_view.get_card_view(data)
	await game.get_tree().create_timer(0.1).timeout
	if not assert_test_true(game.game_view.try_start_player_card_drag(card), "Idle card must start dragging"):
		return false
	card.card_representation.global_position += Vector3(1, 1, 0)
	game.game_view.finish_player_card_drag(card, false)
	var rejected: PlayerCommand = game.submit_player_drop(data, game.game_view.extra_deck)
	if not assert_test_equal(rejected.status, PlayerCommand.Status.REJECTED, "Camp-to-extra-deck drop must fail admission"):
		return false
	var restoring: CardAnimator.Playback = card.getAnimator().current_animation
	if not assert_test_not_null(restoring, "Rejected drop must start a smooth return"):
		return false
	await restoring.wait()
	if not assert_test_true(card.card_representation.position.is_zero_approx(), "Rejected drop must return to its layout slot"):
		return false
	var lock: PlayerControlLock.Lock = game.playerControlLock.addLock()
	var pending: PlayerCommand = game.submit_player_drop(data, game.game_view.combat_zones[0])
	card.card_representation.position = Vector3(1, 1, 0)
	var preview: Vector3 = card.card_representation.position
	game.submit_player_drop(data, game.game_view.extra_deck)
	if not assert_test_equal(card.card_representation.position, preview, "Rejected duplicate must not restore a preview owned by another queued action"):
		return false
	data.playerControlled = false
	data.playerControlled = true
	var newer: CardAnimator.Playback = card.getAnimator().move_to_position(card.position, 0.1)
	game.submit_player_drop(data, game.game_view.extra_deck)
	if not assert_test_equal(card.getAnimator().current_animation, newer, "Admission rejection must not interrupt newer gameplay"):
		return false
	await newer.wait()
	game.playerControlLock.removeLock(lock)
	return assert_test_equal(pending.status, PlayerCommand.Status.REJECTED, "Invalidating the original preview must still settle its command")

func test_queued_hand_actions_survive_switching_displayed_hand() -> bool:
	var played: CardData = createCardFromName("Goblin", GameZone.e.HAND_PLAYER)
	var channelled: CardData = createCardFromName("Goblin", GameZone.e.HAND_PLAYER)
	var hidden: CardData = createCardFromName("Goblin", GameZone.e.HAND_PLAYER)
	var extra: CardData = createCardFromName("Goblin", GameZone.e.EXTRA_DECK_PLAYER)
	setPlayerGold(99)
	await game.get_tree().create_timer(0.1).timeout
	var lock: PlayerControlLock.Lock = game.playerControlLock.addLock()
	var play: PlayerCommand = game.submit_player_drop(played, game.game_view.combat_zones[0])
	var channel: PlayerCommand = game.submit_player_drop(channelled, game.game_view.extra_deck)
	if not assert_test_equal(channel.kind, PlayerCommand.Kind.CHANNEL, "Dropping a hand card on the extra deck must channel it"):
		return false
	game.game_view.extra_deck.outline.show()
	await game._toggleExtraDeckView()
	if not assert_test_equal(game.activeHand, game.game_view.extra_hand, "Test must actually switch away from the player hand"):
		return false
	var hidden_play: PlayerCommand = game.submit_player_drop(hidden, null)
	if not assert_test_equal(hidden_play.status, PlayerCommand.Status.REJECTED, "A hidden hand cannot initiate new actions"):
		return false
	game.playerControlLock.removeLock(lock)
	for attempt: int in range(200):
		if channel.status not in [PlayerCommand.Status.QUEUED, PlayerCommand.Status.EXECUTING]:
			break
		await game.get_tree().create_timer(0.02).timeout
	if not assert_test_equal(play.status, PlayerCommand.Status.COMPLETED, "Accepted play must execute from the now-hidden player hand"):
		return false
	if not assert_test_equal(channel.status, PlayerCommand.Status.COMPLETED, "Accepted channel must execute from the now-hidden player hand"):
		return false
	lock = game.playerControlLock.addLock()
	var extra_play: PlayerCommand = game.submit_player_drop(extra, game.game_view.combat_zones[1])
	await game._toggleExtraDeckView()
	if not assert_test_equal(game.activeHand, game.game_view.player_hand, "Test must hide the extra hand before dispatch"):
		return false
	var hidden_submission: PlayerCommand = game.submit_player_drop(extra, null)
	if not assert_test_equal(hidden_submission.status, PlayerCommand.Status.REJECTED, "Switching views must not permit duplicate submissions"):
		return false
	game.playerControlLock.removeLock(lock)
	for attempt: int in range(200):
		if extra_play.status not in [PlayerCommand.Status.QUEUED, PlayerCommand.Status.EXECUTING]:
			break
		await game.get_tree().create_timer(0.02).timeout
	if not assert_test_equal(extra_play.status, PlayerCommand.Status.COMPLETED, "Accepted extra-deck play must survive hiding its hand"):
		return false
	var destination_cards: Array[CardData] = game.game_data.get_cards_in_zone(GameZone.e.LOCATION_2_PLAYER_CAMP)
	return assert_test_true(game.game_data.extra_deck_slot_for_template(extra) != null and destination_cards.any(
		func(card: CardData) -> bool: return card != extra and card.cardName == extra.cardName),
		"Hidden-hand play must leave its slot and put the copy at the captured destination")

func test_rejected_pending_card_restores_latest_hand_layout() -> bool:
	var data: CardData = createCardFromName("Goblin", GameZone.e.HAND_PLAYER)
	var card: Card = game.game_view.get_card_view(data)
	await game.get_tree().create_timer(0.1).timeout
	var lock: PlayerControlLock.Lock = game.playerControlLock.addLock()
	card.card_representation.global_position = Vector3(1, 1, 0)
	var command: PlayerCommand = game.submit_player_drop(data, null)
	createCardFromName("Goblin", GameZone.e.HAND_PLAYER)
	var expected: Vector3 = game.game_view.player_hand.get_card_positions()[card]
	data.playerControlled = false
	await card.getAnimator().current_animation.wait()
	game.playerControlLock.removeLock(lock)
	if not assert_test_equal(command.status, PlayerCommand.Status.REJECTED, "Control loss must reject pending play"):
		return false
	if not assert_test_true(card.position.is_equal_approx(expected), "Rejected card must use the latest layout, including newly added siblings"):
		return false
	return assert_test_true(card.card_representation.position.is_zero_approx(), "Rejected preview must return fully to its authoritative slot")

func test_combat_completion_presents_player_draw_before_end_event() -> bool:
	createCardFromName("Goblin", GameZone.e.COMBAT_PLAYER_1)
	var drawn: CardData = createCardFromName("Goblin", GameZone.e.DECK_PLAYER)
	var end_observations: Array[bool] = []
	game.end_of_combat.connect(func(_card: CardData, _zone: GameZone.e) -> void:
		var view: Card = game.game_view.get_card_view(drawn)
		end_observations.append(drawn.current_zone == GameZone.e.HAND_PLAYER and is_instance_valid(view) and view.get_parent() == game.game_view.player_hand))
	await game.declare_attackers_for_zone(GameZone.e.COMBAT_PLAYER_1)
	var command: PlayerCommand = game.submit_player_combat(GameZone.e.COMBAT_PLAYER_1)
	if command.status in [PlayerCommand.Status.QUEUED, PlayerCommand.Status.EXECUTING]:
		await command.settled
	if not assert_test_equal(end_observations, [true], "Manual combat must draw and present the player card before end-of-combat triggers"):
		return false
	return assert_test_equal(command.status, PlayerCommand.Status.COMPLETED, "The combat command must finish after its draw presentation")

func test_end_turn_rejection_preserves_formation_drafts() -> bool:
	var first: CardData = _assignment_view_fixture(GameZone.battlefield_zone_for(0, true))
	var later: CardData = _assignment_view_fixture(GameZone.battlefield_zone_for(1, true))
	var opponent: CardData = _assignment_view_fixture(GameZone.battlefield_zone_for(0, false), false)
	var second: CardData = _assignment_view_fixture(GameZone.battlefield_zone_for(0, false), false)
	first.power = 0
	later.power = 0
	opponent.power = 0
	second.power = 0
	await _wait_for_formation_preview()
	if not assert_test_true(game.game_view.reorder_draft_opponent(opponent, second)
			and game.game_view.place_draft_player(first, 0, 2)
			and game.game_view.place_draft_player(later, 1, 0),
			"The fixture must contain an invalid direct attacker and an independently arranged opponent order"):
		return false
	var before: int = game.game_data.current_turn.value
	var before_first: Dictionary = game.game_view.capture_formation(0)
	var before_later: Dictionary = game.game_view.capture_formation(1)
	var attacks: Array[CardData] = []
	game.attack_declared.connect(func(card: CardData) -> void: attacks.append(card))
	var command: PlayerCommand = game.submit_player_end_turn()
	await _wait_for_formation_command(command)
	if not assert_test_equal(command.status, PlayerCommand.Status.REJECTED, "Available fights must reject end turn"):
		return false
	if not assert_test_equal(command.reason, "Resolve all available fights before ending the turn",
			"Rejection must explain how to proceed"):
		return false
	return assert_test_true(game.game_view.capture_formation(0) == before_first
			and game.game_view.capture_formation(1) == before_later
			and attacks.is_empty() and game.game_data.current_turn.value == before,
			"Rejected end turn must preserve both drafts without declaring combat or advancing the turn")

func test_end_turn_requires_explicit_ai_combat() -> bool:
	var camper: CardData = _assignment_view_fixture(GameZone.battlefield_zone_for(0, true))
	var attacker: CardData = _assignment_view_fixture(GameZone.battlefield_zone_for(0, false), false)
	attacker.power = 1
	attacker.toughness = 1
	var attacks: Array[CardData] = []
	game.attack_declared.connect(func(card: CardData) -> void: attacks.append(card))
	var completions: Array[GameZone.e] = []
	game.end_of_combat.connect(func(_card: CardData, zone: GameZone.e) -> void: completions.append(zone))
	var before: int = game.game_data.current_turn.value
	var command: PlayerCommand = game.submit_player_end_turn()
	await _wait_for_formation_command(command)
	if not assert_test_true(command.status == PlayerCommand.Status.REJECTED and attacks.is_empty()
			and completions.is_empty() and game.game_data.current_turn.value == before,
			"End turn must not automatically declare or resolve enemy combat"):
		return false
	for index: int in range(3):
		var zone: GameZone.e = GameZone.battlefield_zone_for(index, true)
		var declaration: PlayerCommand = game.submit_player_combat(zone)
		await _wait_for_formation_command(declaration)
		if not assert_test_equal(declaration.status, PlayerCommand.Status.COMPLETED,
				"Each location must accept an explicit declaration"):
			return false
		if game.game_data.get_combat_location(index).isCombatStarted:
			var resolution: PlayerCommand = game.submit_player_combat(zone)
			await _wait_for_formation_command(resolution)
			if not assert_test_equal(resolution.status, PlayerCommand.Status.COMPLETED,
					"An active fight must accept explicit resolution"):
				return false
	if not assert_test_true(attacker in attacks and camper not in attacks,
			"Explicit combat must deploy the opponent without committing a benched player creature"):
		return false
	if not assert_test_equal(completions.size(), 3, "Every location must finish explicitly before ending the turn"):
		return false
	command = game.submit_player_end_turn()
	await _wait_for_formation_command(command)
	return assert_test_true(command.status == PlayerCommand.Status.COMPLETED
			and game.game_data.current_turn.value == before + 1,
			"End turn must advance after all fights have been resolved")

func test_starting_combat_preserves_selected_view() -> bool:
	var view: GameView = game.game_view
	for index: int in range(3):
		view.set_battlefield_focus(index - 1, 0.0)
		createCardFromName("Goblin", GameZone.combat_zone_for(index, true), true)
		var positions: Array[Vector3] = []
		var widths: Array[float] = []
		for zone: CombatZone in view.combat_zones:
			positions.append(zone.position)
			widths.append((zone.floor_mesh.mesh as QuadMesh).size.x)
		await game.declare_attackers_for_zone(GameZone.combat_zone_for(index, true))
		await game.get_tree().create_timer(0.4).timeout
		if not assert_test_true(game.game_data.get_combat_location(index).isCombatStarted,
				"Combat must still start at the requested location"):
			return false
		for other: int in range(3):
			var zone: CombatZone = view.combat_zones[other]
			if not assert_test_true(zone.position.is_equal_approx(positions[other])
					and is_equal_approx((zone.floor_mesh.mesh as QuadMesh).size.x, widths[other])
					and zone.is_compact == (index == 0),
					"Starting combat must preserve both overview and manually selected focused layouts"):
				return false
	return true

func test_cosmetic_rest_is_idle_interruptible_and_nonblocking() -> bool:
	var data: CardData = createCardFromName("Goblin", GameZone.e.HAND_PLAYER)
	var card: Card = game.game_view.get_card_view(data)
	await _wait_for_formation_preview()
	var animator: CardAnimator = card.getAnimator()
	for attempt: int in range(3):
		var hover: CardAnimator.Playback = animator.lift_and_scale()
		if not assert_test_true(await hover.wait_until_configured(), "Hover must be configured before stepping"):
			return false
		hover.tween.pause()
		hover.tween.custom_step(0.003)
		var rest: CardAnimator.Playback = animator.go_to_rest()
		if not assert_test_true(await rest.wait_until_configured(), "Rest must start after hover finishes"):
			return false
		if not assert_test_equal(hover.status, CardAnimator.Playback.Status.COMPLETED, "Hover must finish before rest starts"):
			return false
		rest.tween.pause()
		if not assert_test_true(animator.current_state == CardAnimator.AnimationState.IDLE and game.game_view.can_start_player_card_movement(card) and not game.game_view.has_blocking_presentation(), "Returning to rest must remain idle, interactive and nonblocking"):
			return false
		var next_hover: CardAnimator.Playback = animator.lift_and_scale()
		if not assert_test_equal(next_hover.status, CardAnimator.Playback.Status.RUNNING, "Hover must immediately interrupt a cosmetic return"):
			return false
		await next_hover.wait()
		if not assert_test_equal(rest.status, CardAnimator.Playback.Status.CANCELLED, "Hover must cancel cosmetic rest rather than finish it"):
			return false
	var rest: CardAnimator.Playback = animator.go_to_rest()
	if not assert_test_true(await rest.wait_until_configured(), "Rest must be configured before dragging"):
		return false
	rest.tween.pause()
	animator.start_drag()
	if not assert_test_true(animator.is_being_dragged() and rest.status == CardAnimator.Playback.Status.CANCELLED, "Dragging must immediately cancel cosmetic rest"):
		return false
	animator.end_drag(false)
	var gameplay: CardAnimator.Playback = animator.move_to_position(card.position, 0.5)
	if not assert_test_true(await gameplay.wait_until_configured(), "Gameplay must be configured after rest cancellation"):
		return false
	gameplay.tween.pause()
	var rejected: CardAnimator.Playback = animator.go_to_rest()
	if not assert_test_true(rejected.status == CardAnimator.Playback.Status.REJECTED and animator.current_animation == gameplay, "Late cosmetic rest must never overwrite active gameplay movement"):
		return false
	gameplay.tween.play()
	await gameplay.wait()
	return true

func test_hand_hover_uses_lower_screen_position() -> bool:
	var cards: Array[CardData] = []
	for index: int in range(9):
		cards.append(createCardFromName("Goblin", GameZone.e.HAND_PLAYER))
	await _wait_for_formation_preview()
	for index: int in [0, 4, 8]:
		var card: Card = game.game_view.get_card_view(cards[index])
		var camera: Camera3D = card.get_viewport().get_camera_3d()
		var hand_top: float = camera.unproject_position(card.to_global(Vector3(0, 0, -CardAnimator.CARD_MESH_SIZE_SMALL.y / 2.0))).y
		await card.getAnimator().lift_and_scale().wait()
		var visible_rect: Rect2 = card.get_viewport().get_visible_rect()
		var bottom: float = -INF
		for x: float in [-CardAnimator.CARD_MESH_SIZE_BIG.x / 2.0 - 0.08, CardAnimator.CARD_MESH_SIZE_BIG.x / 2.0]:
			for z: float in [-CardAnimator.CARD_MESH_SIZE_BIG.y / 2.0 - 0.12, CardAnimator.CARD_MESH_SIZE_BIG.y / 2.0]:
				var corner: Vector2 = camera.unproject_position(card.card_representation.to_global(Vector3(x, 0, z)))
				bottom = maxf(bottom, corner.y)
				if not assert_test_true(corner.x >= visible_rect.position.x and corner.x < visible_rect.end.x and corner.y >= visible_rect.position.y, "Lowered center and edge hovers must preserve horizontal and top-screen bounds"):
					return false
		if not assert_test_true(absf(bottom - (hand_top - 12.0 + 150.0)) < 1.0, "Hover must sit 150 screen pixels below the previous above-hand position"):
			return false
		await card.getAnimator().go_to_rest().wait()
		if not assert_test_true(card.card_representation.position.is_zero_approx(), "Hover exit must still restore the card"):
			return false
	return true

func test_extra_hand_hover_uses_hand_screen_position() -> bool:
	var template: CardData = CardLoaderAL.parse_card_data(
		"Name:Extra hand hover fixture\nTypes:Legendary Creature\nPower:1\nToughness:1")
	var slot: ExtraDeckSlot = game.runtime.create_extra_deck_slot(template)
	var template_data: CardData = slot.template
	await game._toggleExtraDeckView()
	await _wait_for_formation_preview()
	var card: Card = game.game_view.get_card_view(template_data)
	if not assert_test_not_null(card, "The extra-deck slot must have a visible hand card"):
		return false
	if not assert_test_true(card.extra_deck_slot == slot,
			"The displayed template card must be associated with its separate extra-deck slot"):
		return false
	if not assert_test_true(game.game_view.can_start_player_card_movement(card),
			"A ready extra-hand card must be available for hover"):
		return false
	var camera: Camera3D = card.get_viewport().get_camera_3d()
	var hand_top: float = camera.unproject_position(card.to_global(
		Vector3(0, 0, -CardAnimator.CARD_MESH_SIZE_SMALL.y / 2.0))).y
	game.game_view.set_player_card_hover(card, true)
	await card.getAnimator().current_animation.wait()
	var bottom: float = -INF
	for x: float in [-CardAnimator.CARD_MESH_SIZE_BIG.x / 2.0 - 0.08, CardAnimator.CARD_MESH_SIZE_BIG.x / 2.0]:
		for z: float in [-CardAnimator.CARD_MESH_SIZE_BIG.y / 2.0 - 0.12, CardAnimator.CARD_MESH_SIZE_BIG.y / 2.0]:
			var corner: Vector2 = camera.unproject_position(card.card_representation.to_global(Vector3(x, 0, z)))
			bottom = maxf(bottom, corner.y)
	if not assert_test_true(absf(bottom - (hand_top - 12.0 + 150.0)) < 1.0,
			"Extra-hand hover must use the same screen position as a player-hand card"):
		return false
	game.game_view.set_player_card_hover(card, false)
	await card.getAnimator().current_animation.wait()
	if not assert_test_true(card.card_representation.position.is_zero_approx(),
			"An extra-hand card must return to its slot on hover exit"):
		return false
	slot.refresh_remaining = 1
	if not assert_test_true(game.game_view.can_hover_player_card(card)
			and not game.game_view.can_start_player_card_movement(card),
			"A refreshing slot must remain hoverable without becoming draggable"):
		return false
	var control: PlayerControl = game.player_control
	var motion := InputEventMouseMotion.new()
	motion.position = camera.unproject_position(card.global_position)
	control._unhandled_input(motion)
	if not assert_test_equal(control.cardInHandUnderMouse, card,
			"Mouse movement must select a refreshing extra-hand card for hover"):
		return false
	var hover: CardAnimator.Playback = card.getAnimator().current_animation
	if not assert_test_true(hover != null and hover.status == CardAnimator.Playback.Status.RUNNING,
			"A refreshing extra-hand card must lift on hover"):
		return false
	await hover.wait()
	game.game_view.set_player_card_hover(card, false)
	await card.getAnimator().current_animation.wait()
	return assert_test_true(card.card_representation.position.is_zero_approx(),
			"A refreshing extra-hand card must return to its slot on hover exit")

func test_lieutenant_hand_counts_follow_model_and_return() -> bool:
	var view: GameView = game.game_view
	var hands: Array[GameZone.e] = [GameZone.e.HAND_AGGRO, GameZone.e.HAND_CONTROL, GameZone.e.HAND_COMBO]
	var cards: Array[CardData] = []
	var before: Array[int] = []
	for i: int in range(3):
		var anchor: MeshInstance3D = view.get_zone_container(hands[i]) as MeshInstance3D
		if not assert_test_true(anchor == view.combat_zones[i].get_lieutenant_hand_count(), "Each hand must expose its own count anchor"):
			return false
		before.append(game.game_data.get_cards_in_zone(hands[i]).size())
		cards.append(createCardFromName("Goblin", hands[i], false))
		if not assert_test_true(view.get_card_view(cards[i]) == null and view.combat_zones[i].lieutenant_hand_count_label.text == str(before[i] + 1), "Creation must update the count without creating a hand Card"):
			return false
	if not assert_test_true(view.get_zone_container(GameZone.e.HAND_PLAYER) is CardHand and view.get_zone_container(GameZone.e.HAND_COMMANDER) is CardHand, "Player and Commander hands remain CardHands"):
		return false
	await game.execute_move_card(cards[1], GameZone.e.LOCATION_2_OPPONENT_CAMP)
	if not assert_test_true(view.combat_zones[1].lieutenant_hand_count_label.text == str(before[1]) and is_instance_valid(view.get_card_view(cards[1])), "Leaving the hand must decrement its count and create a battlefield view"):
		return false
	await game.execute_move_card(cards[1], hands[1])
	await game.get_tree().process_frame
	for i: int in range(3):
		if not assert_test_true(view.combat_zones[i].lieutenant_hand_count_label.text == str(before[i] + 1) and view.get_card_view(cards[i]) == null, "Returning must restore only its count and remove its temporary Card"):
			return false
	game.game_data.reset_game()
	for i: int in range(3):
		if not assert_test_equal(view.combat_zones[i].lieutenant_hand_count_label.text, str(game.game_data.get_cards_in_zone(hands[i]).size()), "Reset must resync from the actual hand, not clear cards"):
			return false
	return true

func _start_lieutenant_draw_for_view_test(amount: int, role: String, result: Array) -> void:
	result.append(await game.drawCard(amount, false, "TurnStart", null, [], role))

func test_lieutenant_grouped_draw_icons_increment_on_each_arrival() -> bool:
	var view: GameView = game.game_view
	var hand: GameZone.e = GameZone.e.HAND_AGGRO
	var deck: GameZone.e = GameZone.e.DECK_AGGRO
	clear_test_zone(deck)
	var before: int = game.game_data.get_cards_in_zone(hand).size()
	var cards: Array[CardData] = []
	for i: int in range(2):
		cards.append(createCardFromName("Goblin", deck, false))
	var results: Array = []
	_start_lieutenant_draw_for_view_test(2, "aggro", results)
	if not assert_test_true(view._pending_lieutenant_draws.size() == 2 and results.size() == 1 and results[0]["cards"].size() == 2 and not view.has_blocking_presentation(), "A real grouped draw must return without blocking while both icons remain pending"):
		return false
	var anchor: MeshInstance3D = view.combat_zones[0].get_lieutenant_hand_count()
	var label: Label3D = view.combat_zones[0].lieutenant_hand_count_label
	var source: Deck = view.get_zone_container(deck) as Deck
	var icons: Array[MeshInstance3D] = []
	var playbacks: Array[CardAnimator.Playback] = []
	for card: CardData in cards:
		var pending: Dictionary = view._pending_lieutenant_draws[card]
		icons.append(pending.get("icon"))
		playbacks.append(pending.get("playback"))
		if not assert_test_true(is_instance_valid(icons.back()) and playbacks.back() != null and view.get_card_view(card) == null, "Draws must use icons rather than persistent Card views"):
			return false
		playbacks.back().tween.pause()
		playbacks.back().tween.set_speed_scale(1.0)
		if not assert_test_true(icons.back().global_position.is_equal_approx(source.cover.to_global(Vector3(0, 0.005, 0)))
				and not icons.back().visible, "Each icon must start invisible above its source cover"):
			return false
	var material: StandardMaterial3D = anchor.mesh.surface_get_material(0) as StandardMaterial3D
	var first_mat: StandardMaterial3D = icons[0].material_override as StandardMaterial3D
	var second_mat: StandardMaterial3D = icons[1].material_override as StandardMaterial3D
	if not assert_test_true(icons[0].mesh == anchor.mesh and icons[1].mesh == anchor.mesh and first_mat != material and second_mat != material and first_mat != second_mat and first_mat.albedo_texture == material.albedo_texture and second_mat.albedo_texture == material.albedo_texture and first_mat.transparency == BaseMaterial3D.TRANSPARENCY_ALPHA, "Draw icons must share the counter mesh and texture but use independent transparent materials"):
		return false
	var start: Vector3 = icons[0].global_position
	playbacks[0].tween.custom_step(0.2)
	playbacks[1].tween.custom_step(0.2)
	if not assert_test_true(label.text == str(before) and icons[0].visible and icons[1].visible
			and icons[0].global_position.distance_to(start) > icons[1].global_position.distance_to(start)
			and icons[1].global_position.distance_to(start) > 0.0,
			"Draw icons must travel directly from the deck with their existing stagger"):
		return false
	playbacks[0].tween.custom_step(0.21)
	playbacks[1].tween.custom_step(0.21)
	if not assert_test_true(label.text == str(before)
			and first_mat.albedo_color.a < 1.0 and is_equal_approx(second_mat.albedo_color.a, 1.0),
			"The first icon must enter its hand while the staggered icon is still travelling"):
		return false
	playbacks[0].tween.custom_step(0.38)
	playbacks[1].tween.custom_step(0.38)
	if not assert_test_true(label.text == str(before) and playbacks[0].status == CardAnimator.Playback.Status.RUNNING
			and first_mat.albedo_color.a < 0.1 and second_mat.albedo_color.a > 0.0,
			"Both icons must remain pending as they enter the destination"):
		return false
	playbacks[0].tween.custom_step(0.02)
	if not assert_test_true(label.text == str(before + 1) and view._pending_lieutenant_draws.size() == 1
			and results.size() == 1 and icons[0].global_position.is_equal_approx(anchor.global_position)
			and not icons[0].visible and absf(first_mat.albedo_color.a) < 0.001,
			"The first icon must shrink into the hand and increment independently of the second"):
		return false
	playbacks[1].tween.custom_step(0.1)
	if not assert_test_true(label.text == str(before + 1) and playbacks[1].status == CardAnimator.Playback.Status.RUNNING
			and second_mat.albedo_color.a < 0.1, "The staggered icon must still be pending just before its own arrival"):
		return false
	playbacks[1].tween.custom_step(0.02)
	if not assert_test_true(icons[1].global_position.is_equal_approx(anchor.global_position)
			and not icons[1].visible and absf(second_mat.albedo_color.a) < 0.001,
			"The staggered icon must also shrink into the hand"):
		return false
	await game.get_tree().process_frame
	if not assert_test_true(label.text == str(before + 2) and results.size() == 1 and results[0]["cards"].size() == 2 and view._pending_lieutenant_draws.is_empty(), "Both arrivals must count the real cards without changing the already returned result"):
		return false
	return assert_test_true(not is_instance_valid(icons[0]) and not is_instance_valid(icons[1]), "Finished icons must be freed")

func _present_lieutenant_records_for_test(records: Array, results: Array) -> void:
	await game.game_view._present_deck_to_hand_events(records)
	results.append(true)

func test_lieutenant_draw_removal_redraw_revision_and_reset() -> bool:
	var view: GameView = game.game_view
	var hand: GameZone.e = GameZone.e.HAND_CONTROL
	var deck: GameZone.e = GameZone.e.DECK_CONTROL
	var before: int = game.game_data.get_cards_in_zone(hand).size()
	var card: CardData = createCardFromName("Goblin", deck, false)
	game.game_data.move_card(card, hand, -1, -1, true)
	var old_revision: int = card.zone_revision
	var old_records: Array = [{"data": {"deck_to_hand": true, "target": card, "origin_zone": deck, "destination_zone": hand, "zone_revision": old_revision}}]
	var old_done: Array = []
	_present_lieutenant_records_for_test(old_records, old_done)
	var old: Dictionary = view._pending_lieutenant_draws[card]
	var old_icon: MeshInstance3D = old["icon"]
	var old_playback: CardAnimator.Playback = old["playback"]
	old_playback.tween.pause()
	if not assert_test_true(old_done == [true] and not view.has_blocking_presentation(), "Presentation must return while the original icon is pending"):
		return false
	game.game_data.move_card(card, deck)
	await game.get_tree().process_frame
	if not assert_test_true(not view._pending_lieutenant_draws.has(card) and old_playback.status == CardAnimator.Playback.Status.COMPLETED and not is_instance_valid(old_icon) and view.combat_zones[1].lieutenant_hand_count_label.text == str(before), "Removing a pending card must finish and free its icon without incrementing the hand"):
		return false
	game.game_data.move_card(card, hand, -1, -1, true)
	var new_revision: int = card.zone_revision
	var stale_done: Array = []
	_present_lieutenant_records_for_test(old_records, stale_done)
	if not assert_test_true(new_revision != old_revision and stale_done == [true] and not view._pending_lieutenant_draws[card].has("icon") and view.combat_zones[1].lieutenant_hand_count_label.text == str(before), "Stale draw records must not create an icon for a later draw of the same card"):
		return false
	var new_records: Array = [{"data": {"deck_to_hand": true, "target": card, "origin_zone": deck, "destination_zone": hand, "zone_revision": new_revision}}]
	var new_done: Array = []
	_present_lieutenant_records_for_test(new_records, new_done)
	var new_playback: CardAnimator.Playback = view._pending_lieutenant_draws[card]["playback"]
	var new_icon: MeshInstance3D = view._pending_lieutenant_draws[card]["icon"]
	new_playback.tween.pause()
	new_playback.tween.set_speed_scale(1.0)
	var source: Deck = view.get_zone_container(deck) as Deck
	if not assert_test_true(new_done == [true] and not view.has_blocking_presentation()
			and new_icon.global_position.is_equal_approx(source.cover.to_global(Vector3(0, 0.005, 0)))
			and not new_icon.visible, "The redrawn icon must start invisible at its own source cover"):
		return false
	var start: Vector3 = new_icon.global_position
	new_playback.tween.custom_step(0.2)
	if not assert_test_true(new_icon.global_position.y > start.y
			and new_icon.scale.length() > 0.0
			and view.combat_zones[1].lieutenant_hand_count_label.text == str(before),
			"The redrawn icon must rise without counting early"):
		return false
	game.game_data.reset_game()
	await game.get_tree().process_frame
	if not assert_test_true(old_done == [true] and new_done == [true] and old_playback.status == CardAnimator.Playback.Status.COMPLETED and new_playback.status == CardAnimator.Playback.Status.COMPLETED, "Removal and reset must finish both icon playbacks"):
		return false
	return assert_test_true(view._pending_lieutenant_draws.is_empty() and not is_instance_valid(old_icon) and not is_instance_valid(new_icon) and view.combat_zones[1].lieutenant_hand_count_label.text == str(before + 1), "Reset must free icons and resync to the actual model")

func _scoped_lieutenant_draw_for_test(session: InteractionCoordinator.Session, card: CardData, presented: Array, done: Array) -> void:
	var hand: GameZone.e = GameZone.e.HAND_COMBO
	var deck: GameZone.e = GameZone.e.DECK_COMBO
	game.game_data.move_card(card, hand, -1, -1, true)
	var records: Array = [{"data": {"deck_to_hand": true, "target": card, "origin_zone": deck, "destination_zone": hand, "zone_revision": card.zone_revision}}]
	await game.game_view._present_deck_to_hand_events(records)
	presented.append(true)
	await session.settled
	done.append(true)

func _run_scoped_lieutenant_draw_for_test(card: CardData, presented: Array, done: Array) -> void:
	await game.interactions.run(InteractionCoordinator.Kind.ABILITY, _scoped_lieutenant_draw_for_test.bind(card, presented, done))

func test_lieutenant_draw_interaction_cancellation_releases_waiter() -> bool:
	var card: CardData = createCardFromName("Goblin", GameZone.e.DECK_COMBO, false)
	var before: int = game.game_data.get_cards_in_zone(GameZone.e.HAND_COMBO).size()
	var presented: Array = []
	var done: Array = []
	_run_scoped_lieutenant_draw_for_test(card, presented, done)
	var pending: Dictionary = game.game_view._pending_lieutenant_draws.get(card, {})
	if not assert_test_true(pending.has("playback") and presented == [true] and done.is_empty() and game.interactions.is_busy() and not game.game_view.has_blocking_presentation(), "Presentation must return before the explicitly held interaction is cancelled"):
		return false
	var playback: CardAnimator.Playback = pending["playback"]
	var icon: MeshInstance3D = pending["icon"]
	playback.tween.pause()
	game.interactions.cancel_current()
	await game.get_tree().process_frame
	return assert_test_true(done == [true] and not game.interactions.is_busy() and playback.status == CardAnimator.Playback.Status.COMPLETED and not is_instance_valid(icon) and game.game_view._pending_lieutenant_draws.is_empty() and game.game_view.combat_zones[2].lieutenant_hand_count_label.text == str(before + 1), "Cancelling the held interaction must finish the animation, release its waiter, remove the icon and count the model card")

func test_lieutenant_replaced_draw_creates_no_ghost_icon() -> bool:
	var deck: GameZone.e = GameZone.e.DECK_AGGRO
	clear_test_zone(deck)
	var before: int = game.game_data.get_cards_in_zone(GameZone.e.HAND_AGGRO).size()
	var first: CardData = createCardFromName("Goblin", deck, false)
	var second: CardData = createCardFromName("Goblin", deck, false)
	var provider: CardData = createCardFromName("Goblin", GameZone.e.GRAVEYARD_PLAYER)
	var replacement := _FirstDrawReplacement.new(provider, {"EventType": EffectType.Type.DRAW}, {})
	game.runtime.replacements.register_replacement_effect(replacement)
	var results: Array = []
	_start_lieutenant_draw_for_view_test(2, "aggro", results)
	var pending_count: int = game.game_view._pending_lieutenant_draws.size()
	var pending_card: CardData = game.game_view._pending_lieutenant_draws.keys()[0] if pending_count == 1 else null
	var pending: Dictionary = game.game_view._pending_lieutenant_draws.get(pending_card, {})
	var playback: CardAnimator.Playback = pending.get("playback")
	var icon: MeshInstance3D = pending.get("icon")
	if playback:
		playback.tween.pause()
		playback.tween.set_speed_scale(1.0)
	game.runtime.replacements.unregister_replacement_effect(replacement)
	if not assert_test_true(results.size() == 1 and results[0]["cards"].size() == 1 and results[0]["cards"][0] == first and pending_count == 1 and pending_card == first and second.current_zone == deck and is_instance_valid(icon) and playback != null and not game.game_view.has_blocking_presentation() and game.game_view.combat_zones[0].lieutenant_hand_count_label.text == str(before), "A prevented draw must return without blocking and produce neither a card nor an extra icon"):
		return false
	playback.tween.custom_step(1.61)
	await game.get_tree().process_frame
	return assert_test_true(game.game_view._pending_lieutenant_draws.is_empty() and not is_instance_valid(icon) and game.game_view.combat_zones[0].lieutenant_hand_count_label.text == str(before + 1), "The surviving icon must arrive without leaving a ghost pending count")

func test_lieutenant_cancelled_cast_cleans_temporary_card() -> bool:
	var probe: CastingPresentationProbe = _casting_presentation_probe()
	var card: CardData = createCardFromName("Bolt", GameZone.e.HAND_CONTROL, false)
	createCardFromName("Goblin", GameZone.e.LOCATION_1_PLAYER_CAMP)
	createCardFromName("Goblin", GameZone.e.LOCATION_2_PLAYER_CAMP)
	card.lieutenant_role = "control"
	var lieutenant: LieutenantData = game.game_data.get_lieutenant_data_by_role("control")
	lieutenant.gold.setValue(3)
	var before: int = game.game_data.get_cards_in_zone(lieutenant.hand_zone).size()
	var results: Array = []
	_capture_cast_result(card, GameZone.e.LOCATION_2_OPPONENT_CAMP, results)
	var temporary: Card = game.game_view.get_card_view(card)
	if not assert_test_true(is_instance_valid(temporary) and game.interactions.is_busy()
			and probe.preparations == [card] and probe.origins == [lieutenant.hand_zone]
			and temporary.get_parent() == game.game_view.get_parent(),
			"An interactive cast must prepare a temporary Lieutenant view"):
		return false
	game.cancelSelection()
	await game.get_tree().process_frame
	return assert_test_true(results == [false] and card.current_zone == lieutenant.hand_zone and not is_instance_valid(temporary) and game.game_view.get_card_view(card) == null and lieutenant.gold.getValue() == 3 and game.game_view.combat_zones[1].lieutenant_hand_count_label.text == str(before), "Cancelled cast must release its caller without spending gold or leaving a hand Card")

func test_lieutenant_hidden_hand_mixed_selection_uses_card_data() -> bool:
	var hidden: CardData = createCardFromName("Goblin", GameZone.e.HAND_COMBO, false)
	var battlefield: CardData = createCardFromName("Goblin", GameZone.e.LOCATION_1_PLAYER_CAMP)
	var results: Array = []
	_run_managed_selection(results, SelectionRequest.new().with_pool([hidden, battlefield]).with_count(1))
	if not await waitForSelectionStart(30):
		return assert_test_true(false, "Mixed hidden-hand selection must start")
	var manager: SelectionManager = game.selection_manager
	var selected_view: Card2D = null
	for child: Node in manager.container_visualizer.h_box_container.get_children():
		if child is Card2D and child.cardData == hidden:
			selected_view = child
			break
	if not assert_test_true(manager.using_visualizer and selected_view != null and game.game_view.get_card_view(hidden) == null, "Mixed pools must expose hidden CardData in the visualizer"):
		game.cancelSelection()
		return false
	selected_view.card_clicked.emit(selected_view)
	await game.get_tree().process_frame
	game.selection_manager.validate_selection()
	return assert_test_equal(results, [[hidden]], "Visualizer must select the actual hidden CardData")

func test_lieutenant_ai_casts_from_count_only_hand() -> bool:
	var probe: CastingPresentationProbe = _casting_presentation_probe()
	var lieutenant: LieutenantData = game.game_data.get_lieutenant_data_by_role("aggro")
	var card: CardData = createCardFromName("Goblin", lieutenant.hand_zone, false)
	card.lieutenant_role = lieutenant.role
	lieutenant.gold.setValue(3)
	var before: int = game.game_data.get_cards_in_zone(lieutenant.hand_zone).size()
	if not assert_test_null(game.game_view.get_card_view(card), "AI hand begins without a Card view"):
		return false
	await game.opponent_ai._execute_lieutenant_main_phase(lieutenant)
	if not assert_test_true(probe.preparations.is_empty(), "An automatic Lieutenant AI cast must not stage its hidden card"):
		return false
	if not assert_test_true(card.current_zone == GameZone.e.BATTLEFIELD_OPPONENT_1 or card.current_zone == GameZone.e.BATTLEFIELD_OPPONENT_1, "AI must cast its actual model card at its own location"):
		return false
	return assert_test_true(is_instance_valid(game.game_view.get_card_view(card)) and game.game_view.combat_zones[0].lieutenant_hand_count_label.text == str(before - 1), "Casting must create the battlefield view and decrement the hand count")

func test_keyword_text_uses_printed_provenance_and_selected_rules_text() -> bool:
	var template: CardData = CardLoaderAL.parse_card_data(
		"Name:Keyword fixture\nTypes:Creature\nPower:1\nToughness:1\nK:Trample\n" +
		"CardText:Rules for CARDNAME.")
	var data: CardData = game.runtime.createCardData(template, GameZone.e.HAND_PLAYER, true)
	var card: Card = game.game_view.get_card_view(data)
	if not assert_test_not_null(card, "Fixture must have a card view"):
		return false
	var view: Card2D = card.card_2d
	if not assert_test_true(data.has_keyword("Trample") and "Trample" in KeywordManager.keywords_for_card(data)
			and view.format_text_with_keywords(data) == "Rules for Keyword fixture.",
			"Printed K keywords stay mechanical and available to reminders without being prepended"):
		return false
	data.add_keyword("Giant") # Also used for created-card modifiers.
	var snapshot: CardData = CardPresentation.snapshot(data)
	var copy: CardData = CardLoaderAL.duplicateCardScript(data)
	if not assert_test_true(view.format_text_with_keywords(data).contains("Giant")
			and view.format_text_with_keywords(snapshot).contains("Giant")
			and view.format_text_with_keywords(copy).contains("Giant")
			and not view.format_text_with_keywords(snapshot).contains("Trample")
			and not view.format_text_with_keywords(copy).contains("Trample"),
			"Base grants and printed provenance must survive presentation snapshots and card copies"):
		return false
	data.text_box = "giant creatures act. Trample is printed here."
	var full_text: String = view.format_text_with_keywords(data)
	if not assert_test_true(full_text.countn("giant") == 2 and full_text.countn("trample") == 1,
			"An acquired keyword remains visible even when the rules mention other cards with it"):
		return false
	data.text_box = "Giantess creatures act."
	if not assert_test_equal(view.format_text_with_keywords(data).countn("giant"), 2,
			"A keyword inside a longer word must not suppress a grant"):
		return false
	data.remove_keyword("Trample")
	data.add_keyword("Trample")
	return assert_test_true(view.format_text_with_keywords(data).contains("Trample"),
		"A removed intrinsic keyword is displayed if it is acquired again")

func test_keyword_grants_refresh_card_and_popup_text() -> bool:
	var template: CardData = CardLoaderAL.parse_card_data(
		"Name:Grant fixture\nTypes:Creature\nPower:1\nToughness:1\nK:Trample\n" +
		"CardText:Rules.")
	var data: CardData = game.runtime.createCardData(template, GameZone.e.LOCATION_1_PLAYER_CAMP, true)
	var card: Card = game.game_view.get_card_view(data)
	if not assert_test_not_null(card, "Fixture must have a battlefield view"):
		return false
	card.setFlip(true)
	var popup: CardPopupManager = game.player_control.card_popup_manager
	popup.show_card_popup(card)
	await game.get_tree().create_timer(0.4).timeout
	if not assert_test_true(popup.keyword_panels.size() == 1
			and (popup.keyword_panels[0] as KeywordPanel).keyword_title.text == "Trample"
			and not popup.card_in_popup.text_label.text.contains("Trample"),
			"Printed keywords retain popup reminders but not automatic card text"):
		popup.hide_popup()
		return false
	for duration: String in ["EndOfTurn", "Permanent"]:
		await EffectFactory.execute_effect(EffectType.Type.ADD_KEYWORD,
			{"Targets": [data], "KW": "Giant", "Duration": duration}, data, game.runtime)
	await EffectFactory.execute_effect(EffectType.Type.ADD_KEYWORD,
		{"Targets": [data], "KW": "Haste", "Duration": "EndOfTurn"}, data, game.runtime)
	if not assert_test_true(data.has_keyword("Giant")
			and card.card_2d.text_label.text.countn("Giant") == 1
			and popup.card_in_popup.text_label.text.countn("Giant") == 1
			and popup.card_in_popup.text_label.text.contains("Haste")
			and card.card_2d.format_text_with_keywords(CardPresentation.snapshot(data)).contains("Haste"),
			"Repeated grants must update both views without duplicates and survive a presentation snapshot"):
		popup.hide_popup()
		return false
	await game.get_tree().create_timer(0.4).timeout
	var reminder_titles: Array[String] = []
	for panel: Control in popup.keyword_panels:
		var keyword_panel: KeywordPanel = panel as KeywordPanel
		if keyword_panel:
			reminder_titles.append(keyword_panel.keyword_title.text)
	if not assert_test_true("Trample" in reminder_titles and "Giant" in reminder_titles
			and "Haste" in reminder_titles and reminder_titles.size() == 3,
			"Popup reminders must still include printed and acquired keywords"):
		popup.hide_popup()
		return false
	await game.runtime.turns.trigger_phase("EndOfTurn")
	if not assert_test_true(data.has_keyword("Giant") and popup.card_in_popup.text_label.text.countn("Giant") == 1
			and not data.has_keyword("Haste") and not card.card_2d.text_label.text.contains("Haste")
			and not popup.card_in_popup.text_label.text.contains("Haste"),
			"Permanent grants remain and expired temporary grants disappear from both views"):
		popup.hide_popup()
		return false
	data.remove_keyword("Giant")
	var passed: bool = assert_test_true(not data.has_keyword("Giant")
			and not card.card_2d.text_label.text.contains("Giant")
			and not popup.card_in_popup.text_label.text.contains("Giant")
			and data.has_keyword("Trample"),
			"Removing the last grant must refresh both views without changing intrinsic mechanics")
	popup.hide_popup()
	return passed

func test_keyword_text_after_intrinsic_loss_and_temporary_or_permanent_regrant() -> bool:
	var template: CardData = CardLoaderAL.parse_card_data(
		"Name:Regrant fixture\nTypes:Creature\nPower:1\nToughness:1\nK:Trample\n" +
		"CardText:Rules.")
	var data: CardData = game.runtime.createCardData(template, GameZone.e.LOCATION_1_PLAYER_CAMP, true)
	var card: Card = game.game_view.get_card_view(data)
	if not assert_test_not_null(card, "Fixture must have a battlefield view"):
		return false
	var view: Card2D = card.card_2d
	for duration: String in ["EndOfTurn", "Permanent"]:
		await EffectFactory.execute_effect(EffectType.Type.ADD_KEYWORD,
			{"Targets": [data], "KW": "Trample", "Duration": duration}, data, game.runtime)
	if not assert_test_true(data.has_keyword("Trample") and not view.text_label.text.contains("Trample"),
			"Overlapping grants must not expose an intrinsic keyword"):
		return false
	await game.runtime.turns.trigger_phase("EndOfTurn")
	if not assert_test_true(data.has_keyword("Trample") and "Trample" in data.printed_keywords
			and not view.text_label.text.contains("Trample")
			and data.get_temporary_effects_by_duration(TemporaryEffect.Duration.PERMANENT).size() == 1,
			"Expiry of an overlapping temporary grant must preserve the intrinsic and permanent sources"):
		return false
	data.remove_keyword("Trample")
	if not assert_test_true(not data.has_keyword("Trample") and data.temporary_effects.is_empty()
			and "Trample" not in data.printed_keywords and not view.text_label.text.contains("Trample"),
			"Losing the keyword must remove its intrinsic provenance and all grants"):
		return false
	await EffectFactory.execute_effect(EffectType.Type.ADD_KEYWORD,
		{"Targets": [data], "KW": "Trample", "Duration": "EndOfTurn"}, data, game.runtime)
	if not assert_test_true(data.has_keyword("Trample") and view.text_label.text.contains("Trample")
			and view.format_text_with_keywords(CardPresentation.snapshot(data)).contains("Trample"),
			"A temporary re-grant must appear in full text and in presentation snapshots"):
		return false
	await game.runtime.turns.trigger_phase("EndOfTurn")
	if not assert_test_true(not data.has_keyword("Trample") and not view.text_label.text.contains("Trample"),
			"The temporary re-grant must disappear at expiry"):
		return false
	await EffectFactory.execute_effect(EffectType.Type.ADD_KEYWORD,
		{"Targets": [data], "KW": "Trample", "Duration": "Permanent"}, data, game.runtime)
	await game.runtime.turns.trigger_phase("EndOfTurn")
	if not assert_test_true(data.has_keyword("Trample") and view.text_label.text.contains("Trample"),
			"A permanent re-grant must persist after end of turn"):
		return false
	data.remove_keyword("Trample")
	if not assert_test_true(not data.has_keyword("Trample") and not view.text_label.text.contains("Trample"),
			"Removing the permanent re-grant must refresh full text"):
		return false
	data.add_keyword("Trample")
	return assert_test_true(data.has_keyword("Trample") and view.text_label.text.contains("Trample"),
			"A subsequently added base grant must still be recognized as acquired")

func test_hand_group_distinguishes_printed_and_acquired_keywords() -> bool:
	var template: CardData = CardLoaderAL.parse_card_data(
		"Name:Group keyword fixture\nTypes:Creature\nPower:1\nToughness:1\nK:Giant\nCardTextSmall:Rules.")
	var first: CardData = game.runtime.createCardData(template, GameZone.e.HAND_PLAYER, true)
	var second: CardData = game.runtime.createCardData(template, GameZone.e.HAND_PLAYER, true)
	if not assert_test_true(first.is_equal(second), "Identical printed cards must remain groupable"):
		return false
	second.remove_keyword("Giant")
	second.add_keyword("Giant")
	return assert_test_false(first.is_equal(second),
		"Cards with identical mechanics but different keyword text must not share one hand view")

func test_survivor_popup_reminder_updates_after_capture() -> bool:
	var template: CardData = CardLoaderAL.parse_card_data(
		"Name:Synthetic view Survivor\nTypes:Creature\nPower:3\nToughness:3\nK:Survivor")
	var data: CardData = game.createCardData(template, GameZone.e.LOCATION_1_PLAYER_CAMP, true)
	var card: Card = game.game_view.get_card_view(data)
	if not assert_test_not_null(card, "Synthetic Survivor must have a battlefield view"):
		return false
	card.setFlip(true)
	var popup: CardPopupManager = game.player_control.card_popup_manager
	popup.show_card_popup(card)
	await game.get_tree().create_timer(0.4).timeout
	if not assert_test_equal(popup.keyword_panels.size(), 1, "Survivor must display one reminder"):
		popup.hide_popup()
		return false
	var panel: KeywordPanel = popup.keyword_panels[0] as KeywordPanel
	if not assert_test_true(panel != null and panel.is_visible_in_tree()
			and panel.keyword_title.text == "Survivor"
			and panel.description_text.text.contains("sacrificed")
			and panel.description_text.text.contains("conquered")
			and panel.description_text.text.contains("loses Survivor"),
			"Survivor's visible reminder must explain the capture replacement"):
		popup.hide_popup()
		return false
	await game.runtime.outcomes.capture(0, true)
	await game.get_tree().create_timer(0.4).timeout
	var passed: bool = assert_test_true(data.current_zone == GameZone.e.BATTLEFIELD_PLAYER_1
			and not data.has_keyword("Survivor") and popup.keyword_panels.is_empty(),
			"An open popup must remove the reminder when capture consumes Survivor")
	popup.hide_popup()
	return passed

func test_card_popup_displays_giant_reminder() -> bool:
	var data: CardData = createCardFromName("Goblin", GameZone.e.HAND_PLAYER)
	data._keywords.append("Giant")
	data.text_box = "Giant."
	var card: Card = game.game_view.get_card_view(data)
	card.setFlip(true)
	var popup: CardPopupManager = game.player_control.card_popup_manager
	popup.show_card_popup(card)
	await game.get_tree().create_timer(0.4).timeout
	if not assert_test_equal(popup.keyword_panels.size(), 1, "Inspecting a Giant must display its hint panel"):
		return false
	var panel: KeywordPanel = popup.keyword_panels[0] as KeywordPanel
	if not assert_test_true(panel != null and panel.is_visible_in_tree()
			and panel.keyword_title.text == "Giant"
			and panel.description_text.text.contains("two combat columns"),
			"The visible Giant hint must explain its two-column combat size"):
		return false
	popup.hide_popup()
	return assert_test_true(popup.keyword_panels.is_empty(), "Closing the card view must remove the Giant hint")

func test_card_popup_respects_hidden_state_and_live_reveal() -> bool:
	var data: CardData = createCardFromName("Goblin", GameZone.e.HAND_COMMANDER, false)
	var card: Card = game.game_view.get_card_view(data)
	card.setFlip(false)
	data.text_box = "Haste."
	var popup: CardPopupManager = game.player_control.card_popup_manager
	popup.show_card_popup(card)
	await game.get_tree().create_timer(0.4).timeout
	if not assert_test_true(popup._card_back.visible and not popup.card_in_popup.background.visible and popup.card_in_popup.cardData == null, "Inspecting a hidden card must show only its back without binding front data"):
		return false
	if not assert_test_true(popup.keyword_panels.is_empty(), "Hidden cards must not disclose keyword reminders"):
		return false
	card.setFlip(true)
	await game.get_tree().create_timer(0.4).timeout
	if not assert_test_true(not popup._card_back.visible and popup.card_in_popup.background.visible and popup.card_in_popup.cardData == data, "Revealing an inspected card must display its front"):
		return false
	if not assert_test_false(popup.keyword_panels.is_empty(), "Visible cards must retain their keyword reminders"):
		return false
	card.setFlip(false)
	if not assert_test_true(popup._card_back.visible and not popup.card_in_popup.background.visible and popup.keyword_panels.is_empty(), "Hiding an open card must immediately remove its front and keywords"):
		return false
	popup.hide_popup()
	return assert_test_null(popup.card_in_popup, "Closing a hidden popup must clean up its card")

func test_card_popup_replacement_cancels_stale_keyword_disclosure() -> bool:
	var visible: CardData = createCardFromName("Goblin", GameZone.e.HAND_PLAYER)
	visible.text_box = "Haste."
	var hidden: CardData = createCardFromName("Goblin", GameZone.e.HAND_COMMANDER, false)
	var hidden_view: Card = game.game_view.get_card_view(hidden)
	hidden_view.setFlip(false)
	var popup: CardPopupManager = game.player_control.card_popup_manager
	popup.show_card_popup(game.game_view.get_card_view(visible))
	popup.show_card_popup(hidden_view, Vector2(30, 30), CardPopupManager.DisplayMode.ENLARGED)
	await game.get_tree().create_timer(0.4).timeout
	if not assert_test_true(popup._card_back.visible and popup.keyword_panels.is_empty(), "Replacing a visible popup with a hidden card must cancel the old delayed keywords"):
		return false
	popup.show_card_popup(game.game_view.get_card_view(visible))
	popup.hide_popup()
	await game.get_tree().create_timer(0.4).timeout
	return assert_test_true(popup.card_in_popup == null and popup.keyword_panels.is_empty(), "Delayed keywords must not reappear after closing inspection")

func test_card_rendering_keeps_fixed_supersampled_texture_during_resize() -> bool:
	var data: CardData = createCardFromName("Goblin", GameZone.e.HAND_PLAYER)
	var card: Card = game.game_view.get_card_view(data)
	await _wait_for_formation_preview()
	if not assert_test_equal(card.sub_viewport.size, Card.TEXTURE_SIZE, "Cards must render at the fixed high resolution"):
		return false
	if not assert_test_true(card.sub_viewport.size.x >= Card.LAYOUT_SIZE_BIG.x * 4 and card.sub_viewport.size.y >= Card.LAYOUT_SIZE_BIG.y * 4, "Expanded cards need at least four render pixels per logical pixel on both axes"):
		return false
	var material: ShaderMaterial = card.card_representation.get_surface_override_material(0) as ShaderMaterial
	if not assert_test_true(material != null and material.shader == Card.SURFACE_SHADER, "Card surface must filter minified viewport textures"):
		return false
	if not assert_test_equal(material.get_shader_parameter("card_texture"), card.sub_viewport.get_texture(), "Each card surface must use its own live viewport texture"):
		return false
	for expanded: bool in [true, false, true, false]:
		var resize: Tween = card.getAnimator().make_big() if expanded else card.getAnimator().make_small()
		if resize:
			resize.pause()
			resize.custom_step(0.004)
		if not assert_test_equal(card.sub_viewport.size, Card.TEXTURE_SIZE, "Partial resize steps must never resize/reallocate the render target"):
			return false
		if not assert_test_equal(card.sub_viewport.size_2d_override, Card.LAYOUT_SIZE_BIG if expanded else Card.LAYOUT_SIZE_SMALL, "Only the logical layout changes between compact and expanded states"):
			return false
		if resize:
			resize.play()
			await resize.finished
	return true

func test_card_rendering_invalidates_content_but_not_movement() -> bool:
	var data: CardData = createCardFromName("Goblin", GameZone.e.HAND_PLAYER)
	var card: Card = game.game_view.get_card_view(data)
	await _wait_for_formation_preview()
	card.sub_viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
	await card.getAnimator().move_to_position(card.position + Vector3(0.2, 0, 0)).wait()
	if not assert_test_equal(card.sub_viewport.render_target_update_mode, SubViewport.UPDATE_DISABLED, "Moving the card must reuse its cached texture"):
		return false
	data.goldCost += 1
	data.dirty_data.emit()
	await game.get_tree().process_frame
	if not assert_test_true(card.sub_viewport.render_target_update_mode in [SubViewport.UPDATE_ONCE, SubViewport.UPDATE_DISABLED], "Content changes must schedule only a single render, never continuous updates"):
		return false
	for change: Callable in [
		card.card_2d.set_base_modulate.bind(Color(0.7, 0.8, 0.9)),
		card.card_2d._on_mouse_entered,
		card.card_2d._on_mouse_exited,
		card.setFlip.bind(false),
		card.setFlip.bind(true),
		card.card_2d.text_label.get_v_scroll_bar().value_changed.emit.bind(1.0)]:
		card.sub_viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
		change.call()
		if not assert_test_true(card._texture_redraw_pending, "Highlights, face changes and text scrolling must invalidate cached texture content"):
			return false
		await game.get_tree().process_frame
	return true

func test_card_badges_compact_hand_and_expanded_artwork() -> bool:
	var template := CardData.new()
	template.cardName = "Compact badge fixture"
	template.addType(CardData.CardType.CREATURE)
	template._power = 2
	template._toughness = 3
	var data: CardData = game.createCardData(template, GameZone.e.HAND_PLAYER, true)
	var card: Card = game.game_view.get_card_view(data)
	await _wait_for_formation_preview()
	if not assert_test_true(card.is_small and not card.card_2d.cost_background.visible
			and card.card_2d.power_background.visible,
			"Compact hand creatures must show embedded stats but hide embedded cost"):
		return false
	if not assert_test_true(card.cost_badge.visible and not card.stats_badge.visible and card.cost_value.text == str(data.goldCost), "Compact hand cards must show cost as their only external badge"):
		return false
	if not assert_test_true(card.cost_badge.mesh is CylinderMesh and is_equal_approx(card.cost_badge.mesh.get_aabb().size.x, 0.1) and is_equal_approx(card.cost_badge.mesh.get_aabb().size.z, 0.1), "Cost badge must be circular with half the original rectangle's width"):
		return false
	var art_rect: Rect2 = card.card_2d.compact_card_art.get_rect()
	if not assert_test_true(art_rect.position.is_equal_approx(Vector2.ZERO) and art_rect.size.is_equal_approx(Vector2(Card.LAYOUT_SIZE_SMALL)), "Compact artwork must fill the entire square"):
		return false
	if not assert_test_true(card.card_2d.compact_card_art.visible and not card.card_2d.card_art.visible
			and card.card_2d.compact_card_art.stretch_mode == TextureRect.STRETCH_KEEP_ASPECT_COVERED,
			"Compact artwork must fill the square without changing its aspect ratio"):
		return false
	if not assert_test_equal(card.sub_viewport.size_2d_override.x, card.sub_viewport.size_2d_override.y, "Square compact meshes must use square logical layouts so fitted artwork is not distorted"):
		return false
	await card.getAnimator().lift_and_scale().wait()
	if not assert_test_true(card.cost_badge.visible and card.stats_badge.visible and card.power_value.text == str(data.power) and card.life_value.text == str(data.toughness) and card.life_value.visible, "Expanded hand cards must show power and toughness"):
		return false
	if not assert_test_true(card.card_2d.card_art.visible and not card.card_2d.compact_card_art.visible, "Expanded cards must restore the full artwork layout"):
		return false
	if not assert_test_false(card.card_2d.cost_background.visible or card.card_2d.power_background.visible, "Expanded 3D creatures must not duplicate the badges in the 2D texture"):
		return false
	var size: Vector2 = (card.card_representation.mesh as PlaneMesh).size
	var badge_size: Vector2 = (card.stats_badge.mesh as PlaneMesh).size
	var artwork_corner: Vector2 = (card.card_2d.card_art.get_rect().end / Vector2(card.sub_viewport.size_2d_override) - Vector2(0.5, 0.5)) * size
	var badge_corner := Vector2(card.stats_badge.position.x, card.stats_badge.position.z) + badge_size / 2.0
	if not assert_test_true(badge_corner.is_equal_approx(artwork_corner - Vector2(0.01, 0.01)), "Expanded stat badge must sit inside the artwork's bottom-right corner, not the card's bottom (got %s; art %s)" % [badge_corner, artwork_corner]):
		return false
	await card.getAnimator().go_to_rest().wait()
	return assert_test_false(card.stats_badge.visible, "Collapsing a hand card hides its stat badge again")

func test_compact_hand_stats_layout_updates_and_transitions() -> bool:
	var template := CardData.new()
	template.cardName = "Compact stats fixture"
	template.addType(CardData.CardType.CREATURE)
	template._power = 2
	template._toughness = 5
	template.text_box_small = "Small rules text"
	var data: CardData = game.createCardData(template, GameZone.e.HAND_PLAYER, true)
	var card: Card = game.game_view.get_card_view(data)
	await _wait_for_formation_preview()
	var display: Card2D = card.card_2d
	if not assert_test_true(card.is_small and display.power_background.visible
			and display.small_text_background.visible
			and display.small_text_label.text.contains("Small rules text"),
			"Compact hand must display creature stats and small rules text together"):
		return false
	var stats_rect: Rect2 = display.power_background.get_rect()
	var text_rect: Rect2 = display.small_text_background.get_rect()
	if not assert_test_true(is_equal_approx(stats_rect.end.y, text_rect.position.y)
			and stats_rect.position.x >= text_rect.position.x and stats_rect.end.x <= text_rect.end.x,
			"Compact stats must sit immediately above the small text within the card width"):
		return false
	if not assert_test_equal([display.power_label.text, display.toughness_label.text], ["2", "5"],
			"Compact stats must display the creature's independent power and toughness"):
		return false
	data.power = 12
	data.toughness = 7
	data.dirty_data.emit()
	await test_runner.get_tree().process_frame
	if not assert_test_equal([display.power_label.text, display.toughness_label.text], ["12", "7"],
			"Compact hand stats must update when power and toughness change"):
		return false
	if not assert_test_true(display.power_label.get_rect().end.x <= display.stat_separator.position.x
			and display.stat_separator.get_rect().end.x <= display.toughness_label.position.x
			and is_equal_approx(display.power_background.get_rect().end.y, text_rect.position.y),
			"Updated multi-digit stats must not overlap or move into the rules text"):
		return false
	data.text_box_small = ""
	data.dirty_data.emit()
	await test_runner.get_tree().process_frame
	if not assert_test_true(display.power_background.visible and not display.small_text_background.visible
			and is_equal_approx(display.power_background.get_rect().end.y, text_rect.position.y),
			"Compact creature stats must remain visible above the text area without small text"):
		return false
	data.text_box_small = "Small rules text"
	data.dirty_data.emit()
	await card.getAnimator().lift_and_scale().wait()
	if not assert_test_true(not card.is_small and not display.power_background.visible
			and card.stats_badge.visible and card.power_value.text == "12" and card.life_value.text == "7",
			"Expanded hand creatures must retain the external stats badge without embedded duplication"):
		return false
	await card.getAnimator().go_to_rest().wait()
	await game.execute_move_card(data, GameZone.e.LOCATION_1_PLAYER_CAMP)
	if not assert_test_true(card.is_small and not display.power_background.visible
			and not display.small_text_background.visible and card.stats_badge.visible
			and card.power_value.text == "12" and card.life_value.text == "7",
			"Compact battlefield creatures must retain external stats and hide embedded stats and text"):
		return false
	await game.execute_move_card(data, GameZone.e.HAND_PLAYER)
	if not assert_test_true(card.is_small and display.power_background.visible and not card.stats_badge.visible
			and display.power_label.text == "12" and display.toughness_label.text == "7",
			"Returning to the compact hand must restore the embedded current stats"):
		return false
	var standalone: Card2D = preload("res://Shared/scenes/Card2D.tscn").instantiate()
	game.add_child(standalone)
	standalone.set_card(data)
	if not assert_test_true(standalone.power_background.visible and standalone.cost_background.visible
			and standalone.power_background.position.is_equal_approx(standalone._power_default_position)
			and standalone.power_label.text == "12" and standalone.toughness_label.text == "7",
			"Standalone full-size cards must retain their normal embedded cost and stats layout"):
		return false
	var spell_template := CardData.new()
	spell_template.cardName = "Compact noncreature fixture"
	spell_template.addType(CardData.CardType.SPELL)
	spell_template.text_box_small = "Small spell text"
	var spell: CardData = game.createCardData(spell_template, GameZone.e.HAND_PLAYER, true)
	var spell_view: Card = game.game_view.get_card_view(spell)
	await _wait_for_formation_preview()
	return assert_test_true(spell_view.is_small and spell_view.card_2d.small_text_background.visible
			and not spell_view.card_2d.power_background.visible and not spell_view.stats_badge.visible,
			"Compact noncreature spells must show small text without creature stats")

func test_paid_x_stats_display_current_values_after_return_to_hand() -> bool:
	var template: CardData = CardLoaderAL.parse_card_data(
		"Name:Displayed X fixture\nManaCost:X\nTypes:Creature\nPower:2X\nToughness:3X")
	if not assert_test_not_null(template, "The displayed X fixture must parse"):
		return false
	var data: CardData = game.createCardData(template, GameZone.e.HAND_PLAYER, true)
	await _wait_for_formation_preview()
	var card: Card = game.game_view.get_card_view(data)
	if not assert_test_equal([card.card_2d.power_label.text, card.card_2d.toughness_label.text],
			["0", "0"], "An unplayed X card displays its zero current stats"):
		return false
	game.runtime.data.player_gold.value = 5
	var selections := MatchSelections.CardPlaySelections.new()
	selections.x_value = 2
	if not assert_test_true(await game.runtime.tryPlayCard(data, GameZone.e.LOCATION_1_PLAYER_CAMP, selections),
			"The X card must be played before testing its retained stats"):
		return false
	await game.execute_move_card(data, GameZone.e.HAND_PLAYER)
	await _wait_for_formation_preview()
	card = game.game_view.get_card_view(data)
	if not assert_test_not_null(card, "The returned card must have a hand view"):
		return false
	return assert_test_equal([card.card_2d.power_label.text, card.card_2d.toughness_label.text],
		["4", "6"], "The returned card displays its retained paid-X modifiers")

func test_card_text_minimum_font_setting_applies_to_full_views() -> bool:
	var setting: String = Card2D.MINIMUM_TEXT_FONT_SIZE_SETTING
	var original: Variant = ProjectSettings.get_setting(setting)
	ProjectSettings.set_setting(setting, 52)
	var template: CardData = CardLoaderAL.parse_card_data(
		"Name:Font fixture\nTypes:Creature\nPower:1\nToughness:1\nCardText:" +
		"Long rules text with enough content to need scrolling. ".repeat(20))
	var data: CardData = game.runtime.createCardData(template, GameZone.e.HAND_PLAYER, true)
	var card: Card = game.game_view.get_card_view(data)
	var standalone: Card2D = preload("res://Shared/scenes/Card2D.tscn").instantiate()
	game.add_child(standalone)
	standalone.set_card(data)
	ProjectSettings.set_setting(setting, original)
	await game.get_tree().process_frame
	await game.get_tree().process_frame
	if not assert_test_equal([
			card.card_2d.text_label.get_theme_font_size("normal_font_size"),
			standalone.text_label.get_theme_font_size("normal_font_size")],
			[52, 52], "Configured full-card text size must apply to 3D and standalone views"):
		return false
	var scrollbar: VScrollBar = standalone.text_label.get_v_scroll_bar()
	return assert_test_true(standalone.text_label.scroll_active and scrollbar.max_value > scrollbar.page,
			"Long full-card text must remain scrollable at the configured size")

func test_card_badges_follow_stats_zones_and_face_visibility() -> bool:
	var data: CardData = createCardFromName("Goblin", GameZone.e.HAND_PLAYER)
	var card: Card = game.game_view.get_card_view(data)
	data.goldCost = 12
	data.dirty_data.emit()
	if not assert_test_equal(card.cost_value.text, "12", "Cost badge must update when costs change"):
		return false
	data.power = 8
	data.toughness = 8
	await game.execute_move_card(data, GameZone.e.LOCATION_1_PLAYER_CAMP)
	data.receiveDamage(3)
	if not assert_test_true(card.stats_badge.visible and not card.cost_badge.visible and card.power_value.text == "8" and card.life_value.text == "5", "Camp creatures must show power and remaining life instead of cost"):
		return false
	data.heal(1)
	if not assert_test_equal(card.life_value.text, "6", "Healing must update the life badge"):
		return false
	await game.execute_move_card(data, GameZone.e.COMBAT_PLAYER_1)
	if not assert_test_true(card.stats_badge.visible and card.power_value.text == "8" and card.life_value.text == "6", "Frontline creatures must retain their current life display"):
		return false
	card.setFlip(false)
	if not assert_test_false(card.cost_badge.visible or card.stats_badge.visible, "Face-down cards must never leak cost or creature stats"):
		return false
	card.setFlip(true)
	await game.execute_move_card(data, GameZone.e.HAND_PLAYER)
	if not assert_test_true(card.cost_badge.visible and not card.stats_badge.visible, "Returning to the compact hand must restore cost-only badges"):
		return false
	return true

func test_card_badges_opponent_creatures_and_noncreatures() -> bool:
	var data: CardData = createCardFromName("Goblin", GameZone.e.LOCATION_2_OPPONENT_CAMP, false)
	var card: Card = game.game_view.get_card_view(data)
	card.setFlip(true)
	if not assert_test_true(card.stats_badge.visible and not card.cost_badge.visible, "Opponent Camp creatures must have the same stat badges"):
		return false
	await game.execute_move_card(data, GameZone.e.COMBAT_OPPONENT_2)
	if not assert_test_true(card.stats_badge.visible, "Opponent frontline creatures must retain their stat badges"):
		return false
	data._types.assign([CardData.CardType.RELIC])
	data.dirty_data.emit()
	if not assert_test_false(card.stats_badge.visible, "Noncreatures must not receive creature life badges"):
		return false
	card.setFlip(false)
	data.current_zone = GameZone.e.HAND_AGGRO
	return assert_test_false(card.cost_badge.visible or card.stats_badge.visible, "Face-down opponent hands must not reveal badges")

func test_art_fallback_and_replacement() -> bool:
	var data := CardData.new()
	var display: Card2D = preload("res://Shared/scenes/Card2D.tscn").instantiate()
	game.add_child(display)
	display.set_card(data)
	var fallback: Texture2D = preload("res://icon.svg")
	if not assert_test_true(data.getArt() == fallback and display.card_art.texture == fallback and display.art_fade_tween == null, "Missing art must display the default Godot image immediately"):
		return false
	display.update_display()
	if not assert_test_null(display.art_fade_tween, "Refreshing default art must not start a fade"):
		return false
	var artwork: Texture2D = CardLoaderAL.load_card_art("Punglynd Child grownup")
	data.cardArt = artwork
	display.update_display()
	if not assert_test_true(data.getArt() == artwork and display.card_art.texture == artwork and display._previous_art.texture == fallback, "Assigned art must crossfade from the fallback"):
		return false
	display.art_fade_tween.pause()
	display.art_fade_tween.custom_step(0.301)
	data.cardArt = null
	display.update_display()
	if not assert_test_true(display.card_art.texture == fallback and display._previous_art.texture == artwork, "Removing assigned art must crossfade back to the fallback"):
		return false
	display.art_fade_tween.pause()
	display.art_fade_tween.custom_step(0.301)
	var replacement := CardData.new()
	replacement.cardArt = artwork
	display.set_card(replacement)
	display.set_card(data)
	return assert_test_true(display.card_art.texture == fallback and display.art_fade_tween == null, "Rebinding to an artless card must restore the fallback immediately")

func test_art_change_crossfades_for_point_three_seconds() -> bool:
	var child: CardData = createCardFromName("Punglynd Child", GameZone.e.LOCATION_1_PLAYER_CAMP)
	var card: Card = game.game_view.get_card_view(child)
	var display: Card2D = card.card_2d
	var original: Texture2D = child.cardArt
	var changed: Texture2D = CardLoaderAL.load_card_art("Punglynd Child grownup")
	child.cardArt = changed
	child.dirty_data.emit()
	var fade: Tween = display.art_fade_tween
	if not assert_test_not_null(fade, "Changing an existing card's artwork must start a crossfade"):
		return false
	fade.pause()
	fade.set_speed_scale(1.0)
	if not assert_test_true(display._previous_art.texture == original and display.card_art.texture == changed, "The fade must retain both old and new artwork"):
		return false
	if not assert_test_true(display._previous_art.self_modulate.a == 1.0 and display.card_art.self_modulate.a == 0.0, "The fade must start with only the old art visible"):
		return false
	card.updateDisplay()
	if not assert_test_equal(display.art_fade_tween, fade, "Unrelated refreshes must not restart the fade"):
		return false
	fade.custom_step(0.15)
	if not assert_test_true(is_equal_approx(display.card_art.self_modulate.a, 0.5) and is_equal_approx(display._previous_art.self_modulate.a, 0.5), "Both images must be half visible after 0.15 seconds"):
		return false
	if not assert_test_true(card._texture_redraw_pending or card.sub_viewport.render_target_update_mode == SubViewport.UPDATE_ONCE, "Crossfade frames must invalidate the cached 3D card texture"):
		return false
	fade.custom_step(0.151)
	if not assert_test_true(display._previous_art == null and display.art_fade_tween == null and display.card_art.self_modulate.a == 1.0, "The fade must finish at 0.3 seconds and remove its old-art layer"):
		return false
	child.cardArt = original
	child.dirty_data.emit()
	var replacement := CardData.new()
	replacement.cardArt = changed
	display.set_card(replacement)
	return assert_test_true(display.art_fade_tween == null and display._previous_art == null and display.card_art.texture == changed, "Rebinding a display must clear any previous card's transition")

func test_compact_art_crops_and_crossfades() -> bool:
	var data: CardData = createCardFromName("Punglynd Childbearer", GameZone.e.HAND_PLAYER)
	var card: Card = game.game_view.get_card_view(data)
	await _wait_for_formation_preview()
	var display: Card2D = card.card_2d
	var childbearer: Texture2D = CardLoaderAL.load_card_art("Punglynd Childbearer")
	var bolt: Texture2D = CardLoaderAL.load_card_art("bolt")
	if not assert_test_true(childbearer != null and bolt != null
			and display.compact_card_art.texture == childbearer,
			"Compact artwork must use the actual card image"):
		return false
	data.cardArt = bolt
	data.dirty_data.emit()
	var fade: Tween = display.art_fade_tween
	if not assert_test_not_null(fade, "Compact artwork changes must crossfade"):
		return false
	fade.pause()
	if not assert_test_true(display.compact_card_art.texture == bolt and display._previous_art.texture == childbearer
			and display._previous_art.get_rect().is_equal_approx(display.compact_card_art.get_rect())
			and display._previous_art.stretch_mode == TextureRect.STRETCH_KEEP_ASPECT_COVERED,
			"Both compact artworks must use the same aspect-preserving cropped layout"):
		return false
	card.getAnimator().make_big()
	await game.get_tree().process_frame
	if not assert_test_true(display._previous_art.get_rect().is_equal_approx(display.card_art.get_rect())
			and display.card_art.visible and not display.compact_card_art.visible,
			"An active crossfade must follow the full-size artwork layout"):
		return false
	card.getAnimator().make_small()
	await game.get_tree().process_frame
	return assert_test_true(display._previous_art.get_rect().is_equal_approx(display.compact_card_art.get_rect())
			and display.compact_card_art.visible and not display.card_art.visible,
			"An active crossfade must return to the compact artwork layout")

func test_child_growup_updates_live_artwork_and_popup() -> bool:
	var child: CardData = createCardFromName("Punglynd Child", GameZone.e.COMBAT_PLAYER_1)
	var other: CardData = createCardFromName("Punglynd Child", GameZone.e.LOCATION_2_PLAYER_CAMP)
	var view: Card = game.game_view.get_card_view(child)
	var popup: CardPopupManager = game.player_control.card_popup_manager
	view.setFlip(true)
	popup.show_card_popup(view)
	if not assert_test_false(popup._popup_card_is_hidden(), "The inspected child must be face-up before combat"):
		return false
	var original_art: Texture2D = other.cardArt
	await game.resolve_combat_for_zone(GameZone.e.COMBAT_PLAYER_1)
	var grownup_art: Texture2D = CardLoaderAL.load_card_art("Punglynd Child grownup")
	if not assert_test_equal(view.card_2d.card_art.texture, grownup_art, "The existing 3D card texture must refresh after growth"):
		return false
	if not assert_test_equal(popup.card_in_popup.card_art.texture, grownup_art,
			"An already open inspection popup must refresh its artwork: popup=%s expected=%s hidden=%s face_up=%s" % [
				popup.card_in_popup.card_art.texture, grownup_art,
				popup._popup_card_is_hidden(), view.is_display_face_up()]):
		return false
	if not assert_test_equal(game.game_view.get_card_view(other).card_2d.card_art.texture, original_art, "Changing one token must not mutate another token's artwork"):
		return false
	await game.execute_move_card(child, GameZone.e.HAND_PLAYER)
	if not assert_test_equal(view.card_2d.card_art.texture, grownup_art, "The artwork change must survive zone changes"):
		return false
	popup.hide_popup()
	return assert_test_equal(child.cardName, "Punglynd Child", "An artwork change must preserve card identity")

func test_drengr_dynamic_power_display_tracks_allies() -> bool:
	var drengr: CardData = createCardFromName("Punglynd Drengr", GameZone.e.COMBAT_PLAYER_1)
	var ally: CardData = createCardFromName("Punglynd Merchant", GameZone.e.LOCATION_1_PLAYER_CAMP)
	createCardFromName("Goblin", GameZone.e.LOCATION_1_OPPONENT_CAMP, false)
	createCardFromName("Goblin", GameZone.e.LOCATION_1_OPPONENT_CAMP, false)
	var view: Card = game.game_view.get_card_view(drengr)
	if not assert_test_equal([view.power_value.text, view.life_value.text], ["3", "3"], "Unaccompanied Drengr must display printed stats"):
		return false
	await game.declare_attackers_for_zone(GameZone.e.COMBAT_PLAYER_1)
	var joined: Array[bool] = []
	_move_card_for_batch_test(ally, GameZone.e.COMBAT_PLAYER_1, joined)
	await _wait_for_combat_slot_indicators()
	var join_indicator: CombatSlotIndicator
	for indicator: CombatSlotIndicator in game.prompts.combat_slot_indicators:
		if indicator.column == 1:
			join_indicator = indicator
			break
	if not assert_test_not_null(join_indicator, "The ally must be able to join next to Drengr"):
		return false
	game.player_control.leftClick.emit(join_indicator)
	for attempt: int in range(120):
		if not joined.is_empty():
			break
		await game.get_tree().process_frame
	if not assert_test_equal(joined, [true], "The ally must join the active combat"):
		return false
	if not assert_test_equal([view.power_value.text, view.life_value.text], ["4", "3"], "Advancing an ally must update displayed power without changing life"):
		return false
	await game.execute_move_card(ally, GameZone.e.LOCATION_1_PLAYER_CAMP)
	return assert_test_equal([view.power_value.text, view.life_value.text], ["3", "3"], "Retreating an ally must remove the displayed bonus")

func test_independent_power_toughness_display_and_bonuses() -> bool:
	var template: CardData = CardLoaderAL.parse_card_data("Name:Display stats\nTypes:Creature\nPower:2\nToughness:5")
	var data: CardData = game.createCardData(template, GameZone.e.LOCATION_1_PLAYER_CAMP, true)
	var card: Card = game.game_view.get_card_view(data)
	var standalone: Card2D = preload("res://Shared/scenes/Card2D.tscn").instantiate()
	game.add_child(standalone)
	standalone.set_card(data)
	if not assert_test_equal(CardFilter.select("Toughness.5+MinToughness.4+MaxToughness.6", [card.cardData]), [card.cardData], "Filtering the displayed card must support toughness criteria"):
		return false
	if not assert_test_equal([card.power_value.text, card.life_value.text, standalone.power_label.text, standalone.toughness_label.text], ["2", "5", "2", "5"], "Displays must use power and toughness independently"):
		return false
	await EffectFactory.execute_effect(EffectType.Type.PUMP, {"Targets": [data], "ToughnessBonus": 2, "Duration": "EndOfTurn"}, data, game)
	standalone.update_display()
	if not assert_test_equal([card.power_value.text, card.life_value.text, standalone.toughness_label.text], ["2", "7", "7"], "Toughness bonuses must automatically update life without changing power"):
		return false
	if not assert_test_equal(standalone.toughness_label.get_theme_color("font_color"), Color.GREEN, "Increased toughness must have its own green stat color"):
		return false
	data.receiveDamage(3)
	if not assert_test_equal(card.life_value.text, "4", "Remaining life must use effective toughness minus marked damage"):
		return false
	await EffectFactory.execute_effect(EffectType.Type.PUMP, {"Targets": [data], "PowerBonus": 10, "Duration": "EndOfTurn"}, data, game)
	standalone.update_display()
	if not assert_test_equal([card.power_value.text, card.life_value.text], ["12", "4"], "Power bonuses must not silently increase remaining life"):
		return false
	if not assert_test_true(standalone.power_label.get_rect().end.x <= standalone.stat_separator.position.x and standalone.stat_separator.get_rect().end.x <= standalone.toughness_label.position.x, "Multi-digit power and toughness labels must not overlap"):
		return false
	return assert_test_true(card.power_value.modulate == Color.GREEN and card.life_value.modulate == Color.RED, "Power and damaged life must keep independent colors")

func test_modified_stat_colors_in_2d_and_3d() -> bool:
	var template := CardData.new()
	template.cardName = "Stat color fixture"
	template.addType(CardData.CardType.CREATURE)
	template.goldCost = 3
	template._power = 5
	template._toughness = 5
	var data: CardData = game.createCardData(template, GameZone.e.LOCATION_1_PLAYER_CAMP, true)
	var card: Card = game.game_view.get_card_view(data)
	var standalone: Card2D = preload("res://Shared/scenes/Card2D.tscn").instantiate()
	game.add_child(standalone)
	standalone.set_card(data)
	for difference: int in [-1, 1, 0]:
		data.goldCost = 3 + difference
		data.power = 5 + difference
		data.toughness = 5 + difference
		data.dirty_data.emit()
		standalone.update_display()
		var changed_color: Color = Color.RED if difference < 0 else Color.GREEN
		var expected_2d: Color = Color.WHITE if difference == 0 else changed_color
		var cost_color: Color = Color.GREEN if difference < 0 else Color.RED
		if not assert_test_equal(standalone.cost_label.get_theme_color("font_color"), Color.BLACK if difference == 0 else cost_color, "2D costs must be green when reduced, red when increased, and neutral when unchanged"):
			return false
		if not assert_test_equal(standalone.power_label.get_theme_color("font_color"), expected_2d, "2D power must compare against original power and restore its neutral color"):
			return false
		if not assert_test_equal(card.cost_value.modulate, Color(0.12, 0.08, 0.02) if difference == 0 else cost_color, "3D costs must be green when reduced and red when increased"):
			return false
		if not assert_test_equal(card.power_value.modulate, Color.WHITE if difference == 0 else changed_color, "3D power must compare against original power independently of life"):
			return false
		if not assert_test_equal(card.life_value.modulate, Color.WHITE, "Full life must remain neutral relative to current power, including with buffs and debuffs"):
			return false
	CardModifier.modify_card(data, "power_boost", {"amount": 2}, "EndOfTurn")
	data.receiveDamage(1)
	if not assert_test_true(card.power_value.modulate == Color.GREEN and card.life_value.modulate == Color.RED, "Buffed power and damaged life must have independent colors"):
		return false
	data.heal(1)
	if not assert_test_equal(card.life_value.modulate, Color.WHITE, "Healing to current maximum life must restore neutral color"):
		return false
	data._types.assign([CardData.CardType.RELIC])
	data._subtypes.assign(["Artifact"])
	data.durability = data.get_original_stat("durability") - 1
	standalone.update_display()
	if not assert_test_equal(standalone.power_label.get_theme_color("font_color"), Color.RED, "Artifact durability must compare against its original value"):
		return false
	data.addType(CardData.CardType.CREATURE)
	standalone.update_display()
	return assert_test_true(card.power_value.text == str(data.power)
			and card.life_value.text == str(data.get_remaining_life()) + " D" + str(data.durability)
			and standalone.power_label.text == str(data.power)
			and standalone.toughness_label.text == str(data.toughness) + " D" + str(data.durability),
			"Artifact creatures must display both combat stats and durability")

func test_card_badges_preserve_standalone_2d_display() -> bool:
	var data: CardData = createCardFromName("Goblin", GameZone.e.HAND_PLAYER)
	var standalone: Card2D = preload("res://Shared/scenes/Card2D.tscn").instantiate()
	game.add_child(standalone)
	standalone.set_card(data)
	if not assert_test_true(standalone.power_background is ColorRect
			and (standalone.power_background as ColorRect).color == Color(0.28, 0.08, 0.07, 1)
			and standalone.power_label.get_theme_color("font_color") == Color.WHITE
			and standalone.toughness_label.get_theme_color("font_color") == Color.WHITE
			and standalone.stat_separator.visible,
			"Standalone stats must use a red rectangle with white power and toughness"):
		return false
	return assert_test_true(standalone.cost_background.visible and standalone.power_background.visible, "Album, picker and popup 2D cards must retain their embedded cost and power")

func test_combat_buffer_compiles_reciprocal_and_giant_hits_into_clashes() -> bool:
	var giant := CardData.new()
	var first := CardData.new()
	var second := CardData.new()
	var unrelated := CardData.new()
	var other := CardData.new()
	var clashes: Array[Array] = game.game_view._compile_combat_clashes([
		{"source": giant, "target": first}, {"source": first, "target": giant},
		{"source": second, "target": giant}, {"source": giant, "target": second},
		{"source": unrelated, "target": other}
	])
	if not assert_test_equal(clashes.size(), 2, "Reciprocal and overlapping hits must form one clash, separate from unrelated fighters"):
		return false
	if not assert_test_equal(clashes[0].size(), 3, "A giant and both facing creatures must animate once each"):
		return false
	for participant: CardData in [giant, first, second]:
		if not assert_test_true(participant in clashes[0], "Every connected fighter must belong to the same clash"):
			return false
	return true

func _finish_combat_presentation(results: Array[bool]) -> void:
	await game.game_view.on_combat_finished()
	results.append(true)

func _resolve_buffered_combat(results: Array[bool]) -> void:
	await game.resolveCombatInZone(GameZone.e.COMBAT_PLAYER_1)
	results.append(true)

func test_floating_text_does_not_block_events_combat_or_commands() -> bool:
	var source: CardData = createCardFromName("Goblin", GameZone.e.LOCATION_1_PLAYER_CAMP)
	await game.get_tree().create_timer(0.1).timeout
	var ability := ActivatedAbility.new(source, EffectType.Type.ADD_GOLD)
	ability.effect_parameters = {"Amount": 1}
	source.activated_abilities.append(ability)
	var view: GameView = game.game_view
	var before: Array[Tween] = game.get_tree().get_processed_tweens()
	for type: EffectType.Type in [EffectType.Type.DEAL_DAMAGE, EffectType.Type.HEAL,
			EffectType.Type.PUMP, EffectType.Type.SWITCH_POSITIONS]:
		view.queue_resolved_event({
			"event_type": type, "success": true,
			"data": {"presentation": {"position": Vector3.ZERO, "text": "Feedback", "color": Color.WHITE}}
		})
	var flushed: Array[bool] = []
	_flush_events_and_record(flushed)
	view.begin_combat()
	game.runtime.apply_location_damage(0, 1, true)
	var finished: Array[bool] = []
	_finish_combat_presentation(finished)
	var floating: Array[Tween] = []
	for tween: Tween in game.get_tree().get_processed_tweens():
		if tween not in before:
			tween.pause()
			floating.append(tween)
	var feedback_labels: int = 0
	for child: Node in game.get_children():
		if child is Label3D and (child.text == "Feedback" or child.text == "-1 Location Life"):
			feedback_labels += 1
	if not assert_test_equal(feedback_labels, 5, "Every floating-text event, including location damage, must create its visible label"):
		return false
	if not assert_test_true(floating.size() >= feedback_labels, "Every feedback label must have a live animation"):
		return false
	if not assert_test_equal([flushed, finished], [[true], [true]], "Event flush and combat completion must return before floating text finishes"):
		return false
	if not assert_test_false(view.has_blocking_presentation() or view._presenting_events, "Floating text must not retain gameplay presentation ownership"):
		return false
	# Direct location damage requests state checks; normal event resolution drains them.
	await game.runtime.resolve_queue()
	var gold: int = game.game_data.player_gold.value
	var command: PlayerCommand = game.submit_player_activation(source, ability)
	for attempt: int in range(10):
		if command.status not in [PlayerCommand.Status.QUEUED, PlayerCommand.Status.EXECUTING]:
			break
		await game.get_tree().process_frame
	if not assert_test_equal(command.status, PlayerCommand.Status.COMPLETED, "Player commands must execute while floating text remains paused"):
		return false
	if not assert_test_equal(game.game_data.player_gold.value, gold + 1, "The command must actually apply its gameplay effect"):
		return false
	for tween: Tween in floating:
		if not assert_test_true(tween.is_valid(), "Commands must complete while cosmetic tweens still exist"):
			return false
		tween.play()
	return true

func _flush_events_and_record(results: Array[bool]) -> void:
	await game.game_view.flush_resolved_events()
	results.append(true)

func test_lethal_combat_presents_before_deaths_and_camp_returns() -> bool:
	var attacker: CardData = createCardFromName("Goblin", GameZone.e.COMBAT_PLAYER_1)
	var defender: CardData = createCardFromName("Goblin", GameZone.e.COMBAT_OPPONENT_1, false)
	var results: Array[bool] = []
	_resolve_buffered_combat(results)
	for attempt: int in range(60):
		var animator: CardAnimator = game.game_view.get_card_view(attacker).getAnimator()
		if animator._current_animation_name == "animate_combat_strike":
			break
		await game.get_tree().create_timer(0.01).timeout
	if not assert_test_equal(game.game_view.get_card_view(attacker).getAnimator()._current_animation_name, "animate_combat_strike", "Combat must play its buffered strike before removing lethal fighters"):
		return false
	if not assert_test_equal(game.game_view.get_card_view(defender).getAnimator()._current_animation_name, "animate_combat_strike", "Both lethal fighters must strike in the same clash"):
		return false
	if not assert_test_equal(game.game_data.get_card_zone(attacker), GameZone.e.BATTLEFIELD_PLAYER_1, "Attacker must remain in combat during playback"):
		return false
	if not assert_test_equal(game.game_data.get_card_zone(defender), GameZone.e.BATTLEFIELD_OPPONENT_1, "Defender must remain in combat during playback"):
		return false
	for attempt: int in range(100):
		if not results.is_empty():
			break
		await game.get_tree().create_timer(0.05).timeout
	if not assert_test_equal(results, [true], "Combat must finish after presenting the clash"):
		return false
	if not assert_test_equal(game.game_data.get_card_zone(attacker), GameZone.e.GRAVEYARD_PLAYER, "Lethal attacker must die after playback"):
		return false
	return assert_test_equal(game.game_data.get_card_zone(defender), GameZone.e.GRAVEYARD_OPPONENT, "Lethal defender must die after playback")

func test_combat_buffer_defers_damage_and_plays_both_strikes_once() -> bool:
	var attacker: CardData = createCardFromName("Goblin", GameZone.e.LOCATION_1_PLAYER_CAMP)
	var defender: CardData = createCardFromName("Goblin", GameZone.e.LOCATION_1_OPPONENT_CAMP)
	var view: GameView = game.game_view
	view.begin_combat()
	view.record_combat_hit(attacker, defender)
	view.record_combat_hit(defender, attacker)
	view.queue_resolved_event({
		"event_type": EffectType.Type.DEAL_DAMAGE, "success": true, "source": attacker,
		"data": {"target": defender, "combat_damage": true, "presentation": {
			"position": game.game_view.get_card_view(defender).global_position, "text": "-1", "color": Color.RED
		}}
	})
	await view.flush_resolved_events()
	if not assert_test_equal(view._combat_presentations.size(), 1, "Normal queue flushes cannot show combat damage early"):
		return false
	var results: Array[bool] = []
	_finish_combat_presentation(results)
	var attack: CardAnimator.Playback = game.game_view.get_card_view(attacker).getAnimator().current_animation
	var defend: CardAnimator.Playback = game.game_view.get_card_view(defender).getAnimator().current_animation
	if not assert_test_not_null(attack, "The attacker must animate when combat finishes"):
		return false
	if not assert_test_not_null(defend, "The defender must animate concurrently, not in a second exchange"):
		return false
	if not assert_test_true(results.is_empty(), "Finishing combat must await presentation"):
		return false
	for attempt: int in range(60):
		if not results.is_empty():
			break
		await game.get_tree().create_timer(0.05).timeout
	if not assert_test_true(attack.status == CardAnimator.Playback.Status.COMPLETED and defend.status == CardAnimator.Playback.Status.COMPLETED, "Both strikes must finish without replacing each other's animations"):
		return false
	if not assert_test_equal(results, [true], "Combat presentation must settle once"):
		return false
	return assert_test_true(view._combat_hits.is_empty() and view._combat_presentations.is_empty(), "Finished combat must clear its buffer")

func test_combat_life_display_waits_for_strike_but_effect_damage_is_immediate() -> bool:
	var attacker: CardData = createCardFromName("Goblin", GameZone.e.COMBAT_PLAYER_1)
	var defender: CardData = createCardFromName("Goblin", GameZone.e.COMBAT_OPPONENT_1, false)
	defender.power = 10
	defender.toughness = 10
	defender.dirty_data.emit()
	var card: Card = game.game_view.get_card_view(defender)
	var view: GameView = game.game_view
	view.begin_combat()
	view.record_combat_hit(attacker, defender)
	await EffectFactory.execute_effect(EffectType.Type.DEAL_DAMAGE, {
		"Targets": [defender], "NumDamage": 3, "Cause": "Combat"
	}, attacker, game)
	if not assert_test_equal(defender.damage, 3, "Combat damage must immediately reach the authoritative model"):
		return false
	if not assert_test_true(card.life_value.text == "10" and card.life_value.modulate == Color.WHITE, "Life and its damage color must not reveal combat damage before the strike"):
		return false
	await EffectFactory.execute_effect(EffectType.Type.DEAL_DAMAGE, {
		"Targets": [defender], "NumDamage": 1, "Cause": "Effect"
	}, attacker, game)
	if not assert_test_equal(card.life_value.text, "9", "Non-combat damage must still display immediately during combat collection"):
		return false
	card.updateDisplay()
	if not assert_test_equal(card.life_value.text, "9", "Unrelated display refreshes must not expose pending combat damage"):
		return false
	var completed: Array[bool] = []
	_finish_combat_presentation(completed)
	var animation: CardAnimator.Playback = game.game_view.get_card_view(attacker).getAnimator().current_animation
	if not assert_test_not_null(animation, "The regression must observe an actual strike animation"):
		return false
	if not assert_test_true(await animation.wait_until_configured(),
			"Strike playback must be configured before its tween is inspected"):
		return false
	if not assert_test_not_null(animation.tween, "Configured strike playback must expose its tween"):
		return false
	animation.tween.pause()
	if not assert_test_true(completed.is_empty() and card.life_value.text == "9", "Pending damage must remain hidden while the strike is unfinished"):
		return false
	animation.tween.play()
	await animation.wait()
	for attempt: int in range(60):
		if not completed.is_empty():
			break
		await game.get_tree().process_frame
	if not assert_test_equal(completed, [true], "Strike presentation must finish normally"):
		return false
	if not assert_test_true(card.life_value.text == "6" and card.life_value.modulate == Color.RED, "After the strike, displayed life must include combat damage and show its damage color"):
		return false
	return assert_test_true(card.pending_combat_damage == 0 and view._deferred_combat_damage.is_empty(), "Completed presentation must clear deferred damage")

func test_cancelled_combat_clears_pending_life_display() -> bool:
	var attacker: CardData = createCardFromName("Goblin", GameZone.e.COMBAT_PLAYER_1)
	var defender: CardData = createCardFromName("Goblin", GameZone.e.COMBAT_OPPONENT_1, false)
	defender.power = 10
	defender.toughness = 10
	var view: GameView = game.game_view
	view.begin_combat()
	view.record_combat_hit(attacker, defender)
	await EffectFactory.execute_effect(EffectType.Type.DEAL_DAMAGE, {
		"Targets": [defender], "NumDamage": 2, "Cause": "Combat"
	}, attacker, game)
	game.interactions.shutdown()
	await view.on_combat_finished()
	var card: Card = view.get_card_view(defender)
	return assert_test_true(card.pending_combat_damage == 0 and card.life_value.text == "8" and view._deferred_combat_damage.is_empty(), "Cancelled playback must clear deferred display state without reverting applied model damage")

func test_combat_strike_meets_between_cards_without_moving_layout() -> bool:
	var attacker_data: CardData = createCardFromName("Goblin", GameZone.e.LOCATION_1_PLAYER_CAMP)
	var defender_data: CardData = createCardFromName("Goblin", GameZone.e.LOCATION_1_OPPONENT_CAMP)
	var attacker: Card = game.game_view.get_card_view(attacker_data)
	var defender: Card = game.game_view.get_card_view(defender_data)
	await game.get_tree().process_frame
	attacker.getAnimator().cancel_animation()
	defender.getAnimator().cancel_animation()
	attacker.global_position = Vector3(1, 0.1, 1)
	defender.global_position = Vector3(1, 0.1, -1)
	attacker.card_representation.position = Vector3.ZERO
	defender.card_representation.position = Vector3.ZERO
	var attacker_origin: Vector3 = attacker.global_position
	var defender_origin: Vector3 = defender.global_position
	var midpoint: Vector3 = attacker_origin.lerp(defender_origin, 0.5)
	var attack: CardAnimator.Playback = attacker.getAnimator().animate_combat_strike(defender)
	var defend: CardAnimator.Playback = defender.getAnimator().animate_combat_strike(attacker)
	for playback: CardAnimator.Playback in [attack, defend]:
		if not assert_test_true(await playback.wait_until_configured(),
				"Strike playback must be configured before its tween is inspected"):
			return false
		if not assert_test_not_null(playback.tween, "Configured strike playback must expose its tween"):
			return false
		playback.tween.pause()
		playback.tween.set_speed_scale(1.0)
		playback.tween.custom_step(0.3)
	if not assert_test_true(attacker.card_representation.global_position.is_equal_approx(midpoint), "Attacker must reach the midpoint, not leave the battlefield"):
		return false
	if not assert_test_true(defender.card_representation.global_position.is_equal_approx(midpoint), "Defender must meet the attacker"):
		return false
	if not assert_test_equal(attacker.global_position, attacker_origin, "Strike must preserve the attacker's layout anchor"):
		return false
	if not assert_test_equal(defender.global_position, defender_origin, "Strike must preserve the defender's layout anchor"):
		return false
	for playback: CardAnimator.Playback in [attack, defend]:
		playback.tween.custom_step(0.31)
		if not assert_test_true(await playback.wait(), "Strike playback must complete"):
			return false
	if not assert_test_true(attacker.card_representation.position.is_zero_approx(), "Attacker must return to its slot"):
		return false
	return assert_test_true(defender.card_representation.position.is_zero_approx(), "Defender must return to its slot")

func _verify_unblocked_strike(player_side: bool, cancel: bool) -> bool:
	var zone: GameZone.e = GameZone.combat_zone_for(0, player_side)
	var data: CardData = createCardFromName("Goblin", zone, player_side)
	var card: Card = game.game_view.get_card_view(data)
	await game.get_tree().process_frame
	var animator: CardAnimator = card.getAnimator()
	animator.cancel_animation()
	card.card_representation.position = Vector3.ZERO
	var origin: Vector3 = card.global_position
	var combat_zone: CombatZone = game.game_view.combat_zones[0]
	var own: GridContainer3D = combat_zone.ally_side if player_side else combat_zone.opponent_side
	var opposite: GridContainer3D = combat_zone.opponent_side if player_side else combat_zone.ally_side
	var expected: Vector3 = origin + (opposite.global_position - own.global_position) * 0.5
	var paused: Array[CardAnimator.Playback] = []
	animator.gameplay_started.connect(func(playback: CardAnimator.Playback) -> void:
		if animator._current_animation_name == "animate_combat_strike":
			playback.tween.set_speed_scale(1.0)
			playback.tween.pause()
			paused.append(playback))
	var location: CombatLocationData = game.game_data.get_combat_location(0)
	var life_before: int = location.opponent_life.value if player_side else location.player_life.value
	var done: Array[bool] = []
	_resolve_buffered_combat(done)
	for _attempt: int in range(120):
		if not paused.is_empty():
			break
		await game.get_tree().process_frame
	if not assert_test_equal(paused.size(), 1, "An actual unblocked strike must start one animation"):
		return false
	var playback: CardAnimator.Playback = paused[0]
	if not assert_test_true(done.is_empty() and data.current_zone == GameZone.battlefield_zone_for(0, player_side),
			"Combat must await the direct strike while the creature remains on its battlefield"):
		return false
	if not assert_test_equal(location.opponent_life.value if player_side else location.player_life.value,
			life_before - data.power, "The unblocked hit must damage the opposing location"):
		return false
	playback.tween.custom_step(0.3)
	if not assert_test_true(card.card_representation.global_position.is_equal_approx(expected)
			and card.global_position.is_equal_approx(origin),
			"The direct strike must move forward toward the opposing side without moving the layout anchor"):
		return false
	if cancel:
		game.interactions.shutdown()
		for _attempt: int in range(120):
			if not done.is_empty():
				break
			await game.get_tree().process_frame
		return assert_test_true(done == [true] and playback.status == CardAnimator.Playback.Status.COMPLETED
				and not game.game_view.has_blocking_presentation() and not game.playerControlLock.isLocked(),
				"Shutdown must finish an unblocked strike and release its waiters")
	playback.tween.custom_step(0.31)
	for _attempt: int in range(120):
		if not done.is_empty():
			break
		await game.get_tree().process_frame
	return assert_test_true(done == [true] and playback.status == CardAnimator.Playback.Status.COMPLETED,
			"The unblocked strike and combat must finish normally")

func test_unblocked_player_strike_animates_toward_location() -> bool:
	return await _verify_unblocked_strike(true, false)

func test_unblocked_opponent_strike_animates_toward_location() -> bool:
	return await _verify_unblocked_strike(false, false)

func test_shutdown_cancels_unblocked_strike() -> bool:
	return await _verify_unblocked_strike(false, true)

func test_container_endpoints_extend_actual_move_durations() -> bool:
	var cases: Array[Dictionary] = [
		{"origin": GameZone.e.LOCATION_1_PLAYER_CAMP, "destination": GameZone.e.HAND_PLAYER, "duration": 0.5},
		{"origin": GameZone.e.LOCATION_1_PLAYER_CAMP, "destination": GameZone.e.GRAVEYARD_PLAYER, "duration": 0.8},
		{"origin": GameZone.e.GRAVEYARD_PLAYER, "destination": GameZone.e.HAND_PLAYER, "duration": 1.2},
		{"origin": GameZone.e.GRAVEYARD_PLAYER, "destination": GameZone.e.GRAVEYARD_OPPONENT, "duration": 1.6},
	]
	for scenario: Dictionary in cases:
		var origin: GameZone.e = scenario.origin
		var destination: GameZone.e = scenario.destination
		var data: CardData = createCardFromName("Goblin", origin)
		var card: Card = game.game_view._get_or_create_card_for_zone_move(data, origin)
		await game.get_tree().process_frame
		var animator: CardAnimator = card.getAnimator()
		animator.cancel_animation()
		var paused: Array[CardAnimator.Playback] = []
		animator.gameplay_started.connect(func(playback: CardAnimator.Playback) -> void:
			if animator._current_animation_name == "move_to_position":
				playback.tween.set_speed_scale(1.0)
				playback.tween.pause()
				paused.append(playback), CONNECT_ONE_SHOT)
		var done: Array[bool] = []
		_move_card_for_batch_test(data, destination, done)
		for _attempt: int in range(120):
			if not paused.is_empty():
				break
			await game.get_tree().process_frame
		if not assert_test_equal(paused.size(), 1, "The real move must start its visual playback"):
			return false
		paused[0].tween.custom_step(float(scenario.duration) - 0.01)
		if not assert_test_true(done.is_empty() and paused[0].status == CardAnimator.Playback.Status.RUNNING,
				"Movement must remain pending until its endpoint stages finish"):
			return false
		paused[0].tween.custom_step(0.02)
		for _attempt: int in range(120):
			if not done.is_empty():
				break
			await game.get_tree().process_frame
		if not assert_test_true(done == [true] and data.current_zone == destination
				and paused[0].status == CardAnimator.Playback.Status.COMPLETED,
				"Movement must complete at the expected endpoint-adjusted duration"):
			return false
	return true

func test_container_transfer_grows_pauses_travels_and_shrinks() -> bool:
	var data: CardData = _graveyard_view_creature("Container transfer fixture", GameZone.e.GRAVEYARD_PLAYER, true)
	data.is_facedown = true
	var card: Card = game.game_view._get_or_create_card_for_zone_move(data, GameZone.e.GRAVEYARD_PLAYER)
	var start: Vector3 = card.card_representation.global_position
	var destination: Vector3 = game.game_view.get_target_node_for_zone(GameZone.e.GRAVEYARD_OPPONENT).global_position
	var animator: CardAnimator = card.getAnimator()
	var paused: Array[CardAnimator.Playback] = []
	animator.gameplay_started.connect(func(playback: CardAnimator.Playback) -> void:
		playback.tween.set_speed_scale(1.0)
		playback.tween.pause()
		paused.append(playback), CONNECT_ONE_SHOT)
	var done: Array[bool] = []
	_move_card_for_batch_test(data, GameZone.e.GRAVEYARD_OPPONENT, done)
	if not assert_test_true(paused.size() == 1 and not card.card_representation.visible
			and card.card_2d.visible and not card.card_cover.visible and data.is_facedown,
			"A card leaving a public graveyard must show its face without changing its stored state"):
		return false
	var playback: CardAnimator.Playback = paused[0]
	playback.tween.custom_step(0.2)
	if not assert_test_true(card.card_representation.scale.x > 0.0 and card.card_representation.scale.x < 1.0
			and card.card_representation.global_position.y > start.y and done.is_empty(),
			"The card must grow and rise during the emergence stage"):
		return false
	playback.tween.custom_step(0.21)
	var raised: Vector3 = card.card_representation.global_position
	if not assert_test_true(card.card_representation.scale.is_equal_approx(Vector3.ONE)
			and raised.is_equal_approx(start + CardAnimator.CONTAINER_LIFT),
			"The full-sized card must pause above its origin"):
		return false
	playback.tween.custom_step(0.38)
	if not assert_test_true(card.card_representation.global_position.is_equal_approx(raised) and done.is_empty(),
			"The card must remain stationary for the full pause"):
		return false
	playback.tween.custom_step(0.21)
	if not assert_test_true(not card.card_representation.global_position.is_equal_approx(raised) and done.is_empty(),
			"Travel must start only after the pause"):
		return false
	playback.tween.custom_step(0.21)
	if not assert_test_true(card.card_representation.global_position.distance_to(destination + CardAnimator.CONTAINER_LIFT) < 0.02,
			"Travel must finish above the destination before entry"):
		return false
	playback.tween.custom_step(0.2)
	if not assert_test_true(card.card_representation.scale.x > 0.0 and card.card_representation.scale.x < 1.0
			and card.card_representation.global_position.y < destination.y + CardAnimator.CONTAINER_LIFT.y
			and done.is_empty(), "Entry must shrink and lower the card before completing"):
		return false
	playback.tween.custom_step(0.21)
	for _attempt: int in range(120):
		if not done.is_empty():
			break
		await game.get_tree().process_frame
	return assert_test_true(done == [true] and playback.status == CardAnimator.Playback.Status.COMPLETED
			and not is_instance_valid(game.game_view.get_card_view(data)),
			"The move must finish and release its temporary card view")

func test_independent_container_transfers_do_not_wait_for_each_other() -> bool:
	var cards: Array[CardData] = []
	var playbacks: Array[CardAnimator.Playback] = []
	for index: int in range(2):
		var data: CardData = _graveyard_view_creature(
				"Independent transfer %d" % index, GameZone.e.GRAVEYARD_PLAYER, true)
		cards.append(data)
		var view: Card = game.game_view._get_or_create_card_for_zone_move(data, GameZone.e.GRAVEYARD_PLAYER)
		view.getAnimator().gameplay_started.connect(func(playback: CardAnimator.Playback) -> void:
			playback.tween.set_speed_scale(1.0)
			playback.tween.pause()
			playbacks.append(playback), CONNECT_ONE_SHOT)
	var first_done: Array[bool] = []
	var second_done: Array[bool] = []
	_move_card_for_batch_test(cards[0], GameZone.e.GRAVEYARD_OPPONENT, first_done)
	_move_card_for_batch_test(cards[1], GameZone.e.GRAVEYARD_OPPONENT, second_done)
	if not assert_test_true(playbacks.size() == 2 and first_done.is_empty() and second_done.is_empty(),
			"Both unrelated transfers must start without waiting for one another"):
		return false
	playbacks[1].tween.custom_step(1.61)
	for _attempt: int in range(120):
		if not second_done.is_empty():
			break
		await game.get_tree().process_frame
	if not assert_test_true(second_done == [true] and first_done.is_empty()
			and playbacks[0].status == CardAnimator.Playback.Status.RUNNING,
			"The second transfer must finish while the first remains paused"):
		return false
	playbacks[0].tween.custom_step(1.61)
	for _attempt: int in range(120):
		if not first_done.is_empty():
			break
		await game.get_tree().process_frame
	return assert_test_equal(first_done, [true], "The first transfer must still finish independently")

func test_graveyard_cleanup_does_not_remove_later_hand_move() -> bool:
	var data: CardData = createTestCard("Repeated container movement")
	await _wait_for_formation_preview()
	var card: Card = game.game_view.get_card_view(data)
	var animator: CardAnimator = card.getAnimator()
	var playbacks: Array[CardAnimator.Playback] = []
	animator.gameplay_started.connect(func(playback: CardAnimator.Playback) -> void:
		playback.tween.set_speed_scale(1.0)
		playback.tween.pause()
		playbacks.append(playback))
	var first_done: Array[bool] = []
	var second_done: Array[bool] = []
	_move_card_for_batch_test(data, GameZone.e.GRAVEYARD_PLAYER, first_done)
	_move_card_for_batch_test(data, GameZone.e.HAND_PLAYER, second_done)
	if not assert_test_true(playbacks.size() == 1 and first_done.is_empty() and second_done.is_empty()
			and data.current_zone == GameZone.e.HAND_PLAYER,
			"The later committed move must wait for the same card's first animation"):
		return false
	playbacks[0].tween.custom_step(0.81)
	for _attempt: int in range(120):
		if playbacks.size() == 2:
			break
		await game.get_tree().process_frame
	if not assert_test_true(playbacks.size() == 2 and second_done.is_empty(),
			"The return to hand must start after the graveyard entry completes"):
		return false
	playbacks[1].tween.custom_step(1.21)
	for _attempt: int in range(120):
		if not first_done.is_empty() and not second_done.is_empty():
			break
		await game.get_tree().process_frame
	await game.get_tree().process_frame
	return assert_test_true(first_done == [true] and second_done == [true] and is_instance_valid(card)
			and game.game_view.get_card_view(data) == card and card.get_parent() == game.game_view.player_hand,
			"The earlier graveyard cleanup must not remove the later hand view")

func test_cancelled_container_exit_settles_at_committed_hand() -> bool:
	var data: CardData = _graveyard_view_creature("Cancelled container exit", GameZone.e.GRAVEYARD_PLAYER, true)
	var card: Card = game.game_view._get_or_create_card_for_zone_move(data, GameZone.e.GRAVEYARD_PLAYER)
	var animator: CardAnimator = card.getAnimator()
	var playbacks: Array[CardAnimator.Playback] = []
	animator.gameplay_started.connect(func(playback: CardAnimator.Playback) -> void:
		playback.tween.set_speed_scale(1.0)
		playback.tween.pause()
		playbacks.append(playback), CONNECT_ONE_SHOT)
	var done: Array[bool] = []
	_move_card_for_batch_test(data, GameZone.e.HAND_PLAYER, done)
	if not assert_test_equal(playbacks.size(), 1, "The container exit must begin before cancellation"):
		return false
	playbacks[0].tween.custom_step(0.2)
	animator.cancel_animation()
	for _attempt: int in range(120):
		if not done.is_empty():
			break
		await game.get_tree().process_frame
	return assert_test_true(done == [true] and data.current_zone == GameZone.e.HAND_PLAYER
			and is_instance_valid(card) and game.game_view.get_card_view(data) == card
			and card.get_parent() == game.game_view.player_hand and card.card_representation.visible
			and card.card_representation.position.is_zero_approx(),
			"Cancellation must leave the committed card visible in its hand slot")

func test_container_cleanup_waits_for_replacement_animation() -> bool:
	var data: CardData = createCardFromName("Goblin", GameZone.e.LOCATION_1_PLAYER_CAMP)
	var card: Card = game.game_view.get_card_view(data)
	var animator: CardAnimator = card.getAnimator()
	var arrivals: Array[CardAnimator.Playback] = []
	animator.gameplay_started.connect(func(playback: CardAnimator.Playback) -> void:
		if animator._current_animation_name == "move_to_position":
			playback.tween.pause()
			arrivals.append(playback))
	var done: Array[bool] = []
	_move_card_for_batch_test(data, GameZone.e.GRAVEYARD_PLAYER, done)
	for _attempt: int in range(120):
		if not arrivals.is_empty():
			break
		await game.get_tree().process_frame
	if not assert_test_equal(arrivals.size(), 1, "The graveyard movement must start before replacement"):
		return false
	var replacement: CardAnimator.Playback = animator.hold_presentation()
	if not assert_test_true(await replacement.wait_until_configured(), "Replacement must start after the graveyard movement finishes"):
		return false
	replacement.tween.pause()
	if not assert_test_true(arrivals[0].status == CardAnimator.Playback.Status.COMPLETED
			and is_instance_valid(card) and not card.is_queued_for_deletion()
			and animator.current_animation == replacement and done.is_empty(),
			"Finishing the old movement must not destroy a card owned by a newer animation"):
		return false
	replacement.tween.custom_step(1.0)
	for _attempt: int in range(120):
		if not done.is_empty():
			break
		await game.get_tree().process_frame
	return assert_test_true(done == [true] and (not is_instance_valid(card) or card.is_queued_for_deletion()),
			"Container cleanup must run after the replacement finishes")

class _HandTransferReplacementObserver extends ReplacementEffect:
	var targets_seen: Array[CardData] = []
	var candidates: Array[CardData] = []

	func applies_to_specific(context: Dictionary, _runtime: MatchRuntime) -> bool:
		return context.get("Targets", []).any(func(card: CardData) -> bool: return card in candidates)

	func apply_modification(context: Dictionary, _runtime: MatchRuntime) -> Dictionary:
		targets_seen.append(context["Targets"][0])
		return context

func _resolve_hand_combat_for_view_test(done: Array[bool]) -> void:
	await game.runtime.combat.resolve_combat(GameZone.e.COMBAT_PLAYER_1)
	done.append(true)

func _verify_hand_transfer_visual_batch(cancel: bool) -> bool:
	var runtime: MatchRuntime = game.runtime
	var probe: CastingPresentationProbe = _casting_presentation_probe()
	var template: CardData = get_test_card_template("Necromancer's Hand")
	if not assert_test_not_null(template, "The Necromancer's Hand fixture must parse"):
		return false
	runtime.data.encounter_deck_list.general_deck = DeckList.new([template])
	for lieutenant: LieutenantData in runtime.data.lieutenant_datas:
		lieutenant.gold.setValue(0)
	var attacker: CardData = createCardFromName("Goblin", GameZone.e.COMBAT_OPPONENT_1, false)
	attacker.power = 2
	var watcher: CardData = createCardFromName("Goblin", GameZone.e.LOCATION_2_PLAYER_CAMP)
	var trigger := TriggeredAbility.new(watcher, TriggeredAbility.GameEventType.CARD_CHANGED_ZONES, EffectType.Type.ADD_GOLD)
	trigger.trigger_conditions = {TriggeredAbility.TriggerCondition.ORIGIN: "Graveyard",
		TriggeredAbility.TriggerCondition.DESTINATION: "Graveyard"}
	trigger.effect_parameters = {"Amount": 1}
	trigger.exhausts_on_use = false
	watcher.triggered_abilities.append(trigger)
	trigger.register_to_game(runtime)
	await runtime.opponent_ai.execute_main_phase()
	if not assert_test_true(runtime.data.get_combat_location(0).lingering_effects.any(
			func(card: CardData) -> bool: return card.cardName == "Necromancer's Hand"),
			"The real General phase must play Hand at the attacker's location"):
		return false
	if not assert_test_true(runtime.data.get_cards_in_zone(GameZone.e.GRAVEYARD_PLAYER).is_empty(),
			"The random-selection fixture must start with an empty player graveyard"):
		return false
	var cards: Array[CardData] = []
	var views: Dictionary[CardData, Card] = {}
	var playbacks: Array[CardAnimator.Playback] = []
	var ordered_cards: Array[CardData] = []
	for _index: int in range(3):
		var data: CardData = createCardFromName("Goblin", GameZone.e.GRAVEYARD_PLAYER)
		cards.append(data)
		var card: Card = game.game_view._get_or_create_card_for_zone_move(data, GameZone.e.GRAVEYARD_PLAYER)
		views[data] = card
		var animator: CardAnimator = card.getAnimator()
		animator.gameplay_started.connect(func(playback: CardAnimator.Playback) -> void:
			if animator._current_animation_name == "move_to_position":
				playback.tween.set_speed_scale(1.0)
				playback.tween.pause()
				playbacks.append(playback)
				ordered_cards.append(data))
	var observer := _HandTransferReplacementObserver.new(watcher, {"EventType": EffectType.Type.MOVE_CARD}, {})
	observer.candidates.assign(cards)
	runtime.replacements.register_replacement_effect(observer)
	var changes: Array[CardData] = []
	runtime.card_changed_zones.connect(func(card: CardData, origin: GameZone.e, destination: GameZone.e) -> void:
		if card in cards and origin == GameZone.e.GRAVEYARD_PLAYER and destination == GameZone.e.GRAVEYARD_OPPONENT:
			changes.append(card))
	var gold: int = runtime.data.player_gold.value
	var done: Array[bool] = []
	_resolve_hand_combat_for_view_test(done)
	for _attempt: int in range(180):
		if playbacks.size() == 3:
			break
		await game.get_tree().process_frame
	if not assert_test_true(playbacks.size() == 3 and done.is_empty()
			and probe._pending_movements.size() == 3,
			"Hand must start all three random transfers in one unfinished visual batch"):
		return false
	if not assert_test_true(observer.targets_seen.size() == 3 and changes.size() == 3
			and cards.all(func(card: CardData) -> bool:
				return observer.targets_seen.count(card) == 1 and changes.count(card) == 1 \
					and card.current_zone == GameZone.e.GRAVEYARD_OPPONENT),
			"Every selected card must individually pass replacement and publish its own zone change"):
		return false
	if cancel:
		game.interactions.shutdown()
		for _attempt: int in range(120):
			if not done.is_empty():
				break
			await game.get_tree().process_frame
		runtime.replacements.unregister_replacement_effect(observer)
		return assert_test_true(done == [true] and probe._pending_movements.is_empty()
				and probe._movement_batch_depth == 0
				and playbacks.all(func(playback: CardAnimator.Playback) -> bool:
					return playback.status == CardAnimator.Playback.Status.COMPLETED)
				and not game.playerControlLock.isLocked(),
				"Shutdown must finish every transfer and release the batch and combat waiters")
	var starts: Array[Vector3] = []
	for data: CardData in ordered_cards:
		starts.append(views[data].card_representation.global_position)
	for playback: CardAnimator.Playback in playbacks:
		playback.tween.custom_step(0.05)
	if not assert_test_true(not views[ordered_cards[0]].card_representation.global_position.is_equal_approx(starts[0])
			and views[ordered_cards[1]].card_representation.global_position.is_equal_approx(starts[1])
			and views[ordered_cards[2]].card_representation.global_position.is_equal_approx(starts[2]),
			"At 0.05s only the first transfer must have started"):
		return false
	for playback: CardAnimator.Playback in playbacks:
		playback.tween.custom_step(0.1)
	if not assert_test_true(not views[ordered_cards[1]].card_representation.global_position.is_equal_approx(starts[1])
			and views[ordered_cards[2]].card_representation.global_position.is_equal_approx(starts[2]),
			"At 0.15s the second transfer must overlap the first while the third waits"):
		return false
	for playback: CardAnimator.Playback in playbacks:
		playback.tween.custom_step(0.1)
	if not assert_test_true(not views[ordered_cards[2]].card_representation.global_position.is_equal_approx(starts[2])
			and playbacks.all(func(playback: CardAnimator.Playback) -> bool:
				return playback.status == CardAnimator.Playback.Status.RUNNING),
			"At 0.25s all three 1.6s transfers must overlap"):
		return false
	for playback: CardAnimator.Playback in playbacks:
		playback.tween.custom_step(1.34)
	if not assert_test_true(done.is_empty() and playbacks.all(func(playback: CardAnimator.Playback) -> bool:
			return playback.status == CardAnimator.Playback.Status.RUNNING),
			"All transfers must still be running just before the first 1.6s arrival"):
		return false
	for playback: CardAnimator.Playback in playbacks:
		playback.tween.custom_step(0.02)
	var first_arrival: Array[bool] = []
	_wait_for_playback(playbacks[0], first_arrival)
	for _attempt: int in range(120):
		if not first_arrival.is_empty():
			break
		await game.get_tree().process_frame
	if not assert_test_true(first_arrival == [true] and done.is_empty() and playbacks[0].status == CardAnimator.Playback.Status.COMPLETED
			and playbacks[1].status == CardAnimator.Playback.Status.RUNNING
			and playbacks[2].status == CardAnimator.Playback.Status.RUNNING,
			"The first arrival must not release the two staggered flights"):
		return false
	for index: int in [1, 2]:
		playbacks[index].tween.custom_step(0.1)
	var second_arrival: Array[bool] = []
	_wait_for_playback(playbacks[1], second_arrival)
	for _attempt: int in range(120):
		if not second_arrival.is_empty():
			break
		await game.get_tree().process_frame
	if not assert_test_true(second_arrival == [true] and done.is_empty() and playbacks[1].status == CardAnimator.Playback.Status.COMPLETED
			and playbacks[2].status == CardAnimator.Playback.Status.RUNNING,
			"The second arrival must still wait for the last flight"):
		return false
	playbacks[2].tween.custom_step(0.1)
	for _attempt: int in range(180):
		if not done.is_empty():
			break
		await game.get_tree().process_frame
	runtime.replacements.unregister_replacement_effect(observer)
	var records: Array[Dictionary] = []
	for record: Dictionary in probe.records:
		if record.get("event_type") == EffectType.Type.MOVE_CARD:
			var data: Dictionary = record.get("data", {})
			if data.get("target") in cards:
				records.append(record)
	if not assert_test_true(done == [true] and probe._pending_movements.is_empty()
			and probe._movement_batch_depth == 0 and records.size() == 3,
			"Each transfer must publish its own MOVE_CARD outcome and the batch must settle"):
		return false
	return assert_test_equal(runtime.data.player_gold.value, gold + 3,
			"All three ordinary zone-change triggers must still resolve")

func test_necromancers_hand_transfers_three_in_staggered_visual_batch() -> bool:
	return await _verify_hand_transfer_visual_batch(false)

func test_necromancers_hand_transfer_batch_shutdown() -> bool:
	return await _verify_hand_transfer_visual_batch(true)

func test_drag_rechecks_permission_before_animation() -> bool:
	var card_data: CardData = createCardFromName("Goblin", GameZone.e.LOCATION_1_PLAYER_CAMP)
	var card: Card = game.game_view.get_card_view(card_data)
	var input: PlayerControl = game.player_control
	input._begin_press(card, Vector2.ZERO)
	card_data.playerControlled = false
	var start: Vector3 = card.card_representation.global_position
	input._try_start_drag(Vector2(20, 0))
	if not assert_test_null(input.dragged_card, "Losing control after pressing must prevent dragging"):
		return false
	if not assert_test_equal(card.card_representation.global_position, start, "Denied dragging must not change the visual position"):
		return false
	card_data.playerControlled = true
	var active: CardAnimator.Playback = card.getAnimator().move_to_position(card.position, 0.1)
	if not assert_test_false(game.game_view.try_start_player_card_drag(card), "Dragging must not interrupt a blocking animation"):
		return false
	await active.wait()
	input._begin_press(card, Vector2.ZERO)
	card_data.playerControlled = false
	input._try_start_drag(Vector2(20, 0))
	return assert_test_null(input.dragged_card, "Movement restrictions introduced after pressing must be checked again")

func test_drop_target_searches_past_first_object_for_extra_deck() -> bool:
	var input: PlayerControl = game.player_control
	var extra_deck: ExtraDeck = game.game_view.extra_deck as ExtraDeck
	var mouse_position: Vector2 = input.camera.unproject_position(extra_deck.global_position)
	var ray_origin: Vector3 = input.camera.project_ray_origin(mouse_position)
	var ray_direction: Vector3 = input.camera.project_ray_normal(mouse_position)
	var blocker_distance: float = ray_origin.distance_to(extra_deck.global_position) - 0.25
	if not assert_test_true(blocker_distance > 0.0, "Extra deck must be in front of the camera"):
		return false

	var blocker := StaticBody3D.new()
	var collision := CollisionShape3D.new()
	var shape := SphereShape3D.new()
	shape.radius = 0.08
	collision.shape = shape
	blocker.add_child(collision)
	game.game_view.add_child(blocker)
	blocker.global_position = ray_origin + ray_direction * blocker_distance
	await test_runner.get_tree().physics_frame

	var first_hit: Node3D = input.getObjectAtScreenPosition(mouse_position)
	var drop_target: Node3D = input.getDropTargetAtScreenPosition(mouse_position)
	input._update_drop_preview(mouse_position, true)
	var indicator: DropTargetIndicator = extra_deck.get_node("DropTargetIndicator") as DropTargetIndicator
	var preview_matches: bool = input._drop_preview_indicator == indicator and indicator.targeted
	input._set_drop_preview_target(null)
	blocker.queue_free()
	if not assert_test_false(first_hit == extra_deck, "An unrelated first hit must not be mistaken for the extra deck"):
		return false
	if not assert_test_equal(drop_target, extra_deck, "Drop targeting must continue raycasting until it finds the extra deck"):
		return false
	if not assert_test_true(preview_matches, "Preview must use the same search past an unrelated first hit as release"):
		return false
	input._update_drop_preview(mouse_position, false)
	var explicit_inside_hand: bool = input._resolve_player_drop(mouse_position, false) == extra_deck \
		and input._drop_preview_indicator == indicator and indicator.targeted
	input._set_drop_preview_target(null)
	return assert_test_true(explicit_inside_hand, "Explicit drop targets remain available inside the hand-zone cutoff")

func test_drop_target_extra_deck_release_below_hand_cutoff_channels() -> bool:
	var input: PlayerControl = game.player_control
	var extra_deck: ExtraDeck = game.game_view.extra_deck as ExtraDeck
	var original_transform: Transform3D = extra_deck.global_transform
	var viewport_size: Vector2 = input.get_viewport().get_visible_rect().size
	var release_y: float = minf(700.0, viewport_size.y - 20.0)
	if not assert_test_true(release_y > PlayerControl.HAND_ZONE_CUTTOFF, "Test viewport must include screen space below the hand cutoff"):
		return false
	var release_position := Vector2(viewport_size.x / 2.0, release_y)
	var ray_origin: Vector3 = input.camera.project_ray_origin(release_position)
	var ray_direction: Vector3 = input.camera.project_ray_normal(release_position)
	extra_deck.global_position = ray_origin + ray_direction * ray_origin.distance_to(original_transform.origin)
	release_position = input.camera.unproject_position(extra_deck.global_position)
	var projected_below_cutoff: bool = release_position.y > PlayerControl.HAND_ZONE_CUTTOFF

	var data: CardData = createCardFromName("Goblin", GameZone.e.HAND_PLAYER)
	var card: Card = game.game_view.get_card_view(data)
	var layout: CardAnimator.Playback = card.getAnimator().current_animation
	if layout and layout.status == CardAnimator.Playback.Status.RUNNING:
		await layout.wait()
	input._begin_press(card, Vector2.ZERO)
	input._try_start_drag(Vector2(20.0, 0.0))
	if not assert_test_equal(input.dragged_card, card, "The release scenario requires an active card drag"):
		extra_deck.global_transform = original_transform
		return false
	var emitted_targets: Array[Node3D] = []
	var observer: Callable = func(_card_data: CardData, target: Node3D) -> void:
		emitted_targets.append(target)
	input.tryMoveCard.connect(observer)
	var release := InputEventMouseButton.new()
	release.button_index = MOUSE_BUTTON_LEFT
	release.position = release_position
	input._unhandled_input(release)
	input.tryMoveCard.disconnect(observer)
	extra_deck.global_transform = original_transform
	await test_runner.get_tree().physics_frame
	for attempt: int in range(100):
		if data.current_zone == GameZone.e.UNKNOWN:
			break
		await test_runner.get_tree().create_timer(0.02).timeout
	if not assert_test_true(projected_below_cutoff, "The extra-deck screen center must be below the hand cutoff"):
		return false
	if not assert_test_equal(emitted_targets, [extra_deck], "A real release at the projected extra deck must dispatch its explicit channel target"):
		return false
	return assert_test_equal(data.current_zone, GameZone.e.UNKNOWN, "The real release must channel the hand card")

func test_drop_preview_switch_cancel_and_drag_end() -> bool:
	var data: CardData = createCardFromName("Goblin", GameZone.e.LOCATION_1_PLAYER_CAMP)
	var card: Card = game.game_view.get_card_view(data)
	var input: PlayerControl = game.player_control
	input._begin_press(card, Vector2.ZERO)
	input._try_start_drag(Vector2(20, 0))
	if not assert_test_equal(input.dragged_card, card, "The preview test needs an active player drag"):
		return false
	var deck: ExtraDeck = game.game_view.extra_deck as ExtraDeck
	var zone: CombatZone = game.game_view.combat_zones[0]
	var deck_indicator: DropTargetIndicator = deck.get_node("DropTargetIndicator") as DropTargetIndicator
	var row_indicator: DropTargetIndicator = zone.ally_side.get_node("DropTargetIndicator") as DropTargetIndicator
	input._set_drop_preview_target(deck)
	if not assert_test_true(deck_indicator.targeted and not row_indicator.targeted, "Only the entered target should light up"):
		return false
	input._set_drop_preview_target(zone.ally_side)
	if not assert_test_true(not deck_indicator.targeted and row_indicator.targeted, "An in-play card must highlight its destination row"):
		return false
	input.cancel_player_drag()
	if not assert_test_true(not row_indicator.targeted and input._drop_preview_indicator == null, "Cancelling must clear the preview"):
		return false
	# A system-driven end emits the same cleanup even without a mouse release.
	input._begin_press(card, Vector2.ZERO)
	input._try_start_drag(Vector2(20, 0))
	if not assert_test_equal(input.dragged_card, card, "Card must be draggable again"):
		return false
	input._set_drop_preview_target(deck)
	game.game_view.finish_player_card_drag(card, false)
	input.dragged_card = null
	return assert_test_true(not deck_indicator.targeted and input._drop_preview_indicator == null, "A system-ended drag must clear its preview")

func test_drop_preview_uses_location_for_casts_and_valid_rows_for_movement() -> bool:
	var input: PlayerControl = game.player_control
	var zone: CombatZone = game.game_view.combat_zones[0]
	var location_indicator: DropTargetIndicator = zone.get_node("DropTargetIndicator") as DropTargetIndicator
	var combat_indicator: DropTargetIndicator = zone.ally_side.get_node("DropTargetIndicator") as DropTargetIndicator
	var camp_indicator: DropTargetIndicator = zone.ally_camp.get_node("DropTargetIndicator") as DropTargetIndicator
	var opponent_indicator: DropTargetIndicator = zone.opponent_side.get_node("DropTargetIndicator") as DropTargetIndicator

	var hand_data: CardData = createCardFromName("Goblin", GameZone.e.HAND_PLAYER)
	input.dragged_card = game.game_view.get_card_view(hand_data)
	input._set_drop_preview_target(zone.ally_camp)
	if not assert_test_true(location_indicator.targeted and not camp_indicator.targeted,
			"Hand casts onto any row must retain the whole-location preview"):
		input.dragged_card = null
		input._set_drop_preview_target(null)
		return false
	input._set_drop_preview_target(null)
	var extra_data: CardData = createCardFromName("Goblin", GameZone.e.EXTRA_DECK_PLAYER)
	input.dragged_card = game.game_view.get_card_view(extra_data)
	input._set_drop_preview_target(zone.ally_side)
	if not assert_test_true(location_indicator.targeted and not combat_indicator.targeted,
			"Extra-deck casts must also highlight the whole location"):
		input.dragged_card = null
		input._set_drop_preview_target(null)
		return false

	var camp_data: CardData = createCardFromName("Goblin", GameZone.e.LOCATION_1_PLAYER_CAMP)
	input.dragged_card = game.game_view.get_card_view(camp_data)
	input._set_drop_preview_target(zone)
	if not assert_test_true(combat_indicator.targeted and not location_indicator.targeted,
			"Bare location hits for camp cards must preview the combat destination"):
		input.dragged_card = null
		input._set_drop_preview_target(null)
		return false
	input._set_drop_preview_target(zone.opponent_side)
	if not assert_test_true(input._drop_preview_indicator == null and not opponent_indicator.targeted,
			"Opponent grids must not be presented as valid player movement destinations"):
		input.dragged_card = null
		input._set_drop_preview_target(null)
		return false

	var combat_data: CardData = createCardFromName("Goblin", GameZone.e.COMBAT_PLAYER_1)
	input.dragged_card = game.game_view.get_card_view(combat_data)
	input._set_drop_preview_target(zone)
	if not assert_test_true(camp_indicator.targeted and not location_indicator.targeted,
			"Bare location hits for combat cards must preview the camp retreat destination"):
		input.dragged_card = null
		input._set_drop_preview_target(null)
		return false
	input._set_drop_preview_target(null)
	input.dragged_card = null
	var was_compact: bool = zone.is_compact
	zone.set_compact(false, 0.0)
	combat_indicator._refresh_size()
	var full_width: float = combat_indicator._plane.size.x
	zone.set_compact(true, 0.0)
	combat_indicator._refresh_size()
	var compact_width: float = combat_indicator._plane.size.x
	zone.set_compact(was_compact, 0.0)
	combat_indicator._refresh_size()
	return assert_test_true(compact_width < full_width,
		"Grid halos must follow the actual row width as locations compact")

func test_drop_preview_fades_and_tracks_location_width() -> bool:
	var zone: CombatZone = game.game_view.combat_zones[0]
	var indicator: DropTargetIndicator = zone.get_node("DropTargetIndicator") as DropTargetIndicator
	indicator.set_targeted(true)
	indicator._fade.pause()
	indicator._fade.custom_step(indicator.fade_duration / 2.0)
	if not assert_test_true(indicator._mesh.visible and indicator._opacity > 0.0 and indicator._opacity < 1.0,
			"Entering must fade the independent halo in"):
		return false
	zone.set_compact(true, 0.0)
	indicator._refresh_size()
	if not assert_test_true(is_equal_approx(indicator._plane.size.x, (zone.floor_mesh.mesh as QuadMesh).size.x),
			"The halo must follow the resized location floor"):
		return false
	indicator.set_targeted(false)
	indicator._fade.pause()
	indicator._fade.custom_step(indicator.fade_duration + 0.01)
	return assert_test_true(is_zero_approx(indicator._opacity) and not indicator._mesh.visible, "Exiting must fade the halo out")

func test_drop_preview_target_destruction_and_card_attachment() -> bool:
	var data: CardData = createCardFromName("Goblin", GameZone.e.LOCATION_1_PLAYER_CAMP)
	var card: Card = game.game_view.get_card_view(data)
	var input: PlayerControl = game.player_control
	if not assert_test_true(game.game_view.try_start_player_card_drag(card), "The preview test needs a drag"):
		return false
	input.dragged_card = card
	var target := Node3D.new()
	var scene: PackedScene = preload("res://Game/scenes/drop_target_indicator.tscn")
	var indicator: DropTargetIndicator = scene.instantiate() as DropTargetIndicator
	target.add_child(indicator)
	game.game_view.add_child(target)
	input._set_drop_preview_target(target)
	if not assert_test_true(indicator.targeted, "An independently attached component must be usable"):
		return false
	target.queue_free()
	await test_runner.get_tree().process_frame
	if not assert_test_null(input._drop_preview_indicator, "Destroying a target must clear its preview reference"):
		return false
	var other_data: CardData = createCardFromName("Goblin", GameZone.e.LOCATION_2_PLAYER_CAMP)
	var other: Card = game.game_view.get_card_view(other_data)
	var card_indicator: DropTargetIndicator = other.get_node("CardRepresentation/DropTargetIndicator") as DropTargetIndicator
	input._set_drop_preview_target(other)
	if not assert_test_true(card_indicator.targeted, "The reusable component must also attach to a card"):
		return false
	input.cancel_player_drag()
	return assert_test_false(card_indicator.targeted, "Cancelling must clear a card indicator too")

func test_drag_threshold_keeps_the_pressed_card() -> bool:
	var first: CardData = createCardFromName("Goblin", GameZone.e.LOCATION_1_PLAYER_CAMP)
	var second: CardData = createCardFromName("Goblin", GameZone.e.LOCATION_1_PLAYER_CAMP)
	var input: PlayerControl = game.player_control
	var clicked: Array[Node3D] = []
	var observer: Callable = func(target: Node3D) -> void: clicked.append(target)
	input.leftClick.connect(observer)
	input._begin_press(game.game_view.get_card_view(first), Vector2.ZERO)
	input._try_start_drag(Vector2(2, 0))
	var release := InputEventMouseButton.new()
	release.button_index = MOUSE_BUTTON_LEFT
	release.position = Vector2(2, 0)
	input._unhandled_input(release)
	input.leftClick.disconnect(observer)
	if not assert_test_equal(clicked, [game.game_view.get_card_view(first)], "Small pointer movements should remain clicks"):
		return false
	input._begin_press(game.game_view.get_card_view(first), Vector2.ZERO)
	input.cardInHandUnderMouse = game.game_view.get_card_view(second)
	input._try_start_drag(Vector2(20, 0))
	var dragged: Card = input.dragged_card
	if is_instance_valid(dragged):
		dragged.getAnimator().end_drag()
	input.dragged_card = null
	return assert_test_equal(dragged, game.game_view.get_card_view(first), "Dragging must stay attached to the card originally pressed")

func test_losing_control_during_drag_restores_the_card() -> bool:
	var card_data: CardData = createCardFromName("Goblin", GameZone.e.LOCATION_1_PLAYER_CAMP)
	var card: Card = game.game_view.get_card_view(card_data)
	if not assert_test_true(game.game_view.try_start_player_card_drag(card), "Controlled card should start dragging"):
		return false
	card.card_representation.position = Vector3(1, 1, 0)
	card_data.playerControlled = false
	if not assert_test_false(game.game_view.update_player_card_drag(card, Vector3(2, 1, 0), true), "Losing control must end a drag"):
		return false
	if not assert_test_false(card.getAnimator().is_being_dragged(), "Drag state must be cleared"):
		return false
	await card.getAnimator().current_animation.wait()
	return assert_test_true(card.card_representation.position.is_zero_approx(), "Denied movement should restore the layout position")

func test_system_movement_can_end_a_player_drag() -> bool:
	var card_data: CardData = createCardFromName("Goblin", GameZone.e.LOCATION_1_PLAYER_CAMP)
	var card: Card = game.game_view.get_card_view(card_data)
	game.game_view.try_start_player_card_drag(card)
	await game.execute_move_card(card_data, GameZone.e.LOCATION_2_PLAYER_CAMP)
	if not assert_test_false(card.getAnimator().is_being_dragged(), "A forced move should terminate the old drag"):
		return false
	if not assert_test_true(card.get_parent() == game.game_view.combat_zones[1].ally_camp.card_views
			and GridContainer3D.grid_for_card(card) == game.game_view.combat_zones[1].ally_camp,
			"Forced move should reach the new camp CardViews container"):
		return false
	return assert_test_true(card.card_representation.position.is_zero_approx(), "Forced move should finish at its new slot")

func _prepare_selection_for_view_test(card: Card, results: Array[bool]) -> void:
	results.append(await game.game_view.animate_card_selection_preparation(card))

func test_selection_preparation_preserves_and_waits_for_second_shift() -> bool:
	var card_data: CardData = createCardFromName("Goblin", GameZone.e.HAND_PLAYER)
	var card: Card = game.game_view.get_card_view(card_data)
	await game.game_view.animate_casting_preparation(card, false)
	var results: Array[bool] = []
	_prepare_selection_for_view_test(card, results)
	if not assert_test_true(results.is_empty(), "Selection preparation must wait for movement"):
		return false
	await card.getAnimator().current_animation.wait()
	if not assert_test_equal(results, [true], "Selection should proceed after the second shift completes"):
		return false
	if not assert_test_equal(card.position, Vector3(3.1, 1.4, 1), "The existing target-selection position must be preserved"):
		return false
	return assert_test_true(card.card_representation.position.is_zero_approx(), "Selection movement should reach its destination")

class _FirstDrawReplacement extends ReplacementEffect:
	var count: int = 0

	func applies_to_specific(_context: Dictionary, _game_context: MatchRuntime) -> bool:
		return count == 0

	func apply_modification(context: Dictionary, _game_context: MatchRuntime) -> Dictionary:
		count += 1
		context["event_was_replaced"] = true
		return context

class _FirstDrawOwnerChange extends _FirstDrawReplacement:
	const GameEventScript = preload("res://Shared/scripts/Abilities/Events/GameEvent.gd")

	func apply_modification(context: Dictionary, _game_context: MatchRuntime) -> Dictionary:
		count += 1
		context["eventOwner"] = GameEventScript.Owner.OPPONENT
		return context

class _MixedPresentationEffect extends Effect:
	func create_events(_parameters: Dictionary, context: EffectExecutionContext) -> Array[GameEventScript]:
		return [
			context.source_event(EffectType.Type.DEAL_DAMAGE, {"NumDamage": 1}),
			context.source_event(EffectType.Type.HEAL, {"Amount": 1}),
			context.source_event(EffectType.Type.DEAL_DAMAGE, {"NumDamage": 2}),
		]

func _start_draw_for_view_test(amount: int, result: Array) -> void:
	result.append(await game.drawCard(amount, true, "TurnStart"))

func _play_card_for_view_test(card: CardData, destination: GameZone.e, completed: Array) -> void:
	await game.tryPlayCard(card, destination)
	completed.append(true)

func _verify_player_draw_center_preview(initially_facedown: bool) -> bool:
	clear_test_zone(GameZone.e.DECK_PLAYER)
	var template: CardData = CardLoaderAL.parse_card_data(
		"Name:Draw reveal fixture\nTypes:Creature\nPower:1\nToughness:1")
	var drawn: CardData = game.runtime.createCardData(template, GameZone.e.DECK_PLAYER, true)
	game.runtime.event_batch_depth += 1
	await game.runtime.drawCard(1, true, "Combat")
	var card: Card = game.game_view.get_card_view(drawn)
	if not assert_test_true(is_instance_valid(card), "A prepared player draw must have a view"):
		return false
	card.setFlip(not initially_facedown)
	var animator: CardAnimator = card.getAnimator()
	var arrivals: Array[CardAnimator.Playback] = []
	animator.gameplay_started.connect(func(playback: CardAnimator.Playback) -> void:
		if animator._current_animation_name == "draw_card":
			playback.tween.set_speed_scale(1.0)
			playback.tween.pause()
			arrivals.append(playback))
	game.runtime.event_batch_depth -= 1
	var completed: Array[bool] = []
	_start_trigger_drain(completed)
	for _frame: int in range(120):
		if not arrivals.is_empty():
			break
		await game.get_tree().process_frame
	if not assert_test_equal(arrivals.size(), 1, "The draw must start one animation"):
		return false
	var playback: CardAnimator.Playback = arrivals[0]
	if not assert_test_equal(drawn.is_facedown, initially_facedown, "Draw must preserve its initial face state before the preview"):
		return false
	var draw_start: Vector3 = card.card_representation.global_position
	var initial_size: Vector2 = card.card_representation.mesh.size
	playback.tween.custom_step(0.01)
	var size_tween: Tween = animator.size_tween
	if not assert_test_not_null(size_tween, "The drawn card must grow during its movement"):
		return false
	size_tween.pause()
	size_tween.set_speed_scale(1.0)
	size_tween.custom_step(0.05)
	playback.tween.custom_step(0.09)
	if not assert_test_true(card.card_representation.visible
			and card.card_representation.mesh.size.x > initial_size.x
			and card.card_representation.mesh.size.x < CardAnimator.CARD_MESH_SIZE_BIG.x
			and not card.card_representation.global_position.is_equal_approx(draw_start),
			"The draw must grow while travelling immediately, without emerging from the deck"):
		return false
	size_tween.custom_step(0.06)
	playback.tween.custom_step(0.31)
	if not assert_test_true(card.card_representation.global_position.is_equal_approx(Vector3(0, 2, 1))
			and not card.is_small and drawn.is_facedown == initially_facedown and completed.is_empty(),
			"The full-sized drawn card must travel to the center before entering the hand"):
		return false
	if initially_facedown:
		animator._flip_tween.pause()
		animator._flip_tween.custom_step(0.41)
	playback.tween.custom_step(0.15)
	if not assert_test_true(not drawn.is_facedown and not card.is_small
			and card.card_representation.global_position.is_equal_approx(Vector3(0, 2, 1))
			and completed.is_empty(), "The revealed card must pause at the center"):
		return false
	playback.tween.custom_step(0.16)
	playback.tween.custom_step(0.16)
	for _attempt: int in range(120):
		if not completed.is_empty():
			break
		await game.get_tree().process_frame
	return assert_test_true(completed == [true] and drawn.current_zone == GameZone.e.HAND_PLAYER
			and card.card_representation.position.is_zero_approx(),
			"The draw must finish in the hand after the center reveal")

func test_player_draw_reveals_at_center_before_entering_hand() -> bool:
	return await _verify_player_draw_center_preview(true)

func test_face_up_player_draw_previews_at_center() -> bool:
	return await _verify_player_draw_center_preview(false)

func test_staggered_draw_starts_hidden_then_travels_without_emerging() -> bool:
	var data: CardData = createCardFromName("Goblin", GameZone.e.HAND_PLAYER)
	var card: Card = game.game_view.get_card_view(data)
	var animator: CardAnimator = card.getAnimator()
	var start: Vector3 = card.global_position + Vector3(3, 0, 0)
	var playback: CardAnimator.Playback = animator.draw_card(start, Vector3(0, 2, 1),
			card.global_position, 0.3, false, true)
	if not assert_test_true(await playback.wait_until_configured(), "The staggered draw must be configured"):
		return false
	playback.tween.pause()
	playback.tween.set_speed_scale(1.0)
	var scale: Vector3 = card.card_representation.scale
	var initial_size: Vector2 = card.card_representation.mesh.size
	playback.tween.custom_step(0.15)
	if not assert_test_true(not card.card_representation.visible
			and card.card_representation.global_position.is_equal_approx(start)
			and card.card_representation.mesh.size.is_equal_approx(initial_size),
			"A staggered draw must stay hidden at the deck until its delay ends"):
		return false
	playback.tween.custom_step(0.2)
	var size_tween: Tween = animator.size_tween
	if not assert_test_not_null(size_tween, "The delayed draw must grow when travel begins"):
		return false
	size_tween.pause()
	size_tween.set_speed_scale(1.0)
	size_tween.custom_step(0.05)
	if not assert_test_true(card.card_representation.visible
			and card.card_representation.scale.is_equal_approx(scale)
			and card.card_representation.mesh.size.x > initial_size.x
			and card.card_representation.mesh.size.x < CardAnimator.CARD_MESH_SIZE_BIG.x
			and not card.card_representation.global_position.is_equal_approx(start),
			"The delayed card must grow while travelling without emerging from the deck"):
		return false
	return assert_test_true(await animator.cancel_animation().wait(),
			"The staggered draw must still finish when interrupted")

func test_opponent_draw_remains_hidden_without_center_preview() -> bool:
	var data: CardData = createCardFromName("Goblin", GameZone.e.HAND_COMMANDER, false)
	var card: Card = game.game_view.get_card_view(data)
	card.setFlip(false)
	var entries: Array[Dictionary] = [{
		"target": data,
		"origin_zone": GameZone.e.DECK_COMMANDER,
		"destination_zone": GameZone.e.HAND_COMMANDER
	}]
	var playbacks: Array[CardAnimator.Playback] = game.game_view._start_draw_animations(
			entries, game.game_view.commander_hand, false)
	if not assert_test_equal(playbacks.size(), 1, "The opponent draw must start one animation"):
		return false
	var playback: CardAnimator.Playback = playbacks[0]
	if not assert_test_true(await playback.wait_until_configured(), "Opponent draw must be configured before stepping"):
		return false
	playback.tween.pause()
	playback.tween.set_speed_scale(1.0)
	playback.tween.custom_step(1.21)
	if not assert_test_true(await playback.wait(), "Opponent draw must finish"):
		return false
	return assert_test_true(playback.status == CardAnimator.Playback.Status.COMPLETED
			and data.is_facedown and card.card_representation.position.is_zero_approx(),
			"The opponent draw must remain face down and travel directly to its hand")

func test_interrupted_player_draw_does_not_reveal_card_moved_to_deck() -> bool:
	var other_data: CardData = createCardFromName("Goblin", GameZone.e.LOCATION_3_PLAYER_CAMP)
	var other_animator: CardAnimator = game.game_view.get_card_view(other_data).getAnimator()
	var other: CardAnimator.Playback = other_animator.hold_presentation()
	if not assert_test_true(await _wait_for_view_playback_configured(other), "Independent animation must start"):
		return false
	other.tween.pause()
	clear_test_zone(GameZone.e.DECK_PLAYER)
	var template: CardData = CardLoaderAL.parse_card_data(
		"Name:Stale draw reveal fixture\nTypes:Creature\nPower:1\nToughness:1")
	var drawn: CardData = game.runtime.createCardData(template, GameZone.e.DECK_PLAYER, true)
	game.runtime.event_batch_depth += 1
	await game.runtime.drawCard(1, true, "Combat")
	var card: Card = game.game_view.get_card_view(drawn)
	if not assert_test_not_null(card, "The draw must prepare a card view"):
		return false
	card.setFlip(false)
	var animator: CardAnimator = card.getAnimator()
	var starts: Array[CardAnimator.Playback] = []
	animator.gameplay_started.connect(func(playback: CardAnimator.Playback) -> void:
		if animator._current_animation_name == "draw_card":
			playback.tween.pause()
			starts.append(playback))
	game.runtime.event_batch_depth -= 1
	var completed: Array[bool] = []
	_start_trigger_drain(completed)
	for _frame: int in range(120):
		if not starts.is_empty():
			break
		await game.get_tree().process_frame
	if not assert_test_true(starts.size() == 1 and drawn.is_facedown
			and card.card_cover.visible and not card.card_2d.visible and completed.is_empty(),
			"A face-down draw must be paused before its reveal"):
		return false
	if not assert_test_true(game.game_data.move_card(drawn, GameZone.e.DECK_PLAYER) >= 0
			and drawn.current_zone == GameZone.e.DECK_PLAYER and drawn.is_facedown,
			"The model card must move back to the hidden deck before the draw is interrupted"):
		return false
	if not assert_test_true(await _wait_for_view_playback_completion(starts[0]),
			"The superseded draw must settle"):
		return false
	for _frame: int in range(120):
		if not completed.is_empty():
			break
		await game.get_tree().process_frame
	if not assert_test_true(completed == [true] and drawn.current_zone == GameZone.e.DECK_PLAYER
			and drawn.is_facedown and card.card_cover.visible and not card.card_2d.visible
			and other.status == CardAnimator.Playback.Status.RUNNING,
			"Finishing the stale draw must not reveal the hidden card or wait for another card"):
		return false
	return assert_test_true(await _wait_for_view_playback_completion(other_animator.cancel_animation()),
			"The independent animation must settle during cleanup")

func test_face_up_opponent_draw_is_visually_hidden_without_mutating_data() -> bool:
	var data: CardData = createCardFromName("Goblin", GameZone.e.HAND_COMMANDER, false)
	var card: Card = game.game_view.get_card_view(data)
	data.text_box = "Haste."
	var other_data: CardData = createCardFromName("Goblin", GameZone.e.LOCATION_3_PLAYER_CAMP)
	var other_animator: CardAnimator = game.game_view.get_card_view(other_data).getAnimator()
	var other: CardAnimator.Playback = other_animator.hold_presentation()
	if not assert_test_true(await _wait_for_view_playback_configured(other), "Independent animation must start"):
		return false
	other.tween.pause()
	card.setFlip(true)
	var popup: CardPopupManager = game.player_control.card_popup_manager
	popup.show_card_popup(card)
	await game.get_tree().create_timer(0.4).timeout
	if not assert_test_true(not popup._card_back.visible and not popup.keyword_panels.is_empty(),
			"An explicitly revealed opponent card must initially show its front and keywords"):
		return false
	var animator: CardAnimator = card.getAnimator()
	animator.gameplay_started.connect(func(playback: CardAnimator.Playback) -> void:
		if animator._current_animation_name == "draw_card":
			playback.tween.set_speed_scale(1.0)
			playback.tween.pause())
	var entries: Array[Dictionary] = [{
		"target": data,
		"origin_zone": GameZone.e.DECK_COMMANDER,
		"destination_zone": GameZone.e.HAND_COMMANDER
	}]
	var playbacks: Array[CardAnimator.Playback] = game.game_view._start_draw_animations(
			entries, game.game_view.commander_hand, false)
	if not assert_test_equal(playbacks.size(), 1, "The opponent draw must start one animation"):
		return false
	var playback: CardAnimator.Playback = playbacks[0]
	if not assert_test_true(await _wait_for_view_playback_configured(playback), "Opponent draw must be configured"):
		return false
	if not assert_test_true(not data.is_facedown and card.card_cover.visible and not card.card_2d.visible
			and card.card_representation.global_position.is_equal_approx(game.game_view.deck_opponent.global_position),
			"The opponent draw must show the card back at the deck without changing stored face state"):
		return false
	await game.get_tree().create_timer(0.4).timeout
	var popup_hidden: bool = popup._card_back.visible and not popup.card_in_popup.background.visible \
			and popup.card_in_popup.cardData == null and popup.keyword_panels.is_empty()
	if not assert_test_true(popup_hidden and not data.is_facedown,
			"Inspecting the opponent draw must show its back without disclosing keywords or changing its face state"):
		return false
	playback.tween.custom_step(0.2)
	if not assert_test_true(not data.is_facedown and card.card_cover.visible and not card.card_2d.visible
			and not card.card_representation.global_position.is_equal_approx(Vector3(0, 2, 1)),
			"The in-flight opponent card must remain hidden without visiting the center preview"):
		return false
	animator.size_tween.pause()
	animator.size_tween.set_speed_scale(1.0)
	animator.size_tween.custom_step(0.11)
	for _frame: int in range(120):
		if not animator._size_lane.active and animator._size_lane.pending.is_empty():
			break
		await game.get_tree().process_frame
	playback.tween.custom_step(0.21)
	animator.size_tween.pause()
	animator.size_tween.set_speed_scale(1.0)
	animator.size_tween.custom_step(0.05)
	playback.tween.custom_step(0.05)
	if not assert_test_true(playback.status == CardAnimator.Playback.Status.RUNNING
			and card.card_representation.mesh.size.x < CardAnimator.CARD_MESH_SIZE_BIG.x
			and card.card_representation.mesh.size.x > CardAnimator.CARD_MESH_SIZE_SMALL.x,
			"The opponent card must shrink smoothly after reaching its hand"):
		return false
	animator.size_tween.custom_step(0.11)
	playback.tween.custom_step(0.11)
	if not assert_test_true(await _wait_for_view_playback_completion(playback), "Opponent draw must settle"):
		return false
	if not assert_test_true(not data.is_facedown and card.card_cover.visible and not card.card_2d.visible
			and card.get_parent() == game.game_view.commander_hand
			and card.card_representation.position.is_zero_approx()
			and other.status == CardAnimator.Playback.Status.RUNNING,
			"The card must arrive hidden without changing stored face state or waiting for another card"):
		return false
	card.setFlip(true)
	await game.get_tree().create_timer(0.4).timeout
	if not assert_test_true(not card.card_cover.visible and card.card_2d.visible
			and not popup._card_back.visible and popup.card_in_popup.cardData == data
			and not popup.keyword_panels.is_empty(),
			"An explicit reveal must clear draw concealment on the card and its open popup"):
		return false
	popup.hide_popup()
	return assert_test_true(await _wait_for_view_playback_completion(other_animator.cancel_animation()),
			"The independent animation must settle during cleanup")

func test_opponent_draw_concealment_survives_hidden_deck_transition() -> bool:
	clear_test_zone(GameZone.e.DECK_OPPONENT)
	var template: CardData = CardLoaderAL.parse_card_data(
		"Name:Opponent draw privacy fixture\nTypes:Creature\nPower:1\nToughness:10\nCardText:Haste.")
	var drawn: CardData = game.runtime.createCardData(template, GameZone.e.DECK_OPPONENT, false)
	drawn.is_facedown = false
	var provider: CardData = game.runtime.createCardData(template, GameZone.e.GRAVEYARD_PLAYER, true)
	var owner_change := _FirstDrawOwnerChange.new(provider, {"EventType": EffectType.Type.DRAW}, {})
	game.runtime.replacements.register_replacement_effect(owner_change)
	game.runtime.event_batch_depth += 1
	var result: Dictionary = await game.runtime.drawCard(1, true, "Combat")
	game.runtime.replacements.unregister_replacement_effect(owner_change)
	if not assert_test_true(result.get("cards", []) == [drawn]
			and drawn.current_zone == GameZone.e.HAND_COMMANDER,
			"The test-owned opponent card must complete a real draw into the opponent hand"):
		return false
	var card: Card = game.game_view.get_card_view(drawn)
	if not assert_test_not_null(card, "The deferred opponent draw must prepare its UNKNOWN-zone view"):
		return false
	var popup: CardPopupManager = game.player_control.card_popup_manager
	popup.show_card_popup(card)
	await game.get_tree().create_timer(0.4).timeout
	if not assert_test_true(drawn.is_facedown == false and card.card_cover.visible
			and not card.card_2d.visible and popup._card_back.visible
			and popup.card_in_popup.cardData == null and popup.keyword_panels.is_empty(),
			"A face-up opponent draw and its open popup must both remain concealed"):
		return false
	var deck_move_starts: Array[CardAnimator.Playback] = []
	card.getAnimator().gameplay_started.connect(func(playback: CardAnimator.Playback) -> void:
		playback.tween.set_speed_scale(1.0)
		playback.tween.pause()
		deck_move_starts.append(playback), CONNECT_ONE_SHOT)
	var deck_move: Array[bool] = []
	_move_card_for_batch_test(drawn, GameZone.e.DECK_OPPONENT, deck_move)
	for _frame: int in range(120):
		if not deck_move_starts.is_empty():
			break
		await game.get_tree().process_frame
	if not assert_test_true(deck_move_starts.size() == 1
			and drawn.current_zone == GameZone.e.DECK_OPPONENT
			and card.get_parent() == game.game_view.deck_opponent,
			"The actual prepared draw view must travel from UNKNOWN into the hidden deck"):
		return false
	await game.get_tree().create_timer(0.4).timeout
	if not assert_test_true(drawn.is_facedown == false and card.card_cover.visible
			and not card.card_2d.visible and popup._card_back.visible
			and popup.card_in_popup.cardData == null and popup.keyword_panels.is_empty(),
			"Transitioning the face-up draw into a hidden deck must not disclose it in the view or popup"):
		return false
	deck_move_starts[0].tween.custom_step(2.0)
	for _frame: int in range(120):
		if not deck_move.is_empty():
			break
		await game.get_tree().process_frame
	if not assert_test_true(deck_move == [true] and game.game_view.get_card_view(drawn) == null,
			"The hidden-deck movement must finish and release its temporary view"):
		return false
	popup.hide_popup()
	var public_view: Card = game.game_view._get_or_create_card_for_zone_move(
		drawn, GameZone.e.DECK_OPPONENT)
	if not assert_test_not_null(public_view, "A later public movement must create its own view"):
		return false
	var public_starts: Array[CardAnimator.Playback] = []
	public_view.getAnimator().gameplay_started.connect(func(playback: CardAnimator.Playback) -> void:
		playback.tween.set_speed_scale(1.0)
		playback.tween.pause()
		public_starts.append(playback), CONNECT_ONE_SHOT)
	var public_move: Array[bool] = []
	_move_card_for_batch_test(drawn, GameZone.e.GRAVEYARD_OPPONENT, public_move)
	for _frame: int in range(120):
		if not public_starts.is_empty():
			break
		await game.get_tree().process_frame
	if not assert_test_true(public_starts.size() == 1 and public_view.card_2d.visible
			and not public_view.card_cover.visible and public_view.is_display_face_up(),
			"A later public movement must use its normal face-up presentation"):
		return false
	popup.show_card_popup(public_view)
	public_view.setFlip(true)
	await game.get_tree().create_timer(0.4).timeout
	if not assert_test_true(not popup._card_back.visible
			and popup.card_in_popup.cardData == drawn and not popup.keyword_panels.is_empty(),
			"Explicitly revealing the publicly moving card must restore its popup face and keywords"):
		return false
	public_starts[0].tween.custom_step(2.0)
	for _frame: int in range(120):
		if not public_move.is_empty():
			break
		await game.get_tree().process_frame
	popup.hide_popup()
	game.runtime.event_batch_depth -= 1
	return assert_test_true(public_move == [true] and drawn.current_zone == GameZone.e.GRAVEYARD_OPPONENT,
			"The later public movement must settle normally")

func test_explicit_reveal_before_deferred_opponent_draw_is_preserved() -> bool:
	clear_test_zone(GameZone.e.DECK_OPPONENT)
	var template: CardData = CardLoaderAL.parse_card_data(
		"Name:Explicit opponent reveal fixture\nTypes:Creature\nPower:1\nToughness:10\nCardText:Haste.")
	var drawn: CardData = game.runtime.createCardData(template, GameZone.e.DECK_OPPONENT, false)
	drawn.is_facedown = false
	var provider: CardData = game.runtime.createCardData(template, GameZone.e.GRAVEYARD_PLAYER, true)
	var owner_change := _FirstDrawOwnerChange.new(provider, {"EventType": EffectType.Type.DRAW}, {})
	game.runtime.replacements.register_replacement_effect(owner_change)
	game.runtime.event_batch_depth += 1
	var result: Dictionary = await game.runtime.drawCard(1, true, "Combat")
	game.runtime.replacements.unregister_replacement_effect(owner_change)
	var card: Card = game.game_view.get_card_view(drawn)
	if not assert_test_true(result.get("cards", []) == [drawn] and is_instance_valid(card),
			"The opponent draw must be prepared before its deferred presentation starts"):
		return false
	card.setFlip(true)
	var popup: CardPopupManager = game.player_control.card_popup_manager
	popup.show_card_popup(card)
	await game.get_tree().create_timer(0.4).timeout
	if not assert_test_true(card.card_2d.visible and not card.card_cover.visible
			and not popup._card_back.visible and popup.card_in_popup.cardData == drawn
			and not popup.keyword_panels.is_empty(),
			"An explicit reveal after draw preparation must display the card and popup"):
		return false
	var starts: Array[CardAnimator.Playback] = []
	card.getAnimator().gameplay_started.connect(func(playback: CardAnimator.Playback) -> void:
		if card.getAnimator()._current_animation_name == "draw_card":
			playback.tween.set_speed_scale(1.0)
			playback.tween.pause()
			starts.append(playback))
	game.runtime.event_batch_depth -= 1
	var completed: Array[bool] = []
	_start_trigger_drain(completed)
	for _frame: int in range(120):
		if not starts.is_empty():
			break
		await game.get_tree().process_frame
	await game.get_tree().create_timer(0.4).timeout
	if not assert_test_true(starts.size() == 1 and not drawn.is_facedown
			and card.card_2d.visible and not card.card_cover.visible
			and not popup._card_back.visible and popup.card_in_popup.cardData == drawn
			and not popup.keyword_panels.is_empty(),
			"Starting the deferred draw must not overwrite an explicit reveal on the card or popup"):
		return false
	starts[0].tween.custom_step(3.0)
	for _frame: int in range(120):
		if not completed.is_empty():
			break
		await game.get_tree().process_frame
	popup.hide_popup()
	return assert_test_true(completed == [true],
			"The explicitly revealed opponent draw must finish normally")

func _run_cancellable_view_move(_session: InteractionCoordinator.Session, card: CardData,
		origin: GameZone.e, destination: GameZone.e, completed: Array[bool]) -> void:
	if game.game_data.move_card(card, destination) < 0:
		completed.append(false)
		return
	await game.runtime.presentation.move_card(card, origin, destination, -1)
	completed.append(true)

func _start_cancellable_view_move(card: CardData, origin: GameZone.e, destination: GameZone.e,
		completed: Array[bool]) -> void:
	await game.interactions.run(InteractionCoordinator.Kind.ABILITY,
		_run_cancellable_view_move.bind(card, origin, destination, completed))

func test_cancelled_move_waiting_for_predecessor_does_not_start_normally() -> bool:
	var template: CardData = CardLoaderAL.parse_card_data(
		"Name:Cancelled queued movement fixture\nTypes:Creature\nPower:1\nToughness:10")
	var data: CardData = game.runtime.createCardData(
		template, GameZone.e.LOCATION_1_PLAYER_CAMP, true)
	var card: Card = game.game_view.get_card_view(data)
	var animator: CardAnimator = card.getAnimator()
	var predecessor: CardAnimator.Playback = animator.move_to_position(Vector3(0.7, 0.1, 0.2), 5.0)
	if not assert_test_true(await _wait_for_view_playback_configured(predecessor),
			"The direct animator predecessor must configure before the cancellable move"):
		return false
	predecessor.tween.pause()
	var starts: Array[CardAnimator.Playback] = []
	animator.gameplay_started.connect(func(playback: CardAnimator.Playback) -> void:
		playback.tween.set_speed_scale(1.0)
		playback.tween.pause()
		starts.append(playback))
	var presentation: GameScenePresentation = game.runtime.presentation as GameScenePresentation
	if not assert_test_false(presentation._pending_movements.has(data),
			"The direct animator predecessor must not be a presentation movement entry"):
		return false
	var other_data: CardData = game.runtime.createCardData(
		template, GameZone.e.LOCATION_3_PLAYER_CAMP, true)
	var other_animator: CardAnimator = game.game_view.get_card_view(other_data).getAnimator()
	var other: CardAnimator.Playback = other_animator.hold_presentation()
	if not assert_test_true(await _wait_for_view_playback_configured(other),
			"The unrelated card animation must start independently"):
		return false
	other.tween.pause()
	var cancelled_move: Array[bool] = []
	var origin: GameZone.e = data.current_zone
	_start_cancellable_view_move(data, origin, GameZone.e.HAND_PLAYER, cancelled_move)
	if not assert_test_true(data.current_zone == GameZone.e.HAND_PLAYER
			and presentation._pending_movements.has(data)
			and predecessor.status == CardAnimator.Playback.Status.RUNNING
			and predecessor.interruption_requested and cancelled_move.is_empty(),
			"The committed movement must be inside finish_card_animations while its direct predecessor is pending"):
		return false
	game.interactions.cancel_current()
	for _frame: int in range(120):
		if not cancelled_move.is_empty():
			break
		await game.get_tree().process_frame
	if not assert_test_true(cancelled_move == [true] and starts.size() == 1
			and starts[0].status == CardAnimator.Playback.Status.COMPLETED
			and predecessor.status == CardAnimator.Playback.Status.COMPLETED
			and not presentation._pending_movements.has(data)
			and card.get_parent() == game.game_view.player_hand
			and card.card_representation.position.is_zero_approx()
			and other.status == CardAnimator.Playback.Status.RUNNING,
			"Cancellation must finish the committed successor at its destination without interrupting another card"):
		return false
	return assert_test_true(await _wait_for_view_playback_completion(other_animator.cancel_animation()),
			"The unrelated card animation must settle during cleanup")

func _start_scene_move_for_view_test(card: CardData, origin: GameZone.e,
		destination: GameZone.e, completed: Array[bool]) -> void:
	await game.runtime.presentation.move_card(card, origin, destination, -1)
	completed.append(true)

func _start_draw_preparation_for_view_test(card: CardData, origin: GameZone.e,
		destination: GameZone.e, completed: Array[bool]) -> void:
	await game.runtime.presentation.prepare_drawn_card(card, origin, destination)
	completed.append(true)

func test_redraw_waits_for_movement_into_deck_and_uses_actual_endpoint() -> bool:
	clear_test_zone(GameZone.e.DECK_PLAYER)
	var template: CardData = CardLoaderAL.parse_card_data(
		"Name:Concurrent redraw fixture\nTypes:Creature\nPower:1\nToughness:10")
	var drawn: CardData = game.runtime.createCardData(
		template, GameZone.e.LOCATION_1_PLAYER_CAMP, true)
	var card: Card = game.game_view.get_card_view(drawn)
	var origin: GameZone.e = drawn.current_zone
	var origin_parent: Node = card.get_parent()
	var animator: CardAnimator = card.getAnimator()
	var predecessor: CardAnimator.Playback = animator.move_to_position(Vector3(0.6, 0.1, 0.2), 5.0)
	if not assert_test_true(await _wait_for_view_playback_configured(predecessor),
			"The direct predecessor must be configured before the deck movement"):
		return false
	predecessor.tween.pause()
	var movement_starts: Array[CardAnimator.Playback] = []
	animator.gameplay_started.connect(func(playback: CardAnimator.Playback) -> void:
		if playback == predecessor:
			return
		playback.tween.set_speed_scale(1.0)
		playback.tween.pause()
		movement_starts.append(playback))
	var presentation: GameScenePresentation = game.runtime.presentation as GameScenePresentation
	var movement_result: Array[bool] = []
	if not assert_test_true(game.game_data.move_card(drawn, GameZone.e.DECK_PLAYER) >= 0,
			"The model must commit the deck entry before its view movement starts"):
		return false
	_start_scene_move_for_view_test(drawn, origin, GameZone.e.DECK_PLAYER, movement_result)
	if not assert_test_true(presentation._pending_movements.has(drawn)
			and predecessor.status == CardAnimator.Playback.Status.RUNNING
			and predecessor.interruption_requested and card.get_parent() == origin_parent,
			"The deck move must be awaiting the direct predecessor at its pre-reparent barrier"):
		return false
	if not assert_test_true(game.game_data.move_card(drawn, GameZone.e.HAND_PLAYER) >= 0,
			"The concurrent redraw must commit its hand destination while the deck move is waiting"):
		return false
	var draw_prepared: Array[bool] = []
	_start_draw_preparation_for_view_test(
		drawn, GameZone.e.DECK_PLAYER, GameZone.e.HAND_PLAYER, draw_prepared)
	if not assert_test_true(drawn.current_zone == GameZone.e.HAND_PLAYER
			and predecessor.status == CardAnimator.Playback.Status.RUNNING
			and card.get_parent() == origin_parent and movement_result.is_empty()
			and draw_prepared.is_empty(),
			"Redraw preparation must remain pending without reparenting while the same predecessor is pending"):
		return false
	var deck: Deck = game.game_view.deck
	var deck_endpoint: Vector3 = deck.global_position
	for _frame: int in range(120):
		if not movement_starts.is_empty():
			break
		await game.get_tree().process_frame
	if not assert_test_true(movement_starts.size() == 1
			and predecessor.status == CardAnimator.Playback.Status.COMPLETED
			and card.get_parent() == deck and movement_result.is_empty()
			and draw_prepared.is_empty(),
			"The movement may reparent only after its predecessor settles, while redraw remains blocked"):
		return false
	var movement: CardAnimator.Playback = movement_starts[0]
	var movement_position: Vector3 = card.card_representation.global_position
	if not assert_test_true(not movement_position.is_equal_approx(deck_endpoint),
			"The in-flight deck movement must remain short of its actual endpoint"):
		return false
	var movement_end_parents: Array[Node] = []
	var movement_end_positions: Array[Vector3] = []
	movement.tween.finished.connect(func() -> void:
		movement_end_parents.append(card.get_parent())
		movement_end_positions.append(card.card_representation.global_position),
		CONNECT_ONE_SHOT)
	for _frame: int in range(4):
		await game.get_tree().process_frame
	if not assert_test_true(card.get_parent() == deck
			and card.card_representation.global_position.is_equal_approx(movement_position)
			and movement.status == CardAnimator.Playback.Status.RUNNING
			and movement_result.is_empty() and draw_prepared.is_empty(),
			"The concurrent redraw must not reparent while the deck movement itself is still running"):
		return false
	movement.tween.custom_step(2.0)
	for _frame: int in range(120):
		if not movement_result.is_empty() and not draw_prepared.is_empty():
			break
		await game.get_tree().process_frame
	if not assert_test_true(movement_result == [true] and draw_prepared == [true]
			and movement_end_parents == [deck] and movement_end_positions.size() == 1
			and movement_end_positions[0].is_equal_approx(deck_endpoint),
			"The deck movement must finish at the real endpoint in its deck parent before redraw preparation"):
		return false
	if not assert_test_true(game.game_view.get_card_view(drawn) == card
			and card.get_parent() == game.game_view
			and card.card_representation.global_position.is_equal_approx(deck_endpoint)
			and not presentation._pending_movements.has(drawn),
			"Redraw preparation may reparent only after the completed deck movement preserves its endpoint"):
		return false
	return true

func test_deferred_opponent_redraw_is_concealed_at_zone_commit() -> bool:
	clear_test_zone(GameZone.e.DECK_OPPONENT)
	var template: CardData = CardLoaderAL.parse_card_data(
		"Name:Commit-time opponent conceal fixture\nTypes:Creature\nPower:1\nToughness:10\nCardText:Haste.")
	var drawn: CardData = game.runtime.createCardData(template, GameZone.e.DECK_OPPONENT, false)
	drawn.is_facedown = false
	var view: Card = game.game_view.create_card_view(drawn, GameZone.e.UNKNOWN)
	game.game_view.add_child(view)
	view.global_position = game.game_view.deck_opponent.global_position
	view.setFlip(true)
	var popup: CardPopupManager = game.player_control.card_popup_manager
	popup.show_card_popup(view)
	await game.get_tree().create_timer(0.4).timeout
	if not assert_test_true(view.card_2d.visible and not view.card_cover.visible
			and not popup._card_back.visible and popup.card_in_popup.cardData == drawn
			and not popup.keyword_panels.is_empty(),
			"The existing opponent-deck view and popup must be face-up before the deferred redraw"):
		return false
	var commit_states: Array[Dictionary] = []
	var on_zone_changed: Callable = func(zone: GameZone.e, card: CardData, added: bool,
			deferred_draw: bool) -> void:
		if zone != GameZone.e.HAND_COMMANDER or card != drawn or not added:
			return
		commit_states.append({
			"deferred": deferred_draw,
			"zone": card.current_zone,
			"cover": view.card_cover.visible,
			"front": view.card_2d.visible,
			"popup_back": popup._card_back.visible,
			"popup_data": popup.card_in_popup.cardData,
			"keywords": popup.keyword_panels.size(),
		})
	game.game_data.zone_card_changed.connect(on_zone_changed)
	var moved: Array[bool] = []
	_move_card_for_batch_test(drawn, GameZone.e.HAND_COMMANDER, moved)
	for _frame: int in range(240):
		if not commit_states.is_empty() and not moved.is_empty():
			break
		await game.get_tree().process_frame
	game.game_data.zone_card_changed.disconnect(on_zone_changed)
	popup.hide_popup()
	if not assert_test_equal(commit_states.size(), 1,
			"The actual deferred opponent redraw must publish one hand-zone commit"):
		return false
	var at_commit: Dictionary = commit_states[0]
	if not assert_test_true(at_commit["deferred"] and at_commit["zone"] == GameZone.e.HAND_COMMANDER
			and at_commit["cover"] and not at_commit["front"] and at_commit["popup_back"]
			and at_commit["popup_data"] == null and at_commit["keywords"] == 0,
			"The existing face-up view and open popup must already be concealed synchronously at deferred commit"):
		return false
	var queue_done: Array[bool] = []
	_start_trigger_drain(queue_done)
	for _frame: int in range(300):
		if not queue_done.is_empty():
			break
		await game.get_tree().process_frame
	return assert_test_true(moved == [true] and queue_done == [true]
			and drawn.current_zone == GameZone.e.HAND_COMMANDER,
			"The concealed deferred redraw must complete its normal hand presentation")

func _run_scoped_deck_entry(_session: InteractionCoordinator.Session, card: CardData,
		origin: GameZone.e, completed: Array[bool]) -> void:
	completed.append(await game.runtime.execute_move_card(
		card, GameZone.e.DECK_OPPONENT, origin))

func _start_scoped_deck_entry(card: CardData, origin: GameZone.e,
		completed: Array[bool]) -> void:
	await game.interactions.run(InteractionCoordinator.Kind.ABILITY,
		_run_scoped_deck_entry.bind(card, origin, completed), card)

func _run_scoped_opponent_redraw(_session: InteractionCoordinator.Session, card: CardData,
		completed: Array[bool]) -> void:
	completed.append(await game.runtime.execute_move_card(
		card, GameZone.e.HAND_COMMANDER, GameZone.e.DECK_OPPONENT, -1, "Draw"))

func _start_scoped_opponent_redraw(parent: InteractionCoordinator.Session, card: CardData,
		completed: Array[bool]) -> void:
	await game.interactions.run(InteractionCoordinator.Kind.ABILITY,
		_run_scoped_opponent_redraw.bind(card, completed), card, parent)

func test_cancelled_deferred_redraw_settles_after_other_scope_movement() -> bool:
	var template: CardData = CardLoaderAL.parse_card_data(
		"Name:Cross-scope redraw fixture\nTypes:Creature\nPower:1\nToughness:10")
	var drawn: CardData = game.runtime.createCardData(
		template, GameZone.e.LOCATION_1_OPPONENT_CAMP, false)
	drawn.is_facedown = true
	var view: Card = game.game_view.get_card_view(drawn)
	var origin: GameZone.e = drawn.current_zone
	var movement_starts: Array[CardAnimator.Playback] = []
	var animator: CardAnimator = view.getAnimator()
	animator.gameplay_started.connect(func(playback: CardAnimator.Playback) -> void:
		if animator._current_animation_name == "move_to_position":
			playback.tween.set_speed_scale(1.0)
			playback.tween.pause()
			movement_starts.append(playback))
	var other_data: CardData = game.runtime.createCardData(
		template, GameZone.e.LOCATION_3_PLAYER_CAMP, true)
	var other_animator: CardAnimator = game.game_view.get_card_view(other_data).getAnimator()
	var unrelated: CardAnimator.Playback = other_animator.hold_presentation()
	if not assert_test_true(await _wait_for_view_playback_configured(unrelated),
			"Unrelated work must be running before the nested redraw is cancelled"):
		return false
	unrelated.tween.pause()
	var predecessor_result: Array[bool] = []
	_start_scoped_deck_entry(drawn, origin, predecessor_result)
	for _frame: int in range(120):
		if not movement_starts.is_empty():
			break
		await game.get_tree().process_frame
	if not assert_test_true(movement_starts.size() == 1
			and drawn.current_zone == GameZone.e.DECK_OPPONENT
			and view.get_parent() == game.game_view.deck_opponent
			and movement_starts[0].status == CardAnimator.Playback.Status.RUNNING,
			"The parent interaction must own a paused, committed movement into the opponent deck"):
		return false
	var parent_session: InteractionCoordinator.Session = game.interactions.current()
	var redraw_result: Array[bool] = []
	_start_scoped_opponent_redraw(parent_session, drawn, redraw_result)
	var redraw_session: InteractionCoordinator.Session = game.interactions.current()
	for _frame: int in range(120):
		if drawn.current_zone == GameZone.e.HAND_COMMANDER \
				and game.game_view._pending_hand_draws.has(drawn):
			break
		await game.get_tree().process_frame
	var pending_draw: Dictionary = game.game_view._pending_hand_draws.get(drawn, {})
	if not assert_test_true(redraw_session != null and redraw_session != parent_session
			and redraw_session.parent == parent_session
			and drawn.current_zone == GameZone.e.HAND_COMMANDER
			and pending_draw.get("scope") == redraw_session.cancellation
			and view.get_parent() == game.game_view.deck_opponent
			and movement_starts[0].status == CardAnimator.Playback.Status.RUNNING
			and redraw_result.is_empty(),
			"The child draw scope must commit its own intent while waiting on the other scope's movement"):
		return false
	game.interactions.cancel_current()
	for _frame: int in range(4):
		await game.get_tree().process_frame
	if not assert_test_true(game.interactions.current() == parent_session
			and view.get_parent() == game.game_view.deck_opponent
			and movement_starts[0].status == CardAnimator.Playback.Status.RUNNING
			and unrelated.status == CardAnimator.Playback.Status.RUNNING,
			"Cancelling only the redraw scope must defer settlement without interrupting either predecessor or unrelated work"):
		return false
	movement_starts[0].tween.custom_step(2.0)
	for _frame: int in range(240):
		if not predecessor_result.is_empty() and view.get_parent() == game.game_view.commander_hand:
			break
		await game.get_tree().process_frame
	if not assert_test_true(predecessor_result == [true]
			and movement_starts[0].status == CardAnimator.Playback.Status.COMPLETED
			and drawn.current_zone == GameZone.e.HAND_COMMANDER
			and view.get_parent() == game.game_view.commander_hand
			and game.game_view.get_card_view(drawn) == view
			and view.card_representation.position.is_zero_approx()
			and not game.game_view._pending_hand_draws.has(drawn)
			and unrelated.status == CardAnimator.Playback.Status.RUNNING,
			"The cancelled committed redraw must settle into its hand after the predecessor completes"):
		return false
	return assert_test_true(await _wait_for_view_playback_completion(
		other_animator.cancel_animation()),
		"Unrelated work must settle only during test cleanup")

func test_reset_defers_unprepared_draw_until_preceding_move_finishes() -> bool:
	var template: CardData = CardLoaderAL.parse_card_data(
		"Name:Reset redraw fixture\nTypes:Creature\nPower:1\nToughness:10")
	var data: CardData = game.runtime.createCardData(template, GameZone.e.LOCATION_1_PLAYER_CAMP, true)
	var card: Card = game.game_view.get_card_view(data)
	var origin: GameZone.e = data.current_zone
	var starts: Array[CardAnimator.Playback] = []
	card.getAnimator().gameplay_started.connect(func(playback: CardAnimator.Playback) -> void:
		playback.tween.set_speed_scale(1.0)
		playback.tween.pause()
		starts.append(playback))
	if not assert_test_true(game.game_data.move_card(data, GameZone.e.DECK_PLAYER) >= 0,
			"The deck movement must be committed"):
		return false
	var moved: Array[bool] = []
	_start_scene_move_for_view_test(data, origin, GameZone.e.DECK_PLAYER, moved)
	for _frame: int in range(120):
		if not starts.is_empty():
			break
		await game.get_tree().process_frame
	if not assert_test_true(starts.size() == 1 and card.get_parent() == game.game_view.deck,
			"The deck movement must start before the redraw"):
		return false
	if not assert_test_true(game.game_data.move_card(data, GameZone.e.HAND_PLAYER, -1, -1, true) >= 0,
			"The deferred redraw must be committed"):
		return false
	var prepared: Array[bool] = []
	_start_draw_preparation_for_view_test(data, GameZone.e.DECK_PLAYER, GameZone.e.HAND_PLAYER, prepared)
	var position_before: Vector3 = card.card_representation.global_position
	game.game_data.reset_game()
	if not assert_test_true(card.get_parent() == game.game_view.deck
			and card.card_representation.global_position.is_equal_approx(position_before)
			and starts[0].status == CardAnimator.Playback.Status.RUNNING
			and prepared.is_empty() and game.game_view._pending_hand_draws.has(data),
			"Reset must not reparent an unprepared draw while its predecessor is running"):
		return false
	starts[0].tween.custom_step(2.0)
	for _frame: int in range(120):
		if not prepared.is_empty():
			break
		await game.get_tree().process_frame
	return assert_test_true(moved == [true] and prepared == [true]
			and card.get_parent() == game.game_view.player_hand
			and card.card_representation.position.is_zero_approx()
			and not game.game_view._pending_hand_draws.has(data),
			"Reset must settle the draw into its hand after the preceding movement completes")

func test_combat_draw_waits_at_deck_until_draw_presentation() -> bool:
	clear_test_zone(GameZone.e.DECK_PLAYER)
	var template: CardData = CardLoaderAL.parse_card_data(
		"Name:Combat draw fixture\nTypes:Creature\nPower:1\nToughness:1")
	var drawn: CardData = game.runtime.createCardData(template, GameZone.e.DECK_PLAYER, true)
	game.runtime.event_batch_depth += 1
	var result: Dictionary = await game.runtime.drawCard(1, true, "Combat")
	var card: Card = game.game_view.get_card_view(drawn)
	if not assert_test_true(result["cards"] == [drawn] and drawn.current_zone == GameZone.e.HAND_PLAYER
			and is_instance_valid(card) and card.get_parent() != game.game_view.player_hand,
			"A collected combat draw must enter the model hand without joining its visual layout"):
		return false
	var deck_position: Vector3 = game.game_view.deck.global_position
	for frame: int in range(3):
		await game.get_tree().process_frame
	if not assert_test_true(card.global_position.is_equal_approx(deck_position)
			and card.getAnimator().current_animation == null,
			"The prepared card must remain at the deck without a premature hand animation"):
		return false
	var animator: CardAnimator = card.getAnimator()
	var arrivals: Array[CardAnimator.Playback] = []
	var on_started: Callable = func(playback: CardAnimator.Playback) -> void:
		if animator._current_animation_name == "draw_card":
			playback.tween.set_speed_scale(1.0)
			playback.tween.pause()
			arrivals.append(playback)
	animator.gameplay_started.connect(on_started)
	game.runtime.event_batch_depth -= 1
	var completed: Array[bool] = []
	_start_trigger_drain(completed)
	for _frame: int in range(120):
		if not arrivals.is_empty():
			break
		await game.get_tree().process_frame
	animator.gameplay_started.disconnect(on_started)
	if not assert_test_true(arrivals.size() == 1 and card.get_parent() == game.game_view.player_hand
			and card.card_representation.global_position.is_equal_approx(deck_position)
			and completed.is_empty(),
			"The draw must reparent the view when its single deck-to-hand animation begins"):
		return false
	arrivals[0].tween.custom_step(3.0)
	for attempt: int in range(120):
		if not completed.is_empty():
			break
		await game.get_tree().process_frame
	return assert_test_true(completed == [true] and arrivals.size() == 1
			and card.get_parent() == game.game_view.player_hand and card.hand_presentation_count == 0,
			"The draw must complete once and release its hand presentation reservation")

func _hold_cancelled_draw(session: InteractionCoordinator.Session, drawn: Array) -> void:
	drawn.append(await game.runtime.drawCard(1, true, "Combat"))
	await session.settled

func _start_cancelled_draw(drawn: Array) -> void:
	await game.interactions.run(InteractionCoordinator.Kind.ABILITY,
		_hold_cancelled_draw.bind(drawn))

func test_cancelled_pending_draw_settles_without_replaying() -> bool:
	clear_test_zone(GameZone.e.DECK_PLAYER)
	var template: CardData = CardLoaderAL.parse_card_data(
		"Name:Cancelled draw fixture\nTypes:Creature\nPower:1\nToughness:1")
	var drawn: CardData = game.runtime.createCardData(template, GameZone.e.DECK_PLAYER, true)
	game.runtime.event_batch_depth += 1
	var results: Array = []
	_start_cancelled_draw(results)
	var view: Card = game.game_view.get_card_view(drawn)
	if not assert_test_true(results.size() == 1 and is_instance_valid(view)
			and view.get_parent() != game.game_view.player_hand,
			"The committed draw must wait outside the hand before cancellation"):
		return false
	game.interactions.cancel_current()
	game.runtime.event_batch_depth -= 1
	if not assert_test_true(view.get_parent() == game.game_view.player_hand
			and not drawn.is_facedown and not game.game_view._pending_hand_draws.has(drawn),
			"Cancelling must settle the committed card into its model hand"):
		return false
	await game.resolve_queue()
	return assert_test_true(view.get_parent() == game.game_view.player_hand
			and view.getAnimator()._current_animation_name != "draw_card",
			"A cancelled pending draw must not replay during a later presentation flush")

func test_pending_draw_reuses_view_and_skips_stale_movement() -> bool:
	clear_test_zone(GameZone.e.DECK_PLAYER)
	var template: CardData = CardLoaderAL.parse_card_data(
		"Name:Reused draw fixture\nTypes:Creature\nPower:1\nToughness:1")
	var drawn: CardData = game.runtime.createCardData(template, GameZone.e.DECK_PLAYER, true)
	var view: Card = game.game_view.create_card_view(drawn)
	game.game_view.add_child(view)
	GameUtility.reparentWithoutMoving(view, game.game_view.player_hand)
	game.runtime.event_batch_depth += 1
	await game.runtime.drawCard(1, true, "Combat")
	if not assert_test_true(game.game_view.get_card_view(drawn) == view
			and view.get_parent() == game.game_view
			and view.global_position.is_equal_approx(game.game_view.deck.global_position),
			"An existing view must be taken out of hand layout and prepared at the deck"):
		return false
	var moved: bool = await game.runtime.execute_move_card(
		drawn, GameZone.e.GRAVEYARD_PLAYER, GameZone.e.HAND_PLAYER)
	game.runtime.event_batch_depth -= 1
	await game.resolve_queue()
	return assert_test_true(moved and drawn.current_zone == GameZone.e.GRAVEYARD_PLAYER
			and not game.game_view._pending_hand_draws.has(drawn)
			and game.game_view.get_card_view(drawn) == null,
			"A card moved again before publication must not replay its stale draw")

func _check_grouped_draw(replacement: ReplacementEffect, expected: int) -> bool:
	clear_test_zone(GameZone.e.DECK_PLAYER)
	var cards: Array[CardData] = []
	for index in range(3):
		cards.append(createCardFromName("Goblin", GameZone.e.DECK_PLAYER))
	if replacement:
		game.runtime.replacements.register_replacement_effect(replacement)
	var results: Array = []
	_start_draw_for_view_test(2 if replacement else 3, results)
	var active_draws: int = 0
	for card_data: CardData in cards:
		var card: Card = game.game_view.get_card_view(card_data)
		if is_instance_valid(card) and card.getAnimator()._current_animation_name == "draw_card":
			active_draws += 1
	var deadline: int = Time.get_ticks_msec() + 5000
	while results.is_empty() and Time.get_ticks_msec() < deadline:
		await test_runner.get_tree().process_frame
	if replacement:
		game.runtime.replacements.unregister_replacement_effect(replacement)
	if not assert_test_false(results.is_empty(), "Draw animation must finish"):
		return false
	if not assert_test_equal(active_draws, expected, "All actual draws should animate in the same batch"):
		return false
	return assert_test_equal(results[0]["cards"].size(), expected, "Only actual draws should be animated")

func test_multiple_draws_animate_as_a_group() -> bool:
	return await _check_grouped_draw(null, 3)

func test_cancelled_draw_is_excluded_from_animation_group() -> bool:
	var provider: CardData = createCardFromName("Goblin", GameZone.e.GRAVEYARD_PLAYER)
	var replacement := _FirstDrawReplacement.new(provider, {"EventType": EffectType.Type.DRAW}, {})
	return await _check_grouped_draw(replacement, 1)

func test_replaced_draws_animate_as_a_group() -> bool:
	var provider: CardData = createCardFromName("Goblin", GameZone.e.GRAVEYARD_PLAYER)
	var replacement := _FirstDrawReplacement.new(provider, {"EventType": EffectType.Type.DRAW}, {
		"svar_data": {"effect_type": "Draw", "parameters": {"Amount": 2}}
	})
	return await _check_grouped_draw(replacement, 3)

func test_redirected_draws_animate_from_each_deck_together() -> bool:
	var provider: CardData = createCardFromName("Goblin", GameZone.e.GRAVEYARD_PLAYER)
	clear_test_zone(GameZone.e.DECK_PLAYER)
	clear_test_zone(GameZone.e.DECK_OPPONENT)
	var player_card: CardData = createCardFromName("Goblin", GameZone.e.DECK_PLAYER)
	var opponent_card: CardData = createCardFromName("Goblin", GameZone.e.DECK_OPPONENT, false)
	var replacement := _FirstDrawOwnerChange.new(provider, {"EventType": EffectType.Type.DRAW}, {})
	game.runtime.replacements.register_replacement_effect(replacement)
	var results: Array = []
	_start_draw_for_view_test(2, results)
	var player_view: Card = game.game_view.get_card_view(player_card)
	var opponent_view: Card = game.game_view.get_card_view(opponent_card)
	var both_animating: bool = is_instance_valid(player_view) and is_instance_valid(opponent_view) \
		and player_view.getAnimator()._current_animation_name == "draw_card" \
		and opponent_view.getAnimator()._current_animation_name == "draw_card"
	var deadline: int = Time.get_ticks_msec() + 5000
	while results.is_empty() and Time.get_ticks_msec() < deadline:
		await test_runner.get_tree().process_frame
	game.runtime.replacements.unregister_replacement_effect(replacement)
	if not assert_test_false(results.is_empty(), "Redirected draw animations must finish"):
		return false
	if not assert_test_true(both_animating, "Draws to both hands should animate together"):
		return false
	if not assert_test_equal(player_card.current_zone, GameZone.e.HAND_PLAYER, "The normal draw reaches the player hand"):
		return false
	return assert_test_equal(opponent_card.current_zone, GameZone.e.HAND_COMMANDER, "The redirected draw reaches the opponent hand")

func test_mixed_event_types_have_separate_presentation_groups() -> bool:
	var target: CardData = createCardFromName("Goblin", GameZone.e.HAND_PLAYER)
	target._power = 10
	target._toughness = 10
	var texts: Array[String] = []
	var timestamps: Array[int] = []
	var observer: Callable = func(child: Node) -> void:
		if child is Label3D:
			texts.append(child.text)
			timestamps.append(Time.get_ticks_msec())
	game.child_entered_tree.connect(observer)
	var result: OperationResult = await game.resolve_effect(_MixedPresentationEffect.new(), {}, target)
	game.child_entered_tree.disconnect(observer)
	if not assert_test_true(result.success, "Mixed effect should resolve"):
		return false
	if not assert_test_equal(target.getDamage(), 2, "Presentation grouping must not reorder rules"):
		return false
	if not assert_test_equal(texts, ["-1", "-2", "+1"], "Damage and healing should be presented in separate type groups"):
		return false
	if not assert_test_true(timestamps[1] - timestamps[0] < 100, "Damage outcomes should start together"):
		return false
	return assert_test_true(timestamps[2] - timestamps[1] < 100, "Healing feedback must start without waiting for damage text to finish")

func test_animation_completion():
	"""Test that card animations complete properly and take measurable time"""
	var card = createCardFromName("goblin pair", GameZone.e.HAND_PLAYER)
	setPlayerGold(3)
	
	var completed: Array = []
	_play_card_for_view_test(card, GameZone.e.LOCATION_1_PLAYER_CAMP, completed)
	if not assert_test_true(completed.is_empty(), "Card play must wait for its presentation"):
		return false
	var deadline: int = Time.get_ticks_msec() + 5000
	while completed.is_empty() and Time.get_ticks_msec() < deadline:
		await test_runner.get_tree().process_frame
	if not assert_test_false(completed.is_empty(), "Card play should complete"):
		return false
	if not assert_test_true(game.game_view.get_card_view(card).card_representation.position.is_zero_approx(), "Completed play must finish at the destination"):
		return false
	assertCardExists("Goblin pair", "play")
	return true

func test_lower_priority_animation_does_not_create_tween() -> bool:
	var card: CardData = createCardFromName("Goblin", GameZone.e.HAND_PLAYER)
	var animator: CardAnimator = game.game_view.get_card_view(card).getAnimator()
	var active: CardAnimator.Playback = animator.move_to_position(Vector3.ZERO, 1.0)
	var count_before: int = test_runner.get_tree().get_processed_tweens().size()
	var rejected: CardAnimator.Playback = animator.lift_and_scale()
	var count_after: int = test_runner.get_tree().get_processed_tweens().size()
	if not assert_test_equal(rejected.status, CardAnimator.Playback.Status.REJECTED, "Lower-priority animation should be rejected"):
		return false
	if not assert_test_equal(count_after, count_before, "Rejected animation must not create an empty tween"):
		return false
	if not assert_test_equal(animator.current_animation, active, "Active animation should remain unchanged"):
		return false
	await active.wait()
	return assert_test_null(animator.current_tween, "Active animation should clear when finished")

func _wait_for_playback(playback: CardAnimator.Playback, results: Array[bool]) -> void:
	results.append(await playback.wait())

func _wait_for_view_playback_configured(playback: CardAnimator.Playback) -> bool:
	for _frame: int in range(120):
		if playback.configured or playback.status != CardAnimator.Playback.Status.RUNNING:
			break
		await game.get_tree().process_frame
	return playback.configured and playback.tween != null and playback.tween.is_valid() \
			and playback.status == CardAnimator.Playback.Status.RUNNING

func _wait_for_view_playback_completion(playback: CardAnimator.Playback) -> bool:
	var results: Array[bool] = []
	_wait_for_playback(playback, results)
	for _frame: int in range(120):
		if not results.is_empty():
			break
		await game.get_tree().process_frame
	return results == [true] and playback.status == CardAnimator.Playback.Status.COMPLETED

func test_zone_move_waits_for_old_animation_in_original_parent_space() -> bool:
	var data: CardData = createCardFromName("Goblin", GameZone.e.LOCATION_1_PLAYER_CAMP)
	var card: Card = game.game_view.get_card_view(data)
	var other_data: CardData = createCardFromName("Goblin", GameZone.e.LOCATION_3_PLAYER_CAMP)
	var other_animator: CardAnimator = game.game_view.get_card_view(other_data).getAnimator()
	var other: CardAnimator.Playback = other_animator.hold_presentation()
	if not assert_test_true(await _wait_for_view_playback_configured(other), "Independent animation must start"):
		return false
	other.tween.pause()
	var animator: CardAnimator = card.getAnimator()
	if not assert_test_true(await _wait_for_view_playback_completion(animator.cancel_animation()),
			"The original card layout must settle before the old movement"):
		return false
	var old_parent: Node3D = card.get_parent() as Node3D
	var old_target: Vector3 = card.position + Vector3(0.7, 0.0, 0.2)
	var expected_world: Vector3 = old_parent.to_global(old_target)
	var original: CardAnimator.Playback = animator.move_to_position(old_target, 2.0)
	if not assert_test_true(await _wait_for_view_playback_configured(original), "Old movement must start"):
		return false
	original.tween.pause()
	original.tween.set_speed_scale(1.0)
	original.tween.custom_step(0.1)
	if not assert_test_true(not card.card_representation.global_position.is_equal_approx(expected_world),
			"The old movement must still be in flight before the zone move"):
		return false
	var starts: Array[CardAnimator.Playback] = []
	var start_positions: Array[Vector3] = []
	var start_parents: Array[Node] = []
	var old_statuses: Array[int] = []
	animator.gameplay_started.connect(func(playback: CardAnimator.Playback) -> void:
		if playback != original:
			playback.tween.set_speed_scale(1.0)
			playback.tween.pause()
			starts.append(playback)
			start_positions.append(card.card_representation.global_position)
			start_parents.append(card.get_parent())
			old_statuses.append(original.status))
	var moved: Array[bool] = []
	_move_card_for_batch_test(data, GameZone.e.HAND_PLAYER, moved)
	for _frame: int in range(120):
		if not starts.is_empty():
			break
		await game.get_tree().process_frame
	if not assert_test_true(starts.size() == 1 and old_statuses == [CardAnimator.Playback.Status.COMPLETED]
			and start_parents == [game.game_view.player_hand] and old_parent != game.game_view.player_hand
			and start_positions[0].is_equal_approx(expected_world)
			and data.current_zone == GameZone.e.HAND_PLAYER and moved.is_empty()
			and other.status == CardAnimator.Playback.Status.RUNNING,
			"The old endpoint in its original parent space must be reached before the reparented move starts"):
		return false
	starts[0].tween.custom_step(1.0)
	for _frame: int in range(120):
		if not moved.is_empty():
			break
		await game.get_tree().process_frame
	if not assert_test_true(moved == [true] and card.get_parent() == game.game_view.player_hand
			and card.card_representation.position.is_zero_approx()
			and other.status == CardAnimator.Playback.Status.RUNNING,
			"The new zone movement must finish at its hand slot without waiting for another card"):
		return false
	return assert_test_true(await _wait_for_view_playback_completion(other_animator.cancel_animation()),
			"The independent animation must settle during cleanup")

func test_interrupted_strike_callback_precedes_successor_start() -> bool:
	var data: CardData = createCardFromName("Goblin", GameZone.e.LOCATION_1_PLAYER_CAMP)
	var card: Card = game.game_view.get_card_view(data)
	var other_data: CardData = createCardFromName("Goblin", GameZone.e.LOCATION_3_PLAYER_CAMP)
	var other_animator: CardAnimator = game.game_view.get_card_view(other_data).getAnimator()
	var other: CardAnimator.Playback = other_animator.hold_presentation()
	if not assert_test_true(await _wait_for_view_playback_configured(other), "Independent animation must start"):
		return false
	other.tween.pause()
	var animator: CardAnimator = card.getAnimator()
	if not assert_test_true(await _wait_for_view_playback_completion(animator.cancel_animation()),
			"The attacker layout must settle before the strike"):
		return false
	var origin: Vector3 = card.card_representation.global_position
	var order: Array[String] = []
	var callback_positions: Array[Vector3] = []
	var strike: CardAnimator.Playback = animator.animate_combat_strike_to(origin + Vector3(1, 0, 0), func() -> void:
		order.append("strike callback")
		callback_positions.append(card.card_representation.global_position))
	if not assert_test_true(await _wait_for_view_playback_configured(strike), "Strike must start"):
		return false
	strike.tween.pause()
	strike.tween.set_speed_scale(1.0)
	strike.tween.custom_step(0.1)
	if not assert_test_true(not card.card_representation.global_position.is_equal_approx(origin),
			"The strike must be in flight before interruption"):
		return false
	var successor_starts: Array[CardAnimator.Playback] = []
	var successor_positions: Array[Vector3] = []
	animator.gameplay_started.connect(func(playback: CardAnimator.Playback) -> void:
		if playback != strike:
			playback.tween.pause()
			order.append("successor start")
			successor_positions.append(card.card_representation.global_position)
			successor_starts.append(playback))
	var successor: CardAnimator.Playback = animator.hold_presentation()
	for _frame: int in range(120):
		if not successor_starts.is_empty() and order.size() >= 2:
			break
		await game.get_tree().process_frame
	if not assert_test_true(successor_starts == [successor]
			and order == ["strike callback", "successor start"]
			and strike.status == CardAnimator.Playback.Status.COMPLETED
			and callback_positions.size() == 1 and callback_positions[0].is_equal_approx(origin)
			and successor_positions.size() == 1 and successor_positions[0].is_equal_approx(origin)
			and other.status == CardAnimator.Playback.Status.RUNNING,
			"The completed strike must return to its origin and invoke its callback before the successor starts"):
		return false
	successor.tween.custom_step(1.0)
	if not assert_test_true(await _wait_for_view_playback_completion(successor)
			and order == ["strike callback", "successor start"]
			and other.status == CardAnimator.Playback.Status.RUNNING,
			"The successor must finish without waiting for the unrelated paused card"):
		return false
	return assert_test_true(await _wait_for_view_playback_completion(other_animator.cancel_animation()),
			"The independent animation must settle during cleanup")

func test_replaced_animation_finishes_and_resumes_waiters() -> bool:
	var card_data: CardData = createCardFromName("Goblin", GameZone.e.LOCATION_1_PLAYER_CAMP)
	var card: Card = game.game_view.get_card_view(card_data)
	var animator: CardAnimator = card.getAnimator()
	var original: CardAnimator.Playback = animator.move_to_position(Vector3(1, 0.1, 0), 1.0)
	if not assert_test_true(await original.wait_until_configured(), "Original animation must be configured"):
		return false
	original.tween.pause()
	var results: Array[bool] = []
	_wait_for_playback(original, results)
	var successor_starts: Array[bool] = []
	animator.gameplay_started.connect(func(playback: CardAnimator.Playback) -> void:
		if playback != original:
			successor_starts.append(original.status == CardAnimator.Playback.Status.COMPLETED
					and card.card_representation.global_position.is_equal_approx(
						(card.get_parent() as Node3D).to_global(Vector3(1, 0.1, 0)))))
	var replacement: CardAnimator.Playback = animator.move_to_position(Vector3(2, 0.1, 0), 1.0)
	if not assert_test_true(await replacement.wait_until_configured(), "Replacement must be configured"):
		return false
	replacement.tween.pause()
	if not assert_test_equal(successor_starts, [true], "The predecessor must reach its destination before the successor starts"):
		return false
	for _attempt: int in range(120):
		if not results.is_empty():
			break
		await test_runner.get_tree().process_frame
	if not assert_test_equal(results, [true], "Replacing an animation should resume its waiter after completion"):
		return false
	if not assert_test_equal(original.status, CardAnimator.Playback.Status.COMPLETED, "Original animation must report completion"):
		return false
	if not assert_test_equal(animator.current_animation, replacement, "Old completion must not clear the replacement"):
		return false
	if not assert_test_equal(animator.current_state, CardAnimator.AnimationState.ANIMATING, "Running animation must be reflected in state"):
		return false
	replacement.tween.play()
	if not assert_test_true(await replacement.wait(), "Replacement should finish normally"):
		return false
	return assert_test_true(await replacement.wait(), "Waiting on an already completed animation should return immediately")

func test_card_removal_finishes_animation_waiters() -> bool:
	var card_data: CardData = createCardFromName("Goblin", GameZone.e.LOCATION_1_PLAYER_CAMP)
	var card: Card = game.game_view.get_card_view(card_data)
	var playback: CardAnimator.Playback = card.getAnimator().move_to_position(Vector3.ZERO, 5.0)
	if not assert_test_true(await playback.wait_until_configured(), "Animation must be configured before removal"):
		return false
	playback.tween.pause()
	var results: Array[bool] = []
	_wait_for_playback(playback, results)
	game.game_view.destroy_card_view(card_data)
	if not assert_test_true(is_instance_valid(card) and not card.is_queued_for_deletion() and results.is_empty(),
			"Safe destruction must wait for the animation before freeing its target"):
		return false
	for _attempt: int in range(120):
		if not results.is_empty() and (not is_instance_valid(card) or card.is_queued_for_deletion()):
			break
		await test_runner.get_tree().process_frame
	return assert_test_true(results == [true] and playback.status == CardAnimator.Playback.Status.COMPLETED
			and (not is_instance_valid(card) or card.is_queued_for_deletion()),
			"Safe destruction must finish the animation and release its waiter before deleting the card")

func test_direct_card_free_rejects_animation_waiters() -> bool:
	var card_data: CardData = createCardFromName("Goblin", GameZone.e.LOCATION_1_PLAYER_CAMP)
	var card: Card = game.game_view.get_card_view(card_data)
	var playback: CardAnimator.Playback = card.getAnimator().move_to_position(Vector3.ZERO, 5.0)
	if not assert_test_true(await playback.wait_until_configured(), "Animation must be configured before direct free"):
		return false
	playback.tween.pause()
	var results: Array[bool] = []
	_wait_for_playback(playback, results)
	card.free()
	for _attempt: int in range(120):
		if not results.is_empty():
			break
		await test_runner.get_tree().process_frame
	return assert_test_true(results == [false] and playback.status == CardAnimator.Playback.Status.REJECTED,
			"Direct synchronous free must reject the animation and eventually release its waiter")

func test_finishing_draw_completes_flip_and_size() -> bool:
	var data: CardData = createCardFromName("Goblin", GameZone.e.HAND_PLAYER)
	var card: Card = game.game_view.get_card_view(data)
	var other_data: CardData = createTestCard("Independent animation")
	var other_animator: CardAnimator = game.game_view.get_card_view(other_data).getAnimator()
	var other: CardAnimator.Playback = other_animator.hold_presentation()
	if not assert_test_true(await other.wait_until_configured(), "Independent animation must be configured"):
		return false
	other.tween.pause()
	card.setFlip(false)
	var animator: CardAnimator = card.getAnimator()
	var destination: Vector3 = card.global_position
	var playback: CardAnimator.Playback = animator.draw_card(
			destination + Vector3(3, 0, 0), Vector3(0, 2, 1), destination, 0.0, true)
	if not assert_test_true(await playback.wait_until_configured(), "Draw must be configured before interruption"):
		return false
	playback.tween.pause()
	var completion: CardAnimator.Playback = animator.cancel_animation()
	if not assert_test_true(await completion.wait(), "Draw interruption must finish all its animation lanes"):
		return false
	if not assert_test_true(playback.status == CardAnimator.Playback.Status.COMPLETED
			and not data.is_facedown and card.is_small
			and card.card_representation.global_position.is_equal_approx(destination)
			and other.status == CardAnimator.Playback.Status.RUNNING,
			"Finishing a draw must complete its movement, flip and size change"):
		return false
	if not assert_test_true(await other_animator.cancel_animation().wait(), "Independent animation must finish during cleanup"):
		return false
	return assert_test_true(card.card_representation.rotation_degrees.is_zero_approx()
			and card.card_representation.mesh.size.is_equal_approx(CardAnimator.CARD_MESH_SIZE_SMALL),
			"The completed draw must not leave an auxiliary tween or partial visual state")

func test_grid_reorganizes_remaining_card_after_move() -> bool:
	var first: CardData = createCardFromName("Goblin", GameZone.e.LOCATION_1_PLAYER_CAMP)
	var second: CardData = createCardFromName("Goblin", GameZone.e.LOCATION_1_PLAYER_CAMP)
	var grid: GridContainer3D = game.game_view.combat_zones[0].ally_camp
	if not assert_test_true(await game.execute_move_card(first, GameZone.e.GRAVEYARD_PLAYER),
			"Moving the first battlefield card out of play must succeed"):
		return false
	var second_view: Card = game.game_view.get_card_view(second)
	if not assert_test_true(second_view.get_parent() == grid.card_views and GridContainer3D.grid_for_card(second_view) == grid,
			"The remaining unassigned fighter must stay in the camp CardViews container"):
		return false
	return assert_test_equal(second_view.position, Vector3(0, 0.1, 0),
			"Removing a battlefield card must reorganize the remaining camp card into the first slot")

func test_grid_layout_calculation_has_no_animation_side_effects() -> bool:
	var card_data: CardData = createCardFromName("Goblin", GameZone.e.LOCATION_1_PLAYER_CAMP)
	var card: Card = game.game_view.get_card_view(card_data)
	var grid: GridContainer3D = GridContainer3D.grid_for_card(card)
	var position_before: Vector3 = card.position
	var tween_count: int = test_runner.get_tree().get_processed_tweens().size()
	var positions: Dictionary[Card, Vector3] = grid.get_card_positions()
	if not assert_test_equal(positions[card], Vector3(0, 0.1, 0), "Grid should calculate the first slot"):
		return false
	if not assert_test_equal(card.position, position_before, "Calculating layout must not move cards"):
		return false
	return assert_test_equal(test_runner.get_tree().get_processed_tweens().size(), tween_count, "Calculating layout must not start animations")

func test_battlefield_cards_use_doubled_spacing() -> bool:
	for zone: GameZone.e in [
		GameZone.e.LOCATION_1_PLAYER_CAMP, GameZone.e.LOCATION_1_OPPONENT_CAMP,
		GameZone.e.COMBAT_PLAYER_1, GameZone.e.COMBAT_OPPONENT_1
	]:
		var first_data: CardData = createCardFromName("Goblin", zone)
		var second_data: CardData = createCardFromName("Goblin", zone)
		var first: Card = game.game_view.get_card_view(first_data)
		var second: Card = game.game_view.get_card_view(second_data)
		var grid: GridContainer3D = GridContainer3D.grid_for_card(first)
		var positions: Dictionary[Card, Vector3] = grid.get_card_positions()
		if not assert_test_true(is_equal_approx(positions[first].distance_to(positions[second]), 0.6), "Adjacent battlefield cards must be spaced 0.6 units apart on both sides, in camp and combat"):
			return false
	return true

func test_location_layout_moves_other_cards_without_interrupting_busy_card() -> bool:
	var first: CardData = createCardFromName("Goblin", GameZone.e.LOCATION_1_PLAYER_CAMP)
	var busy: CardData = createCardFromName("Goblin", GameZone.e.LOCATION_1_PLAYER_CAMP)
	var other: CardData = createCardFromName("Goblin", GameZone.e.LOCATION_1_PLAYER_CAMP)
	var busy_view: Card = game.game_view.get_card_view(busy)
	var other_view: Card = game.game_view.get_card_view(other)
	var animator: CardAnimator = busy_view.getAnimator()
	var active: CardAnimator.Playback = animator.move_to_position(busy_view.position, 5.0)
	active.tween.pause()
	var busy_position: Vector3 = busy_view.card_representation.global_position
	await game.execute_move_card(first, GameZone.e.GRAVEYARD_PLAYER)
	if not assert_test_equal(animator.current_animation, active, "Layout must preserve the busy card's animation"):
		return false
	if not assert_test_equal(busy_view.card_representation.global_position, busy_position, "Layout must not move the busy card"):
		return false
	if not assert_test_equal(other_view.position, Vector3(0.6, 0.1, 0), "Other cards should receive their new slots immediately"):
		return false
	animator.cancel_animation()
	var deadline: int = Time.get_ticks_msec() + 2000
	while busy_view.position != Vector3(0, 0.1, 0) and Time.get_ticks_msec() < deadline:
		await test_runner.get_tree().process_frame
	if not assert_test_equal(busy_view.position, Vector3(0, 0.1, 0), "The busy card should receive its latest slot after its animation settles"):
		return false
	if animator.current_animation:
		await animator.current_animation.wait()
	return assert_test_true(busy_view.card_representation.position.is_zero_approx(), "Deferred layout should finish at the latest slot")

func test_returning_from_compact_camp_restores_normal_hand_scale() -> bool:
	var zone: CombatZone = game.game_view.combat_zones[0]
	zone.set_compact(true, 0)
	var card_data: CardData = createCardFromName("Goblin", GameZone.e.LOCATION_1_PLAYER_CAMP)
	var card: Card = game.game_view.get_card_view(card_data)
	await game.execute_move_card(card_data, GameZone.e.HAND_PLAYER)
	if not assert_test_equal(card.get_parent(), game.game_view.player_hand, "Returned card should be parented to the hand"):
		return false
	if not assert_test_equal(card.scale, Vector3.ONE, "Compact battlefield scale must not be baked into the returned card"):
		return false
	return assert_test_true(card.card_representation.position.is_zero_approx(), "Returned card should finish at its hand slot")

func test_hand_layout_moves_other_cards_while_one_is_drawing() -> bool:
	var first: CardData = createCardFromName("Goblin", GameZone.e.HAND_PLAYER)
	var busy: CardData = createCardFromName("Goblin", GameZone.e.HAND_PLAYER)
	var other: CardData = createCardFromName("Goblin", GameZone.e.HAND_PLAYER)
	var card: Card = game.game_view.get_card_view(busy)
	var active: CardAnimator.Playback = card.getAnimator().draw_card(card.global_position, Vector3(0, 2, 1), card.global_position)
	if not assert_test_true(await active.wait_until_configured(), "Draw must be configured before layout changes"):
		return false
	active.tween.pause()
	var original: Vector3 = card.position
	await game.execute_move_card(first, GameZone.e.GRAVEYARD_PLAYER)
	if not assert_test_equal(card.getAnimator().current_animation, active, "Hand layout must not interrupt a draw"):
		return false
	if not assert_test_equal(card.position, original, "Drawing card should keep its current slot until drawing finishes"):
		return false
	if not assert_test_true(is_equal_approx(game.game_view.get_card_view(other).position.x, 0.3), "Other hand cards should rearrange immediately"):
		return false
	card.getAnimator().cancel_animation()
	var deadline: int = Time.get_ticks_msec() + 2000
	while not is_equal_approx(card.position.x, -0.3) and Time.get_ticks_msec() < deadline:
		await test_runner.get_tree().process_frame
	return assert_test_true(is_equal_approx(card.position.x, -0.3), "Drawing card should receive the latest hand slot afterward")

func test_channeling_cleans_up_card_view() -> bool:
	var card: CardData = createTestCard("Test Channel Card", 0, 2)
	var card_view: Card = game.game_view.get_card_view(card)
	game.activeHand = game.game_view.player_hand
	await game.tryMoveCard(card, game.game_view.extra_deck)
	await test_runner.get_tree().process_frame
	if not assert_test_equal(game.game_data.get_card_zone(card), GameZone.e.UNKNOWN, "Channeled card should be removed from the game"):
		return false
	return assert_test_false(is_instance_valid(card_view), "Channeled card view should be destroyed")

func test_legendary_hand_return_reveals_and_cleans_up_view() -> bool:
	var template: CardData = CardLoaderAL.parse_card_data(
		"Name:Returning legendary view fixture\nTypes:Legendary Creature\nPower:1\nToughness:1")
	var card: CardData = game.createCardData(template, GameZone.e.HAND_PLAYER, true)
	var view: Card = game.game_view.get_card_view(card)
	if not assert_test_not_null(view, "The legendary in hand must have a view"):
		return false
	view.setFlip(false)
	var visible_on_return: Array[bool] = []
	card.zone_changed.connect(func(_origin: GameZone.e, destination: GameZone.e) -> void:
		if destination == GameZone.e.EXTRA_DECK_PLAYER:
			visible_on_return.append(view.is_display_face_up()))
	await game.runtime.resolveStateBasedAction()
	if not assert_test_equal(visible_on_return, [true], "The card must be revealed before leaving hand"):
		return false
	if not assert_test_equal(card.current_zone, GameZone.e.UNKNOWN, "The returned copy must be removed"):
		return false
	var deadline: int = Time.get_ticks_msec() + 2000
	while is_instance_valid(view) and Time.get_ticks_msec() < deadline:
		await test_runner.get_tree().process_frame
	return assert_test_false(is_instance_valid(view), "The returned copy's view must be removed")

func test_extra_deck_casting_with_sacrifice():
	"""Test playing an extra deck card with a casting condition and sacrifice cost."""
	# Setup: Give player plenty of gold
	setPlayerGold(99)
	
	var extra_template: CardData = CardLoaderAL.parse_card_data(
		"Name:Extra deck test card\nTypes:Legendary Creature\nPower:5\nToughness:5\n" +
		"CC:$ LocationCount>=2:Creature+YouCtrl+Goblin\n" +
		"AC:$ SacrificePermanent | ValidCard$ Card.YouCtrl+Goblin | Count 2")
	var extra_slot: ExtraDeckSlot = game.runtime.create_extra_deck_slot(extra_template)
	var extra_card: CardData = extra_slot.template
	var goblin_template: CardData = CardLoaderAL.parse_card_data(
		"Name:Sacrifice test goblin\nTypes:Creature Goblin\nPower:1\nToughness:1")
	for _index: int in range(2):
		game.createCardData(goblin_template, GameZone.e.LOCATION_1_PLAYER_CAMP, true)
	if not assertCardCount(2, "play"):
		return false
	
	# Step 2: Show extra deck hand directly (bypass outline visibility check)
	game.game_view.show_extra_hand()
	await game.game_view.arrange_extra_deck_hand(game.game_data.get_extra_deck_slots())

	# Step 3: Assert that the test card appears in the extra hand display
	var extra_hand_cards = game.game_view.extra_hand.get_children().filter(func(child): return child is Card)
	var extra_card_view: Card = null
	
	for card in extra_hand_cards:
		if card.cardData == extra_card:
			extra_card_view = card
			break
	
	if not assert_test_not_null(extra_card_view, "The extra deck card should be displayed when two goblins are in play"):
		return false
	
	# Step 4: Attempt to play the card from the extra deck
	# This should trigger selection for the additional cost (sacrifice 2 goblins)
	var goblins_before = getCardsInPlayData().filter(func(card_data:CardData): return card_data.hasSubtype("Goblin")).size()
	if not assert_test(goblins_before >= 2, "Should have at least 2 goblins before casting boss"):
		return false
	
	# Get the first 2 goblin cards for selection
	var goblins_in_play = getCardsInPlayData().filter(func(card_data): return card_data.hasSubtype("Goblin"))
	if not assert_test(goblins_in_play.size() >= 2, "Should have at least 2 goblins to sacrifice"):
		return false
	
	# Prepare selection data with the two goblins to sacrifice
	var selections = MatchSelections.CardPlaySelections.new()
	selections.add_sacrifice_target(goblins_in_play[0])
	selections.add_sacrifice_target(goblins_in_play[1])
	
	await game.runtime.casting.cast_extra_deck_slot(extra_slot, GameZone.e.LOCATION_1_PLAYER_CAMP, selections)
	
	# Step 5: Assert final state
	var final_cards = getCardsInPlayData()
	if not assert_test_equal([extra_slot in game.game_data.get_extra_deck_slots(), extra_slot.refresh_remaining],
			[true, 1], "The extra deck slot must remain unavailable after the cast"):
		return false
	if not assert_test_equal(final_cards.size(), 1, "Only the extra deck card should remain in play"):
		return false
	var played: CardData = final_cards[0]
	if not assert_test_true(played != extra_card and played.cardName == extra_card.cardName
			and played.extra_deck_origin.get_ref() == extra_slot, "The permanent in play must be a separate copy"):
		return false
	return assert_test_not_null(game.game_view.get_card_view(played), "The played copy must have a battlefield view")

func test_refresh_extra_deck_counter_view() -> bool:
	var template: CardData = CardLoaderAL.parse_card_data(
		"Name:Refresh view fixture\nTypes:Legendary Spell\nManaCost:0\n" +
		"Refresh:Mode$ LoseHeartOrArmor | ValidPlayer$ Player\nRefreshValue:2\n")
	var slot: ExtraDeckSlot = game.runtime.create_extra_deck_slot(template)
	game.game_view.show_extra_hand()
	await game.game_view.arrange_extra_deck_hand([slot])
	var view: Card = game.game_view.get_card_view(slot.template)
	if not assert_test_not_null(view, "The slot must have an extra-hand view"):
		return false
	if not assert_test_false(view._refresh_badge.visible, "A ready slot must hide its refresh counter"):
		return false
	await game.runtime.casting.cast_extra_deck_slot(slot, GameZone.e.LOCATION_1_PLAYER_CAMP)
	view = game.game_view.get_card_view(slot.template)
	if not assert_test_not_null(view, "The slot view must survive casting"):
		return false
	if not assert_test_equal([slot.refresh_remaining, view._refresh_badge.visible, view._refresh_label.text],
			[2, true, "Refresh: 2"], "The slot must display its starting countdown"):
		return false
	game.game_view.hide_extra_hand()
	game._updateExtraDeckOutline()
	if not assert_test_false(game.game_view.extra_deck.outline.visible, "An unavailable slot must not be highlighted as castable"):
		return false
	await game._toggleExtraDeckView()
	view = game.game_view.get_card_view(slot.template)
	if not assert_test_true(game.game_view.extra_hand.visible and is_instance_valid(view) and view._refresh_badge.visible,
			"An unavailable slot must remain visible when reopening the extra deck"):
		return false
	game.game_data.damage_player(1)
	if not assert_test_equal([slot.refresh_remaining, view._refresh_badge.visible, view._refresh_label.text],
			[1, true, "Refresh: 1"], "The counter must update after armor loss"):
		return false
	game.game_data.damage_player(1)
	return assert_test_equal([slot.refresh_remaining, view._refresh_badge.visible],
			[0, false], "The counter must disappear when the slot is ready")

func test_empty_combat_button_click_completes_and_draws() -> bool:
	var goblin_template: CardData = get_test_card_template("goblin")
	var drawn: CardData = game.createCardData(goblin_template, GameZone.e.DECK_PLAYER, true)
	var noncombatant: CardData = game.createCardData(goblin_template, GameZone.battlefield_zone_for(0, true), true)
	var battlefield: GameZone.e = GameZone.battlefield_zone_for(0, true)
	var zone_cards: Array = game.game_data.get_cards_in_zone(battlefield).duplicate()
	var zone: CombatZone = game.game_view.combat_zones[0]
	await game._on_left_click(zone.resolve_fight_button)
	var deadline: int = Time.get_ticks_msec() + 10000
	while game.has_pending_player_command(null) and Time.get_ticks_msec() < deadline:
		await game.get_tree().process_frame
	if not assert_test_true(game.game_data.get_combat_location(0).isCombatResolved.value, "One click must finish combat when both frontlines are empty"):
		return false
	if not assert_test_equal(drawn.current_zone, GameZone.e.DECK_PLAYER, "An empty tied combat must not award a draw"):
		return false
	if not assert_test_true(noncombatant.current_zone == battlefield
			and game.game_data.get_cards_in_zone(battlefield) == zone_cards
			and game.runtime.combat.get_combatants(0, true).is_empty()
			and game.runtime.combat.get_combatants(0, false).is_empty(),
			"An uncommitted creature must remain at its location and not become a combatant"):
		return false
	return assert_test_false(game.combat.has_active_combat(), "Empty combat must not leave the turn blocked")

func test_combat_button_declaration_shows_saboteur_damage_and_lingering() -> bool:
	var battlefield: GameZone.e = GameZone.battlefield_zone_for(0, true)
	var attacker: CardData = createCardFromName("declaration saboteur", battlefield)
	var original_zone: GameZone.e = attacker.current_zone
	var zone: CombatZone = game.game_view.combat_zones[0]
	var location: CombatLocationData = game.game_data.get_combat_location(0)
	var strikes: Array[CardData] = []
	game.runtime.strike.connect(func(card: CardData) -> void: strikes.append(card))
	if not assert_test_true(game.game_view.place_draft_player(attacker, 0, 0),
			"The fixture must draft the Saboteur before declaration"):
		return false
	await game._on_left_click(zone.resolve_fight_button)
	var deadline: int = Time.get_ticks_msec() + 10000
	while game.has_pending_player_command(null) and Time.get_ticks_msec() < deadline:
		await game.get_tree().process_frame
	if not assert_test_false(game.has_pending_player_command(null), "The declaration command must finish"):
		return false
	if not assert_test_equal([location.opponent_life.value, location.lingering_effects.size(),
			strikes, attacker.current_zone, game.runtime.combat.get_combatants(0, true).get(attacker),
			location.isCombatResolved.value],
			[9, 1, [], original_zone, 0, false],
			"First click commits the draft and resolves declaration damage, but does not strike or move the card"):
		return false
	var display: CardData = location.lingering_effects[0]
	var view: Card = zone.get_lingering_view(display)
	if not assert_test_true(is_instance_valid(view) and view.get_parent() == zone.ally_camp.card_views,
			"The combat lingering must be displayed at its location during the response window"):
		return false
	await game._on_left_click(zone.resolve_fight_button)
	deadline = Time.get_ticks_msec() + 10000
	while game.has_pending_player_command(null) and Time.get_ticks_msec() < deadline:
		await game.get_tree().process_frame
	return assert_test_equal([game.has_pending_player_command(null), location.opponent_life.value,
			strikes, location.isCombatResolved.value, attacker.current_zone,
			game.runtime.combat.get_combatants(0, true).size()],
			[false, 7, [attacker], true, original_zone, 0],
			"Resolution deals only the two-power strike, clears combatant membership, and never moves the card")

func test_combat_button_resolves_active_fight_after_refresh() -> bool:
	var battlefield: GameZone.e = GameZone.battlefield_zone_for(0, true)
	var fighter: CardData = createCardFromName("Goblin", battlefield)
	var zone: CombatZone = game.game_view.combat_zones[0]
	var location: CombatLocationData = game.game_data.get_combat_location(0)
	var starting_life: int = location.opponent_life.value
	if not assert_test_true(game.game_view.place_draft_player(fighter, 0, 0),
			"The fixture must draft the fighter before declaration"):
		return false
	await game._on_left_click(zone.resolve_fight_button)
	var deadline: int = Time.get_ticks_msec() + 10000
	while game.has_pending_player_command(null) and Time.get_ticks_msec() < deadline:
		await game.get_tree().process_frame
	if not assert_test_true(location.isCombatStarted and not game.has_pending_player_command(null),
			"First click must leave a fight active"):
		return false
	if not assert_test_true(game.runtime.combat.refresh_combat(0, true), "Active combat can be refreshed"):
		return false
	if not assert_test_equal(zone.resolve_fight_button.resolve_fight.text, "Resolve",
			"Refreshing an active fight must keep its resolve label"):
		return false
	await game._on_left_click(zone.resolve_fight_button)
	deadline = Time.get_ticks_msec() + 10000
	while game.has_pending_player_command(null) and Time.get_ticks_msec() < deadline:
		await game.get_tree().process_frame
	return assert_test_true(not game.has_pending_player_command(null) and not location.isCombatStarted \
			and not location.isCombatResolved.value and location.opponent_life.value < starting_life \
			and fighter.current_zone == battlefield
			and game.runtime.combat.get_combatants(0, true).is_empty()
			and zone.resolve_fight_button.resolve_fight.text == "Fight",
		"Second click resolves membership, leaves the fighter at its location, and keeps refreshed combat available")

func test_combat_zone_button_click() -> bool:
	"""Test declaration and resolution without changing battlefield membership."""
	setPlayerGold(99)
	
	var combat_zone: CombatZone = game.game_view.combat_zones[0]
	var combat_index: int = game.game_view.combat_zones.find(combat_zone)
	var combat_data: CombatLocationData = game.game_data.get_combat_location(combat_index)
	var player_zone: GameZone.e = GameZone.battlefield_zone_for(combat_index, true)
	var opponent_zone: GameZone.e = GameZone.battlefield_zone_for(combat_index, false)
	var goblin_template: CardData = CardLoaderAL.parse_card_data(
		"Name:Durable button fixture\nManaCost:0\nTypes:Creature\nPower:2\nToughness:4")
	var player_card: CardData = game.createCardData(goblin_template, player_zone, true)
	var opponent_card: CardData = game.createCardData(goblin_template, opponent_zone, false)
	var player_revision: int = player_card.zone_revision
	var opponent_revision: int = opponent_card.zone_revision
	if not assert_test_not_null(player_card, "Player creature should be created"):
		return false
	if not assert_test_not_null(opponent_card, "Opponent creature should be created"):
		return false
	if not assert_test_true(game.game_view.place_draft_player(player_card, combat_index, 0),
			"The player creature must be locally drafted before declaration"):
		return false
	
	if not assert_test_false(combat_data.isCombatStarted, "Combat should initially be unstarted"):
		return false
	if not assert_test_false(combat_data.isCombatResolved.value, "Combat should initially be unresolved"):
		return false

	await game._on_left_click(combat_zone.resolve_fight_button)
	if not assert_test_true(combat_data.isCombatStarted, "First click should start combat"):
		return false
	if not assert_test_false(combat_data.isCombatResolved.value, "First click should not resolve combat"):
		return false
	if not assert_test_true(game.game_data.get_card_zone(opponent_card) == opponent_zone
			and opponent_card.zone_revision == opponent_revision
			and game.game_view.get_card_view(opponent_card).get_parent() == combat_zone.opponent_side.card_views
			and game.runtime.combat.get_combatants(combat_index, false).has(opponent_card),
			"Every eligible opponent participates at its location without a zone move"):
		return false
	if not assert_test_true(game.game_data.get_card_zone(player_card) == player_zone
			and player_card.zone_revision == player_revision
			and game.runtime.combat.get_combatants(combat_index, true).get(player_card) == 0,
			"The drafted player combatant commits at declaration without changing location membership"):
		return false

	if not assert_test_false(game.game_view.can_draft_card(player_card),
			"Started combat locks further draft editing"):
		return false

	await game._on_left_click(combat_zone.resolve_fight_button)
	var deadline: int = Time.get_ticks_msec() + 10000
	while (not combat_data.isCombatResolved.value or combat_data.isCombatStarted) and Time.get_ticks_msec() < deadline:
		await test_runner.get_tree().process_frame
	if not assert_test_true(combat_data.isCombatResolved.value, "Second click should resolve combat"):
		return false
	if not assert_test_false(combat_data.isCombatStarted, "Combat should no longer be started after resolution"):
		return false
	return assert_test_true(game.game_data.get_card_zone(player_card) == player_zone
			and game.game_data.get_card_zone(opponent_card) == opponent_zone
			and game.runtime.combat.get_combatants(combat_index, true).is_empty()
			and game.runtime.combat.get_combatants(combat_index, false).is_empty(),
			"Combat completion clears participant state while both cards stay in their battlefield locations")

func test_replace_ui_optional_selection() -> bool:
	"""Test that Replace UI allows optional selection - confirm button works even with no selection"""
	
	var target: CardData = create_replace_test_target()
	var replace_card: CardData = create_replace_test_card()
	
	setPlayerGold(3) # Enough for normal casting
	
	# Store initial state
	var initial_hand_count = game.game_data.get_cards_in_zone(GameZone.e.HAND_PLAYER).size()
	var initial_base_count = game.game_data.get_cards_in_zone(GameZone.e.LOCATION_1_PLAYER_CAMP).size()
	
	var selection_state := {"started": false, "optional": false, "empty": false, "button_enabled": false}
	game.selection_manager.selection_started.connect(
		func():
			selection_state["started"] = true
			selection_state["optional"] = game.selection_manager.current_selection.request.is_optional
			selection_state["empty"] = game.selection_manager.current_selection.selected_cards.is_empty()
			selection_state["button_enabled"] = not game.game_view.main_action_button.disabled
			var confirm = func():
				if selection_state["button_enabled"]:
					game.game_view.main_action_button.pressed.emit()
				else:
					game.selection_manager.cancel_selection()
			confirm.call_deferred(),
		CONNECT_ONE_SHOT
	)
	
	await game.tryPlayCard(replace_card, GameZone.e.LOCATION_1_PLAYER_CAMP)
	await test_runner.get_tree().process_frame

	if not assert_test_true(selection_state["started"], "Replace selection should be shown"):
		return false
	if not assert_test_true(selection_state["optional"], "Replace selection should be optional"):
		return false
	if not assert_test_true(selection_state["empty"], "No replacement target should be selected"):
		return false
	if not assert_test_true(selection_state["button_enabled"], "Confirm button should be enabled without a target"):
		return false
	
	# Verify final state - both cards should be in play (normal casting)
	var final_hand_count = game.game_data.get_cards_in_zone(GameZone.e.HAND_PLAYER).size()
	var final_base_count = game.game_data.get_cards_in_zone(GameZone.e.LOCATION_1_PLAYER_CAMP).size()
	
	if not assert_test_equal(final_hand_count, initial_hand_count - 1, "Hand should have one less card"):
		return false
	
	if not assert_test_equal(final_base_count, initial_base_count + 1, "Camp should gain the played creature"):
		return false
	
	if not assert_test_true(game.game_data.get_cards_in_zone(GameZone.e.LOCATION_1_PLAYER_CAMP).has(target), "Replacement target should remain in camp"):
		return false
	
	if not assert_test_true(game.game_data.get_cards_in_zone(GameZone.e.LOCATION_1_PLAYER_CAMP).has(replace_card), "Played creature should be in camp"):
		return false
	
	# Verify player spent normal gold cost (3-2=1)
	var expected_gold = 1
	if not assert_test_equal(game.game_data.player_gold.getValue(), expected_gold, "Should have spent full cost for normal casting"):
		return false
	
	print("✅ Replace UI optional selection test passed!")
	return true

func test_container_visualizer_graveyard_selection() -> bool:
	"""Test that selecting cards from graveyard opens the container visualizer UI"""
	
	# Step 1: Create a creature in graveyard
	var graveyard_creature = CardData.new()
	graveyard_creature.cardName = "GraveyardCreature"
	graveyard_creature.goldCost = 0
	graveyard_creature._power = 2
	graveyard_creature._toughness = 2
	graveyard_creature.addType(CardData.CardType.CREATURE)
	graveyard_creature.playerControlled = true
	graveyard_creature.playerOwned = true
	# Use createCardData to properly create both data and view
	graveyard_creature = game.createCardData(graveyard_creature, GameZone.e.GRAVEYARD_PLAYER, true)
	
	if not assert_test_equal(game.game_data.get_cards_in_zone(GameZone.e.GRAVEYARD_PLAYER).size(), 1, "Graveyard should have 1 creature"):
		return false
	createCardFromName("Goblin", GameZone.e.GRAVEYARD_PLAYER)
	
	# Step 2: Create a test spell that asks to select a creature from graveyard
	var test_spell = CardData.new()
	test_spell.cardName = "TestGraveyardSpell"
	test_spell.goldCost = 0
	test_spell.addType(CardData.CardType.SPELL)
	test_spell.playerControlled = true
	test_spell.playerOwned = true
	
	# Add spell effect: MoveCard from graveyard to battlefield
	var spell_effect = {
		"effect_type": EffectType.Type.MOVE_CARD,
		"effect_parameters": {
			"Origin": "Graveyard.Player",
			"Destination": "Battlefield.Player",
			"ValidCard": "Creature",
			"NumCard": 1,
			"Choice": "Player"
		}
	}
	test_spell.spell_effects.append(spell_effect)
	
	# Use createCardData to properly create both data and view
	test_spell = game.createCardData(test_spell, GameZone.e.HAND_PLAYER, true)
	setPlayerGold(99)
	
	# Step 3: Start casting the spell (this should trigger selection)
	# We need to intercept the selection process to test UI state
	# Use a dictionary to avoid GDScript closure variable capture issues
	var test_state = {
		"visualizer_shown": false,
		"cancel_button_visible": false,
		"validate_button_disabled_initially": false,
		"validate_button_enabled_after_selection": false
	}
	
	# Connect to selection_started signal to check UI state
	game.selection_manager.selection_started.connect(
		func():
			# Debug: Check what's actually visible
			print("🔍 [TEST DEBUG] selection_started fired")
			print("  Visualizer visible: ", game.game_view.container_visualizer.visible)
			print("  Cancel button visible: ", game.game_view.secondary_action_button.visible)
			print("  Main button disabled: ", game.game_view.main_action_button.disabled)
			
			# Check that visualizer is shown (synchronous check)
			test_state["visualizer_shown"] = game.game_view.container_visualizer.visible
			
			# Check that cancel button is visible (synchronous check)
			test_state["cancel_button_visible"] = game.game_view.secondary_action_button.visible
			
			# Check that validate button is disabled initially (synchronous check)
			test_state["validate_button_disabled_initially"] = game.game_view.main_action_button.disabled
			
			print("🔍 [TEST DEBUG] Variables set:")
			print("  visualizer_shown: ", test_state["visualizer_shown"])
			print("  cancel_button_visible: ", test_state["cancel_button_visible"])
			print("  validate_button_disabled_initially: ", test_state["validate_button_disabled_initially"])
			
			# Defer the async card click simulation to avoid blocking the signal handler
			var async_handler = func():
				# Wait a frame for visualizer cards to be fully initialized
				await test_runner.get_tree().process_frame
				
				# Simulate clicking the card in the visualizer
				var h_box = game.game_view.container_visualizer.h_box_container
				print("🔍 [TEST DEBUG] h_box child count: ", h_box.get_child_count())
				
				if h_box.get_child_count() > 0:
					var card2d = h_box.get_child(0)
					print("🔍 [TEST DEBUG] card2d type: ", card2d.get_class() if card2d else "null")
					
					if card2d is Card2D:
						# Use the CardData from the visualizer, not our test variable
						# (ensures we select the actual instance in the game)
						var card_from_visualizer = card2d.cardData
						print("🔍 [TEST DEBUG] card_from_visualizer: ", card_from_visualizer.cardName if card_from_visualizer else "null")
						
						if not card_from_visualizer:
							print("❌ [TEST DEBUG] Card2D has no cardData!")
							return
						
						# Simulate card click
						game.selection_manager._on_visualizer_card_clicked(card_from_visualizer)
						
						# Wait a frame for UI update
						await test_runner.get_tree().process_frame
						
						# Check that validate button is now enabled
						test_state["validate_button_enabled_after_selection"] = not game.game_view.main_action_button.disabled
						print("🔍 [TEST DEBUG] Button enabled after selection: ", test_state["validate_button_enabled_after_selection"])
						
						# Click the validate button
						game.selection_manager.validate_selection()
						print("🔍 [TEST DEBUG] Validate clicked")
			
			# Run the async handler deferred
			async_handler.call()
	,
	CONNECT_ONE_SHOT
)	
	# Cast the spell - this should trigger the selection
	await game.tryPlayCard(test_spell, GameZone.e.LOCATION_1_PLAYER_CAMP)
	
	# Wait for async handler to complete (give it a few frames)
	for i in range(5):
		await test_runner.get_tree().process_frame
	
	# Step 4: Assert UI was displayed correctly
	if not assert_test_true(test_state["visualizer_shown"], "Container visualizer should be shown during selection"):
		return false
	
	if not assert_test_true(test_state["cancel_button_visible"], "Cancel button should be visible during selection"):
		return false
	
	if not assert_test_true(test_state["validate_button_disabled_initially"], "Validate button should be disabled initially"):
		return false
	
	if not assert_test_true(test_state["validate_button_enabled_after_selection"], "Validate button should be enabled after selecting a card"):
		return false
	
	# Step 5: Assert the selected card was correctly used (moved from graveyard to battlefield)
	var graveyard_cards = game.game_data.get_cards_in_zone(GameZone.e.GRAVEYARD_PLAYER)
	var battlefield_size = game.game_data.get_cards_in_zone(GameZone.e.LOCATION_1_PLAYER_CAMP).size()
	
	var creature_still_in_graveyard = false
	for card in graveyard_cards:
		if card.cardName == "GraveyardCreature":
			creature_still_in_graveyard = true
			break
	if not assert_test_false(creature_still_in_graveyard, "GraveyardCreature should be moved out of graveyard"):
		return false
	
	if not assert_test_equal(battlefield_size, 1, "Battlefield should have 1 creature after move"):
		return false
	
	# Verify the creature on battlefield is the one from graveyard
	var battlefield_cards = game.game_data.get_cards_in_zone(GameZone.e.LOCATION_1_PLAYER_CAMP)
	if not assert_test_equal(battlefield_cards[0].cardName, "GraveyardCreature", "Moved creature should be the one from graveyard"):
		return false
	
	# Step 6: Assert visualizer is closed after selection
	if not assert_test_false(game.game_view.container_visualizer.visible, "Visualizer should be hidden after selection completes"):
		return false
	
	print("✅ Container visualizer graveyard selection test passed!")
	return true

func test_cancel_cast_mid_selection() -> bool:
	"""Test that cancelling a cast then recasting only charges gold once.
	Replicates the double-cast bug: start cast → cancel → recast → validate → assert cost paid once.
	Runs with animations to match real game conditions.
	"""
	var bolt_card: CardData = createCardFromName("Bolt", GameZone.e.HAND_PLAYER)
	var target_creature: CardData = createCardFromName("goblin", GameZone.e.LOCATION_1_PLAYER_CAMP)
	createCardFromName("Goblin", GameZone.e.LOCATION_2_PLAYER_CAMP)
	setPlayerGold(5)
	var gold_before = game.game_data.player_gold.getValue()

	# --- First cast: start, then cancel ---
	game.tryPlayCard(bolt_card, GameZone.e.LOCATION_1_PLAYER_CAMP)
	if not await waitForSelectionStart(30):
		return false
	game.cancelSelection()
	await test_runner.get_tree().process_frame

	if not assert_test_null(game.current_casting_card, "Guard should be cleared after cancel"):
		return false

	# --- Second cast: start, select target, validate ---
	var cast_completed: Array = []
	_play_card_for_view_test(bolt_card, GameZone.e.LOCATION_1_PLAYER_CAMP, cast_completed)
	if not await waitForSelectionStart(30):
		return false

	var target_card_obj: Card = game.game_view.get_card_view(target_creature)
	if not assert_test_not_null(target_card_obj, "Goblin should have a Card view object"):
		return false
	game.selection_manager.handle_card_click(target_card_obj)
	await test_runner.get_tree().process_frame
	game.selection_manager.validate_selection()

	var deadline: int = Time.get_ticks_msec() + 10000
	while cast_completed.is_empty() and Time.get_ticks_msec() < deadline:
		await test_runner.get_tree().process_frame
	if not assert_test_false(cast_completed.is_empty(), "Cast should finish resolving within 10 seconds"):
		return false

	# Guard must be cleared after the cast completes
	if not assert_test_null(game.current_casting_card, "Guard should be null after cast completes"):
		return false

	# Gold should have been spent exactly once (Bolt costs 1)
	if not assert_test_equal(game.game_data.player_gold.getValue(), gold_before - 1, "Gold should be spent exactly once"):
		return false

	# Bolt should be in graveyard (was cast exactly once)
	if not assertCardExists("Bolt", "graveyard"):
		return false

	print("✅ Cancel cast mid-selection test passed!")
	return true

func test_death_from_the_grave_targeting() -> bool:
	"""View test: per-effect targeting for a Death-from-the-Grave-style spell.

	Selection 1 (mandatory, graveyard creature):
	  - Container visualizer opens because the pool lives in a container zone.
	Selection 2 (optional, opponent creature):
	  - Confirm button is available immediately (count=0 → selection already complete).
	  - Selecting the opponent creature triggers Card.Remembered.Power damage.

	Final assertions verify the spell's two effects resolved correctly."""
	print("=== Testing Death-from-the-Grave per-effect targeting (view) ===")

	# -- Setup ----------------------------------------------------------------
	var gc_tpl = CardData.new()
	gc_tpl.cardName = "TestGraveyardCreature"
	gc_tpl.addType(CardData.CardType.CREATURE)
	gc_tpl._power = 3
	gc_tpl._toughness = 3
	var gc = game.createCardData(gc_tpl, GameZone.e.GRAVEYARD_PLAYER, true)
	createCardFromName("Goblin", GameZone.e.GRAVEYARD_PLAYER)

	var opp_tpl = CardData.new()
	opp_tpl.cardName = "TestOpponentCreature"
	opp_tpl.addType(CardData.CardType.CREATURE)
	opp_tpl._power = 5  # Survives 3 damage
	opp_tpl._toughness = 5  # Survives 3 damage
	var opp = create_combat_fixture(opp_tpl, GameZone.e.COMBAT_OPPONENT_1, false)

	var spell_tpl = CardData.new()
	spell_tpl.cardName = "Test Death From The Grave"
	spell_tpl.goldCost = 1
	spell_tpl.addType(CardData.CardType.SPELL)
	# Effect 1: mandatory — return target graveyard creature to battlefield
	spell_tpl.spell_effects.append({
		"effect_type": EffectType.Type.MOVE_CARD,
		"effect_parameters": {
			"Origin": "Graveyard.Player",
			"Destination": "Battlefield.Player",
			"ValidTargets": "Graveyard.Player+Creature",
		}
	})
	# Effect 2: optional — deal Card.Remembered.Power damage to an opponent creature
	spell_tpl.spell_effects.append({
		"effect_type": EffectType.Type.DEAL_DAMAGE,
		"effect_parameters": {
			"NumDamage": "Card.Remembered.Power",
			"ValidTargets": "Creature+OppCtrl",
			"Optional": true,
		}
	})
	var spell = game.createCardData(spell_tpl, GameZone.e.HAND_PLAYER, true)
	setPlayerGold(1)

	# -- UI state captured across the two selection prompts --------------------
	var sel_count = [0]
	var state = {
		"first_visualizer_shown": false,   # Container visualizer for graveyard pool
		"second_confirm_immediate": false,  # Optional: Confirm enabled before any card is picked
	}

	# handler is connected WITHOUT ONE_SHOT so it fires for both selections
	var handler = func():
		sel_count[0] += 1
		var n = sel_count[0]

		# Each selection is driven asynchronously so as not to block the signal dispatch
		var async_h = func():
			await test_runner.get_tree().process_frame

			if n == 1:
				# ── First selection: mandatory graveyard creature ─────────────
				# Pool is from GRAVEYARD_PLAYER (a container zone) → visualizer should open
				state["first_visualizer_shown"] = game.game_view.container_visualizer.visible

				# Select via visualizer if open; fall back to direct card click
				if game.game_view.container_visualizer.visible:
					var hb = game.game_view.container_visualizer.h_box_container
					for child in hb.get_children():
						if child is Card2D and child.cardData == gc:
							game.selection_manager._on_visualizer_card_clicked(child.cardData)
							break
				else:
					var gc_card: Card = game.game_view.get_card_view(gc)
					if gc_card and is_instance_valid(gc_card):
						game.selection_manager.handle_card_click(gc_card)

				await test_runner.get_tree().process_frame
				game.selection_manager.validate_selection()

			elif n == 2:
				# ── Second selection: optional opponent creature ──────────────
				# count=0 → PlayerSelection.is_complete=true from the start →
				# Confirm button must be enabled before the player picks anything
				state["second_confirm_immediate"] = not game.game_view.main_action_button.disabled

				# Click the opponent creature directly (in-play, 3D world highlight path)
				var opp_card: Card = game.game_view.get_card_view(opp)
				if opp_card and is_instance_valid(opp_card):
					game.selection_manager.handle_card_click(opp_card)

				await test_runner.get_tree().process_frame
				game.selection_manager.validate_selection()

		async_h.call()

	game.selection_manager.selection_started.connect(handler)
	await game.tryPlayCard(spell, GameZone.e.LOCATION_1_PLAYER_CAMP)
	# Allow animations triggered by effects to settle
	await test_runner.get_tree().create_timer(1.5).timeout
	game.selection_manager.selection_started.disconnect(handler)

	# -- Assertions -----------------------------------------------------------
	if not assert_test_equal(sel_count[0], 2,
			"Spell should prompt for exactly 2 targets (one per effect)"):
		return false
	print("  ✅ 2 selection prompts fired in sequence")

	if not assert_test_true(state["first_visualizer_shown"],
			"Container visualizer should open for the graveyard-pool selection"):
		return false
	print("  ✅ Container visualizer shown for first (graveyard) target")

	if not assert_test_true(state["second_confirm_immediate"],
			"Confirm button should be enabled immediately for the optional target"):
		return false
	print("  ✅ Optional selection's Confirm was available without picking a card")

	if not assert_test_equal(game.game_data.get_card_zone(gc), GameZone.e.BATTLEFIELD_PLAYER_1,
			"Graveyard creature should now be on battlefield"):
		return false
	print("  ✅ Creature returned from graveyard to battlefield")

	if not assert_test_equal(opp.getDamage(), 3,
			"Opponent should have taken 3 damage (Card.Remembered.Power = gc.power = 3)"):
		return false
	print("  ✅ Opponent took 3 damage via Card.Remembered.Power formula")

	if not assert_test_true(GameZone.is_in_play(game.game_data.get_card_zone(opp)),
			"Opponent creature should survive (power 5 > damage 3)"):
		return false
	print("  ✅ Opponent survived (5 power, 3 damage)")

	print("✅ Death-from-the-Grave targeting UI test passed!")
	return true

func _admin_console_template(card_name: String) -> CardData:
	var template: CardData = get_test_card_template(card_name)
	if template:
		# The admin console searches this pool in order; the base harness restores it.
		CardLoaderAL.opponentCards.insert(0, template)
	return template

func _admin_console_cast(console: AdminConsole) -> bool:
	console.play_enemy_button.pressed.emit()
	for _frame: int in range(180):
		await test_runner.get_tree().process_frame
		if console.visible and not console.play_enemy_button.disabled:
			return true
	return false

func _admin_console_cleanup(console: AdminConsole) -> void:
	if is_instance_valid(console):
		console.queue_free()
		await test_runner.get_tree().process_frame

func _admin_lingering_counts() -> Array[int]:
	var counts: Array[int] = []
	for index: int in range(game.game_data.combatLocationDatas.size()):
		counts.append(game.game_data.get_combat_location(index).lingering_effects.size())
	return counts

func _admin_find_opponent_card(card_name: String) -> CardData:
	for index: int in range(3):
		for card: CardData in game.game_data.get_cards_in_zone(GameZone.camp_zone_for(index, false)):
			if card.cardName == card_name:
				return card
	return null

func test_admin_enemy_ui_random_default_and_fixed_locations() -> bool:
	var template: CardData = _admin_console_template("Wrath of Above")
	if not assert_test_not_null(template, "Use the test-owned opponent Wrath fixture"):
		return false
	var console: AdminConsole = load("res://Game/scenes/AdminConsole.tscn").instantiate()
	console.game = game
	test_runner.add_child(console)
	await test_runner.get_tree().process_frame
	if not assert_test_equal(console.enemy_location.item_count, 4,
			"Admin location dropdown must expose Random and the three locations"):
		await _admin_console_cleanup(console)
		return false
	if not assert_test_equal(console.enemy_location.get_item_text(console.enemy_location.selected),
			"Random", "Admin location selection defaults to Random"):
		await _admin_console_cleanup(console)
		return false
	console.enemy_card_input.text = "Wrath of Above"
	var initial_budgets: Array[int] = []
	for lieutenant: LieutenantData in game.game_data.lieutenant_datas:
		initial_budgets.append(lieutenant.gold.getValue())
	var initial_player_gold: int = game.game_data.player_gold.getValue()
	if not assert_test_true(await _admin_console_cast(console),
			"Pressing the real admin button casts at a random location"):
		await _admin_console_cleanup(console)
		return false
	var expected_counts: Array[int] = _admin_lingering_counts()
	if not assert_test_equal(expected_counts.reduce(func(total: int, n: int) -> int: return total + n, 0),
			1, "The default Random selection creates exactly one Wrath"):
		await _admin_console_cleanup(console)
		return false
	for selected: int in [1, 2, 3]:
		console.enemy_location.select(selected)
		expected_counts[selected - 1] += 1
		if not assert_test_true(await _admin_console_cast(console),
				"Admin button must cast with dropdown selection " + str(selected)):
			await _admin_console_cleanup(console)
			return false
		if not assert_test_equal(_admin_lingering_counts(), expected_counts,
				"Left, Middle and Right selections must cast at their exact locations"):
			await _admin_console_cleanup(console)
			return false
		if not assert_test_true(console.visible and not console.play_enemy_button.disabled
				and console.enemy_card_status.text.is_empty(),
				"Successful UI casts restore the console without an error status"):
			await _admin_console_cleanup(console)
			return false
	var budgets_after: Array[int] = []
	for lieutenant: LieutenantData in game.game_data.lieutenant_datas:
		budgets_after.append(lieutenant.gold.getValue())
	var passed: bool = assert_test_equal([budgets_after, game.game_data.player_gold.getValue()],
		[initial_budgets, initial_player_gold],
		"Admin casts ignore Wrath's printed cost and casting conditions without spending gold")
	await _admin_console_cleanup(console)
	return passed

func test_admin_enemy_ui_assigns_lieutenant_role_or_general_provenance() -> bool:
	var template: CardData = _admin_console_template("Graveyard")
	if not assert_test_not_null(template, "Use the test-owned opponent Graveyard fixture"):
		return false
	var console: AdminConsole = load("res://Game/scenes/AdminConsole.tscn").instantiate()
	console.game = game
	test_runner.add_child(console)
	await test_runner.get_tree().process_frame
	console.enemy_card_input.text = "Graveyard"
	console.enemy_location.select(2)
	var budgets_before: Array[int] = []
	for lieutenant: LieutenantData in game.game_data.lieutenant_datas:
		budgets_before.append(lieutenant.gold.getValue())
	if not assert_test_true(await _admin_console_cast(console),
			"An opponent card outside the General deck casts as the selected Lieutenant"):
		await _admin_console_cleanup(console)
		return false
	var lieutenant_card: CardData = _admin_find_opponent_card("Graveyard")
	if not assert_test_not_null(lieutenant_card, "Lieutenant's Graveyard enters play"):
		await _admin_console_cleanup(console)
		return false
	var lieutenant_role: String = game.game_data.lieutenant_datas[1].role
	if not assert_test_equal([lieutenant_card.lieutenant_role, lieutenant_card.played_by_general],
			[lieutenant_role, false],
			"Lieutenant casts carry the chosen Lieutenant role, not General provenance"):
		await _admin_console_cleanup(console)
		return false
	game.game_data.encounter_deck_list.general_deck = DeckList.new([template])
	console.enemy_location.select(1)
	if not assert_test_true(await _admin_console_cast(console),
			"The same card name in the General deck casts through the General route"):
		await _admin_console_cleanup(console)
		return false
	var general_card: CardData = null
	for card: CardData in game.game_data.get_cards_in_zone(GameZone.e.LOCATION_1_OPPONENT_CAMP):
		if card.cardName == "Graveyard":
			general_card = card
	if not assert_test_not_null(general_card, "General's Graveyard enters at the selected location"):
		await _admin_console_cleanup(console)
		return false
	var passed: bool = assert_test_true(general_card.played_by_general
			and general_card.lieutenant_role.is_empty(),
			"General casts retain General provenance and have no Lieutenant role")
	if passed:
		passed = assert_test_equal(budgets_before, [
			game.game_data.lieutenant_datas[0].gold.getValue(),
			game.game_data.lieutenant_datas[1].gold.getValue(),
			game.game_data.lieutenant_datas[2].gold.getValue(),
		], "Neither route spends Lieutenant gold")
	await _admin_console_cleanup(console)
	return passed

func test_admin_enemy_spell_no_legal_target_cleans_up_without_spellcast() -> bool:
	var template: CardData = CardData.new()
	template.cardName = "Admin No-Target Spell Fixture"
	template.addType(CardData.CardType.SPELL)
	template.spell_effects = [{
		"effect_type": EffectType.Type.DEAL_DAMAGE,
		"effect_parameters": {"ValidTargets": "Creature+Card.OppCtrl", "NumDamage": 1},
	}]
	CardLoaderAL.opponentCards.append(template)
	var console: AdminConsole = load("res://Game/scenes/AdminConsole.tscn").instantiate()
	console.game = game
	test_runner.add_child(console)
	await test_runner.get_tree().process_frame
	console.enemy_card_input.text = template.cardName
	var hands_before: int = 0
	for zone: GameZone.e in [GameZone.e.HAND_COMMANDER, GameZone.e.HAND_AGGRO,
			GameZone.e.HAND_CONTROL, GameZone.e.HAND_COMBO]:
		hands_before += game.game_data.get_cards_in_zone(zone).size()
	var spell_events: Array[CardData] = []
	game.runtime.spell_cast.connect(func(card: CardData) -> void: spell_events.append(card))
	var clicked: bool = await _admin_console_cast(console)
	var hands_after: int = 0
	for zone: GameZone.e in [GameZone.e.HAND_COMMANDER, GameZone.e.HAND_AGGRO,
			GameZone.e.HAND_CONTROL, GameZone.e.HAND_COMBO]:
		hands_after += game.game_data.get_cards_in_zone(zone).size()
	var passed: bool = assert_test_true(clicked and console.visible
			and not console.play_enemy_button.disabled
			and console.enemy_card_status.text.contains("Could not play enemy card")
			and hands_after == hands_before
			and spell_events.is_empty()
			and not game.runtime.interactions.is_busy(),
			"No legal mandatory target must fail, destroy its temporary card, emit no SpellCast, and restore the UI")
	CardLoaderAL.opponentCards.erase(template)
	await _admin_console_cleanup(console)
	return passed
