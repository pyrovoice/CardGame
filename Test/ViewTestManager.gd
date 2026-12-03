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

class _FirstDrawReplacement extends ReplacementEffect:
	var count: int = 0

	func applies_to_specific(_context: Dictionary, _game_context: Game) -> bool:
		return count == 0

	func apply_modification(context: Dictionary, _game_context: Game) -> Dictionary:
		count += 1
		context["event_was_replaced"] = true
		return context

class _FirstDrawOwnerChange extends _FirstDrawReplacement:
	const GameEventScript = preload("res://Shared/scripts/Abilities/Events/GameEvent.gd")

	func apply_modification(context: Dictionary, _game_context: Game) -> Dictionary:
		count += 1
		context["eventOwner"] = GameEventScript.Owner.OPPONENT
		return context

class _MixedPresentationEffect extends Effect:
	func create_events(_parameters: Dictionary, source: CardData, _game_context: Game) -> Array[GameEventScript]:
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
		ReplacementEffectRegistry.register_replacement_effect(replacement)
	var results: Array = []
	_start_draw_for_view_test(2 if replacement else 3, results)
	var active_draws: int = 0
	for card_data: CardData in cards:
		var card: Card = card_data.get_card_object()
		if is_instance_valid(card) and card.getAnimator()._current_animation_name == "draw_card":
			active_draws += 1
	var deadline: int = Time.get_ticks_msec() + 5000
	while results.is_empty() and Time.get_ticks_msec() < deadline:
		await test_runner.get_tree().process_frame
	if replacement:
		ReplacementEffectRegistry.unregister_replacement_effect(replacement)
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
	ReplacementEffectRegistry.register_replacement_effect(replacement)
	var results: Array = []
	_start_draw_for_view_test(2, results)
	var player_view: Card = player_card.get_card_object()
	var opponent_view: Card = opponent_card.get_card_object()
	var both_animating: bool = is_instance_valid(player_view) and is_instance_valid(opponent_view) \
		and player_view.getAnimator()._current_animation_name == "draw_card" \
		and opponent_view.getAnimator()._current_animation_name == "draw_card"
	var deadline: int = Time.get_ticks_msec() + 5000
	while results.is_empty() and Time.get_ticks_msec() < deadline:
		await test_runner.get_tree().process_frame
	ReplacementEffectRegistry.unregister_replacement_effect(replacement)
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
	return assert_test_true(timestamps[2] - timestamps[1] >= 1000, "Healing presentation should follow the damage group")

func test_animation_completion():
	"""Test that card animations complete properly and take measurable time"""
	var card = createCardFromName("goblin pair", GameZone.e.HAND_PLAYER)
	setPlayerGold(3)
	
	var start_time = Time.get_ticks_msec()
	await game.tryPlayCard(card, GameZone.e.LOCATION_1_PLAYER_CAMP)
	var end_time = Time.get_ticks_msec()
	
	# Should take some time for animation: ~1s base duration, divided by animation speed
	var min_expected_ms = 500.0 / CardAnimator.ANIMATION_SPEED
	if not assert_test(end_time - start_time > min_expected_ms, "Animation should take some time " + str(end_time-start_time) + "ms"):
		return false
	
	assertCardExists("Goblin pair", "play")
	return true

func test_lower_priority_animation_does_not_create_tween() -> bool:
	var card: CardData = createCardFromName("Goblin", GameZone.e.HAND_PLAYER)
	var animator: CardAnimator = card.get_card_object().getAnimator()
	var active: Tween = animator.get_tween(true, 2, "test_active")
	active.tween_interval(1.0)
	var count_before: int = test_runner.get_tree().get_processed_tweens().size()
	var rejected: Tween = animator.get_tween(true, 1, "test_rejected")
	var count_after: int = test_runner.get_tree().get_processed_tweens().size()
	if not assert_test_null(rejected, "Lower-priority animation should be rejected"):
		return false
	if not assert_test_equal(count_after, count_before, "Rejected animation must not create an empty tween"):
		return false
	if not assert_test_equal(animator.current_tween, active, "Active animation should remain unchanged"):
		return false
	await active.finished
	return assert_test_null(animator.current_tween, "Active animation should clear when finished")

