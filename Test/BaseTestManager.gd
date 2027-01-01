extends Control
class_name BaseTestManager

const TestCardFixtures = preload("res://Test/TestCardFixtures.gd")

var game: Game
var test_results: Array[Dictionary] = []
var session_test_results: Dictionary = {}  # Track results by test name for the session
var test_runner: TestGameRunner  # Reference to the test runner
var current_test_failed: bool = false  # Track if current test failed
var current_test_error: String = ""    # Store current test error message

# UI References (to be set by subclasses if needed)
var run_all_button: Button
var run_failed_button: Button
var test_grid_container: GridContainer
var failed_tests_2: Button

func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE and is_instance_valid(test_runner):
		test_runner.test_manager_deleting(get_instance_id())

# === CUSTOM ASSERT SYSTEM ===

func assert_test(condition: bool, message: String = "Assertion failed") -> bool:
	"""Custom assert that allows tests to fail gracefully"""
	if not condition:
		current_test_failed = true
		current_test_error = message
		print("❌ ASSERTION FAILED: ", message)
		return false
	return true

func assert_test_equal(actual, expected, message: String = "") -> bool:
	"""Assert that two values are equal"""
	# Use == for comparison to handle type conversions gracefully
	var equals = (actual == expected)
	if not equals:
		var error_msg = message if message != "" else "Expected %s but got %s" % [expected, actual]
		return assert_test(false, error_msg)
	return true

func assert_test_not_null(value, message: String = "") -> bool:
	"""Assert that value is not null"""
	var error_msg = message if message != "" else "Value should not be null"
	return assert_test(value != null, error_msg)

func assert_test_null(value, message: String = "") -> bool:
	"""Assert that value is null"""
	var error_msg = message if message != "" else "Value should be null"
	return assert_test(value == null, error_msg)

func assert_test_true(condition: bool, message: String = "") -> bool:
	"""Assert that condition is true"""
	var error_msg = message if message != "" else "Condition should be true"
	return assert_test(condition, error_msg)

func assert_test_false(condition: bool, message: String = "") -> bool:
	"""Assert that condition is false"""
	var error_msg = message if message != "" else "Condition should be false"
	return assert_test(not condition, error_msg)

# === TEST EXECUTION INFRASTRUCTURE ===

func runTests():
	"""Automatically discovers and runs all test methods - override in subclass"""
	push_error("runTests() must be implemented in subclass")
	return {"passed": 0, "failed": 0, "results": []}

func runFailedTests():
	"""Run only the tests that failed in the current session"""
	print("=== Running Failed Tests ===")
	
	var failed_tests = []
	for test_name in session_test_results.keys():
		if not session_test_results[test_name].passed:
			failed_tests.append(test_name)
	
	if failed_tests.is_empty():
		print("✨ No failed tests to rerun!")
		return {"passed": 0, "failed": 0, "results": []}
	
	test_results.clear()
	var passed = 0
	var failed = 0
	
	for test_method in failed_tests:
		var result = await _run_single_test(test_method, is_headless_mode())
		test_results.append(result)
		session_test_results[test_method] = result
		
		if result.passed:
			passed += 1
			print("✅ NOW PASSED: ", test_method, " (", result.duration_ms, "ms)")
		else:
			failed += 1
			print("❌ STILL FAILED: ", test_method, " - ", result.error)
	
	print("\n=== Failed Tests Rerun Results ===")
	print("Now Passed: ", passed)
	print("Still Failed: ", failed)
	print("Total Rerun: ", passed + failed)
	
	return {"passed": passed, "failed": failed, "results": test_results}

func runTestsUntilFailure():
	"""Run all tests in order and stop at the first failure"""
	print("=== Running Tests Until First Failure ===")
	test_results.clear()
	
	var test_methods = _discover_test_methods()
	var passed = 0
	var failed = 0
	
	for test_method in test_methods:
		var result = await _run_single_test(test_method, is_headless_mode())
		test_results.append(result)
		session_test_results[test_method] = result
		
		if result.passed:
			passed += 1
			print("✅ PASSED: ", test_method, " (", result.duration_ms, "ms)")
		else:
			failed += 1
			print("❌ FAILED: ", test_method, " - ", result.error)
			print("⚠️ Stopping on first failure")
			break
	
	print("\n=== Test Results (Stopped on Failure) ===")
	print("Passed: ", passed)
	print("Failed: ", failed)
	print("Total Run: ", passed + failed)
	print("Total Tests: ", test_methods.size())
	
	return {"passed": passed, "failed": failed, "results": test_results}

