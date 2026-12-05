extends BaseTestManager
class_name ViewTestManager

# No @onready - UI references will be set by TestGameRunner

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

# === VIEW TESTS (Animation and visual feedback tests) ===

func test_initial_battlefield_layout_matches_global_view() -> bool:
	var view: GameView = game.game_view
	var initial_transforms: Array[Transform3D] = []
	var initial_world_bases: Array[Basis] = []
	for index: int in range(view.combat_zones.size()):
		var zone: CombatZone = view.combat_zones[index]
		if not assert_test_true(zone.is_compact, "Every location must start in compact overview mode"):
			return false
		var expected: Vector3 = view._reference_zone_position + Vector3((index - 1) * zone.get_compact_width(), 0, 0)
		if not assert_test_true(zone.position.is_equal_approx(expected), "Initial overview locations must tile at compact-width spacing"):
			return false
		if not assert_test_true(is_equal_approx((zone.floor_mesh.mesh as QuadMesh).size.x, zone.get_compact_width()), "Initial overview floors must have compact width"):
			return false
		if not assert_test_true(is_equal_approx((zone.collision_shape.shape as BoxShape3D).size.x,
				zone._base_collision_size.x * CombatZone.COMPACT_WIDTH_SCALE),
				"Initial overview collisions must have compact width"):
			return false
		for grid: GridContainer3D in [zone.ally_side, zone.opponent_side, zone.ally_camp, zone.opponent_camp]:
			initial_transforms.append(grid.transform)
			initial_world_bases.append(grid.global_transform.basis)
			if not assert_test_true(is_equal_approx(grid.position.x, CombatZone.COMPACT_GRID_X),
					"Every combat/camp grid must share the compact local x anchor in wide view"):
				return false
	view.set_battlefield_focus(1)
	await game.get_tree().create_timer(0.4).timeout
	if not _assert_battlefield_grid_geometry(view, initial_transforms, initial_world_bases, false, "Focused view"):
		return false
	if not _assert_battlefield_zone_widths(view, false, "Focused view"):
		return false
	view.set_battlefield_focus(-1)
	await game.get_tree().create_timer(0.4).timeout
	return _assert_battlefield_grid_geometry(view, initial_transforms, initial_world_bases, true,
		"Returning to wide view") and _assert_battlefield_zone_widths(view, true, "Returning to wide view")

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
		var offset: float = (index - 1) * view.combat_zones[1].get_compact_width() \
			if focus_index == -1 else (index - focus_index) * GameView._FOCUS_SPACING
		var expected: Vector3 = view._reference_zone_position + Vector3(offset, 0.0, 0.0)
		if not assert_test_true(view.combat_zones[index].position.is_equal_approx(expected),
				"%s must leave each location at its requested layout position" % stage):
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
	if not _assert_battlefield_grid_geometry(view, authored_local_transforms, initial_world_bases, true, "Initial wide view"):
		return false

	for focus_index: int in range(view.combat_zones.size()):
		view.set_battlefield_focus(focus_index)
		await game.get_tree().create_timer(0.12).timeout
		var stage: String = "Animated transition to focus %d" % focus_index
		if not _assert_battlefield_resize_intermediate(view, false, stage):
			return false
		if not _assert_battlefield_card_sizes(cards, initial_card_bases, stage):
			return false
		await game.get_tree().create_timer(0.28).timeout
		stage = "Focused view %d" % focus_index
		if not _assert_battlefield_grid_geometry(view, authored_local_transforms, initial_world_bases, false, stage):
			return false
		if not _assert_battlefield_zone_widths(view, false, stage):
			return false
		if not _assert_battlefield_card_sizes(cards, initial_card_bases, stage):
			return false

		view.set_battlefield_focus(-1)
		await game.get_tree().create_timer(0.12).timeout
		stage = "Animated return to wide view from focus %d" % focus_index
		if not _assert_battlefield_resize_intermediate(view, true, stage):
			return false
		if not _assert_battlefield_card_sizes(cards, initial_card_bases, stage):
			return false
		await game.get_tree().create_timer(0.28).timeout
		stage = "Wide view after focus %d" % focus_index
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
		0.1, (column / zone.opponent_side.grid_size_x) * zone.opponent_side.spacing)
	return view.global_position.is_equal_approx(zone.opponent_side.to_global(expected)) \
		and view.card_representation.position.is_zero_approx()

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
		if not assert_test_equal(cards[index].current_zone, GameZone.camp_zone_for(index, false), "Synchronized resizing must leave Camp models unchanged"):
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
	if not assert_test_true(changes.is_empty() and first.current_zone == GameZone.e.LOCATION_2_OPPONENT_CAMP, "Previewing must not move models or emit movement events"):
		return false
	if not assert_test_equal(game.game_view.get_card_view(first).get_parent(), game.game_view.combat_zones[1].opponent_camp, "Preview must retain the Camp view parent and model semantics"):
		return false
	# Deliberately mutate model configuration without gameplay or dirty signals.
	game.game_data.get_cards_in_zone(GameZone.e.LOCATION_2_OPPONENT_CAMP).reverse()
	last._keywords.append("Giant")
	await _wait_for_formation_preview()
	if not assert_test_true(_preview_matches_frontline(last, 1, 0) and _preview_matches_frontline(first, 1, 2), "Reordering and silent Giant-size changes must be reconciled without effect-specific notifications"):
		return false
	var newcomer: CardData = createCardFromName("Goblin", GameZone.e.LOCATION_2_OPPONENT_CAMP, false)
	await _wait_for_formation_preview()
	if not assert_test_true(_preview_matches_frontline(newcomer, 1, 3), "Newly created units must join the projected formation"):
		return false
	await game.execute_move_card(last, GameZone.e.GRAVEYARD_OPPONENT)
	await _wait_for_formation_preview()
	if not assert_test_true(_preview_matches_frontline(first, 1, 0) and _preview_matches_frontline(newcomer, 1, 1), "Deaths before combat must compact the preview from the remaining authoritative lineup"):
		return false
	return assert_test_equal(first.current_zone, GameZone.e.LOCATION_2_OPPONENT_CAMP, "Reconciliation must preserve Camp rules throughout")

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
	await game.start_combat_for_zone(GameZone.e.COMBAT_PLAYER_1)
	if not assert_test_true(frontline.to_local(game.game_view.get_card_view(last).global_position).is_equal_approx(before), "Real combat entry must match the predicted frontline position while the battlefield focuses"):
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
	if not assert_test_true(late_view.position.is_equal_approx(Vector3(0, 0.1, 0)), "Resolved locations must retain normal Camp layout"):
		return false
	var token: CardData = createCardFromName("Goblin", GameZone.e.LOCATION_1_OPPONENT_CAMP, false)
	await _wait_for_formation_preview()
	if not assert_test_false(_preview_matches_frontline(token, 0, 2), "A new unit must not reactivate the preview after this turn's combat resolved"):
		return false
	game.game_data.reset_combat_resolution_flags()
	await _wait_for_formation_preview()
	return assert_test_true(_preview_matches_frontline(late, 0, 0) and _preview_matches_frontline(last, 0, 1)
		and _preview_matches_frontline(token, 0, 2), "Next-turn reset must restore the full projected lineup automatically")