func test_grid_reorganizes_remaining_card_after_move() -> bool:
	var first: CardData = createCardFromName("Goblin", GameZone.e.LOCATION_1_PLAYER_CAMP)
	var second: CardData = createCardFromName("Goblin", GameZone.e.LOCATION_1_PLAYER_CAMP)
	var grid: GridContainer3D = game.game_view.combat_zones[0].ally_camp
	await game.execute_move_card(first, GameZone.e.COMBAT_PLAYER_1)
	var second_view: Card = second.get_card_object()
	if not assert_test_equal(second_view.get_parent(), grid, "Remaining card should stay in camp"):
		return false
	return assert_test_equal(second_view.position, Vector3(0, 0.1, 0), "Remaining card should move to the first slot")

func test_channeling_cleans_up_card_view() -> bool:
	var card: CardData = createTestCard("Test Channel Card", 0, 2)
	var card_view: Card = card.get_card_object()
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
	var selections = SelectionManager.CardPlaySelections.new()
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

func test_combat_zone_button_click():
	"""Test starting and resolving combat with the combat zone button."""
	setPlayerGold(99)
	
	var combat_zone: CombatZone = game.game_view.combat_zones[0]
	var combat_data: CombatLocationData = game.game_data.get_combat_zone_data(combat_zone)
	var player_card: CardData = createCardFromName("goblin pair", GameZone.e.LOCATION_1_PLAYER_CAMP)
	var opponent_card: CardData = createCardFromName("Goblin", GameZone.e.LOCATION_1_OPPONENT_CAMP, false)
	if not assert_test_not_null(player_card, "Player creature should be created"):
		return false
	if not assert_test_not_null(opponent_card, "Opponent creature should be created"):
		return false
	
	if not assert_test_false(combat_data.isCombatStarted, "Combat should initially be unstarted"):
		return false
	if not assert_test_false(game.game_data.is_combat_resolved(combat_zone), "Combat should initially be unresolved"):
		return false

	await game._on_left_click(combat_zone.resolve_fight_button)
	if not assert_test_true(combat_data.isCombatStarted, "First click should start combat"):
		return false
	if not assert_test_false(game.game_data.is_combat_resolved(combat_zone), "First click should not resolve combat"):
		return false
	if not assert_test_equal(game.game_data.get_card_zone(opponent_card), GameZone.e.COMBAT_OPPONENT_1,
			"First click should move the opponent creature from camp into combat"):
		return false
	if not assert_test_equal(opponent_card.get_card_object().get_parent(), combat_zone.opponent_side,
			"Opponent creature should be displayed in the combat grid"):
		return false
	if not assert_test_equal(game.game_data.get_card_zone(player_card), GameZone.e.LOCATION_1_PLAYER_CAMP,
			"First click should leave the player creature in camp"):
		return false

	await game.tryMoveCard(player_card, combat_zone)
	if not assert_test_equal(game.game_data.get_card_zone(player_card), GameZone.e.COMBAT_PLAYER_1,
			"Player should be able to move the creature into combat"):
		return false
	if not assert_test_equal(player_card.get_card_object().get_parent(), combat_zone.ally_side,
			"Player creature should be displayed in the combat grid"):
		return false

	game._on_left_click(combat_zone.resolve_fight_button)
	var deadline: int = Time.get_ticks_msec() + 10000
	while not game.game_data.is_combat_resolved(combat_zone) and Time.get_ticks_msec() < deadline:
		await test_runner.get_tree().process_frame
	if not assert_test_true(game.game_data.is_combat_resolved(combat_zone), "Second click should resolve combat"):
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
	graveyard_creature.addType(CardData.CardType.CREATURE)
	graveyard_creature.playerControlled = true
	graveyard_creature.playerOwned = true
	# Use createCardData to properly create both data and view
	graveyard_creature = game.createCardData(graveyard_creature, GameZone.e.GRAVEYARD_PLAYER, true)
	
	if not assert_test_equal(game.game_data.get_cards_in_zone(GameZone.e.GRAVEYARD_PLAYER).size(), 1, "Graveyard should have 1 creature"):
		return false
	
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

	var target_card_obj = target_creature.get_card_object()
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
	var gc = game.createCardData(gc_tpl, GameZone.e.GRAVEYARD_PLAYER, true)

	var opp_tpl = CardData.new()
	opp_tpl.cardName = "TestOpponentCreature"
	opp_tpl.addType(CardData.CardType.CREATURE)
	opp_tpl._power = 5  # Survives 3 damage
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
					var gc_card = gc.get_card_object()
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
				var opp_card = opp.get_card_object()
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