func _discover_test_methods() -> Array[String]:
	"""Automatically find all methods that start with 'test'"""
	var test_methods: Array[String] = []
	var method_list = get_method_list()
	
	for method_info in method_list:
		var method_name = method_info["name"]
		if method_name.begins_with("test_"):
			test_methods.append(method_name)
	
	return test_methods

func requires_game(_test_method: String) -> bool:
	return true

func _run_single_test(test_method: String, headless: bool = false) -> Dictionary:
	"""Run a single test and capture its result
	
	Args:
		test_method: Name of the test method to run
		headless: If true, runs without animations/view updates (faster). If false, shows animations.
	"""
	var result = {
		"test": test_method,
		"passed": false,
		"error": "",
		"start_time": Time.get_ticks_msec(),
		"end_time": 0,
		"duration_ms": 0
	}

	print("Starting: ", test_method)
	
	# Reset test failure tracking
	current_test_failed = false
	current_test_error = ""
	
	# Install the isolated catalog before the game scene resolves any deck cards.
	if test_runner:
		await test_runner.cleanup_game()
		game = null
		if not test_runner.begin_test_card_scope(self):
			result.error = "Unable to install isolated test card catalog"
			result["end_time"] = Time.get_ticks_msec()
			result["duration_ms"] = result.end_time - result.start_time
			return result
		if requires_game(test_method):
			game = await test_runner.ensure_game_loaded()
			game.game_view.headless = headless
			await test_runner.get_tree().process_frame
	else:
		result.error = "Test runner is required for card catalog isolation"
		return result

	# Execute the test method
	if has_method(test_method):
		var test_result = await call(test_method)
		
		# Check if test explicitly returned false or if an assertion failed
		if current_test_failed:
			result.passed = false
			result.error = current_test_error
		elif test_result == false:
			result.passed = false
			result.error = "Test returned false"
		else:
			result.passed = true
	else:
		result.error = "Test method not found"
	
	# Keep the fixture pools installed until the game has shut down.
	await test_runner.cleanup_game()
	game = null
	test_runner.end_test_card_scope(self)
	result["end_time"] = Time.get_ticks_msec()
	result["duration_ms"] = result.end_time - result.start_time
	
	return result

func is_headless_mode() -> bool:
	"""Override in subclass to specify headless mode preference"""
	return false

# === TEST HELPER METHODS ===

func get_test_card_template(card_name: String) -> CardData:
	"""Return a fresh test-owned template, or null for an unknown fixture name."""
	return TestCardFixtures.get_template(card_name)

func test_card_fixture_catalog_returns_independent_templates() -> bool:
	for fixture_name: String in TestCardFixtures.DEFINITIONS:
		if not assert_test_not_null(get_test_card_template(fixture_name),
				"Catalog fixture must parse: " + fixture_name):
			return false
	var first: CardData = get_test_card_template("Punglynd Elder")
	var second: CardData = get_test_card_template("punglynd elder")
	if not assert_test_not_null(first, "Catalog must provide Elder"):
		return false
	if not assert_test_not_null(second, "Catalog lookup must be case insensitive"):
		return false
	if not assert_test_equal([first.triggered_abilities.size(), second.triggered_abilities.size()],
			[1, 1], "Each Elder template must have its entry trigger"):
		return false
	if not assert_test_true(first != second and first.triggered_abilities[0] != second.triggered_abilities[0],
			"Catalog calls must create independent cards and abilities"):
		return false
	first.cardName = "Changed fixture"
	first.triggered_abilities.clear()
	if not assert_test_equal([second.cardName, second.triggered_abilities.size()], ["Punglynd Elder", 1],
			"Mutating one template must not alter another"):
		return false
	if not assert_test_not_null(get_test_card_template("Bone"), "Bone must have a test-owned token template"):
		return false
	return assert_test_null(get_test_card_template("Unknown test-only fixture"),
			"Unknown fixture names must return null")