func test_ai_formation_preview_waits_for_gameplay_and_is_idempotent() -> bool:
	var card: CardData = createCardFromName("Goblin", GameZone.e.LOCATION_3_OPPONENT_CAMP, false)
	await _wait_for_formation_preview()
	var view: Card = game.game_view.get_card_view(card)
	var animation: CardAnimator.Playback = view.getAnimator().move_to_position(view.position, 0.5)
	animation.tween.pause()
	var newcomer: CardData = createCardFromName("Goblin", GameZone.e.LOCATION_3_OPPONENT_CAMP, false)
	game.game_data.get_cards_in_zone(GameZone.e.LOCATION_3_OPPONENT_CAMP).reverse()
	await _wait_for_formation_preview()
	if not assert_test_equal(view.getAnimator().current_animation, animation, "Formation reconciliation must not interrupt gameplay animation ownership"):
		return false
	animation.tween.play()
	await animation.wait()
	await _wait_for_formation_preview()
	if not assert_test_true(_preview_matches_frontline(newcomer, 2, 0) and _preview_matches_frontline(card, 2, 1), "Changes made while busy must be reconciled after gameplay settles"):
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
	if not assert_test_equal(camped.current_zone, GameZone.e.LOCATION_2_OPPONENT_CAMP, "AI turn preview must not start combat or advance the model"):
		return false
	await game.execute_move_card(camped, GameZone.e.LOCATION_3_OPPONENT_CAMP)
	await _wait_for_formation_preview()
	if not assert_test_true(_preview_matches_frontline(camped, 2, 0), "Movement effects must recompute the destination location's preview"):
		return false
	if not assert_test_equal(game.game_view.get_card_view(frontline).get_parent(), game.game_view.combat_zones[1].opponent_side, "Preview reconciliation must not reparent actual frontline creatures"):
		return false
	return assert_test_equal(game.game_view.get_card_view(player).position, player_position, "AI previews must leave player Camp layouts unchanged")

func _wait_for_combat_slot_indicators() -> void:
	for attempt: int in range(120):
		if not game.prompts.combat_slot_indicators.is_empty():
			break
		await game.get_tree().process_frame

func test_player_advance_selects_clickable_gap_in_started_combat() -> bool:
	var first: CardData = createCardFromName("Goblin", GameZone.e.COMBAT_PLAYER_2)
	var last: CardData = createCardFromName("Goblin", GameZone.e.COMBAT_PLAYER_2)
	var incoming: CardData = createCardFromName("Goblin", GameZone.e.LOCATION_2_PLAYER_CAMP)
	await game.start_combat_for_zone(GameZone.e.COMBAT_PLAYER_2)
	await game.execute_move_card(first, GameZone.e.GRAVEYARD_PLAYER)
	var command: PlayerCommand = game.submit_player_drop(incoming, game.game_view.combat_zones[1])
	await _wait_for_combat_slot_indicators()
	var indicators: Array[CombatSlotIndicator] = game.prompts.combat_slot_indicators.duplicate()
	if not assert_test_equal(indicators.size(), 2, "Movement must show a clickable gap and a rightmost slot"):
		return false
	if not assert_test_equal([indicators[0].column, indicators[1].column], [0, 2], "Indicators must exactly represent legal combat columns"):
		return false
	if not assert_test_true(indicators[0].visible and indicators[0].get_child(0) is MeshInstance3D, "Empty slots must have visible rectangle geometry"):
		return false
	await game.get_tree().physics_frame
	var camera: Camera3D = game.player_control.camera
	var ray := PhysicsRayQueryParameters3D.create(camera.global_position, indicators[0].global_position)
	ray.collide_with_areas = true
	ray.collide_with_bodies = true
	ray.collision_mask = 1
	var hit: Dictionary = camera.get_world_3d().direct_space_state.intersect_ray(ray)
	if not assert_test_equal(hit.get("collider"), indicators[0], "The visible gap must be ray-clickable, not hidden behind the battlefield's collision"):
		return false
	if not assert_test_equal(incoming.current_zone, GameZone.e.LOCATION_2_PLAYER_CAMP, "Movement must wait for the click before applying"):
		return false
	game.player_control.leftClick.emit(indicators[0])
	for attempt: int in range(120):
		if command.status not in [PlayerCommand.Status.QUEUED, PlayerCommand.Status.EXECUTING]:
			break
		await game.get_tree().process_frame
	if not assert_test_equal(command.status, PlayerCommand.Status.COMPLETED, "Clicking the actual slot must complete the queued advance"):
		return false
	if not assert_test_equal(game.game_data.get_combat_column(incoming), 0, "The creature must occupy the clicked gap, not append"):
		return false
	if not assert_test_equal(game.game_data.get_combat_column(last), 1, "Choosing a gap must not shift other fighters"):
		return false
	if not assert_test_true(game.game_view.get_card_view(incoming).position.is_equal_approx(Vector3(0, 0.1, 0)), "The view must use the chosen slot"):
		return false
	return assert_test_true(game.prompts.combat_slot_indicators.is_empty() and not game.interactions.is_busy(), "Slot outlines and input ownership must be removed after completion")

func test_movement_slot_prompt_cancellation_preserves_card_and_cleans_ui() -> bool:
	var incoming: CardData = createCardFromName("Goblin", GameZone.e.LOCATION_1_PLAYER_CAMP)
	createCardFromName("Goblin", GameZone.e.LOCATION_1_OPPONENT_CAMP, false)
	await game.start_combat_for_zone(GameZone.e.COMBAT_PLAYER_1)
	var command: PlayerCommand = game.submit_player_drop(incoming, game.game_view.combat_zones[0])
	await _wait_for_combat_slot_indicators()
	if not assert_test_equal(game.prompts.combat_slot_indicators.size(), 1, "Even a single available rightmost slot must be indicated"):
		return false
	game.prompts.cancel()
	for attempt: int in range(60):
		if command.status not in [PlayerCommand.Status.QUEUED, PlayerCommand.Status.EXECUTING]:
			break
		await game.get_tree().process_frame
	if not assert_test_equal(incoming.current_zone, GameZone.e.LOCATION_1_PLAYER_CAMP, "Cancelled slot selection must leave the creature in Camp"):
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
	await game.start_combat_for_zone(GameZone.e.COMBAT_PLAYER_1)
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
	createCardFromName("Goblin", GameZone.e.LOCATION_1_OPPONENT_CAMP, false)
	await game.start_combat_for_zone(GameZone.e.COMBAT_PLAYER_1)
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
	if not assert_test_equal(incoming.current_zone, GameZone.e.LOCATION_1_PLAYER_CAMP, "Teardown during placement must not move the card"):
		return false
	if not assert_test_true(prompts.combat_slot_indicators.is_empty(), "Teardown must remove all slot markers"):
		return false
	return assert_test_null(game_ref.get_ref(), "The placement prompt must not retain the destroyed Game")

func test_slot_selection_restores_graveyard_view_and_repositions_frontline() -> bool:
	var removed: CardData = createCardFromName("Goblin", GameZone.e.COMBAT_PLAYER_1)
	var existing: CardData = createCardFromName("Goblin", GameZone.e.COMBAT_PLAYER_1)
	await game.start_combat_for_zone(GameZone.e.COMBAT_PLAYER_1)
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
	if not assert_test_equal(view.get_parent(), game.game_view.combat_zones[0].ally_side, "Recreated view must use the chosen frontline grid"):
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
	await game.start_combat_for_zone(GameZone.e.COMBAT_PLAYER_2)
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
	if not assert_test_equal(last_view.get_parent(), game.game_view.combat_zones[1].ally_camp, "Resolution must still return survivors to Camp"):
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
	if not assert_test_equal(command.destination, GameZone.e.LOCATION_3_PLAYER_CAMP, "A UI battlefield drop must target its Camp"):
		return false
	if not assert_test_equal(command.status, PlayerCommand.Status.COMPLETED, "Pointholder must be playable through the UI at zero gold with no friendly creatures at the destination"):
		return false
	if not assert_test_equal(card.current_zone, GameZone.e.LOCATION_3_PLAYER_CAMP, "The real card must enter the selected location"):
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
	if not assert_test_equal(children[0].current_zone, GameZone.e.LOCATION_2_PLAYER_CAMP, "The child model must belong to Elder's middle battlefield"):
		return false
	var child_view: Card = game.game_view.get_card_view(children[0])
	if not assert_test_not_null(child_view, "Token creation must create a visible card"):
		return false
	return assert_test_equal(child_view.get_parent(), game.game_view.combat_zones[1].ally_camp, "The token view must appear in the middle camp, not merely have the correct model zone")

func _run_combat_movement_batch(starting: bool, results: Array[bool]) -> void:
	if starting:
		await game.start_combat_for_zone(GameZone.e.COMBAT_PLAYER_1)
	else:
		await game.resolve_combat_for_zone(GameZone.e.COMBAT_PLAYER_1)
	results.append(true)

func _verify_combat_movement_batch(starting: bool, cancel: bool = false) -> bool:
	var cards: Array[CardData] = []
	var origins: Array[GameZone.e] = [
		GameZone.e.COMBAT_PLAYER_1, GameZone.e.COMBAT_PLAYER_1, GameZone.e.COMBAT_OPPONENT_1]
	if starting:
		origins.assign([GameZone.e.LOCATION_1_OPPONENT_CAMP,
			GameZone.e.LOCATION_1_OPPONENT_CAMP, GameZone.e.LOCATION_1_OPPONENT_CAMP])
	for origin: GameZone.e in origins:
		var card: CardData = createCardFromName("Goblin", origin, GameZone.is_player_zone(origin))
		card.power = 0
		card.toughness = 0
		cards.append(card)
	await game.get_tree().process_frame
	var paused: Array[CardAnimator.Playback] = []
	var animators: Array[CardAnimator] = []
	for card: CardData in cards:
		var animator: CardAnimator = game.game_view.get_card_view(card).getAnimator()
		animators.append(animator)
		animator.gameplay_started.connect(func(playback: CardAnimator.Playback) -> void:
			if animator._current_animation_name == "settle_to_slot":
				playback.tween.pause()
				paused.append(playback))
	var results: Array[bool] = []
	_run_combat_movement_batch(starting, results)
	for attempt: int in range(60):
		if paused.size() == cards.size():
			break
		await game.get_tree().process_frame
	if not assert_test_equal(paused.size(), cards.size(), "Every combat movement must start before any paused movement finishes"):
		return false
	if not assert_test_true(results.is_empty() and game.playerControlLock.isLocked(), "Combat must wait for the entire movement batch while retaining control"):
		return false
	if not assert_test_true(game.game_view.has_blocking_presentation(), "Pooled moves must still block player commands"):
		return false
	if cancel:
		game.interactions.shutdown()
		for animator: CardAnimator in animators:
			animator.cancel_animation()
	else:
		for index: int in range(paused.size() - 1):
			paused[index].tween.play()
			await paused[index].wait()
		if not assert_test_true(results.is_empty(), "The batch must not finish until its last movement settles"):
			return false
		paused[-1].tween.play()
	for attempt: int in range(60):
		if not results.is_empty():
			break
		await game.get_tree().process_frame
	if not assert_test_equal(results, [true], "Movement batch must settle exactly once, including cancellation"):
		return false
	var presentation: GameScenePresentation = game.runtime.presentation as GameScenePresentation
	if not assert_test_true(presentation._movement_batch_depth == 0 and presentation._pending_movements.is_empty(), "Completed batches must release all collection state"):
		return false
	if not assert_test_false(game.playerControlLock.isLocked() or game.game_view.has_blocking_presentation(), "Settled batch must release locks and presentation ownership"):
		return false
	if cancel:
		return assert_test_false(game.game_data.combatLocationDatas[0].isCombatResolved.value, "Cancelled returns must not complete the location")
	for card: CardData in cards:
		var destination: GameZone.e = GameZone.e.COMBAT_OPPONENT_1 if starting else (
			GameZone.e.LOCATION_1_PLAYER_CAMP if card.playerControlled else GameZone.e.LOCATION_1_OPPONENT_CAMP)
		if not assert_test_equal(card.current_zone, destination, "Batching must preserve each card's gameplay destination"):
			return false
		if not assert_test_true(game.game_view.get_card_view(card).card_representation.position.is_zero_approx(), "Every movement must reach its final visual position"):
			return false
	return true

func test_combat_start_pools_frontline_movements() -> bool:
	return await _verify_combat_movement_batch(true)

func test_combat_end_pools_both_sides_camp_returns() -> bool:
	return await _verify_combat_movement_batch(false)

func test_combat_movement_batch_cancellation_releases_waiters() -> bool:
	return await _verify_combat_movement_batch(false, true)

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
	await game.execute_move_card(card, GameZone.e.COMBAT_PLAYER_1)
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
	_move_card_for_batch_test(card, GameZone.e.COMBAT_PLAYER_1, moved)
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
	await game.execute_move_card(card, GameZone.e.COMBAT_PLAYER_1)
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
	await game.execute_move_card(card, GameZone.e.COMBAT_PLAYER_1)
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
	if not assert_test_equal(game.game_view.combat_zones[0].location_fill_player.control.current_value, 3.0, "Runtime capture damage must update the bound scene bar"):
		return false
	location.player_capture_current.value = 10
	runtime.outcomes.check_captures()
	if not assert_test_equal([runtime.data.player_points.value, location.player_capture_threshold.value], [1, 15], "Direct runtime capture must retain scene-backed rewards"):
		return false
	var game_ref: WeakRef = weakref(game)
	await test_runner.cleanup_game()
	await test_runner.get_tree().process_frame
	if not assert_test_true(runtime.outcomes.location_capturing.get_connections().is_empty(), "Scene exit must detach capture presentation from a retained runtime"):
		return false
	return assert_test_null(game_ref.get_ref(), "Runtime outcome signals must not retain the scene")