func test_card_fixture_loader_pools_are_isolated() -> bool:
	for pool: Array in [CardLoaderAL.cardData, CardLoaderAL.extraDeckCardData,
			CardLoaderAL.tokensData, CardLoaderAL.opponentCards]:
		for card: CardData in pool:
			if not assert_test_true(card.cardName.to_lower() in TestCardFixtures.DEFINITIONS,
					"Loader pools must contain only test-owned templates: " + card.cardName):
				return false
	for name: String in TestCardFixtures.TOKEN_NAMES:
		var token: CardData = CardLoaderAL.getCardByName(name)
		if not assert_test_not_null(token, "Token lookup must use a test fixture: " + name):
			return false
	if not assert_test_true(CardLoaderAL.get_archetype_pool(CardLoader.Archetype.PUNGLYND).size() >= 3,
			"Draft must have a synthetic Punglynd pool"):
		return false
	if not assert_test_equal(CardLoaderAL.get_card_pool("Punglynd_Corrupted").size(), 1,
			"Corrupted rewards must come from the test-owned named pool"):
		return false
	if not assert_test_null(CardLoaderAL.getCardByName("Unknown test-only fixture"),
			"Loader lookup must not fall back to production cards"):
		return false
	var other_pools: Dictionary = TestCardFixtures.make_loader_pools()
	if not assert_test_false(other_pools.is_empty(), "A second fixture catalog must build"):
		return false
	var other_tokens: Array = other_pools["tokens_data"]
	if not assert_test_true(not other_tokens.is_empty() and not CardLoaderAL.tokensData.is_empty(),
			"Both catalogs must contain tokens"):
		return false
	var current_token: CardData = CardLoaderAL.tokensData[0]
	other_tokens[0].cardName = "Changed second catalog"
	if not assert_test_false(current_token.cardName == "Changed second catalog",
			"Separate test catalogs must not share mutable templates"):
		return false
	return true

func test_card_fixture_loader_category_invariants() -> bool:
	var categories: Dictionary = {
		"regular": CardLoaderAL.cardData,
		"legendary": CardLoaderAL.extraDeckCardData,
		"token": CardLoaderAL.tokensData,
		"opponent": CardLoaderAL.opponentCards,
	}
	var seen: Dictionary = {}
	for category: String in categories:
		for card: CardData in categories[category]:
			var name: String = card.cardName.to_lower()
			if not assert_test_false(seen.has(name), "Fixture must occur in only one loader category: " + name):
				return false
			seen[name] = category
			if category == "opponent":
				if not assert_test_true(name in TestCardFixtures.OPPONENT_NAMES and not card.playerOwned,
						"Opponent fixtures must be opponent-owned: " + name):
					return false
				if not assert_test_true(card in CardLoaderAL.get_archetype_pool(CardLoader.Archetype.NECROMANCER),
						"Opponent fixture must be in its archetype pool: " + name):
					return false
			elif category == "token":
				if not assert_test_true(name in TestCardFixtures.TOKEN_NAMES,
						"Token category must contain only token fixtures: " + name):
					return false
			else:
				if not assert_test_true(name not in TestCardFixtures.OPPONENT_NAMES
						and name not in TestCardFixtures.TOKEN_NAMES
						and card.hasType(CardData.CardType.LEGENDARY) == (category == "legendary"),
						"Player fixtures must be separated by legendary type: " + name):
					return false
	for name: String in TestCardFixtures.OPPONENT_NAMES:
		if not assert_test_equal(seen.get(name), "opponent", "Opponent fixture must be registered: " + name):
			return false
		var lookup: CardData = CardLoaderAL.getCardByName(name)
		if not assert_test_not_null(lookup, "Opponent fixture must remain discoverable: " + name):
			return false
		if not assert_test_false(lookup.playerOwned, "Opponent lookup must preserve ownership: " + name):
			return false
	for name: String in TestCardFixtures.TOKEN_NAMES:
		if not assert_test_equal(seen.get(name), "token", "Token fixture must be registered: " + name):
			return false
	return true