func test_combat_location_view_binding_rebinds_and_releases_runtime_state() -> bool:
	var view: CombatZone = game.game_view.combat_zones[1]
	var original: CombatLocationData = game.runtime.data.get_combat_location(1)
	if not assert_test_equal(view.location_data, original, "Combat view must bind the runtime's indexed location"):
		return false
	original.player_capture_current.value = 4
	original.opponent_capture_threshold.value = 17
	original.isCombatResolved.value = true
	if not assert_test_equal(view.location_fill_player.control.current_value, 4.0, "Bound player capture bar must follow runtime state"):
		return false
	if not assert_test_equal(view.location_fill_opponent.control.max_value, 17.0, "Bound opponent threshold must follow runtime state"):
		return false
	if not assert_test_equal(view.resolve_fight_button.resolve_fight.text, "DONE", "Bound completion button must follow runtime state"):
		return false
	var replacement := CombatLocationData.new()
	replacement.player_capture_current.value = 2
	view.bind_location(replacement)
	view.bind_location(replacement)
	original.player_capture_current.value = 9
	original.isCombatResolved.value = true
	if not assert_test_equal(view.location_fill_player.control.current_value, 2.0, "Rebinding must initialize the new model and disconnect the old capture bar"):
		return false
	if not assert_test_equal(view.resolve_fight_button.resolve_fight.text, "FIGHT", "Rebinding must initialize unresolved button state"):
		return false
	if not assert_test_false(original.player_capture_current.value_changed.is_connected(view.location_fill_player.setCurrentValue), "Old model must not retain view subscriptions"):
		return false
	view.bind_location(original)
	var runtime: MatchRuntime = game.runtime
	await test_runner.cleanup_game()
	await test_runner.get_tree().process_frame
	for location: CombatLocationData in runtime.data.combatLocationDatas:
		for observable: Variant in [location.player_capture_current, location.player_capture_threshold,
				location.opponent_capture_current, location.opponent_capture_threshold, location.isCombatResolved]:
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
	results.append(await game.runtime.choose_card([CardLoaderAL.getCardByName("Goblin")], true, null))

func test_combat_controller_position_exchange_updates_model_and_view() -> bool:
	var first: CardData = createCardFromName("Goblin", GameZone.e.COMBAT_PLAYER_1)
	var middle: CardData = createCardFromName("Goblin", GameZone.e.COMBAT_PLAYER_1)
	var last: CardData = createCardFromName("Goblin", GameZone.e.COMBAT_PLAYER_1)
	var opponent: CardData = createCardFromName("Goblin", GameZone.e.COMBAT_OPPONENT_1, false)
	var camped: CardData = createCardFromName("Goblin", GameZone.e.LOCATION_1_PLAYER_CAMP)
	if not assert_test_true(game.exchange_card_positions_in_combat(first, last), "Game facade must delegate same-zone exchanges to the combat owner"):
		return false
	if not assert_test_equal(game.game_data.get_cards_in_zone(GameZone.e.COMBAT_PLAYER_1), [last, middle, first], "Exchange must swap model order without moving the middle card"):
		return false
	var first_view: Card = game.game_view.get_card_view(first)
	var middle_view: Card = game.game_view.get_card_view(middle)
	var last_view: Card = game.game_view.get_card_view(last)
	var parent: Node = first_view.get_parent()
	if not assert_test_equal(parent.get_children(), [last_view, middle_view, first_view], "View order must match the combat model"):
		return false
	if not assert_test_equal(game.combat.get_creatures_in_front(last), [opponent], "Front targeting must immediately use the exchanged order"):
		return false
	if not assert_test_false(game.combat.exchange_positions(last, opponent), "Combat owner must reject exchanges across opposing sides"):
		return false
	if not assert_test_false(game.combat.exchange_positions(last, camped), "Combat owner must reject exchanges with camp cards"):
		return false
	if not assert_test_equal(game.game_data.get_cards_in_zone(GameZone.e.COMBAT_PLAYER_1), [last, middle, first], "Rejected exchanges must not mutate combat order"):
		return false
	var controller: CombatController = game.combat
	var game_ref: WeakRef = weakref(game)
	await test_runner.cleanup_game()
	await test_runner.get_tree().process_frame
	if not assert_test_not_null(controller, "Test must retain the combat owner across teardown"):
		return false
	return assert_test_null(game_ref.get_ref(), "Neither the retained combat owner nor its internal resolver may retain Game")

func test_orphaned_registry_clears_on_teardown_without_retaining_game() -> bool:
	var registry: OrphanedAbilityRegistry = game.orphaned_registry
	var game_ref: WeakRef = weakref(game)
	var source := CardData.new()
	source.cardName = "Persistent Teardown Source"
	var ability := TriggeredAbility.new(source, TriggeredAbility.GameEventType.END_OF_TURN, EffectType.Type.ADD_GOLD)
	game.register_orphaned_ability(ability)
	if not assert_test_equal(registry.abilities, [ability], "Registry must own the live ability before teardown"):
		return false
	await test_runner.cleanup_game()
	await test_runner.get_tree().process_frame
	if not assert_test_true(registry.abilities.is_empty(), "Game exit must clear even persistent abilities from a retained registry"):
		return false
	if not assert_test_null(ability.game_ref.get_ref(), "Retained ability must not keep Game alive"):
		return false
	return assert_test_null(game_ref.get_ref(), "Retained registry must not keep Game alive")

func test_battle_outcome_coordinator_does_not_retain_game() -> bool:
	var coordinator: BattleOutcomeCoordinator = game.outcomes
	var game_ref: WeakRef = weakref(game)
	var view: CombatZone = game.game_view.combat_zones[0]
	var location: CombatLocationData = view.location_data
	var before: int = location.player_capture_current.value
	game._apply_damage_to_location(0, true, view)
	if not assert_test_equal(location.player_capture_current.value, before, "Nonpositive location damage must leave capture progress unchanged"):
		return false
	game._apply_damage_to_location(1, true, view)
	await game.game_view.flush_resolved_events()
	if not assert_test_equal(location.player_capture_current.value, before + 1, "Location damage facade must update the coordinator's capture state"):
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
	var template: CardData = CardLoaderAL.getCardByName("Goblin")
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
	if not assert_test_equal(results, [[target]], "Selection should return its chosen cards"):
		return false
	if not assert_test_false(game.interactions.is_busy(), "A standalone selection must release its session"):
		return false
	if not assert_test_true(game.can_player_issue_commands(), "An ability/effect selection must not leave the command gate locked"):
		return false
	if not assert_test_equal(card.position, position_before, "Selection preview must restore the source's layout position"):
		return false
	return assert_test_true(card.card_representation.position.is_zero_approx(), "Selection cleanup restores the source's visual position")

func test_managed_cast_cancellation_during_preparation_restores_hand() -> bool:
	var source: CardData = createCardFromName("Bolt", GameZone.e.HAND_PLAYER)
	setPlayerGold(5)
	var completed: Array = []
	_play_card_for_view_test(source, GameZone.e.LOCATION_1_PLAYER_CAMP, completed)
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
	var source: CardData = createCardFromName("Bolt", GameZone.e.HAND_PLAYER)
	setPlayerGold(5)
	var completed: Array = []
	_play_card_for_view_test(source, GameZone.e.LOCATION_1_PLAYER_CAMP, completed)
	await game.execute_move_card(source, GameZone.e.LOCATION_2_PLAYER_CAMP)
	if not assert_test_equal(game.game_view.get_card_view(source).get_parent(), game.game_view.combat_zones[1].ally_camp, "Cancelled cast must not restore a newer forced move"):
		return false
	return assert_test_false(game.interactions.is_busy(), "Superseded preparation releases the cast session")

func test_managed_cast_failed_payment_restores_hand() -> bool:
	var source: CardData = createCardFromName("Bolt", GameZone.e.HAND_PLAYER)
	createCardFromName("Goblin", GameZone.e.LOCATION_1_PLAYER_CAMP)
	setPlayerGold(0)
	var selections := MatchSelections.CardPlaySelections.new()
	selections.spell_targets.append(game.game_data.get_cards_in_zone(GameZone.e.LOCATION_1_PLAYER_CAMP)[0])
	await game.tryPlayCard(source, GameZone.e.LOCATION_1_PLAYER_CAMP, selections)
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
	var bolt: CardData = createCardFromName("Bolt", GameZone.e.HAND_PLAYER)
	var target: CardData = createCardFromName("Goblin", GameZone.e.LOCATION_1_OPPONENT_CAMP, false)
	var prompts: Array[bool] = []
	game.selection_manager.selection_started.connect(func() -> void:
		prompts.append(true)
		game.cancelSelection())
	if not assert_test_true(await game.tryPlayCard(bolt, GameZone.e.LOCATION_1_PLAYER_CAMP), "Bolt must automatically target the sole legal unit"):
		return false
	if not assert_test_true(prompts.is_empty(), "Bolt must not ask to confirm a forced target"):
		return false
	if not assert_test_equal(bolt.current_zone, GameZone.e.GRAVEYARD_PLAYER, "The automatically targeted spell must still be cast"):
		return false
	return assert_test_equal(target.current_zone, GameZone.e.GRAVEYARD_OPPONENT, "The forced target must receive Bolt's damage")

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

func test_managed_selection_immediate_confirmation_releases_session() -> bool:
	var request: SelectionRequest = SelectionRequest.new().with_count(0)
	var result: Variant = await game.start_card_selection(request)
	if not assert_test_equal(result, [], "Immediate completion must not lose the selection result"):
		return false
	if not assert_test_false(game.selection_manager.is_selecting(), "Immediate completion must clean up selection UI"):
		return false
	return assert_test_true(game.can_player_issue_commands(), "Immediate completion releases its session")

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
	if not assert_test_equal(merchant.current_zone, GameZone.e.LOCATION_2_PLAYER_CAMP, "Merchant must stay at the played location"):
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
	if not assert_test_equal(source.current_zone, GameZone.e.LOCATION_2_PLAYER_CAMP, "Prompt must not change its battlefield location"):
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
	return assert_test_equal(game.game_data.get_card_zone(second), GameZone.e.LOCATION_2_PLAYER_CAMP, "Queued drop must reach its destination")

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
	if not assert_test_true(game.game_view.card_choice_picker.visible and game.game_view._collecting_combat,
			"Combat must suspend in a strike prompt after presentation collection opens"):
		return false
	# Seed the same buffers later strikes would fill, ensuring cleanup releases
	# retained model references as well as the blocking flag.
	game.game_view.record_combat_hit(player, opponent)
	game.game_view.queue_resolved_event({
		"event_type": EffectType.Type.DEAL_DAMAGE, "success": true,
		"data": {"combat_damage": true, "presentation": {"text": "Cancelled", "position": Vector3.ZERO}}
	})
	if not assert_test_true(not game.game_view._combat_hits.is_empty() and not game.game_view._combat_presentations.is_empty(),
			"The regression must exercise nonempty combat buffers"):
		return false
	game.interactions.shutdown()
	if not assert_test_equal(completed, [true], "Cancelled prompt must let combat unwind"):
		return false
	if not assert_test_false(game.game_view._collecting_combat or game.game_view._playing_combat or
			game.game_view.has_blocking_presentation(), "Cancelled combat must release collection and playback ownership"):
		return false
	if not assert_test_true(game.game_view._combat_hits.is_empty() and game.game_view._combat_presentations.is_empty(),
			"Cancelled combat must discard buffered hits and event records"):
		return false
	if not assert_test_equal([player.damage, opponent.damage, game.state_based_defer_depth], [0, 0, 0],
			"Cancelled strike must not apply damage, and deferred state checks must unwind"):
		return false
	return assert_test_false(game.playerControlLock.isLocked(), "Cancelled combat must release its control lock")

func test_shutdown_during_combat_animation_unwinds_without_finishing_turn() -> bool:
	var player: CardData = createCardFromName("Goblin", GameZone.e.COMBAT_PLAYER_1)
	var opponent: CardData = createCardFromName("Goblin", GameZone.e.COMBAT_OPPONENT_1, false)
	await game.start_combat_for_zone(GameZone.e.COMBAT_PLAYER_1)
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
	if not assert_test_equal(player.current_zone, GameZone.e.COMBAT_PLAYER_1, "Cancelled combat must not run deferred deaths or return fighters to camp"):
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
	if not assert_test_equal(source.current_zone, GameZone.e.LOCATION_2_PLAYER_CAMP, "Model movement must precede its entry trigger"):
		return false
	if not assert_test_equal(game.game_view.get_card_view(source).get_parent(), game.game_view.combat_zones[1].ally_camp, "Entry trigger must wait for the view to reach the new camp"):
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
	await game.get_tree().create_timer(0.1).timeout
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
	var rejected: PlayerCommand = game.submit_player_drop(data, game.game_view.channel_area)
	if not assert_test_equal(rejected.status, PlayerCommand.Status.REJECTED, "Camp-to-channel drop must fail admission"):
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
	game.submit_player_drop(data, game.game_view.channel_area)
	if not assert_test_equal(card.card_representation.position, preview, "Rejected duplicate must not restore a preview owned by another queued action"):
		return false
	data.playerControlled = false
	data.playerControlled = true
	var newer: CardAnimator.Playback = card.getAnimator().move_to_position(card.position, 0.1)
	game.submit_player_drop(data, game.game_view.channel_area)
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
	var channel: PlayerCommand = game.submit_player_drop(channelled, game.game_view.channel_area)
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
	return assert_test_equal(extra.current_zone, GameZone.e.LOCATION_2_PLAYER_CAMP, "Hidden-hand play must retain its captured destination")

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
	await game.start_combat_for_zone(GameZone.e.COMBAT_PLAYER_1)
	var command: PlayerCommand = game.submit_player_combat(GameZone.e.COMBAT_PLAYER_1)
	if command.status in [PlayerCommand.Status.QUEUED, PlayerCommand.Status.EXECUTING]:
		await command.settled
	if not assert_test_equal(end_observations, [true], "Manual combat must draw and present the player card before end-of-combat triggers"):
		return false
	return assert_test_equal(command.status, PlayerCommand.Status.COMPLETED, "The combat command must finish after its draw presentation")