func test_card_fixture_catalog_script_templates() -> bool:
	var ritualist: CardData = get_test_card_template("Grave powered Ritualist")
	var graveyard: CardData = get_test_card_template("Graveyard")
	var hand: CardData = get_test_card_template("Necromancer's Hand")
	var wrath: CardData = get_test_card_template("Wrath of Above")
	var skeleton: CardData = get_test_card_template("Crumbling Skeleton")
	var doom: CardData = get_test_card_template("Inevitable Doom")
	var death: CardData = get_test_card_template("Death from the Grave")
	var for_those: CardData = get_test_card_template("For those who come after")
	for template: CardData in [ritualist, graveyard, hand, wrath, skeleton, doom, death, for_those]:
		if not assert_test_not_null(template, "Requested script fixture must parse"):
			return false
	if not assert_test_equal([ritualist.x_cost_count, ritualist.min_x, ritualist.max_x,
			ritualist.power_x_coefficient, ritualist.toughness_x_coefficient,
			ritualist.additionalCosts.size()], [1, 1, 3, 2, 2, 1],
			"Ritualist fixture must retain the X-cost scenario"):
		return false
	if not assert_test_equal([graveyard.location_background, graveyard.triggered_abilities.size(),
			graveyard.zone_query_modifiers.size(), graveyard.display_values.size()],
			[true, 2, 1, 1], "Graveyard fixture must retain tracked-exile metadata"):
		return false
	if not assert_test_equal([hand.location_choice, hand.general_timing, hand.hasType(CardData.CardType.SPELL),
			hand.spell_effects.size()], ["Strongest", "AfterLieutenants", true, 1],
			"Hand fixture must retain its General response"):
		return false
	if not assert_test_equal([wrath.castingConditions.size(), wrath.hasType(CardData.CardType.SPELL),
			wrath.spell_effects.size(), wrath.spell_effects[0].get("effect_type")],
			[2, true, 1, EffectType.Type.CREATE_DELAYED_EFFECT],
			"Wrath fixture must retain its conditions, effect, and capture-removal opt-in"):
		return false
	if not assert_test_equal([for_those.spell_effects.size(),
			for_those.spell_effects[0].get("effect_type"),
			for_those.spell_effects[1].get("effect_type")],
			[2, EffectType.Type.CREATE_DELAYED_EFFECT, EffectType.Type.CREATE_DELAYED_EFFECT],
			"The test-owned spell fixture must expose both delayed effects"):
		return false
	if not assert_test_equal([skeleton.triggered_abilities.size(), doom.countdown,
			doom.triggered_abilities.size(), doom.activated_abilities.size(), death.spell_effects.size()],
			[1, 1, 1, 1, 2], "Skeleton, Doom, and Death fixtures must retain their effects"):
		return false
	return true

func createCardFromName(card_name: String, target_zone: GameZone.e, player_controlled: bool = true) -> CardData:
	"""Create a card from the test-owned fixture catalog."""
	var card_data: CardData = get_test_card_template(card_name)
	if not assert_test_not_null(card_data, "Failed to create card:" + card_name):
		return null
	
	# Use createCardData to properly duplicate and register abilities
	if target_zone == GameZone.e.UNKNOWN:
		return null  # Invalid target zone
	if target_zone == GameZone.e.EXTRA_DECK_PLAYER:
		var slot: ExtraDeckSlot = game.runtime.create_extra_deck_slot(card_data, player_controlled)
		game.game_view.arrange_extra_deck_hand(game.game_data.get_extra_deck_slots())
		return slot.template
	var duplicated_card_data: CardData = create_combat_fixture(card_data, target_zone, player_controlled) \
		if GameZone.is_combat_zone(target_zone) else game.createCardData(card_data, target_zone, player_controlled)
	if not duplicated_card_data:
		return null
	var location_index: int = GameZone.location_index_of(duplicated_card_data.current_zone)
	if location_index >= 0:
		_project_combat_fixture_formation(location_index)
	
	return duplicated_card_data

func create_combat_fixture(template: CardData, zone: GameZone.e, player_side: bool = true) -> CardData:
	var index: int = GameZone.location_index_of(zone)
	var physical: GameZone.e = GameZone.battlefield_zone_for(index, player_side)
	var card: CardData = game.createCardData(template, physical, player_side)
	if not card:
		return null
	var columns: Dictionary = game.runtime.combat.get_combatants(index, player_side)
	var column: int = 0
	for fighter: CardData in columns:
		column = maxi(column, columns[fighter] + fighter.get_combat_size())
	if not assert_test_true(game.game_data.set_combatant_column(card, column),
			"Combat fixture must have an available position"):
		return null
	_project_combat_fixture_formation(index)
	return card

func _project_combat_fixture_formation(index: int) -> void:
	if not game.game_data.get_combat_location(index).isCombatStarted:
		var draft: GameView.FormationDraft = game.game_view.get_formation_draft(index)
		for fighter: CardData in game.runtime.combat.get_combatants(index, true):
			draft.player_columns[fighter] = game.game_data.get_combat_column(fighter)
	game.game_view.project_formation(index)