func test_end_turn_starts_first_player_frontline_and_waits_for_manual_combat() -> bool:
	var first: CardData = createCardFromName("Goblin", GameZone.e.COMBAT_PLAYER_1)
	var later: CardData = createCardFromName("Goblin", GameZone.e.COMBAT_PLAYER_2)
	var opponent: CardData = createCardFromName("Goblin", GameZone.e.LOCATION_1_OPPONENT_CAMP, false)
	first.power = 0
	first.toughness = 0
	later.power = 0
	later.toughness = 0
	opponent.power = 0
	opponent.toughness = 0
	var before: int = game.game_data.current_turn.value
	var phases: Array[String] = []
	game.end_of_turn.connect(func(_card: CardData) -> void: phases.append("end"))
	game.beginning_of_turn.connect(func(_card: CardData) -> void: phases.append("begin"))
	var command: PlayerCommand = game.submit_player_end_turn()
	if command.status in [PlayerCommand.Status.QUEUED, PlayerCommand.Status.EXECUTING]:
		await command.settled
	await game.get_tree().process_frame
	if not assert_test_true(game.game_data.get_combat_location(0).isCombatStarted and not game.game_data.get_combat_location(1).isCombatStarted, "End turn must start only the first pending player frontline"):
		return false
	if not assert_test_true(opponent.current_zone == GameZone.e.COMBAT_OPPONENT_1 and first.damage == 0 and not game.game_data.get_combat_location(0).isCombatResolved.value, "Starting must deploy AI units through normal combat flow without resolving damage"):
		return false
	if not assert_test_true(phases.is_empty() and game.game_data.current_turn.value == before and not game.playerControlLock.isLocked(), "Paused end turn must not emit phases, draw or retain its control lock"):
		return false
	if not assert_test_true(game.game_view.main_action_button.disabled, "Draw/end-turn button must be disabled during a started fight"):
		return false
	var blocked: PlayerCommand = game.submit_player_end_turn()
	if not assert_test_equal(blocked.status, PlayerCommand.Status.REJECTED, "The model gateway must also reject end turn during active combat"):
		return false
	await game.resolve_combat_for_zone(GameZone.e.COMBAT_PLAYER_1)
	await game.get_tree().process_frame
	if not assert_test_false(game.game_view.main_action_button.disabled, "Resolving the fight must re-enable end turn"):
		return false
	command = game.submit_player_end_turn()
	if command.status in [PlayerCommand.Status.QUEUED, PlayerCommand.Status.EXECUTING]:
		await command.settled
	if not assert_test_true(game.game_data.get_combat_location(1).isCombatStarted and phases.is_empty(), "A subsequent click must start the next frontline without advancing phases"):
		return false
	await game.resolve_combat_for_zone(GameZone.e.COMBAT_PLAYER_2)
	command = game.submit_player_end_turn()
	if command.status in [PlayerCommand.Status.QUEUED, PlayerCommand.Status.EXECUTING]:
		await command.settled
	return assert_test_true(game.game_data.current_turn.value == before + 1 and phases == ["end", "begin"], "After all fights, end turn must proceed through the normal next-turn phase/draw sequence exactly once")

func test_end_turn_resolves_ai_attack_despite_player_camp_creatures() -> bool:
	var camper: CardData = createCardFromName("Goblin", GameZone.e.LOCATION_1_PLAYER_CAMP)
	var attacker: CardData = createCardFromName("Goblin", GameZone.e.LOCATION_1_OPPONENT_CAMP, false)
	attacker.power = 1
	attacker.toughness = 1
	var attacks: Array[CardData] = []
	game.attack_declared.connect(func(card: CardData) -> void: attacks.append(card))
	var completions: Array[GameZone.e] = []
	game.end_of_combat.connect(func(_card: CardData, zone: GameZone.e) -> void: completions.append(zone))
	var before: int = game.game_data.current_turn.value
	var command: PlayerCommand = game.submit_player_end_turn()
	if command.status in [PlayerCommand.Status.QUEUED, PlayerCommand.Status.EXECUTING]:
		await command.settled
	if not assert_test_true(attacker in attacks and camper not in attacks, "End turn must deploy and resolve AI attacks without advancing player Camp creatures"):
		return false
	if not assert_test_equal(completions.size(), 3, "All unresolved locations without player frontline creatures must finish automatically"):
		return false
	return assert_test_equal(game.game_data.current_turn.value, before + 1, "Player Camp membership must not interrupt normal turn completion")

func test_starting_combat_focuses_its_location() -> bool:
	for index: int in range(3):
		game.game_view.set_battlefield_focus(-1)
		await game.get_tree().create_timer(0.4).timeout
		await game.start_combat_for_zone(GameZone.combat_zone_for(index, true))
		await game.get_tree().create_timer(0.4).timeout
		var focused: CombatZone = game.game_view.combat_zones[index]
		if not assert_test_true(focused.position.is_equal_approx(game.game_view._reference_zone_position) and not focused.is_compact, "Starting combat must center and expand that location even while combat owns the control lock"):
			return false
		for other: int in range(3):
			var expected: Vector3 = game.game_view._reference_zone_position + Vector3((other - index) * game.game_view._FOCUS_SPACING, 0, 0)
			if not assert_test_true(game.game_view.combat_zones[other].position.is_equal_approx(expected), "Other locations must follow the existing focused layout"):
				return false
	return true

func test_cosmetic_rest_is_idle_interruptible_and_nonblocking() -> bool:
	var data: CardData = createCardFromName("Goblin", GameZone.e.HAND_PLAYER)
	var card: Card = game.game_view.get_card_view(data)
	await _wait_for_formation_preview()
	var animator: CardAnimator = card.getAnimator()
	for attempt: int in range(3):
		var hover: CardAnimator.Playback = animator.lift_and_scale()
		hover.tween.pause()
		hover.tween.custom_step(0.003)
		var rest: CardAnimator.Playback = animator.go_to_rest()
		rest.tween.pause()
		if not assert_test_true(animator.current_state == CardAnimator.AnimationState.IDLE and game.game_view.can_start_player_card_movement(card) and not game.game_view.has_blocking_presentation(), "Returning to rest must remain idle, interactive and nonblocking"):
			return false
		var next_hover: CardAnimator.Playback = animator.lift_and_scale()
		if not assert_test_equal(next_hover.status, CardAnimator.Playback.Status.RUNNING, "Hover must immediately interrupt a cosmetic return"):
			return false
		await next_hover.wait()
	var rest: CardAnimator.Playback = animator.go_to_rest()
	rest.tween.pause()
	animator.start_drag()
	if not assert_test_true(animator.is_being_dragged() and rest.status == CardAnimator.Playback.Status.CANCELLED, "Dragging must immediately cancel cosmetic rest"):
		return false
	animator.end_drag(false)
	var gameplay: CardAnimator.Playback = animator.move_to_position(card.position, 0.5)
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

func test_card_popup_respects_hidden_state_and_live_reveal() -> bool:
	var data: CardData = createCardFromName("Goblin", GameZone.e.HAND_AGGRO, false)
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
	var hidden: CardData = createCardFromName("Goblin", GameZone.e.HAND_AGGRO, false)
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
	var data: CardData = createCardFromName("Goblin", GameZone.e.HAND_PLAYER)
	var card: Card = game.game_view.get_card_view(data)
	await _wait_for_formation_preview()
	if not assert_test_true(card.is_small and not card.card_2d.cost_background.visible and not card.card_2d.power_background.visible, "Compact 3D cards must hide embedded cost and power"):
		return false
	if not assert_test_true(card.cost_badge.visible and not card.stats_badge.visible and card.cost_value.text == str(data.goldCost), "Compact hand cards must show only their external cost badge"):
		return false
	if not assert_test_true(card.cost_badge.mesh is CylinderMesh and is_equal_approx(card.cost_badge.mesh.get_aabb().size.x, 0.1) and is_equal_approx(card.cost_badge.mesh.get_aabb().size.z, 0.1), "Cost badge must be circular with half the original rectangle's width"):
		return false
	var art_rect: Rect2 = card.card_2d.card_art.get_global_rect()
	if not assert_test_true(art_rect.position.x >= 0 and art_rect.end.x <= card.sub_viewport.size_2d_override.x and art_rect.end.y <= card.sub_viewport.size_2d_override.y, "Compact layout must contain the entire artwork rectangle"):
		return false
	if not assert_test_equal(card.card_2d.card_art.stretch_mode, TextureRect.STRETCH_KEEP_ASPECT_CENTERED, "Compact artwork must fit instead of cropping the source image"):
		return false
	if not assert_test_equal(card.sub_viewport.size_2d_override.x, card.sub_viewport.size_2d_override.y, "Square compact meshes must use square logical layouts so fitted artwork is not distorted"):
		return false
	await card.getAnimator().lift_and_scale().wait()
	if not assert_test_true(card.cost_badge.visible and card.stats_badge.visible and card.power_value.text == str(data.power) and card.life_value.text == str(data.toughness) and card.life_value.visible, "Expanded hand cards must show power and toughness"):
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

func test_child_growup_updates_live_artwork_and_popup() -> bool:
	var child: CardData = createCardFromName("Punglynd Child", GameZone.e.COMBAT_PLAYER_1)
	var other: CardData = createCardFromName("Punglynd Child", GameZone.e.LOCATION_2_PLAYER_CAMP)
	var view: Card = game.game_view.get_card_view(child)
	var popup: CardPopupManager = game.player_control.card_popup_manager
	popup.show_card_popup(view)
	var original_art: Texture2D = other.cardArt
	await game.resolve_combat_for_zone(GameZone.e.COMBAT_PLAYER_1)
	var grownup_art: Texture2D = CardLoaderAL.load_card_art("Punglynd Child grownup")
	if not assert_test_equal(view.card_2d.card_art.texture, grownup_art, "The existing 3D card texture must refresh after growth"):
		return false
	if not assert_test_equal(popup.card_in_popup.card_art.texture, grownup_art, "An already open inspection popup must refresh its artwork"):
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
	var view: Card = game.game_view.get_card_view(drengr)
	if not assert_test_equal([view.power_value.text, view.life_value.text], ["3", "3"], "Unaccompanied Drengr must display printed stats"):
		return false
	await game.execute_move_card(ally, GameZone.e.COMBAT_PLAYER_1)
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
	if not assert_test_true(GameHelper.matchesAllCriteria(card, GameHelper.parseCriteria("Toughness.5+MinToughness.4+MaxToughness.6"), game.runtime), "View filtering must support toughness criteria"):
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
		var expected_2d: Color = Color.BLACK if difference == 0 else changed_color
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
	data.durability = data.get_original_stat("durability") - 1
	standalone.update_display()
	return assert_test_equal(standalone.power_label.get_theme_color("font_color"), Color.RED, "Relic durability must also compare against its original value")

func test_card_badges_preserve_standalone_2d_display() -> bool:
	var data: CardData = createCardFromName("Goblin", GameZone.e.HAND_PLAYER)
	var standalone: Card2D = preload("res://Shared/scenes/Card2D.tscn").instantiate()
	game.add_child(standalone)
	standalone.set_card(data)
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
		if child is Label3D and (child.text == "Feedback" or child.text == "+1 Capture"):
			feedback_labels += 1
	if not assert_test_equal(feedback_labels, 5, "Every floating-text event, including capture, must create its visible label"):
		return false
	if not assert_test_true(floating.size() >= feedback_labels, "Every feedback label must have a live animation"):
		return false
	if not assert_test_equal([flushed, finished], [[true], [true]], "Event flush and combat completion must return before floating text finishes"):
		return false
	if not assert_test_false(view.has_blocking_presentation() or view._presenting_events, "Floating text must not retain gameplay presentation ownership"):
		return false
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
	if not assert_test_equal(game.game_data.get_card_zone(attacker), GameZone.e.COMBAT_PLAYER_1, "Attacker must remain in combat during playback"):
		return false
	if not assert_test_equal(game.game_data.get_card_zone(defender), GameZone.e.COMBAT_OPPONENT_1, "Defender must remain in combat during playback"):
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
	if not assert_test_equal(card.get_parent(), game.game_view.combat_zones[1].ally_camp, "Forced move should reach the new camp"):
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
	func create_events(_parameters: Dictionary, source: CardData, _game_context: MatchRuntime) -> Array[GameEventScript]:
		return [
			GameEventScript.new(EffectType.Type.DEAL_DAMAGE, {"Targets": [source], "NumDamage": 1}, source),
			GameEventScript.new(EffectType.Type.HEAL, {"Targets": [source], "Amount": 1}, source),
			GameEventScript.new(EffectType.Type.DEAL_DAMAGE, {"Targets": [source], "NumDamage": 2}, source),
		]

func _start_draw_for_view_test(amount: int, result: Array) -> void:
	result.append(await game.drawCard(amount, true, "TurnStart"))

func _play_card_for_view_test(card: CardData, destination: GameZone.e, completed: Array) -> void:
	await game.tryPlayCard(card, destination)
	completed.append(true)

func _check_grouped_draw(replacement: ReplacementEffect, expected: int) -> bool:
	game.game_data.get_cards_in_zone(GameZone.e.DECK_PLAYER).clear()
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
	game.game_data.get_cards_in_zone(GameZone.e.DECK_PLAYER).clear()
	game.game_data.get_cards_in_zone(GameZone.e.DECK_OPPONENT).clear()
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

func test_replaced_animation_resumes_cancelled_waiters() -> bool:
	var card_data: CardData = createCardFromName("Goblin", GameZone.e.LOCATION_1_PLAYER_CAMP)
	var animator: CardAnimator = game.game_view.get_card_view(card_data).getAnimator()
	var original: CardAnimator.Playback = animator.move_to_position(Vector3(1, 0.1, 0), 1.0)
	var results: Array[bool] = []
	_wait_for_playback(original, results)
	var replacement: CardAnimator.Playback = animator.move_to_position(Vector3(2, 0.1, 0), 1.0)
	replacement.tween.pause()
	await test_runner.get_tree().process_frame
	if not assert_test_equal(results, [false], "Replacing an animation should resume its waiter with cancellation"):
		return false
	if not assert_test_equal(original.status, CardAnimator.Playback.Status.CANCELLED, "Original animation must report cancellation"):
		return false
	if not assert_test_equal(animator.current_animation, replacement, "Old completion must not clear the replacement"):
		return false
	if not assert_test_equal(animator.current_state, CardAnimator.AnimationState.ANIMATING, "Running animation must be reflected in state"):
		return false
	replacement.tween.play()
	if not assert_test_true(await replacement.wait(), "Replacement should finish normally"):
		return false
	return assert_test_true(await replacement.wait(), "Waiting on an already completed animation should return immediately")

func test_card_removal_cancels_animation_waiters() -> bool:
	var card_data: CardData = createCardFromName("Goblin", GameZone.e.LOCATION_1_PLAYER_CAMP)
	var card: Card = game.game_view.get_card_view(card_data)
	var playback: CardAnimator.Playback = card.getAnimator().move_to_position(Vector3.ZERO, 5.0)
	var results: Array[bool] = []
	_wait_for_playback(playback, results)
	card.free()
	return assert_test_equal(results, [false], "Deleting a card must cancel its active animation and release waiters")

func test_grid_reorganizes_remaining_card_after_move() -> bool:
	var first: CardData = createCardFromName("Goblin", GameZone.e.LOCATION_1_PLAYER_CAMP)
	var second: CardData = createCardFromName("Goblin", GameZone.e.LOCATION_1_PLAYER_CAMP)
	var grid: GridContainer3D = game.game_view.combat_zones[0].ally_camp
	await game.execute_move_card(first, GameZone.e.COMBAT_PLAYER_1)
	var second_view: Card = game.game_view.get_card_view(second)
	if not assert_test_equal(second_view.get_parent(), grid, "Remaining card should stay in camp"):
		return false
	return assert_test_equal(second_view.position, Vector3(0, 0.1, 0), "Remaining card should move to the first slot")