func createTestCard(card_name: String, cost: int = 0, power: int = 0, types: Array[CardData.CardType] = [CardData.CardType.CREATURE]) -> CardData:
	"""Create a test card with specified properties without loading from file"""
	var card_data = CardData.new()
	card_data.cardName = card_name
	card_data.goldCost = cost
	card_data._power = power
	card_data._toughness = power
	card_data._types = types.duplicate()
	return game.createCardData(card_data, GameZone.e.HAND_PLAYER, true)

func create_replace_test_card() -> CardData:
	var template: CardData = CardLoaderAL.parse_card_data(
		"Name:Test Replace Creature\nManaCost:2\nTypes:Creature\nPower:2\nToughness:2\n" +
		"AC:$ Replace | ValidCard$ Card.YouCtrl+Cost.1+Creature | ValidCardAlt$ Card.YouCtrl+Cost.1+Grown-up | AddReduction 1")
	return game.createCardData(template, GameZone.e.HAND_PLAYER, true)

func create_replace_test_target() -> CardData:
	var template: CardData = CardData.new()
	template.cardName = "Test Replace Target"
	template.goldCost = 1
	template.addType(CardData.CardType.CREATURE)
	template.addSubtype("Grown-up")
	return game.createCardData(template, GameZone.e.LOCATION_1_PLAYER_CAMP, true)

func addCardToHand(card: Card):
	"""Helper to add card to player hand"""
	game.game_data.add_card_to_zone(card.cardData, GameZone.e.HAND_PLAYER)
	GameUtility.reparentWithoutMoving(card, game.game_view.player_hand)

func addCardToBattlefield(card: Card):
	"""Helper to add a card to the player's first location camp"""
	game.game_data.add_card_to_zone(card.cardData, GameZone.e.LOCATION_1_PLAYER_CAMP)
	game.game_view.combat_zones[0].place_in_camp(card)
	
func addCardToExtraDeck(card: CardData):
	game.runtime.create_extra_deck_slot(card)

func addCardToDeck(card_data: CardData, player_deck: bool = true):
	"""Helper to add card to deck"""
	var deck = game.game_view.deck if player_deck else game.game_view.deck_opponent
	# Set proper ownership and control flags for the card data
	card_data.playerOwned = player_deck
	card_data.playerControlled = player_deck
	var deck_zone = GameZone.e.DECK_PLAYER if player_deck else GameZone.e.DECK_OPPONENT
	game.game_data.add_card_to_zone(card_data, deck_zone)
	deck.update_size()

func clear_test_zone(zone: GameZone.e) -> bool:
	"""Empty fixture membership through GameData so removal bookkeeping stays intact."""
	for card: CardData in game.game_data.get_cards_in_zone(zone):
		if not assert_test_true(game.game_data.remove_card_from_zone(card),
				"Fixture cleanup must remove %s from %s" % [card.cardName, GameZone.get_as_string(zone)]):
			return false
	return assert_test_true(game.game_data.get_cards_in_zone(zone).is_empty(),
		"Fixture cleanup must leave %s empty" % GameZone.get_as_string(zone))

func add_card_to_zone(card_data: CardData, zone: GameZone.e):
	"""Add a card directly to a zone for test setup
	
	Use this to set up test state. Does not emit game events or trigger abilities.
	For gameplay movement with events/triggers, use game.execute_move_card().
	
	Args:
		card_data: The CardData to move
		zone: Target zone enum
	"""
	if not card_data:
		push_error("add_card_to_zone: card_data is null")
		return
	
	# Directly update GameData for test setup
	game.game_data.add_card_to_zone(card_data, zone)
	
	if game.game_view.headless:
		return  # Skip view updates in headless mode

func play_card_from_data(card_data: CardData, from_zone: GameZone.e = GameZone.e.HAND_PLAYER, pay_cost: bool = true) -> bool:
	"""Play a card using CardData - test utility for programmatic card play
	
	Use this in tests to play cards without user interaction.
	Works in both headless and normal mode.
	
	Args:
		card_data: The CardData to play
		from_zone: The zone the card is being played from (default: HAND_PLAYER)
		pay_cost: Whether to actually pay the card's cost (default: true)
	
	Returns:
		bool: True if play was successful
	"""
	if not card_data:
		push_error("play_card_from_data: card_data is null")
		return false
	
	print("🎮 [TEST] Playing card: ", card_data.cardName)
	
	# Use game.tryPlayCard which handles all payment and play logic
	await game.tryPlayCard(card_data, GameZone.e.LOCATION_1_PLAYER_CAMP, null, pay_cost)
	
	print("✅ [TEST] Card play complete")
	return true
	