func test_grid_layout_calculation_has_no_animation_side_effects() -> bool:
	var card_data: CardData = createCardFromName("Goblin", GameZone.e.LOCATION_1_PLAYER_CAMP)
	var card: Card = game.game_view.get_card_view(card_data)
	var grid: GridContainer3D = card.get_parent()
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
		var grid: GridContainer3D = first.get_parent()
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
	await game.tryMoveCard(card, game.game_view.channel_area)
	await test_runner.get_tree().process_frame
	if not assert_test_equal(game.game_data.get_card_zone(card), GameZone.e.UNKNOWN, "Channeled card should be removed from the game"):
		return false
	return assert_test_false(is_instance_valid(card_view), "Channeled card view should be destroyed")

func test_goblin_boss_extra_deck_casting():
	"""Test playing Goblin Boss from extra deck with proper selection"""
	# Setup: Give player plenty of gold
	setPlayerGold(99)
	
	# Step 1: Play 2 Goblin Pairs to get 4 goblins total (2 pairs + 2 tokens)
	addCardToExtraDeck(CardLoaderAL.getCardByName("Goblin Boss"))
	var goblin_pair_1 = createCardFromName("goblin pair", GameZone.e.HAND_PLAYER)
	
	# Play first Goblin Pair and wait for animation to complete
	await game.tryPlayCard(goblin_pair_1, GameZone.e.LOCATION_1_PLAYER_CAMP)
	if not assertCardCount(2, "play"):  # Should have 2 goblins now
		return false
	
	# Step 2: Show extra deck hand directly (bypass outline visibility check)
	game.game_view.show_extra_hand()
	var castable_cards: Array[CardData] = []
	for card_data: CardData in game.game_data.get_cards_in_zone(GameZone.e.EXTRA_DECK_PLAYER):
		castable_cards.append(card_data)
	await game.game_view.arrange_extra_deck_hand(castable_cards)

	# Step 3: Assert that Goblin Boss appears in extra hand display
	var extra_hand_cards = game.game_view.extra_hand.get_children().filter(func(child): return child is Card)
	var goblin_boss_found = false
	var goblin_boss_card: Card = null
	
	for card in extra_hand_cards:
		if card.cardData.cardName == "Goblin Boss":
			goblin_boss_found = true
			goblin_boss_card = card
			break
	
	if not assert_test_true(goblin_boss_found, "Goblin Boss should be displayed in extra hand when 2+ goblins are in play"):
		return false
	
	# Step 4: Attempt to play Goblin Boss from extra deck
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
	
	await game.tryPlayCard(goblin_boss_card.cardData, GameZone.e.LOCATION_1_PLAYER_CAMP, selections)
	
	# Step 5: Assert final state
	var final_cards = getCardsInPlayData()
	var boss_found = final_cards.filter(func(c: CardData): return c.cardName == "Goblin Boss").size() >= 1
	
	if not assert_test_true(boss_found, "Goblin Boss should be in play"):
		return false
	if not assert_test_equal(final_cards.size(), 1, "Should have exactly 1 card in play: Goblin Boss"):
		return false

func test_empty_combat_button_click_completes_and_draws() -> bool:
	var drawn: CardData = createCardFromName("Goblin", GameZone.e.DECK_PLAYER)
	var camped: CardData = createCardFromName("Goblin", GameZone.e.LOCATION_1_PLAYER_CAMP)
	var zone: CombatZone = game.game_view.combat_zones[0]
	await game._on_left_click(zone.resolve_fight_button)
	var deadline: int = Time.get_ticks_msec() + 10000
	while game.has_pending_player_command(null) and Time.get_ticks_msec() < deadline:
		await game.get_tree().process_frame
	if not assert_test_true(game.game_data.get_combat_location(0).isCombatResolved.value, "One click must finish combat when both frontlines are empty"):
		return false
	if not assert_test_equal(drawn.current_zone, GameZone.e.HAND_PLAYER, "Automatically completed combat must award its normal draw"):
		return false
	if not assert_test_equal(camped.current_zone, GameZone.e.LOCATION_1_PLAYER_CAMP, "Camp units must not be forced into an empty fight"):
		return false
	return assert_test_false(game.combat.has_active_combat(), "Empty combat must not leave the turn blocked")

func test_combat_zone_button_click():
	"""Test starting and resolving combat with the combat zone button."""
	setPlayerGold(99)
	
	var combat_zone: CombatZone = game.game_view.combat_zones[0]
	var combat_index: int = game.game_view.combat_zones.find(combat_zone)
	var combat_data: CombatLocationData = game.game_data.get_combat_location(combat_index)
	var player_card: CardData = createCardFromName("goblin pair", GameZone.e.LOCATION_1_PLAYER_CAMP)
	var opponent_card: CardData = createCardFromName("Goblin", GameZone.e.LOCATION_1_OPPONENT_CAMP, false)
	if not assert_test_not_null(player_card, "Player creature should be created"):
		return false
	if not assert_test_not_null(opponent_card, "Opponent creature should be created"):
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
	if not assert_test_equal(game.game_data.get_card_zone(opponent_card), GameZone.e.COMBAT_OPPONENT_1,
			"First click should move the opponent creature from camp into combat"):
		return false
	if not assert_test_equal(game.game_view.get_card_view(opponent_card).get_parent(), combat_zone.opponent_side,
			"Opponent creature should be displayed in the combat grid"):
		return false
	if not assert_test_equal(game.game_data.get_card_zone(player_card), GameZone.e.LOCATION_1_PLAYER_CAMP,
			"First click should leave the player creature in camp"):
		return false

	var advance: PlayerCommand = game.submit_player_drop(player_card, combat_zone)
	await _wait_for_combat_slot_indicators()
	if not assert_test_equal(game.prompts.combat_slot_indicators.size(), 1, "Advancing after combat starts must offer the first empty frontline slot"):
		return false
	game.player_control.leftClick.emit(game.prompts.combat_slot_indicators[0])
	for attempt: int in range(120):
		if advance.status not in [PlayerCommand.Status.QUEUED, PlayerCommand.Status.EXECUTING]:
			break
		await game.get_tree().process_frame
	if not assert_test_equal(advance.status, PlayerCommand.Status.COMPLETED, "Choosing the slot must complete the advance"):
		return false
	if not assert_test_equal(game.game_data.get_card_zone(player_card), GameZone.e.COMBAT_PLAYER_1,
			"Player should be able to move the creature into combat"):
		return false
	if not assert_test_equal(game.game_view.get_card_view(player_card).get_parent(), combat_zone.ally_side,
			"Player creature should be displayed in the combat grid"):
		return false

	game._on_left_click(combat_zone.resolve_fight_button)
	var deadline: int = Time.get_ticks_msec() + 10000
	while not combat_data.isCombatResolved.value and Time.get_ticks_msec() < deadline:
		await test_runner.get_tree().process_frame
	if not assert_test_true(combat_data.isCombatResolved.value, "Second click should resolve combat"):
		return false
	if not assert_test_false(combat_data.isCombatStarted, "Combat should no longer be started after resolution"):
		return false
	
	return true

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
	var opp = game.createCardData(opp_tpl, GameZone.e.COMBAT_OPPONENT_1, false)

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

	if not assert_test_equal(game.game_data.get_card_zone(gc), GameZone.e.LOCATION_1_PLAYER_CAMP,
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