func setPlayerGold(amount: int):
	"""Helper to set player gold"""
	game.game_data.player_gold.setValue(amount)

func simulateCardSelection(target_card: Card) -> bool:
	"""Simulate player selecting a specific card during selection process"""
	if not game.selection_manager.is_selecting():
		print("❌ Not currently in selection mode")
		return false
	
	# Simulate clicking the target card
	game.selection_manager.handle_card_click(target_card)
	
	# Wait a frame for the selection to process
	await test_runner.get_tree().process_frame
	
	# Check if selection is complete and validate
	var current_selection = game.selection_manager.current_selection
	if current_selection and current_selection.is_complete:
		print("✅ Selection complete")
		return true
	else:
		print("⚠️ Selection not yet complete or invalid")
		return false

func waitForSelectionStart(max_frames: int = 10) -> bool:
	"""Wait for selection to start (useful for async operations)"""
	for i in range(max_frames):
		if game.selection_manager.is_selecting():
			return true
		await test_runner.get_tree().process_frame
	
	print("❌ Selection didn't start within ", max_frames, " frames")
	return false

func waitForCastGuardCleared(max_frames: int = 10) -> bool:
	"""Wait until the managed cast session has finished its cleanup."""
	for i in range(max_frames):
		if game.current_casting_card == null:
			return true
		await test_runner.get_tree().process_frame
	
	print("❌ Cast guard wasn't cleared within ", max_frames, " frames")
	return false

func getCardsInPlay() -> Array[Card]:
	"""Return card views in the player's first location camp"""
	var cards: Array[Card] = []
	for card_data: CardData in getCardsInPlayData():
		var card: Card = game.game_view.get_card_view(card_data)
		if card:
			cards.append(card)
	return cards

func getCardsInPlayData() -> Array[CardData]:
	"""Helper to get all card data in play"""
	return game.game_data.get_cards_in_zone(GameZone.e.LOCATION_1_PLAYER_CAMP)

func assertCardCount(expected: int, zone: String = "play") -> bool:
	"""Assert the number of cards in a specific zone"""
	var actual: int
	match zone:
		"play":
			actual = getCardsInPlayData().size()
		"hand":
			actual = game.game_data.get_cards_in_zone(GameZone.e.HAND_PLAYER).size()
		"graveyard":
			actual = game.game_data.get_cards_in_zone(GameZone.e.GRAVEYARD_PLAYER).size()
		_:
			push_error("Unknown zone: " + zone)
			return false
	
	return assert_test_equal(actual, expected, "Expected %d cards in %s, but found %d" % [expected, zone, actual])

func assertCardExists(card_name: String, zone: String = "play") -> bool:
	"""Assert that a specific card exists in a zone"""
	var found = false
	match zone:
		"play":
			for card_data in getCardsInPlayData():
				if card_data.cardName.to_lower() == card_name.to_lower():
					found = true
					break
		"hand":
			for card_data in game.game_data.get_cards_in_zone(GameZone.e.HAND_PLAYER):
				if card_data.cardName.to_lower() == card_name.to_lower():
					found = true
					break
		"graveyard":
			for card_data in game.game_data.get_cards_in_zone(GameZone.e.GRAVEYARD_PLAYER):
				if card_data.cardName.to_lower() == card_name.to_lower():
					found = true
					break
		_:
			push_error("Unknown zone: " + zone)
			return false
	
	return assert_test_true(found, "Card '%s' not found in %s" % [card_name, zone])

func clickCombatButton(combat_zone: CombatZone):
	"""Helper method to click a combat zone's button. Performs the 'start combat' click first if
	needed (moving opponent Camp creatures into the fight), then the 'resolve' click, waiting for
	each phase to complete."""
	var zone_index: int = game.game_view.combat_zones.find(combat_zone)
	var cld: CombatLocationData = game.game_data.get_combat_location(zone_index)
	
	if not cld.isCombatStarted:
		game._on_left_click(combat_zone.resolve_fight_button)
		var start_counter = 10
		while start_counter > 0 && cld.isCombatStarted == false:
			await test_runner.get_tree().process_frame
			start_counter -= 1
	
	game._on_left_click(combat_zone.resolve_fight_button)
	var counter = 10
	while counter > 0 and not cld.isCombatResolved.value:
		await test_runner.get_tree().process_frame
		counter -= 1
