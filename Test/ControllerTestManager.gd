extends BaseTestManager
class_name ControllerTestManager

# No @onready - UI references will be set by TestGameRunner

func requires_game(test_method: String) -> bool:
	if test_method.begins_with("test_survivor_"):
		return false
	if test_method.begins_with("test_refresh_"):
		return false
	if test_method.begins_with("test_trample_"):
		return false
	if test_method.begins_with("test_capture_review_"):
		return false
	return test_method not in [
		"test_card_text_small_parsing_and_copy",
		"test_crumbling_skeleton_real_card_parsing",
		"test_for_those_who_come_after_real_card_loads_and_parses",
		"test_crumbling_skeleton_only_own_actual_damage",
		"test_crumbling_skeleton_repeated_damage",
		"test_trigger_exhausts_on_use_dsl",
		"test_crumbling_skeleton_replaced_and_prevented_damage",
		"test_crumbling_skeleton_lethal_controller_graveyards",
		"test_for_those_who_come_after_death_triggers_stack_and_expire_without_scene",
		"test_for_those_who_come_after_end_turn_grows_only_eligible_children_without_scene",
		"test_for_those_who_come_after_delayed_effects_survive_capture_without_scene",
		"test_graveyard_real_card_parsing_and_encounter_registration",
		"test_location_background_metadata_parses_and_duplicates",
		"test_grave_powered_ritualist_real_card_and_deck_membership",
		"test_ritualist_dynamic_stats_follow_graveyard_and_zone_changes",
		"test_ritualist_stat_loss_requests_state_based_actions",
		"test_ritualist_counts_tracked_exiles_for_local_and_general",
		"test_graveyard_general_casts_once_to_an_opponent_camp",
		"test_graveyard_blocks_duplicates_and_direct_casts",
		"test_graveyard_free_cast_bypasses_general_play_limit",
		"test_graveyard_can_be_replayed_after_removal_on_a_later_turn",
		"test_graveyard_rejects_malformed_in_play_count_condition",
		"test_graveyard_tracked_exile_card_text_contract",
		"test_graveyard_triggers_creation_and_opposing_discard_transfer",
		"test_graveyard_battlefield_departures_are_same_location_and_single",
		"test_graveyard_trigger_resolution_revalidates_source_and_target",
		"test_graveyard_source_departure_releases_tracking_without_moving_exiles",
		"test_graveyard_tracked_exiles_are_location_scoped",
		"test_graveyard_recycle_uses_exile_and_untracks_existing_exiles",
		"test_graveyard_replaced_move_does_not_trigger",
		"test_real_artifact_cards_tick_durability",
		"test_match_runtime_casting_spells_triggers_and_death_without_scene",
		"test_match_runtime_combat_and_location_replacements_without_scene",
		"test_match_runtime_payment_and_replacement_isolation_without_scene",
		"test_match_runtime_turn_and_ai_without_scene",
		"test_match_runtime_cost_selection_and_shutdown_without_scene",
		"test_effect_cast_before_prompt_failure_vs_decline_and_shutdown_without_scene",
		"test_shared_effect_cast_free_targets_and_parent_without_scene",
		"test_shared_cast_random_slots_and_admin_without_scene",
		"test_shared_cast_rejects_unapproved_parents_without_scene",
		"test_generic_x_cost_calculation_player_selection_and_cancellation_without_scene",
		"test_generic_x_opponent_uses_maximum_shared_general_budget_without_scene",
		"test_generic_x_free_cast_resets_stale_x_to_zero_without_scene",
		"test_generic_x_lieutenant_casts_zero_x_with_no_budget_without_scene",
		"test_generic_x_preselected_invalid_values_reject_without_payment_without_scene",
		"test_fight_results_control_combat_draw_and_reset_without_scene",
		"test_fight_results_equal_nonzero_damage_without_scene",
		"test_fight_results_prevention_controller_and_cancellation_without_scene",
		"test_fight_win_reduction_and_x_stats_without_scene",
		"test_coefficient_x_stats_parse_copy_and_display",
		"test_recycle_x_cost_preflight_replacement_and_selection",
		"test_recycle_x_cost_general_tracked_exile_scope",
		"test_recycle_x_cost_zero_free_and_ai_failure",
		"test_recycle_x_cost_lieutenant_uses_legal_maximum",
		"test_recycle_x_cost_stacks_with_x_and_reductions",
		"test_ritualist_real_x_casts_and_ai_limits",
		"test_ritualist_minimum_rejection_and_free_casts",
		"test_ritualist_minimum_general_and_failed_cast_retry",
		"test_ritualist_recycle_payment_trigger_batch",
		"test_ritualist_recycle_local_tracked_scope",
		"test_late_hero_fixture_fight_wins_and_x_without_scene",
		"test_lieutenant_ai_selects_discounted_fixed_cost_without_scene",
		"test_lieutenant_ai_zero_budget_fight_discount_without_scene",
		"test_fight_win_reduction_general_x_without_scene",
		"test_match_runtime_activated_abilities_and_lifetime_without_scene",
		"test_explicit_targets_revalidate_at_resolution",
		"test_target_revalidation_graveyard_sacrifice",
		"test_target_revalidation_control_change_and_return",
		"test_target_revalidation_partial_target_array",
		"test_match_runtime_shutdown_during_movement_does_not_reregister",
		"test_location_budgets_accumulate_reset_by_capture_and_new_match",
		"test_general_budget_allocation_uses_shared_shortfall_rules",
		"test_location_count_casting_condition_uses_card_filters",
		"test_location_cast_conditions_match_destination_and_payment",
		"test_created_lieutenant_card_uses_assigned_budget_and_location",
		"test_general_payment_precedes_effect_resolution",
		"test_wrath_of_above_rejects_nonqualifying_locations_and_shortage",
		"test_general_responses_are_limited_retained_and_precede_lieutenants",
		"test_wrath_of_above_destroys_both_sides_at_leftmost_location_at_end_of_turn",
		"test_wrath_of_above_capture_before_end_cancels",
		"test_wrath_of_above_queued_end_of_turn_capture_cancels",
		"test_wrath_of_above_survives_combat_while_hand_expires",
		"test_wrath_of_above_neighbor_capture_does_not_cancel",
		"test_pre_strike_capture_preserved_fighter_cannot_strike",
		"test_combat_capture_deferral_active_location_queued_first",
		"test_combat_capture_deferral_neighbor_queued_first",
		"test_combat_capture_deferral_shutdown_clears_pending",
		"test_combat_capture_deferral_attack_declared_capture_cancels_hand",
		"test_combat_capture_deferral_before_strike_capture_cancels_hand",
		"test_necromancers_hand_is_free_once_and_pays_printed_free_cost",
		"test_general_timing_windows_and_strongest_after_lieutenant",
		"test_general_timing_default_window_and_copy",
		"test_general_timing_invalid_file_is_rejected",
		"test_location_strength_counts_controller_zones_and_effective_power",
		"test_general_strongest_eligible_locations_and_ties",
		"test_free_general_card_runs_after_unaffordable_card",
		"test_non_free_zero_cost_general_cards_consume_the_limit",
		"test_necromancers_hand_steals_only_when_opponent_wins_combat",
		"test_necromancers_hand_ignores_prevented_location_damage",
		"test_necromancers_hand_move_replacement_is_respected",
		"test_necromancers_hand_multi_move_replacement_and_triggers",
		"test_necromancers_hand_is_retained_through_capture_and_match_reset",
		"test_match_runtime_sacrifice_wildcard_and_token_costs",
		"test_match_runtime_sacrifice_token_restrictions",
		"test_match_runtime_shutdown_cleans_after_interactions_stop",
		"test_match_runtime_player_actions_without_scene",
		"test_match_runtime_player_action_revalidation_without_scene",
		"test_match_runtime_combat_and_turn_actions_without_scene",
		"test_match_runtime_concurrent_selection_isolation",
		"test_game_event_facade_preserves_runtime_cancellation_contract",
		"test_match_runtime_outcome_rules_capture_without_scene",
		"test_capture_threshold_waits_for_post_combat",
		"test_capture_waves_finish_before_triggers_and_end_turn",
		"test_post_combat_deaths_draw_and_capture_waves",
		"test_location_life_asymmetric_overkill",
		"test_location_capture_sacrifices_and_settles_triggers",
		"test_location_capture_respects_movement_replacement",
		"test_capture_sacrifices_never_award_permanent_gold",
		"test_capture_gold_multiple_locations_precedes_queued_triggers",
		"test_location_capture_shutdown_prevents_rewards",
		"test_match_runtime_outcome_rules_terminal_priority_and_state_identity",
		"test_match_runtime_combat_locations_exist_without_scene",
		"test_match_runtime_state_and_prompt_lifecycle_without_scene",
		"test_match_runtime_selection_preserves_results_and_nested_sessions",
		"test_match_runtime_shutdown_settles_suspended_prompt_without_scene",
		"test_match_runtime_before_prompt_hook_is_shared_and_one_shot",
		"test_match_runtime_shutdown_during_before_prompt_hook",
		"test_managed_interaction_early_return_cleans_before_unlocking",
		"test_managed_interaction_rejects_concurrent_roots_and_closes_once",
		"test_player_deck_config_counts_load_punglynd",
		"test_player_deck_config_counts_reject_invalid_atomically",
		"test_player_deck_config_counts_limits_overrides_and_copies",
		"test_player_deck_config_counts_coordinator_initial_and_refill",
		"test_model_zone_notifications_are_committed_once",
		"test_combat_units_only_model_destinations",
		"test_combat_units_only_runtime_destinations",
		"test_combat_units_only_runtime_creatures",
		"test_combat_units_only_creation",
		"test_combat_units_only_revalidate_placement_type",
		"test_combat_units_only_replacement_redirect",
		"test_combat_units_only_real_graveyard",
		"test_intrinsic_zone_cleanup_is_instance_local",
		"test_movement_stale_origins_reject_before_replacements",
		"test_movement_revalidates_after_combat_placement",
		"test_movement_reanimation_restores_real_skeleton_trigger",
		"test_movement_graveyard_trigger_and_real_death",
		"test_movement_deployment_replacement_and_zone_trigger",
		"test_movement_replacement_lineage_survives_deployment",
		"test_movement_tracked_exile_selected_from_logical_graveyard",
		"test_movement_self_death_respects_trigger_zones",
		"test_movement_tracked_exile_trigger_lifecycle",
		"test_movement_graveyard_trigger_source_leave_return_is_stale",
		"test_movement_graveyard_trigger_target_leave_return_is_stale",
		"test_movement_graveyard_trigger_redirect_does_not_track",
		"test_movement_draw_and_search_publish_one_zone_change",
		"test_movement_reanimation_zone_scoped_self_triggers",
		"test_movement_rejects_stale_exile_origin_for_preselected_target"
	]

func is_headless_mode() -> bool:
	"""Controller tests always run in headless mode"""
	return true

func runTests():
	"""Automatically discovers and runs all controller tests in headless mode"""
	print("=== Starting Controller Test Suite (headless mode) ===")
	test_results.clear()
	
	var test_methods = _discover_test_methods()
	var passed = 0
	var failed = 0
	
	for test_method in test_methods:
		var result = await _run_single_test(test_method, true)  # Always headless
		test_results.append(result)
		session_test_results[test_method] = result
		
		if result.passed:
			passed += 1
			print("✅ PASSED: ", test_method, " (", result.duration_ms, "ms)")
		else:
			failed += 1
			print("❌ FAILED: ", test_method, " - ", result.error)
	
	print("\n=== Controller Test Results ===")
	print("Passed: ", passed)
	print("Failed: ", failed)
	print("Total: ", passed + failed)
	
	return {"passed": passed, "failed": failed, "results": test_results}

# === CONTROLLER TESTS (All logic/state tests) ===

func test_card_text_small_parsing_and_copy() -> bool:
	var elder: CardData = get_test_card_template("Punglynd Elder")
	if not assert_test_equal(elder.text_box_small, "Enter: Punglynd child or grow up. Sacrifice for +2/+2.",
			"The Elder fixture compact text must be parsed"):
		return false
	if not assert_test_true(elder.text_box.contains("\nSacrifice me:")
			and not elder.text_box.contains("CardTextSmall:"), "Full multiline text must remain intact"):
		return false
	var original: CardData = CardLoaderAL.parse_card_data(
			"Name:Text fixture\nCardTextSmall: Short: CARDNAME\nCardText:Full text\nSecond line")
	var copy: CardData = CardLoaderAL.duplicateCardScript(original)
	if not assert_test_equal([copy.text_box_small, copy.text_box],
			["Short: CARDNAME", "Full text\nSecond line"], "Copies must preserve both text fields"):
		return false
	var missing: CardData = CardLoaderAL.duplicateCardScript(CardLoaderAL.parse_card_data(
			"Name:Missing\nCardText:Full"))
	var empty: CardData = CardLoaderAL.duplicateCardScript(CardLoaderAL.parse_card_data(
			"Name:Empty\nCardTextSmall:\nCardText:Full"))
	if not assert_test_true(missing.text_box_small.is_empty() and empty.text_box_small.is_empty(),
			"Missing and explicitly empty compact text must both be empty"):
		return false
	var terminal: CardData = CardLoaderAL.parse_card_data("Name:Terminal\nCardText:Full\nCardTextSmall:Still full text")
	return assert_test_true(terminal.text_box_small.is_empty() and terminal.text_box.contains("CardTextSmall:Still full text"),
			"All lines after CardText must remain full text")

func test_for_those_who_come_after_real_card_loads_and_parses() -> bool:
	var file: FileAccess = FileAccess.open(
		"res://Cards/Cards/Punglynd/For those who come after.txt", FileAccess.READ)
	if not assert_test_not_null(file, "The real For those who come after card file must be readable"):
		return false
	var card: CardData = CardLoaderAL.parse_card_data(file.get_as_text())
	file.close()
	if not assert_test_not_null(card, "The real card definition must parse"):
		return false
	if not assert_test_equal([card.cardName, card.goldCost, card.hasType(CardData.CardType.SPELL),
			card.spell_effects.size()],
			["For those who come after", 1, true, 2],
			"The real spell must load with its printed cost and both delayed effects"):
		return false
	var death_effect: Dictionary = card.spell_effects[0]
	var death_parameters: Dictionary = death_effect.get("effect_parameters", {})
	var death_nested: Dictionary = death_parameters.get("NestedParameters", {})
	if not assert_test_equal([
			death_effect.get("effect_type"),
			death_parameters.get("TriggerEvent"),
			death_parameters.get("TriggerValid"),
			death_parameters.get("TriggerLocation"),
			death_parameters.get("LingeringText"),
			death_parameters.get("NestedEffectType"),
			death_nested.get("TokenScript"),
		], [
			EffectType.Type.CREATE_DELAYED_EFFECT,
			TriggeredAbility.GameEventType.CARD_DIED,
			"Creature", "Source",
			"Until the end of turn, whenever a creature at this location dies, create a Punglynd Child at this location.",
			EffectType.Type.CREATE_TOKEN, "Punglynd Child",
		], "The real repeatable death effect must retain its event, location, reminder, and token payload"):
		return false
	var growth_effect: Dictionary = card.spell_effects[1]
	var growth_parameters: Dictionary = growth_effect.get("effect_parameters", {})
	var growth_nested: Dictionary = growth_parameters.get("NestedParameters", {})
	return assert_test_equal([
			growth_effect.get("effect_type"),
			growth_parameters.get("TriggerEvent"),
			growth_parameters.get("NestedEffectType"),
			growth_nested.get("ValidCard"),
			growth_nested.get("Choice"),
			growth_nested.get("NumCard"),
			growth_nested.get("Location"),
			growth_nested.get("Types"),
		], [
			EffectType.Type.CREATE_DELAYED_EFFECT,
			TriggeredAbility.GameEventType.END_OF_TURN,
			EffectType.Type.ADD_TYPE,
			"SourceCtrl+Token+Name<Punglynd Child>+!Grown-up",
			"Random", "FightsWonThisTurn", "Source", "Grown-up",
		], "The real one-shot effect must use the caster's fight wins and only eligible tokens at its location")

func _skeleton_template() -> CardData:
	return get_test_card_template("Crumbling Skeleton")

func _skeleton_bones(runtime: MatchRuntime, player_side: bool) -> Array[CardData]:
	var zone: GameZone.e = GameZone.e.GRAVEYARD_PLAYER if player_side else GameZone.e.GRAVEYARD_OPPONENT
	return runtime.data.get_cards_in_zone(zone).filter(func(card: CardData) -> bool: return card.cardName == "Bone")

func test_crumbling_skeleton_real_card_parsing() -> bool:
	var template: CardData = _skeleton_template()
	if not assert_test_equal(template.triggered_abilities.size(), 1, "The real Skeleton file must parse one triggered ability"):
		return false
	var ability: TriggeredAbility = template.triggered_abilities[0]
	if not assert_test_false(ability.exhausts_on_use, "Skeleton must trigger on every damage event"):
		return false
	if not assert_test_equal(ability.game_event_trigger, TriggeredAbility.GameEventType.DAMAGE_DEALT, "DamageTaken must use the existing victim-context signal"):
		return false
	if not assert_test_equal(ability.trigger_conditions.get(TriggeredAbility.TriggerCondition.VALID_CARD), "Card.Self", "Only this Skeleton's damage should match"):
		return false
	if not assert_test_equal([ability.effect_type, ability.effect_parameters.get("TokenScript"), ability.effect_parameters.get("Destination")],
			[EffectType.Type.CREATE_TOKEN, "Bone", "Graveyard"], "The real SVar must create a Bone in a relative graveyard"):
		return false
	if not assert_test_equal(TriggerType.type_to_string(TriggerType.string_to_type("DamageTaken")), "DamageTaken", "DamageTaken must round-trip"):
		return false
	return assert_test_true("DamageTaken" in TriggerType.get_all_strings(), "DamageTaken must be advertised as supported")

func test_crumbling_skeleton_only_own_actual_damage() -> bool:
	for player_side: bool in [true, false]:
		var runtime := MatchRuntime.new(_RuntimePresentation.new())
		var passed: bool = await _check_skeleton_only_own_actual_damage(runtime, player_side)
		runtime.shutdown()
		if not passed:
			return false
	return true

func _check_skeleton_only_own_actual_damage(runtime: MatchRuntime, player_side: bool) -> bool:
	var skeleton: CardData = runtime.createCardData(_skeleton_template(), GameZone.camp_zone_for(0, player_side), player_side)
	var other_skeleton: CardData = runtime.createCardData(_skeleton_template(), GameZone.camp_zone_for(0, not player_side), not player_side)
	var ally: CardData = _runtime_creature(runtime, "Skeleton ally", GameZone.camp_zone_for(1, player_side), player_side)
	var enemy: CardData = _runtime_creature(runtime, "Skeleton enemy", GameZone.camp_zone_for(1, not player_side), not player_side)
	# Keep the real 1/1 alive for the nonlethal case through the normal effect path.
	await EffectFactory.execute_effect(EffectType.Type.PUMP, {"Targets": [skeleton], "ToughnessBonus": 2}, ally, runtime)
	await EffectFactory.execute_effect(EffectType.Type.DEAL_DAMAGE, {"Targets": [ally], "NumDamage": 1}, enemy, runtime)
	await EffectFactory.execute_effect(EffectType.Type.DEAL_DAMAGE, {"Targets": [enemy], "NumDamage": 1}, skeleton, runtime)
	await EffectFactory.execute_effect(EffectType.Type.DEAL_DAMAGE, {"Targets": [skeleton], "NumDamage": 0}, enemy, runtime)
	if not assert_test_equal([_skeleton_bones(runtime, true).size(), _skeleton_bones(runtime, false).size()], [0, 0], "Other creatures taking damage, Skeleton dealing damage, and zero damage must not create Bones"):
		return false
	if not assert_test_false(skeleton.triggered_abilities[0].exhausted, "Non-matching and zero damage must not consume the trigger"):
		return false
	await EffectFactory.execute_effect(EffectType.Type.DEAL_DAMAGE, {"Targets": [skeleton], "NumDamage": 1}, enemy, runtime)
	if not assert_test_equal(skeleton.current_zone, GameZone.camp_zone_for(0, player_side), "Pumped Skeleton must survive nonlethal damage"):
		return false
	if not assert_test_equal([_skeleton_bones(runtime, player_side).size(), _skeleton_bones(runtime, not player_side).size()], [1, 0], "Only the damaged Skeleton must create one Bone for its controller"):
		return false
	return assert_test_false(other_skeleton.triggered_abilities[0].exhausted, "Another Skeleton copy must not trigger for this victim")

func test_trigger_exhausts_on_use_dsl() -> bool:
	var text: String = "Name:Trigger DSL\nTypes:Creature\n" \
		+ "T:Mode$ DamageTaken | ExhaustsOnUse$ false | Execute$ A & B\n" \
		+ "T:Mode$ DamageTaken | Execute$ A\n" \
		+ "T:Mode$ DamageTaken | ExhaustsOnUse$ TRUE | Execute$ A\n" \
		+ "SVar:A$ AddGold | Amount$ 1\nSVar:B$ AddGold | Amount$ 1\n"
	var template: CardData = CardLoaderAL.parse_card_data(text)
	if not assert_test_equal(template.triggered_abilities.size(), 4, "Chained Execute must create two abilities"):
		return false
	var copy: CardData = CardLoaderAL.duplicateCardScript(template)
	for card: CardData in [template, copy]:
		var actual: Array[bool] = []
		for ability: TriggeredAbility in card.triggered_abilities:
			if ability.game_event_trigger == TriggeredAbility.GameEventType.DAMAGE_DEALT:
				actual.append(ability.exhausts_on_use)
		if not assert_test_equal(actual, [false, false, true, true], "The option is per trigger, copied, and defaults to true"):
			return false
	var exhaust_card: CardData = CardLoaderAL.parse_card_data(text + "CardText:Exhaust\n")
	for ability: TriggeredAbility in exhaust_card.triggered_abilities:
		if not assert_test_true(ability.exhausts_on_use and not ability.refreshes_on_turn_start, "Exhaust must override the trigger option"):
			return false
	for card: CardData in [template, exhaust_card]:
		var runtime := MatchRuntime.new(_RuntimePresentation.new())
		var expected: Array = [1, 1, 1, 1] if card == exhaust_card else [2, 2, 1, 1]
		var passed: bool = await _check_trigger_dsl_queue(runtime, card, expected)
		runtime.shutdown()
		if not passed:
			return false
	return true

func test_trigger_presentation_description_parser_and_copy() -> bool:
	var template: CardData = CardLoaderAL.parse_card_data(
		"Name:Presentation parser fixture\nTypes:Creature\nPower:1\nToughness:1\n" +
		"T:Mode$ DamageTaken | Execute$ A & B | TriggerDescription$  First description.  \n" +
		"T:Mode$ DamageTaken | Execute$ A\n" +
		"T:Mode$ DamageTaken | Execute$ B | TriggerDescription$   \n" +
		"SVar:A$ AddGold | Amount$ 1\nSVar:B$ AddGold | Amount$ 2\n" +
		"CardText:Full fixture text.\nSecond line.")
	if not assert_test_not_null(template, "Presentation fixture must parse"):
		return false
	var first: CardData = CardLoaderAL.duplicateCardScript(template)
	var second: CardData = CardLoaderAL.duplicateCardScript(template)
	for card: CardData in [template, first, second]:
		var descriptions: Array[String] = []
		for ability: TriggeredAbility in card.triggered_abilities:
			if ability.game_event_trigger == TriggeredAbility.GameEventType.DAMAGE_DEALT:
				descriptions.append(ability.description)
		if not assert_test_equal(descriptions, ["First description.", "First description.", "", ""],
				"Description must be trimmed, copied to split instructions, and absent when empty"):
			return false
		if not assert_test_equal(card.text_box, "Full fixture text.\nSecond line.", "Copy must preserve full fallback text"):
			return false
	first.triggered_abilities[0].description = "Changed copy"
	return assert_test_equal([template.triggered_abilities[0].description, second.triggered_abilities[0].description],
		["First description.", "First description."], "Copies must own independent descriptions")

func _check_trigger_dsl_queue(runtime: MatchRuntime, template: CardData, expected: Array) -> bool:
	var card: CardData = runtime.createCardData(template, GameZone.e.LOCATION_1_PLAYER_CAMP, true)
	runtime.event_batch_depth += 1
	await runtime.emit_game_event(TriggeredAbility.GameEventType.DAMAGE_DEALT, card, {"actual_amount": 1})
	await runtime.emit_game_event(TriggeredAbility.GameEventType.DAMAGE_DEALT, card, {"actual_amount": 1})
	var counts: Array[int] = []
	for ability: TriggeredAbility in card.triggered_abilities:
		if ability.game_event_trigger != TriggeredAbility.GameEventType.DAMAGE_DEALT:
			continue
		var count: int = 0
		for queued: ResolvableQueue.QueuedResolvable in runtime.trigger_queue.get_all_resolvables():
			if queued.ability == ability:
				count += 1
		counts.append(count)
	runtime.event_batch_depth -= 1
	await runtime.resolve_queue()
	return assert_test_equal(counts, expected, "Parsed options and Exhaust must control repeated queueing")

func test_crumbling_skeleton_repeated_damage() -> bool:
	for player_side: bool in [true, false]:
		for batched: bool in [false, true]:
			var runtime := MatchRuntime.new(_RuntimePresentation.new())
			var passed: bool = await _check_skeleton_repeated_damage(runtime, player_side, batched)
			runtime.shutdown()
			if not passed:
				return false
	return true

func _check_skeleton_repeated_damage(runtime: MatchRuntime, player_side: bool, batched: bool) -> bool:
	var skeleton: CardData = runtime.createCardData(_skeleton_template(), GameZone.camp_zone_for(0, player_side), player_side)
	var enemy: CardData = _runtime_creature(runtime, "Repeated damage source", GameZone.camp_zone_for(1, not player_side), not player_side)
	await EffectFactory.execute_effect(EffectType.Type.PUMP, {"Targets": [skeleton], "ToughnessBonus": 2}, enemy, runtime)
	if batched:
		runtime.event_batch_depth += 1
	await EffectFactory.execute_effect(EffectType.Type.DEAL_DAMAGE, {"Targets": [skeleton], "NumDamage": 1}, enemy, runtime)
	await EffectFactory.execute_effect(EffectType.Type.DEAL_DAMAGE, {"Targets": [skeleton], "NumDamage": 1}, enemy, runtime)
	var queued: int = runtime.trigger_queue.size()
	var bones_before_resolution: int = _skeleton_bones(runtime, player_side).size()
	if batched:
		runtime.event_batch_depth -= 1
		await runtime.resolve_queue()
	if not assert_test_equal([queued, bones_before_resolution], [2, 0] if batched else [0, 2], "Each hit must queue independently, even before resolution"):
		return false
	if not assert_test_equal([skeleton.damage, skeleton.current_zone, _skeleton_bones(runtime, player_side).size(), _skeleton_bones(runtime, not player_side).size()],
			[2, GameZone.camp_zone_for(0, player_side), 2, 0], "Two nonlethal hits in one turn must create two controller-owned Bones"):
		return false
	return assert_test_true(skeleton.triggered_abilities[0].is_available() and not runtime.trigger_queue.has_resolvables(), "The trigger remains available and the queue settles")

class _SkeletonDamageAmountReplacement extends ReplacementEffect:
	func applies_to_specific(effect_context: Dictionary, _game_context: MatchRuntime) -> bool:
		return source_card_data in effect_context.get("Targets", [])

	func apply_modification(effect_context: Dictionary, _game_context: MatchRuntime) -> Dictionary:
		effect_context["NumDamage"] = modifications["NumDamage"]
		return effect_context

func test_crumbling_skeleton_replaced_and_prevented_damage() -> bool:
	for player_side: bool in [true, false]:
		for scenario: String in ["zeroed", "prevented", "substituted", "reduced"]:
			var runtime := MatchRuntime.new(_RuntimePresentation.new())
			var passed: bool = await _check_skeleton_replaced_damage(runtime, player_side, scenario)
			runtime.shutdown()
			if not passed:
				return false
	return true

func _check_skeleton_replaced_damage(runtime: MatchRuntime, player_side: bool, scenario: String) -> bool:
	var skeleton: CardData = runtime.createCardData(_skeleton_template(), GameZone.camp_zone_for(0, player_side), player_side)
	var enemy: CardData = _runtime_creature(runtime, "Skeleton damage source", GameZone.camp_zone_for(0, not player_side), not player_side)
	var replacement: ReplacementEffect
	var conditions: Dictionary = {"EventType": EffectType.Type.DEAL_DAMAGE}
	if scenario in ["zeroed", "reduced"]:
		replacement = _SkeletonDamageAmountReplacement.new(skeleton, conditions, {"NumDamage": 0 if scenario == "zeroed" else 1})
	else:
		var modifications: Dictionary = {}
		if scenario == "substituted":
			modifications["svar_data"] = {"effect_type": "AddGold", "parameters": {"Amount": 1}}
		replacement = _SubstituteEventReplacement.new(skeleton, conditions, modifications)
	runtime.replacements.register_replacement_effect(replacement)
	var capture := _CaptureTriggerContextReplacement.new(skeleton, {"EventType": EffectType.Type.CREATE_TOKEN}, {})
	runtime.replacements.register_replacement_effect(capture)
	await EffectFactory.execute_effect(EffectType.Type.DEAL_DAMAGE, {"Targets": [skeleton], "NumDamage": 3}, enemy, runtime)
	runtime.replacements.unregister_replacement_effect(replacement)
	runtime.replacements.unregister_replacement_effect(capture)
	var expected: int = 1 if scenario == "reduced" else 0
	if not assert_test_equal([skeleton.damage, _skeleton_bones(runtime, player_side).size(), _skeleton_bones(runtime, not player_side).size()],
			[expected, expected, 0], "Only positive applied damage may create a Bone: " + scenario):
		return false
	if not assert_test_equal(capture.contexts.size(), expected, "Only actual damage may enqueue the Bone effect: " + scenario):
		return false
	if expected > 0:
		return assert_test_equal([capture.contexts[0].get("affected_card"), capture.contexts[0].get("source"),
				capture.contexts[0].get("requested_amount"), capture.contexts[0].get("actual_amount")],
			[skeleton, enemy, 3, 1], "DamageTaken must preserve victim, source, requested and actual damage through the queue")
	return assert_test_false(skeleton.triggered_abilities[0].exhausted, "Prevented or replaced damage must not consume the trigger")

func test_crumbling_skeleton_lethal_controller_graveyards() -> bool:
	for player_side: bool in [true, false]:
		for player_owned: bool in [true, false]:
			for cause: String in ["Effect", "Combat"]:
				var port := _RuntimePresentation.new()
				var runtime := MatchRuntime.new(port)
				var passed: bool = await _check_skeleton_lethal_damage(runtime, port, player_side, player_owned, cause)
				runtime.shutdown()
				if not passed:
					return false
	return true

func _check_skeleton_lethal_damage(runtime: MatchRuntime, port: _RuntimePresentation, player_side: bool, player_owned: bool, cause: String) -> bool:
	var skeleton: CardData = runtime.createCardData(_skeleton_template(), GameZone.camp_zone_for(0, player_side), player_owned)
	skeleton.playerControlled = player_side
	var enemy: CardData = _runtime_creature(runtime, "Lethal Skeleton damage source", GameZone.camp_zone_for(0, not player_side), not player_side)
	await EffectFactory.execute_effect(EffectType.Type.DEAL_DAMAGE, {"Targets": [skeleton], "NumDamage": 1, "Cause": cause}, enemy, runtime)
	if not assert_test_equal(skeleton.current_zone, GameZone.e.GRAVEYARD_PLAYER if player_owned else GameZone.e.GRAVEYARD_OPPONENT, "Lethal damage must still send the real 1/1 to its owner's graveyard"):
		return false
	var bones: Array[CardData] = _skeleton_bones(runtime, player_side)
	if not assert_test_equal([bones.size(), _skeleton_bones(runtime, not player_side).size()], [1, 0], "The queued lethal trigger must create exactly one Bone for the Skeleton's controller, not owner or damage source"):
		return false
	if not assert_test_equal([bones[0].playerOwned, bones[0].playerControlled, bones[0].isToken], [player_side, player_side, true], "Bone ownership and control must belong to the Skeleton's controller"):
		return false
	var death_index: int = -1
	var token_index: int = -1
	for index: int in range(port.records.size()):
		var record: Dictionary = port.records[index]
		if record.get("event_type") == EffectType.Type.MOVE_CARD and skeleton in record.get("affected_cards", []):
			death_index = index
		if record.get("event_type") == EffectType.Type.CREATE_TOKEN and record.get("source") == skeleton:
			token_index = index
	if not assert_test_true(death_index >= 0 and token_index > death_index, "State checks must finish death before the queued Bone resolves"):
		return false
	return assert_test_false(runtime.trigger_queue.has_resolvables(), "Lethal trigger queue must fully settle")

func _runtime_creature(runtime: MatchRuntime, card_name: String, zone: GameZone.e, player_side: bool, power: int = 5, cost: int = 0) -> CardData:
	var template := CardData.new()
	template.cardName = card_name
	template.addType(CardData.CardType.CREATURE)
	template._power = power
	template._toughness = power
	template.goldCost = cost
	return runtime.createCardData(template, zone, player_side)

func _survivor_template(types: String = "Creature", printed: bool = true) -> CardData:
	return CardLoaderAL.parse_card_data("Name:Synthetic Survivor\nTypes:%s\nPower:3\nToughness:3%s" % [
		types, "\nK:Survivor" if printed else ""])

func test_survivor_real_live_on_extra_deck_cast() -> bool:
	var file: FileAccess = FileAccess.open("res://Cards/Cards/Neutral/Live on to fight another day.txt", FileAccess.READ)
	if not assert_test_not_null(file, "The real Live on card file must be readable"):
		return false
	var template: CardData = CardLoaderAL.parse_card_data(file.get_as_text())
	file.close()
	if not assert_test_not_null(template, "The real Live on card must parse"):
		return false

	# Only this definition comes from Cards/. All other deck entries use the
	# harness's isolated catalog, and the loader pool is restored immediately.
	CardLoaderAL.extraDeckCardData.append(template)
	var config := DECK_COUNT_CONFIG_SCRIPT.new()
	var loaded: bool = config.load_deck_from_file("res://DeckData/Punglynd.json")
	var built: DeckList = config.player_deck_building_data.build_deck_list() if loaded else null
	if loaded:
		assert_test_equal(config.player_deck_building_data.configured_card_counts.get("Live on to fight another day"),
			1, "The real Punglynd configuration must specify one copy")
	config.free()
	CardLoaderAL.extraDeckCardData.erase(template)
	if not assert_test_true(loaded and built != null, "The real Punglynd deck must load"):
		return false
	if not assert_test_equal([
			_count_cards_by_name(built.deck_cards, "Live on to fight another day"),
			_count_cards_by_name(built.extra_deck_cards, "Live on to fight another day")],
			[0, 1], "The configured legendary spell must appear only once in the extra deck"):
		return false

	var port := _RuntimePresentation.new()
	var runtime := MatchRuntime.new(port)
	runtime.data.playerDeckList = built
	runtime.decks.replenish(GameZone.e.EXTRA_DECK_PLAYER)
	var copies: Array[CardData] = runtime.data.get_cards_in_zone(GameZone.e.EXTRA_DECK_PLAYER).filter(
		func(card: CardData) -> bool: return card.cardName == "Live on to fight another day")
	var passed: bool = false
	if assert_test_equal(copies.size(), 1, "Initial extra deck must contain one playable copy"):
		passed = await _survivor_check_real_live_on_cast(runtime, port, copies[0])
	runtime.shutdown()
	return passed and not current_test_failed

func _survivor_check_real_live_on_cast(runtime: MatchRuntime, port: _RuntimePresentation, spell: CardData) -> bool:
	var relic_template: CardData = CardLoaderAL.parse_card_data("Name:Target fixture relic\nTypes:Relic")
	var relic: CardData = runtime.createCardData(relic_template, GameZone.e.LOCATION_1_PLAYER_CAMP, true)
	var gold: int = runtime.data.player_gold.value
	var no_target: OperationResult = await runtime.casting.cast(spell)
	if not assert_test_equal([no_target.status, spell.current_zone, runtime.data.player_gold.value],
			[OperationResult.Status.FAILED, GameZone.e.EXTRA_DECK_PLAYER, gold],
			"No eligible creature must reject the cast without moving or paying"):
		return false

	var ally: CardData = _runtime_creature(runtime, "Target fixture ally", GameZone.e.LOCATION_1_PLAYER_CAMP, true)
	var enemy: CardData = _runtime_creature(runtime, "Target fixture enemy", GameZone.e.LOCATION_2_OPPONENT_CAMP, false)
	var in_hand: CardData = _runtime_creature(runtime, "Target fixture in hand", GameZone.e.HAND_PLAYER, true)
	for invalid: CardData in [null, relic, in_hand]:
		var selections := MatchSelections.CardPlaySelections.new()
		selections.spell_targets = [invalid]
		var rejected: OperationResult = await runtime.casting.cast(spell, GameZone.e.UNKNOWN, selections)
		if not assert_test_equal([rejected.status, spell.current_zone, runtime.data.player_gold.value],
				[OperationResult.Status.FAILED, GameZone.e.EXTRA_DECK_PLAYER, gold],
				"Missing, non-creature, and out-of-play targets must not cast or pay"):
			return false

	port.selected_cards = [ally]
	var cast: OperationResult = await runtime.casting.cast(spell)
	if not assert_test_not_null(port.request_seen, "Casting must prompt for a creature target"):
		return false
	var pool: Array[CardData] = port.request_seen.pool
	if not assert_test_true(ally in pool and enemy in pool and relic not in pool and in_hand not in pool,
			"The actual target prompt must include both controllers' creatures in play, not relics or hand cards"):
		return false
	if not assert_test_equal([cast.status, spell.current_zone, spell.is_extra_deck_slot, spell.refresh_remaining, ally.has_keyword("Survivor"),
			enemy.has_keyword("Survivor"), relic.has_keyword("Survivor")],
			[OperationResult.Status.COMPLETED, GameZone.e.EXTRA_DECK_PLAYER, true, 1, true, false, false],
			"Casting must retain the refreshing slot and grant Survivor only to the selected creature"):
		return false
	var graveyard: Array[CardData] = runtime.data.get_cards_in_zone(GameZone.e.GRAVEYARD_PLAYER)
	if not assert_test_true(graveyard.any(func(card: CardData) -> bool:
			return card != spell and card.cardName == spell.cardName and not card.is_extra_deck_slot),
			"The spell's separate played copy must be in the graveyard"):
		return false
	await runtime.turns.trigger_phase("EndOfTurn")
	if not assert_test_true(ally.has_keyword("Survivor"), "Permanent Survivor must persist past end of turn"):
		return false
	await runtime.outcomes.capture(0, true)
	if not assert_test_equal([ally.current_zone, ally.has_keyword("Survivor")],
			[GameZone.e.LOCATION_1_PLAYER_CAMP, false],
			"The next capture must consume Survivor instead of sacrificing the creature"):
		return false
	await runtime.outcomes.capture(0, true)
	return assert_test_equal(ally.current_zone, GameZone.e.GRAVEYARD_PLAYER,
		"A later capture must sacrifice the creature after Survivor is consumed")

func _refresh_fixture(value: int = 1, condition: bool = true, targeted: bool = false, filtered: bool = true) -> CardData:
	var text: String = "Name:Refresh fixture\nTypes:Legendary Spell\nManaCost:0\n"
	if condition:
		text += "Refresh:Mode$ LoseHeartOrArmor"
		if filtered:
			text += " | ValidPlayer$ Player"
		text += "\nRefreshValue:%d\n" % value
	if targeted:
		text += "E:$ AddKeyword | ValidTgts$ Creature | KW$ Survivor | Duration$ Permanent\n"
	return CardLoaderAL.parse_card_data(text)

func test_refresh_independent_slots_and_damage() -> bool:
	var runtime := MatchRuntime.new(_RuntimePresentation.new())
	var passed: bool = await _check_refresh_independent_slots(runtime)
	runtime.shutdown()
	return passed

func _check_refresh_independent_slots(runtime: MatchRuntime) -> bool:
	var template: CardData = _refresh_fixture(3)
	var first: CardData = runtime.createCardData(template, GameZone.e.EXTRA_DECK_PLAYER, true)
	var second: CardData = runtime.createCardData(template, GameZone.e.EXTRA_DECK_PLAYER, true)
	if not assert_test_equal([first.refresh_base, second.refresh_condition, first.refresh_event,
			first.refresh_player_filter, second.refresh_event, second.refresh_player_filter, first.refresh_remaining],
			[3, "Mode$ LoseHeartOrArmor | ValidPlayer$ Player", "LoseHeartOrArmor",
			"Player", "LoseHeartOrArmor", "Player", 0], "Parsed refresh fields must survive slot creation"):
		return false
	runtime.data.damage_player(1)
	var cast_first: OperationResult = await runtime.casting.cast(first)
	if not assert_test_equal([cast_first.status, first.refresh_remaining, second.refresh_remaining],
			[OperationResult.Status.COMPLETED, 3, 0], "Damage while ready must not be banked"):
		return false
	runtime.data.damage_player(1)
	var cast_second: OperationResult = await runtime.casting.cast(second)
	if not assert_test_equal([cast_second.status, first.refresh_remaining, second.refresh_remaining],
			[OperationResult.Status.COMPLETED, 2, 3], "Slots must start independent countdowns"):
		return false
	var blocked: OperationResult = await runtime.casting.cast(first)
	if not assert_test_equal([blocked.status, first.refresh_remaining],
			[OperationResult.Status.FAILED, 2], "A refreshing slot cannot be cast"):
		return false
	runtime.data.damage_player(2)
	if not assert_test_equal([runtime.data.player_shield.value, runtime.data.player_life.value,
			first.refresh_remaining, second.refresh_remaining], [0, 2, 0, 1],
			"Two points spanning armor and heart must decrement each active slot twice"):
		return false
	runtime.data.damage_player(1)
	if not assert_test_equal([first.refresh_remaining, second.refresh_remaining], [0, 0],
			"Ready slots must stay at zero while other slots finish"):
		return false
	var recast: OperationResult = await runtime.casting.cast(first)
	var graveyard: Array[CardData] = runtime.data.get_cards_in_zone(GameZone.e.GRAVEYARD_PLAYER)
	if not assert_test_equal([recast.status, first.refresh_remaining, second.refresh_remaining, graveyard.size()],
			[OperationResult.Status.COMPLETED, 3, 0, 3], "Recast must restart only its own countdown and create another copy"):
		return false
	return assert_test_true(first != second and first not in graveyard and second not in graveyard
			and graveyard[0] != graveyard[1] and graveyard[1] != graveyard[2] and graveyard[0] != graveyard[2],
			"Slots and all played copies must be distinct")

func test_refresh_event_player_filter_and_unfiltered() -> bool:
	var runtime := MatchRuntime.new(_RuntimePresentation.new())
	var passed: bool = _check_refresh_event_player_filter_and_unfiltered(runtime)
	runtime.shutdown()
	return passed

func _check_refresh_event_player_filter_and_unfiltered(runtime: MatchRuntime) -> bool:
	var filtered: CardData = runtime.createCardData(_refresh_fixture(), GameZone.e.EXTRA_DECK_PLAYER, true)
	var unfiltered: CardData = runtime.createCardData(_refresh_fixture(1, true, false, false), GameZone.e.EXTRA_DECK_PLAYER, true)
	var no_condition: CardData = runtime.createCardData(_refresh_fixture(1, false), GameZone.e.EXTRA_DECK_PLAYER, true)
	if not assert_test_equal([unfiltered.refresh_condition, unfiltered.refresh_event, unfiltered.refresh_player_filter,
			no_condition.refresh_condition, no_condition.refresh_event, no_condition.refresh_player_filter],
			["Mode$ LoseHeartOrArmor", "LoseHeartOrArmor", "", "", "", ""],
			"Unfiltered and absent Refresh must retain distinct parsed fields"):
		return false
	return assert_test_equal([
			runtime._matches_refresh_event(filtered, "LoseHeartOrArmor", "Player"),
			runtime._matches_refresh_event(filtered, "LoseHeartOrArmor", "Opponent"),
			runtime._matches_refresh_event(unfiltered, "LoseHeartOrArmor", "Player"),
			runtime._matches_refresh_event(unfiltered, "LoseHeartOrArmor", "Opponent"),
			runtime._matches_refresh_event(filtered, "OtherEvent", "Player"),
			runtime._matches_refresh_event(unfiltered, "OtherEvent", "Opponent"),
			runtime._matches_refresh_event(no_condition, "LoseHeartOrArmor", "Player")],
			[true, false, true, true, false, false, false],
			"Refresh must match its event and apply ValidPlayer only when specified")

func test_refresh_invalid_syntax_is_rejected() -> bool:
	# These parse failures deliberately emit diagnostics, tracked by the CLI runner.
	for definition: String in [
			"PlayerLosesHeartOrArmor",
			"ValidPlayer$ Player",
			"Mode$ LoseHeartOrArmor | ValidPlayer$ Opponent",
			"Mode$ Other",
			"Mode$ LoseHeartOrArmor | Mode$ LoseHeartOrArmor",
			"Mode$ LoseHeartOrArmor | Unknown$ Player"]:
		var card: CardData = CardLoaderAL.parse_card_data(
			"Name:Invalid Refresh Fixture\nTypes:Legendary Spell\nRefresh:" + definition)
		assert_test_null(card, "Invalid Refresh must be rejected: " + definition)
	return not current_test_failed

func test_refresh_declined_invalid_and_one_use() -> bool:
	var port := _RuntimePresentation.new()
	var runtime := MatchRuntime.new(port)
	var passed: bool = await _check_refresh_declined_invalid_and_one_use(runtime, port)
	runtime.shutdown()
	return passed

func _check_refresh_declined_invalid_and_one_use(runtime: MatchRuntime, port: _RuntimePresentation) -> bool:
	var slot: CardData = runtime.createCardData(_refresh_fixture(2, true, true), GameZone.e.EXTRA_DECK_PLAYER, true)
	var target: CardData = _runtime_creature(runtime, "Refresh target", GameZone.e.LOCATION_1_PLAYER_CAMP, true)
	_runtime_creature(runtime, "Other refresh target", GameZone.e.LOCATION_2_PLAYER_CAMP, true)
	port.selected_cards = null
	var declined: OperationResult = await runtime.casting.cast(slot)
	var selections := MatchSelections.CardPlaySelections.new()
	selections.spell_targets = [null]
	var invalid: OperationResult = await runtime.casting.cast(slot, GameZone.e.UNKNOWN, selections)
	if not assert_test_equal([declined.status, invalid.status, slot.refresh_remaining, slot.current_zone,
			runtime.data.get_cards_in_zone(GameZone.e.GRAVEYARD_PLAYER).size()],
			[OperationResult.Status.DECLINED, OperationResult.Status.FAILED, 0, GameZone.e.EXTRA_DECK_PLAYER, 0],
			"Declined and invalid casts must not start refresh or create copies"):
		return false
	selections.spell_targets = [target]
	var accepted: OperationResult = await runtime.casting.cast(slot, GameZone.e.UNKNOWN, selections)
	if not assert_test_equal([accepted.status, slot.refresh_remaining], [OperationResult.Status.COMPLETED, 2],
			"A subsequent valid cast must start refresh"):
		return false
	var one_use: CardData = runtime.createCardData(_refresh_fixture(1, false), GameZone.e.EXTRA_DECK_PLAYER, true)
	var first_cast: OperationResult = await runtime.casting.cast(one_use)
	runtime.data.damage_player(3)
	var retry: OperationResult = await runtime.casting.cast(one_use)
	return assert_test_equal([first_cast.status, one_use.refresh_remaining, one_use.current_zone, retry.status],
			[OperationResult.Status.COMPLETED, 1, GameZone.e.EXTRA_DECK_PLAYER, OperationResult.Status.FAILED],
			"A slot without a refresh condition must remain unavailable after damage")

func test_refresh_starts_before_spell_cast_event() -> bool:
	var runtime := MatchRuntime.new(_RuntimePresentation.new())
	var slot: CardData = runtime.createCardData(_refresh_fixture(2), GameZone.e.EXTRA_DECK_PLAYER, true)
	var observed: Array = []
	var on_cast: Callable = func(copy: CardData) -> void:
		observed.append([slot.refresh_remaining, copy != slot, copy.is_extra_deck_slot])
		runtime.data.damage_player(1)
	runtime.spell_cast.connect(on_cast)
	var result: OperationResult = await runtime.casting.cast(slot)
	var passed: bool = assert_test_equal([result.status, observed, slot.refresh_remaining],
			[OperationResult.Status.COMPLETED, [[2, true, false]], 1],
			"Countdown must start before spell-cast event and respond to immediate damage")
	runtime.spell_cast.disconnect(on_cast)
	runtime.shutdown()
	return passed

func test_refresh_during_spell_effect() -> bool:
	var runtime := MatchRuntime.new(_RuntimePresentation.new())
	var slot: CardData = runtime.createCardData(_refresh_fixture(1, true, true), GameZone.e.EXTRA_DECK_PLAYER, true)
	var target: CardData = _runtime_creature(runtime, "Refresh effect target", GameZone.e.LOCATION_1_PLAYER_CAMP, true)
	var on_changed: Callable = func() -> void:
		if target.has_keyword("Survivor"):
			runtime.data.damage_player(1)
	target.dirty_data.connect(on_changed, CONNECT_ONE_SHOT)
	var selections := MatchSelections.CardPlaySelections.new()
	selections.spell_targets = [target]
	var result: OperationResult = await runtime.casting.cast(slot, GameZone.e.UNKNOWN, selections)
	var passed: bool = assert_test_equal([result.status, target.has_keyword("Survivor"), slot.refresh_remaining],
			[OperationResult.Status.COMPLETED, true, 0],
			"A loss during the spell's effect must refresh its slot before the spell finishes")
	runtime.shutdown()
	return passed

func test_refresh_prevented_permanent_cast_cleans_copy() -> bool:
	var runtime := MatchRuntime.new(_RuntimePresentation.new())
	var template: CardData = CardLoaderAL.parse_card_data(
		"Name:Refresh prevented\nTypes:Legendary Creature\nPower:1\nToughness:1\nRefresh:Mode$ LoseHeartOrArmor | ValidPlayer$ Player")
	var slot: CardData = runtime.createCardData(template, GameZone.e.EXTRA_DECK_PLAYER, true)
	var prevention := _SubstituteEventReplacement.new(slot, {"EventType": EffectType.Type.MOVE_CARD}, {})
	runtime.replacements.register_replacement_effect(prevention)
	var result: OperationResult = await runtime.casting.cast(slot)
	var cards: Array[CardData] = runtime.data.get_cards_in_zone(GameZone.e.EXTRA_DECK_PLAYER)
	var passed: bool = assert_test_equal([result.status, slot.refresh_remaining, cards],
			[OperationResult.Status.PREVENTED, 0, [slot]],
			"A prevented cast must leave the slot ready without a stray copy")
	runtime.shutdown()
	return passed

func test_survivor_parser_copy_is_independent() -> bool:
	var original: CardData = _survivor_template()
	if not assert_test_not_null(original, "Synthetic Survivor DSL must parse"):
		return false
	var copy: CardData = CardLoaderAL.duplicateCardScript(original)
	if not assert_test_true(original.has_keyword("Survivor") and copy.has_keyword("Survivor"),
			"Parsed and copied cards must have Survivor"):
		return false
	copy.remove_keyword("Survivor")
	return assert_test_true(original.has_keyword("Survivor") and not copy.has_keyword("Survivor"),
		"Removing Survivor from a copy must not mutate its template")

func test_survivor_post_combat_capture_both_sides_and_tokens() -> bool:
	for side: bool in [true, false]:
		for token: bool in [true, false]:
			var runtime := MatchRuntime.new(_RuntimePresentation.new())
			var passed: bool = await _survivor_check_post_combat(runtime, side, token)
			runtime.shutdown()
			if not passed:
				return false
	return true

func test_survivor_unblocked_combat_strike_conquers_location() -> bool:
	for side: bool in [true, false]:
		for token: bool in [true, false]:
			var runtime := MatchRuntime.new(_RuntimePresentation.new())
			var passed: bool = await _survivor_check_combat_strike(runtime, side, token)
			runtime.shutdown()
			if not passed:
				return false
	return true

func _survivor_check_combat_strike(runtime: MatchRuntime, side: bool, token: bool) -> bool:
	var template: CardData = _survivor_template()
	template._power = 10
	var card: CardData = runtime.createCardData(template, GameZone.combat_zone_for(0, side), side)
	card.isToken = token
	var other: CardData = _runtime_creature(runtime, "Combat capture victim", GameZone.camp_zone_for(0, not side), not side)
	var deaths: Array[CardData] = []
	var strikes: Array[CardData] = []
	runtime.card_died.connect(func(dead: CardData) -> void: deaths.append(dead))
	runtime.strike.connect(func(striker: CardData) -> void: strikes.append(striker))
	var captures: Array[bool] = []
	runtime.outcomes.location_capturing.connect(func(_index: int, by_player: bool) -> void: captures.append(by_player))
	await runtime.combat.resolve_zone(GameZone.combat_zone_for(0, side))
	return assert_test_equal([strikes.count(card), captures, deaths, card.current_zone, card.has_keyword("Survivor")],
		[1, [side], [other], GameZone.camp_zone_for(0, side), false],
		"An unblocked Survivor strike must conquer, return to camp, and replace only its own sacrifice (side=%s token=%s)" % [side, token])

func _survivor_check_post_combat(runtime: MatchRuntime, side: bool, token: bool) -> bool:
	var zone: GameZone.e = GameZone.camp_zone_for(0, side)
	var card: CardData = runtime.createCardData(_survivor_template(), zone, side)
	card.isToken = token
	if not side:
		card.lieutenant_role = "aggro"
	var other: CardData = _runtime_creature(runtime, "Other capture victim", GameZone.camp_zone_for(0, not side), not side)
	var deaths: Array[CardData] = []
	runtime.card_died.connect(func(dead: CardData) -> void: deaths.append(dead))
	var updates: Array[bool] = []
	var on_dirty: Callable = func() -> void: updates.append(card.has_keyword("Survivor"))
	card.dirty_data.connect(on_dirty)
	var death := TriggeredAbility.new(card, TriggeredAbility.GameEventType.CARD_DIED, EffectType.Type.ADD_GOLD)
	death.trigger_conditions[TriggeredAbility.TriggerCondition.VALID_CARD] = "Card.Self"
	death.effect_parameters = {"Amount": 7}
	card.triggered_abilities.append(death)
	death.register_to_game(runtime)
	var captures: Array[bool] = []
	runtime.outcomes.location_capturing.connect(func(_index: int, by_player: bool) -> void: captures.append(by_player))
	var gold_before: int = runtime.data.player_gold.value
	runtime.outcomes.apply_location_damage(0, 10, side)
	await runtime.combat.resolve_zone(GameZone.e.COMBAT_PLAYER_2)
	card.dirty_data.disconnect(on_dirty)
	var label: String = "side=%s token=%s" % [side, token]
	if not assert_test_equal([card.current_zone, card.has_keyword("Survivor"), other.current_zone],
			[zone, false, GameZone.e.GRAVEYARD_OPPONENT if side else GameZone.e.GRAVEYARD_PLAYER],
			"First post-combat capture protects only Survivor: " + label):
		return false
	if not assert_test_true(false in updates, "Consuming Survivor must signal dirty_data after keyword removal: " + label):
		return false
	if not assert_test_equal([deaths, captures, runtime.data.player_gold.value],
			[[other], [side], gold_before + (0 if side else 1)],
			"Only the other creature dies; Survivor's death trigger must not fire: " + label):
		return false
	runtime.outcomes.apply_location_damage(0, 10, side)
	await runtime.combat.resolve_zone(GameZone.e.COMBAT_PLAYER_3)
	if not assert_test_equal([card.current_zone, deaths, captures],
			[GameZone.e.GRAVEYARD_PLAYER if side else GameZone.e.GRAVEYARD_OPPONENT,
			[other, card], [side, side]], "Second capture kills the unprotected creature exactly once: " + label):
		return false
	return assert_test_equal([runtime.data.player_gold.value, runtime.data.get_lieutenant_data_by_role("aggro").gold.value],
		[gold_before + (7 if side else 2), 0 if side else 7],
		"Survivor's actual death trigger resolves once for its controller: " + label)

func test_survivor_other_deaths_and_noncreature() -> bool:
	for side: bool in [true, false]:
		for cause: String in ["Sacrifice", "Destroy", "Lethal", "NonCreature"]:
			var runtime := MatchRuntime.new(_RuntimePresentation.new())
			var passed: bool = await _survivor_check_other_death(runtime, side, cause)
			runtime.shutdown()
			if not passed:
				return false
	return true

func _survivor_check_other_death(runtime: MatchRuntime, side: bool, cause: String) -> bool:
	var card: CardData = runtime.createCardData(_survivor_template("Relic" if cause == "NonCreature" else "Creature"),
		GameZone.camp_zone_for(0, side), side)
	var deaths: Array[CardData] = []
	runtime.card_died.connect(func(dead: CardData) -> void: deaths.append(dead))
	match cause:
		"Sacrifice":
			await EffectFactory.execute_effect(EffectType.Type.SACRIFICE, {"TargetCard": card}, card, runtime)
		"Destroy":
			await EffectFactory.execute_effect(EffectType.Type.DESTROY, {"Targets": [card]}, card, runtime)
		"Lethal":
			await EffectFactory.execute_effect(EffectType.Type.DEAL_DAMAGE, {"Targets": [card], "NumDamage": 3}, card, runtime)
		"NonCreature":
			await runtime.outcomes.capture(0, side)
	if not assert_test_equal([card.current_zone, card.has_keyword("Survivor")],
			[GameZone.e.GRAVEYARD_PLAYER if side else GameZone.e.GRAVEYARD_OPPONENT, true],
			"%s must not consume or protect Survivor (side=%s)" % [cause, side]):
		return false
	if cause != "NonCreature":
		return assert_test_equal(deaths, [card], "Actual creature death emits CARD_DIED once: " + cause)
	return true

func test_survivor_competing_prevention_order() -> bool:
	for prevention_first: bool in [true, false]:
		var runtime := MatchRuntime.new(_RuntimePresentation.new())
		var passed: bool = await _survivor_check_prevention_order(runtime, prevention_first)
		runtime.shutdown()
		if not passed:
			return false
	return true

func _survivor_check_prevention_order(runtime: MatchRuntime, prevention_first: bool) -> bool:
	var card: CardData = runtime.createCardData(_survivor_template("Creature", false),
		GameZone.e.LOCATION_1_PLAYER_CAMP, true)
	var prevention := _PreventCaptureSacrifice.new(card, {"EventType": EffectType.Type.MOVE_CARD}, {})
	if prevention_first:
		runtime.replacements.register_replacement_effect(prevention)
	await EffectFactory.execute_effect(EffectType.Type.ADD_KEYWORD,
		{"Targets": [card], "KW": "Survivor", "Duration": "Permanent"}, card, runtime)
	if not prevention_first:
		runtime.replacements.register_replacement_effect(prevention)
	await runtime.outcomes.capture(0, true)
	if not assert_test_equal([card.current_zone, card.has_keyword("Survivor")],
			[GameZone.e.LOCATION_1_PLAYER_CAMP, prevention_first],
			"The first applicable replacement wins; earlier prevention must not consume Survivor"):
		return false
	runtime.replacements.unregister_replacement_effect(prevention)
	await runtime.outcomes.capture(0, true)
	return assert_test_equal([card.current_zone, card.has_keyword("Survivor")],
		[GameZone.e.LOCATION_1_PLAYER_CAMP if prevention_first else GameZone.e.GRAVEYARD_PLAYER, false],
		"A preserved keyword protects the next capture; a consumed keyword does not")

func test_survivor_grants_expiry_multiple_sources_and_regrant() -> bool:
	var runtime := MatchRuntime.new(_RuntimePresentation.new())
	var passed: bool = await _survivor_check_grants(runtime)
	runtime.shutdown()
	return passed

func _survivor_check_grants(runtime: MatchRuntime) -> bool:
	var card: CardData = runtime.createCardData(_survivor_template(), GameZone.e.LOCATION_1_PLAYER_CAMP, true)
	for duration: String in ["EndOfTurn", "Permanent"]:
		await EffectFactory.execute_effect(EffectType.Type.ADD_KEYWORD,
			{"Targets": [card], "KW": "Survivor", "Duration": duration}, card, runtime)
	await runtime.outcomes.capture(0, true)
	if not assert_test_true(card.current_zone == GameZone.e.LOCATION_1_PLAYER_CAMP
			and not card.has_keyword("Survivor"),
			"Capture must remove printed Survivor and every existing grant"):
		return false
	await EffectFactory.execute_effect(EffectType.Type.ADD_KEYWORD,
		{"Targets": [card], "KW": "Survivor", "Duration": "EndOfTurn"}, card, runtime)
	await runtime.outcomes.capture(0, true)
	if not assert_test_true(card.current_zone == GameZone.e.LOCATION_1_PLAYER_CAMP
			and not card.has_keyword("Survivor"), "A newly granted temporary Survivor must protect again"):
		return false
	card.add_keyword("Survivor")
	await runtime.outcomes.capture(0, true)
	if not assert_test_true(card.current_zone == GameZone.e.LOCATION_1_PLAYER_CAMP
			and not card.has_keyword("Survivor"), "Directly re-added Survivor must protect again"):
		return false
	await EffectFactory.execute_effect(EffectType.Type.ADD_KEYWORD,
		{"Targets": [card], "KW": "Survivor", "Duration": "EndOfTurn"}, card, runtime)
	await runtime.turns.trigger_phase("EndOfTurn")
	if not assert_test_false(card.has_keyword("Survivor"), "Temporary Survivor must expire at end of turn"):
		return false
	await runtime.outcomes.capture(0, true)
	return assert_test_equal(card.current_zone, GameZone.e.GRAVEYARD_PLAYER,
		"An expired grant must not protect a subsequent capture")

func test_survivor_directly_added_without_registered_ability() -> bool:
	var runtime := MatchRuntime.new(_RuntimePresentation.new())
	var card: CardData = runtime.createCardData(_survivor_template("Creature", false),
		GameZone.e.LOCATION_1_PLAYER_CAMP, true)
	card.add_keyword("Survivor")
	await runtime.outcomes.capture(0, true)
	var passed: bool = assert_test_true(card.current_zone == GameZone.e.LOCATION_1_PLAYER_CAMP
		and not card.has_keyword("Survivor"), "Direct CardData grants must use the capture replacement even without an ability")
	runtime.shutdown()
	return passed

func test_survivor_reports_replaced_sacrifice() -> bool:
	var runtime := MatchRuntime.new(_RuntimePresentation.new())
	var card: CardData = runtime.createCardData(_survivor_template(), GameZone.e.LOCATION_1_PLAYER_CAMP, true)
	var event := Effect.GameEventScript.new(EffectType.Type.MOVE_CARD, {
		"Targets": [card], "OriginZone": card.current_zone, "DestinationZone": GameZone.e.GRAVEYARD_PLAYER,
		"Cause": "Sacrifice", "CaptureSacrifice": true,
	}, null)
	await runtime.event_resolver.resolve(event, runtime)
	var passed: bool = assert_test_equal([event.result.status, event.result.success, event.result.affected_cards,
			card.current_zone, card.has_keyword("Survivor")],
		[OperationResult.Status.REPLACED, true, [], GameZone.e.LOCATION_1_PLAYER_CAMP, false],
		"Survivor replaces the sacrifice successfully without moving the card")
	runtime.shutdown()
	return passed

func _runtime_capture_permanent(runtime: MatchRuntime, card_name: String, zone: GameZone.e,
		player_owned: bool, player_controlled: bool, token: bool = false,
		card_type: CardData.CardType = CardData.CardType.CREATURE,
		lieutenant_role: String = "") -> CardData:
	var template := CardData.new()
	template.cardName = card_name
	template.addType(card_type)
	if card_type == CardData.CardType.CREATURE:
		template._power = 2
		template._toughness = 2
	var card: CardData = runtime.createCardData(template, zone, player_owned)
	card.playerControlled = player_controlled
	card.isToken = token
	card.lieutenant_role = lieutenant_role
	return card

# Independent combat fixtures: keyword widths must be present before placement.
func _trample_creature(runtime: MatchRuntime, side: bool, power: int, toughness: int,
		keywords: Array = []) -> CardData:
	var template := CardData.new()
	template.cardName = "Synthetic combatant"
	template.addType(CardData.CardType.CREATURE)
	template._power = power
	template._toughness = toughness
	for keyword: String in keywords:
		template.add_keyword(keyword)
	return runtime.createCardData(template, GameZone.combat_zone_for(0, side), side)

func _trample_location_life(runtime: MatchRuntime, attacking_side: bool) -> int:
	var location: CombatLocationData = runtime.data.get_combat_location(0)
	return location.opponent_life.value if attacking_side else location.player_life.value

func test_trample_lethal_boundaries_and_marked_damage() -> bool:
	for side: bool in [true, false]:
		for scenario: Dictionary in [
			{"power": 0, "toughness": 3, "marked": 0, "excess": 0, "keyword": true},
			{"power": 2, "toughness": 3, "marked": 0, "excess": 0, "keyword": true},
			{"power": 3, "toughness": 3, "marked": 0, "excess": 0, "keyword": true},
			{"power": 5, "toughness": 3, "marked": 0, "excess": 2, "keyword": true},
			{"power": 3, "toughness": 5, "marked": 3, "excess": 1, "keyword": true},
			{"power": 5, "toughness": 3, "marked": 0, "excess": 0, "keyword": false},
		]:
			var runtime := MatchRuntime.new(_RuntimePresentation.new())
			var passed: bool = await _check_trample_boundary(runtime, side, scenario)
			runtime.shutdown()
			if not passed:
				return false
	return true

func _check_trample_boundary(runtime: MatchRuntime, side: bool, scenario: Dictionary) -> bool:
	var keywords: Array = ["Trample"] if scenario.keyword else []
	var attacker: CardData = _trample_creature(runtime, side, scenario.power, 20, keywords)
	var blocker: CardData = _trample_creature(runtime, not side, 0, scenario.toughness)
	blocker.damage = scenario.marked
	var strikes: Array[CardData] = []
	runtime.strike.connect(func(card: CardData) -> void: strikes.append(card))
	await runtime.combat.resolve_zone(GameZone.combat_zone_for(0, side))
	var label: String = "side=%s scenario=%s" % [side, scenario]
	if not assert_test_equal(_trample_location_life(runtime, side), 10 - scenario.excess,
			"Only excess actual damage should reach the opposing location: " + label):
		return false
	if not assert_test_equal(blocker.damage, scenario.marked + scenario.power, "Blocker receives the full hit: " + label):
		return false
	if not assert_test_equal([strikes.count(attacker), strikes.count(blocker)], [1, 1],
			"Overflow must not create additional STRIKE events: " + label):
		return false
	return assert_test_equal(runtime.data.fight_result(0), (1 if side else -1) if scenario.excess > 0 else 0,
			"Actual overflow determines the combat outcome: " + label)

func test_trample_giant_overlapping_targets() -> bool:
	for side: bool in [true, false]:
		for layout: String in ["two", "two_marked", "one", "giant"]:
			var runtime := MatchRuntime.new(_RuntimePresentation.new())
			var passed: bool = await _check_trample_giant(runtime, side, layout)
			runtime.shutdown()
			if not passed:
				return false
	return true

func _check_trample_giant(runtime: MatchRuntime, side: bool, layout: String) -> bool:
	var attacker: CardData = _trample_creature(runtime, side, 5, 30, ["Giant", "Trample"])
	var first: CardData = _trample_creature(runtime, not side, 0, 3, ["Giant"] if layout == "giant" else [])
	var second: CardData
	if layout in ["two", "two_marked"]:
		second = _trample_creature(runtime, not side, 0, 4)
	if layout == "two_marked":
		first.damage = 1
	var strikes: Array[CardData] = []
	runtime.strike.connect(func(card: CardData) -> void: strikes.append(card))
	await runtime.combat.resolve_zone(GameZone.combat_zone_for(0, side))
	var label: String = "side=%s layout=%s" % [side, layout]
	var expected_life: int = 6 if layout == "two_marked" else (7 if layout == "two" else 8)
	if not assert_test_equal(_trample_location_life(runtime, side), expected_life,
			"Giant must trample once per distinct blocker, never an empty lane: " + label):
		return false
	if not assert_test_equal(first.damage, 6 if layout == "two_marked" else 5, "First blocker receives one full hit: " + label):
		return false
	if second and not assert_test_equal(second.damage, 5, "Second blocker receives one full hit: " + label):
		return false
	if not assert_test_equal([strikes.count(attacker), strikes.count(first)], [1, 1],
			"Each Giant and opposing creature strikes once: " + label):
		return false
	return assert_test_true(not second or strikes.count(second) == 1, "Second blocker strikes once: " + label)

class _TrampleDamageReplacement extends ReplacementEffect:
	var target: CardData
	var mode: String

	func applies_to_specific(context: Dictionary, _game_context: MatchRuntime) -> bool:
		if mode in ["location_prevent", "location_reduce", "location_increase"]:
			return context.has("LocationIndex") and context.get("SourceCard") == source_card_data
		return context.get("SourceCard") == source_card_data and target in context.get("Targets", [])

	func apply_modification(context: Dictionary, _game_context: MatchRuntime) -> Dictionary:
		match mode:
			"prevent", "substitute", "failed", "location_prevent":
				context["event_was_replaced"] = true
			"zero":
				context["NumDamage"] = 0
			"reduce", "location_reduce":
				context["NumDamage"] = 1
			"increase", "location_increase":
				context["NumDamage"] = 4
		return context

func test_trample_damage_replacements() -> bool:
	for side: bool in [true, false]:
		for mode: String in ["prevent", "substitute", "failed", "zero", "reduce", "increase", "redirect",
				"location_prevent", "location_reduce", "location_increase"]:
			var runtime := MatchRuntime.new(_RuntimePresentation.new())
			var passed: bool = await _check_trample_replacement(runtime, side, mode)
			runtime.shutdown()
			if not passed:
				return false
	return true

func _check_trample_replacement(runtime: MatchRuntime, side: bool, mode: String) -> bool:
	var attacker: CardData = _trample_creature(runtime, side, 5, 20, ["Trample"])
	var blocker: CardData = _trample_creature(runtime, not side, 0, 2)
	var other: CardData = _runtime_creature(runtime, "Synthetic redirect target", GameZone.camp_zone_for(1, not side), not side, 10)
	var modifications: Dictionary = {}
	if mode == "substitute":
		modifications["svar_data"] = {"effect_type": "AddGold", "parameters": {"Amount": 1}}
	elif mode == "failed":
		await runtime.execute_move_card(other, GameZone.e.HAND_PLAYER)
		modifications["svar_data"] = {"effect_type": "RedirectDamage", "parameters": {"Targets": [other]}}
	var replacement := _TrampleDamageReplacement.new(attacker, {"EventType": EffectType.Type.DEAL_DAMAGE}, modifications)
	replacement.target = blocker
	replacement.mode = mode
	if mode == "redirect":
		var redirect_result: OperationResult = await EffectFactory.execute_effect(EffectType.Type.REDIRECT_DAMAGE,
				{"Targets": [blocker], "Duration": "EndOfTurn"}, other, runtime)
		if not assert_test_true(redirect_result.success, "Synthetic redirect effect must be installed"):
			return false
	else:
		runtime.replacements.register_replacement_effect(replacement)
	await runtime.combat.resolve_zone(GameZone.combat_zone_for(0, side))
	var expected: int = 3
	if mode in ["prevent", "substitute", "failed", "zero", "reduce", "redirect", "location_prevent"]:
		expected = 0
	elif mode in ["increase", "location_reduce"]:
		expected = 1 if mode == "location_reduce" else 2
	elif mode == "location_increase":
		expected = 4
	var label: String = "side=%s mode=%s" % [side, mode]
	if not assert_test_equal(_trample_location_life(runtime, side), 10 - expected,
			"Replacement must govern actual overflow: " + label):
		return false
	if not assert_test_equal(runtime.data.fight_result(0), (1 if side else -1) if expected > 0 else 0,
			"Combat outcome must count only applied location damage: " + label):
		return false
	if mode == "redirect":
		return assert_test_equal([blocker.damage, other.damage], [0, 5],
				"Redirected damage hits the new target but does not trample: " + label)
	if mode == "substitute":
		var port: _RuntimePresentation = runtime.presentation
		var substitutions: int = 0
		for record: Dictionary in port.records:
			if record.get("event_type") == EffectType.Type.ADD_GOLD and record.get("source") == attacker and record.get("success", false):
				substitutions += 1
		if not assert_test_equal(substitutions, 1, "The substitute effect must actually resolve: " + label):
			return false
	if mode in ["prevent", "substitute", "failed", "zero"]:
		return assert_test_equal(blocker.damage, 0, "Original hit must not damage the blocker: " + label)
	return true

func test_trample_failed_hit_does_not_spill() -> bool:
	for side: bool in [true, false]:
		var runtime := MatchRuntime.new(_RuntimePresentation.new())
		var passed: bool = await _check_trample_failed_hit(runtime, side)
		runtime.shutdown()
		if not passed:
			return false
	return true

func _check_trample_failed_hit(runtime: MatchRuntime, side: bool) -> bool:
	var attacker: CardData = _trample_creature(runtime, side, 5, 20, ["Trample"])
	var blocker: CardData = _trample_creature(runtime, not side, 0, 2)
	var invalid_target: CardData = _runtime_creature(runtime, "Synthetic off-board target", GameZone.e.HAND_PLAYER, not side, 10)
	var replacement := _TrampleDamageReplacement.new(attacker, {"EventType": EffectType.Type.DEAL_DAMAGE},
		{"svar_data": {"effect_type": "RedirectDamage", "parameters": {"Targets": [invalid_target]}}})
	replacement.target = blocker
	replacement.mode = "failed"
	runtime.replacements.register_replacement_effect(replacement)
	var hit := Effect.GameEventScript.new(EffectType.Type.DEAL_DAMAGE,
		{"Targets": [blocker], "NumDamage": 5, "Cause": "Combat"}, attacker)
	await runtime.event_resolver.resolve(hit, runtime)
	if not assert_test_equal(hit.result.status, OperationResult.Status.FAILED, "Off-board redirect replacement must actually fail"):
		return false
	await runtime.combat._resolver._resolve_trample(hit, blocker, side, 0)
	return assert_test_equal([blocker.damage, _trample_location_life(runtime, side)], [0, 10],
			"A failed original hit cannot spill damage")

func test_trample_strike_and_damage_triggers() -> bool:
	for side: bool in [true, false]:
		var runtime := MatchRuntime.new(_RuntimePresentation.new())
		var passed: bool = await _check_trample_triggers(runtime, side)
		runtime.shutdown()
		if not passed:
			return false
	return true

func _check_trample_triggers(runtime: MatchRuntime, side: bool) -> bool:
	var attacker_template: CardData = CardLoaderAL.parse_card_data(
		"Name:Synthetic strike trigger\nTypes:Creature\nPower:5\nToughness:20\nK:Trample\n" +
		"T:Mode$ Strikes | ValidCard$ Card.Self | ExhaustsOnUse$ False | Execute$ Gain\n" +
		"SVar:Gain$ AddGold | Amount$ 1")
	var blocker_template: CardData = CardLoaderAL.parse_card_data(
		"Name:Synthetic damage trigger\nTypes:Creature\nPower:0\nToughness:2\n" +
		"T:Mode$ DamageTaken | ValidCard$ Card.Self | ExhaustsOnUse$ False | Execute$ Gain\n" +
		"SVar:Gain$ AddGold | Amount$ 1")
	var attacker: CardData = runtime.createCardData(attacker_template, GameZone.combat_zone_for(0, side), side)
	var blocker: CardData = runtime.createCardData(blocker_template, GameZone.combat_zone_for(0, not side), not side)
	var hits: Array = []
	runtime.damage_dealt.connect(func(card: CardData, context: Dictionary) -> void:
		hits.append([card, context.get("source"), context.get("actual_amount")]))
	await runtime.combat.resolve_zone(GameZone.combat_zone_for(0, side))
	var port: _RuntimePresentation = runtime.presentation
	var trigger_sources: Array[CardData] = []
	for record: Dictionary in port.records:
		if record.get("event_type") == EffectType.Type.ADD_GOLD:
			trigger_sources.append(record.get("source"))
	if not assert_test_equal([trigger_sources.count(attacker), trigger_sources.count(blocker)], [1, 1],
			"One strike and one creature hit must each resolve their synthetic trigger once"):
		return false
	if not assert_test_equal(hits, [[blocker, attacker, 5]], "Overflow must not emit a second creature damage trigger"):
		return false
	return assert_test_equal(_trample_location_life(runtime, side), 7, "Triggered abilities must not suppress overflow")

func test_trample_defender_counterstrike_both_directions() -> bool:
	for side: bool in [true, false]:
		var runtime := MatchRuntime.new(_RuntimePresentation.new())
		var passed: bool = await _check_trample_defender(runtime, side)
		runtime.shutdown()
		if not passed:
			return false
	return true

func _check_trample_defender(runtime: MatchRuntime, side: bool) -> bool:
	var attacker: CardData = _trample_creature(runtime, side, 5, 3, ["Trample"])
	var defender: CardData = _trample_creature(runtime, not side, 6, 2, ["Trample"])
	var replacement := DefenderReplacementEffect.new(defender, {"EventType": EffectType.Type.CREATURE_ATTACK}, {})
	runtime.replacements.register_replacement_effect(replacement)
	var strikes: Array[CardData] = []
	runtime.strike.connect(func(card: CardData) -> void: strikes.append(card))
	# Exercise the unblocked-attack path directly: both cards are in their combat rows,
	# but the defender intercepts from a different column.
	await runtime.combat._resolver._resolve_strike(attacker, [], side, 0)
	if not assert_test_equal([attacker.damage, defender.damage], [6, 5], "Defender and attacker exchange full hits"):
		return false
	if not assert_test_equal([_trample_location_life(runtime, side), _trample_location_life(runtime, not side)], [7, 7],
			"Both the attack and Defender counterstrike trample to the opposing side"):
		return false
	return assert_test_equal(strikes, [attacker, defender], "Each combatant emits exactly one STRIKE during interception")

func test_trample_capture_and_fight_result() -> bool:
	for side: bool in [true, false]:
		var runtime := MatchRuntime.new(_RuntimePresentation.new())
		var passed: bool = await _check_trample_capture(runtime, side)
		runtime.shutdown()
		if not passed:
			return false
	return true

func _check_trample_capture(runtime: MatchRuntime, side: bool) -> bool:
	var location: CombatLocationData = runtime.data.get_combat_location(0)
	if side:
		location.opponent_life.value = 2
	else:
		location.player_life.value = 2
	var revision: int = location.reset_revision
	var attacker: CardData = _trample_creature(runtime, side, 5, 20, ["Trample"])
	_trample_creature(runtime, not side, 0, 2)
	var strikes: Array[CardData] = []
	runtime.strike.connect(func(card: CardData) -> void: strikes.append(card))
	await runtime.combat.resolve_zone(GameZone.combat_zone_for(0, side))
	if not assert_test_equal(runtime.data.fight_result(0), 1 if side else -1, "Lethal overflow counts for the fight before capture cleanup"):
		return false
	if not assert_test_equal(location.reset_revision, revision + 1, "Lethal overflow captures exactly once after combat"):
		return false
	if not assert_test_equal([location.player_life.value, location.opponent_life.value], [10, 10], "Capture resets both location life totals"):
		return false
	return assert_test_equal(strikes.count(attacker), 1, "Capture must not duplicate the attacker's STRIKE")

func _wrath_of_above_template() -> CardData:
	return get_test_card_template("Wrath of Above")

func _necromancers_hand_template() -> CardData:
	return get_test_card_template("Necromancer's Hand")

func _graveyard_template() -> CardData:
	return get_test_card_template("Graveyard")

func _ritualist_template() -> CardData:
	return get_test_card_template("Grave powered Ritualist")

func _grave_count_stats_fixture() -> CardData:
	return CardLoaderAL.parse_card_data(
		"Name:Grave powered Ritualist\nManaCost:5\nPower:0\nToughness:0\nTypes:Creature Human Ritualist\n" +
		"S:AB$ SetBaseStats | Zone$ Graveyard.Controller | CountValid$ Creature")

func _graveyards_in_play(runtime: MatchRuntime) -> Array[CardData]:
	var result: Array[CardData] = []
	for card: CardData in runtime.data.get_cards_in_play():
		if card.cardName == "Graveyard":
			result.append(card)
	return result

func _cast_necromancers_hand(runtime: MatchRuntime) -> CardData:
	var template: CardData = _necromancers_hand_template()
	runtime.data.encounter_deck_list.general_deck = DeckList.new([template])
	_set_lieutenant_budgets(runtime, [0, 0, 0])
	await runtime.opponent_ai.execute_main_phase()
	for location: CombatLocationData in runtime.data.combatLocationDatas:
		for lingering: CardData in location.lingering_effects:
			if lingering.cardName == "Necromancer's Hand":
				return lingering
	return null

func _for_those_who_come_after_template() -> CardData:
	return get_test_card_template("For those who come after")

func _cast_for_those_who_come_after(runtime: MatchRuntime, destination: GameZone.e,
		spell_owner_is_player: bool = true) -> CardData:
	var spell: CardData = runtime.createCardData(
		_for_those_who_come_after_template(), GameZone.e.HAND_PLAYER, true)
	if not assert_test_not_null(spell, "A fresh test-owned spell must enter the player's hand"):
		return null
	spell.playerOwned = spell_owner_is_player
	# Casting authority follows control, not ownership. Keep the player as
	# caster while the card itself belongs to the opponent.
	spell.playerControlled = true
	var cast: bool = await runtime.tryPlayCard(spell, destination)
	if not assert_test_true(cast, "For those who come after must cast at the chosen location"):
		return null
	return spell

func _kill_for_those_who_come_after(runtime: MatchRuntime, victim: CardData) -> bool:
	var graveyard: GameZone.e = GameZone.e.GRAVEYARD_PLAYER if victim.playerOwned \
		else GameZone.e.GRAVEYARD_OPPONENT
	return await runtime.execute_move_card(victim, graveyard, victim.current_zone, -1, "Death")

func _punglynd_children_at(runtime: MatchRuntime, location_index: int) -> Array[CardData]:
	var children: Array[CardData] = []
	for zone: GameZone.e in GameZone.zones_at_location(location_index):
		for card: CardData in runtime.data.get_cards_in_zone(zone):
			if card.cardName == "Punglynd Child":
				children.append(card)
	return children

func _make_test_punglynd_child(runtime: MatchRuntime, location_index: int,
		player_controlled: bool, is_token: bool, grown: bool = false) -> CardData:
	var template: CardData = get_test_card_template("Punglynd Child")
	var child: CardData = runtime.createCardData(template,
		GameZone.camp_zone_for(location_index, player_controlled), player_controlled)
	if child:
		child.isToken = is_token
		if grown:
			child.addSubtype("Grown-up")
	return child

func test_for_those_who_come_after_death_triggers_stack_and_expire_without_scene() -> bool:
	var runtime := MatchRuntime.new(_RuntimePresentation.new())
	runtime.data.player_gold.value = 10
	var first: CardData = await _cast_for_those_who_come_after(
		runtime, GameZone.e.LOCATION_1_PLAYER_CAMP)
	var second: CardData = await _cast_for_those_who_come_after(
		runtime, GameZone.e.LOCATION_1_PLAYER_CAMP)
	if not assert_test_true(first != null and second != null,
			"Both copies must cast successfully at the same location"):
		runtime.shutdown()
		return false
	var location: CombatLocationData = runtime.data.get_combat_location(0)
	if not assert_test_equal(location.lingering_effects.size(), 2,
			"Each cast installs its own visible, repeatable death effect"):
		runtime.shutdown()
		return false
	var player_victim: CardData = _runtime_creature(runtime, "Player death",
		GameZone.e.LOCATION_1_PLAYER_CAMP, true, 1)
	var opponent_victim: CardData = _runtime_creature(runtime, "Opponent death",
		GameZone.e.LOCATION_1_OPPONENT_CAMP, false, 1)
	var other_location_victim: CardData = _runtime_creature(runtime, "Other location death",
		GameZone.e.LOCATION_2_PLAYER_CAMP, true, 1)
	if not await _kill_for_those_who_come_after(runtime, player_victim):
		runtime.shutdown()
		return false
	if not await _kill_for_those_who_come_after(runtime, opponent_victim):
		runtime.shutdown()
		return false
	if not await _kill_for_those_who_come_after(runtime, other_location_victim):
		runtime.shutdown()
		return false
	var children: Array[CardData] = _punglynd_children_at(runtime, 0)
	if not assert_test_equal(children.size(), 4,
			"Two spell copies must each create a Child after either side's death, but ignore another location"):
		runtime.shutdown()
		return false
	for child: CardData in children:
		if not assert_test_true(child.isToken and child.playerControlled and child.playerOwned,
				"Death triggers create caster-controlled, caster-owned Punglynd Child tokens"):
			runtime.shutdown()
			return false
	await runtime.turns.trigger_phase("EndOfTurn")
	if not assert_test_true(location.lingering_effects.is_empty(),
			"The displayed repeated death effect must expire at end of turn"):
		runtime.shutdown()
		return false
	var after_expiry: CardData = _runtime_creature(runtime, "Death after expiry",
		GameZone.e.LOCATION_1_PLAYER_CAMP, true, 1)
	if not await _kill_for_those_who_come_after(runtime, after_expiry):
		runtime.shutdown()
		return false
	var passed: bool = assert_test_equal(_punglynd_children_at(runtime, 0).size(), 4,
		"Deaths after end-of-turn cleanup must not create additional tokens")
	runtime.shutdown()
	return passed

func test_for_those_who_come_after_end_turn_grows_only_eligible_children_without_scene() -> bool:
	var runtime := MatchRuntime.new(_RuntimePresentation.new())
	for index: int in [1, 2]:
		_runtime_creature(runtime, "Pre-cast winning fighter",
			GameZone.combat_zone_for(index, true), true, 2)
		await runtime.combat.resolve_zone(GameZone.combat_zone_for(index, true))
	if not assert_test_equal(runtime.data.fights_won_this_turn(true), 2,
			"Two combats are won before the spell is cast"):
		runtime.shutdown()
		return false
	runtime.data.player_gold.value = 10
	var spell: CardData = await _cast_for_those_who_come_after(
		runtime, GameZone.e.LOCATION_1_PLAYER_CAMP)
	if not assert_test_not_null(spell, "The spell must cast after the combat wins"):
		runtime.shutdown()
		return false
	var eligible: Array[CardData] = []
	for index: int in range(3):
		eligible.append(_make_test_punglynd_child(runtime, 0, true, true))
	var already_grown: CardData = _make_test_punglynd_child(runtime, 0, true, true, true)
	var enemy_token: CardData = _make_test_punglynd_child(runtime, 0, false, true)
	var elsewhere: CardData = _make_test_punglynd_child(runtime, 1, true, true)
	var non_token: CardData = _make_test_punglynd_child(runtime, 0, true, false)
	for candidate: CardData in [already_grown, enemy_token, elsewhere, non_token]:
		if not assert_test_not_null(candidate, "Every excluded filter candidate must be created"):
			runtime.shutdown()
			return false
	await runtime.turns.trigger_phase("EndOfTurn")
	var grown_eligible: int = 0
	for child: CardData in eligible:
		if child.hasSubtype("Grown-up"):
			grown_eligible += 1
	if not assert_test_equal(grown_eligible, 2,
			"Two wins earned before casting randomly grow exactly two of three eligible tokens"):
		runtime.shutdown()
		return false
	if not assert_test_true(already_grown.hasSubtype("Grown-up")
			and not enemy_token.hasSubtype("Grown-up")
			and not elsewhere.hasSubtype("Grown-up")
			and not non_token.hasSubtype("Grown-up"),
			"The one-shot effect excludes grown, enemy-controlled, other-location, and non-token children"):
		runtime.shutdown()
		return false
	var grown_on_source: int = 0
	for child: CardData in _punglynd_children_at(runtime, 0):
		if child.isToken and child.playerControlled and child.hasSubtype("Grown-up"):
			grown_on_source += 1
	var passed: bool = assert_test_equal(grown_on_source, 3,
		"Only two previously eligible tokens plus the already-grown token are grown at the source location")
	runtime.shutdown()
	return passed

func test_for_those_who_come_after_delayed_effects_survive_capture_without_scene() -> bool:
	var runtime := MatchRuntime.new(_RuntimePresentation.new())
	_runtime_creature(runtime, "Earlier winning fighter", GameZone.e.COMBAT_PLAYER_3, true, 2)
	await runtime.combat.resolve_zone(GameZone.e.COMBAT_PLAYER_3)
	if not assert_test_equal(runtime.data.fights_won_this_turn(true), 1,
			"A fight is won before casting and must remain counted"):
		runtime.shutdown()
		return false
	runtime.data.player_gold.value = 10
	var spell: CardData = await _cast_for_those_who_come_after(
		runtime, GameZone.e.LOCATION_1_PLAYER_CAMP, false)
	if not assert_test_not_null(spell, "The delayed effects must be created before capture"):
		runtime.shutdown()
		return false
	if not assert_test_false(spell.playerOwned,
			"The spell's card owner must differ from its player caster/controller"):
		runtime.shutdown()
		return false
	var location: CombatLocationData = runtime.data.get_combat_location(0)
	var repeated_effects: Array[CardData] = location.lingering_effects.duplicate()
	if not assert_test_equal([repeated_effects.size(), runtime.orphaned_abilities.size()],
			[1, 2], "The visible repeat effect and invisible one-shot effect must both be registered"):
		runtime.shutdown()
		return false
	await runtime.outcomes.capture(0, true)
	if not assert_test_equal(location.lingering_effects, repeated_effects,
			"Capture retains the default lingering display for For those who come after"):
		runtime.shutdown()
		return false
	if not assert_test_equal(runtime.orphaned_abilities.size(), 2,
			"Capture must not unregister either delayed ability"):
		runtime.shutdown()
		return false
	var graveyard_zone: GameZone.e = spell.current_zone
	if not assert_test_true(graveyard_zone in [
			GameZone.e.GRAVEYARD_PLAYER, GameZone.e.GRAVEYARD_OPPONENT],
			"The original spell must be in a graveyard before leaving it"):
		runtime.shutdown()
		return false
	var exile_zone: GameZone.e = GameZone.e.EXILE_PLAYER \
		if graveyard_zone == GameZone.e.GRAVEYARD_PLAYER else GameZone.e.EXILE_OPPONENT
	if not await runtime.execute_move_card(spell, exile_zone, graveyard_zone, -1, "Move"):
		runtime.shutdown()
		return false
	if not assert_test_equal(spell.current_zone, exile_zone,
			"The original card must leave its graveyard before the delayed end-of-turn effect"):
		runtime.shutdown()
		return false
	var post_capture_victim: CardData = _runtime_creature(runtime, "Post-capture death",
		GameZone.e.LOCATION_1_OPPONENT_CAMP, false, 1)
	if not await _kill_for_those_who_come_after(runtime, post_capture_victim):
		runtime.shutdown()
		return false
	var generated: Array[CardData] = _punglynd_children_at(runtime, 0)
	var extra: CardData = _make_test_punglynd_child(runtime, 0, true, true)
	if not assert_test_true(generated.size() == 1 and extra != null,
			"The captured location's repeated effect still creates tokens, which remain there until end of turn"):
		runtime.shutdown()
		return false
	if not assert_test_true(generated[0].playerControlled and generated[0].playerOwned,
			"The repeated effect remains under its caster's control despite the spell's different owner"):
		runtime.shutdown()
		return false
	await runtime.turns.trigger_phase("EndOfTurn")
	var grown_count: int = 0
	for child: CardData in [generated[0], extra]:
		if child.hasSubtype("Grown-up"):
			grown_count += 1
	if not assert_test_equal(grown_count, 1,
			"The surviving end-of-turn effect uses the player's pre-cast win at the captured location"):
		runtime.shutdown()
		return false
	if not assert_test_true(location.lingering_effects.is_empty()
			and runtime.orphaned_abilities.is_empty(),
			"Both delayed effects expire after their end-of-turn work completes"):
		runtime.shutdown()
		return false
	var later_victim: CardData = _runtime_creature(runtime, "Post-expiry death",
		GameZone.e.LOCATION_1_PLAYER_CAMP, true, 1)
	if not await _kill_for_those_who_come_after(runtime, later_victim):
		runtime.shutdown()
		return false
	var passed: bool = assert_test_equal(_punglynd_children_at(runtime, 0).size(), 2,
		"The repeated trigger cannot create tokens after its captured effect expires")
	runtime.shutdown()
	return passed

func _general_spell_template(card_name: String, cost: int) -> CardData:
	var template := CardData.new()
	template.cardName = card_name
	template.addType(CardData.CardType.SPELL)
	template.goldCost = cost
	return template

func _set_lieutenant_budgets(runtime: MatchRuntime, budgets: Array) -> void:
	for index: int in range(mini(budgets.size(), runtime.data.lieutenant_datas.size())):
		runtime.data.lieutenant_datas[index].gold.setValue(int(budgets[index]))

func _opponent_cards_at_location(runtime: MatchRuntime, location_index: int) -> Array[CardData]:
	var cards: Array[CardData] = []
	for zone: GameZone.e in GameZone.zones_at_location(location_index):
		for card: CardData in runtime.data.get_cards_in_zone(zone):
			cards.append(card)
	return cards

func _runtime_damage_spell(runtime: MatchRuntime) -> CardData:
	var template := CardData.new()
	template.cardName = "Runtime damage"
	template.addType(CardData.CardType.SPELL)
	template.goldCost = 1
	template.spell_effects = [{"effect_type": EffectType.Type.DEAL_DAMAGE,
		"effect_parameters": {"ValidTargets": "Creature+Card.OppCtrl", "NumDamage": 2}}]
	return runtime.createCardData(template, GameZone.e.HAND_PLAYER, true)

func _runtime_player_action(kind: PlayerCommand.Kind, card: CardData = null, destination: GameZone.e = GameZone.e.UNKNOWN) -> PlayerCommand:
	var command := PlayerCommand.new()
	command.kind = kind
	command.card = card
	command.destination = destination
	if card:
		command.source_zone = card.current_zone
		command.source_revision = card.zone_revision
	return command

func test_match_runtime_player_actions_without_scene() -> bool:
	var runtime := MatchRuntime.new(_RuntimePresentation.new())
	var card: CardData = _runtime_creature(runtime, "Runtime player", GameZone.e.HAND_PLAYER, true, 5, 1)
	var play: PlayerCommand = _runtime_player_action(PlayerCommand.Kind.PLAY, card, GameZone.e.LOCATION_2_PLAYER_CAMP)
	if not assert_test_true(await runtime.player_actions.execute(play), "A player play must pay and resolve without a Game scene"):
		return false
	if not assert_test_equal([card.current_zone, runtime.data.player_gold.value], [GameZone.e.LOCATION_2_PLAYER_CAMP, 2], "Player play must use the requested location and its match's gold"):
		return false
	var advance: PlayerCommand = _runtime_player_action(PlayerCommand.Kind.ADVANCE, card, GameZone.e.COMBAT_PLAYER_2)
	if not assert_test_true(await runtime.player_actions.execute(advance), "Manual advance must execute entirely in the runtime"):
		return false
	if not assert_test_true(card.hasAttackedThisTurn, "Advance must mark attack tracking"):
		return false
	var retreat: PlayerCommand = _runtime_player_action(PlayerCommand.Kind.RETREAT, card, GameZone.e.LOCATION_2_PLAYER_CAMP)
	if not assert_test_true(await runtime.player_actions.execute(retreat), "A fighter must be able to retreat immediately after advancing"):
		return false
	if not assert_test_equal(card.current_zone, GameZone.e.LOCATION_2_PLAYER_CAMP, "Retreat must return the card to Camp"):
		return false
	var ability := ActivatedAbility.new(card, EffectType.Type.ADD_GOLD)
	ability.effect_parameters = {"Amount": 2}
	card.activated_abilities.append(ability)
	var activation: PlayerCommand = _runtime_player_action(PlayerCommand.Kind.ACTIVATE, card)
	activation.ability = ability
	if not assert_test_true(await runtime.player_actions.execute(activation), "The shared executor must dispatch activated abilities"):
		return false
	if not assert_test_equal(runtime.data.player_gold.value, 4, "Activation must apply once to this match"):
		return false
	var channel_card: CardData = _runtime_creature(runtime, "Runtime channel", GameZone.e.HAND_PLAYER, true)
	var channel: PlayerCommand = _runtime_player_action(PlayerCommand.Kind.CHANNEL, channel_card)
	if not assert_test_true(await runtime.player_actions.execute(channel), "The shared executor must dispatch channeling"):
		return false
	if not assert_test_equal(channel_card.current_zone, GameZone.e.UNKNOWN, "Channeling must consume the model without any card view"):
		return false
	runtime.shutdown()
	return true

func test_match_runtime_player_action_revalidation_without_scene() -> bool:
	var runtime := MatchRuntime.new(_RuntimePresentation.new())
	var other := MatchRuntime.new(_RuntimePresentation.new())
	var card: CardData = _runtime_creature(runtime, "Runtime movable", GameZone.e.LOCATION_1_PLAYER_CAMP, true)
	var advance: PlayerCommand = _runtime_player_action(PlayerCommand.Kind.ADVANCE, card, GameZone.e.COMBAT_PLAYER_1)
	if not assert_test_false(await other.player_actions.execute(advance), "A card from another match must never pass action validation"):
		return false
	card.playerControlled = false
	if not assert_test_false(await runtime.player_actions.execute(advance), "Losing control must invalidate a pending player action"):
		return false
	card.playerControlled = true
	var lock: PlayerControlLock.Lock = runtime.playerControlLock.addLock()
	var locked_result: bool = await runtime.player_actions.execute(advance)
	runtime.playerControlLock.removeLock(lock)
	if not assert_test_false(locked_result, "Runtime actions must respect gameplay locks without a scene queue"):
		return false
	if not assert_test_false(card.hasAttackedThisTurn, "Rejected movement must not change turn tracking"):
		return false
	runtime.data.add_card_to_zone(card, GameZone.e.LOCATION_2_PLAYER_CAMP)
	if not assert_test_equal(runtime.player_actions.validate(advance), "Card moved", "The model gateway must revalidate the captured source revision"):
		return false
	var illegal: PlayerCommand = _runtime_player_action(PlayerCommand.Kind.ADVANCE, card, GameZone.e.COMBAT_OPPONENT_2)
	if not assert_test_false(await runtime.player_actions.execute(illegal), "Manual movement cannot enter an enemy zone"):
		return false
	runtime.shutdown()
	var fresh: PlayerCommand = _runtime_player_action(PlayerCommand.Kind.ADVANCE, card, GameZone.e.COMBAT_PLAYER_2)
	if not assert_test_false(await runtime.player_actions.execute(fresh), "Shutdown must close the scene-free player gateway"):
		return false
	other.shutdown()
	return assert_test_equal(card.current_zone, GameZone.e.LOCATION_2_PLAYER_CAMP, "All rejected actions must leave the model in place")

func test_match_runtime_combat_and_turn_actions_without_scene() -> bool:
	var runtime := MatchRuntime.new(_RuntimePresentation.new())
	var enemy: CardData = _runtime_creature(runtime, "Runtime defender", GameZone.e.LOCATION_1_OPPONENT_CAMP, false, 1)
	var start: PlayerCommand = _runtime_player_action(PlayerCommand.Kind.START_COMBAT, null, GameZone.e.COMBAT_PLAYER_1)
	var resolve: PlayerCommand = _runtime_player_action(PlayerCommand.Kind.RESOLVE_COMBAT, null, GameZone.e.COMBAT_PLAYER_1)
	if not assert_test_false(await runtime.player_actions.execute(resolve), "The action gateway must reject resolution before combat starts"):
		return false
	if not assert_test_true(await runtime.player_actions.execute(start), "Combat start must work without CombatZone views"):
		return false
	if not assert_test_equal(enemy.current_zone, GameZone.e.COMBAT_OPPONENT_1, "Starting combat must deploy the opponent's Camp"):
		return false
	if not assert_test_false(await runtime.player_actions.execute(start), "An already-started location must reject another start"):
		return false
	if not assert_test_true(await runtime.player_actions.execute(resolve), "Combat resolution must work without the scene facade"):
		return false
	if not assert_test_true(runtime.data.get_combat_location(0).isCombatResolved.value, "The player action must use completion-marking combat, not raw mechanics"):
		return false
	if not assert_test_false(await runtime.player_actions.execute(resolve), "A completed location must reject duplicate resolution"):
		return false
	var end_turn: PlayerCommand = _runtime_player_action(PlayerCommand.Kind.END_TURN)
	if not assert_test_true(await runtime.player_actions.execute(end_turn), "End turn must execute from the scene-free gateway"):
		return false
	if not assert_test_equal(runtime.data.current_turn.value, 2, "End turn must advance the model exactly once"):
		return false
	runtime.shutdown()
	return true

func test_match_runtime_concurrent_selection_isolation() -> bool:
	var first_port := _RuntimePresentation.new()
	var second_port := _RuntimePresentation.new()
	first_port.suspended = true
	second_port.suspended = true
	var first := MatchRuntime.new(first_port)
	var second := MatchRuntime.new(second_port)
	var first_card: CardData = _runtime_creature(first, "First choice", GameZone.e.LOCATION_1_PLAYER_CAMP, true)
	var second_card: CardData = _runtime_creature(second, "Second choice", GameZone.e.LOCATION_2_PLAYER_CAMP, true)
	var first_request: SelectionRequest = SelectionRequest.new().with_pool([first_card]).optional().with_source_card(first_card)
	var second_request: SelectionRequest = SelectionRequest.new().with_pool([second_card]).optional().with_source_card(second_card)
	var first_results: Array = []
	var second_results: Array = []
	_runtime_select_and_record(first, first_request, first_results)
	_runtime_select_and_record(second, second_request, second_results)
	if not assert_test_true(first.interactions.is_busy() and second.interactions.is_busy(), "Two matches must be able to await independent prompts simultaneously"):
		return false
	if not assert_test_true(first_port.request_seen == first_request and second_port.request_seen == second_request, "Interleaved requests must not overwrite each other's pool or source"):
		return false
	first.shutdown()
	if not assert_test_equal(first_results, [null], "Shutting down the first match must cancel only its own prompt"):
		return false
	if not assert_test_true(second_results.is_empty() and second_port.visible and second.interactions.is_busy(), "The other match must retain its live request and presentation"):
		return false
	second_port.selected_cards = [second_card]
	second_port.response.emit(0)
	if not assert_test_equal(second_results, [[second_card]], "The remaining prompt must resolve its own chosen card"):
		return false
	second.shutdown()
	return true

func _runtime_select_and_record(runtime: MatchRuntime, request: SelectionRequest, results: Array) -> void:
	results.append(await runtime.select_cards(request))

func test_game_event_facade_preserves_runtime_cancellation_contract() -> bool:
	var facade := Game.new()
	facade.runtime.presentation = _RuntimePresentation.new()
	var card := CardData.new()
	var notices: Array[CardData] = []
	facade.spell_cast.connect(func(source: CardData) -> void: notices.append(source))
	await facade.emit_game_event(TriggeredAbility.GameEventType.SPELL_CAST, card)
	await facade.runtime.emit_game_event(TriggeredAbility.GameEventType.SPELL_CAST, card)
	var before_shutdown: Array[CardData] = notices.duplicate()
	facade.runtime.shutdown()
	await facade.emit_game_event(TriggeredAbility.GameEventType.SPELL_CAST, card)
	await facade.runtime.emit_game_event(TriggeredAbility.GameEventType.SPELL_CAST, card)
	facade.free()
	if not assert_test_equal(before_shutdown, [card, card], "Facade and runtime events must reach the same signal listeners"):
		return false
	return assert_test_equal(notices, before_shutdown, "Both event entry points must stop dispatching after shutdown")

func test_match_runtime_casting_spells_triggers_and_death_without_scene() -> bool:
	var port := _RuntimePresentation.new()
	var runtime := MatchRuntime.new(port)
	var creature: CardData = _runtime_creature(runtime, "Runtime entrant", GameZone.e.HAND_PLAYER, true, 3, 1)
	var enter := TriggeredAbility.new(creature, TriggeredAbility.GameEventType.CARD_ENTERED_PLAY, EffectType.Type.ADD_GOLD)
	enter.trigger_conditions[TriggeredAbility.TriggerCondition.VALID_CARD] = "Card.Self"
	enter.effect_parameters = {"Amount": 2}
	creature.triggered_abilities.append(enter)
	enter.register_to_game(runtime)
	if not assert_test_true(await runtime.tryPlayCard(creature, GameZone.e.LOCATION_2_PLAYER_CAMP, MatchSelections.CardPlaySelections.new()), "Scene-free casting must pay and enter the requested Camp"):
		return false
	if not assert_test_equal([creature.current_zone, runtime.data.player_gold.value],
			[GameZone.e.LOCATION_2_PLAYER_CAMP, 4], "Entry triggers must resolve after the one-gold payment"):
		return false
	var target: CardData = _runtime_creature(runtime, "Runtime target", GameZone.e.LOCATION_2_OPPONENT_CAMP, false, 2)
	var spell: CardData = _runtime_damage_spell(runtime)
	var slots := MatchSelections.CardPlaySelections.new()
	slots.spell_targets = [null]
	if not assert_test_false(await runtime.tryPlayCard(spell, GameZone.e.UNKNOWN, slots), "Missing mandatory targets must reject before payment"):
		return false
	if not assert_test_equal([runtime.data.player_gold.value, target.damage, spell.current_zone],
			[4, 0, GameZone.e.HAND_PLAYER], "Invalid casting must not mutate gold, target, or spell zone"):
		return false
	slots.spell_targets = [target]
	if not assert_test_true(await runtime.tryPlayCard(spell, GameZone.e.UNKNOWN, slots), "Scene-free spell casting must resolve selected effects"):
		return false
	if not assert_test_equal([spell.current_zone, target.current_zone, runtime.data.player_gold.value],
			[GameZone.e.GRAVEYARD_PLAYER, GameZone.e.GRAVEYARD_OPPONENT, 3], "Spell cleanup and lethal state checks must finish without views"):
		return false
	if not assert_test_false(creature.has_method("get_card_object"), "Card models must not expose scene view lookups"):
		return false
	if not assert_test_true(port.records.any(func(record: Dictionary): return record.get("event_type") == EffectType.Type.DEAL_DAMAGE), "The headless port must receive actual damage records"):
		return false
	runtime.shutdown()
	return true

func test_match_runtime_combat_and_location_replacements_without_scene() -> bool:
	var runtime := MatchRuntime.new(_RuntimePresentation.new())
	var attacker: CardData = _runtime_creature(runtime, "Runtime attacker", GameZone.e.COMBAT_PLAYER_1, true, 3)
	var opponent: CardData = _runtime_creature(runtime, "Runtime opponent", GameZone.e.LOCATION_1_OPPONENT_CAMP, false, 2)
	await runtime.combat.start_zone(GameZone.e.COMBAT_PLAYER_1)
	if not assert_test_equal(opponent.current_zone, GameZone.e.COMBAT_OPPONENT_1, "The start step must deploy the opponent without resolving strikes"):
		return false
	if not assert_test_true(runtime.data.get_combat_location(0).isCombatStarted and opponent.damage == 0, "Combat start must remain a separate model step"):
		return false
	await runtime.combat.resolve_zone(GameZone.e.COMBAT_PLAYER_1)
	if not assert_test_equal([attacker.current_zone, opponent.current_zone, attacker.damage],
			[GameZone.e.LOCATION_1_PLAYER_CAMP, GameZone.e.GRAVEYARD_OPPONENT, 2], "Simultaneous strikes, death, and retreat must work scene-free"):
		return false
	var unblocked: CardData = _runtime_creature(runtime, "Runtime unblocked", GameZone.e.COMBAT_PLAYER_2, true, 4)
	var replacement := _CancelLocationDamageReplacement.new(unblocked, {"EventType": EffectType.Type.DEAL_DAMAGE}, {})
	runtime.replacements.register_replacement_effect(replacement)
	await runtime.combat.resolve_zone(GameZone.e.COMBAT_PLAYER_2)
	var location: CombatLocationData = runtime.data.get_combat_location(1)
	if not assert_test_equal(location.opponent_life.value, 10, "Unblocked location damage must still pass through replacements"):
		return false
	runtime.replacements.unregister_replacement_effect(replacement)
	location.isCombatResolved.value = false
	await runtime.execute_move_card(unblocked, GameZone.e.COMBAT_PLAYER_2)
	await runtime.combat.resolve_zone(GameZone.e.COMBAT_PLAYER_2)
	if not assert_test_equal(location.opponent_life.value, 6, "Without prevention, unblocked power must damage the indexed location"):
		return false
	await runtime.combat.resolve_zone(GameZone.e.COMBAT_PLAYER_2)
	if not assert_test_equal(location.opponent_life.value, 6, "Repeated completion must not deal location damage twice"):
		return false
	var defender: CardData = _runtime_creature(runtime, "Runtime camp defender", GameZone.e.LOCATION_3_PLAYER_CAMP, true, 10)
	var enemy: CardData = _runtime_creature(runtime, "Runtime enemy", GameZone.e.COMBAT_OPPONENT_3, false, 2)
	var defender_replacement := DefenderReplacementEffect.new(defender, {"EventType": EffectType.Type.CREATURE_ATTACK}, {})
	runtime.replacements.register_replacement_effect(defender_replacement)
	await runtime.combat.resolve_zone(GameZone.e.COMBAT_OPPONENT_3)
	if not assert_test_equal(runtime.data.get_combat_location(2).player_life.value, 8, "Defender must retain its combat-row requirement; a player Camp defender cannot intercept"):
		return false
	await runtime.execute_move_card(defender, GameZone.e.COMBAT_PLAYER_3)
	var attack_context: Dictionary = {"attacking_card": enemy, "location_index": 2}
	if not assert_test_true(defender_replacement.applies_to(EffectType.Type.CREATURE_ATTACK, attack_context, runtime), "A combat-row defender must intercept unblocked attacks at its own location"):
		return false
	attack_context["location_index"] = 1
	if not assert_test_false(defender_replacement.applies_to(EffectType.Type.CREATURE_ATTACK, attack_context, runtime), "Defender must not intercept another location"):
		return false
	runtime.shutdown()
	return true

func test_match_runtime_payment_and_replacement_isolation_without_scene() -> bool:
	var first := MatchRuntime.new(_RuntimePresentation.new())
	var second := MatchRuntime.new(_RuntimePresentation.new())
	first.data.player_gold.value = 10
	second.data.player_gold.value = 0
	var first_card: CardData = _runtime_creature(first, "First match", GameZone.e.HAND_PLAYER, true, 5, 3)
	var second_card: CardData = _runtime_creature(second, "Second match", GameZone.e.HAND_PLAYER, true, 5, 3)
	var played: bool = await first.tryPlayCard(first_card, GameZone.e.UNKNOWN, MatchSelections.CardPlaySelections.new())
	var rejected: bool = await second.tryPlayCard(second_card, GameZone.e.UNKNOWN, MatchSelections.CardPlaySelections.new())
	if not assert_test_true(played and not rejected, "Payment must use the explicitly selected runtime"):
		return false
	if not assert_test_equal([first.data.player_gold.value, second.data.player_gold.value], [7, 0], "Payment must never cross match boundaries"):
		return false
	var first_replacement := _CountingReplacementEffect.new(first_card, {"EventType": EffectType.Type.ADD_GOLD}, {})
	var second_replacement := _CountingReplacementEffect.new(second_card, {"EventType": EffectType.Type.ADD_GOLD}, {})
	first.replacements.register_replacement_effect(first_replacement)
	second.replacements.register_replacement_effect(second_replacement)
	await EffectFactory.execute_effect(EffectType.Type.ADD_GOLD, {"Amount": 1}, first_card, first)
	if not assert_test_equal([first_replacement.fire_count, second_replacement.fire_count], [1, 0], "Resolving one match must not invoke another match's replacements"):
		return false
	first.shutdown()
	if not assert_test_equal(second.replacements.get_effect_count(), 1, "Shutting down one match must not clear another match's registry"):
		return false
	await EffectFactory.execute_effect(EffectType.Type.ADD_GOLD, {"Amount": 1}, second_card, second)
	if not assert_test_equal([second_replacement.fire_count, second.data.player_gold.value], [1, 1], "The remaining match must remain playable after its neighbor shuts down"):
		return false
	second.shutdown()
	return true

func test_match_runtime_turn_and_ai_without_scene() -> bool:
	var runtime := MatchRuntime.new(_RuntimePresentation.new())
	var played_cards: Array[CardData] = []
	for lieutenant: LieutenantData in runtime.data.lieutenant_datas:
		var card: CardData = _runtime_creature(runtime, "Runtime " + lieutenant.role, lieutenant.deck_zone, false, 2, 1)
		card.lieutenant_role = lieutenant.role
		played_cards.append(card)
	var notices: Array[bool] = []
	runtime.opponent_turn_ended.connect(func(): notices.append(true))
	await runtime.turns.start_turn(true)
	for index: int in range(played_cards.size()):
		if not assert_test_equal(played_cards[index].current_zone, GameZone.camp_zone_for(index, false), "Each Lieutenant must draw its model hand and play to its assigned Camp without views"):
			return false
	if not assert_test_equal(notices, [true], "The runtime must publish completion after the entire opponent phase"):
		return false
	if not assert_test_false(runtime.playerControlLock.isLocked() or runtime.interactions.is_busy(), "The completed turn must release gameplay locks and sessions"):
		return false
	runtime.shutdown()
	return true

func test_location_budgets_accumulate_reset_by_capture_and_new_match() -> bool:
	var runtime := MatchRuntime.new(_RuntimePresentation.new())
	runtime.data.setOpponentGold()
	if not assert_test_equal(
			[runtime.data.lieutenant_datas[0].gold.getValue(), runtime.data.lieutenant_datas[1].gold.getValue(),
				runtime.data.lieutenant_datas[2].gold.getValue()],
			[2, 2, 2], "First-turn budgets use base plus the initial accumulated danger"):
		runtime.shutdown()
		return false
	if not assert_test_equal(
			[runtime.data.combatLocationDatas[0].accumulated_danger.value,
				runtime.data.combatLocationDatas[1].accumulated_danger.value,
				runtime.data.combatLocationDatas[2].accumulated_danger.value],
			[1, 1, 1], "Each location accumulates danger only after its current budget is calculated"):
		runtime.shutdown()
		return false

	var first_location: CombatLocationData = runtime.data.get_combat_location(0)
	var second_location: CombatLocationData = runtime.data.get_combat_location(1)
	var third_location: CombatLocationData = runtime.data.get_combat_location(2)
	first_location.base_danger.value = 2
	second_location.accumulated_danger.value = 3
	third_location.base_danger.value = 1
	third_location.accumulated_danger.value = 2
	runtime.data.setOpponentGold()
	if not assert_test_equal(
			[runtime.data.lieutenant_datas[0].gold.getValue(), runtime.data.lieutenant_datas[1].gold.getValue(),
				runtime.data.lieutenant_datas[2].gold.getValue()],
			[5, 5, 5], "Budgets are 2 plus each location's own base and accumulated danger"):
		runtime.shutdown()
		return false

	await runtime.outcomes.capture(0, true)
	await runtime.outcomes.capture(1, false)
	if not assert_test_equal(
			[first_location.base_danger.value, first_location.accumulated_danger.value,
				second_location.base_danger.value, second_location.accumulated_danger.value,
				third_location.base_danger.value, third_location.accumulated_danger.value],
			[3, 0, 0, 0, 1, 3],
			"Either side's capture resets only its location's accumulated danger; only player capture raises base danger"):
		runtime.shutdown()
		return false
	runtime.data.setOpponentGold()
	if not assert_test_equal(
			[runtime.data.lieutenant_datas[0].gold.getValue(), runtime.data.lieutenant_datas[1].gold.getValue(),
				runtime.data.lieutenant_datas[2].gold.getValue()],
			[5, 2, 6], "Post-capture budgets use the reset values and leave the third location independent"):
		runtime.shutdown()
		return false

	runtime.data.reset_game()
	if not assert_test_equal(
			[first_location.base_danger.value, first_location.accumulated_danger.value,
				second_location.base_danger.value, second_location.accumulated_danger.value,
				third_location.base_danger.value, third_location.accumulated_danger.value],
			[0, 0, 0, 0, 0, 0], "Resetting the match clears every location's danger history"):
		runtime.shutdown()
		return false
	runtime.data.setOpponentGold()
	if not assert_test_equal(
			[runtime.data.lieutenant_datas[0].gold.getValue(), runtime.data.lieutenant_datas[1].gold.getValue(),
				runtime.data.lieutenant_datas[2].gold.getValue()],
			[2, 2, 2], "A reset match starts all location budgets independently at base 2"):
		runtime.shutdown()
		return false
	runtime.shutdown()

	var fresh_runtime := MatchRuntime.new(_RuntimePresentation.new())
	fresh_runtime.data.setOpponentGold()
	var fresh_budgets: Array[int] = []
	for lieutenant: LieutenantData in fresh_runtime.data.lieutenant_datas:
		fresh_budgets.append(lieutenant.gold.getValue())
	if not assert_test_equal(fresh_budgets, [2, 2, 2], "A new match cannot inherit another runtime's danger or budget history"):
		fresh_runtime.shutdown()
		return false
	fresh_runtime.shutdown()
	return true

func test_general_budget_allocation_uses_shared_shortfall_rules() -> bool:
	var runtime := MatchRuntime.new(_RuntimePresentation.new())
	_set_lieutenant_budgets(runtime, [5, 4, 3])
	var allocation: Array[int] = runtime.opponent_ai._get_general_budget_allocation(3)
	if not assert_test_equal(allocation, [1, 1, 1], "A cost of three first draws one gold from each location"):
		runtime.shutdown()
		return false
	allocation = runtime.opponent_ai._get_general_budget_allocation(7)
	if not assert_test_equal(allocation, [4, 2, 1],
			"Shortfalls come from the largest remaining budget, with ties resolved in location order"):
		runtime.shutdown()
		return false
	if not assert_test_equal(runtime.opponent_ai._get_general_budget_allocation(13), [],
			"An allocation is empty when combined Lieutenant budgets cannot cover the full cost"):
		runtime.shutdown()
		return false
	if not assert_test_equal(runtime.opponent_ai._get_general_budget_allocation(0), [],
			"Zero-cost responses do not produce a payment allocation"):
		runtime.shutdown()
		return false
	var unassigned := CardData.new()
	unassigned.cardName = "Opponent without Lieutenant"
	unassigned.playerControlled = false
	var fallback_pool: SignalInt = runtime.data.get_gold_pool(unassigned)
	if not assert_test_true(fallback_pool == runtime.data.lieutenant_datas[0].gold,
			"Opponent cards without a Lieutenant use the leftmost budget"):
		runtime.shutdown()
		return false
	runtime.shutdown()
	return true

func test_location_count_casting_condition_uses_card_filters() -> bool:
	var runtime := MatchRuntime.new(_RuntimePresentation.new())
	var template: CardData = _wrath_of_above_template()
	runtime.data.get_combat_location(0).base_danger.value = 4
	for index: int in range(4):
		_runtime_creature(runtime, "Player creature %d" % index, GameZone.e.LOCATION_1_PLAYER_CAMP, true)
	if not assert_test_false(runtime.payment.canMeetCastingConditions(template, GameZone.e.COMBAT_OPPONENT_1),
			"Both separate casting conditions must be parsed and checked"):
		runtime.shutdown()
		return false
	runtime.data.get_combat_location(0).base_danger.value = 5
	if not assert_test_true(runtime.payment.canMeetCastingConditions(template, GameZone.e.COMBAT_OPPONENT_1),
			"Creature+YouCtrl counts matching player creatures at the destination"):
		runtime.shutdown()
		return false
	template.castingConditions = ["LocationCount>=1:Creature+OppCtrl"]
	_runtime_creature(runtime, "Other location", GameZone.e.LOCATION_2_OPPONENT_CAMP, false)
	if not assert_test_false(runtime.payment.canMeetCastingConditions(template, GameZone.e.COMBAT_OPPONENT_1),
			"The filter must not count matching cards in another location"):
		runtime.shutdown()
		return false
	_runtime_creature(runtime, "Opponent creature", GameZone.e.LOCATION_1_OPPONENT_CAMP, false)
	if not assert_test_true(runtime.payment.canMeetCastingConditions(template, GameZone.e.COMBAT_OPPONENT_1),
			"The same count supports opponent-controlled creatures"):
		runtime.shutdown()
		return false
	var relic_template := CardData.new()
	relic_template.cardName = "Location relic"
	relic_template.addType(CardData.CardType.RELIC)
	runtime.createCardData(relic_template, GameZone.e.LOCATION_1_PLAYER_CAMP, true)
	template.castingConditions = ["LocationCount>=1:Relic+YouCtrl"]
	if not assert_test_true(runtime.payment.canMeetCastingConditions(template, GameZone.e.COMBAT_OPPONENT_1),
			"Location counts also support non-creature permanents"):
		runtime.shutdown()
		return false
	runtime.shutdown()
	return true

func test_location_cast_conditions_match_destination_and_payment() -> bool:
	var runtime := MatchRuntime.new(_RuntimePresentation.new())
	var passed: bool = await _check_location_cast_conditions(runtime)
	runtime.shutdown()
	return passed

func _check_location_cast_conditions(runtime: MatchRuntime) -> bool:
	var template := CardData.new()
	template.cardName = "Location-conditioned creature"
	template.addType(CardData.CardType.CREATURE)
	template._power = 1
	template._toughness = 1
	template.goldCost = 2
	template.castingConditions = ["LocationDanger>=5"]
	template.additionalCosts = [{"cost_type": "CastDiscount", "amount": 1}]
	var card: CardData = runtime.createCardData(template, GameZone.e.HAND_PLAYER, true)
	_runtime_creature(runtime, "Occupied location", GameZone.e.LOCATION_1_PLAYER_CAMP, true)
	runtime.data.get_combat_location(0).base_danger.value = 5
	runtime.data.get_combat_location(1).base_danger.value = 4
	runtime.data.player_gold.value = 1
	if not assert_test_false(runtime.payment.canPayCard(card),
			"Conditions and affordability must hold at the same location"):
		return false
	var free_result: OperationResult = await runtime.casting.pay_and_play(
		card, MatchSelections.CardPlaySelections.new(), false, GameZone.e.LOCATION_2_PLAYER_CAMP)
	if not assert_test_false(free_result.success,
			"Free casts must still satisfy casting conditions"):
		return false
	if not assert_test_false(await runtime.tryPlayCard(card, GameZone.e.LOCATION_2_PLAYER_CAMP),
			"A paid cast must reject an ineligible location"):
		return false
	if not assert_test_equal([card.current_zone, runtime.data.player_gold.value], [GameZone.e.HAND_PLAYER, 1],
			"Rejected casts must neither move the card nor spend gold"):
		return false
	runtime.data.get_combat_location(1).base_danger.value = 5
	if not assert_test_true(runtime.payment.canPayCard(card)
			and not runtime.payment.canPayCardAtBaseCost(card),
			"An eligible discounted location makes the card castable without changing its base cost"):
		return false
	runtime.data.player_gold.value = 2
	if not assert_test_true(runtime.payment.canPayCardAtBaseCost(card),
			"Base-cost highlighting must recognize an eligible location"):
		return false
	runtime.data.player_gold.value = 1
	if not assert_test_true(await runtime.tryPlayCard(card, GameZone.e.LOCATION_2_PLAYER_CAMP),
			"The eligible and affordable cast must succeed"):
		return false
	return assert_test_equal([card.current_zone, runtime.data.player_gold.value],
		[GameZone.e.LOCATION_2_PLAYER_CAMP, 0], "The valid cast spends its discounted cost")

func test_created_lieutenant_card_uses_assigned_budget_and_location() -> bool:
	var runtime := MatchRuntime.new(_RuntimePresentation.new())
	var passed: bool = await _check_created_lieutenant_card(runtime)
	runtime.shutdown()
	return passed

func _check_created_lieutenant_card(runtime: MatchRuntime) -> bool:
	var template: CardData = _general_spell_template("Created control spell", 1)
	template.castingConditions = ["LocationDanger>=5"]
	runtime.data.get_combat_location(1).base_danger.value = 5
	_set_lieutenant_budgets(runtime, [0, 2, 0])
	var event := Effect.GameEventScript.new(EffectType.Type.CREATE_CARD, {
		"CardPool": [template], "NumCard": 1, "DestinationZone": GameZone.e.HAND_CONTROL,
		"eventOwner": Effect.GameEventScript.Owner.OPPONENT,
	}, null)
	await runtime.event_resolver.resolve(event, runtime)
	var hand: Array[CardData] = runtime.data.get_cards_in_zone(GameZone.e.HAND_CONTROL)
	if not assert_test_equal(hand.size(), 1, "The creation event must put a spell in the control hand"):
		return false
	var created: CardData = hand[0]
	if not assert_test_equal(created.lieutenant_role, "control",
			"A card created in a Lieutenant hand must use that Lieutenant's role"):
		return false
	await runtime.opponent_ai._execute_lieutenant_main_phase(runtime.data.lieutenant_datas[1])
	if not assert_test_equal([created.current_zone, runtime.data.lieutenant_datas[0].gold.value,
			runtime.data.lieutenant_datas[1].gold.value], [GameZone.e.GRAVEYARD_OPPONENT, 0, 1],
			"The spell must cast at the control location and spend the control budget"):
		return false
	var unassigned: CardData = runtime.createCardData(template, GameZone.e.HAND_CONTROL, false)
	runtime.data.lieutenant_datas[0].gold.value = 1
	await runtime.opponent_ai._execute_lieutenant_main_phase(runtime.data.lieutenant_datas[1])
	return assert_test_equal(unassigned.current_zone, GameZone.e.GRAVEYARD_OPPONENT,
		"The Lieutenant's destination must remain correct even for an unassigned card")

func test_general_payment_precedes_effect_resolution() -> bool:
	var runtime := MatchRuntime.new(_RuntimePresentation.new())
	var response: CardData = _general_spell_template("Gold response", 3)
	response.spell_effects = [{"effect_type": EffectType.Type.ADD_GOLD, "effect_parameters": {"Amount": 3}}]
	runtime.data.encounter_deck_list.general_deck = DeckList.new([response])
	_set_lieutenant_budgets(runtime, [1, 1, 1])
	var changes: Array[int] = []
	runtime.data.lieutenant_datas[0].gold.value_changed.connect(
		func(value: int, _old: int) -> void: changes.append(value))
	await runtime.opponent_ai._execute_general_responses()
	if not assert_test_equal(changes, [0, 3], "General payment must be committed before the spell gains gold"):
		runtime.shutdown()
		return false
	runtime.shutdown()
	return true

func _load_synthetic_encounter() -> EncounterDeckList:
	var definition: Dictionary = {
		"name": "Fixture encounter",
		"lieutenants": {
			"aggro": [{"card": "Opp3", "count": 1}],
			"control": [{"card": "Opp2", "count": 2}, {"card": "Grave powered Ritualist", "count": 1}],
			"combo": [{"card": "Grave powered Ritualist", "count": 1}, {"card": "Opp1", "count": 1}],
		},
		"general": {"name": "Fixture General", "cards": [
			{"card": "Graveyard", "count": 1},
			{"card": "Wrath of Above", "count": 1},
			{"card": "Necromancer's Hand", "count": 1},
		]},
	}
	var path: String = _write_unique_test_json("encounter", definition)
	if path.is_empty():
		return null
	var encounter: EncounterDeckList = EncounterDeckList.load_from_file(path)
	_remove_test_json(path)
	return encounter

func _card_names(cards: Array[CardData]) -> Array[String]:
	var names: Array[String] = []
	for card: CardData in cards:
		names.append(card.cardName)
	return names

func test_graveyard_real_card_parsing_and_encounter_registration() -> bool:
	var template: CardData = _graveyard_template()
	if not assert_test_not_null(template, "The Graveyard fixture must parse"):
		return false
	if not assert_test_equal([template.cardName, template.goldCost, template.hasType(CardData.CardType.RELIC),
			template.has_keyword("Free"), template.location_choice, template.castingConditions],
			["Graveyard", 0, true, true, "Random", ["InPlayCount<=0:Name<Graveyard>"]],
			"The fixture must parse its Relic, Free, random-location, and unique-in-play rules"):
		return false

	var encounter: EncounterDeckList = _load_synthetic_encounter()
	if not assert_test_not_null(encounter, "The synthetic encounter must load"):
		return false
	var graveyard_count: int = 0
	for general_card: CardData in encounter.general_deck.deck_cards:
		if general_card.cardName == "Graveyard":
			graveyard_count += 1
	if not assert_test_equal(graveyard_count, 1, "The fixture General deck must contain one Graveyard template"):
		return false
	return assert_test_equal(_card_names(encounter.general_deck.deck_cards),
		["Graveyard", "Wrath of Above", "Necromancer's Hand"],
		"Loading must preserve the fixture General cards and their order")

func test_location_background_metadata_parses_and_duplicates() -> bool:
	var template: CardData = _graveyard_template()
	if not assert_test_not_null(template, "The real Graveyard file must parse"):
		return false
	var duplicate: CardData = CardLoaderAL.duplicateCardScript(template)
	var ordinary: CardData = CardLoaderAL.parse_card_data(
		"Name:Ordinary location card\nTypes:Relic\nCardText:No location background.")
	if not assert_test_equal([
			template.location_background, duplicate.location_background, ordinary.location_background,
		], [true, true, false],
			"Graveyard's visual metadata must parse and copy, while ordinary cards default to false"):
		return false
	if not assert_test_equal(template.text_box,
			"Play at a random location only if no Graveyard is in play. Steals cards going into discard.",
			"Parsing visual metadata must leave the real Graveyard's printed text unchanged"):
		return false
	if not assert_test_equal([
			template.goldCost, duplicate.goldCost,
			template.location_choice, duplicate.location_choice,
			template.castingConditions, duplicate.castingConditions,
			template.has_keyword("Free"), duplicate.has_keyword("Free"),
		], [0, 0, "Random", "Random",
			["InPlayCount<=0:Name<Graveyard>"], ["InPlayCount<=0:Name<Graveyard>"],
			true, true],
			"The hidden flag must not change the Graveyard's cost, targeting, conditions or Free gameplay"):
		return false
	return assert_test_equal(template.triggered_abilities.size(), 2,
		"The real Graveyard's two printed triggers must remain present")

func test_grave_powered_ritualist_real_card_and_deck_membership() -> bool:
	var template: CardData = _ritualist_template()
	if not assert_test_not_null(template, "The Grave powered Ritualist fixture must parse"):
		return false
	if not assert_test_equal([template.cardName, template.hasType(CardData.CardType.CREATURE),
			template.goldCost, template.x_cost_count, template.min_x, template.max_x,
			template.power_is_x, template.power_x_coefficient,
			template.toughness_is_x, template.toughness_x_coefficient,
			template.get_cost_text(), template.get_printed_stat_text("power"),
			template.get_printed_stat_text("toughness")],
			["Grave powered Ritualist", true, 0, 1, 1, 3, true, 2, true, 2, "X", "2X", "2X"],
			"The Ritualist fixture must parse its capped X cost and 2X stats"):
		return false
	var copy: CardData = CardLoaderAL.duplicateCardScript(template)
	var unconfigured: CardData = _recycle_x_fixture()
	if not assert_test_equal([copy.min_x, unconfigured.min_x,
			CardLoaderAL.duplicateCardScript(unconfigured).min_x], [1, 0, 0],
			"Copies retain MinX while cards without MinX default to zero"):
		return false
	if not assert_test_true(template.static_abilities.is_empty() and template.additionalCosts.size() == 1
			and template.additionalCosts[0].get("cost_type") == "Recycle"
			and template.additionalCosts[0].get("x_multiplier") == 5,
			"The fixture must have Recycle 5X, not a grave-count static ability"):
		return false
	var encounter: EncounterDeckList = _load_synthetic_encounter()
	if not assert_test_not_null(encounter, "The synthetic encounter must load with the Ritualist"):
		return false
	var control_count: int = 0
	var combo_count: int = 0
	for card: CardData in encounter.control_deck.deck_cards:
		if card.cardName == "Grave powered Ritualist":
			control_count += 1
	for card: CardData in encounter.combo_deck.deck_cards:
		if card.cardName == "Grave powered Ritualist":
			combo_count += 1
	if not assert_test_equal([control_count, combo_count], [1, 1],
			"The fixture must include one Ritualist in both control and combo"):
		return false
	if not assert_test_true(encounter.control_deck.deck_cards.size() == 3
			and encounter.control_deck.deck_cards[0] != encounter.control_deck.deck_cards[1],
			"Expanded fixture counts must create independent card copies"):
		return false
	return assert_test_equal([_card_names(encounter.control_deck.deck_cards), _card_names(encounter.combo_deck.deck_cards)],
		[["Opp2", "Opp2", "Grave powered Ritualist"], ["Grave powered Ritualist", "Opp1"]],
		"Encounter loading must expand counts in order independently for both decks")

func test_ritualist_dynamic_stats_follow_graveyard_and_zone_changes() -> bool:
	var runtime := MatchRuntime.new(_RuntimePresentation.new())
	var initial_creature: CardData = _runtime_creature(runtime, "Ritualist initial grave creature",
		GameZone.e.GRAVEYARD_PLAYER, true, 2)
	_runtime_creature(runtime, "Ritualist second grave creature",
		GameZone.e.GRAVEYARD_PLAYER, true, 2)
	var relic_template := CardData.new()
	relic_template.cardName = "Ritualist grave noncreature"
	relic_template.addType(CardData.CardType.RELIC)
	runtime.createCardData(relic_template, GameZone.e.GRAVEYARD_PLAYER, true)
	_runtime_creature(runtime, "Ritualist opposing grave creature",
		GameZone.e.GRAVEYARD_OPPONENT, false, 2)

	var direct_entry_stats: Array[int] = []
	var direct_entry_listener: Callable = func(
			zone: GameZone.e, card: CardData, added: bool, _deferred_draw: bool) -> void:
		if zone == GameZone.e.LOCATION_1_PLAYER_CAMP and card.cardName == "Grave powered Ritualist" and added:
			direct_entry_stats.assign([card.power, card.toughness])
	runtime.data.zone_card_changed.connect(direct_entry_listener)
	var ritualist: CardData = runtime.createCardData(_grave_count_stats_fixture(),
		GameZone.e.LOCATION_1_PLAYER_CAMP, true)
	runtime.data.zone_card_changed.disconnect(direct_entry_listener)
	if not assert_test_not_null(ritualist, "The SetBaseStats fixture must be directly creatable on the battlefield"):
		runtime.shutdown()
		return false
	if not assert_test_equal([ritualist._power, ritualist._toughness, ritualist.power, ritualist.toughness],
			[0, 0, 2, 2],
			"Directly created battlefield Ritualist must keep printed fields but compute two controller-graveyard creatures"):
		runtime.shutdown()
		return false

	var added_creature: CardData = _runtime_creature(runtime, "Ritualist added grave creature",
		GameZone.e.GRAVEYARD_PLAYER, true, 2)
	if not assert_test_equal([ritualist.power, ritualist.toughness], [3, 3],
			"Adding a controller graveyard creature must raise both dynamic stats"):
		runtime.shutdown()
		return false
	_runtime_creature(runtime, "Ritualist later opposing creature",
		GameZone.e.GRAVEYARD_OPPONENT, false, 2)
	var later_relic_template := CardData.new()
	later_relic_template.cardName = "Ritualist later grave relic"
	later_relic_template.addType(CardData.CardType.RELIC)
	runtime.createCardData(later_relic_template, GameZone.e.GRAVEYARD_PLAYER, true)
	if not assert_test_equal([ritualist.power, ritualist.toughness], [3, 3],
			"Noncreatures and the other controller's graveyard must not contribute"):
		runtime.shutdown()
		return false
	if not assert_test_true(await runtime.execute_move_card(added_creature,
			GameZone.e.HAND_PLAYER, GameZone.e.GRAVEYARD_PLAYER),
			"A controller-graveyard creature must be movable out through the real movement path"):
		runtime.shutdown()
		return false
	if not assert_test_equal([ritualist.power, ritualist.toughness], [2, 2],
			"Moving a counted creature out of the controller graveyard must lower both stats"):
		runtime.shutdown()
		return false

	ritualist.add_temporary_effect(TemporaryEffect.create_power_boost_effect(
		2, TemporaryEffect.Duration.END_OF_TURN, ritualist))
	ritualist.add_temporary_effect(TemporaryEffect.create_toughness_boost_effect(
		4, TemporaryEffect.Duration.END_OF_TURN, ritualist))
	if not assert_test_equal([ritualist.power, ritualist.toughness], [4, 6],
			"Additive modifiers must apply after the dynamic base value"):
		runtime.shutdown()
		return false

	var reentry_stats: Array[Array] = []
	var zone_listener: Callable = func(_from_zone: GameZone.e, to_zone: GameZone.e) -> void:
		if GameZone.is_in_play(to_zone):
			reentry_stats.append([ritualist.power, ritualist.toughness])
	ritualist.zone_changed.connect(zone_listener)
	var left_battlefield: bool = await runtime.execute_move_card(ritualist,
		GameZone.e.HAND_PLAYER, GameZone.e.LOCATION_1_PLAYER_CAMP)
	if not assert_test_true(left_battlefield and ritualist.current_zone == GameZone.e.HAND_PLAYER,
			"The Ritualist must leave play through the real movement path without a 0-toughness rule"):
		runtime.shutdown()
		return false
	if not assert_test_equal([ritualist.power, ritualist.toughness], [0, 0],
			"Outside the battlefield the Ritualist must show its printed stats, not the computed base"):
		runtime.shutdown()
		return false
	var reentered: bool = await runtime.execute_move_card(ritualist,
		GameZone.e.LOCATION_1_PLAYER_CAMP, GameZone.e.HAND_PLAYER)
	if not assert_test_true(reentered and [ritualist.power, ritualist.toughness] == [2, 2],
			"Re-entering play must restore dynamic stats and clear stale temporary modifiers"):
		runtime.shutdown()
		return false
	var left_again: bool = await runtime.execute_move_card(ritualist,
		GameZone.e.HAND_PLAYER, GameZone.e.LOCATION_1_PLAYER_CAMP)
	ritualist.zone_changed.disconnect(zone_listener)
	if not assert_test_true(left_again and [ritualist.power, ritualist.toughness] == [0, 0],
			"A second exit must disconnect the computed base cleanly"):
		runtime.shutdown()
		return false
	var synchronous_stats_ok: bool = assert_test_equal(
		[direct_entry_stats, reentry_stats], [[2, 2], [[2, 2]]],
		"Committed entry notifications must expose computed stats synchronously; observed %s" % [
			str([direct_entry_stats, reentry_stats])])
	runtime.shutdown()
	return synchronous_stats_ok

func test_ritualist_stat_loss_requests_state_based_actions() -> bool:
	var runtime := MatchRuntime.new(_RuntimePresentation.new())
	var removed_creature: CardData = _runtime_creature(runtime, "Ritualist removed creature",
		GameZone.e.GRAVEYARD_PLAYER, true, 2)
	_runtime_creature(runtime, "Ritualist remaining creature", GameZone.e.GRAVEYARD_PLAYER, true, 2)
	var ritualist: CardData = runtime.createCardData(_grave_count_stats_fixture(),
		GameZone.e.LOCATION_1_PLAYER_CAMP, true)
	ritualist.receiveDamage(1)
	var moved: bool = await runtime.execute_move_card(removed_creature,
		GameZone.e.HAND_PLAYER, GameZone.e.GRAVEYARD_PLAYER)
	await runtime.resolve_queue()
	var result: bool = assert_test_true(moved and ritualist.current_zone == GameZone.e.GRAVEYARD_PLAYER,
		"A graveyard count decrease must check lethal damage against the reduced toughness")
	runtime.shutdown()
	return result

func test_ritualist_counts_tracked_exiles_for_local_and_general() -> bool:
	var runtime := MatchRuntime.new(_RuntimePresentation.new())
	var graveyard: CardData = runtime.createCardData(_graveyard_template(),
		GameZone.e.LOCATION_1_OPPONENT_CAMP, false)
	var tracked: CardData = await _create_graveyard_discard_card(runtime, graveyard,
		GameZone.e.GRAVEYARD_OPPONENT)
	if not assert_test_not_null(tracked, "The real Graveyard must create its controller-discard creature"):
		runtime.shutdown()
		return false
	await runtime.resolve_queue()
	if not assert_test_true(tracked.current_zone == GameZone.e.EXILE_OPPONENT
			and tracked in runtime.data.get_cards_in_zone(GameZone.e.EXILE_OPPONENT)
			and tracked not in runtime.data.get_cards_in_zone(GameZone.e.GRAVEYARD_OPPONENT),
			"The Graveyard must leave its tracked creature physically in exile"):
		runtime.shutdown()
		return false
	var local_ritualist: CardData = runtime.createCardData(_grave_count_stats_fixture(),
		GameZone.e.LOCATION_1_OPPONENT_CAMP, false)
	var remote_ritualist: CardData = runtime.createCardData(_grave_count_stats_fixture(),
		GameZone.e.LOCATION_2_OPPONENT_CAMP, false)
	if not assert_test_equal([
			local_ritualist.power, local_ritualist.toughness,
			remote_ritualist.power, remote_ritualist.toughness,
		], [1, 1, 0, 0],
			"Only a same-controller, same-location Ritualist counts the tracked logical-graveyard creature"):
		runtime.shutdown()
		return false

	var general_ritualist: CardData = runtime.createCardData(_grave_count_stats_fixture(),
		GameZone.e.HAND_COMMANDER, false)
	_set_lieutenant_budgets(runtime, [2, 2, 1])
	var general_cast: bool = await runtime.casting.play_general(general_ritualist,
		GameZone.e.LOCATION_3_OPPONENT_CAMP)
	if not assert_test_true(general_cast and general_ritualist.played_by_general,
			"The SetBaseStats fixture must enter through an actual General cast to verify General query scope"):
		runtime.shutdown()
		return false
	if not assert_test_equal([general_ritualist.power, general_ritualist.toughness], [1, 1],
			"A General-cast Ritualist must count a tracked controller graveyard card at another location"):
		runtime.shutdown()
		return false

	var graveyard_left: bool = await runtime.execute_move_card(graveyard,
		GameZone.e.HAND_COMMANDER, GameZone.e.LOCATION_1_OPPONENT_CAMP)
	if not assert_test_true(graveyard_left and tracked.current_zone == GameZone.e.EXILE_OPPONENT,
			"When Graveyard leaves, its tracked card must remain physically exiled"):
		runtime.shutdown()
		return false
	var cleanup_ok: bool = assert_test_equal([
			local_ritualist.power, local_ritualist.toughness,
			general_ritualist.power, general_ritualist.toughness,
			_tracked_exile_count(runtime, graveyard),
		], [0, 0, 0, 0, 0],
			"Leaving Graveyard must clear its logical-graveyard contribution for local and General queries")
	runtime.shutdown()
	return cleanup_ok

func test_graveyard_general_casts_once_to_an_opponent_camp() -> bool:
	var runtime := MatchRuntime.new(_RuntimePresentation.new())
	var template: CardData = _graveyard_template()
	runtime.data.encounter_deck_list.general_deck = DeckList.new([template, template])
	_set_lieutenant_budgets(runtime, [0, 0, 0])
	await runtime.opponent_ai._execute_general_responses()

	var graveyards: Array[CardData] = _graveyards_in_play(runtime)
	if not assert_test_equal(graveyards.size(), 1,
			"The General phase must produce exactly one in-play Graveyard despite a repeated template"):
		runtime.shutdown()
		return false
	var opponent_camps: Array[GameZone.e] = [
		GameZone.e.LOCATION_1_OPPONENT_CAMP,
		GameZone.e.LOCATION_2_OPPONENT_CAMP,
		GameZone.e.LOCATION_3_OPPONENT_CAMP,
	]
	var graveyard: CardData = graveyards[0]
	if not assert_test_true(graveyard.current_zone in opponent_camps and not graveyard.playerOwned
			and not graveyard.playerControlled,
			"Random General placement must put the opponent-owned Graveyard in one of the opponent Camps"):
		runtime.shutdown()
		return false
	if not assert_test_equal([graveyard.goldCost, runtime.data.lieutenant_datas[0].gold.getValue(),
			runtime.data.lieutenant_datas[1].gold.getValue(), runtime.data.lieutenant_datas[2].gold.getValue()],
			[0, 0, 0, 0], "The Free zero-cost Graveyard must not consume Lieutenant gold"):
		runtime.shutdown()
		return false
	await runtime.opponent_ai._execute_general_responses()
	if not assert_test_equal(_graveyards_in_play(runtime).size(), 1,
			"A repeated General phase in the same turn must not create another Graveyard"):
		runtime.shutdown()
		return false
	runtime.shutdown()
	return true

func test_graveyard_blocks_duplicates_and_direct_casts() -> bool:
	var runtime := MatchRuntime.new(_RuntimePresentation.new())
	var template: CardData = _graveyard_template()
	runtime.data.encounter_deck_list.general_deck = DeckList.new([template])
	runtime.createCardData(template, GameZone.e.LOCATION_1_OPPONENT_CAMP, false)
	runtime.createCardData(template, GameZone.e.LOCATION_3_PLAYER_CAMP, true)
	_set_lieutenant_budgets(runtime, [0, 0, 0])
	await runtime.opponent_ai._execute_general_responses()
	if not assert_test_equal(_graveyards_in_play(runtime).size(), 2,
			"An opponent and a player-controlled copy at different locations both count as in play"):
		runtime.shutdown()
		return false
	if not assert_test_equal(runtime.data.get_cards_in_zone(GameZone.e.HAND_COMMANDER).size(), 0,
			"The General must not create another Graveyard when either side already controls one"):
		runtime.shutdown()
		return false

	var direct_cast: CardData = runtime.createCardData(template, GameZone.e.HAND_COMMANDER, false)
	var cast_succeeded: bool = await runtime.tryPlayCard(
		direct_cast, GameZone.e.COMBAT_OPPONENT_2, null, false)
	if not assert_test_false(cast_succeeded,
			"A direct cast must still enforce the Graveyard's global in-play uniqueness condition"):
		runtime.shutdown()
		return false
	if not assert_test_equal([direct_cast.current_zone, _graveyards_in_play(runtime).size()],
			[GameZone.e.HAND_COMMANDER, 2],
			"A rejected direct cast must leave the card in hand and preserve existing copies"):
		runtime.shutdown()
		return false
	runtime.shutdown()
	return true

func test_graveyard_free_cast_bypasses_general_play_limit() -> bool:
	var runtime := MatchRuntime.new(_RuntimePresentation.new())
	var first_paid: CardData = _general_spell_template("Paid before Graveyard one", 3)
	var second_paid: CardData = _general_spell_template("Paid before Graveyard two", 3)
	var blocked_paid: CardData = _general_spell_template("Paid beyond General limit", 0)
	var graveyard: CardData = _graveyard_template()
	runtime.data.encounter_deck_list.general_deck = DeckList.new(
		[first_paid, second_paid, blocked_paid, graveyard, graveyard])
	_set_lieutenant_budgets(runtime, [3, 3, 3])
	await runtime.opponent_ai._execute_general_responses()

	var cast_names: Array[String] = []
	for card: CardData in runtime.data.get_cards_in_zone(GameZone.e.GRAVEYARD_OPPONENT):
		cast_names.append(card.cardName)
	if not assert_test_true("Paid before Graveyard one" in cast_names
			and "Paid before Graveyard two" in cast_names
			and "Paid beyond General limit" not in cast_names,
			"The two non-Free responses must use the General play limit"):
		runtime.shutdown()
		return false
	if not assert_test_equal(_graveyards_in_play(runtime).size(), 1,
			"The real Free Graveyard must still cast after the two paid responses, but only once"):
		runtime.shutdown()
		return false
	var budgets: Array[int] = []
	for lieutenant: LieutenantData in runtime.data.lieutenant_datas:
		budgets.append(lieutenant.gold.getValue())
	if not assert_test_equal(budgets, [1, 1, 1],
			"The zero-cost Graveyard must not spend any additional General budget"):
		runtime.shutdown()
		return false
	runtime.shutdown()
	return true

func test_graveyard_can_be_replayed_after_removal_on_a_later_turn() -> bool:
	var runtime := MatchRuntime.new(_RuntimePresentation.new())
	var template: CardData = _graveyard_template()
	runtime.data.encounter_deck_list.general_deck = DeckList.new([template])
	_set_lieutenant_budgets(runtime, [0, 0, 0])
	await runtime.opponent_ai._execute_general_responses()
	var first_graveyard: CardData = _graveyards_in_play(runtime)[0] if not _graveyards_in_play(runtime).is_empty() else null
	if not assert_test_not_null(first_graveyard, "The first General phase must cast Graveyard"):
		runtime.shutdown()
		return false
	await runtime.execute_move_card(first_graveyard, GameZone.e.GRAVEYARD_OPPONENT)
	if not assert_test_equal(first_graveyard.current_zone, GameZone.e.GRAVEYARD_OPPONENT,
			"Removing the permanent must move it to the opponent's graveyard"):
		runtime.shutdown()
		return false
	runtime.data.start_new_turn()
	_set_lieutenant_budgets(runtime, [0, 0, 0])
	await runtime.opponent_ai._execute_general_responses()
	if not assert_test_equal(_graveyards_in_play(runtime).size(), 1,
			"The Graveyard may return on a later turn once no copy remains in play"):
		runtime.shutdown()
		return false
	if not assert_test_equal(runtime.data.get_cards_in_zone(GameZone.e.GRAVEYARD_OPPONENT).count(first_graveyard), 1,
			"The removed first copy must remain in the opponent's graveyard"):
		runtime.shutdown()
		return false
	runtime.shutdown()
	return true

func test_graveyard_rejects_malformed_in_play_count_condition() -> bool:
	var runtime := MatchRuntime.new(_RuntimePresentation.new())
	var template: CardData = _graveyard_template()
	template.castingConditions = ["InPlayCount<=not-a-number:Name<Graveyard>"]
	if not assert_test_false(runtime.payment.canMeetCastingConditions(template, GameZone.e.COMBAT_OPPONENT_1),
			"A malformed in-play count condition must fail closed"):
		runtime.shutdown()
		return false
	runtime.shutdown()
	return true

func test_graveyard_tracked_exile_card_text_contract() -> bool:
	var template: CardData = _graveyard_template()
	if not assert_test_equal(template.triggered_abilities.size(), 2,
			"Graveyard text must define its discard-arrival and same-location battlefield triggers"):
		return false
	var created_or_transferred: TriggeredAbility = template.triggered_abilities[0]
	var battlefield_departure: TriggeredAbility = template.triggered_abilities[1]
	if not assert_test_equal([
			created_or_transferred.trigger_conditions.get(TriggeredAbility.TriggerCondition.ORIGIN, ""),
			created_or_transferred.trigger_conditions.get(TriggeredAbility.TriggerCondition.DESTINATION, ""),
			created_or_transferred.trigger_conditions.get(TriggeredAbility.TriggerCondition.RESOLUTION_CONDITION, ""),
			created_or_transferred.effect_parameters.get("Affected", ""),
			created_or_transferred.effect_parameters.get("TrackExile", false),
		], ["Created,Graveyard.Opponent", "Graveyard.Controller", "Self.InPlay+Now",
			"Card.Triggered", true],
			"The first real trigger must handle controller-discard creations/transfers and revalidate on resolution"):
		return false
	if not assert_test_equal([
			battlefield_departure.trigger_conditions.get(TriggeredAbility.TriggerCondition.ORIGIN, ""),
			battlefield_departure.trigger_conditions.get(TriggeredAbility.TriggerCondition.ORIGIN_LOCATION, ""),
			battlefield_departure.trigger_conditions.get(TriggeredAbility.TriggerCondition.DESTINATION, ""),
			battlefield_departure.trigger_conditions.get(TriggeredAbility.TriggerCondition.RESOLUTION_CONDITION, ""),
		], ["Battlefield", "Source", "Graveyard", "Self.InPlay+Now"],
			"The battlefield trigger must only see departures from its own location"):
		return false
	if not assert_test_equal(template.zone_query_modifiers, [{
			"Zone": "Graveyard.Controller",
			"Add": "TrackedExile",
			"Scope": "SameControllerAtLocationOrGeneral",
		}], "The real Graveyard must declare its tracked-exile query modifier"):
		return false
	if not assert_test_equal(template.display_values.size(), 1,
			"Graveyard must expose one tracked-exile display value"):
		return false
	return assert_test_equal(template.display_values[0].get("Query", ""), "TrackedExileCount",
		"The printed counter must count successfully tracked exiles")

func test_graveyard_triggers_creation_and_opposing_discard_transfer() -> bool:
	var runtime := MatchRuntime.new(_RuntimePresentation.new())
	var source: CardData = runtime.createCardData(_graveyard_template(),
		GameZone.e.LOCATION_1_OPPONENT_CAMP, false)
	var created: CardData = await _create_graveyard_discard_card(runtime, source,
		GameZone.e.GRAVEYARD_OPPONENT)
	if not assert_test_not_null(created, "Creating a card in the controller's discard must succeed"):
		runtime.shutdown()
		return false
	if not assert_test_equal(runtime.trigger_queue.size(), 1,
			"A creation in the controller discard must queue one Graveyard trigger"):
		runtime.shutdown()
		return false
	await runtime.resolve_queue()
	if not assert_test_equal([created.current_zone, _tracked_exile_count(runtime, source)],
			[GameZone.e.EXILE_OPPONENT, 1],
			"The queued trigger must move the creation to controller exile and track the successful move"):
		runtime.shutdown()
		return false

	var token_result: OperationResult = await EffectFactory.execute_effect(
		EffectType.Type.CREATE_TOKEN, {
			"TokenScript": "Bone", "Destination": "Graveyard",
			"eventOwner": Effect.GameEventScript.Owner.OPPONENT,
		}, source, runtime)
	if not assert_test_true(token_result.success and token_result.affected_cards.size() == 1,
			"Creating a token in the controller discard must also succeed"):
		runtime.shutdown()
		return false
	var created_token: CardData = token_result.affected_cards[0]
	if not assert_test_equal([created_token.isToken, created_token.current_zone,
			_tracked_exile_count(runtime, source)],
			[true, GameZone.e.EXILE_OPPONENT, 2],
			"A token created in controller discard must trigger and become a tracked exile"):
		runtime.shutdown()
		return false

	var transferred: CardData = _runtime_creature(runtime, "Transferred from opposing discard",
		GameZone.e.GRAVEYARD_PLAYER, true)
	if not assert_test_true(await _execute_move_with_pending_triggers(runtime, transferred,
			GameZone.e.GRAVEYARD_OPPONENT),
			"Moving a card from opposing discard into controller discard must succeed"):
		runtime.shutdown()
		return false
	if not assert_test_equal(runtime.trigger_queue.size(), 1,
			"An opposing-discard-to-controller-discard transfer must queue exactly one trigger"):
		runtime.shutdown()
		return false
	await runtime.resolve_queue()
	var passed: bool = assert_test_equal([
			transferred.current_zone,
			_tracked_exile_count(runtime, source),
			transferred in runtime.data.get_cards_in_zone(GameZone.e.EXILE_OPPONENT),
		], [GameZone.e.EXILE_OPPONENT, 3, true],
		"The transferred card must be exiled to the controller's exile and included in its count")
	runtime.shutdown()
	return passed

func test_graveyard_battlefield_departures_are_same_location_and_single() -> bool:
	var runtime := MatchRuntime.new(_RuntimePresentation.new())
	var source: CardData = runtime.createCardData(_graveyard_template(),
		GameZone.e.LOCATION_1_OPPONENT_CAMP, false)
	var departures: Array[GameZone.e] = [
		GameZone.e.GRAVEYARD_PLAYER,
		GameZone.e.GRAVEYARD_OPPONENT,
	]
	var transition_log: Array[Array] = []
	for index: int in range(departures.size()):
		var destination: GameZone.e = departures[index]
		var battlefield_zone: GameZone.e = GameZone.e.LOCATION_1_PLAYER_CAMP if index == 0 \
			else GameZone.e.LOCATION_1_OPPONENT_CAMP
		var target: CardData = _runtime_creature(runtime, "Same-location departure %d" % index,
			battlefield_zone, index == 0)
		var callback: Callable = func(card: CardData, origin: GameZone.e, arrival: GameZone.e) -> void:
			if card == target:
				transition_log.append([origin, arrival])
		runtime.card_changed_zones.connect(callback)
		if not assert_test_true(await _execute_move_with_pending_triggers(runtime, target, destination),
				"A battlefield card at the source's location must enter either discard"):
			runtime.card_changed_zones.disconnect(callback)
			runtime.shutdown()
			return false
		if not assert_test_equal(runtime.trigger_queue.size(), 1,
				"A same-location battlefield departure must queue exactly one trigger, not duplicate both triggers"):
			runtime.card_changed_zones.disconnect(callback)
			runtime.shutdown()
			return false
		await runtime.resolve_queue()
		runtime.card_changed_zones.disconnect(callback)
		var expected_origin: GameZone.e = battlefield_zone
		if not assert_test_equal([target.current_zone, _tracked_exile_count(runtime, source)],
				[GameZone.e.EXILE_OPPONENT, index + 1],
				"Either physical discard destination must resolve to one tracked controller exile"):
			runtime.shutdown()
			return false
		if not assert_test_equal(transition_log.slice(index * 2, (index + 1) * 2),
				[[expected_origin, destination], [destination, GameZone.e.EXILE_OPPONENT]],
				"The target must publish one battlefield departure and one discard-to-exile move"):
			runtime.shutdown()
			return false

	var wrong_location: CardData = _runtime_creature(runtime, "Different-location departure",
		GameZone.e.LOCATION_2_PLAYER_CAMP, true)
	if not assert_test_true(await runtime.execute_move_card(wrong_location, GameZone.e.GRAVEYARD_PLAYER),
			"A battlefield card at another location may still enter ordinary discard"):
		runtime.shutdown()
		return false
	var passed: bool = assert_test_equal([
			runtime.trigger_queue.size(), wrong_location.current_zone,
			_tracked_exile_count(runtime, source),
		], [0, GameZone.e.GRAVEYARD_PLAYER, 2],
		"A Graveyard at another location must not trigger for the departure")
	runtime.shutdown()
	return passed

func test_graveyard_trigger_resolution_revalidates_source_and_target() -> bool:
	for source_leaves: bool in [false, true]:
		var runtime := MatchRuntime.new(_RuntimePresentation.new())
		var source: CardData = runtime.createCardData(_graveyard_template(),
			GameZone.e.LOCATION_1_OPPONENT_CAMP, false)
		var target: CardData = await _create_graveyard_discard_card(runtime, source,
			GameZone.e.GRAVEYARD_OPPONENT)
		if not assert_test_not_null(target, "The fixture creation must queue the Graveyard trigger"):
			runtime.shutdown()
			return false
		if not assert_test_equal(runtime.trigger_queue.size(), 1,
				"One eligible arrival must be pending before invalidating it"):
			runtime.shutdown()
			return false
		if source_leaves:
			await runtime.execute_move_card(source, GameZone.e.HAND_COMMANDER)
		else:
			await runtime.execute_move_card(target, GameZone.e.HAND_COMMANDER)
		await runtime.resolve_queue()
		var expected_zone: GameZone.e = GameZone.e.GRAVEYARD_OPPONENT if source_leaves \
			else GameZone.e.HAND_COMMANDER
		if not assert_test_equal([target.current_zone, _tracked_exile_count(runtime, source)],
				[expected_zone, 0],
				"Resolution must do nothing if its source left play or its target left the original discard"):
			runtime.shutdown()
			return false
		runtime.shutdown()
	return true

func test_movement_graveyard_trigger_source_leave_return_resolves() -> bool:
	var runtime := MatchRuntime.new(_RuntimePresentation.new())
	var source: CardData = runtime.createCardData(_graveyard_template(),
		GameZone.e.LOCATION_1_OPPONENT_CAMP, false)
	var target: CardData = await _create_graveyard_discard_card(runtime, source,
		GameZone.e.GRAVEYARD_OPPONENT)
	if not assert_test_not_null(target, "Creation must queue the old source's Graveyard trigger"):
		runtime.shutdown()
		return false
	var source_revision: int = source.zone_revision
	runtime.event_batch_depth += 1
	var left_play: bool = await runtime.execute_move_card(source, GameZone.e.HAND_COMMANDER)
	var returned_to_play: bool = await runtime.execute_move_card(source,
		GameZone.e.LOCATION_1_OPPONENT_CAMP)
	runtime.event_batch_depth -= 1
	if not assert_test_true(left_play and returned_to_play
			and source.current_zone == GameZone.e.LOCATION_1_OPPONENT_CAMP
			and source.zone_revision > source_revision
			and runtime.trigger_queue.size() == 1,
			"The source must leave and return while the original trigger remains pending"):
		runtime.shutdown()
		return false
	await runtime.resolve_queue()
	var passed: bool = assert_test_equal([target.current_zone,
			_tracked_exile_count(runtime, source)],
			[GameZone.e.EXILE_OPPONENT, 1],
			"The trigger must resolve if the same source has returned to play")
	runtime.shutdown()
	return passed

func test_movement_graveyard_trigger_target_leave_return_is_stale() -> bool:
	var runtime := MatchRuntime.new(_RuntimePresentation.new())
	var source: CardData = runtime.createCardData(_graveyard_template(),
		GameZone.e.LOCATION_1_OPPONENT_CAMP, false)
	var target: CardData = await _create_graveyard_discard_card(runtime, source,
		GameZone.e.GRAVEYARD_OPPONENT)
	if not assert_test_not_null(target, "Creation must queue the target's Graveyard trigger"):
		runtime.shutdown()
		return false
	var target_revision: int = target.zone_revision
	runtime.event_batch_depth += 1
	var left_discard: bool = await runtime.execute_move_card(target, GameZone.e.HAND_COMMANDER)
	var returned_to_discard: bool = await runtime.execute_move_card(target,
		GameZone.e.GRAVEYARD_OPPONENT)
	runtime.event_batch_depth -= 1
	if not assert_test_true(left_discard and returned_to_discard
			and target.current_zone == GameZone.e.GRAVEYARD_OPPONENT
			and target.zone_revision > target_revision
			and runtime.trigger_queue.size() == 1,
			"The target must leave and return while its original trigger remains pending"):
		runtime.shutdown()
		return false
	await runtime.resolve_queue()
	var passed: bool = assert_test_equal([target.current_zone,
			_tracked_exile_count(runtime, source)],
			[GameZone.e.GRAVEYARD_OPPONENT, 0],
			"An old trigger must not act on a target that left and returned to the same discard")
	runtime.shutdown()
	return passed

func test_movement_graveyard_trigger_redirect_does_not_track() -> bool:
	var runtime := MatchRuntime.new(_RuntimePresentation.new())
	var source: CardData = runtime.createCardData(_graveyard_template(),
		GameZone.e.LOCATION_1_OPPONENT_CAMP, false)
	var target: CardData = await _create_graveyard_discard_card(runtime, source,
		GameZone.e.GRAVEYARD_OPPONENT)
	if not assert_test_not_null(target, "Creation must queue the Graveyard movement"):
		runtime.shutdown()
		return false
	var replacement: _RedirectMoveReplacementEffect = _RedirectMoveReplacementEffect.new(
		target, {"EventType": EffectType.Type.MOVE_CARD}, {})
	runtime.replacements.register_replacement_effect(replacement)
	var transitions: Array[Array] = []
	var callback: Callable = func(card: CardData, origin: GameZone.e, destination: GameZone.e) -> void:
		if card == target:
			transitions.append([origin, destination])
	runtime.card_changed_zones.connect(callback)
	await runtime.resolve_queue()
	runtime.card_changed_zones.disconnect(callback)
	runtime.replacements.unregister_replacement_effect(replacement)
	var passed: bool = assert_test_equal([target.current_zone,
			_tracked_exile_count(runtime, source), transitions],
			[GameZone.e.HAND_PLAYER, 0,
				[[GameZone.e.GRAVEYARD_OPPONENT, GameZone.e.HAND_PLAYER]]],
			"A replacement redirecting the queued exile must leave the target untracked at its actual destination")
	runtime.shutdown()
	return passed

func test_graveyard_source_departure_releases_tracking_without_moving_exiles() -> bool:
	var runtime := MatchRuntime.new(_RuntimePresentation.new())
	var source: CardData = runtime.createCardData(_graveyard_template(),
		GameZone.e.LOCATION_1_OPPONENT_CAMP, false)
	var target: CardData = await _create_graveyard_discard_card(runtime, source,
		GameZone.e.GRAVEYARD_OPPONENT)
	if not assert_test_not_null(target, "The creation must resolve through the active Graveyard"):
		runtime.shutdown()
		return false
	await runtime.resolve_queue()
	if not assert_test_equal([target.current_zone, _tracked_exile_count(runtime, source)],
			[GameZone.e.EXILE_OPPONENT, 1],
			"Precondition: a successful exile must be tracked"):
		runtime.shutdown()
		return false
	var transitions: Array[Array] = []
	var callback: Callable = func(card: CardData, origin: GameZone.e, destination: GameZone.e) -> void:
		if card == target:
			transitions.append([origin, destination])
	runtime.card_changed_zones.connect(callback)
	var source_left: bool = await runtime.execute_move_card(source, GameZone.e.HAND_COMMANDER)
	runtime.card_changed_zones.disconnect(callback)
	var passed: bool = assert_test_true(source_left
			and source.current_zone == GameZone.e.HAND_COMMANDER
			and target.current_zone == GameZone.e.EXILE_OPPONENT
			and _tracked_exile_count(runtime, source) == 0
			and transitions.is_empty(),
			"Leaving play must release tracking while leaving the already-exiled card untouched")
	runtime.shutdown()
	return passed

func test_graveyard_tracked_exiles_are_location_scoped() -> bool:
	var runtime := MatchRuntime.new(_RuntimePresentation.new())
	var tracker: CardData = runtime.createCardData(_graveyard_template(),
		GameZone.e.LOCATION_1_OPPONENT_CAMP, false)
	var target: CardData = await _create_graveyard_discard_card(runtime, tracker,
		GameZone.e.GRAVEYARD_OPPONENT)
	if not assert_test_not_null(target, "The controller-discard creation must be available to track"):
		runtime.shutdown()
		return false
	await runtime.resolve_queue()
	var local_effect: CardData = runtime.createCardData(_graveyard_template(),
		GameZone.e.LOCATION_1_OPPONENT_CAMP, false)
	var remote_effect: CardData = runtime.createCardData(_graveyard_template(),
		GameZone.e.LOCATION_2_OPPONENT_CAMP, false)
	var opposing_effect: CardData = runtime.createCardData(_graveyard_template(),
		GameZone.e.LOCATION_1_PLAYER_CAMP, true)
	var general_query_template := CardData.new()
	general_query_template.cardName = "General then Lieutenant query source"
	general_query_template.addType(CardData.CardType.CREATURE)
	general_query_template.zone_query_modifiers = _graveyard_template().zone_query_modifiers.duplicate(true)
	var general_effect: CardData = runtime.createCardData(general_query_template,
		GameZone.e.HAND_COMMANDER, false)
	if not assert_test_true(await runtime.casting.play_general(general_effect,
			GameZone.e.LOCATION_3_OPPONENT_CAMP),
			"The query source must enter play through the actual General cast path"):
		runtime.shutdown()
		return false
	if not assert_test_true(general_effect.played_by_general,
			"A successful General cast must record General provenance"):
		runtime.shutdown()
		return false
	var local_cards: Array[CardData] = runtime.data.get_cards_for_effect(
		GameZone.e.GRAVEYARD_OPPONENT, local_effect)
	var remote_cards: Array[CardData] = runtime.data.get_cards_for_effect(
		GameZone.e.GRAVEYARD_OPPONENT, remote_effect)
	var opposing_cards: Array[CardData] = runtime.data.get_cards_for_effect(
		GameZone.e.GRAVEYARD_OPPONENT, opposing_effect)
	var general_cards: Array[CardData] = runtime.data.get_cards_for_effect(
		GameZone.e.GRAVEYARD_OPPONENT, general_effect)
	if not assert_test_true(target in local_cards and target in general_cards
			and target not in remote_cards and target not in opposing_cards,
			"Only same-side same-location effects and General effects see this tracked exile as logical discard"):
		runtime.shutdown()
		return false
	if not assert_test_true(target.current_zone == GameZone.e.EXILE_OPPONENT
			and target not in runtime.data.get_cards_in_zone(GameZone.e.GRAVEYARD_OPPONENT)
			and target in runtime.data.get_cards_in_zone(GameZone.e.EXILE_OPPONENT),
			"Logical graveyard access must not change the card's physical exile location"):
		runtime.shutdown()
		return false

	var ordinary_template := CardData.new()
	ordinary_template.cardName = "Ordinary physical discard"
	ordinary_template.addType(CardData.CardType.RELIC)
	var ordinary: CardData = runtime.createCardData(ordinary_template,
		GameZone.e.GRAVEYARD_OPPONENT, false)
	var source_less_cards: Array[CardData] = runtime.data.get_cards_for_effect(
		GameZone.e.GRAVEYARD_OPPONENT, null)
	var general_source_less_cards: Array[CardData] = runtime.data.get_cards_for_effect(
		GameZone.e.GRAVEYARD_OPPONENT, null, false)
	if not assert_test_true(ordinary in source_less_cards and target not in source_less_cards
			and ordinary in general_source_less_cards and target in general_source_less_cards,
			"A null context sees physical discard only, while an explicit source-less General query also sees tracked exiles"):
		runtime.shutdown()
		return false

	if not assert_test_true(await runtime.execute_move_card(general_effect, GameZone.e.HAND_COMBO),
			"The General-played source must be transferred to a Lieutenant hand for replay"):
		runtime.shutdown()
		return false
	general_effect.lieutenant_role = "combo"
	if not assert_test_true(await runtime.tryPlayCard(general_effect,
			GameZone.e.LOCATION_3_OPPONENT_CAMP, null, false),
			"The Lieutenant must be able to replay the same source through the ordinary cast path"):
		runtime.shutdown()
		return false
	var lieutenant_cards: Array[CardData] = runtime.data.get_cards_for_effect(
		GameZone.e.GRAVEYARD_OPPONENT, general_effect)
	if not assert_test_true(not general_effect.played_by_general and target not in lieutenant_cards,
			"Lieutenant replay must clear General provenance and restore same-location query scope"):
		runtime.shutdown()
		return false

	var physical_transitions: Array[Array] = []
	var model_transitions: Array[Array] = []
	var zone_callback: Callable = func(card: CardData, origin: GameZone.e, destination: GameZone.e) -> void:
		if card == target:
			physical_transitions.append([origin, destination])
	var model_callback: Callable = func(origin: GameZone.e, destination: GameZone.e) -> void:
		model_transitions.append([origin, destination])
	runtime.card_changed_zones.connect(zone_callback)
	target.zone_changed.connect(model_callback)
	var re_exile: OperationResult = await EffectFactory.execute_effect(EffectType.Type.MOVE_CARD, {
		"Origin": "Graveyard.Controller", "Destination": "Exile.Controller",
		"ValidCard": "Creature", "Choice": "Random"
	}, tracker, runtime)
	runtime.card_changed_zones.disconnect(zone_callback)
	target.zone_changed.disconnect(model_callback)
	if not assert_test_true(re_exile.success and re_exile.affected_cards == [target]
			and target.current_zone == GameZone.e.EXILE_OPPONENT
			and _tracked_exile_count(runtime, tracker) == 0
			and physical_transitions.is_empty() and model_transitions.is_empty(),
			"An ordinary MoveCard that re-exiles a tracked card must untrack it without publishing a synthetic same-zone move"):
		runtime.shutdown()
		return false
	runtime.shutdown()
	return true

func test_graveyard_recycle_uses_exile_and_untracks_existing_exiles() -> bool:
	var runtime := MatchRuntime.new(_RuntimePresentation.new())
	var source: CardData = runtime.createCardData(_graveyard_template(),
		GameZone.e.LOCATION_1_OPPONENT_CAMP, false)
	var natural: CardData = _runtime_creature(runtime, "Natural discard recycled",
		GameZone.e.GRAVEYARD_OPPONENT, false)
	var transitions: Array[Array] = []
	var callback: Callable = func(card: CardData, origin: GameZone.e, destination: GameZone.e) -> void:
		transitions.append([card, origin, destination])
	runtime.card_changed_zones.connect(callback)
	var recycle_natural: OperationResult = await EffectFactory.execute_effect(
		EffectType.Type.RECYCLE, {
			"Num": 1, "eventOwner": Effect.GameEventScript.Owner.OPPONENT,
		}, source, runtime)
	runtime.card_changed_zones.disconnect(callback)
	var natural_event_types: Array[int] = []
	for record: Dictionary in recycle_natural.events:
		natural_event_types.append(record.get("event_type", -1))
	if not assert_test_true(recycle_natural.success and recycle_natural.affected_cards == [natural]
			and natural.current_zone == GameZone.e.EXILE_OPPONENT
			and transitions == [[natural, GameZone.e.GRAVEYARD_OPPONENT, GameZone.e.EXILE_OPPONENT]]
			and EffectType.Type.MOVE_CARD in natural_event_types
			and not natural_event_types.is_empty()
			and natural_event_types.back() == EffectType.Type.RECYCLE_CARD,
			"Recycle must emit its outer RecycleCard plus a normal MoveCard into physical exile"):
		runtime.shutdown()
		return false

	var redirected: CardData = _runtime_creature(runtime, "Redirected recycle movement",
		GameZone.e.GRAVEYARD_OPPONENT, false)
	var redirect: _RedirectMoveReplacementEffect = _RedirectMoveReplacementEffect.new(
		redirected, {"EventType": EffectType.Type.MOVE_CARD}, {})
	runtime.replacements.register_replacement_effect(redirect)
	var redirected_result: OperationResult = await EffectFactory.execute_effect(
		EffectType.Type.RECYCLE, {
			"Num": 1, "eventOwner": Effect.GameEventScript.Owner.OPPONENT,
		}, source, runtime)
	runtime.replacements.unregister_replacement_effect(redirect)
	if not assert_test_true(redirected_result.status == OperationResult.Status.PREVENTED
			and not redirected_result.success
			and redirected_result.affected_cards.is_empty()
			and redirected.current_zone == GameZone.e.HAND_PLAYER
			and redirected not in runtime.data.get_cards_in_zone(GameZone.e.EXILE_PLAYER)
			and redirected not in runtime.data.get_cards_in_zone(GameZone.e.EXILE_OPPONENT),
			"A redirected MoveCard must make Recycle fail and leave the card at the replacement destination"):
		runtime.shutdown()
		return false

	var tracked: CardData = await _create_graveyard_discard_card(runtime, source,
		GameZone.e.GRAVEYARD_OPPONENT)
	if not assert_test_not_null(tracked, "A subsequent controller-discard creation must be tracked"):
		runtime.shutdown()
		return false
	await runtime.resolve_queue()
	if not assert_test_equal([tracked.current_zone, _tracked_exile_count(runtime, source)],
			[GameZone.e.EXILE_OPPONENT, 1],
			"Precondition: the Graveyard-triggered exile is tracked"):
		runtime.shutdown()
		return false
	transitions.clear()
	runtime.card_changed_zones.connect(callback)
	var recycle_tracked: OperationResult = await EffectFactory.execute_effect(
		EffectType.Type.RECYCLE, {
			"Num": 1, "eventOwner": Effect.GameEventScript.Owner.OPPONENT,
		}, source, runtime)
	runtime.card_changed_zones.disconnect(callback)
	var tracked_event_types: Array[int] = []
	for record: Dictionary in recycle_tracked.events:
		tracked_event_types.append(record.get("event_type", -1))
	var passed: bool = assert_test_true(recycle_tracked.success
			and recycle_tracked.affected_cards == [tracked]
			and tracked.current_zone == GameZone.e.EXILE_OPPONENT
			and tracked in runtime.data.get_cards_in_zone(GameZone.e.EXILE_OPPONENT)
			and _tracked_exile_count(runtime, source) == 0
			and transitions.is_empty()
			and tracked_event_types == [EffectType.Type.RECYCLE_CARD],
			"Recycling an already tracked exile must only emit RecycleCard and stop tracking, with no movement")
	runtime.shutdown()
	return passed

func test_graveyard_replaced_move_does_not_trigger() -> bool:
	var runtime := MatchRuntime.new(_RuntimePresentation.new())
	var source: CardData = runtime.createCardData(_graveyard_template(),
		GameZone.e.LOCATION_1_OPPONENT_CAMP, false)
	var target: CardData = _runtime_creature(runtime, "Redirected battlefield departure",
		GameZone.e.LOCATION_1_PLAYER_CAMP, true)
	var replacement := _RedirectMoveReplacementEffect.new(
		target, {"EventType": EffectType.Type.MOVE_CARD}, {})
	runtime.replacements.register_replacement_effect(replacement)
	var moved: bool = await runtime.execute_move_card(target, GameZone.e.GRAVEYARD_OPPONENT)
	runtime.replacements.unregister_replacement_effect(replacement)
	if not assert_test_true(moved and target.current_zone == GameZone.e.HAND_PLAYER,
			"A competing replacement must retain its redirect"):
		runtime.shutdown()
		return false
	var passed: bool = assert_test_equal([runtime.trigger_queue.size(),
			_tracked_exile_count(runtime, source)],
		[0, 0], "A move redirected away from discard must not trigger or track with Graveyard")
	runtime.shutdown()
	return passed

func _create_graveyard_discard_card(runtime: MatchRuntime, source: CardData,
		destination: GameZone.e) -> CardData:
	var template := CardData.new()
	template.cardName = "Created Graveyard test card"
	template.addType(CardData.CardType.CREATURE)
	var event_owner: Effect.GameEventScript.Owner = Effect.GameEventScript.Owner.PLAYER \
		if source.playerControlled else Effect.GameEventScript.Owner.OPPONENT
	var create_event := Effect.GameEventScript.new(EffectType.Type.CREATE_CARD, {
		"CardPool": [template], "NumCard": 1, "DestinationZone": destination,
		"eventOwner": event_owner,
	}, source)
	runtime.event_batch_depth += 1
	await runtime.event_resolver.resolve(create_event, runtime)
	runtime.event_batch_depth -= 1
	if create_event.result.affected_cards.is_empty():
		return null
	return create_event.result.affected_cards[0]

func _execute_move_with_pending_triggers(runtime: MatchRuntime, card: CardData,
		destination: GameZone.e) -> bool:
	runtime.event_batch_depth += 1
	var moved: bool = await runtime.execute_move_card(card, destination)
	runtime.event_batch_depth -= 1
	return moved

func _tracked_exile_count(runtime: MatchRuntime, source: CardData) -> int:
	return int(runtime.data.resolve_display_value(source, {"Query": "TrackedExileCount"}))

func test_real_artifact_cards_tick_durability() -> bool:
	var bone_template: CardData = get_test_card_template("Bone")
	var doom_template: CardData = get_test_card_template("Inevitable Doom")
	if not assert_test_not_null(bone_template, "The Bone fixture must parse"):
		return false
	if not assert_test_not_null(doom_template, "The Inevitable Doom fixture must parse"):
		return false
	if not assert_test_true(bone_template.hasSubtype("Artifact") and doom_template.hasSubtype("Artifact"),
			"Both fixtures must carry the Artifact subtype that enables durability loss"):
		return false

	var runtime := MatchRuntime.new(_RuntimePresentation.new())
	var bone: CardData = runtime.createCardData(
		bone_template, GameZone.e.LOCATION_1_PLAYER_CAMP, true)
	var doom: CardData = runtime.createCardData(
		doom_template, GameZone.e.LOCATION_1_OPPONENT_CAMP, false)
	if not assert_test_equal([bone.durability, doom.durability], [3, 3],
			"New Artifact fixtures must begin with three durability"):
		runtime.shutdown()
		return false
	await runtime.turns.trigger_phase("BeginningOfTurn")
	if not assert_test_equal([bone.durability, doom.durability], [2, 2],
			"Both Bone and Inevitable Doom must lose one durability at beginning of turn"):
		runtime.shutdown()
		return false
	runtime.shutdown()
	return true

func test_wrath_of_above_rejects_nonqualifying_locations_and_shortage() -> bool:
	var encounter: EncounterDeckList = _load_synthetic_encounter()
	var general_names: Array[String] = []
	if encounter and encounter.general_deck:
		for card: CardData in encounter.general_deck.deck_cards:
			general_names.append(card.cardName)
	if not assert_test_true(encounter != null
			and "Wrath of Above" in general_names and "Necromancer's Hand" in general_names,
			"The synthetic encounter must load Wrath and Necromancer's Hand"):
		return false
	var cases: Array[Dictionary] = [
		{"danger": 4, "creatures": 4, "budgets": [3, 3, 3], "label": "danger below five"},
		{"danger": 5, "creatures": 3, "budgets": [3, 3, 3], "label": "fewer than four player creatures"},
		{"danger": 5, "creatures": 4, "budgets": [0, 1, 1], "label": "insufficient total Lieutenant gold"},
	]
	for scenario: Dictionary in cases:
		var runtime := MatchRuntime.new(_RuntimePresentation.new())
		var template: CardData = _wrath_of_above_template()
		runtime.data.encounter_deck_list.general_deck = DeckList.new([template])
		var location: CombatLocationData = runtime.data.get_combat_location(0)
		location.base_danger.value = int(scenario.danger)
		for index: int in range(int(scenario.creatures)):
			_runtime_creature(runtime, "Wrath qualification %d %d" % [scenario.creatures, index],
				GameZone.e.LOCATION_1_PLAYER_CAMP, true)
		_set_lieutenant_budgets(runtime, scenario.budgets)
		var gold_before: Array[int] = []
		for lieutenant: LieutenantData in runtime.data.lieutenant_datas:
			gold_before.append(lieutenant.gold.getValue())
		await runtime.opponent_ai._execute_general_responses()
		var response_played: bool = false
		for candidate: CombatLocationData in runtime.data.combatLocationDatas:
			for lingering: CardData in candidate.lingering_effects:
				response_played = response_played or lingering.cardName == "Wrath of Above"
		if not assert_test_false(response_played, "Wrath must not cast with " + str(scenario.label)):
			runtime.shutdown()
			return false
		var gold_after: Array[int] = []
		for lieutenant: LieutenantData in runtime.data.lieutenant_datas:
			gold_after.append(lieutenant.gold.getValue())
		if not assert_test_equal(gold_after, gold_before, "Rejected Wrath must not spend any Lieutenant gold: " + str(scenario.label)):
			runtime.shutdown()
			return false
		if not assert_test_equal(runtime.data.encounter_deck_list.general_deck.deck_cards, [template],
				"An unavailable response remains in the persistent General template deck"):
			runtime.shutdown()
			return false
		runtime.shutdown()
	return true

func test_necromancers_hand_is_free_once_and_pays_printed_free_cost() -> bool:
		var hand: CardData = _necromancers_hand_template()
		if not assert_test_equal([hand.hasType(CardData.CardType.LINGERING), hand.goldCost,
				hand.location_choice, hand.general_timing, hand.lingering_trigger],
				[true, 0, "Strongest", "AfterLieutenants", "OpponentWinsCombat"],
				"Necromancer's Hand must parse its printed cost, type, location, timing, and trigger"):
			return false
		assert_test_true(hand.has_keyword("Free"), "The K:Free line must parse into the card's Free keyword")
		var runtime := MatchRuntime.new(_RuntimePresentation.new())
		var paid_first: CardData = _general_spell_template("Paid General First", 3)
		var paid_second: CardData = _general_spell_template("Paid General Second", 3)
		var priced_free: CardData = _general_spell_template("Priced Free General", 2)
		priced_free.add_keyword("Free")
		runtime.data.encounter_deck_list.general_deck = DeckList.new(
			[paid_first, paid_second, priced_free, priced_free, hand, hand])
		_set_lieutenant_budgets(runtime, [3, 3, 3])
		await runtime.opponent_ai.execute_main_phase()
		var opponent_graveyard: Array[CardData] = runtime.data.get_cards_in_zone(GameZone.e.GRAVEYARD_OPPONENT)
		var counts: Array[int] = [0, 0, 0]
		for card: CardData in opponent_graveyard:
			match card.cardName:
				"Paid General First": counts[0] += 1
				"Paid General Second": counts[1] += 1
				"Priced Free General": counts[2] += 1
		var hand_count: int = 0
		var lingering_count: int = 0
		for location: CombatLocationData in runtime.data.combatLocationDatas:
			for lingering: CardData in location.lingering_effects:
				if lingering.cardName == "Necromancer's Hand":
					hand_count += 1
					lingering_count += 1
		if not assert_test_equal(counts, [1, 1, 1],
				"Two paid General cards exhaust the limit, but a priced Free card still casts and a duplicate name does not"):
			runtime.shutdown()
			return false
		var actual_hand_cast_once: bool = assert_test_equal([hand_count, lingering_count], [1, 1],
			"The real Free Necromancer card must cast after the paid limit and only once per turn")
		var budgets: Array[int] = []
		for lieutenant: LieutenantData in runtime.data.lieutenant_datas:
			budgets.append(lieutenant.gold.getValue())
		var printed_cost_paid: bool = assert_test_equal(budgets, [0, 0, 1],
			"Free skips the two-card limit but its nonzero printed cost still spends two Lieutenant gold")
		runtime.shutdown()
		return actual_hand_cast_once and printed_cost_paid

class _GeneralTimingPresentation extends _RuntimePresentation:
	var casts: Array[Dictionary] = []
	var observed_runtime: MatchRuntime
	var lieutenant_card: CardData

	func observe_cast(card: CardData) -> void:
		casts.append({
			"name": card.cardName,
			"location": card.casting_location,
			"general": card.played_by_general,
			"lieutenant_zone": lieutenant_card.current_zone if lieutenant_card else GameZone.e.UNKNOWN,
			"strengths": [observed_runtime.data.get_location_strength(0, false),
				observed_runtime.data.get_location_strength(1, false)],
		})

class _GeneralTimingRuntime extends MatchRuntime:
	func _executeCardPlay(card: CardData, targets: Array[CardData], destination: GameZone.e = GameZone.e.UNKNOWN, context: ResolutionContext = null) -> OperationResult:
		var observer: _GeneralTimingPresentation = presentation as _GeneralTimingPresentation
		observer.observe_cast(card)
		return await super._executeCardPlay(card, targets, destination, context)

func test_general_timing_windows_and_strongest_after_lieutenant() -> bool:
	var port := _GeneralTimingPresentation.new()
	var runtime := _GeneralTimingRuntime.new(port)
	port.observed_runtime = runtime
	var before: CardData = _general_spell_template("Before window", 0)
	before.location_choice = "Strongest"
	var after: CardData = _general_spell_template("After window", 0)
	after.general_timing = "AfterLieutenants"
	var blocked: CardData = _general_spell_template("Blocked after limit", 0)
	blocked.general_timing = "AfterLieutenants"
	var duplicate_before: CardData = _general_spell_template("Shared free name", 0)
	duplicate_before.add_keyword("Free")
	var duplicate_after: CardData = _general_spell_template("Shared free name", 0)
	duplicate_after.add_keyword("Free")
	duplicate_after.general_timing = "AfterLieutenants"
	var hand: CardData = _necromancers_hand_template()
	# Place after-window cards first to ensure deck order cannot override timing.
	runtime.data.encounter_deck_list.general_deck = DeckList.new(
		[after, blocked, duplicate_after, hand, before, duplicate_before, hand])
	_runtime_creature(runtime, "Initially strongest", GameZone.e.LOCATION_1_OPPONENT_CAMP, false, 4)
	var lieutenant: CardData = _runtime_creature(runtime, "Control Lieutenant", GameZone.e.HAND_CONTROL, false, 7, 1)
	lieutenant.lieutenant_role = "control"
	port.lieutenant_card = lieutenant
	_set_lieutenant_budgets(runtime, [0, 1, 0])
	await runtime.opponent_ai.execute_main_phase()
	var names: Array[String] = []
	for cast: Dictionary in port.casts:
		names.append(cast.name)
	var passed: bool = assert_test_equal(names,
		["Before window", "Shared free name", "Control Lieutenant", "After window", "Necromancer's Hand"],
		"Before responses, Lieutenant cast, then after responses share the non-Free limit and once-per-name usage")
	if passed:
		passed = assert_test_equal([port.casts[0].location, port.casts[0].strengths,
			port.casts[0].lieutenant_zone, port.casts[3].lieutenant_zone,
			port.casts[4].location, port.casts[4].strengths],
			[0, [4, 0], GameZone.e.HAND_CONTROL, GameZone.e.LOCATION_2_OPPONENT_CAMP, 1, [4, 7]],
			"Strongest must be recomputed after the Lieutenant enters play")
	if passed:
		passed = assert_test_true(port.casts[0].general and not port.casts[2].general and port.casts[4].general,
			"The observed casts must use the actual General and Lieutenant paths")
	if passed:
		var placed: Array[CardData] = runtime.data.get_combat_location(1).lingering_effects
		passed = assert_test_true(placed.size() == 1 and placed[0].cardName == "Necromancer's Hand"
			and runtime.data.get_combat_location(0).lingering_effects.is_empty()
			and runtime.data.get_combat_location(2).lingering_effects.is_empty(),
			"The real Free Hand must attach exactly once at the new strongest location")
	await runtime.opponent_ai.execute_main_phase()
	if passed:
		passed = assert_test_equal(port.casts.size(), 5, "Neither window may replay a card in the same turn")
	runtime.shutdown()
	port.observed_runtime = null
	return passed

func test_general_timing_invalid_file_is_rejected() -> bool:
	var path: String = "user://invalid_general_timing_%d_%d.txt" % [get_instance_id(), Time.get_ticks_usec()]
	if not assert_test_true(not FileAccess.file_exists(path), "Temporary card fixture must not overwrite an existing file"):
		return false
	var file: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	if not assert_test_not_null(file, "Temporary card fixture must be writable"):
		return false
	file.store_string("Name:Invalid Timing Fixture\nManaCost:0\nTypes:Spell\nGeneralTiming:DuringLieutenants\n")
	var write_error: Error = file.get_error()
	file.close()
	var loader := CardLoader.new()
	var sentinel := CardData.new()
	sentinel.cardName = "Existing card"
	loader.cardData.append(sentinel)
	loader.extraDeckCardData.append(sentinel)
	loader.archetype_pools[CardLoader.Archetype.NECROMANCER] = [sentinel]
	var loaded: CardData
	if write_error == OK:
		loaded = loader.load_card_from_file(path, CardLoader.Archetype.NECROMANCER)
	var cards: Array = loader.cardData.duplicate()
	var extra_cards: Array = loader.extraDeckCardData.duplicate()
	var archetype_cards: Array = loader.archetype_pools[CardLoader.Archetype.NECROMANCER].duplicate()
	loader.free()
	var remove_error: Error = DirAccess.remove_absolute(path)
	var removed: bool = not FileAccess.file_exists(path)
	if not assert_test_equal(write_error, OK, "Temporary card fixture must be written successfully"):
		return false
	if not assert_test_equal(remove_error, OK, "Temporary card fixture must be removed"):
		return false
	if not assert_test_true(removed, "Temporary card fixture must not survive the test"):
		return false
	if not assert_test_equal(loaded, null, "Invalid GeneralTiming must reject the file"):
		return false
	return assert_test_equal([cards, extra_cards, archetype_cards], [[sentinel], [sentinel], [sentinel]],
		"Rejected cards must not enter the normal, legendary, or archetype pools")

func test_general_timing_default_window_and_copy() -> bool:
	var before: CardData = CardLoaderAL.parse_card_data("Name:Default timing\nManaCost:0\nTypes:Spell")
	var after: CardData = CardLoaderAL.parse_card_data("Name:After timing\nManaCost:0\nTypes:Spell\nGeneralTiming:AfterLieutenants")
	if not assert_test_equal([before.general_timing, after.general_timing,
			CardLoaderAL.duplicateCardScript(before).general_timing,
			CardLoaderAL.duplicateCardScript(after).general_timing],
			["BeforeLieutenants", "AfterLieutenants", "BeforeLieutenants", "AfterLieutenants"],
			"Parsing and copying must preserve default-before and explicit-after timing"):
		return false
	var port := _GeneralTimingPresentation.new()
	var runtime := _GeneralTimingRuntime.new(port)
	port.observed_runtime = runtime
	var later_eligible: CardData = _general_spell_template("Before becomes eligible", 0)
	later_eligible.add_keyword("Free")
	later_eligible.castingConditions = ["LocationDanger>=5"]
	runtime.data.encounter_deck_list.general_deck = DeckList.new([after, before, later_eligible])
	_set_lieutenant_budgets(runtime, [0, 0, 0])
	await runtime.opponent_ai._execute_general_responses()
	var passed: bool = assert_test_equal(port.casts.size(), 1, "The default call must run only the before window")
	if passed:
		passed = assert_test_equal(port.casts[0].name, "Default timing", "Default timing casts before")
	runtime.data.get_combat_location(0).base_danger.value = 5
	await runtime.opponent_ai._execute_general_responses("AfterLieutenants")
	if passed:
		passed = assert_test_equal(port.casts.size(), 2,
			"A newly eligible before card must not run in the after window")
	await runtime.opponent_ai._execute_general_responses()
	await runtime.opponent_ai._execute_general_responses("AfterLieutenants")
	if passed:
		var names: Array[String] = []
		for cast: Dictionary in port.casts:
			names.append(cast.name)
		passed = assert_test_equal(names, ["Default timing", "After timing", "Before becomes eligible"],
			"Explicit after runs only after cards; repeated windows do not replay either card")
	runtime.shutdown()
	port.observed_runtime = null
	return passed

func test_location_strength_counts_controller_zones_and_effective_power() -> bool:
	var runtime := MatchRuntime.new(_RuntimePresentation.new())
	_runtime_creature(runtime, "Player camp", GameZone.e.LOCATION_1_PLAYER_CAMP, true, 1)
	_runtime_creature(runtime, "Player on opposing combat", GameZone.e.COMBAT_OPPONENT_1, true, 2)
	_runtime_creature(runtime, "Opponent on player camp", GameZone.e.LOCATION_1_PLAYER_CAMP, false, 3)
	var modified: CardData = _runtime_creature(runtime, "Opponent combat", GameZone.e.COMBAT_OPPONENT_1, false, 4)
	modified.add_temporary_effect(TemporaryEffect.create_power_boost_effect(5, TemporaryEffect.Duration.END_OF_TURN))
	_runtime_creature(runtime, "Player combat", GameZone.e.COMBAT_PLAYER_1, true, 6)
	_runtime_creature(runtime, "Opponent camp", GameZone.e.LOCATION_1_OPPONENT_CAMP, false, 7)
	_runtime_creature(runtime, "Other location", GameZone.e.LOCATION_2_OPPONENT_CAMP, false, 50)
	_runtime_creature(runtime, "Hand ignored", GameZone.e.HAND_AGGRO, false, 100)
	var relic := CardData.new()
	relic.cardName = "Non-creature power ignored"
	relic.addType(CardData.CardType.RELIC)
	relic._power = 100
	runtime.createCardData(relic, GameZone.e.LOCATION_1_OPPONENT_CAMP, false)
	var passed: bool = assert_test_equal([runtime.data.get_location_strength(0, true),
		runtime.data.get_location_strength(0, false), runtime.data.get_location_strength(1, false),
		runtime.data.get_location_strength(2, false)], [9, 19, 50, 0],
		"Strength counts only effective creature power by controller across all four local zones")
	runtime.shutdown()
	return passed

func test_general_strongest_eligible_locations_and_ties() -> bool:
	for scenario: String in ["eligible tie", "all zero"]:
		var runtime := MatchRuntime.new(_RuntimePresentation.new())
		var response: CardData = _necromancers_hand_template()
		if scenario == "eligible tie":
			response.castingConditions = ["LocationDanger>=5"]
			runtime.data.get_combat_location(1).base_danger.value = 5
			runtime.data.get_combat_location(2).base_danger.value = 5
			_runtime_creature(runtime, "Ineligible strongest", GameZone.e.LOCATION_1_OPPONENT_CAMP, false, 20)
			var boosted: CardData = _runtime_creature(runtime, "Boosted eligible", GameZone.e.COMBAT_PLAYER_2, false, 1)
			boosted.add_temporary_effect(TemporaryEffect.create_power_boost_effect(4, TemporaryEffect.Duration.END_OF_TURN))
			_runtime_creature(runtime, "Tied eligible", GameZone.e.LOCATION_3_OPPONENT_CAMP, false, 5)
		runtime.data.encounter_deck_list.general_deck = DeckList.new([response])
		_set_lieutenant_budgets(runtime, [0, 0, 0])
		await runtime.opponent_ai.execute_main_phase()
		var selected: int = 1 if scenario == "eligible tie" else 0
		var counts: Array[int] = []
		for location: CombatLocationData in runtime.data.combatLocationDatas:
			counts.append(location.lingering_effects.size())
		var expected: Array = [0, 1, 0] if selected == 1 else [1, 0, 0]
		var passed: bool = assert_test_equal(counts, expected,
			"Strongest considers only eligible locations and breaks ties leftmost: " + scenario)
		runtime.shutdown()
		if not passed:
			return false
	return true

func test_free_general_card_runs_after_unaffordable_card() -> bool:
		var runtime := MatchRuntime.new(_RuntimePresentation.new())
		var unaffordable: CardData = _general_spell_template("Unaffordable General", 99)
		var free_card: CardData = _general_spell_template("Free after unaffordable", 0)
		free_card.add_keyword("Free")
		runtime.data.encounter_deck_list.general_deck = DeckList.new([unaffordable, free_card])
		_set_lieutenant_budgets(runtime, [3, 3, 3])
		await runtime.opponent_ai.execute_main_phase()
		var opponent_names: Array[String] = []
		for card: CardData in runtime.data.get_cards_in_zone(GameZone.e.GRAVEYARD_OPPONENT):
			opponent_names.append(card.cardName)
		if not assert_test_true("Free after unaffordable" in opponent_names,
				"A skipped unaffordable paid card must not prevent a later Free card from resolving"):
			runtime.shutdown()
			return false
		if not assert_test_true("Unaffordable General" not in opponent_names,
				"The unaffordable spell must remain uncast"):
			runtime.shutdown()
			return false
		var budgets: Array[int] = []
		for lieutenant: LieutenantData in runtime.data.lieutenant_datas:
			budgets.append(lieutenant.gold.getValue())
		if not assert_test_equal(budgets, [3, 3, 3], "A zero-cost Free card does not spend General gold"):
			runtime.shutdown()
			return false
		runtime.shutdown()
		return true

func test_non_free_zero_cost_general_cards_consume_the_limit() -> bool:
		var runtime := MatchRuntime.new(_RuntimePresentation.new())
		var first: CardData = _general_spell_template("Zero General First", 0)
		var second: CardData = _general_spell_template("Zero General Second", 0)
		var third: CardData = _general_spell_template("Zero General Third", 0)
		var hand: CardData = _general_spell_template("Free after zero-cost plays", 0)
		hand.add_keyword("Free")
		runtime.data.encounter_deck_list.general_deck = DeckList.new([first, second, third, hand])
		_set_lieutenant_budgets(runtime, [3, 3, 3])
		await runtime.opponent_ai.execute_main_phase()
		var names: Array[String] = []
		for card: CardData in runtime.data.get_cards_in_zone(GameZone.e.GRAVEYARD_OPPONENT):
			names.append(card.cardName)
		if not assert_test_true("Zero General First" in names and "Zero General Second" in names
				and "Zero General Third" not in names,
				"Non-Free zero-cost spells count toward the two-card General limit"):
			runtime.shutdown()
			return false
		var found_hand: bool = false
		for location: CombatLocationData in runtime.data.combatLocationDatas:
			for lingering: CardData in location.lingering_effects:
				found_hand = found_hand or lingering.cardName == "Free after zero-cost plays"
		found_hand = found_hand or "Free after zero-cost plays" in names
		runtime.shutdown()
		return assert_test_true(found_hand, "The Free card is not blocked after two non-Free zero-cost plays")

func test_necromancers_hand_steals_only_when_opponent_wins_combat() -> bool:
		var cases: Array[Dictionary] = [
			{"label": "opponent win", "player_damage": 2, "opponent_damage": 3, "graveyard": 4, "expected_stolen": 3},
			{"label": "short graveyard", "player_damage": 0, "opponent_damage": 3, "graveyard": 2, "expected_stolen": 2},
			{"label": "tie", "player_damage": 2, "opponent_damage": 2, "graveyard": 4, "expected_stolen": 0},
			{"label": "opponent loss", "player_damage": 3, "opponent_damage": 2, "graveyard": 4, "expected_stolen": 0},
			{"label": "opponent win with same-combat capture", "player_damage": 2, "opponent_damage": 3,
				"graveyard": 4, "expected_stolen": 3, "capture": true},
		]
		for scenario: Dictionary in cases:
			var runtime := MatchRuntime.new(_RuntimePresentation.new())
			var lingering: CardData = await _cast_necromancers_hand(runtime)
			if not assert_test_not_null(lingering, "The real General phase must play Necromancer's Hand for " + str(scenario.label)):
				runtime.shutdown()
				return false
			var location_index: int = -1
			for index: int in range(runtime.data.combatLocationDatas.size()):
				if lingering in runtime.data.get_combat_location(index).lingering_effects:
					location_index = index
			if not assert_test_true(location_index >= 0, "Randomly placed Lingering must be attached to a location"):
				runtime.shutdown()
				return false
			var graveyard_cards: Array[CardData] = []
			for index: int in range(int(scenario.graveyard)):
				graveyard_cards.append(_runtime_creature(runtime, "Stealable %s %d" % [scenario.label, index],
					GameZone.e.GRAVEYARD_PLAYER, true, 1))
			var player_row: Array[CardData] = []
			var opponent_row: Array[CardData] = []
			for column: int in range(4):
				var player_power: int = int(scenario.player_damage) if column == 0 else 0
				var player_fighter: CardData = _runtime_creature(runtime,
					"Player combatant %s %d" % [scenario.label, column],
					GameZone.combat_zone_for(location_index, true), true, player_power)
				player_fighter._toughness = 10
				player_row.append(player_fighter)
				var opponent_power: int = int(scenario.opponent_damage) if column == 1 else 0
				var opponent_fighter: CardData = _runtime_creature(runtime,
					"Opponent combatant %s %d" % [scenario.label, column],
					GameZone.combat_zone_for(location_index, false), false, opponent_power)
				opponent_fighter._toughness = 10
				opponent_row.append(opponent_fighter)
			await runtime.combat.start_zone(GameZone.combat_zone_for(location_index, true))
			for column: int in [1, 3]:
				await runtime.execute_move_card(player_row[column], GameZone.camp_zone_for(location_index, true))
			for column: int in [0, 2]:
				await runtime.execute_move_card(opponent_row[column], GameZone.camp_zone_for(location_index, false))
			var location: CombatLocationData = runtime.data.get_combat_location(location_index)
			if scenario.get("capture", false):
				location.player_life.value = 2
			var capture_observations: Array[bool] = []
			var capture_observer: Callable = func(index: int, _by_player: bool) -> void:
				if index != location_index:
					return
				var stolen_visible: int = 0
				for card: CardData in graveyard_cards:
					if card in runtime.data.get_cards_in_zone(GameZone.e.GRAVEYARD_OPPONENT):
						stolen_visible += 1
				capture_observations.append(stolen_visible == int(scenario.expected_stolen))
			runtime.outcomes.location_capturing.connect(capture_observer)
			await runtime.combat.resolve_zone(GameZone.combat_zone_for(location_index, true))
			runtime.outcomes.location_capturing.disconnect(capture_observer)
			var stolen: int = 0
			for card: CardData in graveyard_cards:
				if card.current_zone == GameZone.e.GRAVEYARD_OPPONENT:
					stolen += 1
			if not assert_test_equal(stolen, int(scenario.expected_stolen),
					"Only actual combat location damage determines the Lingering result (" + str(scenario.label) + ")"):
				runtime.shutdown()
				return false
			if scenario.get("capture", false) and not assert_test_equal(capture_observations, [true],
					"The victory effect must move its cards before post-combat capture cleanup/rewards"):
				runtime.shutdown()
				return false
			if not assert_test_true(location.lingering_effects.is_empty(),
					"Lingering must clear after combat regardless of outcome (" + str(scenario.label) + ")"):
				runtime.shutdown()
				return false
			if scenario.expected_stolen == 0 and not assert_test_equal(
					runtime.data.get_cards_in_zone(GameZone.e.GRAVEYARD_OPPONENT).size(), 0,
					"A tie or loss does not steal any player graveyard card"):
				runtime.shutdown()
				return false
			runtime.shutdown()
		return true

func test_necromancers_hand_ignores_prevented_location_damage() -> bool:
	var runtime := MatchRuntime.new(_RuntimePresentation.new())
	var lingering: CardData = await _cast_necromancers_hand(runtime)
	if not assert_test_not_null(lingering, "The General must play Necromancer's Hand"):
		runtime.shutdown()
		return false
	var index: int = lingering.last_battlefield_location
	var victim: CardData = _runtime_creature(runtime, "Graveyard card", GameZone.e.GRAVEYARD_PLAYER, true)
	var attacker: CardData = _runtime_creature(runtime, "Prevented attacker", GameZone.combat_zone_for(index, false), false, 3)
	var replacement := _CancelLocationDamageReplacement.new(attacker, {"EventType": EffectType.Type.DEAL_DAMAGE}, {})
	runtime.replacements.register_replacement_effect(replacement)
	await runtime.combat.resolve_zone(GameZone.combat_zone_for(index, true))
	runtime.replacements.unregister_replacement_effect(replacement)
	if not assert_test_equal(victim.current_zone, GameZone.e.GRAVEYARD_PLAYER,
			"Prevented damage must not count as a win or steal cards"):
		runtime.shutdown()
		return false
	if not assert_test_true(runtime.data.get_combat_location(index).lingering_effects.is_empty(),
			"The effect still expires when its combat ends"):
		runtime.shutdown()
		return false
	runtime.shutdown()
	return true

func test_necromancers_hand_move_replacement_is_respected() -> bool:
		var runtime := MatchRuntime.new(_RuntimePresentation.new())
		var lingering: CardData = await _cast_necromancers_hand(runtime)
		if not assert_test_not_null(lingering, "The General phase must play the Lingering card"):
			runtime.shutdown()
			return false
		var location_index: int = -1
		for index: int in range(runtime.data.combatLocationDatas.size()):
			if lingering in runtime.data.get_combat_location(index).lingering_effects:
				location_index = index
		var replaced: CardData = _runtime_creature(runtime, "Replaced graveyard card", GameZone.e.GRAVEYARD_PLAYER, true, 1)
		var replacement := _RedirectMoveReplacementEffect.new(replaced, {"EventType": EffectType.Type.MOVE_CARD}, {})
		runtime.replacements.register_replacement_effect(replacement)
		_runtime_creature(runtime, "Replacement test attacker", GameZone.combat_zone_for(location_index, false), false, 3)
		await runtime.combat.resolve_zone(GameZone.combat_zone_for(location_index, true))
		runtime.replacements.unregister_replacement_effect(replacement)
		if not assert_test_equal(replaced.current_zone, GameZone.e.HAND_PLAYER,
				"A move replacement must redirect the selected graveyard card instead of stealing it"):
			runtime.shutdown()
			return false
		return assert_test_true(runtime.data.get_cards_in_zone(GameZone.e.GRAVEYARD_OPPONENT).is_empty(),
				"Replacement must prevent the redirected card from entering the Necromancer's graveyard")

func test_necromancers_hand_multi_move_replacement_and_triggers() -> bool:
	var port := _RuntimePresentation.new()
	var runtime := MatchRuntime.new(port)
	var lingering: CardData = await _cast_necromancers_hand(runtime)
	if not assert_test_not_null(lingering, "The real General phase must play Hand"):
		runtime.shutdown()
		return false
	var index: int = lingering.last_battlefield_location
	var watcher: CardData = _runtime_creature(runtime, "Transfer watcher",
		GameZone.e.LOCATION_2_PLAYER_CAMP, true)
	var trigger := TriggeredAbility.new(watcher,
		TriggeredAbility.GameEventType.CARD_CHANGED_ZONES, EffectType.Type.ADD_GOLD)
	trigger.trigger_conditions = {TriggeredAbility.TriggerCondition.ORIGIN: "Graveyard",
		TriggeredAbility.TriggerCondition.DESTINATION: "Graveyard"}
	trigger.effect_parameters = {"Amount": 1}
	trigger.exhausts_on_use = false
	watcher.triggered_abilities.append(trigger)
	trigger.register_to_game(runtime)
	var cards: Array[CardData] = []
	for card_index: int in range(3):
		cards.append(_runtime_creature(runtime, "Hand transfer %d" % card_index,
			GameZone.e.GRAVEYARD_PLAYER, true, 1))
	var replacement := _RedirectMoveReplacementEffect.new(cards[0], {"EventType": EffectType.Type.MOVE_CARD}, {})
	runtime.replacements.register_replacement_effect(replacement)
	var changes: Array[Array] = []
	runtime.card_changed_zones.connect(func(card: CardData, origin: GameZone.e, destination: GameZone.e) -> void:
		if card in cards:
			changes.append([card, origin, destination]))
	_runtime_creature(runtime, "Hand attacker", GameZone.combat_zone_for(index, false), false, 2)
	var gold: int = runtime.data.player_gold.value
	await runtime.combat.resolve_zone(GameZone.combat_zone_for(index, true))
	runtime.replacements.unregister_replacement_effect(replacement)
	var passed: bool = assert_test_true(cards[0].current_zone == GameZone.e.HAND_PLAYER
			and cards[1].current_zone == GameZone.e.GRAVEYARD_OPPONENT
			and cards[2].current_zone == GameZone.e.GRAVEYARD_OPPONENT
			and changes.size() == 3,
			"The redirected card and both unaffected cards must each move exactly once")
	for card: CardData in cards:
		var destination: GameZone.e = GameZone.e.HAND_PLAYER if card == cards[0] else GameZone.e.GRAVEYARD_OPPONENT
		passed = assert_test_equal(changes.count([card, GameZone.e.GRAVEYARD_PLAYER, destination]), 1,
			"Every randomly selected card must publish its actual individual zone transition") and passed
	var move_records: Array[Dictionary] = []
	for record: Dictionary in port.records:
		if record.get("event_type") == EffectType.Type.MOVE_CARD and record.get("data", {}).get("target") in cards:
			move_records.append(record)
	passed = assert_test_equal(move_records.size(), 3, "All three individual MOVE_CARD outcomes must be retained") and passed
	for card: CardData in cards:
		var destination: GameZone.e = GameZone.e.HAND_PLAYER if card == cards[0] else GameZone.e.GRAVEYARD_OPPONENT
		var matching: Array = move_records.filter(func(record: Dictionary) -> bool:
			return record.get("success", false) and record.get("data", {}).get("target") == card \
				and record.get("data", {}).get("destination_zone") == destination)
		passed = assert_test_equal(matching.size(), 1, "Each MOVE_CARD outcome must retain its actual destination") and passed
	passed = assert_test_equal(runtime.data.player_gold.value, gold + 2,
		"Only the two graveyard-to-graveyard moves trigger the matching ability") and passed
	runtime.shutdown()
	return passed

func test_necromancers_hand_is_retained_through_capture_and_match_reset() -> bool:
		var runtime := MatchRuntime.new(_RuntimePresentation.new())
		var first: CardData = await _cast_necromancers_hand(runtime)
		if not assert_test_not_null(first, "The General phase must play the Lingering card before capture"):
			runtime.shutdown()
			return false
		var first_index: int = -1
		for index: int in range(runtime.data.combatLocationDatas.size()):
			if first in runtime.data.get_combat_location(index).lingering_effects:
				first_index = index
		if not assert_test_true(first_index >= 0, "The first Lingering must have a location"):
			runtime.shutdown()
			return false
		await runtime.outcomes.capture(first_index, true)
		if not assert_test_equal(runtime.data.get_combat_location(first_index).lingering_effects, [first],
				"Capture retains Necromancer's Hand while its ordinary end-of-turn expiry is pending"):
			runtime.shutdown()
			return false
		runtime.data.reset_game()
		if not assert_test_true(runtime.data.get_combat_location(first_index).lingering_effects.is_empty(),
				"Resetting the match removes a retained Lingering effect"):
			runtime.shutdown()
			return false
		var second: CardData = await _cast_necromancers_hand(runtime)
		if not assert_test_not_null(second, "Resetting general usage allows a fresh Lingering card to be played"):
			runtime.shutdown()
			return false
		runtime.data.reset_game()
		for location: CombatLocationData in runtime.data.combatLocationDatas:
			if not assert_test_true(location.lingering_effects.is_empty(),
					"Match reset removes every Lingering effect from every location"):
				runtime.shutdown()
				return false
		runtime.shutdown()
		return true

func test_general_responses_are_limited_retained_and_precede_lieutenants() -> bool:
	var runtime := MatchRuntime.new(_RuntimePresentation.new())
	var first: CardData = _general_spell_template("Repeated Response", 3)
	var second: CardData = _general_spell_template("Distinct Response", 3)
	var third: CardData = _general_spell_template("Third Response", 3)
	var general_templates: Array[CardData] = [first, first, second, third]
	runtime.data.encounter_deck_list.general_deck = DeckList.new(general_templates)
	_set_lieutenant_budgets(runtime, [3, 3, 3])
	var lieutenant_card: CardData = _runtime_creature(runtime, "Lieutenant waits for General",
		GameZone.e.HAND_AGGRO, false, 2, 2)
	lieutenant_card.lieutenant_role = "aggro"
	await runtime.opponent_ai.execute_main_phase()
	var opponent_graveyard: Array[CardData] = runtime.data.get_cards_in_zone(GameZone.e.GRAVEYARD_OPPONENT)
	var repeated_count: int = 0
	var distinct_count: int = 0
	var third_count: int = 0
	for card: CardData in opponent_graveyard:
		match card.cardName:
			"Repeated Response": repeated_count += 1
			"Distinct Response": distinct_count += 1
			"Third Response": third_count += 1
	if not assert_test_equal([repeated_count, distinct_count, third_count], [1, 1, 0],
			"Each distinct General card name casts at most once and no more than two responses cast per turn"):
		runtime.shutdown()
		return false
	if not assert_test_equal(runtime.data.encounter_deck_list.general_deck.deck_cards, general_templates,
			"General casts are copies; original response templates and duplicates remain in the deck"):
		runtime.shutdown()
		return false
	var lieutenant_gold: Array[int] = []
	for lieutenant: LieutenantData in runtime.data.lieutenant_datas:
		lieutenant_gold.append(lieutenant.gold.getValue())
	if not assert_test_equal(lieutenant_gold, [1, 1, 1],
			"General responses spend their shared budgets before Lieutenants act"):
		runtime.shutdown()
		return false
	if not assert_test_equal(lieutenant_card.current_zone, GameZone.e.HAND_AGGRO,
			"The Aggro Lieutenant cannot spend gold reserved by the earlier General responses"):
		runtime.shutdown()
		return false
	_set_lieutenant_budgets(runtime, [3, 3, 3])
	await runtime.opponent_ai._execute_general_responses()
	if not assert_test_equal(opponent_graveyard.size(), 2, "Calling the General again in the same turn must not bypass the limit"):
		runtime.shutdown()
		return false
	runtime.data.start_new_turn()
	await runtime.opponent_ai._execute_general_responses()
	if not assert_test_equal(opponent_graveyard.size(), 4, "General responses become available again next turn"):
		runtime.shutdown()
		return false
	runtime.shutdown()
	return true

func test_wrath_of_above_destroys_both_sides_at_leftmost_location_at_end_of_turn() -> bool:
	var runtime := MatchRuntime.new(_RuntimePresentation.new())
	var wrath_template: CardData = _wrath_of_above_template()
	if not assert_test_equal([wrath_template.hasType(CardData.CardType.LINGERING),
			wrath_template.hasType(CardData.CardType.SPELL), wrath_template.goldCost, wrath_template.lingering_trigger],
			[true, false, 3, "EndOfTurn"], "Wrath must parse as the printed end-of-turn Lingering"):
		runtime.shutdown()
		return false
	runtime.data.encounter_deck_list.general_deck = DeckList.new([wrath_template])
	_set_lieutenant_budgets(runtime, [1, 1, 1])
	for location_index: int in [0, 1]:
		runtime.data.get_combat_location(location_index).base_danger.value = 5
		for creature_index: int in range(4):
			_runtime_creature(runtime, "Wrath target %d %d" % [location_index, creature_index],
				GameZone.camp_zone_for(location_index, true), true)
		_runtime_creature(runtime, "Opponent target %d" % location_index,
			GameZone.camp_zone_for(location_index, false), false)
	await runtime.opponent_ai._execute_general_responses()
	var location: CombatLocationData = runtime.data.get_combat_location(0)
	if not assert_test_equal([location.lingering_effects.size(),
			runtime.data.get_combat_location(1).lingering_effects.size()], [1, 0],
			"Wrath attaches only to the leftmost qualifying location"):
		runtime.shutdown()
		return false
	var wrath: CardData = location.lingering_effects[0]
	var registered_in_zone: bool = false
	for zone_value: int in GameZone.e.values():
		registered_in_zone = registered_in_zone or wrath in runtime.data.get_cards_in_zone(zone_value as GameZone.e)
	if not assert_test_true(wrath.cardName == "Wrath of Above" and wrath.current_zone == GameZone.e.UNKNOWN
			and not registered_in_zone and wrath not in runtime.data.get_cards_in_play()
			and wrath not in runtime.data.get_cards_in_zone(GameZone.e.GRAVEYARD_PLAYER)
			and wrath not in runtime.data.get_cards_in_zone(GameZone.e.GRAVEYARD_OPPONENT),
			"Wrath is a location Lingering, not a permanent or a card in any zone or graveyard"):
		runtime.shutdown()
		return false
	if not assert_test_equal(_opponent_cards_at_location(runtime, 0).size(), 5,
			"The spell leaves creatures at its chosen location in play until end of turn"):
		runtime.shutdown()
		return false
	if not assert_test_equal(_opponent_cards_at_location(runtime, 1).size(), 5,
			"Qualifying locations to the right of the selected location are unaffected before resolution"):
		runtime.shutdown()
		return false
	if not assert_test_equal(runtime.data.encounter_deck_list.general_deck.deck_cards, [wrath_template],
			"Wrath's source template remains available in the General deck"):
		runtime.shutdown()
		return false
	await runtime.turns.trigger_phase("EndOfTurn")
	if not assert_test_true(location.lingering_effects.is_empty(),
			"Wrath must expire after its end-of-turn effect resolves"):
		runtime.shutdown()
		return false
	if not assert_test_equal(_opponent_cards_at_location(runtime, 0).size(), 0,
			"End of this turn destroys every creature at the leftmost qualifying location"):
		runtime.shutdown()
		return false
	if not assert_test_equal(_opponent_cards_at_location(runtime, 1).size(), 5,
			"Creatures at the other qualifying location survive the location-bound delayed effect"):
		runtime.shutdown()
		return false
	var player_graveyard: Array[CardData] = runtime.data.get_cards_in_zone(GameZone.e.GRAVEYARD_PLAYER)
	var opponent_graveyard: Array[CardData] = runtime.data.get_cards_in_zone(GameZone.e.GRAVEYARD_OPPONENT)
	if not assert_test_equal([player_graveyard.size(), opponent_graveyard.size()], [4, 1],
			"Wrath sends all four player creatures and the opponent creature to their owners' graveyards"):
		runtime.shutdown()
		return false
	if not assert_test_true(wrath not in player_graveyard and wrath not in opponent_graveyard,
			"Expiring Wrath does not enter either graveyard"):
		runtime.shutdown()
		return false
	runtime.shutdown()
	return true

func _prepare_wrath_location(runtime: MatchRuntime) -> CardData:
	var template: CardData = _wrath_of_above_template()
	runtime.data.encounter_deck_list.general_deck = DeckList.new([template])
	runtime.data.get_combat_location(0).base_danger.value = 5
	for index: int in range(4):
		_runtime_creature(runtime, "Wrath setup %d" % index, GameZone.e.LOCATION_1_PLAYER_CAMP, true)
	_set_lieutenant_budgets(runtime, [1, 1, 1])
	await runtime.opponent_ai._execute_general_responses()
	var effects: Array[CardData] = runtime.data.get_combat_location(0).lingering_effects
	return effects[0] if effects.size() == 1 else null

class _PreventCaptureSacrifice extends ReplacementEffect:
	func applies_to_specific(context: Dictionary, _runtime: MatchRuntime) -> bool:
		return context.get("Cause") == "Sacrifice" and source_card_data in context.get("Targets", [])

	func apply_modification(context: Dictionary, _runtime: MatchRuntime) -> Dictionary:
		context["event_was_replaced"] = true
		return context

func test_wrath_of_above_capture_before_end_cancels() -> bool:
	for by_player: bool in [true, false]:
		var runtime := MatchRuntime.new(_RuntimePresentation.new())
		var passed: bool = await _check_wrath_capture_before_end(runtime, by_player)
		runtime.shutdown()
		if not passed:
			return false
	return true

func _check_wrath_capture_before_end(runtime: MatchRuntime, by_player: bool) -> bool:
	var wrath: CardData = await _prepare_wrath_location(runtime)
	if not assert_test_not_null(wrath, "Wrath must be cast before capture"):
		return false
	await runtime.outcomes.capture(0, by_player)
	if not assert_test_true(wrath not in runtime.data.get_combat_location(0).lingering_effects,
			"Capture by either side must remove Wrath"):
		return false
	var survivor: CardData = _runtime_creature(runtime, "Post-capture creature", GameZone.e.LOCATION_1_PLAYER_CAMP, true)
	var neighbor: CardData = _runtime_creature(runtime, "Capture neighbor", GameZone.e.LOCATION_2_OPPONENT_CAMP, false)
	await runtime.turns.trigger_phase("EndOfTurn")
	return assert_test_equal([survivor.current_zone, neighbor.current_zone],
		[GameZone.e.LOCATION_1_PLAYER_CAMP, GameZone.e.LOCATION_2_OPPONENT_CAMP],
		"Cancelled Wrath must not destroy post-capture creatures or neighboring creatures")

func test_wrath_of_above_queued_end_of_turn_capture_cancels() -> bool:
	var runtime := MatchRuntime.new(_RuntimePresentation.new())
	var passed: bool = await _check_wrath_queued_capture(runtime)
	runtime.shutdown()
	return passed

func _check_wrath_queued_capture(runtime: MatchRuntime) -> bool:
	var wrath: CardData = await _prepare_wrath_location(runtime)
	if not assert_test_not_null(wrath, "Wrath must be cast before the end-of-turn event"):
		return false
	var survivor: CardData = _runtime_creature(runtime, "Protected from capture sacrifice",
		GameZone.e.LOCATION_1_PLAYER_CAMP, true)
	var prevention := _PreventCaptureSacrifice.new(survivor, {"EventType": EffectType.Type.MOVE_CARD}, {})
	runtime.replacements.register_replacement_effect(prevention)
	var queued_at_signal: Array[bool] = []
	var observer: Callable = func(_card: CardData) -> void:
		var found: bool = false
		for queued: ResolvableQueue.QueuedResolvable in runtime.trigger_queue.get_all_resolvables():
			found = found or (queued.source_card_data == wrath and queued.ability is Dictionary
				and queued.ability.get("type") == "LingeringEndOfTurn")
		queued_at_signal.append(found)
		runtime.outcomes.apply_location_damage(0, 10, true)
	runtime.end_of_turn.connect(observer)
	await runtime.turns.trigger_phase("EndOfTurn")
	runtime.end_of_turn.disconnect(observer)
	runtime.replacements.unregister_replacement_effect(prevention)
	if not assert_test_equal(queued_at_signal, [true], "Capture must be caused after Wrath is actually queued"):
		return false
	if not assert_test_equal([runtime.data.player_points.value, runtime.data.get_combat_location(0).opponent_life.value],
			[0, 0], "Damage during ordinary end-turn abilities must not reopen the preceding capture window"):
		return false
	if not assert_test_equal(survivor.current_zone, GameZone.e.GRAVEYARD_PLAYER,
			"Wrath must resolve because its location was not captured before the end-turn phase"):
		return false
	if not assert_test_true(wrath not in runtime.data.get_combat_location(0).lingering_effects
			and not runtime.trigger_queue.has_resolvables(), "Resolved Wrath must expire and leave no queued entry"):
		return false
	await runtime.combat.resolve_zone(GameZone.e.COMBAT_PLAYER_2)
	return assert_test_equal(runtime.data.player_points.value, 1,
		"The still-lethal location must be captured after the next combat")

func test_wrath_of_above_survives_combat_while_hand_expires() -> bool:
	var runtime := MatchRuntime.new(_RuntimePresentation.new())
	var passed: bool = await _check_wrath_survives_combat(runtime)
	runtime.shutdown()
	return passed

func _check_wrath_survives_combat(runtime: MatchRuntime) -> bool:
	var wrath: CardData = await _prepare_wrath_location(runtime)
	if not assert_test_not_null(wrath, "Wrath must be placed before combat"):
		return false
	var hand: CardData = runtime.createCardData(_necromancers_hand_template(), GameZone.e.HAND_AGGRO, false)
	await runtime._executeCardPlay(hand, [], GameZone.e.COMBAT_OPPONENT_1)
	var location: CombatLocationData = runtime.data.get_combat_location(0)
	if not assert_test_true(hand in location.lingering_effects and wrath in location.lingering_effects,
			"Both real Lingering cards must coexist at the chosen location"):
		return false
	var opponent: CardData = _runtime_creature(runtime, "Wrath opponent survivor", GameZone.e.LOCATION_1_OPPONENT_CAMP, false)
	var neighbor: CardData = _runtime_creature(runtime, "Wrath combat neighbor", GameZone.e.LOCATION_2_PLAYER_CAMP, true)
	for player_side: bool in [true, false]:
		var fighter: CardData = _runtime_creature(runtime, "Wrath combat fighter",
			GameZone.combat_zone_for(0, player_side), player_side, 0)
		fighter._toughness = 5
	await runtime.combat.resolve_zone(GameZone.e.COMBAT_PLAYER_1)
	if not assert_test_true(location.isCombatResolved.value and location.player_life.value > 0
			and location.opponent_life.value > 0, "Combat must complete without capture"):
		return false
	if not assert_test_equal(location.lingering_effects, [wrath],
			"Combat expires Necromancer's Hand independently while Wrath remains"):
		return false
	if not assert_test_equal(_opponent_cards_at_location(runtime, 0).size(), 7,
			"Noncapturing combat must not prematurely destroy either side's creatures"):
		return false
	await runtime.turns.trigger_phase("EndOfTurn")
	if not assert_test_true(location.lingering_effects.is_empty() and _opponent_cards_at_location(runtime, 0).is_empty(),
			"Wrath expires and destroys the remaining creatures at end of turn"):
		return false
	return assert_test_equal([opponent.current_zone, neighbor.current_zone],
		[GameZone.e.GRAVEYARD_OPPONENT, GameZone.e.LOCATION_2_PLAYER_CAMP],
		"End-of-turn destruction includes the opponent but not the neighboring location")

func test_wrath_of_above_neighbor_capture_does_not_cancel() -> bool:
	var runtime := MatchRuntime.new(_RuntimePresentation.new())
	var passed: bool = await _check_wrath_neighbor_capture(runtime)
	runtime.shutdown()
	return passed

func _check_wrath_neighbor_capture(runtime: MatchRuntime) -> bool:
	var wrath: CardData = await _prepare_wrath_location(runtime)
	if not assert_test_not_null(wrath, "Wrath must be placed before the neighboring capture"):
		return false
	await runtime.outcomes.capture(1, true)
	if not assert_test_equal(runtime.data.get_combat_location(0).lingering_effects, [wrath],
			"Capturing a different location must not cancel Wrath"):
		return false
	var neighbor: CardData = _runtime_creature(runtime, "Neighbor after capture",
		GameZone.e.LOCATION_2_PLAYER_CAMP, true)
	await runtime.turns.trigger_phase("EndOfTurn")
	return assert_test_true(_opponent_cards_at_location(runtime, 0).is_empty()
			and runtime.data.get_combat_location(0).lingering_effects.is_empty()
			and neighbor.current_zone == GameZone.e.LOCATION_2_PLAYER_CAMP,
			"Wrath still resolves at its own location without affecting the captured neighbor")

class _CaptureDeferralPresentation extends _RuntimePresentation:
	var on_move: Callable
	var on_begin_combat: Callable

	func begin_combat() -> void:
		if on_begin_combat.is_valid():
			on_begin_combat.call()

	func move_card(card: CardData, origin: GameZone.e, destination: GameZone.e, _index: int) -> void:
		if on_move.is_valid():
			on_move.call(card, origin, destination)

func test_combat_capture_deferral_active_location_queued_first() -> bool:
	return await _run_combat_capture_deferral([1, 0])

func test_combat_capture_deferral_neighbor_queued_first() -> bool:
	return await _run_combat_capture_deferral([0, 1])

func test_combat_capture_deferral_shutdown_clears_pending() -> bool:
	for order: Array in [[1, 0], [0, 1]]:
		if not await _run_combat_capture_deferral(order, true):
			return false
	return true

func _run_combat_capture_deferral(order: Array, cancel_at_neighbor: bool = false) -> bool:
	var port := _CaptureDeferralPresentation.new()
	# Any unexpected player prompt must be detected, not silently answered.
	port.suspended = true
	var runtime := MatchRuntime.new(port)
	var passed: bool = await _check_combat_capture_deferral(runtime, port, order, cancel_at_neighbor)
	port.on_move = Callable()
	runtime.shutdown()
	return passed

func _check_combat_capture_deferral(runtime: MatchRuntime, port: _CaptureDeferralPresentation,
		order: Array, cancel_at_neighbor: bool) -> bool:
	# B is location 0; A is location 1. Cast the real cards, but move Wrath's
	# qualifying creatures aside so Hand has exactly three eligible grave cards.
	var wrath: CardData = await _prepare_wrath_location(runtime)
	if not assert_test_not_null(wrath, "B must have the real Wrath before combat"):
		return false
	for card: CardData in runtime.data.get_cards_in_zone(GameZone.e.LOCATION_1_PLAYER_CAMP).duplicate():
		await runtime.execute_move_card(card, GameZone.e.LOCATION_3_PLAYER_CAMP)
	var hand: CardData = runtime.createCardData(_necromancers_hand_template(), GameZone.e.HAND_AGGRO, false)
	await runtime._executeCardPlay(hand, [], GameZone.e.COMBAT_OPPONENT_2)
	var a: CombatLocationData = runtime.data.get_combat_location(1)
	var b: CombatLocationData = runtime.data.get_combat_location(0)
	if not assert_test_equal(a.lingering_effects, [hand], "Hand must be attached to A"):
		return false
	var stealable: Array[CardData] = []
	for index: int in range(3):
		stealable.append(_runtime_creature(runtime, "Deferral grave %d" % index,
			GameZone.e.GRAVEYARD_PLAYER, true, 1))
	var fighter: CardData = _runtime_creature(runtime, "A unblocked attacker",
		GameZone.e.COMBAT_OPPONENT_2, false, 3)
	var a_victim: CardData = _runtime_creature(runtime, "A cleanup victim",
		GameZone.e.LOCATION_2_PLAYER_CAMP, true, 1)
	var b_victim: CardData = _runtime_creature(runtime, "B cleanup victim",
		GameZone.e.LOCATION_1_OPPONENT_CAMP, false, 1)
	await runtime.combat.start_zone(GameZone.e.COMBAT_PLAYER_2)

	var queued_orders: Array = []
	var captures: Array[int] = []
	var rested: Array[CardData] = []
	var b_snapshots: Array = []
	var a_cleanup_snapshots: Array = []
	var resume_snapshots: Array = []
	var survivor: Array[CardData] = []
	var striking: Callable = func(_card: CardData) -> void:
		# Queue both lethal captures during strikes, not in the pre-strike
		# trigger window (where captures must still resolve immediately).
		runtime.event_batch_depth += 1
		for index: int in order:
			runtime.outcomes.apply_location_damage(index, 10, index == 0)
			runtime.outcomes.collect_captures()
		queued_orders.append(runtime.outcomes._captures.map(
			func(pending) -> int: return pending.index))
		runtime.event_batch_depth -= 1
	var capturing: Callable = func(index: int, _by_player: bool) -> void:
		captures.append(index)
		if index == 0:
			b_snapshots.append([
				a.isCombatStarted, a.isCombatResolved.value,
				runtime.resolution.is_capture_cleanup_deferred(1),
				runtime.outcomes.is_capture_pending(1),
				a.lingering_effects == [hand], a_victim.current_zone,
				fighter.current_zone, b_victim.current_zone,
				b.lingering_effects.is_empty(),
			])
			if cancel_at_neighbor:
				runtime.shutdown()
			else:
				survivor.append(_runtime_creature(runtime, "B post-cleanup survivor",
					GameZone.e.LOCATION_1_PLAYER_CAMP, true, 1))
	port.on_move = func(card: CardData, _origin: GameZone.e, destination: GameZone.e) -> void:
		if card == fighter and destination == GameZone.e.LOCATION_2_OPPONENT_CAMP:
			resume_snapshots.append([
				captures.duplicate(), runtime.outcomes.is_capture_pending(0),
				b.opponent_life.value, runtime.data.player_points.value,
				b.lingering_effects.is_empty(),
			])
		if card == a_victim and destination == GameZone.e.GRAVEYARD_PLAYER:
			a_cleanup_snapshots.append([
				stealable.all(func(grave_card: CardData) -> bool:
					return grave_card.current_zone == GameZone.e.GRAVEYARD_OPPONENT),
				a.lingering_effects.is_empty(), a.isCombatResolved.value,
				captures.duplicate(), b.opponent_life.value, runtime.data.player_points.value,
			])
	runtime.outcomes.location_capturing.connect(capturing)
	runtime.strike.connect(striking)
	var on_rest: Callable = func(card: CardData) -> void: rested.append(card)
	runtime.card_rested.connect(on_rest)
	await runtime.combat.resolve_zone(GameZone.e.COMBAT_PLAYER_2)
	runtime.card_rested.disconnect(on_rest)
	runtime.outcomes.location_capturing.disconnect(capturing)
	runtime.strike.disconnect(striking)
	port.on_move = Callable()

	if not assert_test_equal(queued_orders, [order], "The fixture must exercise the requested pending capture order"):
		return false
	if not assert_test_equal(b_snapshots, [[true, false, true, true, true,
			GameZone.e.LOCATION_2_PLAYER_CAMP, GameZone.e.COMBAT_OPPONENT_2,
			GameZone.e.GRAVEYARD_OPPONENT, true]],
			"B cleanup and Wrath cancellation must finish while A remains active, pending and untouched"):
		return false
	if not assert_test_false(runtime.outcomes.has_pending_captures()
			or runtime.resolution.is_capture_cleanup_deferred(1),
			"Combat completion or cancellation must leave neither pending captures nor A's deferral"):
		return false
	if not assert_test_true(runtime.event_batch_depth == 0 and runtime.state_based_defer_depth == 0
			and not runtime.is_resolving_triggers and not port.visible
			and not port.calls.has("choice") and not port.calls.has("selection"),
			"Resolution must unwind its guards without player intervention"):
		return false
	if cancel_at_neighbor:
		if not assert_test_equal([captures, resume_snapshots, a_cleanup_snapshots], [[0], [], []],
				"Shutdown at B must stop combat return movement, Hand and deferred A cleanup"):
			return false
		return assert_test_equal([runtime.data.player_points.value, b.opponent_life.value,
			a_victim.current_zone, a.isCombatResolved.value,
			stealable.all(func(card: CardData) -> bool: return card.current_zone == GameZone.e.GRAVEYARD_PLAYER)],
			[0, 0, GameZone.e.LOCATION_2_PLAYER_CAMP, false, true],
			"Cancelled capture must not grant rewards/reset life or steal A's graveyard cards")
	if not assert_test_equal(resume_snapshots, [],
			"A captured fighter must be sacrificed before it can return to camp"):
		return false
	if not assert_test_false(a_victim in rested,
			"Capture cleanup must sacrifice camp creatures before they can rest"):
		return false
	if not assert_test_equal(a_cleanup_snapshots, [[true, true, false, [0], 10, 1]],
			"B's capture and all three Hand steals must precede A's first cleanup move"):
		return false
	if not assert_test_equal([captures, a.isCombatResolved.value, runtime.data.fight_result(1)],
			[[0, 1], true, -1], "Both captures must finish automatically after an actual opponent combat win"):
		return false
	await runtime.turns.trigger_phase("EndOfTurn")
	return assert_test_equal(survivor[0].current_zone, GameZone.e.LOCATION_1_PLAYER_CAMP,
		"B's cancelled Wrath must not destroy a creature created after its capture cleanup")

func test_combat_capture_deferral_attack_declared_capture_cancels_hand() -> bool:
	return await _run_pre_strike_capture_cancels_hand(TriggeredAbility.GameEventType.ATTACK_DECLARED)

func test_combat_capture_deferral_before_strike_capture_cancels_hand() -> bool:
	return await _run_pre_strike_capture_cancels_hand(TriggeredAbility.GameEventType.BEFORE_STRIKE)

func _run_pre_strike_capture_cancels_hand(event_type: TriggeredAbility.GameEventType) -> bool:
	var port := _CaptureDeferralPresentation.new()
	port.suspended = true
	var runtime := MatchRuntime.new(port)
	var passed: bool = await _check_pre_strike_capture_cancels_hand(runtime, port, event_type)
	port.on_begin_combat = Callable()
	runtime.shutdown()
	return passed

func _check_pre_strike_capture_cancels_hand(runtime: MatchRuntime, port: _CaptureDeferralPresentation,
		event_type: TriggeredAbility.GameEventType) -> bool:
	var hand: CardData = runtime.createCardData(_necromancers_hand_template(), GameZone.e.HAND_AGGRO, false)
	await runtime._executeCardPlay(hand, [], GameZone.e.COMBAT_OPPONENT_1)
	var location: CombatLocationData = runtime.data.get_combat_location(0)
	if not assert_test_equal(location.lingering_effects, [hand], "Hand must be attached before the pre-strike capture"):
		return false
	var stealable: Array[CardData] = []
	for index: int in range(3):
		stealable.append(_runtime_creature(runtime, "Pre-strike grave %d" % index,
			GameZone.e.GRAVEYARD_PLAYER, true, 1))
	var fighter: CardData = _runtime_creature(runtime, "Pre-strike capture attacker",
		GameZone.e.COMBAT_OPPONENT_1, false, 3)
	var ability := TriggeredAbility.new(fighter, event_type, EffectType.Type.DEAL_DAMAGE)
	if event_type == TriggeredAbility.GameEventType.ATTACK_DECLARED:
		ability.trigger_conditions[TriggeredAbility.TriggerCondition.VALID_CARD] = "Card.Self"
	# DealDamageEffect needs a pre-resolved target; LocationIndex makes the
	# resulting production damage event hit the location instead of that card.
	ability.effect_parameters = {
		"Targets": [fighter], "LocationIndex": 0, "NumDamage": 10, "PlayerDamage": true,
	}
	fighter.triggered_abilities.append(ability)
	ability.register_to_game(runtime)
	await runtime.combat.start_zone(GameZone.e.COMBAT_PLAYER_1)
	var captures: Array[int] = []
	var capture_snapshots: Array = []
	var resume_snapshots: Array = []
	var capturing: Callable = func(index: int, _by_player: bool) -> void:
		captures.append(index)
		capture_snapshots.append([
			location.isCombatStarted, location.isCombatResolved.value,
			location.lingering_effects.is_empty(), fighter.current_zone,
			runtime.data.fight_result(0),
		])
	port.on_begin_combat = func() -> void:
		resume_snapshots.append([
			captures.duplicate(), location.lingering_effects.is_empty(),
			runtime.outcomes.has_pending_captures(), runtime.data.player_points.value,
			location.opponent_life.value, fighter.current_zone,
		])
	runtime.outcomes.location_capturing.connect(capturing)
	await runtime.combat.resolve_zone(GameZone.e.COMBAT_PLAYER_1)
	runtime.outcomes.location_capturing.disconnect(capturing)
	port.on_begin_combat = Callable()
	# The synthetic pre-resolved target otherwise forms card -> ability -> card.
	ability.effect_parameters.erase("Targets")
	if not assert_test_true(ability.exhausted, "The real pre-strike triggered ability must resolve"):
		return false
	# Threshold damage leaves Hand and the attacker active until combat completes.
	if not assert_test_equal(resume_snapshots, [[[], false, false, 0, 0, GameZone.e.COMBAT_OPPONENT_1]],
			"Pre-strike lethal damage must not capture or cancel Hand before combat resumes"):
		return false
	if not assert_test_equal(capture_snapshots, [[false, true, true, GameZone.e.GRAVEYARD_OPPONENT, -1]],
			"Threshold capture must occur after combat completion and sacrifice cleanup"):
		return false
	if not assert_test_true(stealable.all(func(card: CardData) -> bool:
			return card.current_zone == GameZone.e.GRAVEYARD_OPPONENT),
			"Hand must still resolve for an opponent combat win before capture"):
		return false
	if not assert_test_equal([captures, runtime.data.fight_result(0), fighter.current_zone],
			[[0], -1, GameZone.e.GRAVEYARD_OPPONENT],
			"The fighter must strike before the post-combat capture"):
		return false
	if not assert_test_equal([runtime.data.player_points.value, fighter.current_zone, location.opponent_life.value],
			[1, GameZone.e.GRAVEYARD_OPPONENT, 10], "The later window must capture and clean up the attacker"):
		return false
	return assert_test_true(location.isCombatResolved.value and location.lingering_effects.is_empty()
		and not runtime.outcomes.has_pending_captures()
		and not runtime.resolution.is_capture_cleanup_deferred(0)
		and not port.calls.has("choice") and not port.calls.has("selection"),
		"Pre-strike capture must settle automatically without stale deferrals or player prompts")

func test_pre_strike_capture_preserved_fighter_cannot_strike() -> bool:
	var runtime := MatchRuntime.new(_RuntimePresentation.new())
	var fighter: CardData = _runtime_creature(runtime, "Protected fighter",
		GameZone.e.COMBAT_OPPONENT_1, false, 3)
	var prevention := _PreventCaptureSacrifice.new(fighter, {"EventType": EffectType.Type.MOVE_CARD}, {})
	runtime.replacements.register_replacement_effect(prevention)
	var on_attack: Callable = func(card: CardData) -> void:
		if card == fighter:
			runtime.outcomes.apply_location_damage(0, 10, true)
	runtime.attack_declared.connect(on_attack)
	await runtime.combat.resolve_zone(GameZone.e.COMBAT_PLAYER_1)
	runtime.attack_declared.disconnect(on_attack)
	var location: CombatLocationData = runtime.data.get_combat_location(0)
	# The protected fighter strikes before post-combat capture.
	var passed: bool = assert_test_equal(
		[fighter.current_zone, location.player_life.value, location.opponent_life.value, runtime.data.player_points.value],
		[GameZone.e.LOCATION_1_OPPONENT_CAMP, 10, 10, 1],
		"Post-combat capture must follow the fighter's strike")
	runtime.replacements.unregister_replacement_effect(prevention)
	passed = assert_test_equal(
		[fighter.current_zone, location.player_life.value, location.opponent_life.value, runtime.data.player_points.value],
		[GameZone.e.LOCATION_1_OPPONENT_CAMP, 10, 10, 1],
		"Capture must respect the sacrifice replacement and reset after the strike") and passed
	runtime.shutdown()
	return passed

func test_match_runtime_cost_selection_and_shutdown_without_scene() -> bool:
	var port := _RuntimePresentation.new()
	var runtime := MatchRuntime.new(port)
	var sacrifice: CardData = _runtime_creature(runtime, "Runtime sacrifice", GameZone.e.LOCATION_1_PLAYER_CAMP, true)
	_runtime_creature(runtime, "Ineligible opponent", GameZone.e.LOCATION_1_OPPONENT_CAMP, false)
	var entrant: CardData = _runtime_creature(runtime, "Runtime costly", GameZone.e.HAND_PLAYER, true)
	entrant.additionalCosts = [{"cost_type": "SacrificePermanent", "valid_card": "Creature+Card.YouCtrl", "count": 1}]
	port.selected_cards = [sacrifice]
	if not assert_test_true(await runtime.tryPlayCard(entrant), "Additional-cost selection must not require card views"):
		return false
	if not assert_test_true(port.request_seen == null and sacrifice.current_zone == GameZone.e.GRAVEYARD_PLAYER, "The sole eligible sacrifice must be paid without prompting"):
		return false
	_runtime_creature(runtime, "Runtime spell target", GameZone.e.LOCATION_1_OPPONENT_CAMP, false)
	var spell: CardData = _runtime_damage_spell(runtime)
	var gold: int = runtime.data.player_gold.value
	var results: Array[bool] = []
	port.suspended = true
	_runtime_cast_and_record(runtime, spell, results)
	if not assert_test_true(port.visible and runtime.interactions.is_busy(), "A cast must really be suspended at its target prompt"):
		return false
	runtime.shutdown()
	if not assert_test_equal(results, [false], "Shutdown must settle the suspended cast as unsuccessful"):
		return false
	if not assert_test_equal([spell.current_zone, runtime.data.player_gold.value], [GameZone.e.HAND_PLAYER, gold], "Cancelled selection must not pay or cast"):
		return false
	return assert_test_false(port.visible or runtime.interactions.is_busy(), "Shutdown must clean presentation before releasing its last session")

func _shared_free_spell_template() -> CardData:
	var template := CardData.new()
	template.cardName = "Shared free spell"
	template.addType(CardData.CardType.SPELL)
	template.goldCost = 9
	template.x_cost_count = 1
	template.min_x = 1
	template.additionalCosts = [{"cost_type": "SacrificePermanent", "valid_card": "Creature", "count": 1}]
	template.spell_effects = [
		{"effect_type": EffectType.Type.HEAL, "effect_parameters": {
			"Amount": 1, "ValidTargets": "Graveyard.Player+Relic", "Optional": true}},
		{"effect_type": EffectType.Type.DEAL_DAMAGE, "effect_parameters": {
			"NumDamage": 2, "ValidTargets": "Creature"}}
	]
	return template

func test_shared_effect_cast_free_targets_and_parent_without_scene() -> bool:
	for nested: bool in [false, true]:
		var port := _XCostPresentation.new()
		var runtime := MatchRuntime.new(port)
		runtime.data.player_gold.value = 0
		var target: CardData = _runtime_creature(runtime, "Free target", GameZone.e.LOCATION_1_PLAYER_CAMP, true, 20)
		_runtime_creature(runtime, "Other free target", GameZone.e.LOCATION_2_PLAYER_CAMP, true, 20)
		var origin: GameZone.e = GameZone.e.DECK_PLAYER if nested else GameZone.e.GRAVEYARD_PLAYER
		var spell: CardData = runtime.createCardData(_shared_free_spell_template(), origin, true)
		spell.x_value = 3
		port.selected_cards = [target]
		var result: OperationResult
		if nested:
			result = await runtime.interactions.run(InteractionCoordinator.Kind.ABILITY,
				_shared_effect_cast_under_parent.bind(runtime, spell))
		else:
			result = await EffectFactory.execute_effect(EffectType.Type.CAST, {"Target": "Self"}, spell, runtime)
		var damage_records: Array = result.events.filter(func(record: Dictionary) -> bool:
			return record.get("event_type") == EffectType.Type.DEAL_DAMAGE)
		var passed: bool = assert_test_equal([result.status, spell.current_zone, spell.x_value,
				runtime.data.player_gold.value, target.damage, port.cast_preparations,
				port.calls.count("selection"), port.calls.count("x"), damage_records.size(), runtime.interactions.is_busy()],
				[OperationResult.Status.COMPLETED, GameZone.e.GRAVEYARD_PLAYER, 0, 0, 2, 1, 1, 0, 1, false],
				"Free effect casts from containers must prompt only for spell targets and preserve nested records")
		runtime.shutdown()
		if not passed:
			return false
	return true

func _shared_effect_cast_under_parent(_session: InteractionCoordinator.Session, runtime: MatchRuntime, spell: CardData) -> OperationResult:
	return await EffectFactory.execute_effect(EffectType.Type.CAST, {"Target": "Self"}, spell, runtime)

func test_shared_cast_random_slots_and_admin_without_scene() -> bool:
	var port := _XCostPresentation.new()
	var runtime := MatchRuntime.new(port)
	runtime.data.player_gold.value = 0
	var target: CardData = _runtime_creature(runtime, "Random candidate", GameZone.e.LOCATION_1_PLAYER_CAMP, true, 20)
	_runtime_creature(runtime, "Other random candidate", GameZone.e.LOCATION_2_PLAYER_CAMP, true, 20)
	var template: CardData = _shared_free_spell_template()
	template.castingConditions = ["YouCtrl+MissingSubtype"]
	var admin: CardData = runtime.createCardData(template, GameZone.e.HAND_PLAYER, true)
	var played: bool = await runtime.casting.play_admin(admin, GameZone.e.LOCATION_1_PLAYER_CAMP, true)
	var damage_records: Array = port.records.filter(func(record: Dictionary) -> bool:
		return record.get("event_type") == EffectType.Type.DEAL_DAMAGE)
	var passed: bool = assert_test_equal([played, admin.x_value, admin.played_by_general,
			admin.current_zone, damage_records.size(), port.cast_preparations, port.calls.count("selection")],
			[true, 0, true, GameZone.e.GRAVEYARD_PLAYER, 1, 0, 0],
			"Admin uses shared random slots, bypasses conditions and costs, and never opens casting UI")
	var blocked: CardData = runtime.createCardData(template, GameZone.e.DECK_PLAYER, true)
	var rejected: OperationResult = await runtime.casting.cast(blocked, GameZone.e.UNKNOWN, null,
		CardCastCoordinator.Mode.EFFECT, null, null, true)
	passed = assert_test_equal([rejected.status, blocked.current_zone],
		[OperationResult.Status.FAILED, GameZone.e.DECK_PLAYER],
		"Only admin, not ordinary free effect casts, bypasses casting conditions") and passed
	template.castingConditions = []
	template.spell_effects[0]["effect_parameters"]["ValidTargets"] = "Creature"
	var spell: CardData = runtime.createCardData(template, GameZone.e.DECK_PLAYER, true)
	var selections := MatchSelections.CardPlaySelections.new()
	selections.spell_targets = [null, target]
	target.damage = 3
	var result: OperationResult = await runtime.casting.cast(spell, GameZone.e.UNKNOWN, selections,
		CardCastCoordinator.Mode.EFFECT, null, null, true)
	passed = assert_test_equal([result.status, target.damage, selections.spell_targets,
			port.cast_preparations, port.calls.count("selection"), runtime.data.player_gold.value],
			[OperationResult.Status.COMPLETED, 5, [null, target], 0, 0, 0],
			"Explicit skipped slots and targets must take precedence over random selection") and passed
	runtime.shutdown()
	return passed

func test_shared_cast_rejects_unapproved_parents_without_scene() -> bool:
	var runtime := MatchRuntime.new(_RuntimePresentation.new())
	var other := MatchRuntime.new(_RuntimePresentation.new())
	var card: CardData = _runtime_creature(runtime, "Owned cast", GameZone.e.HAND_PLAYER, true)
	var foreign_card: CardData = _runtime_creature(other, "Foreign cast", GameZone.e.HAND_PLAYER, true)
	var context := ResolutionContext.new()
	context.bind_interaction(runtime.interactions)
	var completed_context := ResolutionContext.new()
	var parents: Array[InteractionCoordinator.Session] = []
	var statuses: Variant = await runtime.interactions.run(InteractionCoordinator.Kind.ABILITY,
		_shared_rejected_casts.bind(runtime, other, card, foreign_card, context, completed_context, parents))
	var stale: OperationResult = await runtime.casting.cast(card, GameZone.e.UNKNOWN, null,
		CardCastCoordinator.Mode.EFFECT, null, parents[0])
	var passed: bool = assert_test_equal([statuses, stale.status, card.current_zone, foreign_card.current_zone],
		[[OperationResult.Status.FAILED, OperationResult.Status.FAILED, OperationResult.Status.FAILED],
			OperationResult.Status.CANCELLED, GameZone.e.HAND_PLAYER, GameZone.e.HAND_PLAYER],
		"Casts must not adopt a busy root, a foreign parent, a stale parent or an unrelated lifetime context")
	var resumed: OperationResult = await runtime.casting.cast(card, GameZone.e.UNKNOWN, null,
		CardCastCoordinator.Mode.EFFECT, completed_context)
	passed = assert_test_equal([resumed.status, card.current_zone],
		[OperationResult.Status.COMPLETED, GameZone.e.LOCATION_1_PLAYER_CAMP],
		"A completed, uncancelled match scope remains valid for queued casts with no active parent") and passed
	runtime.shutdown()
	other.shutdown()
	return passed

func _shared_rejected_casts(session: InteractionCoordinator.Session, runtime: MatchRuntime, other: MatchRuntime,
		card: CardData, foreign_card: CardData, context: ResolutionContext, completed_context: ResolutionContext,
		parents: Array[InteractionCoordinator.Session]) -> Array:
	parents.append(session)
	completed_context.bind_interaction(runtime.interactions)
	var busy: OperationResult = await runtime.casting.cast(card)
	var foreign: OperationResult = await other.casting.cast(foreign_card, GameZone.e.UNKNOWN, null,
		CardCastCoordinator.Mode.EFFECT, null, session)
	var unrelated: OperationResult = await runtime.casting.cast(card, GameZone.e.UNKNOWN, null,
		CardCastCoordinator.Mode.EFFECT, context, session)
	return [busy.status, foreign.status, unrelated.status]

func test_fight_results_control_combat_draw_and_reset_without_scene() -> bool:
	for side: int in [1, -1, 0]:
		var runtime := MatchRuntime.new(_RuntimePresentation.new())
		var drawn: CardData = _runtime_creature(runtime, "Draw fixture", GameZone.e.DECK_PLAYER, true, 1)
		if side != 0:
			_runtime_creature(runtime, "Unblocked fighter", GameZone.combat_zone_for(0, side == 1), side == 1, 2)
		var seen: Array = []
		var on_end: Callable = func(_card: CardData, _zone: GameZone.e) -> void:
			seen.append([drawn.current_zone, runtime.data.fights_won_this_turn(true), runtime.data.fights_won_this_turn(false)])
		runtime.end_of_combat.connect(on_end)
		await runtime.combat.resolve_zone(GameZone.e.COMBAT_PLAYER_1)
		await runtime.combat.resolve_zone(GameZone.e.COMBAT_OPPONENT_1)
		runtime.end_of_combat.disconnect(on_end)
		var expected_zone: GameZone.e = GameZone.e.HAND_PLAYER if side == 1 else GameZone.e.DECK_PLAYER
		var expected_player: int = 1 if side == 1 else 0
		var expected_opponent: int = 1 if side == -1 else 0
		var passed: bool = assert_test_equal(seen, [[expected_zone, expected_player, expected_opponent]],
			"Win draws before the end event; loss and tie do not draw, and the result is recorded once")
		runtime.data.start_new_turn()
		passed = assert_test_equal([runtime.data.fights_won_this_turn(true), runtime.data.fights_won_this_turn(false)],
			[0, 0], "New turn clears both controllers' fight results") and passed
		runtime.data.record_fight_result(0, 0, 2)
		runtime.data.reset_game()
		passed = assert_test_equal(runtime.data.fights_won_this_turn(false), 0,
			"Match reset clears fight results") and passed
		runtime.shutdown()
		if not passed:
			return false
	return true

func test_fight_results_equal_nonzero_damage_without_scene() -> bool:
	var runtime := MatchRuntime.new(_RuntimePresentation.new())
	var drawn: CardData = _runtime_creature(runtime, "Tie draw fixture", GameZone.e.DECK_PLAYER, true, 1)
	var player_row: Array[CardData] = []
	var opponent_row: Array[CardData] = []
	for column: int in range(2):
		var player: CardData = _runtime_creature(runtime, "Player tie fighter",
			GameZone.e.COMBAT_PLAYER_1, true, 2 if column == 0 else 0)
		var opponent: CardData = _runtime_creature(runtime, "Opponent tie fighter",
			GameZone.e.COMBAT_OPPONENT_1, false, 2 if column == 1 else 0)
		player._toughness = 10
		opponent._toughness = 10
		player_row.append(player)
		opponent_row.append(opponent)
	await runtime.combat.start_zone(GameZone.e.COMBAT_PLAYER_1)
	await runtime.execute_move_card(player_row[1], GameZone.e.LOCATION_1_PLAYER_CAMP)
	await runtime.execute_move_card(opponent_row[0], GameZone.e.LOCATION_1_OPPONENT_CAMP)
	await runtime.combat.resolve_zone(GameZone.e.COMBAT_PLAYER_1)
	var passed: bool = assert_test_equal([
			runtime.combat._player_location_damage, runtime.combat._opponent_location_damage,
			runtime.data.fights_won_this_turn(true), runtime.data.fights_won_this_turn(false), drawn.current_zone],
			[2, 2, 0, 0, GameZone.e.DECK_PLAYER],
			"Equal nonzero location combat damage is a tie with no draw")
	runtime.shutdown()
	return passed

func test_fight_results_prevention_controller_and_cancellation_without_scene() -> bool:
	var runtime := MatchRuntime.new(_RuntimePresentation.new())
	var fighter: CardData = _runtime_creature(runtime, "Prevented fighter", GameZone.e.COMBAT_PLAYER_1, true, 3)
	var replacement := _CancelLocationDamageReplacement.new(fighter, {"EventType": EffectType.Type.DEAL_DAMAGE}, {})
	runtime.replacements.register_replacement_effect(replacement)
	await runtime.combat.resolve_zone(GameZone.e.COMBAT_PLAYER_1)
	runtime.replacements.unregister_replacement_effect(replacement)
	if not assert_test_equal([runtime.data.fights_won_this_turn(true), runtime.data.fight_result(0)], [0, 0],
			"Prevented location damage produces a tie, not a win"):
		runtime.shutdown()
		return false
	var controlled: CardData = _runtime_creature(runtime, "Changed controller", GameZone.e.COMBAT_PLAYER_2, true, 2)
	controlled.playerControlled = false
	await runtime.combat.resolve_zone(GameZone.e.COMBAT_PLAYER_2)
	if not assert_test_equal([runtime.data.fights_won_this_turn(true), runtime.data.fights_won_this_turn(false),
			runtime.data.get_combat_location(1).opponent_life.value],
			[1, 0, 8], "Damage and the fight result follow the combat row even if the fighter's controller changes"):
		runtime.shutdown()
		return false
	var copy: GameData = runtime.data.duplicate_state()
	var serialized: Dictionary = runtime.data.serialize()
	var state: Dictionary = runtime.data.get_game_state()
	if not assert_test_equal([copy.fights_won_this_turn(true), copy.fights_won_this_turn(false),
			serialized["fight_results"], state["fight_results"]],
			[1, 0, {0: 0, 1: 1}, {0: 0, 1: 1}],
			"Copied and serialized game state must retain the fight results"):
		runtime.shutdown()
		return false
	runtime.data.start_new_turn()
	if not assert_test_equal([copy.fights_won_this_turn(true), serialized["fight_results"], state["fight_results"]],
			[1, {0: 0, 1: 1}, {0: 0, 1: 1}], "Fight result snapshots must not share the live results dictionary"):
		runtime.shutdown()
		return false
	runtime.shutdown()
	var cancelled := MatchRuntime.new(_RuntimePresentation.new())
	_runtime_creature(cancelled, "Cancelled fighter", GameZone.e.COMBAT_PLAYER_1, true, 2)
	var cancel_on_strike: Callable = func(_card: CardData) -> void: cancelled.shutdown()
	cancelled.strike.connect(cancel_on_strike)
	await cancelled.combat.resolve_zone(GameZone.e.COMBAT_PLAYER_1)
	cancelled.strike.disconnect(cancel_on_strike)
	var passed: bool = assert_test_equal([cancelled.data.fights_won_this_turn(true), cancelled.data.fights_won_this_turn(false)],
		[0, 0], "Cancelled combat must not award a fight win")
	cancelled.shutdown()
	return passed

func _recycle_x_fixture() -> CardData:
	return CardLoaderAL.parse_card_data(
		"Name:Recycle X fixture\nManaCost:X\nMaxX:3\nPower:2X\nToughness:2X\nTypes:Creature\n" +
		"AC:$ Recycle | Amount$ 5X")

func test_recycle_x_cost_preflight_replacement_and_selection() -> bool:
	var template: CardData = _ritualist_template()
	if not assert_test_not_null(template, "Recycle X syntax must parse"):
		return false
	var port := _XCostPresentation.new()
	var runtime := MatchRuntime.new(port)
	runtime.data.player_gold.value = 5
	var caster: CardData = runtime.createCardData(template, GameZone.e.HAND_PLAYER, true)
	var cards: Array[CardData] = []
	for index: int in range(5):
		cards.append(_runtime_creature(runtime, "Recycle payment %d" % index, GameZone.e.GRAVEYARD_PLAYER, true))
	port.records.clear()
	var changes: Array[String] = []
	var dirty_observer: Callable = func() -> void: changes.append("card")
	var zone_observer: Callable = func(_card: CardData, _origin: GameZone.e, _destination: GameZone.e) -> void:
		changes.append("zone")
	var gold_observer: Callable = func(_value: float, _old: float) -> void: changes.append("gold")
	caster.dirty_data.connect(dirty_observer)
	runtime.card_changed_zones.connect(zone_observer)
	runtime.data.player_gold.value_changed.connect(gold_observer)
	var invalid := MatchSelections.CardPlaySelections.new()
	invalid.x_value = 2
	var played: bool = await runtime.tryPlayCard(caster, GameZone.e.LOCATION_1_PLAYER_CAMP, invalid)
	if not assert_test_equal([played, caster.x_value, caster.current_zone, runtime.data.player_gold.value,
			runtime.data.get_cards_in_zone(GameZone.e.GRAVEYARD_PLAYER).duplicate(), port.records.size(), changes],
			[false, 0, GameZone.e.HAND_PLAYER, 5, cards, 0, []],
			"Ten required cards with only five available must reject before any payment event"):
		runtime.shutdown()
		return false
	port.selected_x = -1
	if not assert_test_false(await runtime.tryPlayCard(caster, GameZone.e.LOCATION_1_PLAYER_CAMP),
			"Cancelling X must leave the payment unstarted"):
		runtime.shutdown()
		return false
	if not assert_test_equal([port.maximum_seen, runtime.data.player_gold.value, caster.current_zone,
			caster.x_value, runtime.data.get_cards_in_zone(GameZone.e.GRAVEYARD_PLAYER).duplicate(),
			port.records.size(), changes],
			[1, 5, GameZone.e.HAND_PLAYER, 0, cards, 0, []],
			"The X prompt is capped by recyclable cards and cancellation must not mutate payment state"):
		runtime.shutdown()
		return false
	caster.dirty_data.disconnect(dirty_observer)
	runtime.card_changed_zones.disconnect(zone_observer)
	runtime.data.player_gold.value_changed.disconnect(gold_observer)
	var redirect := _RedirectMoveReplacementEffect.new(cards[0], {"EventType": EffectType.Type.MOVE_CARD}, {})
	var prevent := _CancelHealReplacementEffect.new(cards[1], {"EventType": EffectType.Type.RECYCLE_CARD}, {})
	runtime.replacements.register_replacement_effect(redirect)
	runtime.replacements.register_replacement_effect(prevent)
	port.selected_x = 1
	played = await runtime.tryPlayCard(caster, GameZone.e.LOCATION_1_PLAYER_CAMP)
	runtime.replacements.unregister_replacement_effect(redirect)
	runtime.replacements.unregister_replacement_effect(prevent)
	var recycle_records: int = 0
	for record: Dictionary in port.records:
		if record.get("event_type") == EffectType.Type.RECYCLE_CARD:
			recycle_records += 1
	var passed: bool = assert_test_equal([played, caster.x_value, caster.power, caster.toughness,
			runtime.data.player_gold.value, cards[0].current_zone, cards[1].current_zone,
			runtime.data.get_cards_in_zone(GameZone.e.EXILE_PLAYER).size(), recycle_records],
			[true, 1, 2, 2, 4, GameZone.e.HAND_PLAYER, GameZone.e.GRAVEYARD_PLAYER, 3, 4],
			"Redirected and prevented payment events count as paid; remaining events use normal resolution")
	runtime.shutdown()
	return passed

func test_recycle_x_cost_general_tracked_exile_scope() -> bool:
	var runtime := MatchRuntime.new(_XCostPresentation.new())
	var tracker: CardData = runtime.createCardData(_graveyard_template(), GameZone.e.LOCATION_1_OPPONENT_CAMP, false)
	for index: int in range(5):
		var tracked: CardData = _runtime_creature(runtime, "Tracked payment %d" % index, GameZone.e.EXILE_OPPONENT, false)
		runtime.data.track_exiled_card(tracked, tracker)
	var card: CardData = runtime.createCardData(_ritualist_template(), GameZone.e.HAND_COMMANDER, false)
	_set_lieutenant_budgets(runtime, [1, 1, 1])
	var other_location: GameZone.e = GameZone.e.COMBAT_OPPONENT_2
	if not assert_test_equal([
			runtime.payment.maximum_affordable_x(card, 3, [], other_location, false),
			runtime.payment.maximum_affordable_x(card, 3, [], other_location, true)
		], [-1, 1], "Only a General may use another location's tracked exiles"):
		runtime.shutdown()
		return false
	var played: bool = await runtime.casting.play_general(card, other_location)
	var passed: bool = assert_test_equal([played, card.x_value, card.power,
			_tracked_exile_count(runtime, tracker), runtime.data.get_cards_in_zone(GameZone.e.EXILE_OPPONENT).size(),
			runtime.data.lieutenant_datas[0].gold.value], [true, 1, 2, 0, 5, 0],
			"General chooses the shared-budget and tracked-card maximum, untracking without moving exile cards")
	runtime.shutdown()
	return passed

func test_recycle_x_cost_zero_free_and_ai_failure() -> bool:
	var port := _XCostPresentation.new()
	var runtime := MatchRuntime.new(port)
	var template: CardData = CardLoaderAL.parse_card_data(
		"Name:Zero recycle fixture\nManaCost:X\nMaxX:3\nPower:1\nToughness:1\nTypes:Creature\n" +
		"AC:$ Recycle | Amount$ 5X")
	runtime.data.player_gold.value = 4
	var zero: CardData = runtime.createCardData(template, GameZone.e.HAND_PLAYER, true)
	port.selected_x = 0
	if not assert_test_true(await runtime.tryPlayCard(zero, GameZone.e.LOCATION_1_PLAYER_CAMP),
			"X=0 must be castable with no graveyard cards"):
		runtime.shutdown()
		return false
	var free: CardData = runtime.createCardData(template, GameZone.e.HAND_PLAYER, true)
	if not assert_test_true(await runtime.tryPlayCard(free, GameZone.e.LOCATION_1_PLAYER_CAMP, null, false),
			"A free cast must bypass Recycle"):
		runtime.shutdown()
		return false
	if not assert_test_equal([port.maximum_seen, zero.x_value, free.x_value, runtime.data.player_gold.value],
			[0, 0, 0, 4], "Zero and free casts cost no cards or gold"):
		runtime.shutdown()
		return false
	var admin: CardData = runtime.createCardData(template, GameZone.e.HAND_PLAYER, true)
	admin.x_value = 2
	if not assert_test_true(await runtime.casting.play_admin(admin, GameZone.e.LOCATION_1_PLAYER_CAMP, false),
			"Admin casts must bypass the Recycle cost"):
		runtime.shutdown()
		return false
	if not assert_test_equal([admin.x_value, runtime.data.player_gold.value], [0, 4],
			"Admin casting sets X to zero without spending gold"):
		runtime.shutdown()
		return false
	var blocked_template: CardData = CardLoaderAL.parse_card_data(
		"Name:Blocked recycle fixture\nManaCost:X\nPower:1\nToughness:1\nTypes:Creature\n" +
		"AC:$ Recycle | Amount$ X\nAC:$ SacrificePermanent | ValidCard$ Relic | Count 1")
	var lieutenant: LieutenantData = runtime.data.lieutenant_datas[0]
	lieutenant.gold.value = 1
	var blocked: CardData = runtime.createCardData(blocked_template, lieutenant.hand_zone, false)
	blocked.lieutenant_role = lieutenant.role
	await runtime.opponent_ai._execute_lieutenant_main_phase(lieutenant)
	if not assert_test_equal([blocked.current_zone, lieutenant.gold.value,
			runtime.opponent_ai._get_castable_cards([blocked], GameZone.e.COMBAT_OPPONENT_1).size()],
			[lieutenant.hand_zone, 1, 0], "A failed payment is excluded for the current turn"):
		runtime.shutdown()
		return false
	runtime.data.start_new_turn()
	var passed: bool = assert_test_equal(
		runtime.opponent_ai._get_castable_cards([blocked], GameZone.e.COMBAT_OPPONENT_1).size(),
		1, "The failure exclusion expires at the next turn")
	runtime.shutdown()
	return passed

func test_recycle_x_cost_lieutenant_uses_legal_maximum() -> bool:
	var runtime := MatchRuntime.new(_XCostPresentation.new())
	var lieutenant: LieutenantData = runtime.data.lieutenant_datas[0]
	lieutenant.gold.value = 4
	var caster: CardData = runtime.createCardData(_recycle_x_fixture(), lieutenant.hand_zone, false)
	caster.lieutenant_role = lieutenant.role
	for index: int in range(10):
		_runtime_creature(runtime, "Lieutenant recycle %d" % index, GameZone.e.GRAVEYARD_OPPONENT, false)
	await runtime.opponent_ai._execute_lieutenant_main_phase(lieutenant)
	var passed: bool = assert_test_equal([caster.current_zone, caster.x_value, caster.power, caster.toughness,
			lieutenant.gold.value, runtime.data.get_cards_in_zone(GameZone.e.EXILE_OPPONENT).size()],
			[GameZone.e.LOCATION_1_OPPONENT_CAMP, 2, 4, 4, 2, 10],
			"Lieutenant X is capped by available Recycle cards even with more gold")
	runtime.shutdown()
	return passed

func test_recycle_x_cost_stacks_with_x_and_reductions() -> bool:
	var template: CardData = CardLoaderAL.parse_card_data(
		"Name:Stacked recycle fixture\nManaCost:1XX\nMaxX:5\nPower:1\nToughness:1\nTypes:Creature\n" +
		"AC:$ Recycle | Amount$ 2X\nAC:$ Recycle | Amount$ X\nAC:$ CostReduction | Amount$ FightsWonThisTurn")
	if not assert_test_not_null(template, "Stacked Recycle and X costs must parse"):
		return false
	var runtime := MatchRuntime.new(_XCostPresentation.new())
	runtime.data.player_gold.value = 10
	var caster: CardData = runtime.createCardData(template, GameZone.e.HAND_PLAYER, true)
	for index: int in range(7):
		_runtime_creature(runtime, "Stacked recycle %d" % index, GameZone.e.GRAVEYARD_PLAYER, true)
	var destination: GameZone.e = GameZone.e.LOCATION_1_PLAYER_CAMP
	if not assert_test_equal([runtime.payment.recycle_x_multiplier(caster),
			runtime.payment.maximum_affordable_x(caster, 10, [], destination),
			runtime.payment.calculateActualCost(caster, [], destination, 2)],
			[3, 2, 5], "Recycle coefficients add while XX and fixed gold retain their own formula"):
		runtime.shutdown()
		return false
	var selected := MatchSelections.CardPlaySelections.new()
	selected.x_value = 2
	var played: bool = await runtime.tryPlayCard(caster, destination, selected)
	var passed: bool = assert_test_equal([played, caster.x_value, runtime.data.player_gold.value,
			runtime.data.get_cards_in_zone(GameZone.e.GRAVEYARD_PLAYER).size(),
			runtime.data.get_cards_in_zone(GameZone.e.EXILE_PLAYER).size()],
			[true, 2, 5, 1, 6], "A composed cost pays six cards and five gold")
	runtime.shutdown()
	return passed

func test_ritualist_real_x_casts_and_ai_limits() -> bool:
	for x: int in range(1, 4):
		var runtime := MatchRuntime.new(_XCostPresentation.new())
		runtime.data.player_gold.value = 6
		var caster: CardData = runtime.createCardData(_ritualist_template(), GameZone.e.HAND_PLAYER, true)
		# Two extra cards ensure the payment selects a subset rather than all candidates.
		for index: int in range(5 * x + 2):
			_runtime_creature(runtime, "Real Ritualist payment %d" % index, GameZone.e.GRAVEYARD_PLAYER, true)
		var selections := MatchSelections.CardPlaySelections.new()
		selections.x_value = x
		var played: bool = await runtime.tryPlayCard(caster, GameZone.e.LOCATION_1_PLAYER_CAMP, selections)
		var ok: bool = assert_test_equal([played, caster.x_value, caster.power, caster.toughness,
				runtime.data.player_gold.value, runtime.data.get_cards_in_zone(GameZone.e.GRAVEYARD_PLAYER).size(),
				runtime.data.get_cards_in_zone(GameZone.e.EXILE_PLAYER).size()],
				[true, x, 2 * x, 2 * x, 6 - x, 2, 5 * x],
				"Real Ritualist X=%d must pay exactly 5X cards and X gold for 2X/2X" % x)
		runtime.shutdown()
		if not ok:
			return false
	var capped_port := _XCostPresentation.new()
	var capped_runtime := MatchRuntime.new(capped_port)
	capped_runtime.data.player_gold.value = 10
	var capped: CardData = capped_runtime.createCardData(_ritualist_template(), GameZone.e.HAND_PLAYER, true)
	for index: int in range(20):
		_runtime_creature(capped_runtime, "Cap payment %d" % index, GameZone.e.GRAVEYARD_PLAYER, true)
	capped_port.records.clear()
	var over_cap := MatchSelections.CardPlaySelections.new()
	over_cap.x_value = 4
	var over_cap_played: bool = await capped_runtime.tryPlayCard(capped, GameZone.e.LOCATION_1_PLAYER_CAMP, over_cap)
	var cap_ok: bool = assert_test_equal([over_cap_played, capped.x_value, capped.current_zone,
			capped_runtime.data.player_gold.value, capped_runtime.data.get_cards_in_zone(GameZone.e.GRAVEYARD_PLAYER).size(),
			capped_port.records.size(), capped_runtime.payment.maximum_affordable_x(capped, 10, [],
				GameZone.e.LOCATION_1_PLAYER_CAMP)],
			[false, 0, GameZone.e.HAND_PLAYER, 10, 20, 0, 3],
			"X=4 must be rejected without payment even with enough gold and cards; the prompt cap is 3")
	capped_runtime.shutdown()
	if not cap_ok:
		return false
	# Test each independent AI bound: gold, available cards, and the printed cap.
	for scenario: Array in [[0, 20, -1], [4, 4, -1], [1, 20, 1], [6, 14, 2], [6, 20, 3]]:
		var runtime := MatchRuntime.new(_XCostPresentation.new())
		var lieutenant: LieutenantData = runtime.data.lieutenant_datas[0]
		lieutenant.gold.value = scenario[0]
		var caster: CardData = runtime.createCardData(_ritualist_template(), lieutenant.hand_zone, false)
		caster.lieutenant_role = lieutenant.role
		for index: int in range(scenario[1]):
			_runtime_creature(runtime, "AI Ritualist payment %d" % index, GameZone.e.GRAVEYARD_OPPONENT, false)
		var castable_before: int = runtime.opponent_ai._get_castable_cards([caster], GameZone.e.COMBAT_OPPONENT_1).size()
		await runtime.opponent_ai._execute_lieutenant_main_phase(lieutenant)
		var expected: int = scenario[2]
		var paid_x: int = maxi(0, expected)
		var ok: bool = assert_test_equal([castable_before, caster.current_zone, caster.x_value,
				caster.power, caster.toughness, lieutenant.gold.value,
				runtime.data.get_cards_in_zone(GameZone.e.EXILE_OPPONENT).size()],
				[0 if expected < 0 else 1,
				lieutenant.hand_zone if expected < 0 else GameZone.e.LOCATION_1_OPPONENT_CAMP,
				paid_x, 2 * paid_x, 2 * paid_x, scenario[0] - paid_x, 5 * paid_x],
				"AI must choose the minimum of gold, eligible-card and printed X limits: %s" % str(scenario))
		runtime.shutdown()
		if not ok:
			return false
	return true

func test_ritualist_minimum_rejection_and_free_casts() -> bool:
	for scenario: Array in [[5, 5, 0], [0, 5, 1], [5, 4, 1]]:
		var port := _XCostPresentation.new()
		var runtime := MatchRuntime.new(port)
		runtime.data.player_gold.value = scenario[0]
		var caster: CardData = runtime.createCardData(_ritualist_template(), GameZone.e.HAND_PLAYER, true)
		var cards: Array[CardData] = []
		for index: int in range(scenario[1]):
			cards.append(_runtime_creature(runtime, "MinX payment %d" % index, GameZone.e.GRAVEYARD_PLAYER, true))
		port.records.clear()
		var changes: Array[String] = []
		var zone_observer: Callable = func(_card: CardData, _origin: GameZone.e, _destination: GameZone.e) -> void:
			changes.append("zone")
		var gold_observer: Callable = func(_value: float, _old: float) -> void: changes.append("gold")
		var dirty_observer: Callable = func() -> void: changes.append("card")
		runtime.card_changed_zones.connect(zone_observer)
		runtime.data.player_gold.value_changed.connect(gold_observer)
		caster.dirty_data.connect(dirty_observer)
		var selections := MatchSelections.CardPlaySelections.new()
		selections.x_value = scenario[2]
		var destination: GameZone.e = GameZone.e.LOCATION_2_PLAYER_CAMP
		var maximum: int = runtime.payment.maximum_affordable_x(caster, scenario[0], [], destination)
		var castable: bool = runtime.payment.canPayCard(caster, destination)
		var played: bool = await runtime.tryPlayCard(caster, GameZone.e.LOCATION_2_PLAYER_CAMP, selections)
		var ok: bool = assert_test_equal([maximum, castable, played, caster.x_value, caster.current_zone,
				runtime.data.player_gold.value, runtime.data.get_cards_in_zone(GameZone.e.GRAVEYARD_PLAYER).duplicate(),
				runtime.data.get_cards_in_zone(GameZone.e.EXILE_PLAYER).size(), port.records.size(), changes],
				[1 if scenario[2] == 0 else -1, scenario[2] == 0,
				false, 0, GameZone.e.HAND_PLAYER, scenario[0], cards, 0, 0, []],
				"Invalid X or insufficient gold/cards must reject atomically: %s" % str(scenario))
		caster.dirty_data.disconnect(dirty_observer)
		runtime.card_changed_zones.disconnect(zone_observer)
		runtime.data.player_gold.value_changed.disconnect(gold_observer)
		runtime.shutdown()
		if not ok:
			return false
	var runtime := MatchRuntime.new(_XCostPresentation.new())
	runtime.data.player_gold.value = 0
	var free: CardData = runtime.createCardData(_ritualist_template(), GameZone.e.HAND_PLAYER, true)
	free.x_value = 2
	var free_played: bool = await runtime.tryPlayCard(free, GameZone.e.LOCATION_1_PLAYER_CAMP, null, false)
	var admin: CardData = runtime.createCardData(_ritualist_template(), GameZone.e.HAND_PLAYER, true)
	admin.x_value = 3
	var admin_played: bool = await runtime.casting.play_admin(admin, GameZone.e.LOCATION_2_PLAYER_CAMP, false)
	var ok: bool = assert_test_equal([free_played, free.x_value, free.current_zone, admin_played, admin.x_value,
			admin.current_zone, runtime.data.player_gold.value, runtime.data.get_cards_in_zone(GameZone.e.EXILE_PLAYER).size()],
			[true, 0, GameZone.e.LOCATION_1_PLAYER_CAMP, true, 0, GameZone.e.LOCATION_2_PLAYER_CAMP, 0, 0],
			"Free and admin casts ignore MinX and additional costs and reset stale X")
	runtime.shutdown()
	return ok

func test_ritualist_minimum_general_and_failed_cast_retry() -> bool:
	for scenario: Array in [[[0, 0, 0], 5, false, [0, 0, 0]],
			[[1, 0, 0], 4, false, [1, 0, 0]], [[0, 1, 0], 5, true, [0, 0, 0]]]:
		var port := _XCostPresentation.new()
		var runtime := MatchRuntime.new(port)
		var template: CardData = _ritualist_template()
		runtime.data.encounter_deck_list.general_deck = DeckList.new([template])
		_set_lieutenant_budgets(runtime, scenario[0])
		for index: int in range(scenario[1]):
			_runtime_creature(runtime, "General minimum %d" % index, GameZone.e.GRAVEYARD_OPPONENT, false)
		await runtime.opponent_ai._execute_general_responses()
		await runtime.opponent_ai._execute_general_responses()
		var found: Array[CardData] = []
		for card: CardData in runtime.data.get_cards_in_play():
			if card.cardName == template.cardName:
				found.append(card)
		var budgets: Array[int] = []
		for lieutenant: LieutenantData in runtime.data.lieutenant_datas:
			budgets.append(lieutenant.gold.value)
		var ok: bool = assert_test_equal([found.size(), port.cast_preparations, budgets,
				runtime.data.get_cards_in_zone(GameZone.e.HAND_COMMANDER).size(),
				runtime.data.get_cards_in_zone(GameZone.e.GRAVEYARD_OPPONENT).size(),
				runtime.data.get_cards_in_zone(GameZone.e.EXILE_OPPONENT).size()],
				[1 if scenario[2] else 0, 0, scenario[3], 0,
				0 if scenario[2] else scenario[1], 5 if scenario[2] else 0],
				"General checks both costs and does not repeat a response: %s" % str(scenario))
		if ok and scenario[2]:
			ok = assert_test_equal([found[0].x_value, found[0].power, found[0].played_by_general],
				[1, 2, true], "A legal General response pays at least X=1")
		runtime.shutdown()
		if not ok:
			return false
	# Force a post-legality failure by adding a separate, unpayable sacrifice.
	# This exercises the retry guard without changing the real card definition.
	for general: bool in [false, true]:
		var port := _XCostPresentation.new()
		var runtime := MatchRuntime.new(port)
		var template: CardData = _ritualist_template()
		template.additionalCosts.append({"cost_type": "SacrificePermanent", "valid_card": "Relic", "count": 1})
		_set_lieutenant_budgets(runtime, [1, 0, 0])
		for index: int in range(5):
			_runtime_creature(runtime, "Retry payment %d" % index, GameZone.e.GRAVEYARD_OPPONENT, false)
		var caster: CardData
		var lieutenant: LieutenantData = runtime.data.lieutenant_datas[0]
		if general:
			runtime.data.encounter_deck_list.general_deck = DeckList.new([template])
			await runtime.opponent_ai._execute_general_responses()
			await runtime.opponent_ai._execute_general_responses()
		else:
			caster = runtime.createCardData(template, lieutenant.hand_zone, false)
			caster.lieutenant_role = lieutenant.role
			await runtime.opponent_ai._execute_lieutenant_main_phase(lieutenant)
			await runtime.opponent_ai._execute_lieutenant_main_phase(lieutenant)
		var excluded: bool = runtime.opponent_ai._recycle_general_failures.has(template.cardName) if general \
			else runtime.opponent_ai._recycle_failures.has(caster)
		var ok: bool = assert_test_equal([excluded, port.cast_preparations, lieutenant.gold.value,
				runtime.data.get_cards_in_zone(GameZone.e.GRAVEYARD_OPPONENT).size(),
				runtime.data.get_cards_in_zone(GameZone.e.EXILE_OPPONENT).size()],
				[true, 0, 1, 5, 0], "A failed MinX payment is excluded without staging or spending")
		runtime.shutdown()
		if not ok:
			return false
	return true

func test_ritualist_recycle_local_tracked_scope() -> bool:
	var runtime := MatchRuntime.new(_XCostPresentation.new())
	var local_tracker: CardData = runtime.createCardData(_graveyard_template(), GameZone.e.LOCATION_1_OPPONENT_CAMP, false)
	var remote_tracker: CardData = runtime.createCardData(_graveyard_template(), GameZone.e.LOCATION_2_OPPONENT_CAMP, false)
	var local: Array[CardData] = []
	for index: int in range(4):
		var tracked: CardData = _runtime_creature(runtime, "Local tracked %d" % index, GameZone.e.EXILE_OPPONENT, false)
		runtime.data.track_exiled_card(tracked, local_tracker)
		local.append(tracked)
	var relic_template := CardData.new()
	relic_template.cardName = "Ordinary graveyard relic"
	relic_template.addType(CardData.CardType.RELIC)
	var relic: CardData = runtime.createCardData(relic_template, GameZone.e.GRAVEYARD_OPPONENT, false)
	var remote: CardData = _runtime_creature(runtime, "Remote tracked", GameZone.e.EXILE_OPPONENT, false)
	runtime.data.track_exiled_card(remote, remote_tracker)
	var untracked: CardData = _runtime_creature(runtime, "Untracked exile", GameZone.e.EXILE_OPPONENT, false)
	var opposing: CardData = _runtime_creature(runtime, "Other controller graveyard", GameZone.e.GRAVEYARD_PLAYER, true)
	var lieutenant: LieutenantData = runtime.data.lieutenant_datas[0]
	lieutenant.gold.value = 1
	var caster: CardData = runtime.createCardData(_ritualist_template(), lieutenant.hand_zone, false)
	caster.lieutenant_role = lieutenant.role
	var candidates: Array[CardData] = runtime.payment.recycle_candidates(caster, GameZone.e.COMBAT_OPPONENT_1)
	var eligible: bool = candidates.size() == 5 and relic in candidates \
		and remote not in candidates and untracked not in candidates and opposing not in candidates
	for tracked: CardData in local:
		eligible = eligible and tracked in candidates
	if not assert_test_true(eligible, "Lieutenant payment must include local tracked exiles but not remote tracked exiles"):
		runtime.shutdown()
		return false
	await runtime.opponent_ai._execute_lieutenant_main_phase(lieutenant)
	var passed: bool = assert_test_equal([caster.x_value, caster.power, _tracked_exile_count(runtime, local_tracker),
			_tracked_exile_count(runtime, remote_tracker), remote.current_zone, relic.current_zone,
			runtime.data.get_cards_in_zone(GameZone.e.EXILE_OPPONENT).size()],
			[1, 2, 0, 1, GameZone.e.EXILE_OPPONENT, GameZone.e.EXILE_OPPONENT, 7],
			"Local tracked payment untracks the selected exiles without moving them or consuming remote cards")
	runtime.shutdown()
	return passed

func test_ritualist_recycle_payment_trigger_batch() -> bool:
	var port := _XCostPresentation.new()
	var runtime := MatchRuntime.new(port)
	runtime.data.player_gold.value = 3
	var watcher: CardData = _runtime_creature(runtime, "Payment movement watcher", GameZone.e.LOCATION_1_PLAYER_CAMP, true)
	var trigger := TriggeredAbility.new(watcher, TriggeredAbility.GameEventType.CARD_CHANGED_ZONES, EffectType.Type.ADD_GOLD)
	trigger.trigger_conditions = {TriggeredAbility.TriggerCondition.ORIGIN: "Graveyard",
		TriggeredAbility.TriggerCondition.DESTINATION: "Exile"}
	trigger.effect_parameters = {"Amount": 1}
	trigger.exhausts_on_use = false
	watcher.triggered_abilities.append(trigger)
	trigger.register_to_game(runtime)
	for index: int in range(5):
		_runtime_creature(runtime, "Batch payment %d" % index, GameZone.e.GRAVEYARD_PLAYER, true)
	var caster: CardData = runtime.createCardData(_ritualist_template(), GameZone.e.HAND_PLAYER, true)
	var gold_at_moves: Array[int] = []
	var zones_at_trigger: Array[GameZone.e] = []
	var observer: Callable = func(_card: CardData, origin: GameZone.e, destination: GameZone.e) -> void:
		if origin == GameZone.e.GRAVEYARD_PLAYER and destination == GameZone.e.EXILE_PLAYER:
			gold_at_moves.append(runtime.data.player_gold.value)
	runtime.card_changed_zones.connect(observer)
	var gold_observer: Callable = func(value: float, old: float) -> void:
		if value > old:
			zones_at_trigger.append(caster.current_zone)
	runtime.data.player_gold.value_changed.connect(gold_observer)
	var selections := MatchSelections.CardPlaySelections.new()
	selections.x_value = 1
	var played: bool = await runtime.tryPlayCard(caster, GameZone.e.LOCATION_1_PLAYER_CAMP, selections)
	runtime.card_changed_zones.disconnect(observer)
	runtime.data.player_gold.value_changed.disconnect(gold_observer)
	var passed: bool = assert_test_equal([played, gold_at_moves, runtime.data.player_gold.value,
			zones_at_trigger, runtime.trigger_queue.has_resolvables()],
			[true, [2, 2, 2, 2, 2], 7, [GameZone.e.HAND_PLAYER, GameZone.e.HAND_PLAYER,
				GameZone.e.HAND_PLAYER, GameZone.e.HAND_PLAYER, GameZone.e.HAND_PLAYER], false],
			"Movement triggers resolve after all five payment events and before the cast enters play")
	runtime.shutdown()
	return passed

func test_coefficient_x_stats_parse_copy_and_display() -> bool:
	var template: CardData = CardLoaderAL.parse_card_data(
		"Name:Coefficient fixture\nManaCost:X\nPower:2X\nToughness:3X\nTypes:Creature")
	if not assert_test_not_null(template, "Coefficient X stats must parse"):
		return false
	var card: CardData = CardLoaderAL.duplicateCardScript(template)
	if not assert_test_equal([card.get_printed_stat_text("power"), card.get_printed_stat_text("toughness")],
			["2X", "3X"], "Copies display the printed coefficients outside play"):
		return false
	card.x_value = 3
	card.current_zone = GameZone.e.LOCATION_1_PLAYER_CAMP
	if not assert_test_equal([card.power, card.toughness, card.get_stat_display_reference("power"),
			card.get_printed_stat_text("power")], [6, 9, 6, "6"],
			"Coefficients multiply X for base stats and display"):
		return false
	card.x_value = 0
	return assert_test_equal([card.power, card.toughness], [0, 0], "X=0 gives zero coefficient stats")

func test_fight_win_reduction_and_x_stats_without_scene() -> bool:
	var template: CardData = CardLoaderAL.parse_card_data(
		"Name:X win fixture\nManaCost:X\nMaxX:5\nTypes:Creature\nPower:X\nToughness:X\n" +
		"AC:$ CostReduction | Amount$ FightsWonThisTurn")
	if not assert_test_not_null(template, "X stat and fight reduction fixture parses"):
		return false
	var port := _XCostPresentation.new()
	var runtime := MatchRuntime.new(port)
	for index: int in [0, 1]:
		_runtime_creature(runtime, "Winning fighter", GameZone.combat_zone_for(index, true), true, 2)
		await runtime.combat.resolve_zone(GameZone.combat_zone_for(index, true))
	var stacked_template: CardData = CardLoaderAL.parse_card_data(
		"Name:Stacked X fixture\nManaCost:1XX\nMaxX:4\nTypes:Creature\nPower:X\nToughness:1\n" +
		"AC:$ CostReduction | Amount$ FightsWonThisTurn\nAC:$ CastDiscount | Amount$ 1")
	var stacked: CardData = runtime.createCardData(stacked_template, GameZone.e.HAND_PLAYER, true)
	if not assert_test_equal([stacked.additionalCosts.size(),
			runtime.payment.calculateActualCost(stacked, [], GameZone.e.LOCATION_3_PLAYER_CAMP, 4),
			runtime.payment.maximum_affordable_x(stacked, 5, [], GameZone.e.LOCATION_3_PLAYER_CAMP),
			runtime.payment.calculateActualCost(stacked, [], GameZone.e.LOCATION_3_PLAYER_CAMP, 0)],
			[2, 6, 3, 0], "XX, a fixed cost, stacked reductions, caps and zero-floor compose"):
		runtime.shutdown()
		return false
	runtime.data.player_gold.value = 3
	var card: CardData = runtime.createCardData(template, GameZone.e.HAND_PLAYER, true)
	if not assert_test_equal([card.power_is_x, card.toughness_is_x, card.get_printed_stat_text("power"),
			runtime.payment.calculateActualCost(card, [], GameZone.e.LOCATION_3_PLAYER_CAMP, 5)],
			[true, true, "X", 3], "Copies preserve X and two wins reduce five gold to three"):
		runtime.shutdown()
		return false
	port.selected_x = -1
	if not assert_test_false(await runtime.tryPlayCard(card, GameZone.e.LOCATION_3_PLAYER_CAMP),
			"Cancelling X selection must reject the cast"):
		runtime.shutdown()
		return false
	if not assert_test_equal([card.x_value, card.current_zone, runtime.data.player_gold.value], [0, GameZone.e.HAND_PLAYER, 3],
			"Cancellation leaves X and payment untouched"):
		runtime.shutdown()
		return false
	port.selected_x = 5
	if not assert_test_true(await runtime.tryPlayCard(card, GameZone.e.LOCATION_3_PLAYER_CAMP),
			"The player may choose the discounted maximum X"):
		runtime.shutdown()
		return false
	if not assert_test_equal([port.maximum_seen, card.x_value, card.power, card.toughness, runtime.data.player_gold.value],
			[5, 5, 5, 5, 0], "X=5 and two wins gives 5/5 for three gold"):
		runtime.shutdown()
		return false
	await runtime.execute_move_card(card, GameZone.e.HAND_PLAYER)
	var passed: bool = assert_test_equal([card.x_value, card.get_printed_stat_text("power")], [0, "X"],
		"Leaving play clears the chosen X")
	runtime.shutdown()
	return passed

func test_late_hero_fixture_fight_wins_and_x_without_scene() -> bool:
	var template: CardData = CardLoaderAL.parse_card_data(
		"Name:Late Hero X fixture\nManaCost:X\nMaxX:5\nTypes:Creature Punglynd\n" +
		"Power:X\nToughness:X\nAC:$ CostReduction | Amount$ FightsWonThisTurn")
	if not assert_test_not_null(template, "The test-owned Late Hero X fixture must parse"):
		return false
	var port := _XCostPresentation.new()
	var runtime := MatchRuntime.new(port)
	for index: int in [0, 1]:
		_runtime_creature(runtime, "Winning fighter", GameZone.combat_zone_for(index, true), true, 2)
		await runtime.combat.resolve_zone(GameZone.combat_zone_for(index, true))
	if not assert_test_equal(runtime.data.fights_won_this_turn(true), 2, "Two actual fights must be won"):
		runtime.shutdown()
		return false
	runtime.data.player_gold.value = 3
	var card: CardData = runtime.createCardData(template, GameZone.e.HAND_PLAYER, true)
	if not assert_test_equal([card.cardName, card.power, card.toughness,
			runtime.payment.calculateActualCost(card, [], GameZone.e.LOCATION_3_PLAYER_CAMP, 0),
			runtime.payment.calculateActualCost(card, [], GameZone.e.LOCATION_3_PLAYER_CAMP, 5)],
			["Late Hero X fixture", 0, 0, 0, 3], "X=0 has zero stats and cost; two wins reduce X=5 to three"):
		runtime.shutdown()
		return false
	port.selected_x = 5
	if not assert_test_true(await runtime.tryPlayCard(card, GameZone.e.LOCATION_3_PLAYER_CAMP),
			"Late Hero X fixture must be castable with X=5 and three gold"):
		runtime.shutdown()
		return false
	if not assert_test_equal([port.maximum_seen, card.current_zone, card.x_value,
			card.power, card.toughness, runtime.data.player_gold.value],
			[5, GameZone.e.LOCATION_3_PLAYER_CAMP, 5, 5, 5, 0],
			"Late Hero X fixture enters as a 5/5 after paying three gold"):
		runtime.shutdown()
		return false
	var zero: CardData = runtime.createCardData(template, GameZone.e.HAND_PLAYER, true)
	var entries: Array = []
	var on_move: Callable = func(moved: CardData, _from: GameZone.e, to: GameZone.e) -> void:
		if moved == zero and to == GameZone.e.LOCATION_3_PLAYER_CAMP:
			entries.append([moved.x_value, moved.power, moved.toughness])
	runtime.card_changed_zones.connect(on_move)
	port.selected_x = 0
	var zero_played: bool = await runtime.tryPlayCard(zero, GameZone.e.LOCATION_3_PLAYER_CAMP)
	runtime.card_changed_zones.disconnect(on_move)
	var passed: bool = assert_test_equal([zero_played, entries, runtime.data.player_gold.value],
			[true, [[0, 0, 0]], 0], "X=0 must enter as 0/0 without spending gold")
	runtime.shutdown()
	return passed

func test_lieutenant_ai_selects_discounted_fixed_cost_without_scene() -> bool:
	var template: CardData = CardLoaderAL.parse_card_data(
		"Name:Discounted lieutenant fixture\nManaCost:3\nTypes:Creature\nPower:2\nToughness:2\n" +
		"AC:$ CostReduction | Amount$ FightsWonThisTurn")
	if not assert_test_not_null(template, "Fixed-cost discount fixture must parse"):
		return false
	var runtime := MatchRuntime.new(_RuntimePresentation.new())
	var card: CardData = runtime.createCardData(template, GameZone.e.HAND_AGGRO, false)
	card.lieutenant_role = "aggro"
	_set_lieutenant_budgets(runtime, [1, 0, 0])
	var hand: Array[CardData] = [card]
	var destination: GameZone.e = GameZone.e.COMBAT_OPPONENT_1
	if not assert_test_true(runtime.opponent_ai._get_castable_cards(hand, destination).is_empty(),
			"Three gold is unaffordable with one gold and no wins"):
		runtime.shutdown()
		return false
	for index: int in [0, 1]:
		_runtime_creature(runtime, "Opponent winner", GameZone.combat_zone_for(index, false), false, 2)
		await runtime.combat.resolve_zone(GameZone.combat_zone_for(index, true))
	if not assert_test_equal([runtime.data.fights_won_this_turn(false),
			runtime.payment.calculateActualCost(card, [], destination),
			runtime.opponent_ai._get_castable_cards(hand, destination)], [2, 1, [card]],
			"Two real opponent wins make the fixed-cost card selectable for one gold"):
		runtime.shutdown()
		return false
	await runtime.opponent_ai._execute_lieutenant_main_phase(runtime.data.lieutenant_datas[0])
	var passed: bool = assert_test_equal([card.current_zone, runtime.data.lieutenant_datas[0].gold.value],
			[GameZone.e.LOCATION_1_OPPONENT_CAMP, 0], "The Lieutenant must cast the card and pay its discounted cost")
	runtime.shutdown()
	return passed

func test_lieutenant_ai_zero_budget_fight_discount_without_scene() -> bool:
	var runtime := MatchRuntime.new(_RuntimePresentation.new())
	var discounted_template: CardData = CardLoaderAL.parse_card_data(
		"Name:Free after win\nManaCost:1\nTypes:Creature\nPower:2\nToughness:2\n" +
		"AC:$ CostReduction | Amount$ FightsWonThisTurn")
	var costly_template: CardData = CardLoaderAL.parse_card_data(
		"Name:Still costs one\nManaCost:2\nTypes:Creature\nPower:2\nToughness:2\n" +
		"AC:$ CostReduction | Amount$ FightsWonThisTurn")
	var x_template: CardData = CardLoaderAL.parse_card_data(
		"Name:Zero budget X\nManaCost:X\nTypes:Creature\nPower:2\nToughness:2")
	if not assert_test_true(discounted_template != null and costly_template != null and x_template != null,
			"Zero-budget fixtures must parse"):
		runtime.shutdown()
		return false
	var discounted: CardData = runtime.createCardData(discounted_template, GameZone.e.HAND_AGGRO, false)
	var costly: CardData = runtime.createCardData(costly_template, GameZone.e.HAND_AGGRO, false)
	var x_card: CardData = runtime.createCardData(x_template, GameZone.e.HAND_AGGRO, false)
	var ordinary: CardData = _runtime_creature(runtime, "Ordinary zero-cost card", GameZone.e.HAND_AGGRO, false, 2, 0)
	for card: CardData in [discounted, costly, x_card, ordinary]:
		card.lieutenant_role = "aggro"
	_set_lieutenant_budgets(runtime, [0, 0, 0])
	if not assert_test_true(not runtime.opponent_ai._can_cast_without_budget(discounted),
			"An unearned fight discount must not bypass the zero-budget filter"):
		runtime.shutdown()
		return false
	_runtime_creature(runtime, "Opponent winner", GameZone.e.COMBAT_OPPONENT_1, false, 2)
	await runtime.combat.resolve_zone(GameZone.e.COMBAT_OPPONENT_1)
	var destination: GameZone.e = GameZone.e.COMBAT_OPPONENT_1
	if not assert_test_equal([runtime.data.fights_won_this_turn(false),
			runtime.payment.calculateActualCost(discounted, [], destination),
			runtime.payment.calculateActualCost(costly, [], destination)], [1, 0, 1],
			"One real win fully discounts only the one-gold fixture"):
		runtime.shutdown()
		return false
	await runtime.opponent_ai._execute_lieutenant_main_phase(runtime.data.lieutenant_datas[0])
	var passed: bool = assert_test_equal([discounted.current_zone, x_card.current_zone,
			x_card.x_value, costly.current_zone, ordinary.current_zone, runtime.data.lieutenant_datas[0].gold.value],
			[GameZone.e.LOCATION_1_OPPONENT_CAMP, GameZone.e.LOCATION_1_OPPONENT_CAMP, 0,
			 GameZone.e.HAND_AGGRO, GameZone.e.HAND_AGGRO, 0],
			"Zero budget permits the fully discounted card and X=0, but not a partially discounted or ordinary zero-cost card")
	runtime.shutdown()
	return passed

func test_fight_win_reduction_general_x_without_scene() -> bool:
	var template: CardData = CardLoaderAL.parse_card_data(
		"Name:Opponent X fixture\nManaCost:X\nMaxX:5\nTypes:Creature\nPower:X\nToughness:X\n" +
		"AC:$ CostReduction | Amount$ FightsWonThisTurn")
	var runtime := MatchRuntime.new(_XCostPresentation.new())
	for index: int in [0, 1]:
		_runtime_creature(runtime, "Opponent winner", GameZone.combat_zone_for(index, false), false, 2)
		await runtime.combat.resolve_zone(GameZone.combat_zone_for(index, true))
	_set_lieutenant_budgets(runtime, [1, 1, 1])
	var card: CardData = runtime.createCardData(template, GameZone.e.HAND_COMMANDER, false)
	var played: bool = await runtime.casting.play_general(card, GameZone.e.COMBAT_OPPONENT_3)
	var passed: bool = assert_test_equal([played, card.x_value, card.power, card.toughness,
			runtime.data.lieutenant_datas[0].gold.value, runtime.data.lieutenant_datas[1].gold.value,
			runtime.data.lieutenant_datas[2].gold.value],
		[true, 5, 5, 5, 0, 0, 0], "General X selection and payment use opponent wins and shared budgets")
	runtime.shutdown()
	return passed

func test_fight_win_cost_dependencies_refresh_payment_and_card_views() -> bool:
	var template: CardData = CardLoaderAL.parse_card_data(
		"Name:Fight-win cost dependency fixture\nManaCost:4\nTypes:Spell\n" +
		"AC:$ CostReduction | Amount$ FightsWonThisTurn")
	if not assert_test_not_null(template, "The synthetic fight-win cost fixture must parse"):
		return false

	var player_card: CardData = game.runtime.createCardData(template, GameZone.e.HAND_PLAYER, true)
	var opponent_card: CardData = game.runtime.createCardData(template, GameZone.e.HAND_AGGRO, false)
	opponent_card.lieutenant_role = "aggro"
	game.game_data.player_gold.value = 3
	game.game_data.lieutenant_datas[0].gold.value = 3

	var card_scene: PackedScene = load("res://Game/scenes/Card.tscn")
	var player_view: Card = card_scene.instantiate()
	var player_card_2d: Card2D = player_view.find_child("Card2D", true, false) as Card2D
	if not assert_test_not_null(player_card_2d, "The player card scene must contain its 2D face"):
		return false
	player_view.setData(player_card)
	game.game_view.player_hand.add_child(player_view)
	var opponent_view: Card = card_scene.instantiate()
	var opponent_card_2d: Card2D = opponent_view.find_child("Card2D", true, false) as Card2D
	if not assert_test_not_null(opponent_card_2d, "The opponent card scene must contain its 2D face"):
		return false
	opponent_view.setData(opponent_card)
	game.add_child(opponent_view)
	await game.get_tree().process_frame

	if not assert_test_not_null(player_view.card_2d, "The player fixture must have its normal card view"):
		return false
	if not assert_test_not_null(opponent_view.card_2d, "The opponent fixture must have its normal card view"):
		return false

	game.highlightManager.onHighlight()
	var player_payment: Dictionary = game.runtime.payment.tryPayCard(player_card)
	var opponent_payment: Dictionary = game.runtime.payment.tryPayCard(opponent_card)
	if not assert_test_equal([
			game.runtime.payment.calculateActualCost(player_card),
			game.runtime.payment.isCardCastable(player_card),
			player_payment.get("success", false),
			player_view.card_2d.get_display_cost(),
			player_view.card_2d.cost_label.text,
			game.highlightManager._highlight_states.get(player_view),
			game.runtime.payment.calculateActualCost(opponent_card),
			game.runtime.payment.isCardCastable(opponent_card),
			opponent_payment.get("success", false),
			opponent_view.card_2d.get_display_cost(),
			opponent_view.card_2d.cost_label.text,
		], [
			4, false, false, 4, "4", HighlightManager.CardHighlightState.DIMMED,
			4, false, false, 4, "4",
		], "Without either side winning, each synthetic card remains unaffordable at four gold"):
		return false

	var opponent_result_revision: int = game.game_data.fight_results_revision
	game.game_data.record_fight_result(1, 0, 2)
	opponent_payment = game.runtime.payment.tryPayCard(opponent_card)
	if not assert_test_equal([
			game.runtime.payment.calculateActualCost(player_card),
			game.runtime.payment.isCardCastable(player_card),
			player_view.card_2d.get_display_cost(),
			player_view.card_2d.cost_label.text,
			game.highlightManager._highlight_states.get(player_view),
			game.runtime.payment.calculateActualCost(opponent_card),
			game.runtime.payment.isCardCastable(opponent_card),
			opponent_payment.get("success", false),
			opponent_payment.get("gold_cost", -1),
			opponent_view.card_2d.get_display_cost(),
			opponent_view.card_2d.cost_label.text,
		], [
			4, false, 4, "4", HighlightManager.CardHighlightState.DIMMED,
			3, true, true, 3, 3, "3",
		], "An opponent fight win discounts only its own card and makes normal payment affordable"):
		return false

	game.game_data.discard_fight_result(1, opponent_result_revision)
	opponent_payment = game.runtime.payment.tryPayCard(opponent_card)
	if not assert_test_equal([
			game.runtime.payment.calculateActualCost(opponent_card),
			game.runtime.payment.isCardCastable(opponent_card),
			opponent_payment.get("success", false),
			opponent_view.card_2d.get_display_cost(),
			opponent_view.card_2d.cost_label.text,
		], [4, false, false, 4, "4"],
			"Discarding the opponent's fight result immediately restores its undiscounted cost and affordability"):
		return false

	game.game_data.record_fight_result(0, 2, 0)
	player_payment = game.runtime.payment.tryPayCard(player_card)
	if not assert_test_equal([
			game.runtime.payment.calculateActualCost(player_card),
			game.runtime.payment.isCardCastable(player_card),
			player_payment.get("success", false),
			player_payment.get("gold_cost", -1),
			player_view.card_2d.get_display_cost(),
			player_view.card_2d.cost_label.text,
			player_view.cost_value.text,
			game.highlightManager._highlight_states.get(player_view),
			game.runtime.payment.calculateActualCost(opponent_card),
			game.runtime.payment.isCardCastable(opponent_card),
			opponent_view.card_2d.get_display_cost(),
			opponent_view.card_2d.cost_label.text,
			opponent_view.cost_value.text,
		], [
			3, true, true, 3, 3, "3", "3", HighlightManager.CardHighlightState.CASTABLE,
			4, false, 4, "4", "4",
		], "A player fight win discounts the player's card, refreshes its cost and cast highlight, but not the opponent's"):
		return false

	game.game_data.record_fight_result(1, 0, 2)
	player_payment = game.runtime.payment.tryPayCard(player_card)
	opponent_payment = game.runtime.payment.tryPayCard(opponent_card)
	if not assert_test_equal([
			player_payment.get("gold_cost", -1),
			opponent_payment.get("gold_cost", -1),
			player_view.card_2d.cost_label.text,
			opponent_view.card_2d.cost_label.text,
		], [3, 3, "3", "3"], "Each controller's own win independently enables the normal three-gold payment"):
		return false

	game.game_data.start_new_turn()
	player_payment = game.runtime.payment.tryPayCard(player_card)
	opponent_payment = game.runtime.payment.tryPayCard(opponent_card)
	return assert_test_equal([
			game.runtime.payment.calculateActualCost(player_card),
			game.runtime.payment.isCardCastable(player_card),
			player_payment.get("success", false),
			player_view.card_2d.get_display_cost(),
			player_view.card_2d.cost_label.text,
			player_view.cost_value.text,
			game.highlightManager._highlight_states.get(player_view),
			game.runtime.payment.calculateActualCost(opponent_card),
			game.runtime.payment.isCardCastable(opponent_card),
			opponent_payment.get("success", false),
			opponent_view.card_2d.get_display_cost(),
			opponent_view.card_2d.cost_label.text,
			opponent_view.cost_value.text,
		], [
			4, false, false, 4, "4", "4", HighlightManager.CardHighlightState.DIMMED,
			4, false, false, 4, "4", "4",
		], "Turn reset clears both controllers' discounts and refreshes the normal card costs and affordability")

func test_generic_x_cost_calculation_player_selection_and_cancellation_without_scene() -> bool:
	var one_x: CardData = CardLoaderAL.parse_card_data(
		"Name:One X fixture\nManaCost:1X\nMaxX:2\nTypes:Creature\nPower:1\nToughness:1")
	var two_x: CardData = CardLoaderAL.parse_card_data(
		"Name:Two X fixture\nManaCost:XX\nTypes:Creature\nPower:1\nToughness:1")
	if not assert_test_not_null(one_x, "The 1X fixture must parse"):
		return false
	if not assert_test_not_null(two_x, "The XX fixture must parse"):
		return false
	var copied_one_x: CardData = CardLoaderAL.duplicateCardScript(one_x)
	if not assert_test_equal([
			one_x.goldCost, one_x.x_cost_count, one_x.max_x, one_x.get_cost_text(),
			two_x.goldCost, two_x.x_cost_count, two_x.get_cost_text(),
			copied_one_x.x_cost_count, copied_one_x.max_x,
		], [1, 1, 2, "1X", 0, 2, "XX", 1, 2],
			"Printed base cost, X count, cap, display, and copies must preserve the DSL definition"):
		return false

	var port := _XCostPresentation.new()
	var runtime := MatchRuntime.new(port)
	runtime.data.player_gold.value = 5
	port.selected_x = 2
	var one_x_card: CardData = runtime.createCardData(one_x, GameZone.e.HAND_PLAYER, true)
	if not assert_test_not_null(one_x_card, "The 1X card must be created in hand"):
		runtime.shutdown()
		return false
	var one_x_played: bool = await runtime.tryPlayCard(one_x_card, GameZone.e.LOCATION_1_PLAYER_CAMP)
	if not assert_test_true(one_x_played, "Player selection must resolve the 1X card"):
		runtime.shutdown()
		return false
	if not assert_test_equal([
			one_x_card.x_value, port.maximum_seen, runtime.data.player_gold.value,
			one_x_card.current_zone,
		], [2, 2, 2, GameZone.e.LOCATION_1_PLAYER_CAMP],
			"1X costs 1+X, the player may choose X, and MaxX caps affordability"):
		runtime.shutdown()
		return false

	runtime.data.player_gold.value = 5
	var two_x_card: CardData = runtime.createCardData(two_x, GameZone.e.HAND_PLAYER, true)
	if not assert_test_not_null(two_x_card, "The XX card must be created in hand"):
		runtime.shutdown()
		return false
	var two_x_played: bool = await runtime.tryPlayCard(two_x_card, GameZone.e.LOCATION_1_PLAYER_CAMP)
	if not assert_test_true(two_x_played, "Player selection must resolve the XX card"):
		runtime.shutdown()
		return false
	if not assert_test_equal([
			two_x_card.x_value, port.maximum_seen, runtime.data.player_gold.value,
		], [2, 2, 1], "XX costs 2*X and chooses the maximum affordable X"):
		runtime.shutdown()
		return false

	runtime.data.player_gold.value = 5
	port.selected_x = -1
	var cancelled_card: CardData = runtime.createCardData(one_x, GameZone.e.HAND_PLAYER, true)
	if not assert_test_not_null(cancelled_card, "The cancellation fixture must be created in hand"):
		runtime.shutdown()
		return false
	var cancelled_play: bool = await runtime.tryPlayCard(cancelled_card, GameZone.e.LOCATION_1_PLAYER_CAMP)
	if not assert_test_false(cancelled_play, "Cancelling X selection must reject the cast"):
		runtime.shutdown()
		return false
	if not assert_test_equal([
			cancelled_card.current_zone, runtime.data.player_gold.value, cancelled_card.x_value,
			runtime.interactions.is_busy(), port.visible,
		], [GameZone.e.HAND_PLAYER, 5, 0, false, false],
			"Cancellation must leave the card and gold untouched and release its prompt"):
		runtime.shutdown()
		return false

	runtime.shutdown()
	return true

func test_generic_x_free_cast_resets_stale_x_to_zero_without_scene() -> bool:
	var template: CardData = CardLoaderAL.parse_card_data(
		"Name:Free X stale fixture\nManaCost:1X\nMaxX:2\nTypes:Creature\nPower:1\nToughness:1")
	if not assert_test_not_null(template, "The free X fixture must parse"):
		return false
	var port := _XCostPresentation.new()
	var runtime := MatchRuntime.new(port)
	runtime.data.player_gold.value = 7
	var card: CardData = runtime.createCardData(template, GameZone.e.HAND_PLAYER, true)
	if not assert_test_not_null(card, "The free X fixture must enter the hand"):
		runtime.shutdown()
		return false
	card.x_value = 5
	var x_prompts_before: int = port.calls.count("x")
	var played: bool = await runtime.tryPlayCard(card, GameZone.e.LOCATION_1_PLAYER_CAMP, null, false)
	if not assert_test_true(played, "Free cast must resolve without asking the player to choose X"):
		runtime.shutdown()
		return false
	var passed: bool = assert_test_equal([
			card.x_value, runtime.data.player_gold.value, card.current_zone,
			port.calls.count("x"),
		], [0, 7, GameZone.e.LOCATION_1_PLAYER_CAMP, x_prompts_before],
			"Free casting must reset stale X to zero, skip selection, and leave gold untouched")
	runtime.shutdown()
	return passed

func test_generic_x_lieutenant_casts_zero_x_with_no_budget_without_scene() -> bool:
	var template: CardData = CardLoaderAL.parse_card_data(
		"Name:Zero budget Lieutenant X fixture\nManaCost:X\nTypes:Creature\nPower:1\nToughness:1")
	if not assert_test_not_null(template, "The zero-budget X fixture must parse"):
		return false
	var port := _XCostPresentation.new()
	var runtime := MatchRuntime.new(port)
	var lieutenant: LieutenantData = runtime.data.lieutenant_datas[0]
	lieutenant.gold.setValue(0)
	var card: CardData = runtime.createCardData(template, lieutenant.hand_zone, false)
	if not assert_test_not_null(card, "The X-cost card must enter the Lieutenant's hand"):
		runtime.shutdown()
		return false
	card.lieutenant_role = lieutenant.role
	await runtime.opponent_ai._execute_lieutenant_main_phase(lieutenant)
	var passed: bool = assert_test_equal([
			card.x_value, card.current_zone, lieutenant.gold.getValue(),
			port.calls.count("x"),
		], [0, GameZone.e.LOCATION_1_OPPONENT_CAMP, 0, 0],
			"A Lieutenant with zero gold must cast X=0 for a zero-base-cost X card without prompting")
	runtime.shutdown()
	return passed

func test_generic_x_preselected_invalid_values_reject_without_payment_without_scene() -> bool:
	var capped_template: CardData = CardLoaderAL.parse_card_data(
		"Name:Capped invalid X fixture\nManaCost:1X\nMaxX:2\nTypes:Creature\nPower:1\nToughness:1")
	var affordable_template: CardData = CardLoaderAL.parse_card_data(
		"Name:Unaffordable X fixture\nManaCost:1X\nTypes:Creature\nPower:1\nToughness:1")
	if not assert_test_not_null(capped_template, "The capped X fixture must parse"):
		return false
	if not assert_test_not_null(affordable_template, "The uncapped X fixture must parse"):
		return false
	var runtime := MatchRuntime.new(_XCostPresentation.new())
	runtime.data.player_gold.value = 10
	var capped: CardData = runtime.createCardData(capped_template, GameZone.e.HAND_PLAYER, true)
	if not assert_test_not_null(capped, "The capped fixture must enter the player's hand"):
		runtime.shutdown()
		return false
	var over_cap := MatchSelections.CardPlaySelections.new()
	over_cap.x_value = 3
	var over_cap_played: bool = await runtime.tryPlayCard(
		capped, GameZone.e.LOCATION_1_PLAYER_CAMP, over_cap)
	if not assert_test_false(over_cap_played, "A preselected X above MaxX must be rejected"):
		runtime.shutdown()
		return false
	if not assert_test_equal([
			capped.current_zone, runtime.data.player_gold.value, capped.x_value,
		], [GameZone.e.HAND_PLAYER, 10, 0],
			"MaxX rejection must not move the card or spend gold"):
		runtime.shutdown()
		return false

	runtime.data.player_gold.value = 2
	var unaffordable: CardData = runtime.createCardData(
		affordable_template, GameZone.e.HAND_PLAYER, true)
	if not assert_test_not_null(unaffordable, "The uncapped fixture must enter the player's hand"):
		runtime.shutdown()
		return false
	var over_budget := MatchSelections.CardPlaySelections.new()
	over_budget.x_value = 2
	var over_budget_played: bool = await runtime.tryPlayCard(
		unaffordable, GameZone.e.LOCATION_1_PLAYER_CAMP, over_budget)
	if not assert_test_false(over_budget_played,
			"A preselected X whose 1+X cost exceeds available gold must be rejected"):
		runtime.shutdown()
		return false
	var passed: bool = assert_test_equal([
			unaffordable.current_zone, runtime.data.player_gold.value, unaffordable.x_value,
		], [GameZone.e.HAND_PLAYER, 2, 0],
			"Unaffordable-X rejection must leave the card and gold unchanged")
	runtime.shutdown()
	return passed

func test_generic_x_opponent_uses_maximum_shared_general_budget_without_scene() -> bool:
	var template: CardData = CardLoaderAL.parse_card_data(
		"Name:General X fixture\nManaCost:1X\nTypes:Creature\nPower:1\nToughness:1")
	if not assert_test_not_null(template, "The General X fixture must parse"):
		return false
	var runtime := MatchRuntime.new(_XCostPresentation.new())
	var initial_budgets: Array[int] = [2, 3, 1]
	for index: int in range(runtime.data.lieutenant_datas.size()):
		runtime.data.lieutenant_datas[index].gold.setValue(initial_budgets[index])
	var card: CardData = runtime.createCardData(template, GameZone.e.HAND_COMMANDER, false)
	if not assert_test_not_null(card, "The General X card must be created in the General hand"):
		runtime.shutdown()
		return false
	var played: bool = await runtime.casting.play_general(card, GameZone.e.COMBAT_OPPONENT_1)
	if not assert_test_true(played, "The General must cast its affordable X-cost card"):
		runtime.shutdown()
		return false
	var budgets_after: Array[int] = []
	for lieutenant: LieutenantData in runtime.data.lieutenant_datas:
		budgets_after.append(lieutenant.gold.getValue())
	var passed: bool = assert_test_equal([
			card.x_value, card.current_zone, budgets_after,
		], [5, GameZone.e.LOCATION_1_OPPONENT_CAMP, [0, 0, 0]],
			"The opponent must choose maximum X from the total General budget and allocate its full 1+X cost across Lieutenants; got %s" % str([
				card.x_value, card.current_zone, budgets_after,
			]))
	runtime.shutdown()
	return passed

func _runtime_cast_and_record(runtime: MatchRuntime, card: CardData, results: Array[bool]) -> void:
	results.append(await runtime.tryPlayCard(card))

func test_match_runtime_sacrifice_wildcard_and_token_costs() -> bool:
	return await _verify_runtime_sacrifice_filters(["", "Card"])

func test_match_runtime_sacrifice_token_restrictions() -> bool:
	return await _verify_runtime_sacrifice_filters(["Creature+Token", "Creature+NonToken", "Creature+!Token"])

func _verify_runtime_sacrifice_filters(filters: Array[String]) -> bool:
	for filter: String in filters:
		var port := _RuntimePresentation.new()
		var runtime := MatchRuntime.new(port)
		var creature: CardData = _runtime_creature(runtime, "Normal sacrifice", GameZone.e.LOCATION_1_PLAYER_CAMP, true)
		var token: CardData = _runtime_creature(runtime, "Token sacrifice", GameZone.e.LOCATION_1_PLAYER_CAMP, true)
		token.isToken = true
		var entrant: CardData = _runtime_creature(runtime, "Costly entrant", GameZone.e.HAND_PLAYER, true, 5, 1)
		var cost: Dictionary = {"cost_type": "SacrificePermanent", "count": 1}
		if not filter.is_empty():
			cost["valid_card"] = filter
		entrant.additionalCosts = [cost]
		var expected_pool: Array[CardData] = [creature, token]
		var selected: CardData = creature
		if filter == "Creature+Token":
			expected_pool = [token]
			selected = token
		elif filter in ["Creature+NonToken", "Creature+!Token"]:
			expected_pool = [creature]
		port.selected_cards = [selected]
		var played: bool = await runtime.tryPlayCard(entrant)
		if not assert_test_true(played, "Sacrifice casting must succeed with a legal choice for filter: " + filter):
			return false
		if not assert_test_true((port.request_seen == null if expected_pool.size() == 1 else port.request_seen != null and port.request_seen.pool == expected_pool),
				"Only non-forced sacrifice selections must prompt with eligible models for filter: " + filter):
			return false
		if not assert_test_equal([selected.current_zone, entrant.current_zone, runtime.data.player_gold.value],
				[GameZone.e.GRAVEYARD_PLAYER, GameZone.e.LOCATION_1_PLAYER_CAMP, 2],
				"The selected sacrifice and gold must actually be paid"):
			return false
		var unselected: CardData = creature if selected == token else token
		if not assert_test_equal(unselected.current_zone, GameZone.e.LOCATION_1_PLAYER_CAMP, "Unselected cards must remain in play"):
			return false
		runtime.shutdown()
	return true

func test_match_runtime_shutdown_cleans_after_interactions_stop() -> bool:
	return _verify_runtime_shutdown_cleanup(true) and _verify_runtime_shutdown_cleanup(false)

func _verify_runtime_shutdown_cleanup(stop_interactions_first: bool) -> bool:
	var runtime := MatchRuntime.new(_RuntimePresentation.new())
	var card: CardData = _runtime_creature(runtime, "Shutdown observer", GameZone.e.LOCATION_1_PLAYER_CAMP, true)
	var triggered := TriggeredAbility.new(card, TriggeredAbility.GameEventType.SPELL_CAST, EffectType.Type.ADD_GOLD)
	card.triggered_abilities.append(triggered)
	triggered.register_to_game(runtime)
	var activated := ActivatedAbility.new(card, EffectType.Type.ADD_GOLD)
	card.activated_abilities.append(activated)
	activated.register_to_game(runtime)
	var effect := _CountingReplacementEffect.new(card, {"EventType": EffectType.Type.ADD_GOLD}, {})
	var replacement := ReplacementAbility.new(card, EffectType.Type.ADD_GOLD, effect)
	card.replacement_abilities.append(replacement)
	replacement.apply_to_game(runtime)
	var orphan := TriggeredAbility.new(card, TriggeredAbility.GameEventType.END_OF_TURN, EffectType.Type.ADD_GOLD)
	runtime.register_orphaned_ability(orphan)
	if stop_interactions_first:
		runtime.interactions.shutdown()
	if not assert_test_true(runtime.replacements.get_effect_count() == 1 and runtime.orphaned_abilities.size() == 1,
			"Runtime resources must remain registered before runtime shutdown"):
		return false
	var shutdown_notifications: Array[int] = [0]
	var on_shutdown := func() -> void:
		shutdown_notifications[0] += 1
		runtime.shutdown()
	runtime.interactions.changed.connect(on_shutdown)
	runtime.shutdown()
	runtime.shutdown()
	runtime.interactions.changed.disconnect(on_shutdown)
	if not assert_test_equal(shutdown_notifications[0], 1, "Repeated and reentrant shutdown must stop interactions only once"):
		return false
	if not assert_test_true(runtime.orphaned_abilities.is_empty() and runtime.replacements.get_effect_count() == 0,
			"Runtime cleanup must run once even after interactions have already stopped"):
		return false
	if not assert_test_false(runtime.spell_cast.is_connected(triggered._on_game_event) or
			runtime.end_of_turn.is_connected(orphan._on_game_event) or
			runtime.end_of_turn.is_connected(card._on_end_of_turn),
			"Runtime shutdown must disconnect card and orphaned event subscriptions"):
		return false
	return assert_test_false(runtime.between_turns.is_connected(triggered._on_refresh_signal) or
		runtime.between_turns.is_connected(activated._on_refresh_signal) or
		runtime.between_turns.is_connected(replacement._on_refresh_signal),
		"All ability kinds must lose their refresh subscription")

func test_match_runtime_activated_abilities_and_lifetime_without_scene() -> bool:
	var port := _RuntimePresentation.new()
	var runtime := MatchRuntime.new(port)
	var source: CardData = _runtime_creature(runtime, "Runtime pump", GameZone.e.LOCATION_1_PLAYER_CAMP, true)
	var target: CardData = _runtime_creature(runtime, "Runtime pump target", GameZone.e.LOCATION_1_PLAYER_CAMP, true)
	var ability := ActivatedAbility.new(source, EffectType.Type.PUMP)
	ability.effect_parameters = {"PowerBonus": 2, "ToughnessBonus": 2, "Duration": "EndOfTurn"}
	ability.targeting_requirements = {"ValidTargets": "Creature"}
	ability.activation_costs = [{"type": "PayMana", "amount": 1}]
	ability.exhausts_on_use = true
	source.activated_abilities.append(ability)
	ability.register_to_game(runtime)
	port.selected_cards = [target]
	if not assert_test_true(await runtime.abilities.activateAbility(source, ability, runtime), "Activated abilities must obtain explicit targets through the supplied policy"):
		return false
	if not assert_test_equal([target.power, runtime.data.player_gold.value], [7, 2], "Scene-free activation must apply power and charge its own gold"):
		return false
	if not assert_test_false(await runtime.abilities.activateAbility(source, ability, runtime), "An exhausted ability must reject before a second payment"):
		return false
	await runtime.turns.trigger_phase("EndOfTurn")
	await runtime.turns.trigger_phase("BetweenTurns")
	if not assert_test_equal(target.power, 5, "Turn cleanup must remove temporary modifications without card views"):
		return false
	if not assert_test_true(ability.is_available(), "Between-turn refresh must work on runtime signals"):
		return false
	runtime.shutdown()
	if not assert_test_false(runtime.between_turns.is_connected(ability._on_refresh_signal), "Shutdown must disconnect card subscriptions even while the runtime is retained"):
		return false
	var runtime_ref: WeakRef = weakref(runtime)
	runtime = null
	return assert_test_null(runtime_ref.get_ref(), "Real gameplay, effects, and presentation records must not retain their runtime")

func test_explicit_targets_revalidate_at_resolution() -> bool:
	var runtime := MatchRuntime.new(_RuntimePresentation.new())
	var spell_target: CardData = _runtime_creature(runtime, "Explicit spell target",
		GameZone.e.LOCATION_2_OPPONENT_CAMP, false)
	var spell: CardData = _runtime_damage_spell(runtime)
	spell.additionalCosts = [{"cost_type": "SacrificePermanent",
		"valid_card": "Creature+Card.OppCtrl", "count": 1}]
	var spell_parameters: Dictionary = spell.spell_effects[0]["effect_parameters"].duplicate()
	spell_parameters["alternativeResolve_effect_type"] = "AddGold"
	spell_parameters["alternativeResolve_parameters"] = {"Amount": 2}
	spell.spell_effects[0]["effect_parameters"] = spell_parameters
	spell.spell_effects.append({
		"effect_type": EffectType.Type.ADD_GOLD, "effect_parameters": {"Amount": 1},
	})
	var cast_selections := MatchSelections.CardPlaySelections.new()
	cast_selections.spell_targets = [spell_target]
	cast_selections.sacrifice_targets = [spell_target]
	if not assert_test_true(await runtime.tryPlayCard(spell, GameZone.e.UNKNOWN, cast_selections),
			"A spell must resolve after paying a cost that makes its chosen target ineligible"):
		return false
	if not assert_test_equal([spell_target.current_zone, spell_target.damage, runtime.data.player_gold.value],
			[GameZone.e.GRAVEYARD_OPPONENT, 0, 5],
			"An invalidated spell target must not be affected, its fallback and next instruction run, and the casting cost stays paid"):
		return false

	# The target is the same CardData object; a departure and return alone must not make it stale.
	if not await runtime.execute_move_card(spell_target, GameZone.e.LOCATION_2_OPPONENT_CAMP):
		return false
	var returned_target_result: OperationResult = await EffectFactory.execute_effect(
		EffectType.Type.DEAL_DAMAGE, {
			"ValidTargets": "Creature+Card.OppCtrl", "Targets": [spell_target], "NumDamage": 1,
			InstructionSequence.EXPLICIT_TARGET_FILTER: "Creature+Card.OppCtrl",
			InstructionSequence.EXPLICIT_TARGET_POOL: "Spell",
		}, spell, runtime)
	if not assert_test_true(returned_target_result.success and spell_target.damage == 1,
			"A selected card that leaves and returns remains valid when it currently matches the filter"):
		return false

	var source: CardData = _runtime_creature(runtime, "Explicit ability source",
		GameZone.e.LOCATION_1_PLAYER_CAMP, true)
	var ability_target: CardData = _runtime_creature(runtime, "Explicit ability target",
		GameZone.e.LOCATION_1_PLAYER_CAMP, true)
	var ability := ActivatedAbility.new(source, EffectType.Type.PUMP)
	ability.effect_parameters = {"PowerBonus": 2, "ToughnessBonus": 2, "Duration": "EndOfTurn"}
	ability.targeting_requirements = {"ValidTargets": "Creature"}
	ability.activation_costs = [{"type": "SacrificeAtLocation", "count": 1, "target": "Creature+YouCtrl"}]
	ability.exhausts_on_use = true
	var activation_selections := MatchSelections.CardPlaySelections.new()
	activation_selections.ability_targets = [ability_target]
	activation_selections.sacrifice_targets = [ability_target]
	if not assert_test_true(await runtime.abilities.activateAbility(source, ability, runtime, activation_selections),
			"Activation must finish when its paid cost invalidates the previously selected target"):
		return false
	if not assert_test_equal([ability_target.current_zone, source.power, ability_target.power,
			ability.exhausted, runtime.data.player_gold.value],
			[GameZone.e.GRAVEYARD_PLAYER, 5, 5, true, 5],
			"An invalid activated target is unaffected while the sacrifice cost and use accounting remain committed"):
		return false
	runtime.shutdown()
	return true

func test_target_revalidation_graveyard_sacrifice() -> bool:
	var runtime := MatchRuntime.new(_RuntimePresentation.new())
	var passed: bool = await _check_target_revalidation_graveyard_sacrifice(runtime)
	runtime.shutdown()
	return passed

func _check_target_revalidation_graveyard_sacrifice(runtime: MatchRuntime) -> bool:
	var graveyard: CardData = runtime.createCardData(_graveyard_template(),
		GameZone.e.LOCATION_1_PLAYER_CAMP, true)
	var target: CardData = _runtime_creature(runtime, "Tracked reanimation target",
		GameZone.e.LOCATION_1_OPPONENT_CAMP, false)
	if not assert_test_true(await runtime.execute_move_card(target, GameZone.e.GRAVEYARD_PLAYER),
			"The creature must enter discard and resolve the real Graveyard trigger"):
		return false
	if not assert_test_equal([target.current_zone, _tracked_exile_count(runtime, graveyard)],
			[GameZone.e.EXILE_PLAYER, 1], "The creature must be physically exiled and tracked"):
		return false

	# Use the reanimation fixture, adding a test-only sacrifice cost and a
	# later gold effect to observe continuation independently of its optional target.
	var template: CardData = get_test_card_template("Death from the Grave")
	var spell: CardData = runtime.createCardData(template, GameZone.e.HAND_PLAYER, true)
	spell.additionalCosts = [{"cost_type": "SacrificePermanent", "valid_card": "Relic", "count": 1}]
	spell.spell_effects.append({"effect_type": EffectType.Type.ADD_GOLD,
		"effect_parameters": {"Amount": 1}})
	spell.casting_location = 0
	if not assert_test_true(target in runtime.casting.resolve_spell_target_pool(
			"Graveyard.Player+Creature", spell),
			"The tracked creature must be a legal spell target before payment"):
		return false
	var selections := MatchSelections.CardPlaySelections.new()
	selections.spell_targets = [target, null]
	selections.sacrifice_targets = [graveyard]
	var starting_gold: int = runtime.data.player_gold.value
	var transitions: Array[Array] = []
	var on_move: Callable = func(card: CardData, origin: GameZone.e, destination: GameZone.e) -> void:
		if card == target:
			transitions.append([origin, destination])
	runtime.card_changed_zones.connect(on_move)
	var played: bool = await runtime.tryPlayCard(spell, GameZone.e.UNKNOWN, selections)
	runtime.card_changed_zones.disconnect(on_move)
	if not assert_test_true(played, "The spell must finish after its additional cost is paid"):
		return false
	return assert_test_equal([graveyard.current_zone, target.current_zone,
			_tracked_exile_count(runtime, graveyard), transitions, spell.current_zone,
			runtime.data.player_gold.value],
		[GameZone.e.GRAVEYARD_PLAYER, GameZone.e.EXILE_PLAYER, 0, [],
			GameZone.e.GRAVEYARD_PLAYER, starting_gold - spell.goldCost + 1],
		"Sacrificing Graveyard must untrack, not reanimate, the target; the later effect and spell cleanup still run")

func test_target_revalidation_control_change_and_return() -> bool:
	var runtime := MatchRuntime.new(_RuntimePresentation.new())
	var passed: bool = await _check_target_revalidation_control_change_and_return(runtime)
	runtime.shutdown()
	return passed

func _check_target_revalidation_control_change_and_return(runtime: MatchRuntime) -> bool:
	var source: CardData = _runtime_creature(runtime, "Targeting source",
		GameZone.e.LOCATION_1_PLAYER_CAMP, true)
	var target: CardData = _runtime_creature(runtime, "Changing control",
		GameZone.e.LOCATION_1_OPPONENT_CAMP, false)
	var filter: String = "Creature+Card.OppCtrl"
	if not assert_test_true(target in runtime.casting.resolve_spell_target_pool(filter, source),
			"The chosen target must initially match the spell filter"):
		return false
	var parameters: Dictionary = {"ValidTargets": filter, "Targets": [target], "NumDamage": 1,
		InstructionSequence.EXPLICIT_TARGET_FILTER: filter,
		InstructionSequence.EXPLICIT_TARGET_POOL: "Spell"}
	target.playerControlled = true
	if not assert_test_true(target not in runtime.casting.resolve_spell_target_pool(filter, source),
			"The same battlefield card must stop matching when its control changes"):
		return false
	var invalid: OperationResult = await EffectFactory.execute_effect(
		EffectType.Type.DEAL_DAMAGE, parameters, source, runtime)
	if not assert_test_true(not invalid.success and target.damage == 0,
			"Resolution must not damage a target that no longer matches control"):
		return false
	target.playerControlled = false
	if not assert_test_true(await runtime.execute_move_card(target, GameZone.e.GRAVEYARD_OPPONENT)
			and await runtime.execute_move_card(target, GameZone.e.LOCATION_1_OPPONENT_CAMP),
			"The chosen card must leave and return before the next resolution"):
		return false
	if not assert_test_true(target in runtime.casting.resolve_spell_target_pool(filter, source),
			"The same card must become eligible again when control returns and it re-enters play"):
		return false
	var valid: OperationResult = await EffectFactory.execute_effect(
		EffectType.Type.DEAL_DAMAGE, parameters, source, runtime)
	return assert_test_true(valid.success and target.damage == 1,
		"Returning to the filter must allow the originally selected card to be affected")

func test_target_revalidation_partial_target_array() -> bool:
	var runtime := MatchRuntime.new(_RuntimePresentation.new())
	var passed: bool = await _check_target_revalidation_partial_target_array(runtime)
	runtime.shutdown()
	return passed

func _check_target_revalidation_partial_target_array(runtime: MatchRuntime) -> bool:
	var source: CardData = _runtime_creature(runtime, "Partial target source",
		GameZone.e.LOCATION_1_PLAYER_CAMP, true)
	var invalid: CardData = _runtime_creature(runtime, "First selected target",
		GameZone.e.LOCATION_1_OPPONENT_CAMP, false)
	var valid: CardData = _runtime_creature(runtime, "Second selected target",
		GameZone.e.LOCATION_1_OPPONENT_CAMP, false)
	var filter: String = "Creature+Card.OppCtrl"
	var pool: Array[CardData] = runtime.casting.resolve_spell_target_pool(filter, source)
	if not assert_test_true(invalid in pool and valid in pool,
			"Both selected cards must initially match"):
		return false
	invalid.playerControlled = true
	pool = runtime.casting.resolve_spell_target_pool(filter, source)
	if not assert_test_true(invalid not in pool and valid in pool,
			"Only the first target must become ineligible"):
		return false
	# Spell selection currently supplies one target per instruction; exercise the
	# shared instruction API directly, which accepts a Targets array.
	var result: OperationResult = await EffectFactory.execute_effect(EffectType.Type.MOVE_CARD, {
		"Origin": "Battlefield", "Destination": "Hand.Player",
		"ValidTargets": filter, "Targets": [invalid, valid],
		InstructionSequence.EXPLICIT_TARGET_FILTER: filter,
		InstructionSequence.EXPLICIT_TARGET_POOL: "Spell",
	}, source, runtime)
	return assert_test_equal([result.success, invalid.current_zone, valid.current_zone],
		[true, GameZone.e.LOCATION_1_OPPONENT_CAMP, GameZone.e.HAND_PLAYER],
		"Partial revalidation must affect the remaining eligible target, not the invalid one")

class _SuspendedMovePresentation extends _RuntimePresentation:
	signal released
	var waiting: bool = false

	func move_card(_card: CardData, _origin: GameZone.e, _destination: GameZone.e, _index: int) -> void:
		waiting = true
		await released
		waiting = false

func test_match_runtime_shutdown_during_movement_does_not_reregister() -> bool:
	var port := _SuspendedMovePresentation.new()
	var runtime := MatchRuntime.new(port)
	var card: CardData = _runtime_creature(runtime, "Runtime interrupted entry", GameZone.e.HAND_PLAYER, true)
	var replacement := _CountingReplacementEffect.new(card, {"EventType": EffectType.Type.ADD_GOLD}, {})
	var ability := ReplacementAbility.new(card, EffectType.Type.ADD_GOLD, replacement)
	card.replacement_abilities.append(ability)
	var results: Array[OperationResult] = []
	_runtime_move_and_record(runtime, card, results)
	if not assert_test_true(port.waiting and card.current_zone == GameZone.e.LOCATION_1_PLAYER_CAMP, "The test must suspend between model movement and presentation completion"):
		return false
	runtime.shutdown()
	port.released.emit()
	if not assert_test_true(results.size() == 1 and results[0].status == OperationResult.Status.CANCELLED, "Late movement completion must retain cancellation status"):
		return false
	if not assert_test_equal(card.current_zone, GameZone.e.LOCATION_1_PLAYER_CAMP, "Shutdown must not roll back already-applied model movement"):
		return false
	if not assert_test_equal(runtime.replacements.get_effect_count(), 0, "Late entry must not re-register continuous abilities after shutdown"):
		return false
	if not assert_test_true(port.records.is_empty() and runtime.trigger_queue.size() == 0, "Late completion must neither present events nor queue entry triggers"):
		return false
	return assert_test_false(runtime.between_turns.is_connected(ability._on_refresh_signal), "Late entry must not recreate refresh subscriptions")

func _runtime_move_and_record(runtime: MatchRuntime, card: CardData, results: Array[OperationResult]) -> void:
	results.append(await runtime._resolve_card_movement(card, GameZone.e.LOCATION_1_PLAYER_CAMP))

func test_match_runtime_outcome_rules_capture_without_scene() -> bool:
	var runtime := MatchRuntime.new(_RuntimePresentation.new())
	var data: GameData = runtime.data
	var location: CombatLocationData = data.get_combat_location(2)
	var lieutenant: LieutenantData = data.get_lieutenant_data_by_role("combo")
	lieutenant.record_refill()
	var notices: Array = []
	var danger_changes: Array[int] = []
	location.base_danger.value_changed.connect(func(value: int, _old_value: int) -> void:
		danger_changes.append(value))
	runtime.outcomes.location_capturing.connect(func(index: int, by_player: bool) -> void:
		notices.append([index, by_player, data.player_points.value, location.player_life.value, location.opponent_life.value]))
	runtime.outcomes.apply_location_damage(2, 0, true)
	runtime.outcomes.apply_location_damage(2, -2, false)
	if not assert_test_equal([location.player_life.value, location.opponent_life.value], [10, 10], "Nonpositive damage must not reduce life"):
		return false
	runtime.outcomes.apply_location_damage(2, 9, true)
	await runtime.outcomes.check_captures()
	if not assert_test_true(notices.is_empty(), "Below-threshold progress must not capture"):
		return false
	runtime.outcomes.apply_location_damage(2, 1, true)
	runtime.outcomes.apply_location_damage(2, 10, false)
	var gold: int = data.player_gold.value
	await runtime.outcomes.check_captures()
	if not assert_test_equal(notices, [[2, true, 0, 0, 0], [2, false, 0, 0, 0]], "A tie must notify both sides before rewards/reset"):
		return false
	if not assert_test_equal([data.player_gold.value, data.player_shield.value, data.player_life.value], [gold + 1, 2, 3], "Opponent conquest must grant gold and deal shield-first damage"):
		return false
	if not assert_test_equal([data.player_points.value, location.base_danger.value, lieutenant.player_wins], [1, 0, 1], "Tie must award the player point and Lieutenant win while both danger effects cancel"):
		return false
	if not assert_test_equal(danger_changes, [1, 0], "Tie must apply both danger effects separately, player increase first"):
		return false
	if not assert_test_equal([location.player_life.value, location.opponent_life.value], [10, 10], "Conquest must reset both life totals"):
		return false
	if not assert_test_equal([lieutenant.lieutenant_wins, lieutenant.refills_since_reset], [1, 0], "Tie must count both wins and reset the player's refill counter"):
		return false
	runtime.outcomes.apply_location_damage(2, 10, true)
	await runtime.outcomes.check_captures()
	await runtime.outcomes.check_captures()
	if not assert_test_equal([data.player_points.value, lieutenant.player_wins, lieutenant.refills_since_reset], [2, 2, 0], "Player conquest must reward once, update its Lieutenant and reset its refill counter"):
		return false
	if not assert_test_equal(data.get_lieutenant_data_by_role("control").player_wins, 0, "Other Lieutenant counters must remain untouched"):
		return false
	if not assert_test_equal(notices.size(), 3, "Reset life must prevent duplicate captures"):
		return false
	runtime.shutdown()
	return true

func test_location_life_asymmetric_overkill() -> bool:
	var runtime := MatchRuntime.new(_RuntimePresentation.new())
	var location: CombatLocationData = runtime.data.get_combat_location(0)
	var notices: Array = []
	runtime.outcomes.location_capturing.connect(func(_index: int, by_player: bool) -> void:
		notices.append([by_player, location.player_life.value, location.opponent_life.value]))
	runtime.outcomes.apply_location_damage(0, 13, true)
	runtime.outcomes.apply_location_damage(0, 11, false)
	if not assert_test_equal([location.player_life.value, location.opponent_life.value], [-1, -3], "Overkill must remain negative until capture resolution"):
		return false
	await runtime.outcomes.check_captures()
	if not assert_test_equal(notices, [[true, -1, -3]], "Higher remaining life wins simultaneous overkill"):
		return false
	runtime.outcomes.apply_location_damage(0, 11, true)
	runtime.outcomes.apply_location_damage(0, 13, false)
	await runtime.outcomes.check_captures()
	if not assert_test_equal(notices, [[true, -1, -3], [false, -3, -1]], "Reversing overkill must reverse the winner"):
		return false
	if not assert_test_equal([runtime.data.player_points.value, runtime.data.player_gold.value, location.player_life.value, location.opponent_life.value], [1, 4, 10, 10], "Each winner must receive only its own reward and reset life"):
		return false
	runtime.shutdown()
	return true

class _CaptureMovementObserver extends ReplacementEffect:
	var events: Array = []

	func applies_to_specific(context: Dictionary, _runtime: MatchRuntime) -> bool:
		return context.get("Cause") == "Sacrifice"

	func apply_modification(context: Dictionary, _runtime: MatchRuntime) -> Dictionary:
		events.append([context.get("Targets", [])[0], context.get("OriginZone"), context.get("eventOwner"), context.get("eventOwnerRole")])
		return context

func test_capture_threshold_waits_for_post_combat() -> bool:
	var runtime := MatchRuntime.new(_RuntimePresentation.new())
	var passed: bool = await _check_capture_threshold_waits(runtime)
	runtime.shutdown()
	return passed

func _check_capture_threshold_waits(runtime: MatchRuntime) -> bool:
	var victim: CardData = _runtime_creature(runtime, "Threshold victim", GameZone.e.LOCATION_1_PLAYER_CAMP, true)
	var neighbor: CardData = _runtime_creature(runtime, "Nonlethal neighbor", GameZone.e.LOCATION_2_PLAYER_CAMP, true)
	var first: CombatLocationData = runtime.data.get_combat_location(0)
	var second: CombatLocationData = runtime.data.get_combat_location(1)
	runtime.outcomes.apply_location_damage(0, 10, true)
	runtime.outcomes.apply_location_damage(1, 9, true)
	await runtime.resolveStateBasedAction()
	await runtime.resolve_queue()
	if not assert_test_equal([first.opponent_life.value, second.opponent_life.value,
			victim.current_zone, runtime.data.player_points.value],
			[0, 1, GameZone.e.LOCATION_1_PLAYER_CAMP, 0],
			"Ordinary state checks must not capture a lethal location"):
		return false
	var snapshots: Array = []
	var on_capture: Callable = func(index: int, _side: bool) -> void:
		snapshots.append([index, runtime.data.combatLocationDatas.map(
			func(location: CombatLocationData) -> bool: return location.isCombatResolved.value)])
	runtime.outcomes.location_capturing.connect(on_capture)
	for location: CombatLocationData in runtime.data.combatLocationDatas:
		location.isCombatResolved.value = true
	await runtime.turns.start_turn(false)
	if not assert_test_equal([snapshots, victim.current_zone, first.opponent_life.value],
			[[], GameZone.e.LOCATION_1_PLAYER_CAMP, 0],
			"End turn with no unresolved combat must not open a capture window"):
		runtime.outcomes.location_capturing.disconnect(on_capture)
		return false
	await runtime.combat.resolve_zone(GameZone.e.COMBAT_PLAYER_3)
	runtime.outcomes.location_capturing.disconnect(on_capture)
	if not assert_test_equal(snapshots.size(), 1,
			"A subsequent combat must capture the already-lethal location"):
		return false
	return assert_test_equal([victim.current_zone, neighbor.current_zone,
			first.opponent_life.value, second.opponent_life.value, runtime.data.player_points.value],
			[GameZone.e.GRAVEYARD_PLAYER, GameZone.e.LOCATION_2_PLAYER_CAMP, 10, 1, 1],
			"Post-combat capture affects only the lethal location and preserves nonlethal progress")

class _CaptureWaveGoldObserver extends ReplacementEffect:
	var victims: Array[CardData] = []
	var snapshots: Array = []

	func apply_modification(context: Dictionary, runtime: MatchRuntime) -> Dictionary:
		snapshots.append([context.get("Amount"), runtime.data.player_points.value,
			victims.map(func(card: CardData) -> GameZone.e: return card.current_zone)])
		return context

class _CaptureWaveDamageObserver extends ReplacementEffect:
	var victims: Array[CardData] = []
	var snapshots: Array = []

	func apply_modification(context: Dictionary, runtime: MatchRuntime) -> Dictionary:
		snapshots.append([runtime.data.player_points.value,
			victims.map(func(card: CardData) -> GameZone.e: return card.current_zone)])
		return context

func test_post_combat_deaths_draw_and_capture_waves() -> bool:
	var runtime := MatchRuntime.new(_RuntimePresentation.new())
	var passed: bool = await _check_post_combat_deaths_draw_and_capture_waves(runtime)
	runtime.shutdown()
	return passed

func _check_post_combat_deaths_draw_and_capture_waves(runtime: MatchRuntime) -> bool:
	var dead: CardData = _runtime_creature(runtime, "Combat death trigger",
		GameZone.e.COMBAT_PLAYER_1, true, 1)
	_runtime_creature(runtime, "Combat blocker", GameZone.e.COMBAT_OPPONENT_1, false, 1)
	var survivor: CardData = _runtime_creature(runtime, "Unblocked survivor",
		GameZone.e.COMBAT_PLAYER_1, true, 4)
	var drawn: CardData = _runtime_creature(runtime, "Combat draw", GameZone.e.DECK_PLAYER, true, 1)
	var wave_one: CardData = _runtime_creature(runtime, "Wave one trigger",
		GameZone.e.LOCATION_2_PLAYER_CAMP, true, 2)
	var wave_two: CardData = _runtime_creature(runtime, "Wave two trigger",
		GameZone.e.LOCATION_3_PLAYER_CAMP, true, 2)
	_runtime_capture_permanent(runtime, "Opponent relic", GameZone.e.LOCATION_2_OPPONENT_CAMP,
		false, false, false, CardData.CardType.RELIC, "control")
	var combat_death := TriggeredAbility.new(dead, TriggeredAbility.GameEventType.CARD_DIED, EffectType.Type.ADD_GOLD)
	combat_death.trigger_conditions[TriggeredAbility.TriggerCondition.VALID_CARD] = "Card.Self"
	combat_death.effect_parameters = {"Amount": 2}
	dead.triggered_abilities.append(combat_death)
	combat_death.register_to_game(runtime)
	var end_combat := TriggeredAbility.new(survivor, TriggeredAbility.GameEventType.END_OF_COMBAT, EffectType.Type.ADD_GOLD)
	end_combat.effect_parameters = {"Amount": 3}
	survivor.triggered_abilities.append(end_combat)
	end_combat.register_to_game(runtime)
	var wave_damage := TriggeredAbility.new(wave_one, TriggeredAbility.GameEventType.CARD_DIED, EffectType.Type.DEAL_DAMAGE)
	wave_damage.trigger_conditions[TriggeredAbility.TriggerCondition.VALID_CARD] = "Card.Self"
	wave_damage.effect_parameters = {"Targets": [wave_two], "LocationIndex": 2, "NumDamage": 1, "PlayerDamage": true}
	wave_one.triggered_abilities.append(wave_damage)
	wave_damage.register_to_game(runtime)
	var wave_gold := TriggeredAbility.new(wave_two, TriggeredAbility.GameEventType.CARD_DIED, EffectType.Type.ADD_GOLD)
	wave_gold.trigger_conditions[TriggeredAbility.TriggerCondition.VALID_CARD] = "Card.Self"
	wave_gold.effect_parameters = {"Amount": 4}
	wave_two.triggered_abilities.append(wave_gold)
	wave_gold.register_to_game(runtime)
	var observer := _CaptureWaveGoldObserver.new(wave_two, {"EventType": EffectType.Type.ADD_GOLD}, {})
	observer.victims = [dead, survivor, wave_one, wave_two]
	runtime.replacements.register_replacement_effect(observer)
	var captures: Array = []
	var on_capture: Callable = func(index: int, by_player: bool) -> void:
		captures.append([index, by_player, drawn.current_zone, observer.snapshots.size()])
	runtime.outcomes.location_capturing.connect(on_capture)
	runtime.data.get_combat_location(0).opponent_life.value = 4
	runtime.data.get_combat_location(1).player_life.value = 0
	runtime.data.get_combat_location(2).opponent_life.value = 1
	await runtime.combat.resolve_zone(GameZone.e.COMBAT_PLAYER_1)
	runtime.outcomes.location_capturing.disconnect(on_capture)
	runtime.replacements.unregister_replacement_effect(observer)
	wave_damage.effect_parameters.erase("Targets")
	if not assert_test_equal(observer.snapshots, [
			[2, 0, [GameZone.e.GRAVEYARD_PLAYER, GameZone.e.COMBAT_PLAYER_1,
				GameZone.e.LOCATION_2_PLAYER_CAMP, GameZone.e.LOCATION_3_PLAYER_CAMP]],
			[3, 0, [GameZone.e.GRAVEYARD_PLAYER, GameZone.e.LOCATION_1_PLAYER_CAMP,
				GameZone.e.LOCATION_2_PLAYER_CAMP, GameZone.e.LOCATION_3_PLAYER_CAMP]],
			[4, 2, [GameZone.e.GRAVEYARD_PLAYER, GameZone.e.GRAVEYARD_PLAYER,
				GameZone.e.GRAVEYARD_PLAYER, GameZone.e.GRAVEYARD_PLAYER]],
		], "Combat death and end-of-combat effects resolve while the survivor is alive; second-wave death follows first-wave rewards"):
		return false
	if not assert_test_equal(captures, [
			[0, true, GameZone.e.HAND_PLAYER, 2],
			[1, false, GameZone.e.HAND_PLAYER, 2],
			[2, true, GameZone.e.HAND_PLAYER, 2]],
			"Draw, combat death and end-of-combat effects precede captures; a capture death creates the next wave"):
		return false
	return assert_test_equal([runtime.data.player_gold.value, runtime.data.player_points.value,
			runtime.data.get_lieutenant_data_by_role("control").gold.value],
		[13, 2, 0], "Only triggered effects and the opponent-capture bonus award gold")

func test_capture_waves_finish_before_triggers_and_end_turn() -> bool:
	var runtime := MatchRuntime.new(_RuntimePresentation.new())
	var passed: bool = await _check_capture_waves(runtime)
	runtime.shutdown()
	return passed

func _check_capture_waves(runtime: MatchRuntime) -> bool:
	var victims: Array[CardData] = []
	for index: int in range(3):
		victims.append(_runtime_creature(runtime, "Wave victim %d" % index,
			GameZone.camp_zone_for(index, true), true))
	var damage := TriggeredAbility.new(victims[0], TriggeredAbility.GameEventType.CARD_DIED, EffectType.Type.DEAL_DAMAGE)
	damage.trigger_conditions[TriggeredAbility.TriggerCondition.VALID_CARD] = "Card.Self"
	damage.effect_parameters = {"Targets": [victims[2]], "LocationIndex": 2, "NumDamage": 1, "PlayerDamage": true}
	victims[0].triggered_abilities.append(damage)
	damage.register_to_game(runtime)
	for index: int in [1, 2]:
		var death := TriggeredAbility.new(victims[index], TriggeredAbility.GameEventType.CARD_DIED, EffectType.Type.ADD_GOLD)
		death.trigger_conditions[TriggeredAbility.TriggerCondition.VALID_CARD] = "Card.Self"
		death.effect_parameters = {"Amount": index}
		victims[index].triggered_abilities.append(death)
		death.register_to_game(runtime)
	var phase_source: CardData = _runtime_creature(runtime, "End turn marker", GameZone.e.HAND_PLAYER, true)
	var phase := TriggeredAbility.new(phase_source, TriggeredAbility.GameEventType.END_OF_TURN, EffectType.Type.ADD_GOLD)
	phase.effect_parameters = {"Amount": 7}
	runtime.register_orphaned_ability(phase)
	var observer := _CaptureWaveGoldObserver.new(phase_source, {"EventType": EffectType.Type.ADD_GOLD}, {})
	observer.victims = victims
	runtime.replacements.register_replacement_effect(observer)
	var damage_observer := _CaptureWaveDamageObserver.new(phase_source, {"EventType": EffectType.Type.DEAL_DAMAGE}, {})
	damage_observer.victims = victims
	runtime.replacements.register_replacement_effect(damage_observer)
	var captures: Array[int] = []
	runtime.outcomes.location_capturing.connect(func(index: int, _side: bool) -> void: captures.append(index))
	runtime.outcomes.apply_location_damage(0, 10, true)
	runtime.outcomes.apply_location_damage(1, 10, true)
	runtime.outcomes.apply_location_damage(2, 9, true)
	await runtime.turns.start_turn(false)
	damage.effect_parameters.erase("Targets")
	runtime.replacements.unregister_replacement_effect(observer)
	runtime.replacements.unregister_replacement_effect(damage_observer)
	if not assert_test_equal(captures, [0, 1, 2], "Trigger damage must capture the third location in a subsequent wave"):
		return false
	if not assert_test_equal(damage_observer.snapshots,
			[[2, [GameZone.e.GRAVEYARD_PLAYER, GameZone.e.GRAVEYARD_PLAYER, GameZone.e.LOCATION_3_PLAYER_CAMP]]],
			"The damage trigger must also wait for both first-wave cleanups and rewards"):
		return false
	return assert_test_equal(observer.snapshots, [
		[1, 2, [GameZone.e.GRAVEYARD_PLAYER, GameZone.e.GRAVEYARD_PLAYER, GameZone.e.LOCATION_3_PLAYER_CAMP]],
		[2, 3, [GameZone.e.GRAVEYARD_PLAYER, GameZone.e.GRAVEYARD_PLAYER, GameZone.e.GRAVEYARD_PLAYER]],
		[7, 3, [GameZone.e.GRAVEYARD_PLAYER, GameZone.e.GRAVEYARD_PLAYER, GameZone.e.GRAVEYARD_PLAYER]],
	], "All first-wave rewards and cleanup must precede death triggers; next wave must precede ordinary end-turn abilities")

func test_location_capture_sacrifices_and_settles_triggers() -> bool:
	var runtime := MatchRuntime.new(_RuntimePresentation.new())
	var zones: Array[GameZone.e] = [GameZone.e.COMBAT_PLAYER_1, GameZone.e.LOCATION_1_PLAYER_CAMP,
		GameZone.e.COMBAT_OPPONENT_1, GameZone.e.LOCATION_1_OPPONENT_CAMP]
	var cards: Array[CardData] = []
	for i: int in range(zones.size()):
		if i == 3:
			var relic := CardData.new()
			relic.cardName = "Capture relic"
			relic.addType(CardData.CardType.RELIC)
			cards.append(runtime.createCardData(relic, zones[i], false))
		else:
			cards.append(_runtime_creature(runtime, "Capture victim %d" % i, zones[i], i < 2))
	# An opponent-owned creature controlled by the player returns to its owner's graveyard.
	cards[2].playerControlled = true
	cards[3].lieutenant_role = "aggro"
	var outside: CardData = _runtime_creature(runtime, "Outside", GameZone.e.LOCATION_2_PLAYER_CAMP, true)
	var death := TriggeredAbility.new(cards[0], TriggeredAbility.GameEventType.CARD_DIED, EffectType.Type.ADD_GOLD)
	death.trigger_conditions[TriggeredAbility.TriggerCondition.VALID_CARD] = "Card.Self"
	death.effect_parameters = {"Amount": 2}
	cards[0].triggered_abilities.append(death)
	death.register_to_game(runtime)
	var observer := _CaptureMovementObserver.new(outside, {"EventType": EffectType.Type.MOVE_CARD}, {})
	runtime.replacements.register_replacement_effect(observer)
	var snapshots: Array = []
	var data: GameData = runtime.data
	var location: CombatLocationData = data.get_combat_location(0)
	runtime.outcomes.location_capturing.connect(func(_index: int, _by_player: bool) -> void:
		snapshots.append([data.player_gold.value, data.player_points.value, location.opponent_life.value]))
	runtime.outcomes.apply_location_damage(0, 10, true)
	await runtime.outcomes.check_captures()
	runtime.replacements.unregister_replacement_effect(observer)
	if not assert_test_equal(observer.events.size(), 4, "All four zones must use sacrifice movement events"):
		return false
	for i: int in range(cards.size()):
		var matching: Array = observer.events.filter(func(entry: Array) -> bool: return entry[0] == cards[i])
		if not assert_test_equal(matching.size(), 1, "Each permanent must have exactly one sacrifice event"):
			return false
		var event: Array = matching[0]
		if not assert_test_equal(event, [cards[i], zones[i], Effect.GameEventScript.Owner.PLAYER if i < 3 else Effect.GameEventScript.Owner.OPPONENT, "" if i < 3 else "aggro"], "Sacrifice events must identify origin and controller"):
			return false
		if not assert_test_equal(cards[i].current_zone, GameZone.e.GRAVEYARD_PLAYER if i < 2 else GameZone.e.GRAVEYARD_OPPONENT, "Sacrificed cards must go to their owner's graveyard"):
			return false
	if not assert_test_equal(outside.current_zone, GameZone.e.LOCATION_2_PLAYER_CAMP, "Other locations must remain untouched"):
		return false
	if not assert_test_equal(snapshots, [[3, 0, 0]], "No sacrifice gold precedes capture notification or queued death triggers"):
		return false
	if not assert_test_equal(data.player_gold.value, 5, "The queued death trigger must still resolve after capture rewards"):
		return false
	runtime.shutdown()
	return true

func test_location_capture_respects_movement_replacement() -> bool:
	var runtime := MatchRuntime.new(_RuntimePresentation.new())
	var card: CardData = _runtime_creature(runtime, "Redirected sacrifice", GameZone.e.LOCATION_1_PLAYER_CAMP, true)
	var protected: CardData = _runtime_creature(runtime, "Prevented sacrifice", GameZone.e.COMBAT_PLAYER_1, true)
	var replacement := _RedirectMoveReplacementEffect.new(card, {"EventType": EffectType.Type.MOVE_CARD}, {})
	var prevention := _CancelHealReplacementEffect.new(protected, {"EventType": EffectType.Type.MOVE_CARD}, {})
	runtime.replacements.register_replacement_effect(replacement)
	runtime.replacements.register_replacement_effect(prevention)
	runtime.outcomes.apply_location_damage(0, 10, true)
	await runtime.outcomes.check_captures()
	runtime.replacements.unregister_replacement_effect(replacement)
	runtime.replacements.unregister_replacement_effect(prevention)
	if not assert_test_equal(card.current_zone, GameZone.e.HAND_PLAYER, "Capture sacrifice must respect movement replacement"):
		return false
	if not assert_test_equal(protected.current_zone, GameZone.e.COMBAT_PLAYER_1, "A prevented sacrifice must leave the permanent in play"):
		return false
	if not assert_test_equal(runtime.data.player_points.value, 1, "A redirected sacrifice must not prevent capture rewards"):
		return false
	if not assert_test_equal(runtime.data.player_gold.value, 3,
			"Redirected and prevented sacrifices must not award gold"):
		return false
	runtime.shutdown()
	return true

func test_capture_sacrifices_never_award_permanent_gold() -> bool:
	for by_player: bool in [true, false]:
		for owner: bool in [true, false]:
			for controller: bool in [true, false]:
				for card_type: String in ["Creature", "Relic", "Artifact"]:
					for token: bool in [true, false]:
						var runtime := MatchRuntime.new(_RuntimePresentation.new())
						var passed: bool = await _check_capture_permanent_no_gold(runtime,
							by_player, owner, controller, card_type, token)
						runtime.shutdown()
						if not passed:
							return false
	return true

func _check_capture_permanent_no_gold(runtime: MatchRuntime, by_player: bool,
		owner: bool, controller: bool, card_type: String, token: bool) -> bool:
	var template: CardData = CardLoaderAL.parse_card_data(
		"Name:Synthetic permanent\nTypes:%s\nPower:2\nToughness:2" % card_type)
	var card: CardData = runtime.createCardData(template, GameZone.camp_zone_for(0, controller), owner)
	card.playerControlled = controller
	card.isToken = token
	card.lieutenant_role = "aggro"
	var before: int = runtime.data.player_gold.value
	await runtime.outcomes.capture(0, by_player)
	var label: String = "%s owner=%s controller=%s token=%s winner=%s" % [
		card_type, owner, controller, token, by_player]
	if not assert_test_equal(card.current_zone,
			GameZone.e.GRAVEYARD_PLAYER if owner else GameZone.e.GRAVEYARD_OPPONENT,
			"Capture sacrifices to the owner's graveyard: " + label):
		return false
	var lieutenant: LieutenantData = runtime.data.get_lieutenant_data_by_role("aggro")
	return assert_test_equal([runtime.data.player_gold.value, lieutenant.gold.value],
			[before + (0 if by_player else 1), 0],
			"Only an opponent capture awards its separate player gold: " + label)

func test_capture_review_created_opponent_role_and_hand() -> bool:
	var runtime := MatchRuntime.new(_RuntimePresentation.new())
	var passed: bool = await _capture_review_created_opponent_role(runtime)
	runtime.shutdown()
	return passed

func _capture_review_created_opponent_role(runtime: MatchRuntime) -> bool:
	var template := CardLoaderAL.parse_card_data(
		"Name:Capture review creation\nTypes:Creature\nPower:2\nToughness:2")
	var observed: Array = []
	var observer: Callable = func(zone: GameZone.e, card: CardData, added: bool, _deferred: bool) -> void:
		if added and card.cardName == "Capture review creation":
			observed.append([zone, card.lieutenant_role, card.playerOwned, card.playerControlled])
	runtime.data.zone_card_changed.connect(observer)
	var battlefield := Effect.GameEventScript.new(EffectType.Type.CREATE_CARD, {
		"CardPool": [template], "NumCard": 1, "DestinationZone": GameZone.e.LOCATION_2_OPPONENT_CAMP,
		"eventOwner": Effect.GameEventScript.Owner.OPPONENT, "eventOwnerRole": "control"
	}, null)
	await runtime.event_resolver.resolve(battlefield, runtime)
	var hand := Effect.GameEventScript.new(EffectType.Type.CREATE_CARD, {
		"CardPool": [template], "NumCard": 1, "DestinationZone": GameZone.e.HAND_COMBO,
		"eventOwner": Effect.GameEventScript.Owner.OPPONENT, "eventOwnerRole": "aggro"
	}, null)
	await runtime.event_resolver.resolve(hand, runtime)
	runtime.data.zone_card_changed.disconnect(observer)
	if not assert_test_equal(observed, [
			[GameZone.e.LOCATION_2_OPPONENT_CAMP, "control", false, false],
			[GameZone.e.HAND_COMBO, "combo", false, false]],
			"Creation must publish the assigned role before zone observers; Lieutenant hand overrides the event role"):
		return false
	var created: CardData = runtime.data.get_cards_in_zone(GameZone.e.LOCATION_2_OPPONENT_CAMP)[0]
	await runtime.outcomes.capture(1, true)
	var control: LieutenantData = runtime.data.get_lieutenant_data_by_role("control")
	if not assert_test_equal([created.current_zone, control.gold.value],
			[GameZone.e.GRAVEYARD_OPPONENT, 0],
			"The directly created permanent is sacrificed without awarding gold"):
		return false
	return assert_test_equal([runtime.data.lieutenant_datas[0].gold.value,
			runtime.data.lieutenant_datas[2].gold.value], [0, 0],
			"Neither other Lieutenant receives gold")

func test_capture_review_fallback_continuations_and_records() -> bool:
	for mode: String in ["always", "if_success", "if_failure", "when_success"]:
		var runtime := MatchRuntime.new(_RuntimePresentation.new())
		var passed: bool = await _capture_review_fallback(runtime, mode, false)
		runtime.shutdown()
		if not passed:
			return false
	return true

func test_capture_review_fallback_cancellation() -> bool:
	var runtime := MatchRuntime.new(_RuntimePresentation.new())
	var passed: bool = await _capture_review_fallback(runtime, "always", true)
	runtime.shutdown()
	return passed

func _capture_review_fallback(runtime: MatchRuntime, mode: String, cancel: bool) -> bool:
	var source: CardData = _runtime_creature(runtime, "Fallback review", GameZone.e.LOCATION_1_PLAYER_CAMP, true)
	source.damage = 2
	runtime.data.player_gold.value = 0
	var prevention := _CancelHealReplacementEffect.new(source, {"EventType": EffectType.Type.HEAL}, {})
	runtime.replacements.register_replacement_effect(prevention)
	if cancel:
		runtime.data.player_gold.value_changed.connect(
			func(_new: int, _old: int) -> void: runtime.interactions.shutdown(), CONNECT_ONE_SHOT)
	var result: OperationResult = await EffectFactory.execute_effect(EffectType.Type.HEAL, {
		"Targets": [source], "Amount": 1,
		"alternativeResolve_effect_type": "AddGold",
		"alternativeResolve_parameters": {
			"Amount": 2, "subAbility_effect_type": "AddGold",
			"subAbility_parameters": {"Amount": 3}
		},
		"subAbility_mode": mode, "subAbility_effect_type": "AddGold",
		"subAbility_parameters": {"Amount": 5}
	}, source, runtime)
	runtime.replacements.unregister_replacement_effect(prevention)
	if cancel:
		if not assert_test_equal(result.status, OperationResult.Status.CANCELLED,
				"Cancellation during the fallback must propagate"):
			return false
		return assert_test_equal([runtime.data.player_gold.value, source.damage], [2, 2],
			"Cancellation must stop both nested and original follow-ups")
	var amounts: Array = result.events.map(func(record: Dictionary) -> int:
		return int(record.get("data", {}).get("amount", -1)))
	var expected: Array = [2, 3, 5] if mode == "always" else [2, 3]
	if not assert_test_equal(result.status, OperationResult.Status.COMPLETED, "The fallback must succeed"):
		return false
	if not assert_test_equal(amounts, expected,
			"Result records must retain fallback nesting and only the unconditional original continuation: " + mode):
		return false
	return assert_test_equal([runtime.data.player_gold.value, source.damage],
		[10 if mode == "always" else 5, 2], "Prevention and follow-up effects must match their records: " + mode)

func test_capture_review_permanent_types() -> bool:
	var runtime := MatchRuntime.new(_RuntimePresentation.new())
	var passed: bool = await _capture_review_permanent_types(runtime)
	runtime.shutdown()
	return passed

class _CaptureReviewRewardObserver extends ReplacementEffect:
	var rewarded: Array[CardData] = []

	func apply_modification(context: Dictionary, _runtime: MatchRuntime) -> Dictionary:
		var card: CardData = context.get("dying_card")
		if card:
			rewarded.append(card)
		return context

func _capture_review_permanent_types(runtime: MatchRuntime) -> bool:
	var definitions: Array[String] = [
		"Name:Review spell\nTypes:Spell",
		"Name:Review artifact\nTypes:Artifact",
		"Name:Review relic\nTypes:Relic",
		"Name:Review creature\nTypes:Creature\nPower:2\nToughness:2"
	]
	var cards: Array[CardData] = []
	for definition: String in definitions:
		cards.append(runtime.createCardData(CardLoaderAL.parse_card_data(definition),
			GameZone.e.LOCATION_1_PLAYER_CAMP, true))
	if not assert_test_true(cards[1].hasSubtype("Artifact") and not cards[1].hasType(CardData.CardType.RELIC),
			"The artifact-only fixture must use the production Artifact subtype representation"):
		return false
	var source: CardData = _runtime_creature(runtime, "Review reward observer",
		GameZone.e.LOCATION_2_PLAYER_CAMP, true)
	var observer := _CaptureReviewRewardObserver.new(source, {"EventType": EffectType.Type.ADD_GOLD}, {})
	runtime.replacements.register_replacement_effect(observer)
	var before: int = runtime.data.player_gold.value
	await runtime.outcomes.capture(0, true)
	runtime.replacements.unregister_replacement_effect(observer)
	if not assert_test_equal(runtime.data.player_gold.value, before,
			"Capture cleanup awards no gold for any card type"):
		return false
	for index: int in range(cards.size()):
		if not assert_test_equal(observer.rewarded.count(cards[index]), 0,
				"Capture must emit no sacrifice-gold event for " + cards[index].cardName):
			return false
	for card: CardData in cards:
		if not assert_test_equal(card.current_zone, GameZone.e.GRAVEYARD_PLAYER,
				"Capture cleanup still sacrifices each card regardless of reward eligibility"):
			return false
	return true

func test_capture_review_untyped_card_no_reward() -> bool:
	var runtime := MatchRuntime.new(_RuntimePresentation.new())
	var template: CardData = CardLoaderAL.parse_card_data("Name:Review untyped")
	var card: CardData = runtime.createCardData(template, GameZone.e.LOCATION_1_PLAYER_CAMP, true)
	var before: int = runtime.data.player_gold.value
	await runtime.outcomes.capture(0, true)
	var passed: bool = assert_test_equal(card.current_zone, GameZone.e.GRAVEYARD_PLAYER,
		"Untyped cards still undergo capture cleanup")
	if passed:
		passed = assert_test_equal(runtime.data.player_gold.value, before,
			"An untyped card is not a permanent and must not award capture gold")
	runtime.shutdown()
	return passed

class _CaptureGoldOrderingObserver extends ReplacementEffect:
	var watched_cards: Array[CardData] = []
	var snapshots: Array = []

	func apply_modification(context: Dictionary, runtime: MatchRuntime) -> Dictionary:
		snapshots.append([context.get("Amount"), runtime.data.player_gold.value,
			runtime.data.player_points.value,
			watched_cards.map(func(card: CardData) -> GameZone.e: return card.current_zone)])
		return context

func test_capture_gold_multiple_locations_precedes_queued_triggers() -> bool:
	var runtime := MatchRuntime.new(_RuntimePresentation.new())
	var player_victim: CardData = _runtime_capture_permanent(runtime, "Player capture victim",
		GameZone.e.LOCATION_1_PLAYER_CAMP, true, true)
	var opponent_victims: Array[CardData] = [
		_runtime_capture_permanent(runtime, "First opponent victim",
			GameZone.e.LOCATION_2_OPPONENT_CAMP, false, false, false, CardData.CardType.CREATURE, "control"),
		_runtime_capture_permanent(runtime, "Second opponent victim",
			GameZone.e.COMBAT_OPPONENT_2, false, false, false, CardData.CardType.CREATURE, "control"),
	]
	var death_trigger := TriggeredAbility.new(player_victim,
		TriggeredAbility.GameEventType.CARD_DIED, EffectType.Type.ADD_GOLD)
	death_trigger.trigger_conditions[TriggeredAbility.TriggerCondition.VALID_CARD] = "Card.Self"
	death_trigger.effect_parameters = {"Amount": 2}
	player_victim.triggered_abilities.append(death_trigger)
	death_trigger.register_to_game(runtime)
	var outside: CardData = _runtime_creature(runtime, "Capture gold observer",
		GameZone.e.LOCATION_3_PLAYER_CAMP, true)
	var observer := _CaptureGoldOrderingObserver.new(outside, {"EventType": EffectType.Type.ADD_GOLD}, {})
	observer.watched_cards = [player_victim, opponent_victims[0], opponent_victims[1]]
	runtime.replacements.register_replacement_effect(observer)
	runtime.outcomes.apply_location_damage(0, 10, true)
	runtime.outcomes.apply_location_damage(1, 10, false)
	await runtime.outcomes.check_captures()
	runtime.replacements.unregister_replacement_effect(observer)
	if not assert_test_equal([player_victim.current_zone, opponent_victims[0].current_zone,
			opponent_victims[1].current_zone],
			[GameZone.e.GRAVEYARD_PLAYER, GameZone.e.GRAVEYARD_OPPONENT, GameZone.e.GRAVEYARD_OPPONENT],
			"Both locations must complete their sacrifice cleanup"):
		runtime.shutdown()
		return false
	if not assert_test_equal(runtime.data.player_gold.value, 6,
			"Only the opponent capture reward and queued death trigger award gold"):
		runtime.shutdown()
		return false
	if not assert_test_equal(runtime.data.get_lieutenant_data_by_role("control").gold.value, 0,
			"Opponent sacrifices must not award gold to their Lieutenant"):
		runtime.shutdown()
		return false
	var queued_trigger: Array = observer.snapshots.filter(
		func(snapshot: Array) -> bool: return snapshot[0] == 2)
	if not assert_test_equal(queued_trigger, [[2, 4, 1,
			[GameZone.e.GRAVEYARD_PLAYER, GameZone.e.GRAVEYARD_OPPONENT, GameZone.e.GRAVEYARD_OPPONENT]]],
			"The queued death trigger must resolve after capture rewards and both locations' cleanup"):
		runtime.shutdown()
		return false
	runtime.shutdown()
	return true

func test_location_capture_shutdown_prevents_rewards() -> bool:
	var runtime := MatchRuntime.new(_RuntimePresentation.new())
	var location: CombatLocationData = runtime.data.get_combat_location(0)
	var runtime_ref: WeakRef = weakref(runtime)
	runtime.outcomes.location_capturing.connect(func(_index: int, _by_player: bool) -> void: runtime_ref.get_ref().shutdown())
	runtime.outcomes.apply_location_damage(0, 10, true)
	await runtime.outcomes.check_captures()
	return assert_test_equal([runtime.data.player_points.value, location.base_danger.value, location.opponent_life.value], [0, 0, 0], "Shutdown during capture notification must prevent rewards and reset")

func test_match_runtime_outcome_rules_terminal_priority_and_state_identity() -> bool:
	var runtime := MatchRuntime.new(_RuntimePresentation.new())
	if not assert_test_equal(runtime.outcomes.result(), MatchOutcomeRules.Result.ONGOING, "Fresh match must be ongoing without scene initialization"):
		return false
	runtime.data.player_points.value = 6
	if not assert_test_equal(runtime.outcomes.result(), MatchOutcomeRules.Result.VICTORY, "Six points must produce victory"):
		return false
	runtime.data.player_life.value = 0
	if not assert_test_equal(runtime.outcomes.result(), MatchOutcomeRules.Result.DEFEAT, "Defeat must retain precedence over simultaneous victory"):
		return false
	var replacement := GameData.new()
	runtime.data = replacement
	if not assert_test_equal(runtime.outcomes.result(), MatchOutcomeRules.Result.ONGOING, "Rules must use the current runtime model rather than retain replaced state"):
		return false
	replacement.player_points.value = 5
	replacement.get_combat_location(0).opponent_life.value = 0
	if not assert_test_equal(runtime.outcomes.result(), MatchOutcomeRules.Result.ONGOING, "Terminal query must not implicitly process captures or change established state-check ordering"):
		return false
	await runtime.outcomes.check_captures()
	if not assert_test_equal(runtime.outcomes.result(), MatchOutcomeRules.Result.VICTORY, "Explicit capture processing must update the next terminal query"):
		return false
	var rules_ref: WeakRef = weakref(runtime.outcomes)
	var runtime_ref: WeakRef = weakref(runtime)
	runtime.shutdown()
	runtime = null
	if not assert_test_null(runtime_ref.get_ref(), "Outcome owner must not retain its runtime"):
		return false
	return assert_test_null(rules_ref.get_ref(), "Runtime must release its rules owner")

func test_match_runtime_combat_locations_exist_without_scene() -> bool:
	var runtime := MatchRuntime.new(_RuntimePresentation.new())
	var other := MatchRuntime.new(_RuntimePresentation.new())
	if not assert_test_equal(runtime.data.combatLocationDatas.size(), 3, "Runtime must create all three combat locations without scene setup"):
		return false
	for index: int in range(3):
		var location: CombatLocationData = runtime.data.get_combat_location(index)
		if not assert_test_equal([location.player_life.value, location.opponent_life.value], [10, 10],
				"Scene-free locations must preserve initial life values"):
			return false
		if not assert_test_false(location.isCombatStarted or location.isCombatResolved.value, "Scene-free locations must start unresolved"):
			return false
	var location: CombatLocationData = runtime.data.get_combat_location(1)
	location.opponent_life.value = 3
	location.player_life.value = 4
	location.isCombatResolved.value = true
	if not assert_test_equal(runtime.data.get_combat_location(0).opponent_life.value, 10, "Locations must not share life state"):
		return false
	if not assert_test_equal(other.data.get_combat_location(1).opponent_life.value, 10, "Matches must not share combat locations"):
		return false
	runtime.data.reset_game()
	if not assert_test_equal([location.opponent_life.value, location.player_life.value], [10, 10], "Model reset must restore life values without views"):
		return false
	if not assert_test_false(location.isCombatResolved.value, "Model reset must reset completion without views"):
		return false
	runtime.shutdown()
	other.shutdown()
	return true

class _RuntimePresentation extends MatchPresentation:
	signal response(index: int)
	var records: Array[Dictionary] = []
	var calls: Array[String] = []
	var visible: bool = false
	var suspended: bool = false
	var selected_index: int = 0
	var selected_cards: Variant = []
	var request_seen: SelectionRequest

	func _show(session: InteractionCoordinator.Session) -> void:
		visible = true
		session.add_cleanup(_hide)

	func _hide() -> void:
		visible = false
		calls.append("hidden")
		response.emit(-1)

	func choose_card(session: InteractionCoordinator.Session, _items: Array[CardData], _dismissible: bool) -> int:
		calls.append("choice")
		_show(session)
		if suspended:
			return await response
		return selected_index

	func select_cards(session: InteractionCoordinator.Session, request: SelectionRequest) -> Variant:
		calls.append("selection")
		request_seen = request
		_show(session)
		if suspended:
			await response
		return selected_cards

	func queue_resolved_event(record: Dictionary) -> void:
		records.append(record)

	func flush_resolved_events() -> void:
		calls.append("flush")

class _XCostPresentation extends _RuntimePresentation:
	var selected_x: int = 0
	var maximum_seen: int = -1
	var cast_preparations: int = 0

	func prepare_cast(_session: InteractionCoordinator.Session, _card: CardData, _origin: GameZone.e) -> bool:
		cast_preparations += 1
		return true

	func choose_x(session: InteractionCoordinator.Session, _card: CardData, maximum: int) -> int:
		calls.append("x")
		maximum_seen = maximum
		_show(session)
		return selected_x

class _CastPreparationPresentation extends _RuntimePresentation:
	var prepare_succeeds: bool = true
	var prepare_calls: int = 0

	func prepare_cast(_session: InteractionCoordinator.Session, _card: CardData, _origin: GameZone.e) -> bool:
		prepare_calls += 1
		return prepare_succeeds

func test_effect_cast_before_prompt_failure_vs_decline_and_shutdown_without_scene() -> bool:
	for scenario: String in ["hook_failure", "player_decline", "shutdown"]:
		var port := _CastPreparationPresentation.new()
		port.prepare_succeeds = scenario != "hook_failure"
		port.suspended = scenario == "shutdown"
		if scenario == "player_decline":
			port.selected_cards = null
		var runtime := MatchRuntime.new(port)
		runtime.data.player_gold.value = 0
		var first_target: CardData = _runtime_creature(runtime, "Prompt failure target one",
			GameZone.e.LOCATION_1_OPPONENT_CAMP, false, 10)
		_runtime_creature(runtime, "Prompt failure target two",
			GameZone.e.LOCATION_2_OPPONENT_CAMP, false, 10)
		var template := CardData.new()
		template.cardName = "Before-prompt failure spell"
		template.addType(CardData.CardType.SPELL)
		template.goldCost = 8
		template.spell_effects = [{"effect_type": EffectType.Type.DEAL_DAMAGE,
			"effect_parameters": {"ValidTargets": "Creature", "NumDamage": 2}}]
		var spell: CardData = runtime.createCardData(template, GameZone.e.DECK_PLAYER, true)
		var results: Array[OperationResult] = []
		if scenario == "shutdown":
			_capture_effect_cast_result(runtime, spell, results)
			if not assert_test_true(port.visible and runtime.interactions.is_busy(),
					"Shutdown case must suspend at the real target prompt"):
				runtime.shutdown()
				return false
			runtime.shutdown()
		else:
			results.append(await EffectFactory.execute_effect(
				EffectType.Type.CAST, {"Target": "Self"}, spell, runtime))
		if results.is_empty() and scenario == "shutdown":
			for _frame: int in range(10):
				await get_tree().process_frame
				if not results.is_empty():
					break
		if not assert_test_equal(results.size(), 1, "Each cast outcome must settle exactly once"):
			runtime.shutdown()
			return false
		var expected_status: OperationResult.Status
		if scenario == "hook_failure":
			expected_status = OperationResult.Status.FAILED
		elif scenario == "player_decline":
			expected_status = OperationResult.Status.DECLINED
		else:
			expected_status = OperationResult.Status.CANCELLED
		var expected_selection_calls: int = 0 if scenario == "hook_failure" else 1
		var passed: bool = assert_test_equal([
			results[0].status, spell.current_zone, first_target.damage,
			port.prepare_calls, port.calls.count("selection"),
			runtime.interactions.is_busy(),
		], [
			expected_status, GameZone.e.DECK_PLAYER, 0,
			1, expected_selection_calls, false,
		], "Preparation failure is FAILED; genuine decline and shutdown retain distinct outcomes: " + scenario)
		runtime.shutdown()
		if not passed:
			return false
	return true

func _capture_effect_cast_result(runtime: MatchRuntime, spell: CardData, results: Array[OperationResult]) -> void:
	results.append(await EffectFactory.execute_effect(EffectType.Type.CAST, {"Target": "Self"}, spell, runtime))

func test_card_choice_skips_forced_and_empty_but_preserves_decline() -> bool:
	var port := _RuntimePresentation.new()
	var runtime := MatchRuntime.new(port)
	var card := CardData.new()
	if not assert_test_equal(await runtime.choose_card([], true, null), -1, "An empty choice must skip without a picker"):
		return false
	if not assert_test_equal(await runtime.choose_card([card], false, null), 0, "One mandatory choice must auto-select"):
		return false
	if not assert_test_true(port.calls.is_empty(), "Empty and forced choices must not reach the presentation"):
		return false
	port.selected_index = -1
	if not assert_test_equal(await runtime.choose_card([card], true, null), -1, "A single optional choice must preserve the option to decline"):
		return false
	runtime.shutdown()
	return assert_test_equal(port.calls, ["choice", "hidden"], "A meaningful optional choice must still use and clean up its picker")

func test_unpayable_optional_recycle_runs_nonpayment_branch() -> bool:
	var source: CardData = createCardFromName("Goblin", GameZone.e.LOCATION_1_PLAYER_CAMP)
	var before: int = game.game_data.player_gold.value
	var result: OperationResult = await EffectFactory.execute_effect(EffectType.Type.RECYCLE, {
		"Num": 3, "Mandatory": false,
		"alternativeResolve_effect_type": "AddGold",
		"alternativeResolve_parameters": {"Amount": 2},
		"subAbility_effect_type": "AddGold",
		"subAbility_parameters": {"Amount": 10},
		"subAbility_mode": "if_success",
	}, source, game)
	if not assert_test_true(result.success, "The non-payment fallback must resolve normally without an impossible prompt"):
		return false
	return assert_test_equal(game.game_data.player_gold.value, before + 2, "Unpayable Recycle must run only its non-payment branch")

func test_match_runtime_state_and_prompt_lifecycle_without_scene() -> bool:
	var port := _RuntimePresentation.new()
	var runtime := MatchRuntime.new(port)
	var other := MatchRuntime.new(_RuntimePresentation.new())
	runtime.data.player_gold.value = 12
	if not assert_test_equal(other.data.player_gold.value, 3, "Independent runtimes must not share match state"):
		return false
	var card := CardData.new()
	runtime.data.add_card_to_zone(card, GameZone.e.HAND_PLAYER)
	if not assert_test_equal(runtime.data.get_cards_in_zone(GameZone.e.HAND_PLAYER), [card], "Runtime model must work without any Game node"):
		return false
	port.selected_index = 1
	var result: Variant = await runtime.choose_card([card, CardData.new()], true, card)
	if not assert_test_equal(result, 1, "Runtime must return the supplied presentation's actual choice"):
		return false
	if not assert_test_equal(port.calls, ["choice", "hidden"], "Prompt cleanup must finish before the runtime returns"):
		return false
	if not assert_test_false(port.visible or runtime.interactions.is_busy(), "Completed prompt must release presentation and session"):
		return false
	port.queue_resolved_event({"success": true})
	await runtime.presentation.flush_resolved_events()
	if not assert_test_equal(port.records.size(), 1, "Runtime presentation contract must accept resolved event records"):
		return false
	runtime.shutdown()
	other.shutdown()
	return true

func test_match_runtime_selection_preserves_results_and_nested_sessions() -> bool:
	var port := _RuntimePresentation.new()
	var runtime := MatchRuntime.new(port)
	var card := CardData.new()
	var request := SelectionRequest.new().with_pool([card]).optional()
	var empty: Variant = await runtime.select_cards(request)
	if not assert_test_equal(empty, [], "Confirmed empty selection must remain distinct from cancellation"):
		return false
	if not assert_test_equal(port.request_seen, request, "Runtime must use the explicit request"):
		return false
	if not assert_test_equal(port.calls, ["flush", "selection", "hidden"], "Resolved presentation must flush before selection starts"):
		return false
	port.selected_cards = null
	var decline_context := ResolutionContext.new()
	decline_context.bind_interaction(runtime.interactions)
	if not assert_test_null(await runtime.select_cards(request), "Declined selection must remain null"):
		return false
	if not assert_test_false(decline_context.is_cancelled(), "A normal null selection must not cancel the caller's resolution context"):
		return false
	port.selected_cards = [card]
	var nested: Variant = await runtime.interactions.run(InteractionCoordinator.Kind.CAST,
		_runtime_select_in_cast.bind(runtime, request), card)
	if not assert_test_equal(nested, [card], "Runtime must allow a selection nested in a cast session"):
		return false
	if not assert_test_false(runtime.interactions.is_busy(), "Parent and nested sessions must both settle"):
		return false
	runtime.shutdown()
	return true

func _runtime_select_in_cast(_session: InteractionCoordinator.Session, runtime: MatchRuntime, request: SelectionRequest) -> Variant:
	return await runtime.select_cards(request)

func test_match_runtime_before_prompt_hook_is_shared_and_one_shot() -> bool:
	for first_prompt: String in ["selection", "choice", "x", "placement"]:
		var port := _XCostPresentation.new()
		var runtime := MatchRuntime.new(port)
		var result: Variant = await runtime.interactions.run(InteractionCoordinator.Kind.CAST,
			_runtime_check_prompt_hook.bind(runtime, port, first_prompt))
		runtime.shutdown()
		if result != true:
			return false
	return true

func _runtime_check_prompt_hook(session: InteractionCoordinator.Session, runtime: MatchRuntime, port: _XCostPresentation, first_prompt: String) -> bool:
	var card := CardData.new()
	session.before_prompt = func() -> bool:
		port.calls.append("before")
		return true
	await runtime.choose_card([], true, card)
	await runtime.choose_card([card], false, card)
	await runtime.select_cards(SelectionRequest.new().with_pool([card]).with_preselected([card]))
	await runtime.select_cards(SelectionRequest.new().optional())
	await runtime.select_cards(SelectionRequest.new().with_pool([card]).with_count(2))
	if not assert_test_true(session.before_prompt.is_valid() and not port.calls.has("before"),
			"Forced, preselected, empty and impossible choices must leave the hook armed"):
		return false
	var request: SelectionRequest = SelectionRequest.new().with_pool([card]).optional()
	await runtime.interactions.run(InteractionCoordinator.Kind.ABILITY,
		_runtime_select_in_cast.bind(runtime, request), card, session)
	if not assert_test_true(session.before_prompt.is_valid() and not port.calls.has("before"),
			"A nested ability's prompt must not consume its enclosing cast's hook"):
		return false
	port.calls.clear()
	match first_prompt:
		"selection":
			await runtime.select_cards(request)
		"choice":
			await runtime.choose_card([card], true, card)
		"x":
			await runtime.choose_x(card, 0)
		"placement":
			await runtime.choose_combat_column(card, GameZone.e.COMBAT_PLAYER_1, [0, 1], true)
	if not assert_test_true(not session.before_prompt.is_valid() and port.calls.count("before") == 1,
			"Each real prompt entry must consume the shared hook: " + first_prompt):
		return false
	if first_prompt != "placement":
		if not assert_test_true(port.calls.find("before") < port.calls.find(first_prompt),
				"The shared hook must finish before the prompt is shown"):
			return false
	await runtime.select_cards(request)
	await runtime.choose_card([card], true, card)
	await runtime.choose_x(card, 0)
	return assert_test_equal(port.calls.count("before"), 1, "Later prompts must not repeat preparation")

func test_match_runtime_shutdown_during_before_prompt_hook() -> bool:
	var port := _RuntimePresentation.new()
	var runtime := MatchRuntime.new(port)
	var results: Array = []
	_runtime_wait_with_prompt_hook(runtime, port, results)
	if not assert_test_true(runtime.interactions.is_busy() and not port.visible,
			"The before-prompt hook must suspend before any UI is shown"):
		runtime.shutdown()
		return false
	runtime.shutdown()
	return assert_test_equal([results, port.calls, runtime.interactions.is_busy()],
		[[null], [], false], "Shutdown during the hook must settle without opening a stale prompt")

func _runtime_wait_with_prompt_hook(runtime: MatchRuntime, port: _RuntimePresentation, results: Array) -> void:
	results.append(await runtime.interactions.run(InteractionCoordinator.Kind.CAST,
		_runtime_prompt_with_waiting_hook.bind(runtime, port)))

func _runtime_prompt_with_waiting_hook(session: InteractionCoordinator.Session, runtime: MatchRuntime, port: _RuntimePresentation) -> Variant:
	session.before_prompt = _runtime_waiting_prompt_hook.bind(session, port)
	return await runtime.choose_card([CardData.new()], true, null)

func _runtime_waiting_prompt_hook(session: InteractionCoordinator.Session, port: _RuntimePresentation) -> bool:
	session.add_cleanup(port.response.emit.bind(-1))
	await port.response
	return true

func test_match_runtime_shutdown_settles_suspended_prompt_without_scene() -> bool:
	var port := _RuntimePresentation.new()
	port.suspended = true
	var runtime := MatchRuntime.new(port)
	var results: Array = []
	_runtime_wait_for_choice(runtime, results)
	if not assert_test_true(port.visible and runtime.interactions.is_busy(), "Scene-free runtime must suspend on an unanswered choice"):
		return false
	var cancellation: InteractionCoordinator.CancellationScope = runtime.interactions.cancellation_scope()
	runtime.shutdown()
	runtime.shutdown()
	if not assert_test_equal(results, [null], "Shutdown must settle the waiter once with cancellation, not a decline response"):
		return false
	if not assert_test_true(cancellation.is_cancelled(), "Outstanding rules contexts must observe runtime shutdown"):
		return false
	if not assert_test_false(port.visible or runtime.interactions.is_busy(), "Shutdown must hide the prompt and release all sessions"):
		return false
	var before: int = port.calls.size()
	if not assert_test_null(await runtime.choose_card([], true, null), "Stopped runtime must reject further choices"):
		return false
	if not assert_test_equal(port.calls.size(), before, "Stopped runtime must not touch the presentation adapter"):
		return false
	var runtime_ref: WeakRef = weakref(runtime)
	runtime = null
	if not assert_test_null(runtime_ref.get_ref(), "Completed asynchronous prompts must not retain the runtime"):
		return false
	var selection_port := _RuntimePresentation.new()
	selection_port.suspended = true
	var selection_runtime := MatchRuntime.new(selection_port)
	var selection_results: Array = []
	var selection_context := ResolutionContext.new()
	selection_context.bind_interaction(selection_runtime.interactions)
	_runtime_wait_for_selection(selection_runtime, selection_results)
	selection_runtime.shutdown()
	if not assert_test_equal(selection_results, [null], "Selection shutdown must preserve the legacy null return without inventing a confirmed selection"):
		return false
	if not assert_test_true(selection_context.is_cancelled(), "Unlike normal decline, selection shutdown must cancel the caller's resolution context"):
		return false
	return assert_test_false(selection_port.visible or selection_runtime.interactions.is_busy(), "Selection shutdown must release presentation before returning")

func _runtime_wait_for_choice(runtime: MatchRuntime, results: Array) -> void:
	results.append(await runtime.choose_card([CardData.new()], true, null))

func _runtime_wait_for_selection(runtime: MatchRuntime, results: Array) -> void:
	results.append(await runtime.select_cards(SelectionRequest.new().optional().with_confirm_text("Confirm")))

func test_match_runtime_scene_rules_use_injected_presentation_port() -> bool:
	var port := _RuntimePresentation.new()
	game.runtime.presentation = port
	var source := CardData.new()
	source.playerOwned = true
	source.playerControlled = true
	var gold: int = game.game_data.player_gold.value
	var result: OperationResult = await EffectFactory.execute_effect(
		EffectType.Type.ADD_GOLD, {"Amount": 2}, source, game)
	if not assert_test_true(result.success, "Existing rule execution must remain successful through the injected presentation boundary"):
		return false
	if not assert_test_equal(game.runtime.data.player_gold.value, gold + 2, "Existing rules must mutate the runtime-owned state"):
		return false
	if not assert_test_true(port.records.any(func(record: Dictionary) -> bool:
			return record.get("event_type") == EffectType.Type.ADD_GOLD and record.get("success", false)),
			"EventResolver must publish actual rule outcomes to the injected port"):
		return false
	if not assert_test_true("flush" in port.calls, "ResolutionCoordinator must flush the injected presentation port"):
		return false
	port.selected_index = 0
	if not assert_test_equal(await game.choose_card([source], true, source), 0, "Legacy Game choice must enter runtime orchestration"):
		return false
	port.selected_cards = [source]
	var request := SelectionRequest.new().with_pool([source])
	if not assert_test_equal(await game.prompts.select_cards(request), [source], "Legacy prompt coordinator must use the runtime's supplied adapter"):
		return false
	return assert_test_false(game.interactions.is_busy(), "Injected presentation must preserve shared interaction cleanup")

func test_combat_controller_preserves_raw_and_completed_resolution_contracts() -> bool:
	var controller: CombatController = game.combat
	var completed: Array[GameZone.e] = []
	game.end_of_combat.connect(func(_card: CardData, zone: GameZone.e) -> void: completed.append(zone))
	var opponent: CardData = _rest_scenario_creature("Combat Owner Opponent", GameZone.e.LOCATION_2_OPPONENT_CAMP, false, 9)
	await controller.start_zone(GameZone.e.COMBAT_OPPONENT_2)
	if not assert_test_equal(opponent.current_zone, GameZone.e.COMBAT_OPPONENT_2, "Controller must deploy the opponent at the requested location"):
		return false
	var location: CombatLocationData = game.game_data.combatLocationDatas[1]
	if not assert_test_true(location.isCombatStarted, "Controller must own the location start flag"):
		return false
	await game.resolveCombatInZone(GameZone.e.COMBAT_PLAYER_2)
	if not assert_test_equal(opponent.current_zone, GameZone.e.LOCATION_2_OPPONENT_CAMP, "Raw facade must run the controller's mechanics and return survivors"):
		return false
	if not assert_test_false(location.isCombatStarted or location.isCombatResolved.value, "Raw resolution must clear started state without marking completion"):
		return false
	if not assert_test_true(completed.is_empty(), "Raw resolution must not emit location completion"):
		return false
	await controller.resolve_zone(GameZone.e.COMBAT_OPPONENT_2)
	await game.resolve_combat_for_zone(GameZone.e.COMBAT_PLAYER_2)
	if not assert_test_equal(completed, [GameZone.e.COMBAT_OPPONENT_2], "Controller and facade must share idempotent completion for both sides"):
		return false
	await controller.resolve_unresolved()
	if not assert_test_equal(completed, [GameZone.e.COMBAT_OPPONENT_2, GameZone.e.COMBAT_PLAYER_1, GameZone.e.COMBAT_PLAYER_3], "Remaining locations must resolve in order without replaying completed ones"):
		return false
	return assert_test_false(game.playerControlLock.isLocked(), "All controller entry points must unwind their combat locks")

func test_raw_combat_does_not_capture_before_completion() -> bool:
	var runtime := MatchRuntime.new(_RuntimePresentation.new())
	var fighter: CardData = _runtime_creature(runtime, "Raw lethal fighter",
		GameZone.e.COMBAT_PLAYER_1, true, 10)
	var drawn: CardData = _runtime_creature(runtime, "Undrawn card", GameZone.e.DECK_PLAYER, true, 1)
	await runtime.combat.resolve_encounter(GameZone.e.COMBAT_PLAYER_1)
	var passed: bool = assert_test_equal([
		runtime.data.get_combat_location(0).opponent_life.value, runtime.data.player_points.value,
		fighter.current_zone, drawn.current_zone],
		[0, 0, GameZone.e.LOCATION_1_PLAYER_CAMP, GameZone.e.DECK_PLAYER],
		"Raw mechanics alone must not capture before combat completion and its draw")
	runtime.shutdown()
	return passed

func test_combat_controller_resolve_all_preserves_raw_batch_contract() -> bool:
	var completed: Array[GameZone.e] = []
	game.end_of_combat.connect(func(_card: CardData, zone: GameZone.e) -> void: completed.append(zone))
	var fighters: Array[CardData] = []
	for index: int in range(3):
		fighters.append(_rest_scenario_creature("Batch Fighter " + str(index), GameZone.combat_zone_for(index, true), true, 9))
	await game.resolveCombats()
	for index: int in range(3):
		if not assert_test_equal(fighters[index].current_zone, GameZone.camp_zone_for(index, true), "Raw batch must resolve mechanics in every location"):
			return false
		if not assert_test_false(game.game_data.combatLocationDatas[index].isCombatResolved.value, "Legacy raw batch must not mark locations complete"):
			return false
	if not assert_test_true(completed.is_empty(), "Legacy raw batch must not introduce completion events"):
		return false
	return assert_test_false(game.playerControlLock.isLocked(), "Batch and encounter locks must both release")

func test_orphaned_registry_one_shot_disconnects_before_queued_resolution() -> bool:
	var source := CardData.new()
	source.cardName = "Delayed Gold Source"
	source.playerOwned = true
	source.playerControlled = true
	var ability := TriggeredAbility.new(source, TriggeredAbility.GameEventType.END_OF_TURN, EffectType.Type.ADD_GOLD)
	ability.one_shot = true
	ability.effect_parameters = {"Amount": 2}
	game.register_orphaned_ability(ability)
	if not assert_test_equal(game.orphaned_abilities, game.orphaned_registry.abilities, "Game must expose the registry's abilities"):
		return false
	var gold: int = game.game_data.player_gold.value
	game._dispatch_game_event(TriggeredAbility.GameEventType.END_OF_TURN, null)
	if not assert_test_true(game.orphaned_abilities.is_empty(), "One-shot must unregister when queued, not wait for resolution"):
		return false
	if not assert_test_false(game.end_of_turn.is_connected(ability._on_game_event), "Unregistration must disconnect the event signal"):
		return false
	if not assert_test_false(game.between_turns.is_connected(ability._on_refresh_signal), "Unregistration must also disconnect refresh"):
		return false
	game._dispatch_game_event(TriggeredAbility.GameEventType.END_OF_TURN, null)
	if not assert_test_equal(game.trigger_queue.size(), 1, "Repeated events must not enqueue the removed one-shot again"):
		return false
	if not assert_test_equal(game.game_data.player_gold.value, gold, "Registration and dispatch must not execute the effect directly"):
		return false
	await game.resolve_queue()
	if not assert_test_equal(game.game_data.player_gold.value, gold + 2, "Unregistered ability must still resolve from the trigger stack"):
		return false
	game.unregister_orphaned_ability(ability)
	return assert_test_true(game.trigger_queue.queue.is_empty(), "Unregistering an already removed ability must not add work")

func test_orphaned_registry_cleanup_preserves_signal_order_and_persistent_abilities() -> bool:
	var source := CardData.new()
	source.cardName = "Cleanup Gold Source"
	source.playerOwned = true
	source.playerControlled = true
	var expiring := TriggeredAbility.new(source, TriggeredAbility.GameEventType.END_OF_TURN_CLEANUP, EffectType.Type.ADD_GOLD)
	expiring.cleanup_at_end_of_turn = true
	var untriggered := TriggeredAbility.new(source, TriggeredAbility.GameEventType.BEGINNING_OF_TURN, EffectType.Type.ADD_GOLD)
	untriggered.cleanup_at_end_of_turn = true
	var persistent := TriggeredAbility.new(source, TriggeredAbility.GameEventType.END_OF_TURN_CLEANUP, EffectType.Type.ADD_GOLD)
	game.register_orphaned_ability(expiring)
	game.register_orphaned_ability(untriggered)
	game.register_orphaned_ability(persistent)
	var gold: int = game.game_data.player_gold.value
	game._dispatch_game_event(TriggeredAbility.GameEventType.END_OF_TURN_CLEANUP, null)
	if not assert_test_equal(game.trigger_queue.size(), 2, "Cleanup signal must queue abilities before expiry disconnects them"):
		return false
	if not assert_test_equal(game.orphaned_abilities, [persistent], "Cleanup must remove all expiring entries, even those that never triggered"):
		return false
	if not assert_test_false(game.beginning_of_turn.is_connected(untriggered._on_game_event), "Expired untriggered ability must disconnect"):
		return false
	if not assert_test_false(game.end_of_turn_cleanup.is_connected(expiring._on_game_event), "Expired triggered ability must disconnect"):
		return false
	if not assert_test_true(game.between_turns.is_connected(persistent._on_refresh_signal), "Permanent abilities must retain refresh subscriptions"):
		return false
	await game.resolve_queue()
	if not assert_test_equal(game.game_data.player_gold.value, gold + 2, "Expiry must not discard already queued effects"):
		return false
	game.between_turns.emit()
	await game.emit_game_event(TriggeredAbility.GameEventType.END_OF_TURN_CLEANUP, null)
	if not assert_test_equal(game.game_data.player_gold.value, gold + 3, "Persistent ability must refresh and fire on later turns"):
		return false
	game.unregister_orphaned_ability(persistent)
	return assert_test_false(game.between_turns.is_connected(persistent._on_refresh_signal), "Explicit removal must disconnect persistent refresh")

func test_card_filter_explicit_pool_preserves_dialect_and_order() -> bool:
	var creature := CardData.new()
	creature.playerControlled = true
	creature.addType(CardData.CardType.CREATURE)
	creature.addSubtype("Goblin")
	creature.addSubtype("Grown-up")
	creature.goldCost = 2
	creature._power = 4
	creature._toughness = 4
	creature.additionalCosts.append({"cost_type": "Replace"})
	var token := CardData.new()
	token.addType(CardData.CardType.CREATURE)
	token.addSubtype("Goblin")
	token.isToken = true
	token.playerControlled = false
	token._power = 2
	token._toughness = 2
	var spell := CardData.new()
	spell.addType(CardData.CardType.SPELL)
	var pool: Array[CardData] = [creature, token, spell]
	var cases: Array[Dictionary] = [
		{"filter": "Creature+NonToken", "expected": [creature]},
		{"filter": "Creature.Goblin.Grown-up", "expected": [creature]},
		{"filter": "Card.Other+Creature", "expected": [token]},
		{"filter": "Creature+OppCtrl+Token", "expected": [token]},
		{"filter": "Creature+You Control+Cost.2+Power>3+HasReplace", "expected": [creature]},
		{"filter": "Creature+Opponent Control", "expected": [token]},
		{"filter": "Instant/Sorcery/Spell", "expected": [spell]},
		{"filter": "Spell/Creature.Goblin/Spell", "expected": [spell, creature, token]},
		{"filter": "Creature+Power>4", "expected": []},
		{"filter": "Creature+Power>invalid", "expected": []},
		{"filter": "Cost", "expected": []},
		{"filter": "MissingSubtype", "expected": []},
		{"filter": "", "expected": pool}
	]
	for scenario: Dictionary in cases:
		if not assert_test_equal(CardFilter.select(scenario.filter, pool, creature), scenario.expected,
				"Extracted matcher must preserve filter behavior: " + scenario.filter):
			return false
	if not assert_test_equal(pool, [creature, token, spell], "Filtering must not reorder or modify the input pool"):
		return false
	return assert_test_true(CardFilter.select("Card", []).is_empty(), "Stateless matcher must honor an explicitly empty pool without querying Game")

func test_card_filter_game_facade_preserves_default_and_explicit_pools() -> bool:
	var in_play: CardData = _rest_scenario_creature("Filter In Play", GameZone.e.LOCATION_1_PLAYER_CAMP, true)
	var grave: CardData = _rest_scenario_creature("Filter Grave", GameZone.e.GRAVEYARD_PLAYER, true)
	if not assert_test_equal(game._matches_card_filter("Creature"), [in_play], "Omitted pool must still use cards in play"):
		return false
	if not assert_test_equal(game._matches_card_filter("Creature", []), [in_play], "Legacy explicit empty pool must retain its default-in-play behavior"):
		return false
	if not assert_test_equal(game._matches_card_filter("Creature", [grave]), [grave], "Explicit pool must not expand to the battlefield"):
		return false
	return assert_test_true(game._matches_card_filter("Card.Other", [in_play], in_play).is_empty(), "Facade must forward source identity for Other")

func test_danger_increases_only_on_player_conquest() -> bool:
	var data: GameData = game.game_data
	var first: CombatLocationData = data.get_combat_location(0)
	first.base_danger.value = 2
	data.channeling_remaining.value = 0
	var turn: int = data.current_turn.value
	data.start_new_turn()
	if not assert_test_equal([data.current_turn.value, data.channeling_remaining.value, first.base_danger.value], [turn + 1, 3, 2], "Starting a turn must reset uses without increasing base danger"):
		return false
	game.runtime.outcomes.apply_location_damage(0, first.opponent_life.value - 1, true)
	await game.runtime.outcomes.check_captures()
	if not assert_test_equal(first.base_danger.value, 2, "Partial capture progress must not raise base danger"):
		return false
	game.runtime.outcomes.apply_location_damage(0, 1, true)
	await game.runtime.outcomes.check_captures()
	if not assert_test_equal(first.base_danger.value, 3, "Player conquest must raise base danger exactly once"):
		return false
	await game.runtime.outcomes.check_captures()
	if not assert_test_equal(first.base_danger.value, 3, "Rechecking a captured location must not duplicate base danger"):
		return false
	var second: CombatLocationData = data.get_combat_location(1)
	second.base_danger.value = 2
	game.runtime.outcomes.apply_location_damage(1, second.player_life.value, false)
	await game.runtime.outcomes.check_captures()
	if not assert_test_equal([first.base_danger.value, second.base_danger.value], [3, 1], "Opponent conquest must reduce only its own base danger"):
		return false
	game.runtime.outcomes.apply_location_damage(1, second.player_life.value, false)
	await game.runtime.outcomes.check_captures()
	game.runtime.outcomes.apply_location_damage(1, second.player_life.value, false)
	await game.runtime.outcomes.check_captures()
	if not assert_test_equal([first.base_danger.value, second.base_danger.value], [3, 0], "Repeated opponent conquest must not reduce danger below zero"):
		return false
	game.runtime.outcomes.apply_location_damage(0, first.opponent_life.value, true)
	await game.runtime.outcomes.check_captures()
	return assert_test_equal(first.base_danger.value, 4, "A later player reconquest must award one more base danger")

func test_battle_outcome_capture_threshold_priority_and_reset() -> bool:
	var location: CombatLocationData = game.game_data.combatLocationDatas[1]
	var lieutenant: LieutenantData = game.game_data.get_lieutenant_data_by_role("control")
	lieutenant.record_refill()
	var gold: int = game.game_data.player_gold.value
	var shield: int = game.game_data.player_shield.value
	location.player_life.value = 1
	location.opponent_life.value = 1
	await game.outcomes.check_captures()
	if not assert_test_equal(game.game_data.player_points.value, 0, "Below-threshold capture must not award points"):
		return false
	if not assert_test_equal(lieutenant.lieutenant_wins, 0, "Below-threshold opponent capture must not count a win"):
		return false
	location.player_life.value = 0
	location.opponent_life.value = 0
	await game.outcomes.check_captures()
	if not assert_test_equal(lieutenant.lieutenant_wins, 1, "Tie must count an opponent win"):
		return false
	if not assert_test_equal(game.game_data.player_points.value, 1, "A tied capture must also award a player conquest"):
		return false
	if not assert_test_equal(game.game_data.player_shield.value, shield - 1, "Opponent capture damage must use shield-first player damage"):
		return false
	if not assert_test_equal(game.game_data.player_gold.value, gold + 1, "Opponent capture must award one gold"):
		return false
	if not assert_test_equal(lieutenant.refills_since_reset, 0, "A tied player conquest resets the refill counter"):
		return false
	if not assert_test_equal([location.player_life.value, location.opponent_life.value], [10, 10], "Capture must reset life for both sides"):
		return false
	location.opponent_life.value = 0
	await game.outcomes.check_captures()
	await game.outcomes.check_captures()
	if not assert_test_equal(game.game_data.player_points.value, 2, "Player capture must award exactly one point and not repeat after reset"):
		return false
	if not assert_test_equal(lieutenant.player_wins, 2, "Player conquest must update the matching Lieutenant"):
		return false
	if not assert_test_equal(lieutenant.refills_since_reset, 0, "Player conquest must reset the matching refill counter"):
		return false
	if not assert_test_equal(game.game_data.get_lieutenant_data_by_role("aggro").player_wins, 0, "Other Lieutenant counters must remain unchanged"):
		return false
	if not assert_test_false(game.outcomes.check_battle_end(), "Nonterminal state must not finish battle"):
		return false
	return assert_test_false(game.combat_finished, "Game must expose the coordinator's unfinished state")

func test_deck_coordinator_preserves_population_refill_thresholds_and_ownership() -> bool:
	var regular: CardData = CardData.new()
	regular.cardName = "Deck Regular"
	regular.addType(CardData.CardType.CREATURE)
	var consumable: CardData = CardData.new()
	consumable.cardName = "Deck Consumable"
	consumable.addType(CardData.CardType.SPELL)
	var extra: CardData = CardData.new()
	extra.cardName = "Deck Extra"
	var data: GameData = game.game_data
	data.encounter_deck_list.general_deck = DeckList.new()
	var lists: Array[DeckList] = [data.playerDeckList, data.opponentDeckList,
		data.encounter_deck_list.aggro_deck, data.encounter_deck_list.control_deck,
		data.encounter_deck_list.combo_deck, data.encounter_deck_list.general_deck]
	for deck: DeckList in lists:
		deck.deck_cards = [regular]
		deck.consumable_cards = [consumable]
	data.playerDeckList.extra_deck_cards = [extra]
	var original: Array[CardData] = data.playerDeckList.deck_cards.duplicate()
	game.populate_decks()
	if not assert_test_equal(data.get_cards_in_zone(GameZone.e.DECK_PLAYER).size(), 3, "Player population must include two regular copies and one consumable"):
		return false
	for zone: GameZone.e in [GameZone.e.DECK_OPPONENT, GameZone.e.DECK_AGGRO, GameZone.e.DECK_CONTROL, GameZone.e.DECK_COMBO]:
		var cards: Array[CardData] = data.get_cards_in_zone(zone)
		if not assert_test_equal(cards.size(), 2, "Each opponent deck must include one regular copy and one consumable"):
			return false
		for card: CardData in cards:
			if not assert_test_false(card.playerOwned or card.playerControlled, "Opponent deck copies must retain opponent ownership and control"):
				return false
			if not assert_test_true(card != regular and card != consumable, "Population must create instances rather than register templates"):
				return false
	if not assert_test_equal(data.get_cards_in_zone(GameZone.e.EXTRA_DECK_PLAYER).size(), 1, "Extra deck population must use its own templates"):
		return false
	if not assert_test_true(data.get_cards_in_zone(GameZone.e.DECK_COMMANDER).is_empty(), "Population must preserve the existing omission of the Commander deck"):
		return false
	game.replenish_deck_zone(GameZone.e.DECK_COMMANDER)
	game.add_consumables_to_deck_zone(GameZone.e.DECK_COMMANDER)
	if not assert_test_equal(data.get_cards_in_zone(GameZone.e.DECK_COMMANDER).size(), 2, "Explicit Commander deck helpers must still support regular and consumable cards"):
		return false
	var location: CombatLocationData = data.get_combat_location(0)
	var danger: int = location.get_total_danger()
	game._refill_decks_at_end_of_turn()
	if not assert_test_equal(location.get_total_danger(), danger, "Above-threshold player deck must not raise danger"):
		return false
	for lieutenant: LieutenantData in data.lieutenant_datas:
		if not assert_test_equal(lieutenant.total_refills, 0, "Above-threshold Lieutenant decks must not count refills"):
			return false
	var player_cards: Array[CardData] = data.get_cards_in_zone(GameZone.e.DECK_PLAYER).duplicate()
	for card: CardData in player_cards:
		if card.cardName == consumable.cardName:
			await game.execute_move_card(card, GameZone.e.GRAVEYARD_PLAYER)
			break
	var control: CardData = data.get_cards_in_zone(GameZone.e.DECK_CONTROL)[0]
	await game.execute_move_card(control, GameZone.e.GRAVEYARD_OPPONENT)
	# Player has two regular cards, still above its one-card template threshold.
	game._refill_decks_at_end_of_turn()
	if not assert_test_equal(location.get_total_danger(), danger, "A Lieutenant-only refill must not raise danger"):
		return false
	if not assert_test_equal(data.lieutenant_datas[1].total_refills, 1, "Exact-threshold refill must update the matching Lieutenant"):
		return false
	if not assert_test_equal(data.lieutenant_datas[1].refills_since_reset, 1, "Refill must also update the conquest-reset counter"):
		return false
	await game.execute_move_card(data.get_cards_in_zone(GameZone.e.DECK_PLAYER)[0], GameZone.e.GRAVEYARD_PLAYER)
	game._refill_decks_at_end_of_turn()
	if not assert_test_equal(location.get_total_danger(), danger, "Player deck refill must not raise danger"):
		return false
	if not assert_test_equal(data.get_cards_in_zone(GameZone.e.DECK_PLAYER).size(), 2, "Refill must append one regular copy"):
		return false
	if not assert_test_equal(_count_cards_by_name(data.get_cards_in_zone(GameZone.e.DECK_PLAYER), consumable.cardName), 0, "Refill must never recreate consumed consumables"):
		return false
	return assert_test_equal(data.playerDeckList.deck_cards, original, "Population and shuffling must not mutate the template list")

func test_movement_coordinator_preserves_entry_retreat_and_self_death() -> bool:
	var card: CardData = _rest_scenario_creature("Movement Lifecycle", GameZone.e.HAND_PLAYER, true)
	var transitions: Array = []
	card.zone_changed.connect(func(from_zone: GameZone.e, to_zone: GameZone.e) -> void:
		transitions.append(["model", from_zone, to_zone]))
	var zone_observer: Callable = func(moved_card: CardData, from_zone: GameZone.e, to_zone: GameZone.e) -> void:
		if moved_card == card:
			transitions.append(["gameplay", from_zone, to_zone])
	game.card_changed_zones.connect(zone_observer)
	var death := TriggeredAbility.new(card, TriggeredAbility.GameEventType.CARD_DIED, EffectType.Type.ADD_GOLD)
	death.trigger_conditions[TriggeredAbility.TriggerCondition.VALID_CARD] = "Card.Self"
	death.effect_parameters = {"Amount": 2}
	card.triggered_abilities.append(death)
	death.register_to_game(game)
	var entries: Array = []
	var observer: Callable = func(entered: CardData) -> void:
		entries.append([entered, entered.current_zone])
	game.card_entered_play.connect(observer)
	var moved: bool = await game.execute_move_card(card, GameZone.e.LOCATION_2_PLAYER_CAMP)
	if not assert_test_true(moved, "Movement facade must report successful camp entry"):
		return false
	if not assert_test_equal(entries, [[card, GameZone.e.LOCATION_2_PLAYER_CAMP]], "Entry notification must observe the updated model"):
		return false
	await game.execute_move_card(card, GameZone.e.COMBAT_PLAYER_2)
	await game.execute_move_card(card, GameZone.e.LOCATION_2_PLAYER_CAMP)
	game.card_changed_zones.disconnect(zone_observer)
	if not assert_test_equal(transitions, [
		["model", GameZone.e.HAND_PLAYER, GameZone.e.LOCATION_2_PLAYER_CAMP],
		["gameplay", GameZone.e.HAND_PLAYER, GameZone.e.LOCATION_2_PLAYER_CAMP],
		["model", GameZone.e.LOCATION_2_PLAYER_CAMP, GameZone.e.COMBAT_PLAYER_2],
		["gameplay", GameZone.e.LOCATION_2_PLAYER_CAMP, GameZone.e.COMBAT_PLAYER_2],
		["model", GameZone.e.COMBAT_PLAYER_2, GameZone.e.LOCATION_2_PLAYER_CAMP]
	], "Entry and deployment publish after model updates; same-location retreat only updates the model"):
		return false
	if not assert_test_equal(entries.size(), 1, "Advance and retreat must not emit another enter-play event"):
		return false
	var opponent: CardData = _rest_scenario_creature("Direct Combat Entry", GameZone.e.HAND_COMMANDER, false)
	await game.execute_move_card(opponent, GameZone.e.COMBAT_OPPONENT_3)
	game.card_entered_play.disconnect(observer)
	if not assert_test_equal(entries.size(), 2, "Entering combat from hand must emit enter-play once"):
		return false
	if not assert_test_equal(entries[1], [opponent, GameZone.e.COMBAT_OPPONENT_3], "Direct combat entry must publish the updated zone"):
		return false
	setPlayerGold(0)
	await game.execute_move_card(card, GameZone.e.GRAVEYARD_PLAYER, GameZone.e.UNKNOWN, -1, "Death")
	if not assert_test_equal(game.game_data.player_gold.getValue(), 2.0, "A self-death trigger must queue before its card is unregistered"):
		return false
	if not assert_test_equal(card.current_zone, GameZone.e.GRAVEYARD_PLAYER, "Death movement must reach the owner's graveyard"):
		return false
	await game.emit_game_event(TriggeredAbility.GameEventType.CARD_DIED, card)
	return assert_test_equal(game.game_data.player_gold.getValue(), 2.0, "The departed card's death ability must no longer receive signals")

func test_movement_stale_origins_reject_before_replacements() -> bool:
	var runtime := MatchRuntime.new(_RuntimePresentation.new())
	var passed: bool = await _check_movement_stale_origins(runtime)
	runtime.shutdown()
	return passed

func _check_movement_stale_origins(runtime: MatchRuntime) -> bool:
	var source: CardData = runtime.createCardData(_graveyard_template(), GameZone.e.LOCATION_1_PLAYER_CAMP, true)
	var card: CardData = _runtime_creature(runtime, "Stale tracked origin", GameZone.e.LOCATION_1_OPPONENT_CAMP, false)
	if not assert_test_true(await runtime.execute_move_card(card, GameZone.e.GRAVEYARD_PLAYER),
			"Fixture must enter controller discard and resolve the Graveyard trigger"):
		return false
	if not assert_test_equal([card.current_zone, _tracked_exile_count(runtime, source)],
			[GameZone.e.EXILE_PLAYER, 1],
			"The fixture must use physical exile as its current movement origin"):
		return false
	var counter := _CountingReplacementEffect.new(source, {"EventType": EffectType.Type.MOVE_CARD}, {})
	runtime.replacements.register_replacement_effect(counter)
	var changes: Array = []
	card.zone_changed.connect(func(from_zone: GameZone.e, to_zone: GameZone.e) -> void: changes.append([from_zone, to_zone]))
	var script = preload("res://Shared/scripts/Abilities/Events/GameEvent.gd")
	for origin: GameZone.e in [GameZone.e.GRAVEYARD_PLAYER, GameZone.e.HAND_PLAYER]:
		var event = script.new(EffectType.Type.MOVE_CARD, {"Targets": [card],
			"OriginZone": origin,
			"DestinationZone": GameZone.e.HAND_PLAYER}, source)
		await runtime.event_resolver.resolve(event, runtime)
		if not assert_test_false(event.result.success,
				"A stale discard or hand event origin must fail"):
			return false
	if not assert_test_false(await runtime.execute_move_card(card, GameZone.e.HAND_PLAYER,
			GameZone.e.GRAVEYARD_PLAYER),
			"A stale explicit facade origin must fail"):
		return false
	if not assert_test_equal([card.current_zone, runtime.data.get_card_zone(card),
			_tracked_exile_count(runtime, source), counter.fire_count, changes],
			[GameZone.e.EXILE_PLAYER, GameZone.e.EXILE_PLAYER, 1, 0, []],
			"Rejected stale discard/hand moves must preserve physical exile and tracking without replacements or notifications"):
		return false
	var moved: bool = await runtime.execute_move_card(card, GameZone.e.HAND_COMMANDER, GameZone.e.EXILE_PLAYER)
	return assert_test_true(moved and counter.fire_count == 1 and card.current_zone == GameZone.e.HAND_COMMANDER
		and _tracked_exile_count(runtime, source) == 0
		and changes == [[GameZone.e.EXILE_PLAYER, GameZone.e.HAND_COMMANDER]],
		"EXILE_PLAYER is the valid physical origin and must resolve through replacements")

class _SuspendedPlacementPresentation extends _RuntimePresentation:
	signal placement_response(column: int)
	var placement_waiting: bool = false

	func choose_combat_column(session: InteractionCoordinator.Session, _card: CardData,
			_zone: GameZone.e, _columns: Array[int]) -> int:
		placement_waiting = true
		session.add_cleanup(func() -> void: placement_waiting = false)
		return await placement_response

func _capture_runtime_move(runtime: MatchRuntime, card: CardData, results: Array) -> void:
	results.append(await runtime.execute_move_card(card, GameZone.e.COMBAT_PLAYER_1))

func test_combat_units_only_model_destinations() -> bool:
	var runtime := MatchRuntime.new(_RuntimePresentation.new())
	var passed: bool = _check_combat_units_only_model_destinations(runtime)
	runtime.shutdown()
	return passed

func _check_combat_units_only_model_destinations(runtime: MatchRuntime) -> bool:
	var relic := CardData.new()
	relic.cardName = "Model relic"
	relic.addType(CardData.CardType.RELIC)
	var unplaced := CardData.new()
	unplaced.cardName = "Unplaced spell"
	unplaced.addType(CardData.CardType.SPELL)
	var origin: GameZone.e = GameZone.e.LOCATION_1_PLAYER_CAMP
	runtime.data.add_card_to_zone(relic, origin)
	var revision: int = relic.zone_revision
	var changes: Array = []
	runtime.data.zone_card_changed.connect(func(zone: GameZone.e, card: CardData, added: bool, _deferred: bool) -> void:
		changes.append([zone, card.get_instance_id(), added]))
	relic.zone_changed.connect(func(from_zone: GameZone.e, to_zone: GameZone.e) -> void:
		changes.append([from_zone, to_zone]))
	for index: int in range(3):
		for side: bool in [true, false]:
			var destination: GameZone.e = GameZone.combat_zone_for(index, side)
			if not assert_test_equal(runtime.data.add_card_to_zone(unplaced, destination), -1, "Direct add must reject a spell in every combat zone"):
				return false
			if not assert_test_equal(runtime.data.add_card_to_zone(relic, destination), -1, "Direct add must not detach an existing relic"):
				return false
			if not assert_test_equal(runtime.data.move_card(relic, destination), -1, "Direct move must reject a relic in every combat zone"):
				return false
			if not assert_test_true(runtime.data.get_cards_in_zone(destination).is_empty(), "Rejected combat destination must remain empty"):
				return false
	if not assert_test_equal([relic.current_zone, runtime.data.get_cards_in_zone(origin), relic.zone_revision,
			unplaced.current_zone, unplaced.zone_revision, changes],
			[origin, [relic], revision, GameZone.e.UNKNOWN, 0, []],
			"Rejected model operations must preserve membership, revisions and notifications"):
		return false
	var creature := CardData.new()
	creature.addType(CardData.CardType.CREATURE)
	var hybrid := CardData.new()
	hybrid.addType(CardData.CardType.CREATURE)
	hybrid.addType(CardData.CardType.RELIC)
	if not assert_test_true(runtime.data.add_card_to_zone(creature, GameZone.e.COMBAT_PLAYER_1) >= 0
			and runtime.data.add_card_to_zone(hybrid, GameZone.e.COMBAT_OPPONENT_1) >= 0,
			"Creatures and creature-relics must remain legal combat additions"):
		return false
	var moved: bool = runtime.data.move_card(relic, GameZone.e.HAND_PLAYER) >= 0
	var passed: bool = assert_test_true(moved and relic.current_zone == GameZone.e.HAND_PLAYER,
		"Non-combat relic movement must remain legal")
	changes.clear()
	return passed

func test_combat_units_only_runtime_destinations() -> bool:
	var port := _SuspendedPlacementPresentation.new()
	var runtime := MatchRuntime.new(port)
	var passed: bool = await _check_combat_units_only_runtime_destinations(runtime, port)
	runtime.shutdown()
	return passed

func _check_combat_units_only_runtime_destinations(runtime: MatchRuntime, port: _SuspendedPlacementPresentation) -> bool:
	var relic: CardData = runtime.createCardData(_graveyard_template(), GameZone.e.LOCATION_1_OPPONENT_CAMP, false)
	var origin: GameZone.e = relic.current_zone
	var revision: int = relic.zone_revision
	var counter := _CountingReplacementEffect.new(relic, {"EventType": EffectType.Type.MOVE_CARD}, {})
	runtime.replacements.register_replacement_effect(counter)
	var changes: Array = []
	runtime.data.zone_card_changed.connect(func(zone: GameZone.e, card: CardData, added: bool, _deferred: bool) -> void:
		changes.append([zone, card.get_instance_id(), added]))
	runtime.card_changed_zones.connect(func(card: CardData, from_zone: GameZone.e, to_zone: GameZone.e) -> void:
		changes.append([card.get_instance_id(), from_zone, to_zone]))
	runtime.data.lock_combat_positions(0)
	var event_script = preload("res://Shared/scripts/Abilities/Events/GameEvent.gd")
	for index: int in range(3):
		for side: bool in [true, false]:
			var destination: GameZone.e = GameZone.combat_zone_for(index, side)
			var event = event_script.new(EffectType.Type.MOVE_CARD, {"Targets": [relic],
				"OriginZone": origin, "DestinationZone": destination}, relic)
			await runtime.event_resolver.resolve(event, runtime)
			if not assert_test_false(event.result.success, "A non-creature event must fail before replacements"):
				return false
			if not assert_test_false(await runtime.execute_move_card(relic, destination), "Runtime facade must reject non-creatures"):
				return false
			if not assert_test_false(await runtime.apply_card_movement(relic, destination, origin),
					"Direct runtime placement must reject before any prompt"):
				return false
			if not assert_test_true(runtime.data.get_cards_in_zone(destination).is_empty(), "No rejected move may enter combat"):
				return false
	if not assert_test_equal([relic.current_zone, relic.zone_revision, counter.fire_count, changes, port.records, port.placement_waiting],
			[origin, revision, 0, [], [], false], "Rejection must not mutate, notify, prompt or run replacements"):
		return false
	var moved: bool = await runtime.execute_move_card(relic, GameZone.e.HAND_COMMANDER)
	var passed: bool = assert_test_true(moved and relic.current_zone == GameZone.e.HAND_COMMANDER and counter.fire_count == 1,
		"Non-combat runtime moves must still pass through replacements")
	runtime.replacements.unregister_replacement_effect(counter)
	return passed

func test_combat_units_only_runtime_creatures() -> bool:
	var runtime := MatchRuntime.new(_RuntimePresentation.new())
	var passed: bool = await _check_combat_units_only_runtime_creatures(runtime)
	runtime.shutdown()
	return passed

func _check_combat_units_only_runtime_creatures(runtime: MatchRuntime) -> bool:
	for side: bool in [true, false]:
		var origin: GameZone.e = GameZone.camp_zone_for(0, side)
		var destination: GameZone.e = GameZone.combat_zone_for(0, side)
		var creature: CardData = _runtime_creature(runtime, "Runtime creature", origin, side)
		var hybrid: CardData = _runtime_creature(runtime, "Runtime creature relic", origin, side)
		hybrid.addType(CardData.CardType.RELIC)
		if not assert_test_true(await runtime.execute_move_card(creature, destination),
				"Runtime movement must permit creatures on either side"):
			return false
		if not assert_test_true(await runtime.execute_move_card(hybrid, destination),
				"Runtime movement must permit creature-relics on either side"):
			return false
		if not assert_test_equal(runtime.data.get_cards_in_zone(destination), [creature, hybrid],
				"Both creature types must actually enter the intended row"):
			return false
	return true

class _CombatCreatePresentation extends _RuntimePresentation:
	var created: Array[CardData] = []

	func create_card(card: CardData, _zone: GameZone.e) -> void:
		created.append(card)

func test_combat_units_only_creation() -> bool:
	var port := _CombatCreatePresentation.new()
	var runtime := MatchRuntime.new(port)
	var passed: bool = _check_combat_units_only_creation(runtime, port)
	runtime.shutdown()
	return passed

func _check_combat_units_only_creation(runtime: MatchRuntime, port: _CombatCreatePresentation) -> bool:
	var relic: CardData = _graveyard_template()
	var changes: Array = []
	runtime.data.zone_card_changed.connect(func(zone: GameZone.e, _card: CardData, added: bool, _deferred: bool) -> void:
		changes.append([zone, added]))
	for index: int in range(3):
		for side: bool in [true, false]:
			var destination: GameZone.e = GameZone.combat_zone_for(index, side)
			if not assert_test_null(runtime.createCardData(relic, destination, side),
					"Actual creation must reject a non-creature in every combat row"):
				return false
			if not assert_test_true(runtime.data.get_cards_in_zone(destination).is_empty(),
					"Rejected creation must not register the card"):
				return false
	if not assert_test_equal([changes, port.created, runtime.replacements.get_effect_count()],
			[[], [], 0], "Rejected creation must not notify, create a view, or register replacements"):
		return false
	var hybrid := CardData.new()
	hybrid.cardName = "Created creature relic"
	hybrid.addType(CardData.CardType.CREATURE)
	hybrid.addType(CardData.CardType.RELIC)
	var first: CardData = runtime.createCardData(hybrid, GameZone.e.COMBAT_PLAYER_1, true)
	var second: CardData = runtime.createCardData(hybrid, GameZone.e.COMBAT_OPPONENT_1, false)
	var camp_relic: CardData = runtime.createCardData(relic, GameZone.e.LOCATION_1_OPPONENT_CAMP, false)
	return assert_test_true(first != null and second != null and camp_relic != null
			and first.hasType(CardData.CardType.CREATURE) and first.hasType(CardData.CardType.RELIC)
			and second.current_zone == GameZone.e.COMBAT_OPPONENT_1
			and camp_relic.current_zone == GameZone.e.LOCATION_1_OPPONENT_CAMP
			and port.created.size() == 3,
			"Creature-relic creation on both sides and non-combat relic creation must remain legal")

func test_combat_units_only_revalidate_placement_type() -> bool:
	var port := _SuspendedPlacementPresentation.new()
	var runtime := MatchRuntime.new(port)
	var card: CardData = _runtime_creature(runtime, "Type-changing placement", GameZone.e.LOCATION_1_PLAYER_CAMP, true)
	runtime.data.lock_combat_positions(0)
	var revision: int = card.zone_revision
	var changes: Array = []
	runtime.data.zone_card_changed.connect(func(zone: GameZone.e, moved: CardData, added: bool, _deferred: bool) -> void:
		changes.append([zone, moved.get_instance_id(), added]))
	runtime.card_changed_zones.connect(func(moved: CardData, from_zone: GameZone.e, to_zone: GameZone.e) -> void:
		changes.append([moved.get_instance_id(), from_zone, to_zone]))
	var results: Array = []
	_capture_runtime_move(runtime, card, results)
	if not assert_test_true(port.placement_waiting and results.is_empty(), "The fixture must suspend at combat placement"):
		runtime.shutdown()
		return false
	card.removeType(CardData.CardType.CREATURE)
	card.addType(CardData.CardType.RELIC)
	port.placement_response.emit(0)
	var passed: bool = assert_test_equal([results, card.current_zone, card.zone_revision,
			runtime.data.get_combat_column(card), changes],
		[[false], GameZone.e.LOCATION_1_PLAYER_CAMP, revision, -1, []],
		"A card losing creature type during placement must not commit or notify")
	runtime.shutdown()
	return passed

class _CombatRedirectReplacement extends ReplacementEffect:
	var fire_count: int = 0

	func apply_modification(context: Dictionary, _runtime: MatchRuntime) -> Dictionary:
		fire_count += 1
		context["DestinationZone"] = GameZone.e.COMBAT_OPPONENT_1
		return context

func test_combat_units_only_replacement_redirect() -> bool:
	var port := _SuspendedPlacementPresentation.new()
	var runtime := MatchRuntime.new(port)
	var relic: CardData = runtime.createCardData(_graveyard_template(), GameZone.e.LOCATION_1_OPPONENT_CAMP, false)
	var origin: GameZone.e = relic.current_zone
	var revision: int = relic.zone_revision
	runtime.data.lock_combat_positions(0)
	var redirect := _CombatRedirectReplacement.new(relic, {"EventType": EffectType.Type.MOVE_CARD}, {})
	runtime.replacements.register_replacement_effect(redirect)
	var changes: Array = []
	var model_observer: Callable = func(zone: GameZone.e, card: CardData, added: bool, _deferred: bool) -> void:
		changes.append([zone, card.get_instance_id(), added])
	var gameplay_observer: Callable = func(card: CardData, from_zone: GameZone.e, to_zone: GameZone.e) -> void:
		changes.append([card.get_instance_id(), from_zone, to_zone])
	runtime.data.zone_card_changed.connect(model_observer)
	runtime.card_changed_zones.connect(gameplay_observer)
	var moved: bool = await runtime.execute_move_card(relic, GameZone.e.HAND_COMMANDER)
	var passed: bool = assert_test_equal([moved, redirect.fire_count, relic.current_zone, relic.zone_revision,
			runtime.data.get_cards_in_zone(GameZone.e.COMBAT_OPPONENT_1), changes, port.placement_waiting],
		[false, 1, origin, revision, [], [], false],
		"A legal initial move redirected to combat must reject the relic without placement or zone notifications")
	runtime.data.zone_card_changed.disconnect(model_observer)
	runtime.card_changed_zones.disconnect(gameplay_observer)
	runtime.replacements.unregister_replacement_effect(redirect)
	var unregistered: bool = assert_test_equal(runtime.replacements.get_effect_count(), 0,
		"The fixture replacement must be unregistered")
	redirect = null
	runtime.shutdown()
	return passed and unregistered

func test_combat_units_only_real_graveyard() -> bool:
	var runtime := MatchRuntime.new(_RuntimePresentation.new())
	var passed: bool = await _check_combat_units_only_real_graveyard(runtime)
	runtime.shutdown()
	return passed

func _check_combat_units_only_real_graveyard(runtime: MatchRuntime) -> bool:
	var graveyard: CardData = runtime.createCardData(_graveyard_template(), GameZone.e.LOCATION_1_OPPONENT_CAMP, false)
	var defender: CardData = _runtime_creature(runtime, "Opponent unit", GameZone.e.LOCATION_1_OPPONENT_CAMP, false, 1)
	defender._toughness = 5
	var blocked: CardData = _runtime_creature(runtime, "Blocked unit", GameZone.e.COMBAT_PLAYER_1, true, 1)
	blocked._toughness = 5
	_runtime_creature(runtime, "Unblocked unit", GameZone.e.COMBAT_PLAYER_1, true, 3)
	var revision: int = graveyard.zone_revision
	await runtime.combat.start_zone(GameZone.e.COMBAT_PLAYER_1)
	if not assert_test_equal([graveyard.current_zone, graveyard.zone_revision, defender.current_zone],
			[GameZone.e.LOCATION_1_OPPONENT_CAMP, revision, GameZone.e.COMBAT_OPPONENT_1],
			"Combat start must leave the real Relic in camp while deploying the opponent creature"):
		return false
	await runtime.combat.resolve_zone(GameZone.e.COMBAT_PLAYER_1)
	return assert_test_equal([graveyard.current_zone, graveyard.zone_revision, graveyard.damage,
			runtime.data.get_combat_location(0).opponent_life.value],
		[GameZone.e.LOCATION_1_OPPONENT_CAMP, revision, 0, 7],
		"The unblocked attacker must damage the location, not the Graveyard")

func test_movement_revalidates_after_combat_placement() -> bool:
	var port := _SuspendedPlacementPresentation.new()
	var runtime := MatchRuntime.new(port)
	var card: CardData = _runtime_creature(runtime, "Stale placement", GameZone.e.LOCATION_1_PLAYER_CAMP, true)
	runtime.data.lock_combat_positions(0)
	var results: Array = []
	_capture_runtime_move(runtime, card, results)
	if not assert_test_true(port.placement_waiting and results.is_empty(), "Movement must actually suspend at placement"):
		runtime.shutdown()
		return false
	# Return to the same zone to catch implementations checking only the current origin.
	runtime.data.move_card(card, GameZone.e.HAND_PLAYER)
	runtime.data.move_card(card, GameZone.e.LOCATION_1_PLAYER_CAMP)
	port.placement_response.emit(0)
	var passed: bool = assert_test_equal([results, card.current_zone, runtime.data.get_combat_column(card)],
		[[false], GameZone.e.LOCATION_1_PLAYER_CAMP, -1],
		"A card moved away and back while choosing must not be detached by the stale request")
	runtime.shutdown()
	return passed

func test_movement_reanimation_restores_real_skeleton_trigger() -> bool:
	var runtime := MatchRuntime.new(_RuntimePresentation.new())
	var passed: bool = await _check_movement_reanimation(runtime)
	runtime.shutdown()
	return passed

func _check_movement_reanimation(runtime: MatchRuntime) -> bool:
	var skeleton: CardData = runtime.createCardData(_skeleton_template(), GameZone.e.GRAVEYARD_PLAYER, true)
	var source: CardData = _runtime_creature(runtime, "Damage source", GameZone.e.LOCATION_2_OPPONENT_CAMP, false)
	if not assert_test_true(await runtime.execute_move_card(skeleton, GameZone.e.LOCATION_1_PLAYER_CAMP),
			"The real Skeleton must reanimate"):
		return false
	await EffectFactory.execute_effect(EffectType.Type.PUMP, {"Targets": [skeleton], "ToughnessBonus": 3}, source, runtime)
	await EffectFactory.execute_effect(EffectType.Type.DEAL_DAMAGE, {"Targets": [skeleton], "NumDamage": 1}, source, runtime)
	if not assert_test_equal(_skeleton_bones(runtime, true).size(), 1, "The reanimated Skeleton must create exactly one Bone per damage event"):
		return false
	await runtime.execute_move_card(skeleton, GameZone.e.HAND_PLAYER)
	await runtime.execute_move_card(skeleton, GameZone.e.LOCATION_1_PLAYER_CAMP)
	await EffectFactory.execute_effect(EffectType.Type.DEAL_DAMAGE, {"Targets": [skeleton], "NumDamage": 1}, source, runtime)
	return assert_test_equal(_skeleton_bones(runtime, true).size(), 2,
		"Another entry must restore, not duplicate, the real repeatable damage ability")

func test_movement_graveyard_trigger_and_real_death() -> bool:
	var runtime := MatchRuntime.new(_RuntimePresentation.new())
	var passed: bool = await _check_graveyard_trigger_and_death(runtime)
	runtime.shutdown()
	return passed

func _check_graveyard_trigger_and_death(runtime: MatchRuntime) -> bool:
	var card: CardData = _runtime_creature(runtime, "Zone-specific triggers", GameZone.e.HAND_PLAYER, true)
	var death := TriggeredAbility.new(card, TriggeredAbility.GameEventType.CARD_DIED, EffectType.Type.ADD_GOLD)
	death.trigger_conditions = {TriggeredAbility.TriggerCondition.VALID_CARD: "Card.Self",
		TriggeredAbility.TriggerCondition.TRIGGER_ZONES: [GameZone.e.LOCATION_1_PLAYER_CAMP]}
	death.effect_parameters = {"Amount": 10}
	death.exhausts_on_use = false
	card.triggered_abilities.append(death)
	var grave_trigger := TriggeredAbility.new(card, TriggeredAbility.GameEventType.CARD_CHANGED_ZONES, EffectType.Type.ADD_GOLD)
	grave_trigger.trigger_conditions = {TriggeredAbility.TriggerCondition.VALID_CARD: "Card.Self",
		TriggeredAbility.TriggerCondition.TRIGGER_ZONES: [GameZone.e.GRAVEYARD_PLAYER]}
	grave_trigger.effect_parameters = {"Amount": 1}
	grave_trigger.exhausts_on_use = false
	card.triggered_abilities.append(grave_trigger)
	var start: int = runtime.data.player_gold.value
	await runtime.execute_move_card(card, GameZone.e.GRAVEYARD_PLAYER)
	await runtime.resolve_queue()
	if not assert_test_equal(runtime.data.player_gold.value, start + 1,
			"Hand-to-graveyard activates the graveyard trigger but is not a death"):
		return false
	await runtime.execute_move_card(card, GameZone.e.LOCATION_1_PLAYER_CAMP)
	await runtime.execute_move_card(card, GameZone.e.HAND_PLAYER)
	await runtime.execute_move_card(card, GameZone.e.GRAVEYARD_PLAYER)
	await runtime.resolve_queue()
	if not assert_test_equal(runtime.data.player_gold.value, start + 3,
			"The graveyard-scoped self trigger fires once on departure and each arrival"):
		return false
	await runtime.execute_move_card(card, GameZone.e.LOCATION_1_PLAYER_CAMP)
	await runtime.execute_move_card(card, GameZone.e.GRAVEYARD_PLAYER)
	await runtime.resolve_queue()
	return assert_test_equal(runtime.data.player_gold.value, start + 15,
		"Both graveyard departures and arrivals fire once; battlefield death adds its self-death trigger once")

func test_movement_deployment_replacement_and_zone_trigger() -> bool:
	var runtime := MatchRuntime.new(_RuntimePresentation.new())
	var passed: bool = await _check_deployment_replacement_and_zone_trigger(runtime)
	runtime.shutdown()
	return passed

func _check_deployment_replacement_and_zone_trigger(runtime: MatchRuntime) -> bool:
	var card: CardData = _runtime_creature(runtime, "Deployment observer", GameZone.e.LOCATION_1_PLAYER_CAMP, true)
	var replacement := _CountingReplacementEffect.new(card, {"EventType": EffectType.Type.MOVE_CARD}, {})
	runtime.replacements.register_replacement_effect(replacement)
	var trigger := TriggeredAbility.new(card, TriggeredAbility.GameEventType.CARD_CHANGED_ZONES, EffectType.Type.ADD_GOLD)
	trigger.trigger_conditions = {TriggeredAbility.TriggerCondition.VALID_CARD: "Card.Self",
		TriggeredAbility.TriggerCondition.ORIGIN: "Battlefield", TriggeredAbility.TriggerCondition.DESTINATION: "Combat"}
	trigger.effect_parameters = {"Amount": 1}
	trigger.exhausts_on_use = false
	card.triggered_abilities.append(trigger)
	trigger.register_to_game(runtime)
	var start: int = runtime.data.player_gold.value
	var changes: Array = []
	runtime.card_changed_zones.connect(func(moved: CardData, from_zone: GameZone.e, to_zone: GameZone.e) -> void:
		if moved == card:
			changes.append([from_zone, to_zone]))
	await runtime.execute_move_card(card, GameZone.e.COMBAT_PLAYER_1)
	await runtime.execute_move_card(card, GameZone.e.LOCATION_1_PLAYER_CAMP)
	await runtime.execute_move_card(card, GameZone.e.COMBAT_PLAYER_1)
	await runtime.execute_move_card(card, GameZone.e.LOCATION_2_PLAYER_CAMP)
	await runtime.resolve_queue()
	return assert_test_equal([replacement.fire_count, runtime.data.player_gold.value, changes],
		[4, start + 2, [[GameZone.e.LOCATION_1_PLAYER_CAMP, GameZone.e.COMBAT_PLAYER_1],
			[GameZone.e.LOCATION_1_PLAYER_CAMP, GameZone.e.COMBAT_PLAYER_1],
			[GameZone.e.COMBAT_PLAYER_1, GameZone.e.LOCATION_2_PLAYER_CAMP]]],
		"Deployment and cross-location combat-to-camp movement publish once, same-location retreat does not; all retain replacements")

func test_movement_replacement_lineage_survives_deployment() -> bool:
	var runtime := MatchRuntime.new(_RuntimePresentation.new())
	var card: CardData = _runtime_creature(runtime, "Replacement lineage deployment",
		GameZone.e.LOCATION_1_PLAYER_CAMP, true)
	var replacement := _SubstituteEventReplacement.new(card, {"EventType": EffectType.Type.MOVE_CARD},
		{"svar_data": {"effect_type": "MoveCard", "parameters": {
			"Origin": "Battlefield", "Destination": "Battlefield",
			"DestinationZone": GameZone.e.COMBAT_PLAYER_1, "Targets": [card]}}})
	runtime.replacements.register_replacement_effect(replacement)
	var changes: Array = []
	runtime.card_changed_zones.connect(func(moved: CardData, from_zone: GameZone.e, to_zone: GameZone.e) -> void:
		if moved == card:
			changes.append([from_zone, to_zone]))
	var moved: bool = await runtime.execute_move_card(card, GameZone.e.COMBAT_PLAYER_1)
	var passed: bool = assert_test_equal([moved, replacement.count, card.current_zone, changes],
		[true, 1, GameZone.e.COMBAT_PLAYER_1,
			[[GameZone.e.LOCATION_1_PLAYER_CAMP, GameZone.e.COMBAT_PLAYER_1]]],
		"A replacement's nested deployment inherits lineage, resolves once and publishes the deployment")
	runtime.shutdown()
	return passed

func test_movement_tracked_exile_selected_from_logical_graveyard() -> bool:
	var runtime := MatchRuntime.new(_RuntimePresentation.new())
	var passed: bool = await _check_tracked_exile_selected_from_logical_graveyard(runtime)
	runtime.shutdown()
	return passed

func _check_tracked_exile_selected_from_logical_graveyard(runtime: MatchRuntime) -> bool:
	var source: CardData = runtime.createCardData(_graveyard_template(), GameZone.e.LOCATION_1_PLAYER_CAMP, true)
	var card: CardData = _runtime_creature(runtime, "Tracked logical-graveyard target",
		GameZone.e.LOCATION_1_OPPONENT_CAMP, false)
	if not assert_test_true(await runtime.execute_move_card(card, GameZone.e.GRAVEYARD_PLAYER),
			"Fixture must enter controller discard and resolve the Graveyard trigger"):
		return false
	if not assert_test_equal([card.current_zone, _tracked_exile_count(runtime, source)],
			[GameZone.e.EXILE_PLAYER, 1],
			"Graveyard trigger must keep the target physically exiled and logically tracked"):
		return false
	var changes: Array = []
	runtime.card_changed_zones.connect(func(moved: CardData, origin: GameZone.e, destination: GameZone.e) -> void:
		if moved == card:
			changes.append([origin, destination]))
	var result: OperationResult = await EffectFactory.execute_effect(EffectType.Type.MOVE_CARD, {
		"Origin": "Graveyard.Controller", "Destination": "Hand.Controller",
		"ValidCard": "Creature", "Choice": "Random"
	}, source, runtime)
	return assert_test_equal([result.success, result.affected_cards, card.current_zone, changes,
			_tracked_exile_count(runtime, source)],
		[true, [card], GameZone.e.HAND_PLAYER,
			[[GameZone.e.EXILE_PLAYER, GameZone.e.HAND_PLAYER]], 0],
		"MoveCard must select the logical graveyard card, move it from physical exile and clear tracking")

func _movement_zone_trigger(owner: CardData, event_type: TriggeredAbility.GameEventType,
		amount: int, zones: Array, valid_card: String = "Card.Self") -> TriggeredAbility:
	var trigger := TriggeredAbility.new(owner, event_type, EffectType.Type.ADD_GOLD)
	trigger.trigger_conditions = {
		TriggeredAbility.TriggerCondition.VALID_CARD: valid_card,
		TriggeredAbility.TriggerCondition.TRIGGER_ZONES: zones.duplicate()
	}
	trigger.effect_parameters = {"Amount": amount}
	trigger.exhausts_on_use = false
	owner.triggered_abilities.append(trigger)
	return trigger

func test_movement_self_death_respects_trigger_zones() -> bool:
	var runtime := MatchRuntime.new(_RuntimePresentation.new())
	var passed: bool = await _check_movement_self_death_trigger_zones(runtime)
	runtime.shutdown()
	return passed

func _check_movement_self_death_trigger_zones(runtime: MatchRuntime) -> bool:
	var card: CardData = _runtime_creature(runtime, "Death zone trigger source",
		GameZone.e.LOCATION_1_PLAYER_CAMP, true)
	_movement_zone_trigger(card, TriggeredAbility.GameEventType.CARD_DIED, 2,
		GameZone.parse_trigger_zones("Battlefield"))
	_movement_zone_trigger(card, TriggeredAbility.GameEventType.CARD_DIED, 20,
		[GameZone.e.GRAVEYARD_PLAYER])
	runtime.movement.synchronize_zone_abilities(card, card.current_zone)
	var deaths: Array[CardData] = []
	var death_callback: Callable = func(dead_card: CardData) -> void:
		if dead_card == card:
			deaths.append(dead_card)
	runtime.card_died.connect(death_callback)
	var starting_gold: int = runtime.data.player_gold.value
	var moved: bool = await runtime.execute_move_card(card, GameZone.e.GRAVEYARD_PLAYER)
	await runtime.resolve_queue()
	runtime.card_died.disconnect(death_callback)
	if not assert_test_true(moved, "The battlefield creature must complete its death movement"):
		return false
	if not assert_test_equal(deaths, [card], "A battlefield death must publish exactly one CARD_DIED event for the card"):
		return false
	if not assert_test_equal(runtime.data.player_gold.value, starting_gold + 2,
			"Only the battlefield-scoped self-death trigger may resolve"):
		return false
	if not assert_test_equal(card.current_zone, GameZone.e.GRAVEYARD_PLAYER,
			"The death trigger test must leave the card in its graveyard"):
		return false
	return true

func test_movement_tracked_exile_trigger_lifecycle() -> bool:
	var runtime := MatchRuntime.new(_RuntimePresentation.new())
	var passed: bool = await _check_movement_tracked_exile_trigger_lifecycle(runtime)
	runtime.shutdown()
	return passed

func _check_movement_tracked_exile_trigger_lifecycle(runtime: MatchRuntime) -> bool:
	var graveyard: CardData = runtime.createCardData(_graveyard_template(),
		GameZone.e.LOCATION_1_OPPONENT_CAMP, false)
	var card: CardData = _runtime_creature(runtime, "Tracked trigger lifecycle",
		GameZone.e.LOCATION_1_PLAYER_CAMP, true)
	var graveyard_trigger: TriggeredAbility = _movement_zone_trigger(card,
		TriggeredAbility.GameEventType.CARD_CHANGED_ZONES, 1, [GameZone.e.GRAVEYARD_OPPONENT])
	var exile_trigger: TriggeredAbility = _movement_zone_trigger(card,
		TriggeredAbility.GameEventType.CARD_CHANGED_ZONES, 10,
		[GameZone.e.EXILE_PLAYER, GameZone.e.EXILE_OPPONENT])
	runtime.movement.synchronize_zone_abilities(card, card.current_zone)
	var transitions: Array[Array] = []
	var callback: Callable = func(moved: CardData, origin: GameZone.e, destination: GameZone.e) -> void:
		if moved == card:
			transitions.append([origin, destination])
	runtime.card_changed_zones.connect(callback)
	var starting_gold: int = runtime.data.player_gold.value
	if not assert_test_true(await runtime.execute_move_card(card, GameZone.e.GRAVEYARD_OPPONENT),
			"The qualifying discard departure must resolve through Graveyard into exile"):
		return false
	await runtime.resolve_queue()
	if not assert_test_equal([card.current_zone, runtime.data.get_card_zone(card),
			_tracked_exile_count(runtime, graveyard), runtime.data.player_gold.value, transitions],
			[GameZone.e.EXILE_OPPONENT, GameZone.e.EXILE_OPPONENT, 1, starting_gold + 12,
				[[GameZone.e.LOCATION_1_PLAYER_CAMP, GameZone.e.GRAVEYARD_OPPONENT],
					[GameZone.e.GRAVEYARD_OPPONENT, GameZone.e.EXILE_OPPONENT]]],
			"Arrival and departure self triggers must observe the real discard-to-exile transitions once"):
		return false
	if not assert_test_true(await runtime.execute_move_card(graveyard, GameZone.e.HAND_COMMANDER),
			"The active Graveyard source must leave play"):
		return false
	await runtime.resolve_queue()
	if not assert_test_equal([_tracked_exile_count(runtime, graveyard),
			runtime.data.get_card_zone(card), runtime.data.player_gold.value, transitions],
			[0, GameZone.e.EXILE_OPPONENT, starting_gold + 12,
				[[GameZone.e.LOCATION_1_PLAYER_CAMP, GameZone.e.GRAVEYARD_OPPONENT],
					[GameZone.e.GRAVEYARD_OPPONENT, GameZone.e.EXILE_OPPONENT]]],
			"Source cleanup must release tracking without moving the exile or firing another target trigger"):
		return false
	if not assert_test_false(runtime.is_connected("card_changed_zones", graveyard_trigger._on_game_event),
			"The Graveyard-scoped trigger must remain inactive after the card leaves discard"):
		return false
	if not assert_test_true(runtime.is_connected("card_changed_zones", exile_trigger._on_game_event),
			"The card's physical exile zone must keep its exile-scoped trigger registered"):
		return false
	if not assert_test_true(await runtime.execute_move_card(card, GameZone.e.HAND_PLAYER,
			GameZone.e.EXILE_OPPONENT),
			"The formerly tracked card must still be movable from physical exile"):
		return false
	await runtime.resolve_queue()
	runtime.card_changed_zones.disconnect(callback)
	if not assert_test_equal(transitions,
			[[GameZone.e.LOCATION_1_PLAYER_CAMP, GameZone.e.GRAVEYARD_OPPONENT],
				[GameZone.e.GRAVEYARD_OPPONENT, GameZone.e.EXILE_OPPONENT],
				[GameZone.e.EXILE_OPPONENT, GameZone.e.HAND_PLAYER]],
			"Only physical transitions should be published, with no synthetic cleanup movement"):
		return false
	return assert_test_equal(runtime.data.player_gold.value, starting_gold + 22,
		"After source cleanup, only the physical exile trigger fires on the card's later movement")

func test_movement_draw_and_search_publish_one_zone_change() -> bool:
	var runtime := MatchRuntime.new(_RuntimePresentation.new())
	var passed: bool = await _check_movement_draw_and_search_zone_events(runtime)
	runtime.shutdown()
	return passed

func _check_movement_draw_and_search_zone_events(runtime: MatchRuntime) -> bool:
	var source: CardData = _runtime_creature(runtime, "Draw and search source",
		GameZone.e.LOCATION_1_PLAYER_CAMP, true)
	var top: CardData = _runtime_creature(runtime, "Draw event top",
		GameZone.e.DECK_PLAYER, true)
	var search_top: CardData = _runtime_creature(runtime, "Search deck top",
		GameZone.e.DECK_PLAYER, true)
	var non_top: CardData = _runtime_creature(runtime, "Non-top search target",
		GameZone.e.DECK_PLAYER, true)
	var zone_events: Array[Array] = []
	var draw_events: Array[Array] = []
	var zone_callback: Callable = func(card: CardData, origin: GameZone.e, destination: GameZone.e) -> void:
		if card in [top, non_top]:
			zone_events.append([card, origin, destination])
	var draw_callback: Callable = func(card: CardData, context: Dictionary) -> void:
		draw_events.append([card, context.get("cause"), context.get("origin_zone"),
			context.get("destination_zone")])
	runtime.card_changed_zones.connect(zone_callback)
	runtime.card_drawn.connect(draw_callback)
	var draw_result: Dictionary = await runtime.drawCard(1, true, "Effect", source)
	if not assert_test_true(draw_result.get("success", false) and draw_result.get("cards", []) == [top],
			"The normal draw must still draw the current top card"):
		return false
	if not assert_test_equal(zone_events, [[top, GameZone.e.DECK_PLAYER, GameZone.e.HAND_PLAYER]],
			"A draw must publish exactly one Deck-to-Hand gameplay zone event"):
		return false
	if not assert_test_equal(draw_events, [[top, "Effect", GameZone.e.DECK_PLAYER, GameZone.e.HAND_PLAYER]],
			"CARD_DRAWN must retain its existing single-card context semantics"):
		return false
	if not assert_test_equal(runtime.data.get_cards_in_zone(GameZone.e.DECK_PLAYER),
			[search_top, non_top], "The selected search target must remain below the deck's top card"):
		return false
	var searched: bool = await runtime.execute_move_card(non_top, GameZone.e.HAND_PLAYER,
		GameZone.e.DECK_PLAYER, -1, "Search", source)
	if not assert_test_true(searched, "A non-top search movement must complete"):
		return false
	runtime.card_changed_zones.disconnect(zone_callback)
	runtime.card_drawn.disconnect(draw_callback)
	if not assert_test_equal(zone_events, [
			[top, GameZone.e.DECK_PLAYER, GameZone.e.HAND_PLAYER],
			[non_top, GameZone.e.DECK_PLAYER, GameZone.e.HAND_PLAYER]],
			"The draw and non-top search must each publish exactly one Deck-to-Hand gameplay zone event"):
		return false
	return assert_test_equal(draw_events, [[top, "Effect", GameZone.e.DECK_PLAYER, GameZone.e.HAND_PLAYER]],
		"Non-top deck search must not add or replace CARD_DRAWN notifications")

func test_movement_reanimation_zone_scoped_self_triggers() -> bool:
	for tracked_origin: bool in [false, true]:
		if not await _check_movement_reanimation_zone_triggers(tracked_origin):
			return false
	return true

func _check_movement_reanimation_zone_triggers(tracked_origin: bool) -> bool:
	var runtime := MatchRuntime.new(_RuntimePresentation.new())
	var graveyard: CardData = runtime.createCardData(_graveyard_template(),
		GameZone.e.LOCATION_1_PLAYER_CAMP, true)
	var template := CardData.new()
	template.cardName = "Tracked reanimation trigger source"
	template.addType(CardData.CardType.CREATURE)
	template._power = 5
	template._toughness = 5
	var target: CardData
	if tracked_origin:
		target = runtime.createCardData(template, GameZone.e.LOCATION_1_PLAYER_CAMP, true)
		if not await runtime.execute_move_card(target, GameZone.e.GRAVEYARD_PLAYER):
			runtime.shutdown()
			return assert_test_true(false,
				"The qualifying battlefield departure must be tracked and moved to physical exile")
		if not assert_test_equal([target.current_zone, _tracked_exile_count(runtime, graveyard)],
				[GameZone.e.EXILE_PLAYER, 1],
				"The Graveyard trigger must establish physical exile before the reanimation test"):
			runtime.shutdown()
			return false
	else:
		target = runtime.createCardData(template, GameZone.e.GRAVEYARD_PLAYER, true)
	var graveyard_self: TriggeredAbility = _movement_zone_trigger(target,
		TriggeredAbility.GameEventType.CARD_CHANGED_ZONES, 1, [GameZone.e.GRAVEYARD_PLAYER])
	var battlefield_zones: Array = GameZone.parse_trigger_zones("Battlefield")
	var battlefield_self: TriggeredAbility = _movement_zone_trigger(target,
		TriggeredAbility.GameEventType.CARD_CHANGED_ZONES, 2, battlefield_zones)
	runtime.movement.synchronize_zone_abilities(target, target.current_zone)

	var observer: CardData = _runtime_creature(runtime, "Battlefield zone observer",
		GameZone.e.LOCATION_2_PLAYER_CAMP, true)
	var battlefield_observer: TriggeredAbility = _movement_zone_trigger(observer,
		TriggeredAbility.GameEventType.CARD_CHANGED_ZONES, 4, battlefield_zones, "Creature")
	var inactive_graveyard_observer: TriggeredAbility = _movement_zone_trigger(observer,
		TriggeredAbility.GameEventType.CARD_CHANGED_ZONES, 100, [GameZone.e.GRAVEYARD_PLAYER], "Creature")
	runtime.movement.synchronize_zone_abilities(observer, observer.current_zone)
	var changes: Array[Array] = []
	var zone_callback: Callable = func(card: CardData, origin: GameZone.e, destination: GameZone.e) -> void:
		if card == target:
			changes.append([origin, destination])
	runtime.card_changed_zones.connect(zone_callback)
	var starting_gold: int = runtime.data.player_gold.value
	var origin_zone: GameZone.e = GameZone.e.EXILE_PLAYER if tracked_origin \
		else GameZone.e.GRAVEYARD_PLAYER
	if tracked_origin and not assert_test_true(target in runtime.data.get_cards_for_effect(
			GameZone.e.GRAVEYARD_PLAYER, graveyard),
			"Same-location effects must still be able to select the tracked exile logically"):
		runtime.shutdown()
		return false
	var moved: bool = await runtime.execute_move_card(target,
		GameZone.e.LOCATION_1_PLAYER_CAMP, origin_zone)
	await runtime.resolve_queue()
	runtime.card_changed_zones.disconnect(zone_callback)
	var passed: bool = assert_test_true(moved,
		"The natural discard or tracked exile must reanimate from its current physical zone")
	if passed:
		passed = assert_test_equal([target.current_zone, runtime.data.get_card_zone(target),
				changes, runtime.data.player_gold.value,
				_tracked_exile_count(runtime, graveyard)],
			[GameZone.e.LOCATION_1_PLAYER_CAMP, GameZone.e.LOCATION_1_PLAYER_CAMP,
				[[origin_zone, GameZone.e.LOCATION_1_PLAYER_CAMP]],
				starting_gold + (6 if tracked_origin else 7), 0],
			"Natural discard and tracked-exile reanimation publish their physical origin and only matching zone triggers")
	if passed:
		passed = assert_test_false(runtime.is_connected("card_changed_zones",
				inactive_graveyard_observer._on_game_event),
			"A graveyard-scoped unrelated observer outside its own zone must stay inactive")
	if passed:
		passed = assert_test_true(runtime.is_connected("card_changed_zones",
				battlefield_observer._on_game_event),
			"A battlefield-scoped unrelated observer in its own zone must remain active")
	runtime.shutdown()
	return passed

func test_movement_rejects_stale_exile_origin_for_preselected_target() -> bool:
	var runtime := MatchRuntime.new(_RuntimePresentation.new())
	var passed: bool = await _check_stale_exile_origin_for_preselected_target(runtime)
	runtime.shutdown()
	return passed

func _check_stale_exile_origin_for_preselected_target(runtime: MatchRuntime) -> bool:
	var graveyard: CardData = runtime.createCardData(_graveyard_template(),
		GameZone.e.LOCATION_1_PLAYER_CAMP, true)
	var template := CardData.new()
	template.cardName = "Preselected stale exile target"
	template.addType(CardData.CardType.CREATURE)
	var target: CardData = runtime.createCardData(template, GameZone.e.LOCATION_1_PLAYER_CAMP, true)
	var event = Effect.GameEventScript.new(EffectType.Type.MOVE_CARD, {
		"Targets": [target],
		"OriginZone": GameZone.e.EXILE_PLAYER,
		"DestinationZone": GameZone.e.HAND_PLAYER,
		"Cause": "Search"
	}, graveyard)
	if not assert_test_true(await runtime.execute_move_card(target, GameZone.e.GRAVEYARD_PLAYER),
			"The target must enter controller discard and resolve the Graveyard trigger"):
		return false
	if not assert_test_equal([target.current_zone, _tracked_exile_count(runtime, graveyard)],
			[GameZone.e.EXILE_PLAYER, 1],
			"The target must be physically exiled and tracked before the stale event resolves"):
		return false
	if not assert_test_true(await runtime.execute_move_card(graveyard, GameZone.e.HAND_PLAYER),
			"The Graveyard source must leave play before the selected move resolves"):
		return false
	if not assert_test_equal([runtime.data.get_card_zone(target), _tracked_exile_count(runtime, graveyard)],
			[GameZone.e.EXILE_PLAYER, 0],
			"Source cleanup must untrack the still-exiled target without moving it"):
		return false
	if not assert_test_true(await runtime.execute_move_card(target, GameZone.e.HAND_PLAYER,
			GameZone.e.EXILE_PLAYER),
			"The target must complete a valid movement from physical exile"):
		return false
	await runtime.event_resolver.resolve(event, runtime)
	return assert_test_equal([event.result.success, target.current_zone,
			runtime.data.get_card_zone(target),
			_tracked_exile_count(runtime, graveyard)],
		[false, GameZone.e.HAND_PLAYER, GameZone.e.HAND_PLAYER, 0],
		"A direct preselected move with its stale physical-exile origin must be rejected atomically")

func test_combat_resolver_front_targets_match_strike_overlap() -> bool:
	var giant: CardData = _rest_scenario_creature("Front Giant", GameZone.e.COMBAT_PLAYER_2, true, 3)
	giant.add_keyword("Giant")
	var first: CardData = _rest_scenario_creature("Front First", GameZone.e.COMBAT_OPPONENT_2, false, 5)
	var second: CardData = _rest_scenario_creature("Front Second", GameZone.e.COMBAT_OPPONENT_2, false, 5)
	var camped: CardData = _rest_scenario_creature("Not Fighting", GameZone.e.LOCATION_2_PLAYER_CAMP, true)
	if not assert_test_equal(game.get_creatures_in_front(giant), [first, second], "Game facade must use the resolver's Giant overlap targeting"):
		return false
	for target: CardData in [first, second]:
		if not assert_test_equal(game.get_creatures_in_front(target), [giant], "Front targeting must be symmetric across the opposing lineup"):
			return false
	if not assert_test_true(game.get_creatures_in_front(camped).is_empty(), "Camp creatures must not participate in combat columns"):
		return false
	var strikes: Array[CardData] = []
	var observer: Callable = func(card: CardData) -> void: strikes.append(card)
	game.strike.connect(observer)
	await game.resolveCombatInZone(GameZone.e.COMBAT_OPPONENT_2)
	game.strike.disconnect(observer)
	if not assert_test_equal(strikes, [giant, first, second], "Opponent-side entry must preserve player-first ordering and exactly one strike per creature"):
		return false
	if not assert_test_equal(first.getDamage(), 3, "The first overlapping opponent must receive the Giant's full strike"):
		return false
	if not assert_test_equal(second.getDamage(), 3, "The second overlapping opponent must receive the Giant's full strike"):
		return false
	if not assert_test_equal(giant.getDamage(), 10, "Both opponents must strike before lethal state checks"):
		return false
	if not assert_test_equal(first.current_zone, GameZone.e.LOCATION_2_OPPONENT_CAMP, "Survivors must return to the matching location's camp"):
		return false
	if not assert_test_true(game.get_creatures_in_front(first).is_empty(), "Front targeting must reflect survivors leaving combat"):
		return false
	return assert_test_false(game.playerControlLock.isLocked(), "Combat mechanics must release their control lock")

func test_started_combat_preserves_gaps_for_targeting_and_damage() -> bool:
	var player_first: CardData = _rest_scenario_creature("Locked Player First", GameZone.e.COMBAT_PLAYER_2, true, 2)
	var player_last: CardData = _rest_scenario_creature("Locked Player Last", GameZone.e.COMBAT_PLAYER_2, true, 2)
	var opponent_first: CardData = _rest_scenario_creature("Locked Opponent First", GameZone.e.COMBAT_OPPONENT_2, false, 5)
	var opponent_last: CardData = _rest_scenario_creature("Locked Opponent Last", GameZone.e.COMBAT_OPPONENT_2, false, 5)
	await game.start_combat_for_zone(GameZone.e.COMBAT_PLAYER_2)
	await game.execute_move_card(opponent_first, GameZone.e.GRAVEYARD_OPPONENT)
	if not assert_test_equal(game.game_data.get_combat_column(opponent_last), 1, "Removing the first defender after combat starts must preserve the survivor's column"):
		return false
	if not assert_test_true(game.get_creatures_in_front(player_first).is_empty(), "A gap must remain a real unopposed column, not only a visual gap"):
		return false
	if not assert_test_equal(game.get_creatures_in_front(player_last), [opponent_last], "The second attacker must retain its original opponent"):
		return false
	await game.resolve_combat_for_zone(GameZone.e.COMBAT_PLAYER_2)
	if not assert_test_equal(opponent_last.damage, 2, "Only the attacker in the survivor's column must deal damage to it"):
		return false
	if not assert_test_equal(player_first.damage, 0, "The creature opposite the gap must not receive the shifted defender's strike"):
		return false
	if not assert_test_equal(game.game_data.combatLocationDatas[1].opponent_life.value, 8, "An attacker opposite the gap must damage the location instead"):
		return false
	return assert_test_true(game.game_data._locked_combat_zones.is_empty() and game.game_data._combat_columns.is_empty(), "Resolution must release all fixed column state")

func test_started_combat_giant_gaps_late_arrivals_and_explicit_swaps() -> bool:
	var first: CardData = _rest_scenario_creature("Slot First", GameZone.e.COMBAT_PLAYER_1, true)
	var giant: CardData = _rest_scenario_creature("Slot Giant", GameZone.e.COMBAT_PLAYER_1, true)
	giant.add_keyword("Giant")
	var last: CardData = _rest_scenario_creature("Slot Last", GameZone.e.COMBAT_PLAYER_1, true)
	await game.start_combat_for_zone(GameZone.e.COMBAT_PLAYER_1)
	await game.execute_move_card(giant, GameZone.e.LOCATION_1_PLAYER_CAMP)
	if not assert_test_equal(game.game_data.get_combat_column(last), 3, "A departed Giant must leave its entire two-column gap"):
		return false
	var newcomer: CardData = _rest_scenario_creature("Slot Newcomer", GameZone.e.LOCATION_1_PLAYER_CAMP, true)
	await game.execute_move_card(newcomer, GameZone.e.COMBAT_PLAYER_1)
	if not assert_test_equal(game.game_data.get_combat_column(newcomer), 4, "Late arrivals must append after the rightmost occupied span, not fill a gap"):
		return false
	if not assert_test_true(game.combat.exchange_positions(first, last), "Explicit swaps must remain permitted in started combat"):
		return false
	if not assert_test_equal([game.game_data.get_combat_column(first), game.game_data.get_combat_column(last)], [3, 0], "Explicit swap must exchange fixed columns while preserving the gap"):
		return false
	await game.execute_move_card(giant, GameZone.e.COMBAT_PLAYER_1)
	if not assert_test_equal(game.game_data.get_combat_column(giant), 5, "A returning Giant must append with its full width"):
		return false
	if not assert_test_true(game.combat.exchange_positions(last, giant), "Different-width swaps must remain valid"):
		return false
	if not assert_test_equal([game.game_data.get_combat_column(giant), game.game_data.get_combat_column(first),
			game.game_data.get_combat_column(newcomer), game.game_data.get_combat_column(last)], [0, 4, 5, 6], "Swapping a Giant span must not overlap intermediate creatures"):
		return false
	game.game_data.reset_combat_resolution_flags()
	return assert_test_true(game.game_data._combat_columns.is_empty() and not game.game_data.combatLocationDatas[0].isCombatStarted, "Turn reset must clear stale combat positions")

func test_combat_placement_candidates_respect_giant_width_and_restrictions() -> bool:
	var first: CardData = _rest_scenario_creature("Placement First", GameZone.e.COMBAT_PLAYER_1, true)
	var middle: CardData = _rest_scenario_creature("Placement Middle", GameZone.e.COMBAT_PLAYER_1, true)
	var last: CardData = _rest_scenario_creature("Placement Last", GameZone.e.COMBAT_PLAYER_1, true)
	await game.start_combat_for_zone(GameZone.e.COMBAT_PLAYER_1)
	await game.execute_move_card(middle, GameZone.e.LOCATION_1_PLAYER_CAMP)
	var giant: CardData = _rest_scenario_creature("Placement Giant", GameZone.e.LOCATION_1_PLAYER_CAMP, true)
	giant.add_keyword("Giant")
	if not assert_test_equal(game.game_data.get_available_combat_columns(middle, GameZone.e.COMBAT_PLAYER_1), [1, 3], "Normal units must see a one-column gap and the rightmost span"):
		return false
	if not assert_test_equal(game.game_data.get_available_combat_columns(giant, GameZone.e.COMBAT_PLAYER_1), [3], "A Giant must not be offered a one-column gap or an overlapping right edge"):
		return false
	var script = preload("res://Shared/scripts/Abilities/Events/GameEvent.gd")
	var event = script.new(EffectType.Type.MOVE_CARD, {"Targets": [middle],
		"OriginZone": middle.current_zone, "DestinationZone": GameZone.e.COMBAT_PLAYER_1,
		"AllowedCombatColumns": [1]}, middle)
	await game.event_resolver.resolve(event, game)
	if not assert_test_true(event.result.success, "Restricted movement must remain possible in a permitted gap"):
		return false
	if not assert_test_equal(game.game_data.get_combat_column(middle), 1, "The same permitted columns must constrain automatic placement and model mutation"):
		return false
	var blocked = script.new(EffectType.Type.MOVE_CARD, {"Targets": [giant],
		"OriginZone": giant.current_zone, "DestinationZone": GameZone.e.COMBAT_PLAYER_1,
		"AllowedCombatColumns": []}, giant)
	await game.event_resolver.resolve(blocked, game)
	if not assert_test_false(blocked.result.success, "Empty movement restrictions must forbid placement rather than falling back to append"):
		return false
	if not assert_test_equal(giant.current_zone, GameZone.e.LOCATION_1_PLAYER_CAMP, "Rejected placement must not mutate the source zone"):
		return false
	return assert_test_equal([game.game_data.get_combat_column(first), game.game_data.get_combat_column(last)], [0, 2], "Gap placement must not shift existing fighters")

func test_resolution_coordinator_preserves_deferral_stack_and_countdown_order() -> bool:
	var card: CardData = createCardFromName("Goblin", GameZone.e.LOCATION_1_PLAYER_CAMP)
	var context := ResolutionContext.new()
	context.bind_interaction(game.interactions)
	game.defer_countdown_sacrifice(card, context)
	game.defer_countdown_sacrifice(card, context)
	if not assert_test_equal(game.countdown_sacrifices.size(), 1, "The extracted owner must deduplicate pending countdown sacrifices"):
		return false
	if not assert_test_equal(game.trigger_queue, game.resolution.trigger_queue, "Facade and coordinator must share one trigger stack"):
		return false
	if not assert_test_equal(game.event_resolver, game.resolution.event_resolver, "Event entry points must share one resolver"):
		return false
	var before: float = game.game_data.player_gold.getValue()
	for amount: int in [1, 2]:
		game.trigger_queue.add_resolvable(card, {
			"type": "InstructionContinuation", "effect_type": EffectType.Type.ADD_GOLD
		}, {"Amount": amount, "eventOwner": Effect.GameEventScript.Owner.PLAYER})
	game.effect_resolution_depth += 1
	await game.resolve_queue()
	if not assert_test_equal(game.resolution.effect_depth, 1, "Legacy effect-depth writes must reach the resolution owner"):
		return false
	if not assert_test_equal(game.trigger_queue.size(), 2, "Effect nesting must defer both queued instructions"):
		return false
	game.effect_resolution_depth -= 1
	game.event_batch_depth += 1
	await game.resolve_queue()
	if not assert_test_equal(game.trigger_queue.size(), 2, "Event batches must also defer draining"):
		return false
	if not assert_test_equal(game.game_data.player_gold.getValue(), before, "Deferred instructions must not mutate resources"):
		return false
	game.event_batch_depth -= 1
	var observed: Array = []
	var observer: Callable = func(value: float, _old: float) -> void:
		observed.append([value - before, card.current_zone, game.is_resolving_triggers])
	game.game_data.player_gold.value_changed.connect(observer)
	await game.resolve_queue()
	game.game_data.player_gold.value_changed.disconnect(observer)
	if not assert_test_equal(observed, [
		[2.0, GameZone.e.LOCATION_1_PLAYER_CAMP, true],
		[3.0, GameZone.e.LOCATION_1_PLAYER_CAMP, true]
	], "Triggers must resolve newest-first, under the guard, before countdown sacrifice"):
		return false
	if not assert_test_equal(card.current_zone, GameZone.e.GRAVEYARD_PLAYER, "The deferred countdown sacrifice must execute after triggers"):
		return false
	if not assert_test_true(game.countdown_sacrifices.is_empty() and not game.trigger_queue.has_resolvables(), "Draining must empty both kinds of pending work"):
		return false
	return assert_test_false(game.is_resolving_triggers, "The facade must reflect the released resolution guard")

func test_cast_coordinator_preserves_preselections_payment_and_destination() -> bool:
	var card: CardData = createCardFromName("Goblin", GameZone.e.HAND_PLAYER)
	var selections := MatchSelections.CardPlaySelections.new()
	var collected: MatchSelections.CardPlaySelections = await game._collectAllPlayerSelections(card, selections)
	if not assert_test_equal(collected, selections, "Casting facade must preserve the caller's explicit selections"):
		return false
	setPlayerGold(99)
	var gold_before: float = game.game_data.player_gold.getValue()
	var cost: int = game.runtime.payment.calculateActualCost(card, [], GameZone.e.LOCATION_2_PLAYER_CAMP)
	var played: bool = await game.tryPlayCard(card, GameZone.e.LOCATION_2_PLAYER_CAMP, selections)
	if not assert_test_true(played, "Game casting facade must execute through the extracted owner"):
		return false
	if not assert_test_equal(card.current_zone, GameZone.e.LOCATION_2_PLAYER_CAMP, "Casting owner must preserve the requested location"):
		return false
	if not assert_test_equal(game.game_data.player_gold.getValue(), gold_before - cost, "Casting owner must charge the calculated cost exactly once"):
		return false
	if not assert_test_false(game.interactions.is_busy(), "Completed casting must release its session"):
		return false
	var free_card: CardData = createCardFromName("Goblin", GameZone.e.DECK_PLAYER)
	setPlayerGold(0)
	var result: OperationResult = await game.tryPayAndSelectsForCardPlay(
		free_card, MatchSelections.CardPlaySelections.new(), false, GameZone.e.LOCATION_3_PLAYER_CAMP)
	if not assert_test_true(result.success, "Rules entry must still support free effect casts outside hand zones"):
		return false
	if not assert_test_equal(free_card.current_zone, GameZone.e.LOCATION_3_PLAYER_CAMP, "Free cast must preserve the rules caller's destination"):
		return false
	return assert_test_equal(game.game_data.player_gold.getValue(), 0.0, "Free effect casts must not charge gold")

func test_trigger_valid_card_filter() -> bool:
	var owner := CardData.new()
	var creature := CardData.new()
	creature.addType(CardData.CardType.CREATURE)
	var spell := CardData.new()
	spell.addType(CardData.CardType.SPELL)
	var ability := TriggeredAbility.new(owner, TriggeredAbility.GameEventType.CARD_ENTERED_PLAY, EffectType.Type.DRAW)
	ability.trigger_conditions[TriggeredAbility.TriggerCondition.VALID_CARD] = "Creature"
	if not assert_test_true(ability._check_trigger_conditions(owner, creature, game.runtime), "Matching event card should trigger"):
		return false
	if not assert_test_false(ability._check_trigger_conditions(owner, spell, game.runtime), "Non-matching event card should not trigger"):
		return false
	owner.addType(CardData.CardType.CREATURE)
	ability.trigger_conditions[TriggeredAbility.TriggerCondition.VALID_CARD] = "Card.Other+Creature"
	if not assert_test_true(ability._check_trigger_conditions(owner, creature, game.runtime), "Other matching card should trigger"):
		return false
	if not assert_test_false(ability._check_trigger_conditions(owner, owner, game.runtime), "Other should exclude the ability owner"):
		return false
	return true

func test_card_creation():
	"""Test that cards can be created from card data"""
	var card: CardData = createCardFromName("goblin pair", GameZone.e.HAND_PLAYER)
	if not assert_test_not_null(card, "Card should be created"):
		return false
	if not assert_test_equal(card.cardName, "Goblin pair", "Card should have correct name"):
		return false
	return true

func test_card_play_basic():
	"""Test basic card playing functionality"""
	var card: CardData = createCardFromName("goblin pair", GameZone.e.HAND_PLAYER)
	setPlayerGold(3)
	await test_runner.get_tree().process_frame
	if not assertCardCount(0, "play"):
		return false
	if not assertCardCount(1, "hand"):
		return false
	
	await game.tryPlayCard(card, GameZone.e.LOCATION_1_PLAYER_CAMP)
	
	if not assertCardCount(2, "play"):
		return false
	if not assertCardCount(0, "hand"):
		return false
	if not assertCardExists("Goblin pair", "play"):
		return false

func test_insufficient_gold():
	"""Test that cards can't be played without enough gold"""
	var card: CardData = createCardFromName("goblin pair", GameZone.e.HAND_PLAYER) 
	setPlayerGold(0)  # Not enough to pay 1 gold cost
	
	# Verify gold is actually 0 before attempting to play
	var gold_before = game.game_data.player_gold.getValue()
	print("🪙 Gold before tryPlayCard: ", gold_before)
	if not assert_test_equal(gold_before, 0, "Gold should be 0 before play attempt"):
		return false
	
	await game.tryPlayCard(card, GameZone.e.LOCATION_1_PLAYER_CAMP)
	
	# Card should still be in hand (payment should have failed)
	if not assertCardCount(0, "play"):
		return false
	if not assertCardCount(1, "hand"):
		return false
	
	# Verify gold is still 0 (no payment occurred)
	var gold_after = game.game_data.player_gold.getValue()
	if not assert_test_equal(gold_after, 0, "Gold should still be 0 after failed payment"):
		return false

func test_goblin_pair():
	"""Test Goblin Pair card creation and spawning"""
	var c: CardData = createCardFromName("goblin pair", GameZone.e.HAND_PLAYER)
	game.game_data.player_gold.setValue(99)
	await game.tryPlayCard(c, GameZone.e.LOCATION_1_PLAYER_CAMP)
	var cardsInPlay = game.game_data.get_cards_in_zone(GameZone.e.LOCATION_1_PLAYER_CAMP)
	if not assert_test_equal(cardsInPlay.size(), 2, "Goblin Pair should spawn 2 cards"):
		return false

func test_card_loader():
	var loader := CardLoader.new()
	for fixture_name: String in ["Goblin Kid", "Goblin pair", "Growth", "Eyepatch the Pirate", "Goblin Emblem", "Bolt"]:
		loader.cardData.append(get_test_card_template(fixture_name))
	loader.extraDeckCardData.append(get_test_card_template("Goblin Boss"))
	loader.tokensData.append(get_test_card_template("goblin"))
	loader.opponentCards.append(get_test_card_template("Opp1"))
	var passed: bool = _check_card_loader_fixtures(loader)
	loader.free()
	return passed

func _check_card_loader_fixtures(loader: CardLoader) -> bool:
	var card: CardData = loader.getCardByName("Goblin Kid")
	if not assert_test_not_null(card, "Synthetic Goblin Kid fixture should resolve through CardLoaderAL"):
		return false
	if not assert_test_equal(card.cardName, "Goblin Kid", "Card load issue"):
		return false
	if not assert_test_equal(card.power, 1, "Goblin Kid fixture should preserve its card properties"):
		return false
	card = loader.getCardByName("Goblin pair")
	if not assert_test_not_null(card, "Synthetic Goblin pair fixture should resolve through CardLoaderAL"):
		return false
	if not assert_test_true(card.triggered_abilities.any(
			func(ability: TriggeredAbility) -> bool: return ability.effect_type == EffectType.Type.CREATE_TOKEN),
			"Goblin pair fixture should parse its token-creation trigger"):
		return false
	card = loader.getCardByName("goblin")
	if not assert_test_not_null(card, "Goblin token fixture should resolve from the token pool"):
		return false
	if not assert_test_equal(card.cardName, "goblin", "Token load issue"):
		return false
	card = loader.getCardByName("Goblin Boss")
	if not assert_test_not_null(card, "Synthetic Goblin Boss fixture should resolve through CardLoaderAL"):
		return false
	if not assert_test_equal(card.cardName, "Goblin Boss", "Legendary load issue"):
		return false
	if not assert_test_true(card.hasType(CardData.CardType.LEGENDARY), "Goblin Boss fixture should be a legendary"):
		return false
	if not assert_test_equal(card.additionalCosts.size(), 1, "Goblin Boss fixture should retain its sacrifice cost"):
		return false
	card = loader.getCardByName("Growth")
	if not assert_test_not_null(card, "Synthetic Growth fixture should resolve through CardLoaderAL"):
		return false
	if not assert_test_equal(card.spell_effects.size(), 1, "Growth fixture should parse its pump effect"):
		return false
	card = loader.getCardByName("Eyepatch the Pirate")
	if not assert_test_not_null(card, "Synthetic Eyepatch fixture should resolve through CardLoaderAL"):
		return false
	if not assert_test_true(card.triggered_abilities.any(
			func(ability: TriggeredAbility) -> bool: return ability.effect_type == EffectType.Type.CAST),
			"Eyepatch fixture should parse its deck-casting trigger"):
		return false
	card = loader.getCardByName("Goblin Emblem")
	if not assert_test_not_null(card, "Synthetic Goblin Emblem fixture should resolve through CardLoaderAL"):
		return false
	if not assert_test_equal(card.replacement_abilities.size(), 1, "Goblin Emblem fixture should parse its token replacement"):
		return false
	card = loader.getCardByName("Bolt")
	if not assert_test_not_null(card, "Bolt fixture should resolve from the regular pool"):
		return false
	if not assert_test_true(card.hasType(CardData.CardType.SPELL), "Bolt should remain a spell"):
		return false
	if not assert_test_equal(card.spell_effects.size(), 1, "Bolt should retain its parsed damage effect"):
		return false
	card = loader.getCardByName("Opp1")
	if not assert_test_not_null(card, "Opponent fixture should load from the opponent pool"):
		return false
	if not assert_test_equal(card.cardName, "Opp1", "Opponent card load issue"):
		return false
	return true

func test_original_stats_survive_modification_and_copying() -> bool:
	var card: CardData = createCardFromName("Punglynd Pointholder", GameZone.e.HAND_PLAYER)
	if not assert_test_equal([card.get_original_stat("power"), card.get_original_stat("goldCost")], [2, 1], "Original stats must come from the loaded definition"):
		return false
	card.power = 4
	card.toughness = 4
	card.goldCost = 0
	card.durability = 1
	card.capture_original_stats()
	var copy: CardData = CardLoaderAL.duplicateCardScript(card)
	return assert_test_equal([copy.get_original_stat("power"), copy.get_original_stat("goldCost"), copy.get_original_stat("durability")], [2, 1, 3], "Copies must preserve original stats rather than snapshotting modified values")

func test_card_creation_isolated_scripts():
	var loader := CardLoader.new()
	loader.cardData.append(get_test_card_template("Goblin Kid"))
	var gob1: CardData = loader.getCardByName("Goblin Kid")
	var gob2: CardData = loader.getCardByName("Goblin Kid")
	loader.free()
	if not assert_test_not_null(gob1, "First synthetic Goblin Kid fixture should load"):
		return false
	if not assert_test_not_null(gob2, "Second synthetic Goblin Kid fixture should load"):
		return false
	gob1.cardName = "ChangedName"
	gob1.damage = 1
	if not assert_test_equal(gob2.cardName, "Goblin Kid", "Name isolation issue"):
		return false
		
	if not assert_test_equal(gob2.damage, 0, "Value isolation issue"):
		return false
	return true

func test_card_loader_recursive_synthetic_directory() -> bool:
	var root: String = "user://controller_loader_%d_%d" % [get_instance_id(), Time.get_ticks_usec()]
	var nested: String = root.path_join("Neutral")
	var card_path: String = nested.path_join("bolt.txt")
	if not assert_test_false(DirAccess.dir_exists_absolute(root), "Synthetic loader directory must be new"):
		return false
	var root_error: Error = DirAccess.make_dir_absolute(root)
	if not assert_test_equal(root_error, OK, "Synthetic loader root must be created"):
		return false
	var nested_error: Error = DirAccess.make_dir_absolute(nested)
	var wrote_file: bool = false
	if assert_test_equal(nested_error, OK, "Synthetic nested directory must be created"):
		if assert_test_false(FileAccess.file_exists(card_path), "Synthetic card must not overwrite an existing file"):
			var file: FileAccess = FileAccess.open(card_path, FileAccess.WRITE)
			if assert_test_not_null(file, "Synthetic card file must be writable"):
				wrote_file = true
				file.store_string(TestCardFixtures.DEFINITIONS["bolt"])
				assert_test_equal(file.get_error(), OK, "Synthetic card file must be written")
				file.close()
				var loader := CardLoader.new()
				var dir: DirAccess = DirAccess.open(root)
				if assert_test_not_null(dir, "Synthetic root must be readable"):
					loader._load_cards_from_directory_recursive(root, dir, false, root)
					var card: CardData = loader.getCardByName("BOLT")
					if assert_test_not_null(card, "Recursive loading must find the nested card case-insensitively"):
						assert_test_true(card.hasType(CardData.CardType.SPELL), "Loaded fixture must remain a spell")
						assert_test_equal(card.spell_effects.size(), 1, "Loaded fixture must retain its parsed effect")
					assert_test_equal(loader.cardData.size(), 1, "Recursive loading must register the card once")
					assert_test_false(FileAccess.file_exists(root.path_join("bolt.txt")), "Nested card must not be at the root")
				loader.free()
	if wrote_file:
		assert_test_equal(DirAccess.remove_absolute(card_path), OK, "Synthetic card must be removed")
	if nested_error == OK:
		assert_test_equal(DirAccess.remove_absolute(nested), OK, "Synthetic nested directory must be removed")
	assert_test_equal(DirAccess.remove_absolute(root), OK, "Synthetic root must be removed")
	return not current_test_failed

func test_punglynd_default_deck_lists_available_cards() -> bool:
	var config := DECK_COUNT_CONFIG_SCRIPT.new()
	var loaded: bool = _load_synthetic_deck_config(config, _synthetic_player_deck_definition())
	if assert_test_true(loaded, "Synthetic player deck JSON must load"):
		var builder: PlayerDeckBuildingData = config.player_deck_building_data
		assert_test_equal(builder.owned_card_names, ["Bolt", "Goblin Kid", "Punglynd Childbearer"],
			"Configured card membership and order must be preserved")
		assert_test_equal(builder.configured_card_counts,
			{"Bolt": 1, "Goblin Kid": 2, "Punglynd Childbearer": 1},
			"Configured counts must remain attached to their names")
		var built: DeckList = builder.build_deck_list()
		assert_test_equal(_card_names(built.deck_cards),
			["Bolt", "Goblin Kid", "Goblin Kid", "Punglynd Childbearer"],
			"Building must resolve test fixtures and expand counts in order")
		assert_test_equal(built.extra_deck_cards.size(), 0, "The fixture contains no legendary cards")
	config.free()
	return not current_test_failed

const DECK_COUNT_CONFIG_SCRIPT = preload("res://Shared/scripts/DeckConfig.gd")

func _synthetic_player_deck_definition() -> Dictionary:
	return {
		"name": "Punglynd",
		"limits": [
			{"color": "Red", "rarity": "Common", "count": 3},
			{"color": "Red", "rarity": "Uncommon", "count": 2},
			{"color": "Red", "rarity": "Rare", "count": 1},
			{"color": "Red", "rarity": "Mythic", "count": 1},
		],
		"cards": [
			{"card": "Bolt", "count": 1},
			{"card": "Goblin Kid", "count": 2},
			{"card": "Punglynd Childbearer", "count": 1},
		],
	}

func _write_unique_test_json(label: String, definition: Dictionary) -> String:
	var path: String = "user://controller_%s_%d_%d.json" % [label, get_instance_id(), Time.get_ticks_usec()]
	if not assert_test_false(FileAccess.file_exists(path), "Synthetic JSON must not overwrite an existing file"):
		return ""
	var file: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	if not assert_test_not_null(file, "Synthetic JSON must be writable"):
		return ""
	file.store_string(JSON.stringify(definition))
	var write_error: Error = file.get_error()
	file.close()
	if not assert_test_equal(write_error, OK, "Synthetic JSON must be written"):
		_remove_test_json(path)
		return ""
	return path

func _remove_test_json(path: String) -> void:
	assert_test_equal(DirAccess.remove_absolute(path), OK, "Synthetic JSON must be removed")
	assert_test_false(FileAccess.file_exists(path), "Synthetic JSON must not survive the test")

func _load_synthetic_deck_config(config: Node, definition: Dictionary) -> bool:
	var path: String = _write_unique_test_json("deck", definition)
	if path.is_empty():
		return false
	var loaded: bool = config.load_deck_from_file(path)
	_remove_test_json(path)
	return loaded

# Use a private loader instance, never the scene-persistent DeckConfigAL.
# The fixture exists only in user:// during this call and is removed even on rejection.
func _load_deck_count_fixture(config: Node, definition: Dictionary) -> bool:
	var path: String = "user://player_deck_count_regression.json"
	if not assert_test_false(FileAccess.file_exists(path), "Deck count fixture must not overwrite an existing file"):
		return false
	var file: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	if not assert_test_not_null(file, "Deck count fixture must be writable"):
		return false
	file.store_string(JSON.stringify(definition))
	file.close()
	var loaded: bool = config.load_deck_from_file(path)
	assert_test_equal(DirAccess.remove_absolute(path), OK, "Transient deck count fixture must be removed")
	assert_test_false(FileAccess.file_exists(path), "Deck count fixture must not survive the test")
	return loaded

func _deck_count_fixture_definition() -> Dictionary:
	return {
		"name": "Count Regression",
		"limits": [
			{"color": "Red", "rarity": "Common", "count": 1},
			{"color": "Red", "rarity": "Mythic", "count": 0}
		],
		"cards": [
			{"card": "Bolt", "count": 2},
			{"card": "Punglynd Prince", "count": 2},
			{"card": "Punglynd Elder", "count": 0}
		]
	}

func test_player_deck_config_counts_load_punglynd() -> bool:
	var config := DECK_COUNT_CONFIG_SCRIPT.new()
	var definition: Dictionary = _synthetic_player_deck_definition()
	var loaded: bool = _load_synthetic_deck_config(config, definition)
	assert_test_true(loaded, "The synthetic deck file must load through DeckConfig")
	if loaded:
		var builder: PlayerDeckBuildingData = config.player_deck_building_data
		assert_test_equal(config.current_archetype_id, "punglynd", "Loader must select the archetype")
		var names: Array[String] = []
		var expected_total: int = 0
		for entry: Dictionary in definition.get("cards", []):
			names.append(entry["card"])
			expected_total += int(entry["count"])
			assert_test_equal(builder.configured_card_counts.get(entry["card"]), int(entry["count"]), "Loader must preserve the fixture's explicit count")
		assert_test_equal(builder.owned_card_names, names, "Loader must own the configured names exactly once")
		var limits: Array[int] = []
		for rarity: CardData.Rarity in [CardData.Rarity.COMMON, CardData.Rarity.UNCOMMON, CardData.Rarity.RARE, CardData.Rarity.MYTHIC]:
			limits.append(builder.get_limit(CardData.CardColor.RED, rarity))
		assert_test_equal(limits, [3, 2, 1, 1], "Synthetic limits must load unchanged")
		var built: DeckList = builder.build_deck_list()
		assert_test_equal(built.deck_cards.size(), expected_total, "Explicit file counts, not rarity limits, define one batch")
		assert_test_equal(built.extra_deck_cards.size(), 0, "The fixture contains no legendary cards")
		for entry: Dictionary in definition.get("cards", []):
			assert_test_equal(_count_cards_by_name(built.deck_cards, entry["card"]), int(entry["count"]), "Built list must reflect the configured count: " + entry["card"])
	config.free()
	return not current_test_failed

func test_player_deck_config_counts_reject_invalid_atomically() -> bool:
	var config := DECK_COUNT_CONFIG_SCRIPT.new()
	var loaded: bool = _load_deck_count_fixture(config, _deck_count_fixture_definition())
	assert_test_true(loaded, "An existing valid configuration must be installed before rejection tests")
	if loaded:
		var previous: PlayerDeckBuildingData = config.player_deck_building_data
		previous.set_card_count_override("Bolt", 1)
		var previous_names: Array[String] = previous.owned_card_names.duplicate()
		var previous_counts: Dictionary = previous.configured_card_counts.duplicate()
		var previous_limits: Dictionary = previous.color_rarity_limits.duplicate()
		var previous_archetype: String = config.current_archetype_id
		var previous_built_count: int = previous.build_deck_list().deck_cards.size()
		var invalid_definitions: Array[Dictionary] = []
		# Negative, fractional and string counts must fail for both schema arrays.
		for invalid_count: Variant in [-1, 1.5, "2"]:
			for field: String in ["cards", "limits"]:
				var definition: Dictionary = _deck_count_fixture_definition()
				# Reject after a valid entry has already been processed, not just at index zero.
				definition[field][1]["count"] = invalid_count
				invalid_definitions.append(definition)
		for invalid_entry: Variant in ["Punglynd Prince", {"card": "Punglynd Prince"}, {"card": ""}, {"card": "Bolt", "count": 2}]:
			var definition: Dictionary = _deck_count_fixture_definition()
			definition["cards"][1] = invalid_entry
			invalid_definitions.append(definition)
		for index: int in range(invalid_definitions.size()):
			invalid_definitions[index]["name"] = "Rejected Configuration"
			# Like the existing unsupported-filter negative test, let push_error remain
			# visible. Expected: 3 invalid-limit, 6 invalid-card, 1 duplicate-name errors.
			var category: String = "invalid card entry"
			if index < 6 and index % 2 == 1:
				category = "invalid limit entry"
			elif index == 9:
				category = "empty or duplicate card name"
			print("EXPECTED NEGATIVE DIAGNOSTIC: DeckConfig: %s in 'user://player_deck_count_regression.json'" % category)
			assert_test_false(_load_deck_count_fixture(config, invalid_definitions[index]), "Malformed schema/count must be rejected: case %d" % index)
			assert_test_true(config.player_deck_building_data == previous, "Rejection must preserve the previous builder identity")
			assert_test_equal(config.current_archetype_id, previous_archetype, "Rejected file must not replace the archetype")
			assert_test_equal(previous.owned_card_names, previous_names, "Rejection must not leak partial ownership")
			assert_test_equal(previous.configured_card_counts, previous_counts, "Rejection must preserve configured counts")
			assert_test_equal(previous.color_rarity_limits, previous_limits, "Rejection must preserve limits")
			assert_test_equal(previous.get_card_count_override("Bolt"), 1, "Rejection must preserve player overrides")
			assert_test_equal(previous.build_deck_list().deck_cards.size(), previous_built_count, "Previous configuration must still build after rejection")
	config.free()
	return not current_test_failed

func test_player_deck_config_counts_limits_overrides_and_copies() -> bool:
	var config := DECK_COUNT_CONFIG_SCRIPT.new()
	var loaded: bool = _load_deck_count_fixture(config, _deck_count_fixture_definition())
	assert_test_true(loaded, "Integer-valued JSON counts, including zero, must load")
	if loaded:
		var builder: PlayerDeckBuildingData = config.player_deck_building_data
		assert_test_equal(builder.get_max_copies_for_card("Bolt"), 1, "Bolt still has maximum one")
		assert_test_equal(builder.get_max_copies_for_card("Punglynd Prince"), 0, "Prince still has maximum zero")
		assert_test_true(builder.owns_card("Punglynd Elder"), "Configured zero must retain ownership")
		var built: DeckList = builder.build_deck_list()
		assert_test_equal(_count_cards_by_name(built.deck_cards, "Bolt"), 2, "Configured two must ignore maximum one")
		assert_test_equal(_count_cards_by_name(built.extra_deck_cards, "Punglynd Prince"), 2, "Legendary configured two must ignore maximum zero")
		assert_test_equal(_count_cards_by_name(built.deck_cards, "Punglynd Elder"), 0, "Configured zero must ignore positive limits")
		assert_test_equal([built.deck_cards.size(), built.extra_deck_cards.size()], [2, 2], "Legendary routing must not duplicate into the main deck")
		var rebuilt: DeckList = builder.build_deck_list()
		if built.deck_cards.size() == 2 and built.extra_deck_cards.size() == 2 and rebuilt.deck_cards.size() == 2 and rebuilt.extra_deck_cards.size() == 2:
			for copies: Array[CardData] in [built.deck_cards, built.extra_deck_cards]:
				assert_test_true(copies[0] != copies[1], "Each configured copy must have independent CardData")
				var original_name: String = copies[1].cardName
				copies[0].cardName = "Mutated configured copy"
				copies[0].damage = 7
				copies[0].colors.clear()
				assert_test_equal(copies[1].cardName, original_name, "Name mutation must not leak to a sibling")
				assert_test_equal(copies[1].damage, 0, "Damage mutation must not leak to a sibling")
				assert_test_equal(copies[1].colors, [CardData.CardColor.RED], "Mutable color arrays must be isolated")
			assert_test_true(built.deck_cards[0] != rebuilt.deck_cards[0] and built.extra_deck_cards[0] != rebuilt.extra_deck_cards[0], "Separate builds must create independent cards")
			assert_test_equal(rebuilt.deck_cards[0].cardName, "Bolt", "Mutations must not leak across builds")
			assert_test_equal(rebuilt.extra_deck_cards[0].cardName, "Punglynd Prince", "Extra-deck mutations must not leak across builds")
			var loader_templates: Array[CardData] = CardLoaderAL.cardData.filter(
				func(card: CardData) -> bool: return card.cardName == "Bolt")
			if assert_test_equal(loader_templates.size(), 1, "The fixture loader must contain one Bolt template"):
				assert_test_equal(loader_templates[0].colors, [CardData.CardColor.RED], "Building/mutating copies must not alter the loader template")
		builder.set_card_count_override("Bolt", 1)
		assert_test_equal(builder.get_card_count_override("Bolt"), 1, "Override equal to maximum must not be erased when configured default is two")
		assert_test_equal(_count_cards_by_name(builder.build_deck_list().deck_cards, "Bolt"), 1, "User override one must not silently revert to two")
		builder.set_card_count_override("Bolt", 99)
		assert_test_equal(builder.get_card_copy_count("Bolt"), 1, "User overrides still clamp to the existing maximum")
		builder.set_card_count_override("Bolt", 0)
		assert_test_equal(builder.build_deck_list().deck_cards.size(), 0, "Explicit override zero must omit the card")
		builder.set_card_count_override("Bolt", -1)
		assert_test_equal(builder.get_card_count_override("Bolt"), -1, "Reset must remove the stored override")
		assert_test_equal(builder.get_card_copy_count("Bolt"), 2, "Reset must restore configured two, not maximum one")
		builder.set_limit(CardData.CardColor.RED, CardData.Rarity.COMMON, 3)
		assert_test_equal(builder.get_card_copy_count("Bolt"), 2, "In-run limit changes must not rewrite configured defaults")
		builder.set_card_count_override("Bolt", 2)
		assert_test_equal(builder.get_card_count_override("Bolt"), -1, "Override equal to configured default needs no stored entry")
		builder.set_card_count_override("Bolt", 1)
		builder.remove_owned_card("Bolt")
		assert_test_false(builder.owns_card("Bolt"), "Removal must clear ownership")
		assert_test_false(builder.configured_card_counts.has("Bolt"), "Removal must clear configured defaults")
		assert_test_equal(builder.get_card_count_override("Bolt"), -1, "Removal must clear overrides")
		assert_test_equal(builder.build_deck_list().deck_cards.size(), 0, "Removed cards must not appear in builds")
		builder.add_owned_card("Bolt")
		assert_test_equal(builder.get_card_copy_count("Bolt"), 3, "Legacy/in-run ownership without configuration must fall back to current limits")
		assert_test_equal(builder.build_deck_list().deck_cards.size(), 3, "Legacy fallback must still build limit-derived copies")
	config.free()
	return not current_test_failed

func test_player_deck_config_counts_coordinator_initial_and_refill() -> bool:
	var config := DECK_COUNT_CONFIG_SCRIPT.new()
	var definition: Dictionary = _synthetic_player_deck_definition()
	# Exercise the file loader and builder with two of each fixture.
	for entry: Dictionary in definition.get("cards", []):
		entry["count"] = 2
	var loaded: bool = _load_synthetic_deck_config(config, definition)
	assert_test_true(loaded, "Coordinator regression must load explicit count-two configuration")
	if loaded:
		var builder: PlayerDeckBuildingData = config.player_deck_building_data
		# Also exercise the legendary fixture's extra-deck one-batch behavior.
		builder.add_configured_card("Punglynd Prince", 2)
		var runtime: MatchRuntime = MatchRuntime.new(_RuntimePresentation.new())
		runtime.game_data.playerDeckList = builder.build_deck_list()
		var batch_size: int = runtime.game_data.playerDeckList.deck_cards.size()
		assert_test_equal(batch_size, (builder.owned_card_names.size() - 1) * 2, "Built batch must contain exactly configured two per nonlegendary")
		runtime.decks.populate()
		var main: Array[CardData] = runtime.game_data.get_cards_in_zone(GameZone.e.DECK_PLAYER)
		var extra: Array[CardData] = runtime.game_data.get_cards_in_zone(GameZone.e.EXTRA_DECK_PLAYER)
		assert_test_equal(main.size(), batch_size * 2, "Initial population must create two configured batches")
		assert_test_equal(extra.size(), 2, "Legendary initial population remains one batch of two")
		for card_name: String in builder.owned_card_names:
			if card_name != "Punglynd Prince":
				assert_test_equal(_count_cards_by_name(main, card_name), 4, "Initial actual player deck must have four: " + card_name)
		var identities: Dictionary = {}
		for card: CardData in main + extra:
			assert_test_false(identities.has(card.get_instance_id()), "Every populated card must be independent")
			identities[card.get_instance_id()] = true
			assert_test_true(card.playerOwned and card.playerControlled, "Coordinator must use real player-owned card creation")
			assert_test_false(card in runtime.game_data.playerDeckList.deck_cards or card in runtime.game_data.playerDeckList.extra_deck_cards, "Populated cards must not reuse built-list templates")
		runtime.decks.refill_at_end_of_turn()
		assert_test_equal(main.size(), batch_size * 2, "Above the one-batch threshold there must be no refill")
		# Move two of each through the real movement path so the threshold is exact
		# and per-name refill quantities do not depend on shuffled order.
		for card_name: String in builder.owned_card_names:
			if card_name == "Punglynd Prince":
				continue
			var moved: int = 0
			for card: CardData in main.duplicate():
				if card.cardName == card_name and moved < 2:
					assert_test_true(await runtime.execute_move_card(card, GameZone.e.HAND_PLAYER), "Deck depletion must use real zone movement")
					moved += 1
		assert_test_equal(main.size(), batch_size, "Exactly one configured batch must remain before refill")
		runtime.decks.refill_at_end_of_turn()
		assert_test_equal(main.size(), batch_size * 2, "Threshold refill must add exactly one configured batch")
		for card_name: String in builder.owned_card_names:
			if card_name != "Punglynd Prince":
				assert_test_equal(_count_cards_by_name(main, card_name), 4, "Refill adds configured two to remaining two: " + card_name)
		assert_test_equal(extra.size(), 2, "Main-deck refills must not replenish the legendary extra deck")
		await runtime.drawCard(batch_size * 2, true)
		assert_test_equal(main.size(), 0, "Normal draws must deplete the actual deck")
		runtime.decks.refill_at_end_of_turn()
		assert_test_equal(main.size(), batch_size, "Empty-deck refill must add only one batch, not initial two batches")
		for card_name: String in builder.owned_card_names:
			if card_name != "Punglynd Prince":
				assert_test_equal(_count_cards_by_name(main, card_name), 2, "Each refill must add configured two: " + card_name)
		assert_test_equal(extra.size(), 2, "Repeated refills preserve the existing legendary quantity")
		runtime.shutdown()
	config.free()
	return not current_test_failed



func test_combat_location_independence():
	"""Test that attacking one combat location doesn't affect another location's state"""
	# Setup: Create two simple goblin cards
	var goblin1: CardData = createCardFromName("goblin", GameZone.e.HAND_PLAYER)
	var goblin2: CardData = createCardFromName("goblin", GameZone.e.HAND_PLAYER)
	
	# Get two different combat zones
	var combat_zone_1 = game.game_view.combat_zones[0] as CombatZone
	var combat_zone_2 = game.game_view.combat_zones[1] as CombatZone
	if not assert_test(combat_zone_1 != combat_zone_2, "Should have different combat zones"):
		return false
	
	# Play goblin1 to first combat location
	await game.tryPlayCard(goblin1, GameZone.e.COMBAT_PLAYER_1)
	
	# Play goblin2 to second combat location
	await game.tryPlayCard(goblin2, GameZone.e.COMBAT_PLAYER_2)
	
	# Cards land in their location's Camp by default - manually move each into its combat grid
	await game.tryMoveCard(goblin1, combat_zone_1)
	await game.tryMoveCard(goblin2, combat_zone_2)
	
	# Verify both cards are assigned to their respective combat zones (DATA LAYER)
	var goblin1_zone = game.game_data.get_card_zone(goblin1)
	var goblin2_zone = game.game_data.get_card_zone(goblin2)
	
	if not assert_test_equal(goblin1_zone, GameZone.e.COMBAT_PLAYER_1, "Goblin1 should be in combat zone 1"):
		return false
	if not assert_test_equal(goblin2_zone, GameZone.e.COMBAT_PLAYER_2, "Goblin2 should be in combat zone 2"):
		return false
	
	# Verify cards are at index 0 in their respective zones (first card added)
	var goblin1_index = game.game_data.get_card_combat_index(goblin1)
	var goblin2_index = game.game_data.get_card_combat_index(goblin2)
	if not assert_test_equal(goblin1_index, 0, "Goblin1 should be at index 0"):
		return false
	if not assert_test_equal(goblin2_index, 0, "Goblin2 should be at index 0"):
		return false
	
	# Check initial state - both combats should be unresolved
	if not assert_test_false(combat_zone_1.location_data.isCombatResolved.value, "Combat zone 1 should initially be unresolved"):
		return false
	if not assert_test_false(combat_zone_2.location_data.isCombatResolved.value, "Combat zone 2 should initially be unresolved"):
		return false
	
	# Store initial combat zone data for comparison
	var initial_zone_2_data = combat_zone_2.location_data
	var initial_opponent_life: int = initial_zone_2_data.opponent_life.value
	
	# Click the first combat zone's button to resolve it
	await clickCombatButton(combat_zone_1)
	
	# Verify only the first combat zone was resolved (DATA LAYER)
	if not assert_test_true(combat_zone_1.location_data.isCombatResolved.value, "Combat zone 1 should be resolved after clicking its button"):
		return false
	if not assert_test_false(combat_zone_2.location_data.isCombatResolved.value, "Combat zone 2 should remain unresolved"):
		return false
	
	# Verify that the second combat zone's data in GameData hasn't changed
	var final_zone_2_data = combat_zone_2.location_data
	if not assert_test_equal(final_zone_2_data.opponent_life.value, initial_opponent_life,
		"Second combat zone's opponent life should not have changed"):
		return false

func test_giant_vs_one_small() -> bool:
	"""Test that a Giant creature (combat size 2) resolves normally in a simple 1v1 fight"""
	print("=== Testing Giant vs One Small Creature ===")

	var giant_tpl = CardData.new()
	giant_tpl.cardName = "Test Giant"
	giant_tpl.addType(CardData.CardType.CREATURE)
	giant_tpl._power = 3
	giant_tpl._toughness = 3
	giant_tpl.add_keyword("Giant")
	var giant = game.createCardData(giant_tpl, GameZone.e.COMBAT_PLAYER_1, true)

	var small_tpl = CardData.new()
	small_tpl.cardName = "Test Small"
	small_tpl.addType(CardData.CardType.CREATURE)
	small_tpl._power = 2
	small_tpl._toughness = 2
	var small = game.createCardData(small_tpl, GameZone.e.COMBAT_OPPONENT_1, false)

	await game.resolve_combat_for_zone(GameZone.e.COMBAT_PLAYER_1)

	if not assert_test_equal(giant.getDamage(), 2, "Giant should take damage equal to the small creature's power"):
		return false
	if not assert_test_equal(small.getDamage(), 3, "Small creature should take damage equal to the Giant's power"):
		return false
	print("  ✅ Giant and small creature exchanged damage normally in 1v1 combat")
	return true

func test_giant_vs_two_small() -> bool:
	"""Test that a Giant occupying both combat columns takes a separate strike from each overlapping opponent"""
	print("=== Testing Giant vs Two Small Creatures ===")

	var giant_tpl = CardData.new()
	giant_tpl.cardName = "Test Giant"
	giant_tpl.addType(CardData.CardType.CREATURE)
	giant_tpl._power = 99
	giant_tpl._toughness = 99
	giant_tpl.add_keyword("Giant")
	var giant = game.createCardData(giant_tpl, GameZone.e.COMBAT_PLAYER_1, true)

	var small_a_tpl = CardData.new()
	small_a_tpl.cardName = "Test Small A"
	small_a_tpl.addType(CardData.CardType.CREATURE)
	small_a_tpl._power = 2
	small_a_tpl._toughness = 2
	var small_a = game.createCardData(small_a_tpl, GameZone.e.COMBAT_OPPONENT_1, false)

	var small_b_tpl = CardData.new()
	small_b_tpl.cardName = "Test Small B"
	small_b_tpl.addType(CardData.CardType.CREATURE)
	small_b_tpl._power = 3
	small_b_tpl._toughness = 3
	var small_b = game.createCardData(small_b_tpl, GameZone.e.COMBAT_OPPONENT_1, false)

	await game.resolve_combat_for_zone(GameZone.e.COMBAT_PLAYER_1)

	if not assert_test_equal(giant.getDamage(), 5, "Giant should take the sum of both opponents' power (2+3)"):
		return false
	print("  ✅ Giant received two separate strikes totaling 5 damage")

	var graveyard_opponent = game.game_data.get_cards_in_zone(GameZone.e.GRAVEYARD_OPPONENT)
	if not assert_test_true(graveyard_opponent.has(small_a), "Small A should have died from the Giant's 99 power"):
		return false
	if not assert_test_true(graveyard_opponent.has(small_b), "Small B should have died from the Giant's 99 power"):
		return false
	print("  ✅ Both small creatures died individually from the Giant's strike")
	return true

func test_giant_vs_giant_and_small() -> bool:
	"""Test cross-column overlap between a Giant+Small lineup on each side"""
	print("=== Testing Giant+Small vs Small+Giant ===")

	# Player: [Giant (5), Small (2)] -> Giant occupies columns 0-1, Small occupies column 2
	var player_giant_tpl = CardData.new()
	player_giant_tpl.cardName = "Test Player Giant"
	player_giant_tpl.addType(CardData.CardType.CREATURE)
	player_giant_tpl._power = 5
	player_giant_tpl._toughness = 5
	player_giant_tpl.add_keyword("Giant")
	var player_giant = game.createCardData(player_giant_tpl, GameZone.e.COMBAT_PLAYER_1, true)

	var player_small_tpl = CardData.new()
	player_small_tpl.cardName = "Test Player Small"
	player_small_tpl.addType(CardData.CardType.CREATURE)
	player_small_tpl._power = 2
	player_small_tpl._toughness = 2
	var player_small = game.createCardData(player_small_tpl, GameZone.e.COMBAT_PLAYER_1, true)

	# Opponent: [Small (3), Giant (4)] -> Small occupies column 0, Giant occupies columns 1-2
	var opponent_small_tpl = CardData.new()
	opponent_small_tpl.cardName = "Test Opponent Small"
	opponent_small_tpl.addType(CardData.CardType.CREATURE)
	opponent_small_tpl._power = 3
	opponent_small_tpl._toughness = 3
	var opponent_small = game.createCardData(opponent_small_tpl, GameZone.e.COMBAT_OPPONENT_1, false)

	var opponent_giant_tpl = CardData.new()
	opponent_giant_tpl.cardName = "Test Opponent Giant"
	opponent_giant_tpl.addType(CardData.CardType.CREATURE)
	opponent_giant_tpl._power = 4
	opponent_giant_tpl._toughness = 4
	opponent_giant_tpl.add_keyword("Giant")
	var opponent_giant = game.createCardData(opponent_giant_tpl, GameZone.e.COMBAT_OPPONENT_1, false)

	await game.resolve_combat_for_zone(GameZone.e.COMBAT_PLAYER_1)

	if not assert_test_equal(player_giant.getDamage(), 7, "Player Giant should be struck by both the opposing Small and Giant (3+4)"):
		return false
	if not assert_test_equal(opponent_giant.getDamage(), 7, "Opponent Giant should be struck by both the Player Giant and Small (5+2)"):
		return false
	if not assert_test_equal(player_small.getDamage(), 4, "Player Small should only overlap the Opponent Giant's column"):
		return false
	if not assert_test_equal(opponent_small.getDamage(), 5, "Opponent Small should only overlap the Player Giant's column"):
		return false
	print("  ✅ All column overlaps matched expected damage totals")
	return true

func test_cast_discount_requires_empty_location() -> bool:
	"""Test that a CastDiscount-cost card is unaffordable at an occupied location but
	affordable (with the discount applied) at an empty one."""
	print("=== Testing CastDiscount at Occupied vs Empty Location ===")

	# Step 1: Create a card in hand with a CastDiscount additional cost (costs 2, discount -1)
	var discount_tpl = CardData.new()
	discount_tpl.cardName = "Test Discount Creature"
	discount_tpl.addType(CardData.CardType.CREATURE)
	discount_tpl.goldCost = 2
	discount_tpl._power = 1
	discount_tpl._toughness = 1
	discount_tpl.additionalCosts.append({"cost_type": "CastDiscount", "amount": 1})
	var discount_card = game.createCardData(discount_tpl, GameZone.e.HAND_PLAYER, true)

	# Step 2: Create an occupant creature in location 1's player Camp (cards land in Camp by
	# default now, so that's what CastDiscount checks for emptiness)
	var occupant_tpl = CardData.new()
	occupant_tpl.cardName = "Test Occupant"
	occupant_tpl.addType(CardData.CardType.CREATURE)
	occupant_tpl._power = 1
	occupant_tpl._toughness = 1
	game.createCardData(occupant_tpl, GameZone.e.LOCATION_1_PLAYER_CAMP, true)

	# Step 3: Set player gold to 1 - not enough for the base cost of 2, only enough with the discount
	setPlayerGold(1)

	# Step 4: Try to play at the occupied location - should fail (cost stays 2, can't afford)
	await game.tryPlayCard(discount_card, GameZone.e.COMBAT_PLAYER_1)

	if not assert_test_equal(game.game_data.get_card_zone(discount_card), GameZone.e.HAND_PLAYER,
			"Card should remain in hand when played to an occupied location (no discount, unaffordable)"):
		return false
	if not assert_test_equal(game.game_data.get_cards_in_zone(GameZone.e.LOCATION_1_PLAYER_CAMP).size(), 1,
			"Occupied Camp should still only have the occupant creature"):
		return false
	if not assert_test_equal(game.game_data.player_gold.getValue(), 1,
			"Gold should be unchanged after the failed play attempt"):
		return false
	print("  ✅ Card correctly failed to play at the occupied location")

	# Step 5: Try to play at an empty location - discount should apply, making it affordable
	await game.tryPlayCard(discount_card, GameZone.e.COMBAT_PLAYER_2)

	if not assert_test_equal(game.game_data.get_card_zone(discount_card), GameZone.e.LOCATION_2_PLAYER_CAMP,
			"Card should be played to the empty location's Camp with the discount applied"):
		return false
	if not assert_test_equal(game.game_data.player_gold.getValue(), 0,
			"Gold should be spent (1 gold after the CastDiscount reduces cost from 2 to 1)"):
		return false
	print("  ✅ Card successfully played at the empty location with the discount applied")

	print("✅ CastDiscount location test passed!")
	return true

func test_pointholder_discount_counts_friendly_creatures_across_location() -> bool:
	setPlayerGold(0)
	var card: CardData = createCardFromName("Punglynd Pointholder", GameZone.e.HAND_PLAYER)
	var camp: GameZone.e = GameZone.e.LOCATION_3_PLAYER_CAMP
	var frontline: GameZone.e = GameZone.e.COMBAT_PLAYER_3
	createCardFromName("Goblin", GameZone.e.LOCATION_1_PLAYER_CAMP)
	createCardFromName("Goblin", GameZone.e.LOCATION_3_OPPONENT_CAMP, false)
	for destination: GameZone.e in [camp, frontline]:
		if not assert_test_equal(game.runtime.payment.calculateActualCost(card, [], destination), 0, "Other locations and opposing creatures must not prevent the discount"):
			return false
	var friendly: CardData = createCardFromName("Goblin", camp)
	for occupied: GameZone.e in [camp, frontline]:
		await game.execute_move_card(friendly, occupied)
		for destination: GameZone.e in [camp, frontline]:
			if not assert_test_equal(game.runtime.payment.calculateActualCost(card, [], destination), 1, "Friendly creatures in either Camp or frontline must prevent the discount"):
				return false
			if not assert_test_false(game.runtime.payment.canPayCard(card, destination), "An occupied location must remain unaffordable at zero gold"):
				return false
	return true

func test_cast_discount_applies_even_with_full_gold() -> bool:
	"""Test that CastDiscount still reduces the cost at an empty location even when the
	player could otherwise afford the full price - only the discounted amount should be spent."""
	print("=== Testing CastDiscount Applies Even With Enough Gold For Full Cost ===")

	# Card costs 2, with a CastDiscount of 1 (discounted cost = 1)
	var discount_tpl = CardData.new()
	discount_tpl.cardName = "Test Discount Creature"
	discount_tpl.addType(CardData.CardType.CREATURE)
	discount_tpl.goldCost = 2
	discount_tpl._power = 1
	discount_tpl._toughness = 1
	discount_tpl.additionalCosts.append({"cost_type": "CastDiscount", "amount": 1})
	var discount_card = game.createCardData(discount_tpl, GameZone.e.HAND_PLAYER, true)

	# Enough gold to pay the full cost of 2, to make sure the discount isn't skipped just because it's affordable
	setPlayerGold(2)

	await game.tryPlayCard(discount_card, GameZone.e.COMBAT_PLAYER_1)

	if not assert_test_equal(game.game_data.get_card_zone(discount_card), GameZone.e.LOCATION_1_PLAYER_CAMP,
			"Card should be played to the empty location's Camp"):
		return false
	if not assert_test_equal(game.game_data.player_gold.getValue(), 1,
			"Only the discounted cost (1) should be spent, leaving 1 gold, even though 2 was affordable"):
		return false
	print("  ✅ Discount was correctly applied instead of paying the full cost")

	print("✅ CastDiscount full-gold test passed!")
	return true

func test_camp_to_combat_flow() -> bool:
	"""Test the full Camp/Combat flow: play a card into Camp, start combat (opponent Camp
	creature auto-moves in), manually move the player's creature into combat, then resolve
	and verify damage/death."""
	print("=== Testing Camp -> Combat -> Resolve Flow ===")

	var combat_zone = game.game_view.get_combat_zones()[0]

	# Step 1: Play a creature from hand - it should land in the location's player Camp
	var player_tpl = CardData.new()
	player_tpl.cardName = "Test Camp Attacker"
	player_tpl.addType(CardData.CardType.CREATURE)
	player_tpl.goldCost = 0
	player_tpl._power = 5
	player_tpl._toughness = 5
	var player_card = game.createCardData(player_tpl, GameZone.e.HAND_PLAYER, true)

	await game.tryPlayCard(player_card, GameZone.e.COMBAT_PLAYER_1)

	if not assert_test_equal(game.game_data.get_card_zone(player_card), GameZone.e.LOCATION_1_PLAYER_CAMP,
			"Played card should land in the location's player Camp, not directly in combat"):
		return false
	print("  ✅ Player creature landed in Location 1's Camp")

	# Step 2: Create an opponent creature directly in that location's opponent Camp
	var opponent_tpl = CardData.new()
	opponent_tpl.cardName = "Test Camp Defender"
	opponent_tpl.addType(CardData.CardType.CREATURE)
	opponent_tpl._power = 2
	opponent_tpl._toughness = 2
	var opponent_card = game.createCardData(opponent_tpl, GameZone.e.LOCATION_1_OPPONENT_CAMP, false)

	# Step 3: Start combat (first click) - the opponent's Camp creature should move into the fight
	game._on_left_click(combat_zone.resolve_fight_button)
	var cld = combat_zone.location_data
	var start_counter = 10
	while start_counter > 0 && cld.isCombatStarted == false:
		await test_runner.get_tree().process_frame
		start_counter -= 1

	if not assert_test_true(cld.isCombatStarted, "Combat should be marked as started after the first click"):
		return false
	if not assert_test_equal(game.game_data.get_card_zone(opponent_card), GameZone.e.COMBAT_OPPONENT_1,
			"Opponent's Camp creature should have moved into the active combat grid"):
		return false
	if not assert_test_equal(game.game_data.get_cards_in_zone(GameZone.e.LOCATION_1_OPPONENT_CAMP).size(), 0,
			"Opponent Camp should be empty after starting combat"):
		return false
	print("  ✅ Opponent creature moved from Camp into combat")

	# Step 4: Manually move the player's creature from Camp into combat
	await game.tryMoveCard(player_card, combat_zone)

	if not assert_test_equal(game.game_data.get_card_zone(player_card), GameZone.e.COMBAT_PLAYER_1,
			"Player creature should have moved from Camp into the active combat grid"):
		return false
	print("  ✅ Player creature manually moved from Camp into combat")

	# Step 5: Resolve combat (second click)
	game._on_left_click(combat_zone.resolve_fight_button)
	var resolve_counter = 10
	while resolve_counter > 0 && cld.isCombatResolved.value == false:
		await test_runner.get_tree().process_frame
		resolve_counter -= 1

	if not assert_test_true(cld.isCombatResolved.value, "Combat should be resolved after the second click"):
		return false

	# Step 6: Verify damage was dealt and the weaker creature died
	var graveyard_opponent = game.game_data.get_cards_in_zone(GameZone.e.GRAVEYARD_OPPONENT)
	if not assert_test_true(graveyard_opponent.has(opponent_card), "Opponent creature should have died (5 damage >= 2 power)"):
		return false
	if not assert_test_equal(player_card.getDamage(), 2, "Player creature should have taken 2 damage from the opponent"):
		return false
	print("  ✅ Combat resolved: opponent creature died, player creature took damage")

	# Step 7: Verify the player's surviving creature returned to its Camp after combat
	if not assert_test_equal(game.game_data.get_card_zone(player_card), GameZone.e.LOCATION_1_PLAYER_CAMP,
			"Surviving player creature should return to its Camp after combat resolves"):
		return false
	print("  ✅ Surviving player creature returned to Camp")

	print("✅ Camp -> Combat -> Resolve flow test passed!")
	return true

func test_bolt_spell_with_valid_target():
	"""Test casting Bolt spell with a legal target - bolt and target should end up in graveyard"""
	# Setup: Create Bolt spell and a target creature
	var bolt_card: CardData = createCardFromName("Bolt", GameZone.e.HAND_PLAYER)
	var target_creature: CardData = createCardFromName("goblin", GameZone.e.LOCATION_1_PLAYER_CAMP)
	
	setPlayerGold(99)
	
	# Prepare selection data with the target creature
	var selections = MatchSelections.CardPlaySelections.new()
	selections.add_spell_target(target_creature)
	
	# Cast Bolt targeting the creature
	await game.tryPlayCard(bolt_card, GameZone.e.LOCATION_1_PLAYER_CAMP, selections)
	
	# Verify final state: both bolt and target should be in graveyard
	if not assertCardExists("Bolt", "graveyard"):
		return false
	if not assertCardExists("Goblin", "graveyard"):
		return false
	if not assertCardCount(0, "play"):  # No creatures left in play
		return false
	if not assertCardCount(0, "hand"):  # No cards left in hand
		return false

func test_bolt_spell_cancelled_with_target():
	"""Test casting Bolt with target selected but then cancelled - spell should return to hand, creature should stay in play"""
	# Setup: Create Bolt spell and a target creature
	var bolt_card = createCardFromName("Bolt", GameZone.e.HAND_PLAYER)
	var target_creature = createCardFromName("goblin", GameZone.e.LOCATION_1_PLAYER_CAMP)
	
	setPlayerGold(99)
	
	# Prepare selection data showing cancellation
	var selections = MatchSelections.CardPlaySelections.new()
	selections.add_spell_target(target_creature)
	selections.cancelled = true
	
	# Find Bolt in hand data
	var bolt_card_data = null
	for card_data in game.game_data.get_cards_in_zone(GameZone.e.HAND_PLAYER):
		if card_data.cardName == "Bolt":
			bolt_card_data = card_data
			break
	
	if not assert_test_not_null(bolt_card_data, "Bolt should be in hand before casting"):
		return false
	
	# Attempt to cast Bolt but cancel
	await game.tryPlayCard(bolt_card, GameZone.e.LOCATION_1_PLAYER_CAMP, selections)
	
	# Wait a frame for any reparenting to complete
	await test_runner.get_tree().process_frame
	
	# Check what cards are actually in hand (data layer)
	for card_data in game.game_data.get_cards_in_zone(GameZone.e.HAND_PLAYER):
		print("  - ", card_data.cardName)
	
	# Verify final state: bolt should be back in hand, creature should still be in play
	if not assertCardExists("Bolt", "hand"):
		return false
	if not assertCardExists("Goblin", "play"):
		return false
	if not assertCardCount(1, "play"):  # Creature still in play
		return false
	if not assertCardCount(1, "hand"):  # Bolt back in hand
		return false
	if not assertCardCount(0, "graveyard"):  # Nothing in graveyard
		return false
	
	return true

func test_bolt_spell_empty_board():
	"""Test casting Bolt on empty board - spell should be returned to hand"""
	# Setup: Create Bolt spell only, no target creatures
	var bolt_card = createCardFromName("Bolt", GameZone.e.HAND_PLAYER)
	setPlayerGold(99)
	
	# Attempt to cast Bolt with no targets available
	await game.tryPlayCard(bolt_card, GameZone.e.LOCATION_1_PLAYER_CAMP)
	
	# Verify final state: bolt should be back in hand since no valid targets
	if not assertCardExists("Bolt", "hand"):
		return false
	if not assertCardCount(0, "play"):  # Board still empty
		return false
	if not assertCardCount(1, "hand"):  # Bolt back in hand
		return false
	if not assertCardCount(0, "graveyard"):  # Nothing in graveyard
		return false

func test_deck_card_player_control():
	"""Test that cards drawn from deck have correct player control"""
	# Add a card to player deck
	var test_card_data = get_test_card_template("Goblin")
	addCardToDeck(test_card_data, true)  # Add to player deck
	
	# Get initial hand count
	var initial_hand_count = game.game_data.get_cards_in_zone(GameZone.e.HAND_PLAYER).size()
	
	# Draw one card from player deck
	await game.drawCard(1, true)
	
	# Verify hand increased by one
	if not assertCardCount(initial_hand_count + 1, "hand"):
		return false
	
	# Get the newly drawn card data (last card in hand data)
	var drawn_card_data = game.game_data.get_cards_in_zone(GameZone.e.HAND_PLAYER)[-1]
	if not assert_test_not_null(drawn_card_data, "Should have drawn a card"):
		return false
	
	# Verify the card is player controlled
	if not assert_test_true(drawn_card_data.playerControlled, "Drawn card should be player controlled"):
		return false
	
	# Verify the card is player owned
	if not assert_test_true(drawn_card_data.playerOwned, "Drawn card should be player owned"):
		return false
	
	return true

func test_deck_card_opponent_control():
	"""Test that cards drawn from opponent deck have correct opponent control"""
	# Add a card to opponent deck
	var test_card_data = get_test_card_template("Goblin")
	addCardToDeck(test_card_data, false)  # Add to opponent deck
	
	# Get initial opponent hand count
	var initial_hand_count = game.game_data.get_cards_in_zone(GameZone.e.HAND_COMMANDER).size()
	
	# Draw one card from opponent deck
	await game.drawCard(1, false)
	
	# Verify opponent hand increased by one
	var actual_hand_count = game.game_data.get_cards_in_zone(GameZone.e.HAND_COMMANDER).size()
	if not assert_test_equal(actual_hand_count, initial_hand_count + 1, "Opponent hand should increase by one"):
		return false
	
	# Get the newly drawn card data (last card in opponent hand data)
	var drawn_card_data = game.game_data.get_cards_in_zone(GameZone.e.HAND_COMMANDER)[-1]
	if not assert_test_not_null(drawn_card_data, "Should have drawn a card to opponent hand"):
		return false
	
	# Verify the card is NOT player controlled
	if not assert_test_false(drawn_card_data.playerControlled, "Drawn card should NOT be player controlled"):
		return false
	
	# Verify the card is NOT player owned
	if not assert_test_false(drawn_card_data.playerOwned, "Drawn card should NOT be player owned"):
		return false
	
	return true

func test_player_card_payment():
	"""Test that player controlled cards use player gold for payment"""
	# Add a card to player deck and draw it
	var test_card_data = get_test_card_template("Goblin Pair")  # Costs 1 gold
	addCardToDeck(test_card_data, true)
	
	# Set initial gold
	setPlayerGold(3)
	var initial_gold = game.game_data.player_gold.getValue()
	
	# Draw the card
	await game.drawCard(1, true)
	
	# Get the drawn card data (last card in hand)
	var drawn_card_data = game.game_data.get_cards_in_zone(GameZone.e.HAND_PLAYER)[-1]
	if not assert_test_not_null(drawn_card_data, "Should have drawn a card"):
		return false
	
	# Verify the card is player controlled before playing
	if not assert_test_true(drawn_card_data.playerControlled, "Drawn card should be player controlled"):
		return false
	
	# Play the card using data layer (no view dependency)
	var play_success = await play_card_from_data(drawn_card_data, GameZone.e.HAND_PLAYER, true)
	if not assert_test_true(play_success, "Should successfully play the card"):
		return false
	
	# Verify gold was deducted from player gold
	var final_gold = game.game_data.player_gold.getValue()
	var expected_gold = initial_gold - drawn_card_data.goldCost
	if not assert_test_equal(final_gold, expected_gold, "Player gold should decrease by card cost"):
		return false
	
	return true

func test_deck_draw_order():
	"""Test that cards are drawn from the top of the deck (index 0) in correct order"""
	# Clear deck first to ensure clean test
	game.game_data.get_cards_in_zone(GameZone.e.DECK_PLAYER).clear()
	
	# Add three different cards to deck in specific order
	var card1_data = get_test_card_template("Goblin")
	var card2_data = get_test_card_template("Goblin Pair")
	var card3_data = get_test_card_template("Bolt")
	
	# Add cards to deck using helper method - card1 should be at index 0 (top), card3 at index 2 (bottom)
	addCardToDeck(card1_data, true)  # Index 0 - should be drawn first
	addCardToDeck(card2_data, true)  # Index 1 - should be drawn second
	addCardToDeck(card3_data, true)  # Index 2 - should be drawn third
	
	# Verify deck has 3 cards
	if not assert_test_equal(game.game_data.get_cards_in_zone(GameZone.e.DECK_PLAYER).size(), 3, "Deck should have 3 cards"):
		return false
	
	# Verify the top card (index 0) is Goblin
	if not assert_test_equal(game.game_data.get_cards_in_zone(GameZone.e.DECK_PLAYER)[0].cardName, "goblin", "Top card should be Goblin"):
		return false
	
	# Draw one card
	var initial_hand_count = game.game_data.get_cards_in_zone(GameZone.e.HAND_PLAYER).size()
	await game.drawCard(1, true)
	
	# Verify hand increased by one
	if not assert_test_equal(game.game_data.get_cards_in_zone(GameZone.e.HAND_PLAYER).size(), initial_hand_count + 1, "Hand should increase by 1"):
		return false
	
	# Get the drawn card data (last card in hand data)
	var drawn_card_data = game.game_data.get_cards_in_zone(GameZone.e.HAND_PLAYER)[-1]
	if not assert_test_not_null(drawn_card_data, "Should have drawn a card"):
		return false
		
	if not assert_test_true(drawn_card_data.playerControlled, "Card should be player controlled"):
		return false
	
	# Verify the drawn card is the Goblin (was at index 0)
	if not assert_test_equal(drawn_card_data.cardName, "goblin", "Drawn card should be Goblin (from top of deck)"):
		return false
	
	# Verify the new top card (index 0) is now Goblin Pair (was index 1)
	if not assert_test_equal(game.game_data.get_cards_in_zone(GameZone.e.DECK_PLAYER)[0].cardName, "Goblin pair", "New top card should be Goblin Pair"):
		return false
	
	# Verify the remaining bottom card (index 1) is Bolt (was index 2)
	if not assert_test_equal(game.game_data.get_cards_in_zone(GameZone.e.DECK_PLAYER)[1].cardName, "Bolt", "Bottom card should be Bolt"):
		return false
	
	return true

func test_replace_mechanism() -> bool:
	"""Test Replace keyword parsing and cost calculation"""
	
	# Create a mock Punglynd Drengr card with Replace
	var drengr_card: CardData = createCardFromName("Punglynd Drengr", GameZone.e.HAND_PLAYER)
	
	# Verify Replace was parsed correctly
	if not assert_test(drengr_card.additionalCosts.size() > 0, "Drengr should have additional costs"):
		return false
	
	var replace_cost = null
	for cost in drengr_card.additionalCosts:
		if cost.get("cost_type") == "Replace":
			replace_cost = cost
			break
	
	if not assert_test(replace_cost != null, "Should find Replace cost data"):
		return false
	
	if not assert_test(replace_cost.get("valid_card") == "Card.YouCtrl+Cost.1+Creature", "Should parse ValidCard$ correctly"):
		return false
	
	if not assert_test(replace_cost.get("valid_card_alt") == "Card.YouCtrl+Cost.1+Grown-up", "Should parse ValidCardAlt$ correctly"):
		return false
	
	if not assert_test(replace_cost.get("add_reduction") == 1, "Should parse AddReduction correctly"):
		return false
	
	# Test hasReplaceOption when no valid targets
	if not assert_test(not game.runtime.payment.hasReplaceOption(drengr_card), "Should not have Replace option with no valid targets"):
		return false
	
	# Create a valid target (1-cost creature)
	var target_creature = createCardFromName("Punglynd Child", GameZone.e.LOCATION_1_PLAYER_CAMP)
	if not assert_test_not_null(target_creature, "Should be able to create Punglynd Child card"):
		return false
	
	# Now Replace should be available
	if not assert_test(game.runtime.payment.hasReplaceOption(drengr_card), "Should have Replace option with valid targets"):
		return false
	
	# Test cost calculation with regular creature
	var replace_cost_regular = game.runtime.payment.calculateReplaceCost(drengr_card, target_creature)
	if not assert_test_equal(replace_cost_regular, 2, "Replace cost with regular creature should be 3-1=2"):
		return false
	
	# Test getValidReplaceTargets
	var valid_targets = game.runtime.payment.getValidReplaceTargets(drengr_card, replace_cost)
	if not assert_test(valid_targets.size() >= 1, "Should find at least one valid target"):
		return false
	
	print("✅ Replace mechanism test passed!")
	return true

func test_replace_with_additional_reduction() -> bool:
	"""Test Replace mechanism with additional cost reduction for Grown-up targets"""
	print("=== Testing Replace with Additional Reduction ===")
	
	# Create a mock Punglynd Drengr card with Replace
	var drengr_card = createCardFromName("Punglynd Drengr", GameZone.e.HAND_PLAYER)
	
	# Get Replace cost data
	var replace_cost = null
	for cost in drengr_card.additionalCosts:
		if cost.get("cost_type") == "Replace":
			replace_cost = cost
			break
	
	if not assert_test(replace_cost != null, "Should find Replace cost data"):
		return false
	
	# Create a Grown-up target for extra reduction
	var grownup_target = createCardFromName("Punglynd Child", GameZone.e.LOCATION_1_PLAYER_CAMP)
	grownup_target.addSubtype("Grown-up")
	
	# Test cost calculation with Grown-up (should get additional reduction)
	var replace_cost_grownup = game.runtime.payment.calculateReplaceCost(drengr_card, grownup_target)
	if not assert_test_equal(replace_cost_grownup, 1, "Replace cost with Grown-up should be 3-1-1=1"):
		return false
	
	# Test that getValidReplaceTargets finds the Grown-up target
	var valid_targets = game.runtime.payment.getValidReplaceTargets(drengr_card, replace_cost)
	var found_grownup = false
	for target in valid_targets:
		if "Grown-up" in target.subtypes:
			found_grownup = true
			break
	
	if not assert_test(found_grownup, "Should find Grown-up target in valid targets"):
		return false
	
	print("✅ Replace with additional reduction test passed!")
	return true

func test_activated_ability_parsing() -> bool:
	"""Test parsing of activated abilities (AA:$)"""
	
	# Test with Punglynd Hersir's activated ability
	var hersir_card = createCardFromName("Punglynd Hersir", GameZone.e.HAND_PLAYER)
	
	# Check that the card has abilities
	if not assert_test(hersir_card.get_all_abilities().size() > 0, "Hersir should have abilities"):
		return false
	
	# Look for the activated ability
	var activated_ability = null
	for ability in hersir_card.activated_abilities:
		activated_ability = ability
		break
	
	if not assert_test_not_null(activated_ability, "Should find activated ability"):
		return false
	
	# Test the parsed activated ability structure
	# Note: PumpAll is mapped to ADD_KEYWORD effect type
	if not assert_test_equal(activated_ability.effect_type, EffectType.Type.ADD_KEYWORD, "Effect type should be ADD_KEYWORD (PumpAll)"):
		return false
	
	# Test activation costs parsing
	var costs = activated_ability.activation_costs
	if not assert_test_equal(costs.size(), 1, "Should have 1 activation cost"):
		return false
	
	# Check sacrifice cost
	var sac_cost = null
	for cost in costs:
		if cost.get("type") == "Sacrifice":
			sac_cost = cost
	
	if not assert_test_not_null(sac_cost, "Should have sacrifice cost"):
		return false
	if not assert_test_equal(sac_cost.get("target"), "Self", "Sacrifice target should be Self"):
		return false
	
	# Test target conditions (stored in targeting_requirements for ActivatedAbility)
	var target_conditions = activated_ability.targeting_requirements
	if not assert_test_equal(target_conditions.get("ValidCards"), "Creature.YouCtrl", "Valid cards should be Creature.YouCtrl"):
		return false
	
	# Test effect parameters
	var effect_params = activated_ability.effect_parameters
	if not assert_test_equal(effect_params.get("KW"), "Spellshield", "Keyword should be Spellshield"):
		return false
	if not assert_test_equal(effect_params.get("Duration"), "EndOfTurn", "Duration should be EndOfTurn"):
		return false
	
	print("✅ Activated ability parsing test passed!")
	return true

func test_unit_movement_has_no_tap_cost() -> bool:
	var card: CardData = createCardFromName("Goblin", GameZone.e.LOCATION_1_PLAYER_CAMP)
	for attempt: int in range(3):
		if not assert_test_true(await game._execute_manual_movement(card, GameZone.e.COMBAT_PLAYER_1, true), "Units can advance repeatedly without tapping"):
			return false
		if not assert_test_true(await game._execute_manual_movement(card, GameZone.e.LOCATION_1_PLAYER_CAMP, false), "Units can immediately retreat without exhausting"):
			return false
	return true

func test_legacy_tap_cost_preserves_other_costs_and_ability_exhaustion() -> bool:
	var card: CardData = createCardFromName("Goblin", GameZone.e.LOCATION_1_PLAYER_CAMP)
	var ability := ActivatedAbility.new(card, EffectType.Type.ADD_GOLD)
	ability.activation_costs.assign([{"type": "Tap", "target": "Self"}, {"type": "PayMana", "amount": 2}])
	ability.effect_parameters = {"Amount": 1}
	ability.exhausts_on_use = true
	setPlayerGold(1)
	if not assert_test_false(game.runtime.payment.canPayAnyActivationCost(ability, card), "Ignoring tap must not bypass the remaining gold cost"):
		return false
	setPlayerGold(5)
	if not assert_test_true(await game.runtime.abilities.activateAbility(card, ability, game.runtime), "Legacy self-tap abilities must still activate"):
		return false
	if not assert_test_equal(game.game_data.player_gold.value, 4, "Activation must pay two gold and gain one"):
		return false
	if not assert_test_false(ability.is_available(), "Ability exhaustion must remain intact"):
		return false
	if not assert_test_false(await game.runtime.abilities.activateAbility(card, ability, game.runtime), "An exhausted ability must reject a second activation"):
		return false
	if not assert_test_equal(game.game_data.player_gold.value, 4, "Rejected activation must not spend any gold"):
		return false
	if not assert_test_true(await game._execute_manual_movement(card, GameZone.e.COMBAT_PLAYER_1, true), "Exhausted abilities must not exhaust the unit"):
		return false
	if not assert_test_true(await game._execute_manual_movement(card, GameZone.e.LOCATION_1_PLAYER_CAMP, false), "Using an ability must not prevent retreat"):
		return false
	ability.refresh()
	ability.exhausts_on_use = false
	for attempt: int in range(2):
		if not assert_test_true(await game.runtime.abilities.activateAbility(card, ability, game.runtime), "A non-exhausting ability can activate repeatedly without unit untapping"):
			return false
	return assert_test_equal(game.game_data.player_gold.value, 2, "Each repeated activation must still pay its gold cost")

func test_power_and_toughness_are_independent_combat_stats() -> bool:
	var template: CardData = CardLoaderAL.parse_card_data("Name:Independent stats\nTypes:Creature\nPower:7\nToughness:3")
	if not assert_test_equal([template.power, template.toughness], [7, 3], "Parser must read independent base stats"):
		return false
	var card: CardData = game.createCardData(template, GameZone.e.COMBAT_PLAYER_1, true)
	var enemy: CardData = createTestCard("Tough opponent", 0, 1)
	enemy.toughness = 10
	await game.execute_move_card(enemy, GameZone.e.COMBAT_OPPONENT_1)
	await game.resolveCombatInZone(GameZone.e.COMBAT_PLAYER_1)
	if not assert_test_equal([enemy.damage, card.damage, card.get_remaining_life()], [7, 1, 2], "Power must control strike damage while toughness controls remaining life"):
		return false
	await EffectFactory.execute_effect(EffectType.Type.DEAL_DAMAGE, {"Targets": [card], "NumDamage": 2}, enemy, game)
	return assert_test_equal(card.current_zone, GameZone.e.GRAVEYARD_PLAYER, "Lethal damage must use toughness, not higher power")

func test_stat_bonuses_and_expiry_are_independent() -> bool:
	var card: CardData = createTestCard("Stat modifier fixture", 0, 3)
	card.toughness = 6
	await game.execute_move_card(card, GameZone.e.LOCATION_1_PLAYER_CAMP)
	await EffectFactory.execute_effect(EffectType.Type.PUMP, {"Targets": [card], "PowerBonus": 2, "Duration": "EndOfTurn"}, card, game)
	if not assert_test_equal([card.power, card.toughness], [5, 6], "A power-only bonus must not grant life"):
		return false
	await EffectFactory.execute_effect(EffectType.Type.PUMP, {"Targets": [card], "ToughnessBonus": 3, "Duration": "EndOfTurn"}, card, game)
	if not assert_test_equal([card.power, card.toughness], [5, 9], "A toughness-only bonus must not increase damage"):
		return false
	card.damage = 4
	var power_effect: TemporaryEffect = card.temporary_effects[0]
	card.clear_temporary_effect(power_effect)
	if not assert_test_equal([card.power, card.toughness, card.damage], [3, 9, 4], "Losing power must not consume marked damage"):
		return false
	var copy: CardData = CardLoaderAL.duplicateCardScript(card)
	if not assert_test_equal([copy.power, copy.toughness, copy.get_original_stat("toughness")], [3, 6, 3], "Copying must preserve base stats and original toughness without modifiers"):
		return false
	await game.trigger_phase("EndOfTurn")
	return assert_test_equal([card.power, card.toughness, card.damage], [3, 6, 1], "Expiring bonus toughness must consume only its own bonus damage")

func _zone_cleanup_effects(card: CardData) -> Array[TemporaryEffect]:
	var effects: Array[TemporaryEffect] = [
		TemporaryEffect.create_power_boost_effect(2, TemporaryEffect.Duration.END_OF_TURN),
		TemporaryEffect.create_toughness_boost_effect(4, TemporaryEffect.Duration.END_OF_COMBAT),
		TemporaryEffect.create_keyword_effect("Flying", TemporaryEffect.Duration.CUSTOM),
		TemporaryEffect.create_type_effect("Relic", false, TemporaryEffect.Duration.END_OF_TURN),
		TemporaryEffect.create_power_boost_effect(1, TemporaryEffect.Duration.PERMANENT),
		TemporaryEffect.create_toughness_boost_effect(3, TemporaryEffect.Duration.PERMANENT),
		TemporaryEffect.create_type_effect("Grown-up", true, TemporaryEffect.Duration.PERMANENT)
	]
	for effect: TemporaryEffect in effects:
		card.add_temporary_effect(effect)
	return effects

func test_model_zone_notifications_are_committed_once() -> bool:
	var data := GameData.new()
	var card := CardData.new()
	var neighbor := CardData.new()
	var blocker := CardData.new()
	card.addType(CardData.CardType.CREATURE)
	blocker.addType(CardData.CardType.CREATURE)
	var camp: GameZone.e = GameZone.e.LOCATION_1_PLAYER_CAMP
	var combat: GameZone.e = GameZone.e.COMBAT_PLAYER_1
	data.add_card_to_zone(neighbor, camp)
	data.add_card_to_zone(blocker, combat)
	data.lock_combat_positions(0)
	var events: Array = []
	var observer: Callable = func(from_zone: GameZone.e, to_zone: GameZone.e) -> void:
		var memberships: Array = []
		for zone: GameZone.e in GameZone.e.values():
			if zone != GameZone.e.UNKNOWN and card in data.get_cards_in_zone(zone):
				memberships.append(zone)
		events.append([from_zone, to_zone, card.current_zone, memberships, data.get_combat_column(card)])
	card.zone_changed.connect(observer)
	var added: int = data.add_card_to_zone(card, camp)
	var moved: int = data.move_card(card, combat, -1, 1)
	var direct_add: int = data.add_card_to_zone(card, camp, 0)
	var reordered: int = data.move_card(card, camp, 1)
	var order: Array[CardData] = data.get_cards_in_zone(camp).duplicate()
	var removed: bool = data.remove_card_from_zone(card)
	var removed_again: bool = data.remove_card_from_zone(card)
	var readded: int = data.add_card_to_zone(card, camp)
	var destroyed: bool = data.destroy_card(card)
	card.zone_changed.disconnect(observer)
	if not assert_test_true(added >= 0 and moved >= 0 and direct_add >= 0 and reordered >= 0 and removed and not removed_again and readded >= 0 and destroyed, "Real operations must succeed; removing an absent card must fail"):
		return false
	if not assert_test_equal(order, [neighbor, card], "Same-zone movement must actually reorder"):
		return false
	return assert_test_equal(events, [
		[GameZone.e.UNKNOWN, camp, camp, [camp], -1],
		[camp, combat, combat, [combat], 1],
		[combat, camp, camp, [camp], -1],
		[camp, GameZone.e.UNKNOWN, GameZone.e.UNKNOWN, [], -1],
		[GameZone.e.UNKNOWN, camp, camp, [camp], -1],
		[camp, GameZone.e.UNKNOWN, GameZone.e.UNKNOWN, [], -1]
	], "Each real transition must publish once with committed membership and combat column; reorder and failed removal publish nothing")

func test_intrinsic_zone_cleanup_is_instance_local() -> bool:
	var source := CardData.new()
	source.power = 3
	source.toughness = 4
	var source_effects: Array[TemporaryEffect] = _zone_cleanup_effects(source)
	var clone: CardData = CardLoaderAL.duplicateCardScript(source)
	var other := CardData.new()
	other.power = 3
	other.toughness = 4
	var clone_effects: Array[TemporaryEffect] = _zone_cleanup_effects(clone)
	var other_effects: Array[TemporaryEffect] = _zone_cleanup_effects(other)
	source.damage = 6
	clone.damage = 6
	other.damage = 6
	var clone_dirty: Array[int] = []
	var source_dirty: Array[int] = []
	clone.dirty_data.connect(func() -> void: clone_dirty.append(1))
	source.dirty_data.connect(func() -> void: source_dirty.append(1))
	clone.zone_changed.emit(GameZone.e.LOCATION_1_PLAYER_CAMP, GameZone.e.COMBAT_PLAYER_1)
	clone.zone_changed.emit(GameZone.e.HAND_PLAYER, GameZone.e.GRAVEYARD_PLAYER)
	if not assert_test_equal([clone.temporary_effects, clone.damage, clone_dirty.size()], [clone_effects, 6, 0], "In-play and outside-play signals must not clean up"):
		return false
	clone.zone_changed.emit(GameZone.e.COMBAT_PLAYER_1, GameZone.e.HAND_PLAYER)
	if not assert_test_equal([clone.temporary_effects, clone.power, clone.toughness, clone.damage, clone_dirty.size()], [clone_effects.slice(4), 4, 7, 2, 1], "An unbound clone must clean itself on an exit signal exactly once"):
		return false
	if not assert_test_equal([source.temporary_effects, source.damage, source_dirty.size(), other.temporary_effects, other.damage], [source_effects, 6, 0, other_effects, 6], "A clone's intrinsic listener must not clean its source or another card"):
		return false
	source.zone_changed.emit(GameZone.e.LOCATION_1_PLAYER_CAMP, GameZone.e.UNKNOWN)
	return assert_test_equal([source.temporary_effects, source.damage, source_dirty.size(), clone.temporary_effects, clone_dirty.size(), other.temporary_effects], [source_effects.slice(4), 2, 1, clone_effects.slice(4), 1, other_effects], "The source's own intrinsic listener must remain independent of its clone")

func test_zone_cleanup_move_exit_and_return() -> bool:
	var card: CardData = createTestCard("Cleanup exit", 0, 3)
	card.toughness = 4
	await game.execute_move_card(card, GameZone.e.LOCATION_1_PLAYER_CAMP)
	var effects: Array[TemporaryEffect] = _zone_cleanup_effects(card)
	card.damage = 6
	var dirty: Array[int] = []
	card.dirty_data.connect(func() -> void: dirty.append(1))
	if not assert_test_equal([card.power, card.toughness, card.has_keyword("Flying"), card.hasType(CardData.CardType.RELIC), "Grown-up" in card.subtypes], [6, 11, true, true, true], "All effects must apply before leaving play"):
		return false
	if not assert_test_true(await game.execute_move_card(card, GameZone.e.HAND_PLAYER), "The actual move must leave play"):
		return false
	if not assert_test_equal([card.current_zone, card.power, card.toughness, card.damage], [GameZone.e.HAND_PLAYER, 4, 7, 2], "Exit must retain permanent bonuses and consume damage equal to lost bonus health"):
		return false
	if not assert_test_equal([card.has_keyword("Flying"), card.hasType(CardData.CardType.RELIC), "Grown-up" in card.subtypes], [false, false, true], "Exit must remove temporary keyword and type while retaining the permanent subtype"):
		return false
	if not assert_test_equal(card.temporary_effects, effects.slice(4), "Exit must remove every non-permanent effect and retain the original permanent instances"):
		return false
	if not assert_test_equal(dirty.size(), 1, "Removing multiple effects must emit dirty_data exactly once"):
		return false
	card.clear_non_permanent_temporary_effects()
	if not assert_test_equal(dirty.size(), 1, "Cleanup with only permanent effects must not emit dirty_data"):
		return false
	if not assert_test_true(await game.execute_move_card(card, GameZone.e.LOCATION_2_PLAYER_CAMP), "The card must be able to return to play"):
		return false
	return assert_test_equal([card.power, card.toughness, card.damage, card.temporary_effects, dirty.size()], [4, 7, 2, effects.slice(4), 1], "Returning must not restore removed effects or emit another cleanup notification")

func test_zone_cleanup_in_play_transfers_and_reorder() -> bool:
	var card: CardData = createTestCard("Cleanup transfer", 0, 3)
	card.toughness = 4
	await game.execute_move_card(card, GameZone.e.LOCATION_1_PLAYER_CAMP)
	var effects: Array[TemporaryEffect] = _zone_cleanup_effects(card)
	card.damage = 6
	var dirty: Array[int] = []
	card.dirty_data.connect(func() -> void: dirty.append(1))
	for destination: GameZone.e in [GameZone.e.COMBAT_PLAYER_1, GameZone.e.LOCATION_2_PLAYER_CAMP, GameZone.e.LOCATION_3_PLAYER_CAMP]:
		if not assert_test_true(await game.execute_move_card(card, destination), "In-play movement must succeed"):
			return false
		if not assert_test_equal([card.current_zone, card.power, card.toughness, card.damage, card.temporary_effects, dirty.size()], [destination, 6, 11, 6, effects, 0], "Every in-play transfer must preserve all effect instances, stats, damage and notifications"):
			return false
		if not assert_test_true(card.has_keyword("Flying") and card.hasType(CardData.CardType.RELIC) and "Grown-up" in card.subtypes, "Every in-play transfer must preserve granted keyword, type and subtype"):
			return false
	if not assert_test_true(game.game_data.add_card_to_zone(card, GameZone.e.LOCATION_2_PLAYER_CAMP) >= 0, "Direct in-play add must succeed"):
		return false
	if not assert_test_equal([card.current_zone, card.temporary_effects, card.damage, dirty.size()], [GameZone.e.LOCATION_2_PLAYER_CAMP, effects, 6, 0], "Direct in-play add must preserve effects"):
		return false
	if not assert_test_true(game.game_data.add_card_to_zone(card, GameZone.e.LOCATION_3_PLAYER_CAMP) >= 0, "Direct in-play add back must succeed"):
		return false
	var other: CardData = createTestCard("Reorder neighbor", 0, 1)
	game.game_data.add_card_to_zone(other, GameZone.e.LOCATION_3_PLAYER_CAMP)
	if not assert_test_true(game.game_data.move_card(card, GameZone.e.LOCATION_3_PLAYER_CAMP, 1) >= 0, "Same-zone reorder must succeed"):
		return false
	if not assert_test_equal(game.game_data.get_cards_in_zone(GameZone.e.LOCATION_3_PLAYER_CAMP), [other, card], "Same-zone move must actually reorder the cards"):
		return false
	return assert_test_equal([card.power, card.toughness, card.damage, card.temporary_effects, dirty.size()], [6, 11, 6, effects, 0], "Reordering must preserve every effect instance without cleanup")

func test_zone_cleanup_direct_exit_paths() -> bool:
	for path: String in ["add", "remove", "destroy"]:
		var card: CardData = createTestCard("Cleanup " + path, 0, 3)
		card.toughness = 4
		game.game_data.add_card_to_zone(card, GameZone.e.LOCATION_1_PLAYER_CAMP)
		var effects: Array[TemporaryEffect] = _zone_cleanup_effects(card)
		card.damage = 6
		var dirty: Array[int] = []
		card.dirty_data.connect(func() -> void: dirty.append(1))
		var succeeded: bool = false
		match path:
			"add":
				succeeded = game.game_data.add_card_to_zone(card, GameZone.e.GRAVEYARD_PLAYER) >= 0
			"remove":
				succeeded = game.game_data.remove_card_from_zone(card)
			"destroy":
				succeeded = game.game_data.destroy_card(card)
		if not assert_test_true(succeeded, "Direct " + path + " must succeed"):
			return false
		var destination: GameZone.e = GameZone.e.GRAVEYARD_PLAYER if path == "add" else GameZone.e.UNKNOWN
		if not assert_test_equal([card.current_zone, card.power, card.toughness, card.damage, card.temporary_effects, dirty.size()], [destination, 4, 7, 2, effects.slice(4), 1], "Direct " + path + " must clear non-permanent effects once and retain permanent instances"):
			return false
		if not assert_test_true(not card.has_keyword("Flying") and not card.hasType(CardData.CardType.RELIC) and "Grown-up" in card.subtypes, "Direct exit must remove temporary keyword/type and retain permanent subtype"):
			return false
	var outside: CardData = createTestCard("Outside play", 0, 3)
	var outside_effects: Array[TemporaryEffect] = _zone_cleanup_effects(outside)
	var outside_dirty: Array[int] = []
	outside.dirty_data.connect(func() -> void: outside_dirty.append(1))
	if not assert_test_true(game.game_data.move_card(outside, GameZone.e.GRAVEYARD_PLAYER) >= 0, "Non-play movement must succeed"):
		return false
	if not assert_test_true(game.game_data.remove_card_from_zone(outside), "Direct removal from outside play must succeed"):
		return false
	if not assert_test_equal([outside.temporary_effects, outside_dirty.size()], [outside_effects, 0], "Non-play movement and removal must not clear effects"):
		return false
	var empty: CardData = createTestCard("No effects", 0, 3)
	var empty_dirty: Array[int] = []
	empty.dirty_data.connect(func() -> void: empty_dirty.append(1))
	empty.clear_non_permanent_temporary_effects()
	return assert_test_equal(empty_dirty.size(), 0, "Cleanup with no effects must not emit dirty_data")

func test_zone_cleanup_rejected_moves_are_atomic() -> bool:
	var card: CardData = createTestCard("Cleanup rejected", 0, 3)
	card.toughness = 4
	game.game_data.add_card_to_zone(card, GameZone.e.LOCATION_1_PLAYER_CAMP)
	var effects: Array[TemporaryEffect] = _zone_cleanup_effects(card)
	card.damage = 6
	var dirty: Array[int] = []
	var changes: Array[int] = []
	var model_changes: Array = []
	card.dirty_data.connect(func() -> void: dirty.append(1))
	card.zone_changed.connect(func(from_zone: GameZone.e, to_zone: GameZone.e) -> void: model_changes.append([from_zone, to_zone]))
	var observer: Callable = func(_zone: GameZone.e, _card: CardData, _added: bool, _deferred: bool) -> void: changes.append(1)
	game.game_data.zone_card_changed.connect(observer)
	var revision: int = card.zone_revision
	var invalid_move: int = game.game_data.move_card(card, GameZone.e.UNKNOWN)
	var invalid_add: int = game.game_data.add_card_to_zone(card, GameZone.e.UNKNOWN)
	var invalid_column: int = game.game_data.move_card(card, GameZone.e.COMBAT_PLAYER_1, -1, 99)
	var replacement: _CancelHealReplacementEffect = _CancelHealReplacementEffect.new(card, {"EventType": EffectType.Type.MOVE_CARD}, {})
	game.runtime.replacements.register_replacement_effect(replacement)
	var cancelled: bool = await game.execute_move_card(card, GameZone.e.GRAVEYARD_PLAYER)
	game.runtime.replacements.unregister_replacement_effect(replacement)
	game.game_data.zone_card_changed.disconnect(observer)
	if not assert_test_equal([invalid_move, invalid_add, invalid_column, cancelled], [-1, -1, -1, false], "Invalid destinations, rejected placement and cancelled movement must fail"):
		return false
	if not assert_test_equal([card.current_zone, card.zone_revision, card.power, card.toughness, card.damage, card.temporary_effects, dirty.size(), changes.size(), model_changes], [GameZone.e.LOCATION_1_PLAYER_CAMP, revision, 6, 11, 6, effects, 0, 0, []], "Rejected moves must not mutate card state or emit cleanup/zone notifications"):
		return false
	return assert_test_true(card in game.game_data.get_cards_in_zone(GameZone.e.LOCATION_1_PLAYER_CAMP) and card not in game.game_data.get_cards_in_zone(GameZone.e.GRAVEYARD_PLAYER), "Rejected moves must leave zone membership unchanged")

func test_clone_excludes_stat_modifiers_and_recalculates_continuous_bonus() -> bool:
	var template: CardData = CardLoaderAL.parse_card_data(
		"Name:Clone fixture\nTypes:Creature\nPower:3\nToughness:5")
	var source: CardData = game.createCardData(template, GameZone.e.LOCATION_1_PLAYER_CAMP, true)
	await EffectFactory.execute_effect(EffectType.Type.PUMP, {
		"Targets": [source], "PowerBonus": 2, "ToughnessBonus": 4, "Duration": "Permanent"
	}, source, game)
	source.damage = 2
	var clone: CardData = game.createCardData(source, GameZone.e.LOCATION_2_PLAYER_CAMP, true)
	if not assert_test_equal([clone.power, clone.toughness, clone.damage, clone.temporary_effects.size()], [3, 5, 0, 0], "Clones must omit stat bonuses, marked damage, and modifier records"):
		return false
	source.add_temporary_effect(TemporaryEffect.create_power_boost_effect(20, TemporaryEffect.Duration.CUSTOM, null, true))
	source.add_temporary_effect(TemporaryEffect.create_toughness_boost_effect(30, TemporaryEffect.Duration.CUSTOM, null, true))
	var replacement_clone: CardData = CardLoaderAL.duplicateCardScript(source)
	if not assert_test_equal([replacement_clone.power, replacement_clone.toughness], [3, 5], "Replacement stat modifiers must not become cloned base stats"):
		return false
	var drengr: CardData = createCardFromName("Punglynd Drengr", GameZone.e.COMBAT_PLAYER_1)
	createCardFromName("Punglynd Merchant", GameZone.e.COMBAT_PLAYER_1)
	if not assert_test_equal(drengr.power, 4, "Source Drengr must have a live conditional bonus"):
		return false
	var camp_clone: CardData = game.createCardData(drengr, GameZone.e.LOCATION_3_PLAYER_CAMP, true)
	if not assert_test_equal([camp_clone.power, camp_clone.toughness], [3, 3], "Cloned Drengr must not bake in its source's frontline bonus"):
		return false
	await game.execute_move_card(camp_clone, GameZone.e.COMBAT_PLAYER_1)
	if not assert_test_equal(camp_clone.power, 5, "Cloned Drengr must calculate its own bonus once from its new formation"):
		return false
	await game.execute_move_card(camp_clone, GameZone.e.LOCATION_3_PLAYER_CAMP)
	return assert_test_equal(camp_clone.power, 3, "Retreat must remove the clone's entire conditional bonus")

func test_weaken_toughness_formula_matches_literal_reduction() -> bool:
	var remembered: CardData = createTestCard("Remembered toughness", 0, 3)
	var target: CardData = createTestCard("Formula target", 0, 2)
	target.toughness = 10
	await game.execute_move_card(target, GameZone.e.LOCATION_1_PLAYER_CAMP)
	var context := ResolutionContext.new()
	context.remembered_cards = [remembered]
	var result: OperationResult = await EffectFactory.execute_effect(EffectType.Type.WEAKEN, {
		"Targets": [target], "ToughnessBonus": "Card.Remembered.Toughness",
		"Duration": "EndOfTurn", "ResolutionContext": context
	}, remembered, game)
	if not assert_test_true(result.success and target.toughness == 7 and target.power == 2, "Toughness-only formulas must execute rather than being skipped"):
		return false
	await EffectFactory.execute_effect(EffectType.Type.WEAKEN, {
		"Targets": [target], "ToughnessBonus": 3, "Duration": "EndOfTurn"
	}, remembered, game)
	if not assert_test_equal([target.power, target.toughness], [2, 4], "Literal and formula reductions must subtract the same amount"):
		return false
	var empty_context := ResolutionContext.new()
	await EffectFactory.execute_effect(EffectType.Type.WEAKEN, {
		"Targets": [target], "ToughnessBonus": "Card.Remembered.Toughness",
		"Duration": "EndOfTurn", "ResolutionContext": empty_context
	}, remembered, game)
	return assert_test_equal(target.toughness, 4, "A formula resolving to zero must not reduce toughness")

func test_toughness_parser_filters_and_formulas() -> bool:
	var template: CardData = CardLoaderAL.parse_card_data(
		"Name:Toughness parser\nTypes:Creature\nPower:1\nToughness:7\n" +
		"A:AB$ Pump | Target$ Self | ToughnessBonus$ 2 | Duration$ EndOfTurn\n" +
		"T:Mode$ CardEnters | ValidCard$ Card.Self | Execute$ Bonus\n" +
		"SVar:Bonus$ Pump | Target$ Self | PowerBonus$ 2 | ToughnessBonus$ 3 | Duration$ EndOfTurn")
	var card: CardData = game.createCardData(template, GameZone.e.LOCATION_1_PLAYER_CAMP, true)
	if not assert_test_true(await game.runtime.abilities.activateAbility(card, card.activated_abilities[0], game.runtime), "Activated toughness-only bonuses must parse and execute"):
		return false
	if not assert_test_equal([card.power, card.toughness], [1, 9], "Activated bonus must only affect toughness"):
		return false
	await game.runtime.emit_game_event(TriggeredAbility.GameEventType.CARD_ENTERED_PLAY, card)
	if not assert_test_equal([card.power, card.toughness], [3, 12], "Triggered effects must parse both bonuses"):
		return false
	for shared_helper: bool in [false, true]:
		var valid_criteria: Dictionary = GameHelper.parseCriteria("Creature+Toughness.12+MinToughness.11+MaxToughness.13") if shared_helper else GameUtility.parseCriteria("Creature+Toughness.12+MinToughness.11+MaxToughness.13")
		var invalid_criteria: Dictionary = GameHelper.parseCriteria("MaxToughness.10") if shared_helper else GameUtility.parseCriteria("MaxToughness.10")
		var matches_valid: bool = GameUtility.matchesCardDataCriteria(card, valid_criteria)
		var matches_invalid: bool = GameUtility.matchesCardDataCriteria(card, invalid_criteria)
		if not assert_test_true(matches_valid, "Selection criteria must use effective toughness"):
			return false
		if not assert_test_false(matches_invalid, "Toughness filter must reject insufficient maximums"):
			return false
	var pool: Array[CardData] = [card]
	if not assert_test_equal(CardFilter.select("Creature+Toughness>10", pool), pool, "Payment filters must support toughness thresholds"):
		return false
	if not assert_test_true(game.runtime.abilities.evaluateCondition("Self.Toughness>Self.Power", card, game.runtime), "Condition comparisons must support toughness"):
		return false
	var context := ResolutionContext.new()
	context.remembered_cards = [card]
	if not assert_test_equal(Effect.resolve_numeric("Card.Remembered.Toughness", context), 12, "Remembered formulas must use effective toughness"):
		return false
	return assert_test_true(KeywordManager.get_keyword_text("Offensive").is_empty() and KeywordManager.get_keyword_text("Defensive").is_empty(), "Retired keywords must no longer expose reminders")

func test_drengr_dynamic_power_and_hersir_toughness() -> bool:
	var drengr: CardData = createCardFromName("Punglynd Drengr", GameZone.e.LOCATION_1_PLAYER_CAMP)
	var hersir: CardData = createCardFromName("Punglynd Hersir", GameZone.e.COMBAT_PLAYER_1)
	var child: CardData = createCardFromName("Punglynd Child", GameZone.e.COMBAT_PLAYER_1)
	child.isToken = true
	var goblin: CardData = createCardFromName("goblin", GameZone.e.COMBAT_PLAYER_1)
	goblin.isToken = true
	createCardFromName("Punglynd Merchant", GameZone.e.COMBAT_PLAYER_2)
	if not assert_test_equal([hersir.power, hersir.toughness, drengr.power], [2, 5, 3], "Defensive 3 must become printed toughness and Camp Drengr must have no attack bonus"):
		return false
	await game.execute_move_card(drengr, GameZone.e.COMBAT_PLAYER_1)
	if not assert_test_equal([drengr.power, drengr.toughness], [5, 3], "Drengr must gain power for the non-token ally and Child, excluding other tokens and locations"):
		return false
	await game.execute_move_card(child, GameZone.e.LOCATION_1_PLAYER_CAMP)
	if not assert_test_equal(drengr.power, 4, "Drengr power must update when an eligible ally leaves the frontline"):
		return false
	await game.execute_move_card(drengr, GameZone.e.LOCATION_1_PLAYER_CAMP)
	return assert_test_equal(drengr.power, 3, "Drengr's dynamic bonus must disappear on retreat")

func test_losing_bonus_health_reduces_marked_damage() -> bool:
	for marked: int in [0, 1, 2, 3]:
		var card := CardData.new()
		card._power = 2
		card._toughness = 2
		var bonus: TemporaryEffect = TemporaryEffect.create_toughness_boost_effect(2, TemporaryEffect.Duration.END_OF_TURN)
		card.add_temporary_effect(bonus)
		card.damage = marked
		card.clear_temporary_effect(bonus)
		if not assert_test_equal([card.power, card.damage], [2, maxi(0, marked - 2)], "Losing bonus health must consume damage first without going negative"):
			return false
		card.clear_temporary_effect(bonus)
		if not assert_test_equal(card.damage, maxi(0, marked - 2), "Removing an already removed bonus must not reduce damage twice"):
			return false
	var stacked := CardData.new()
	stacked._power = 3
	stacked._toughness = 3
	var first: TemporaryEffect = TemporaryEffect.create_toughness_boost_effect(2, TemporaryEffect.Duration.END_OF_TURN)
	var second: TemporaryEffect = TemporaryEffect.create_toughness_boost_effect(3, TemporaryEffect.Duration.CUSTOM)
	stacked.add_temporary_effect(first)
	stacked.add_temporary_effect(second)
	stacked.damage = 6
	stacked.clear_temporary_effect(first)
	if not assert_test_equal([stacked.toughness, stacked.damage], [6, 4], "Removing one stacked bonus must preserve the other bonus and its remaining damage"):
		return false
	stacked.clear_temporary_effect(second)
	return assert_test_equal([stacked.toughness, stacked.damage], [3, 1], "Each removed bonus must consume only its own lost health")

func test_bonus_health_removal_uses_effective_loss_not_modifier_amount() -> bool:
	var card := CardData.new()
	card._power = 3
	card._toughness = 3
	var bonus: TemporaryEffect = TemporaryEffect.create_toughness_boost_effect(2, TemporaryEffect.Duration.END_OF_TURN)
	var override: TemporaryEffect = TemporaryEffect.create_toughness_boost_effect(7, TemporaryEffect.Duration.CUSTOM, null, true)
	card.add_temporary_effect(bonus)
	card.add_temporary_effect(override)
	card.damage = 4
	card.clear_temporary_effect(bonus)
	if not assert_test_equal([card.toughness, card.damage], [7, 4], "Removing an overridden bonus must not consume damage when effective health did not fall"):
		return false
	card.clear_temporary_effect(override)
	if not assert_test_equal([card.power, card.damage], [3, 0], "Removing a replacement bonus must consume its actual effective health loss"):
		return false
	var penalty: TemporaryEffect = TemporaryEffect.create_toughness_boost_effect(-2, TemporaryEffect.Duration.END_OF_TURN)
	card.add_temporary_effect(penalty)
	card.damage = 1
	card.clear_temporary_effect(penalty)
	if not assert_test_equal([card.power, card.damage], [3, 1], "Expiring a penalty must not change marked damage"):
		return false
	CardModifier.modify_card(card, "power_reduction", {"amount": 1}, "EndOfTurn")
	return assert_test_equal([card.power, card.damage], [2, 1], "Applying Weaken is not losing a bonus and must not remove damage")

func test_pointholder_bonus_expiry_preserves_survival_without_healing() -> bool:
	var card: CardData = createCardFromName("Punglynd Pointholder", GameZone.e.LOCATION_1_PLAYER_CAMP)
	await EffectFactory.execute_effect(EffectType.Type.PUMP, {"Targets": [card], "PowerBonus": 2, "ToughnessBonus": 2, "Duration": "EndOfTurn"}, card, game.runtime)
	if not assert_test_equal([card.power, card.toughness], [4, 4], "Pointholder must receive +2/+2 through the normal Pump event"):
		return false
	await EffectFactory.execute_effect(EffectType.Type.DEAL_DAMAGE, {"Targets": [card], "NumDamage": 3}, card, game.runtime)
	var healed: Array[CardData] = []
	var observer: Callable = func(target: CardData, _context: Dictionary) -> void: healed.append(target)
	game.card_healed.connect(observer)
	var port := _RuntimePresentation.new()
	var original_port: MatchPresentation = game.runtime.presentation
	game.runtime.presentation = port
	await game.trigger_phase("EndOfTurn")
	game.runtime.presentation = original_port
	game.card_healed.disconnect(observer)
	if not assert_test_equal([card.power, card.damage, card.current_zone], [2, 1, GameZone.e.LOCATION_1_PLAYER_CAMP], "Pointholder must lose its bonus and bonus damage together before lethal checks"):
		return false
	return assert_test_true(healed.is_empty() and port.records.is_empty(), "Bonus expiry must emit neither healing signals nor resolved gameplay events")

func test_temporary_keyword_effects() -> bool:
	"""Test that keywords granted until end of turn are properly removed"""
	print("=== Testing Temporary Keyword Effects ===")
	
	# Step 1: Create test creatures - one with activated ability, targets for the effect
	var hersir_card = createCardFromName("Punglynd Hersir", GameZone.e.LOCATION_1_PLAYER_CAMP)
	
	var target_card = createCardFromName("Goblin", GameZone.e.LOCATION_1_PLAYER_CAMP)
	
	# Step 3: Verify target doesn't have Spellshield initially
	var has_spellshield_initial = target_card.has_keyword("Spellshield")
	
	if not assert_test_false(has_spellshield_initial, "Target should not have Spellshield initially"):
		return false
	
	# Step 4: Set up resources and activate Hersir's ability
	setPlayerGold(10)  # Plenty of mana
	
	# Find the activated ability
	var activated_ability = null
	for ability in hersir_card.activated_abilities:
		activated_ability = ability
		break
	
	if not assert_test_not_null(activated_ability, "Hersir should have activated ability"):
		return false

	# Provide explicit preselected targets for the effect.
	activated_ability.effect_parameters["Targets"] = [target_card]
	
	# Step 5: Activate the ability (sacrifices Hersir, grants Spellshield to all creatures)
	print("🎯 Activating Hersir's ability to grant Spellshield...")
	await AbilityManagerAL.activateAbility(hersir_card, activated_ability, game)
	await test_runner.get_tree().process_frame
	
	# Step 6: Verify target now has Spellshield
	var has_spellshield_after = target_card.has_keyword("Spellshield")
	
	if not assert_test_true(has_spellshield_after, "Target should have Spellshield after activation"):
		return false
	
	# Step 7: Verify the effect is tracked on the card itself
	if not assert_test_true(target_card.has_temporary_effects(), "Target card should have temporary effects tracked"):
		return false
	
	if not assert_test_true(target_card.has_temporary_effect(EffectType.Type.ADD_KEYWORD), "Target card should have ADD_KEYWORD temporary effect"):
		return false
	
	var card_temp_effects = target_card.get_temporary_effects_by_duration(TemporaryEffect.Duration.END_OF_TURN)
	if not assert_test_equal(card_temp_effects.size(), 1, "Should have 1 end-of-turn effect on card"):
		return false
	
	print("  ℹ️ ", target_card.temporary_effects.size(), " temporary effect(s) tracked on card")
	
	# Step 8: Trigger end of turn to clean up temporary effects
	print("🔄 Starting new turn to trigger cleanup...")
	await game.onTurnStart()
	await test_runner.get_tree().process_frame
	
	# Step 9: Verify Spellshield was removed
	var has_spellshield_after_turn = target_card.has_keyword("Spellshield")
	
	if not assert_test_false(has_spellshield_after_turn, "Target should not have Spellshield after end of turn"):
		return false
	
	# Step 10: Verify the effect was removed from the card's tracking
	if not assert_test_false(target_card.has_temporary_effects(), "Target card should have no temporary effects after cleanup"):
		return false
	
	if not assert_test_false(target_card.has_temporary_effect(EffectType.Type.ADD_KEYWORD), "Target card should not have ADD_KEYWORD temporary effect after cleanup"):
		return false
	
	print("✅ Temporary keyword effects test passed!")
	return true

func test_growth_spell_pump() -> bool:
	"""Test Growth spell - pump effect that gives +3 power until end of turn"""
	print("=== Testing Growth Spell (Pump Effect) ===")
	
	# Step 1: Create Growth spell and a target creature
	var growth_card = createCardFromName("Growth", GameZone.e.HAND_PLAYER)
	
	var target_creature: CardData = createCardFromName("Goblin", GameZone.e.LOCATION_1_PLAYER_CAMP)
	
	# Step 2: Place target in play and spell in hand
	setPlayerGold(10)
	
	# Step 3: Record initial power
	var initial_power = target_creature.power
	var selections = MatchSelections.CardPlaySelections.new()
	selections.add_spell_target(target_creature)
	
	await game.tryPlayCard(growth_card, GameZone.e.LOCATION_1_PLAYER_CAMP, selections)
	await test_runner.get_tree().process_frame
	
	# Step 5: Verify power was increased by 3
	var boosted_power = target_creature.power
	if not assert_test_equal(boosted_power, initial_power + 3, "Power should be increased by 3"):
		return false
	
	# Step 6: Verify temporary effect is tracked
	if not assert_test_true(target_creature.has_temporary_effects(), "Should have temporary effect"):
		return false
	
	if not assert_test_true(target_creature.has_temporary_effect(EffectType.Type.PUMP), "Should have temporary PUMP effect"):
		return false
	
	var temp_effects = target_creature.get_temporary_effects_by_duration(TemporaryEffect.Duration.END_OF_TURN)
	if not assert_test_equal(temp_effects.size(), 2, "Should track independent power and toughness end-of-turn effects"):
		return false
	
	# Step 7: Verify Growth spell went to graveyard
	if not assertCardExists("Growth", "graveyard"):
		return false
	
	# Step 8: End turn to trigger cleanup
	print("🔄 Ending turn to test power boost removal...")
	await game.onTurnStart()
	await test_runner.get_tree().process_frame
	
	# Step 9: Verify power returned to original value
	var final_power = target_creature.power
	if not assert_test_equal(final_power, initial_power, "Power should return to original after end of turn"):
		return false
	
	print("  Final power after cleanup: ", final_power)
	
	# Step 10: Verify temporary effect was removed
	if not assert_test_false(target_creature.has_temporary_effects(), "Should have no temporary effects after cleanup"):
		return false
	
	if not assert_test_false(target_creature.has_temporary_effect(EffectType.Type.PUMP), "Should have no PUMP effect after cleanup"):
		return false
	
	print("✅ Growth spell pump effect test passed!")
	return true

func test_change_art_effect_targets_and_parameters() -> bool:
	var effect: Effect = EffectFactory.create_effect(EffectType.Type.CHANGE_ART)
	if not assert_test_false(effect.validate_parameters({}) or effect.validate_parameters({"Art": " "}) or effect.validate_parameters({"Art": 1}), "Artwork effects must reject missing, empty, and non-string image names"):
		return false
	var source: CardData = createCardFromName("Punglynd Child", GameZone.e.LOCATION_1_PLAYER_CAMP)
	var other: CardData = createCardFromName("Punglynd Child", GameZone.e.LOCATION_2_PLAYER_CAMP)
	var untouched: CardData = createCardFromName("Punglynd Child", GameZone.e.LOCATION_3_PLAYER_CAMP)
	var original_art: Texture2D = untouched.cardArt
	var result: OperationResult = await EffectFactory.execute_effect(EffectType.Type.CHANGE_ART, {
		"Art": "Punglynd Child grownup", "Targets": [source, other]
	}, source, game)
	if not assert_test_true(result.success and result.affected_cards == [source, other], "The reusable effect must report each changed target"):
		return false
	if not assert_test_true(source.cardArt == other.cardArt and source.cardArt != original_art and untouched.cardArt == original_art, "Artwork replacement must only affect selected instances"):
		return false
	if not assert_test_equal(source.power, 0, "Changing art must not change power"):
		return false
	var ability: ActivatedAbility = CardLoaderAL.parse_activated_ability(
		"AB$ ChangeArt | Target$ Self | Art$ Punglynd Child", {}, source)
	if not assert_test_true(await game.runtime.abilities.activateAbility(source, ability, game.runtime), "Activated ChangeArt abilities must parse and execute the same image parameter"):
		return false
	return assert_test_equal(source.cardArt, original_art, "An activated artwork effect must be able to restore another named image")

func test_punglynd_child_growup():
	var fighter: CardData = createCardFromName("Punglynd Child", GameZone.e.COMBAT_PLAYER_1)
	var defender: CardData = createCardFromName("Punglynd Child", GameZone.e.COMBAT_OPPONENT_1, false)
	var camper: CardData = createCardFromName("Punglynd Child", GameZone.e.LOCATION_1_PLAYER_CAMP)
	var other: CardData = createCardFromName("Punglynd Child", GameZone.e.COMBAT_PLAYER_2)
	var original_art: Texture2D = camper.cardArt
	var grownup_art: Texture2D = CardLoaderAL.load_card_art("Punglynd Child grownup")
	if not assert_test_not_null(grownup_art, "The grown-up JPEG artwork must load by its extensionless name"):
		return false
	var damage_notices: Array[CardData] = []
	game.damage_dealt.connect(func(card: CardData, _context: Dictionary) -> void: damage_notices.append(card))
	await game.resolve_combat_for_zone(GameZone.e.COMBAT_PLAYER_1)
	for card: CardData in [fighter, defender]:
		if not assert_test_true("Grown-up" in card.subtypes, "Both frontlines must grow up after participating, even with zero power"):
			return false
		if not assert_test_equal(card.cardArt, grownup_art, "Both controllers' fighting Children must switch to grown-up artwork"):
			return false
	if not assert_test_true(camper.cardArt == original_art and other.cardArt == original_art, "Uninvolved Children must keep their original artwork"):
		return false
	if not assert_test_equal([fighter.current_zone, defender.current_zone],
			[GameZone.e.LOCATION_1_PLAYER_CAMP, GameZone.e.LOCATION_1_OPPONENT_CAMP],
			"Fought must remain true for the ending combat after survivors return to Camp"):
		return false
	if not assert_test_true(damage_notices.is_empty(), "Fighting must not require dealing damage"):
		return false
	if not assert_test_false("Grown-up" in camper.subtypes or "Grown-up" in other.subtypes, "Camp creatures and another location's frontline did not fight this combat"):
		return false
	for card: CardData in [fighter, defender]:
		for effect: TemporaryEffect in card.temporary_effects.duplicate():
			card.clear_temporary_effect(effect)
		if not assert_test_false("Grown-up" in card.subtypes, "Remove the first growth effect to detect stale participation retriggering"):
			return false
	await game.resolve_combat_for_zone(GameZone.e.COMBAT_PLAYER_2)
	if not assert_test_false("Grown-up" in fighter.subtypes or "Grown-up" in defender.subtypes, "Fighting in a previous location must not qualify for a later combat's trigger"):
		return false
	if not assert_test_true("Grown-up" in other.subtypes, "An unopposed frontline creature still fought when its own combat resolved"):
		return false
	return assert_test_false(game.combat.did_fight(fighter), "Participation must be scoped to the ending combat, not sticky turn history")

func test_child_art_trigger_filters_subtype_and_card() -> bool:
	var first: CardData = createCardFromName("Punglynd Child", GameZone.e.LOCATION_1_PLAYER_CAMP)
	var other: CardData = createCardFromName("Punglynd Child", GameZone.e.LOCATION_2_PLAYER_CAMP)
	var opponent: CardData = createCardFromName("Punglynd Child", GameZone.e.LOCATION_1_OPPONENT_CAMP, false)
	var original: Texture2D = first.getArt()
	var grownup: Texture2D = CardLoaderAL.load_card_art("Punglynd Child grownup")
	var notices: Array[Dictionary] = []
	game.runtime.subtype_added.connect(func(card: CardData, context: Dictionary) -> void:
		notices.append({"card": card, "subtype": context.get("subtype")}))
	await EffectFactory.execute_effect(EffectType.Type.ADD_TYPE, {
		"Targets": [first], "Types": "Scout", "Duration": "Permanent"
	}, first, game)
	await game.resolve_queue()
	if not assert_test_equal(first.getArt(), original, "Adding another subtype must not grow the Child's artwork"):
		return false
	for child: CardData in [first, opponent]:
		await EffectFactory.execute_effect(EffectType.Type.ADD_TYPE, {
			"Targets": [child], "Types": "Grown-up", "Duration": "Permanent"
		}, other, game)
		await game.resolve_queue()
		if not assert_test_equal(child.getArt(), grownup, "Any source adding Grown-up must trigger that Child's artwork for either controller"):
			return false
	if not assert_test_equal(other.getArt(), original, "The source and uninvolved Child must keep their original art"):
		return false
	if not assert_test_equal(notices.size(), 3, "Only actual subtype additions must emit notifications"):
		return false
	await EffectFactory.execute_effect(EffectType.Type.ADD_TYPE, {
		"Targets": [first], "Types": "Grown-up", "Duration": "Permanent"
	}, first, game)
	await game.resolve_queue()
	return assert_test_equal(notices.size(), 3, "Adding an already present subtype must not emit a new addition event")

func _make_elder_test_child(zone: GameZone.e, owned: bool = true, controlled: bool = true, token: bool = true, grown_up: bool = false, card_name: String = "Punglynd Child") -> CardData:
	var child: CardData = createCardFromName("Punglynd Child", zone, owned)
	if not child:
		return null
	child.cardName = card_name
	child.playerOwned = owned
	child.playerControlled = controlled
	child.isToken = token
	if grown_up:
		child.addSubtype("Grown-up")
	return child

func _connect_elder_selection_response(response: String, selected_card: CardData, observations: Array) -> void:
	var on_selection: Callable = func() -> void:
		var selection: PlayerSelection = game.selection_manager.current_selection as PlayerSelection
		if not selection:
			return
		observations.append({
			"pool": selection.possible_cards.duplicate(),
			"optional": selection.request.is_optional,
		})
		if response == "select":
			selection.try_select_card(selected_card)
			game.selection_manager.call_deferred("validate_selection")
		elif response == "decline":
			game.selection_manager.call_deferred("validate_selection")
		else:
			game.interactions.call_deferred("cancel_current")
	game.selection_manager.selection_started.connect(on_selection, CONNECT_ONE_SHOT)

func test_elder_growth_changes_only_the_selected_child_art() -> bool:
	var first: CardData = _make_elder_test_child(GameZone.e.LOCATION_1_PLAYER_CAMP)
	var second: CardData = _make_elder_test_child(GameZone.e.LOCATION_2_PLAYER_CAMP)
	var opponent: CardData = _make_elder_test_child(GameZone.e.LOCATION_1_OPPONENT_CAMP, false, false)
	var original: Texture2D = first.getArt()
	var grownup: Texture2D = CardLoaderAL.load_card_art("Punglynd Child grownup")
	var elder: CardData = createCardFromName("Punglynd Elder", GameZone.e.HAND_PLAYER)
	var selection_observations: Array = []
	_connect_elder_selection_response("select", second, selection_observations)
	if not assert_test_true(await game.runtime.casting.play(elder, GameZone.e.LOCATION_3_PLAYER_CAMP, null, false), "Elder must enter through real casting"):
		return false
	if not assert_test_equal(selection_observations.size(), 1, "Elder must ask the player to choose when an eligible Child exists"):
		return false
	if not assert_test_equal(selection_observations[0]["pool"], [first, second], "The choice must include controlled eligible tokens and exclude the opposing token"):
		return false
	if not assert_test_true(selection_observations[0]["optional"], "Elder's growth selection must be optional"):
		return false
	if not assert_test_true("Grown-up" in second.subtypes and "Grown-up" not in first.subtypes, "Elder must grow the explicitly selected Child, not a random one"):
		return false
	if not assert_test_equal([first.getArt(), second.getArt()], [original, grownup], "Only the selected Child must change artwork"):
		return false
	await game.execute_move_card(elder, GameZone.e.GRAVEYARD_PLAYER)
	await game.resolve_queue()
	if not assert_test_equal([first.getArt(), second.getArt()], [original, grownup], "Elder's death must not change Child artwork"):
		return false
	if not assert_test_true(opponent.getArt() == original and not "Grown-up" in opponent.subtypes, "Elder must not grow an opposing Child"):
		return false
	var children: Array[CardData] = game.game_data.get_cards_in_play().filter(
		func(card: CardData) -> bool: return card.cardName == "Punglynd Child")
	return assert_test_equal(children.size(), 3, "Successful growth must not create fallback tokens")

func test_elder_selection_includes_controlled_token_even_when_owned_by_opponent() -> bool:
	var controlled_opponent_owned: CardData = _make_elder_test_child(
		GameZone.e.LOCATION_2_PLAYER_CAMP, false, true)
	var opponent_controlled_player_owned: CardData = _make_elder_test_child(
		GameZone.e.LOCATION_1_OPPONENT_CAMP, true, false)
	var grown_up: CardData = _make_elder_test_child(
		GameZone.e.LOCATION_3_PLAYER_CAMP, true, true, true, true)
	var non_token: CardData = _make_elder_test_child(
		GameZone.e.LOCATION_1_PLAYER_CAMP, true, true, false)
	var wrong_name: CardData = _make_elder_test_child(
		GameZone.e.LOCATION_2_PLAYER_CAMP, true, true, true, false, "Punglynd Child Echo")
	var original: Texture2D = controlled_opponent_owned.getArt()
	var elder: CardData = createCardFromName("Punglynd Elder", GameZone.e.HAND_PLAYER)
	var selection_observations: Array = []
	_connect_elder_selection_response("select", controlled_opponent_owned, selection_observations)
	if not assert_test_true(await game.runtime.casting.play(elder, GameZone.e.LOCATION_3_PLAYER_CAMP, null, false), "Elder must enter through real casting"):
		return false
	if not assert_test_equal(selection_observations.size(), 1, "Elder should present one choice for the eligible token"):
		return false
	if not assert_test_equal(selection_observations[0]["pool"], [controlled_opponent_owned], "SourceCtrl, Token, exact name, and !Grown-up must all constrain Elder's choice"):
		return false
	if not assert_test_true(selection_observations[0]["optional"], "The eligible-target selection remains optional"):
		return false
	if not assert_test_true("Grown-up" in controlled_opponent_owned.subtypes, "A controlled token is eligible regardless of who owns it"):
		return false
	if not assert_test_true(not "Grown-up" in opponent_controlled_player_owned.subtypes, "A player-owned token controlled by the opponent must be excluded"):
		return false
	if not assert_test_true("Grown-up" in grown_up.subtypes, "An already grown-up token must remain unchanged"):
		return false
	if not assert_test_false("Grown-up" in non_token.subtypes, "A same-named non-token Child must be excluded"):
		return false
	if not assert_test_false("Grown-up" in wrong_name.subtypes, "A differently named Punglynd token must be excluded"):
		return false
	if not assert_test_equal(controlled_opponent_owned.getArt(), CardLoaderAL.load_card_art("Punglynd Child grownup"), "The selected eligible token must receive the grown-up art effect"):
		return false
	if not assert_test_equal(opponent_controlled_player_owned.getArt(), original, "The excluded opposing token must retain its original art"):
		return false
	var created_tokens: Array[CardData] = game.game_data.get_cards_in_play().filter(
		func(card: CardData) -> bool: return card.isToken and card.cardName == "Punglynd Child" and card not in [
			controlled_opponent_owned, opponent_controlled_player_owned, grown_up])
	return assert_test_equal(created_tokens.size(), 0, "Choosing an eligible token must not create Elder's fallback token")

func test_elder_decline_with_eligible_child_creates_token() -> bool:
	var child: CardData = _make_elder_test_child(GameZone.e.LOCATION_1_PLAYER_CAMP)
	var elder: CardData = createCardFromName("Punglynd Elder", GameZone.e.HAND_PLAYER)
	var tokens_before: int = game.game_data.get_cards_in_play().filter(
		func(card: CardData) -> bool: return card.isToken and card.cardName == "Punglynd Child").size()
	var selection_observations: Array = []
	_connect_elder_selection_response("decline", null, selection_observations)
	if not assert_test_true(await game.runtime.casting.play(elder, GameZone.e.LOCATION_2_PLAYER_CAMP, null, false), "Elder must enter through real casting"):
		return false
	if not assert_test_equal(selection_observations.size(), 1, "An eligible Child must produce an optional selection prompt"):
		return false
	if not assert_test_equal(selection_observations[0]["pool"], [child], "The decline prompt must contain the eligible Child"):
		return false
	if not assert_test_true(selection_observations[0]["optional"], "The player must be allowed to decline Elder's growth"):
		return false
	if not assert_test_false("Grown-up" in child.subtypes, "Declining must leave the eligible Child unchanged"):
		return false
	var tokens_after: Array[CardData] = game.game_data.get_cards_in_play().filter(
		func(card: CardData) -> bool: return card.isToken and card.cardName == "Punglynd Child")
	if not assert_test_equal(tokens_after.size(), tokens_before + 1, "Declining with an eligible Child must create one fallback token"):
		return false
	var fallback: CardData = tokens_after.back()
	if not assert_test_true(not "Grown-up" in fallback.subtypes, "The fallback Child token must not be grown-up"):
		return false
	return assert_test_equal(fallback.current_zone, GameZone.e.LOCATION_2_PLAYER_CAMP, "The fallback token must enter beside Elder")

func test_elder_no_eligible_child_creates_fallback_token() -> bool:
	_make_elder_test_child(GameZone.e.LOCATION_1_PLAYER_CAMP, true, true, true, true)
	_make_elder_test_child(GameZone.e.LOCATION_2_PLAYER_CAMP, true, true, false)
	_make_elder_test_child(GameZone.e.LOCATION_1_OPPONENT_CAMP, false, false)
	var elder: CardData = createCardFromName("Punglynd Elder", GameZone.e.HAND_PLAYER)
	var tokens_before: int = game.game_data.get_cards_in_play().filter(
		func(card: CardData) -> bool: return card.isToken and card.cardName == "Punglynd Child").size()
	var selection_observations: Array = []
	_connect_elder_selection_response("cancel", null, selection_observations)
	if not assert_test_true(await game.runtime.casting.play(elder, GameZone.e.LOCATION_2_PLAYER_CAMP, null, false), "Elder must enter through real casting"):
		return false
	if not assert_test_true(selection_observations.is_empty(), "Elder must not prompt when all Children are grown-up, non-token, or opponent-controlled"):
		return false
	var tokens_after: Array[CardData] = game.game_data.get_cards_in_play().filter(
		func(card: CardData) -> bool: return card.isToken and card.cardName == "Punglynd Child")
	if not assert_test_equal(tokens_after.size(), tokens_before + 1, "No eligible target must run the fallback and create a Child token"):
		return false
	return assert_test_true(not "Grown-up" in tokens_after.back().subtypes, "The no-target fallback must create an ordinary Child")

func test_elder_cancelled_growth_does_not_create_fallback() -> bool:
	var child: CardData = _make_elder_test_child(GameZone.e.LOCATION_1_PLAYER_CAMP)
	var elder: CardData = createCardFromName("Punglynd Elder", GameZone.e.HAND_PLAYER)
	var tokens_before: int = game.game_data.get_cards_in_play().filter(
		func(card: CardData) -> bool: return card.isToken and card.cardName == "Punglynd Child").size()
	var selection_observations: Array = []
	_connect_elder_selection_response("cancel", null, selection_observations)
	if not assert_test_true(await game.runtime.casting.play(elder, GameZone.e.LOCATION_2_PLAYER_CAMP, null, false), "Cancelling the choice must not undo Elder's entry"):
		return false
	if not assert_test_equal(selection_observations.size(), 1, "Eligible growth must reach the player's selection"):
		return false
	if not assert_test_true(selection_observations[0]["optional"], "Cancellation case must use Elder's optional prompt"):
		return false
	if not assert_test_false("Grown-up" in child.subtypes, "Cancelling must not apply the subtype effect"):
		return false
	var tokens_after: int = game.game_data.get_cards_in_play().filter(
		func(card: CardData) -> bool: return card.isToken and card.cardName == "Punglynd Child").size()
	if not assert_test_equal(tokens_after, tokens_before, "Cancelling the selection must not be treated as a decline or create a fallback"):
		return false
	return assert_test_false(game.selection_manager.is_selecting(), "Cancellation must clean up Elder's selection state")

func test_add_type_player_choice_without_optional_flag_remains_mandatory() -> bool:
	var child: CardData = _make_elder_test_child(GameZone.e.LOCATION_1_PLAYER_CAMP)
	var other_child: CardData = _make_elder_test_child(GameZone.e.LOCATION_3_PLAYER_CAMP)
	var source: CardData = createCardFromName("Punglynd Elder", GameZone.e.LOCATION_2_PLAYER_CAMP)
	var selection_observations: Array = []
	var on_selection: Callable = func() -> void:
		var selection: PlayerSelection = game.selection_manager.current_selection as PlayerSelection
		if not selection:
			return
		selection_observations.append({
			"pool": selection.possible_cards.duplicate(),
			"optional": selection.request.is_optional,
		})
		selection.try_select_card(child)
		game.selection_manager.call_deferred("validate_selection")
	game.selection_manager.selection_started.connect(on_selection, CONNECT_ONE_SHOT)
	await EffectFactory.execute_effect(EffectType.Type.ADD_TYPE, {
		"ValidCard": "SourceCtrl+Token+Name<Punglynd Child>+!Grown-up",
		"Types": "Grown-up", "Duration": "Permanent", "Choice": "Player", "NumCard": 1,
	}, source, game)
	await game.resolve_queue()
	if not assert_test_equal(selection_observations.size(), 1, "A Player AddType choice must still ask for its target"):
		return false
	if not assert_test_equal(selection_observations[0]["pool"], [child, other_child], "Mandatory AddType must retain its matching target pool"):
		return false
	if not assert_test_false(selection_observations[0]["optional"], "AddType without Optional$ true must remain mandatory"):
		return false
	if not assert_test_true("Grown-up" in child.subtypes, "The selected mandatory AddType target must receive its subtype"):
		return false
	return assert_test_false("Grown-up" in other_child.subtypes, "Mandatory selection must affect only the chosen target")

func test_elder_creates_token_on_entry_but_not_death() -> bool:
	var elder: CardData = createCardFromName("Punglynd Elder", GameZone.e.HAND_PLAYER)
	if not assert_test_true(await game.runtime.casting.play(elder, GameZone.e.LOCATION_2_PLAYER_CAMP, null, false), "Elder must really be played to the middle battlefield"):
		return false
	var children: Array[CardData] = game.game_data.get_cards_in_play().filter(
		func(card: CardData) -> bool: return card.cardName == "Punglynd Child")
	if not assert_test_equal(children.size(), 1, "Elder's actual entry fallback must create one child"):
		return false
	if not assert_test_true(children[0].isToken and not "Grown-up" in children[0].subtypes and children[0].getArt() == CardLoaderAL.load_card_art("Punglynd Child"), "Fallback must create an ordinary Child token without grown-up artwork"):
		return false
	if not assert_test_equal(children[0].current_zone, GameZone.e.LOCATION_2_PLAYER_CAMP, "Entry token must appear beside Elder, not in the leftmost camp"):
		return false
	await game.execute_move_card(children[0], GameZone.e.EXILE_PLAYER)
	await game.execute_move_card(elder, GameZone.e.COMBAT_PLAYER_3)
	await game.execute_move_card(elder, GameZone.e.GRAVEYARD_PLAYER)
	await game.resolve_queue()
	children.assign(game.game_data.get_cards_in_play().filter(
		func(card: CardData) -> bool: return card.cardName == "Punglynd Child"))
	return assert_test_equal(children.size(), 0, "Elder's death must not create a fallback Child")

func test_token_creation_defaults_follow_creator_for_both_sides() -> bool:
	for player_side: bool in [true, false]:
		for index: int in range(3):
			var source: CardData = _rest_scenario_creature("Token Location Source", GameZone.combat_zone_for(index, player_side), player_side)
			var result: OperationResult = await EffectFactory.execute_effect(EffectType.Type.CREATE_TOKEN, {
				"TokenScript": "Punglynd Child"
			}, source, game)
			if not assert_test_equal(result.affected_cards.size(), 1, "Default token effect must create one card"):
				return false
			if not assert_test_equal(result.affected_cards[0].current_zone, GameZone.camp_zone_for(index, player_side), "Tokens must use their creator's location on either side, entering Camp rather than the frontline"):
				return false
			var explicit: OperationResult = await EffectFactory.execute_effect(EffectType.Type.CREATE_TOKEN, {
				"TokenScript": "Bone", "Destination": "Graveyard"
			}, source, game)
			var expected: GameZone.e = GameZone.e.GRAVEYARD_PLAYER if player_side else GameZone.e.GRAVEYARD_OPPONENT
			if not assert_test_equal(explicit.affected_cards[0].current_zone, expected, "Explicit destinations must override the creator's battlefield"):
				return false
			var explicit_zone: OperationResult = await EffectFactory.execute_effect(EffectType.Type.CREATE_TOKEN, {
				"TokenScript": "Bone", "DestinationZone": GameZone.camp_zone_for(0, player_side)
			}, source, game)
			if not assert_test_equal(explicit_zone.affected_cards[0].current_zone, GameZone.camp_zone_for(0, player_side), "Explicit destination enums must not be overwritten by creator location"):
				return false
	return true

func test_token_creating_spell_uses_cast_battlefield() -> bool:
	for player_side: bool in [true, false]:
		var template := CardData.new()
		template.cardName = "Location Token Spell"
		template.addType(CardData.CardType.SPELL)
		template.spell_effects = [{"effect_type": EffectType.Type.CREATE_TOKEN,
			"effect_parameters": {"TokenScript": "Punglynd Child"}}]
		var hand: GameZone.e = GameZone.e.HAND_PLAYER if player_side else GameZone.e.HAND_CONTROL
		var spell: CardData = game.createCardData(template, hand, player_side)
		var selections := MatchSelections.CardPlaySelections.new()
		var result: OperationResult = await game.runtime.casting.pay_and_play(
			spell, selections, false, GameZone.combat_zone_for(1, player_side))
		if not assert_test_true(result.success, "The spell must resolve through the real casting path"):
			return false
		var children: Array[CardData] = game.game_data.get_cards_in_zone(GameZone.camp_zone_for(1, player_side))
		if not assert_test_true(children.any(func(card: CardData) -> bool: return card.isToken and card.cardName == "Punglynd Child"), "Spell tokens must use the chosen battlefield even though the spell remains in hand during its effects"):
			return false
		if not assert_test_equal(spell.current_zone, GameZone.e.GRAVEYARD_PLAYER if player_side else GameZone.e.GRAVEYARD_OPPONENT, "Location context must not change spell cleanup"):
			return false
	return true

func test_punglynd_child_does_not_grow_from_advance_then_retreat() -> bool:
	var child: CardData = createCardFromName("Punglynd Child", GameZone.e.LOCATION_1_PLAYER_CAMP)
	await game.tryMoveCard(child, game.game_view.combat_zones[0])
	await game.get_tree().process_frame
	await game.tryMoveCard(child, game.game_view.combat_zones[0].ally_camp)
	if not assert_test_true(child.hasAttackedThisTurn and child.current_zone == GameZone.e.LOCATION_1_PLAYER_CAMP, "The child must really advance then retreat before resolution"):
		return false
	await game.resolve_combat_for_zone(GameZone.e.COMBAT_PLAYER_1)
	if not assert_test_false("Grown-up" in child.subtypes, "Advancing is not fighting if the creature leaves the frontline before combat resolves"):
		return false
	return true

func test_replace_with_insufficient_gold() -> bool:
	"""Test that Replace mechanism allows playing cards when player has insufficient gold but valid targets"""
	setPlayerGold(0)
	
	# Create a valid replacement target and a creature with a replacement cost.
	var child_card: CardData = create_replace_test_target()
	var childbearer_card: CardData = create_replace_test_card()
	
	# Step 4: Verify the card has Replace option available
	if not assert_test_true(game.runtime.payment.hasReplaceOption(childbearer_card), "Creature should have a Replace option with valid targets"):
		return false
	
	# The target's cost and additional reduction reduce the cost from 2 to 0.
	var replace_cost = game.runtime.payment.calculateReplaceCost(childbearer_card, child_card)
	if not assert_test_equal(replace_cost, 0, "Replace cost with Grown-up should be zero"):
		return false
	
	# Step 6: Verify the card is castable (should be true even with 0 gold due to Replace)
	if not assert_test_true(game.runtime.payment.isCardCastable(childbearer_card), "Creature should be castable with Replace"):
		return false
	
	# Step 7: Store initial counts
	var initial_hand_count = game.game_data.get_cards_in_zone(GameZone.e.HAND_PLAYER).size()
	var initial_base_count = game.game_data.get_cards_in_zone(GameZone.e.LOCATION_1_PLAYER_CAMP).size()
	
	# Step 8: Use pre-selection system to specify Replace target
	print("🎮 Starting card play with Replace mechanism using pre-selection...")
	
	var selections = MatchSelections.CardPlaySelections.new()
	selections.set_replace_target(child_card)
	
	# Step 9: Try to play the card using Replace with pre-selections
	await game.tryPlayCard(childbearer_card, GameZone.e.LOCATION_1_PLAYER_CAMP, selections)
	print("✅ Card play with Replace completed")
	await test_runner.get_tree().process_frame
	var final_hand_count = game.game_data.get_cards_in_zone(GameZone.e.HAND_PLAYER).size()
	var final_base_count = game.game_data.get_cards_in_zone(GameZone.e.LOCATION_1_PLAYER_CAMP).size()
	
	if not assert_test_equal(final_hand_count, initial_hand_count - 1, "Hand count should decrease by 1"):
		return false
	
	if not assert_test_equal(final_base_count, initial_base_count, "Replacing one creature should leave the camp count unchanged"):
		return false
	
	# Verify the replacement creature is in play.
	var cards_in_base = game.game_data.get_cards_in_zone(GameZone.e.LOCATION_1_PLAYER_CAMP)
	var childbearer_in_play = false
	for card_data in cards_in_base:
		if card_data == childbearer_card:
			childbearer_in_play = true
			break
	
	if not assert_test_true(childbearer_in_play, "Replacement creature should be in play"):
		return false
	
	# Step 11: Verify player still has 0 gold (Replace cost was 0)
	if not assert_test_equal(game.game_data.player_gold.getValue(), 0, "Player should still have 0 gold after Replace"):
		return false
	
	# Step 12: Verify the original child is no longer in play (was replaced)
	var child_still_in_play = false
	for card_data in cards_in_base:
		if card_data == child_card:
			child_still_in_play = true
			break
	
	if not assert_test_false(child_still_in_play, "Original creature should no longer be in play"):
		return false
	
	return true



func test_eyepatch_cast_from_deck():
	"""Test Eyepatch the Pirate casting itself from deck when another goblin enters play"""
	
	# Step 1: Get Eyepatch card data and add it to deck
	createCardFromName("Eyepatch the Pirate", GameZone.e.DECK_PLAYER)
	# Step 2: Give player gold and create a goblin token to play
	setPlayerGold(10)
	var goblin_token = createCardFromName("Goblin", GameZone.e.HAND_PLAYER)
	
	# Step 3: Count cards in play before
	var initial_base_count = game.game_data.get_cards_in_zone(GameZone.e.LOCATION_1_PLAYER_CAMP).size()
	
	# Step 4: Play the goblin token - this should trigger Eyepatch from deck
	await game.tryPlayCard(goblin_token, GameZone.e.LOCATION_1_PLAYER_CAMP)
	
	# Wait for trigger resolution
	await test_runner.get_tree().create_timer(0.5).timeout
	
	# Step 5: Verify Eyepatch is no longer in deck
	var eyepatch_in_deck = game.game_data.get_cards_in_zone(GameZone.e.DECK_PLAYER).any(func(card): return card.cardName == "Eyepatch the Pirate")
	if not assert_test_false(eyepatch_in_deck, "Eyepatch should have been removed from deck"):
		return false
	
	# Step 6: Verify Eyepatch is now on battlefield
	var cards_in_play = game.game_data.get_cards_in_zone(GameZone.e.LOCATION_1_PLAYER_CAMP)
	var eyepatch_in_play = cards_in_play.any(func(card_data): return card_data.cardName == "Eyepatch the Pirate")
	if not assert_test_true(eyepatch_in_play, "Eyepatch should be on battlefield"):
		return false
	
	# Step 7: Verify both cards are in play (Goblin + Eyepatch)
	var final_base_count = cards_in_play.size()
	if not assert_test_equal(final_base_count, initial_base_count + 2, "Should have 2 new cards (Goblin + Eyepatch)"):
		return false
	return true

func test_goblin_emblem_replacement_effect():
	"""Test Goblin Emblem replacement effect - creating extra tokens, then removing effect when destroyed"""
	
	# Step 1: Give player plenty of gold
	setPlayerGold(99)
	
	# Step 2: Create and play Goblin Emblem (capture reference)
	var goblin_emblem = createCardFromName("Goblin Emblem", GameZone.e.LOCATION_1_PLAYER_CAMP)
	
	# Step 3: Create and play first Goblin Pair
	var goblin_pair_1 = createCardFromName("Goblin pair", GameZone.e.HAND_PLAYER)
	
	await game.tryPlayCard(goblin_pair_1, GameZone.e.LOCATION_1_PLAYER_CAMP)
	
	# Step 4: Count all cards in play
	var all_cards = game.game_data.get_cards_in_zone(GameZone.e.LOCATION_1_PLAYER_CAMP)
	var total_cards = all_cards.size()
	# Step 5: Count Goblin tokens specifically
	var goblin_tokens = all_cards.filter(func(card_data): 
		return card_data.cardName.to_lower() == "goblin" and card_data.isToken
	)
	var token_count = goblin_tokens.size()
	
	print("📊 Goblin tokens created (with emblem): ", token_count)
	
	# Step 6: Verify 2 Goblin tokens were created (1 base + 1 from replacement effect)
	if not assert_test_equal(token_count, 2, "Should have created 2 Goblin tokens (1 base + 1 from Goblin Emblem)"):
		return false
	print("✅ Correct number of tokens created with emblem active")
	
	# Step 7: Verify total cards (Goblin Emblem + Goblin Pair + 2 Goblin tokens = 4)
	if not assert_test_equal(total_cards, 4, "Should have Goblin Emblem + Goblin Pair + 2 tokens"):
		return false
	
	# Step 8: Destroy the Goblin Emblem (move to graveyard)
	print("🗑️ Destroying Goblin Emblem...")
	await game.execute_move_card(goblin_emblem, GameZone.e.GRAVEYARD_PLAYER)
	await test_runner.get_tree().process_frame
	
	# Step 9: Verify Goblin Emblem is in graveyard
	var emblem_in_graveyard = game.game_data.get_cards_in_zone(GameZone.e.GRAVEYARD_PLAYER).has(goblin_emblem)
	if not assert_test_true(emblem_in_graveyard, "Goblin Emblem should be in graveyard"):
		return false
	print("✅ Goblin Emblem moved to graveyard")
	
	# Step 10: Play a second Goblin Pair
	print("🃏 Playing second Goblin Pair without emblem...")
	var goblin_pair_2 = createCardFromName("Goblin pair", GameZone.e.HAND_PLAYER)
	await game.tryPlayCard(goblin_pair_2, GameZone.e.LOCATION_1_PLAYER_CAMP)
	await test_runner.get_tree().process_frame
	
	# Step 11: Count Goblin tokens again (should only have 1 more, not 2)
	var all_cards_after = game.game_data.get_cards_in_zone(GameZone.e.LOCATION_1_PLAYER_CAMP)
	var goblin_tokens_after = all_cards_after.filter(func(card_data): 
		return card_data.cardName.to_lower() == "goblin" and card_data.isToken
	)
	var token_count_after = goblin_tokens_after.size()
	
	print("📊 Total Goblin tokens after second pair: ", token_count_after)
	
	# Step 12: Verify only 3 total Goblin tokens (2 from first pair + 1 from second pair)
	if not assert_test_equal(token_count_after, 3, "Should have 3 total Goblin tokens (2 from first + 1 from second, no replacement effect)"):
		return false
	print("✅ Correct - only 1 additional token created without emblem")
	
	print("✅ Goblin Emblem replacement effect test passed!")
	return true

func test_activated_ability_sacrifice_controller_filter() -> bool:
	"""Test activated ability sacrifice costs only count cards controlled by the same controller"""
	var source_card = CardData.new()
	source_card.cardName = "Test Sacrifice Source"
	source_card.playerControlled = true
	source_card.playerOwned = true
	source_card.addType(CardData.CardType.CREATURE)
	game.game_data.add_card_to_zone(source_card, GameZone.e.LOCATION_1_PLAYER_CAMP)

	var activated_ability = ActivatedAbility.new(source_card, EffectType.Type.DRAW)
	activated_ability.with_activation_cost({
		"type": "Sacrifice",
		"target": "Creature",
		"count": 1
	})
	source_card.activated_abilities.append(activated_ability)

	if not assert_test_true(game.runtime.payment.canPayCosts(activated_ability.activation_costs, source_card), "Should be able to pay sacrifice cost with the source creature in play"):
		return false

	var opponent_card = CardData.new()
	opponent_card.cardName = "Opponent Sacrifice Fodder"
	opponent_card.playerControlled = false
	opponent_card.playerOwned = false
	opponent_card.addType(CardData.CardType.CREATURE)
	game.game_data.add_card_to_zone(opponent_card, GameZone.e.COMBAT_OPPONENT_1)

	activated_ability.activation_costs[0]["count"] = 2
	if not assert_test_false(game.runtime.payment.canPayCosts(activated_ability.activation_costs, source_card), "Should not count opponent creatures toward sacrifice costs"):
		return false

	var ally_card = CardData.new()
	ally_card.cardName = "Ally Sacrifice Fodder"
	ally_card.playerControlled = true
	ally_card.playerOwned = true
	ally_card.addType(CardData.CardType.CREATURE)
	game.game_data.add_card_to_zone(ally_card, GameZone.e.LOCATION_1_PLAYER_CAMP)

	if not assert_test_true(game.runtime.payment.canPayCosts(activated_ability.activation_costs, source_card), "Should be able to pay sacrifice cost with two player-controlled creatures"):
		return false

	activated_ability.activation_costs[0]["target"] = "Creature.TestSacrificeType"
	if not assert_test_false(game.runtime.payment.canPayCosts(activated_ability.activation_costs, source_card), "Should not be able to pay subtype-restricted sacrifice cost with no matching creatures"):
		return false

	ally_card.addSubtype("TestSacrificeType")
	if not assert_test_false(game.runtime.payment.canPayCosts(activated_ability.activation_costs, source_card), "Should still fail when only one player-controlled creature matches the subtype"):
		return false

	source_card.addSubtype("TestSacrificeType")
	if not assert_test_true(game.runtime.payment.canPayCosts(activated_ability.activation_costs, source_card), "Should be able to pay subtype-restricted sacrifice cost when both player-controlled creatures match"):
		return false

	return true

func test_draw_ability_with_tap_and_sacrifice() -> bool:
	"""Test a draw ability with tap and sacrifice costs."""
	
	var warcamp_template: CardData = CardLoaderAL.parse_card_data(
		"Name:Test Draw Relic\nTypes:Relic\n" +
		"A:AB$ Draw | Cost$ T Sac<1:Card.Creature+NonToken/Card.Creature+Grown-up> | NumCards$ 1")
	var warcamp_card: CardData = game.createCardData(warcamp_template, GameZone.e.LOCATION_1_PLAYER_CAMP, true)
	
	# Create a token without the Grown-up subtype.
	var child_template: CardData = CardData.new()
	child_template.cardName = "Test Sacrifice Target"
	child_template.addType(CardData.CardType.CREATURE)
	child_template.isToken = true
	var child_card: CardData = game.createCardData(child_template, GameZone.e.LOCATION_1_PLAYER_CAMP, true)
	
	# Add a card to draw.
	game.game_data.get_cards_in_zone(GameZone.e.DECK_PLAYER).clear()
	var deck_template: CardData = CardData.new()
	deck_template.cardName = "Test Draw Card"
	deck_template.addType(CardData.CardType.CREATURE)
	game.createCardData(deck_template, GameZone.e.DECK_PLAYER, true)
	
	# Find the relic's activated ability.
	var activated_ability = null
	if warcamp_card.activated_abilities.size() > 0:
		activated_ability=warcamp_card.activated_abilities[0]
	
	if not assert_test_not_null(activated_ability, "Relic should have an activated ability"):
		return false
	
	# Verify the ability has the correct effect type (Draw)
	var effect_type_str = EffectType.type_to_string(activated_ability.effect_type)
	if not assert_test_equal(effect_type_str, "Draw", "Ability should be Draw effect"):
		return false
	
	# Step 5: Add Grown-up subtype to the child token
	child_card.addSubtype("Grown-up")
	await test_runner.get_tree().process_frame
	
	if not assert_test_true("Grown-up" in child_card.subtypes, "Child should have Grown-up subtype now"):
		return false
	
	# Step 6: Verify ability can be activated
	var can_pay = game.runtime.payment.canPayCosts(activated_ability.activation_costs, warcamp_card)
	if not assert_test_true(can_pay, "Should be able to activate ability with valid sacrifice target"):
		return false
	
	# Step 7: Store initial state
	var initial_hand_count = game.game_data.get_cards_in_zone(GameZone.e.HAND_PLAYER).size()
	var initial_base_count = game.game_data.get_cards_in_zone(GameZone.e.LOCATION_1_PLAYER_CAMP).size()
	
	# Step 8: Create pre-selection for the sacrifice (child token)
	var selections = MatchSelections.CardPlaySelections.new()
	selections.sacrifice_targets.push_back(child_card)
	
	# Activate the ability with pre-selections
	await AbilityManagerAL.activateAbility(warcamp_card, activated_ability, game, selections)
	await test_runner.get_tree().process_frame
	
	# Step 10: Verify child was sacrificed (removed from play)
	var cards_in_base = game.game_data.get_cards_in_zone(GameZone.e.LOCATION_1_PLAYER_CAMP)
	var child_still_in_play = false
	for card_data in cards_in_base:
		if card_data == child_card:
			child_still_in_play = true
			break
	
	if not assert_test_false(child_still_in_play, "Child token should have been sacrificed"):
		return false
	
	# Step 11: Verify base count decreased by 1 (child removed)
	var final_base_count = game.game_data.get_cards_in_zone(GameZone.e.LOCATION_1_PLAYER_CAMP).size()
	if not assert_test_equal(final_base_count, initial_base_count - 1, "Base should have one less card"):
		return false
	
	# Step 12: Verify card was drawn (hand increased by 1)
	var final_hand_count = game.game_data.get_cards_in_zone(GameZone.e.HAND_PLAYER).size()
	if not assert_test_equal(final_hand_count, initial_hand_count + 1, "Hand should increase by 1"):
		return false
	return true

func test_move_effect() -> bool:
	"""Test the MoveCard effect - moves cards between zones"""
	
	# Step 1: Create a dummy card to put in player's graveyard
	var graveyard_card_data = CardData.new()
	graveyard_card_data.cardName = "GraveyardTarget"
	graveyard_card_data.addType(CardData.CardType.CREATURE)  # Must be a Creature to match filter
	graveyard_card_data.playerControlled = true
	graveyard_card_data.playerOwned = true
	game.game_data.add_card_to_zone(graveyard_card_data, GameZone.e.GRAVEYARD_PLAYER)
	
	if not assert_test_equal(game.game_data.get_cards_in_zone(GameZone.e.GRAVEYARD_PLAYER).size(), 1, "Player graveyard should have 1 card"):
		return false
	
	# Step 2: Create Grave Whisperer card (has Strike trigger with Move effect)
	# Create as opponent-controlled since it's an opponent card
	var grave_whisperer = createCardFromName("Grave Whisperer", GameZone.e.HAND_COMMANDER, false)
	game.game_data.commander_gold.setValue(99)
	
	# Step 3: Add to hand first, then play it to trigger enter effects
	await game.tryPlayCard(grave_whisperer, GameZone.e.COMBAT_OPPONENT_1)
	
	# Wait for scene tree to update
	await test_runner.get_tree().process_frame
	
	if not assert_test_equal(game.game_data.get_cards_in_zone(GameZone.e.LOCATION_1_OPPONENT_CAMP).size(), 1, "Should have 1 card in play"):
		return false
	
	# Step 4: Verify initial graveyard state
	var initial_player_graveyard = game.game_data.get_cards_in_zone(GameZone.e.GRAVEYARD_PLAYER).size()
	var initial_opponent_graveyard = game.game_data.get_cards_in_zone(GameZone.e.GRAVEYARD_OPPONENT).size()
	
	if not assert_test_equal(initial_player_graveyard, 1, "Player graveyard should start with 1 card"):
		return false
	if not assert_test_equal(initial_opponent_graveyard, 0, "Opponent graveyard should start empty"):
		return false
	
	# Step 5: Move Grave Whisperer to combat zone slot to trigger Strike
	print("🎮 Moving Grave Whisperer to combat...")
	var combat_zone = game.game_view.combat_zones[0]  # Use first combat zone
	await game.execute_move_card(grave_whisperer, GameZone.e.COMBAT_OPPONENT_1)
	
	# Wait for movement to complete
	await test_runner.get_tree().process_frame
	
	# Step 6: Resolve combat to trigger the Strike ability
	print("🎮 Resolving combat to trigger Strike...")
	# Convert CombatZone to GameZone.e
	var zone_index = game.game_view.get_combat_zones().find(combat_zone)
	var combat_zone_enum := (GameZone.e.COMBAT_OPPONENT_1 + zone_index) as GameZone.e
	await game.resolve_combat_for_zone(combat_zone_enum)
	
	# Step 7: Verify card moved from player to opponent graveyard
	var final_player_graveyard = game.game_data.get_cards_in_zone(GameZone.e.GRAVEYARD_PLAYER).size()
	var final_opponent_graveyard = game.game_data.get_cards_in_zone(GameZone.e.GRAVEYARD_OPPONENT).size()
	
	if not assert_test_equal(final_player_graveyard, 0, "Player graveyard should be empty"):
		return false
	print("✅ Player graveyard emptied")
	
	if not assert_test_equal(final_opponent_graveyard, 1, "Opponent graveyard should have 1 card"):
		return false
	print("✅ Card moved to opponent graveyard")
	
	# Step 8: Verify the moved card is correct
	var moved_card = game.game_data.get_cards_in_zone(GameZone.e.GRAVEYARD_OPPONENT)[0]
	if not assert_test_equal(moved_card.cardName, "GraveyardTarget", "Moved card should be GraveyardTarget"):
		return false
	print("✅ Correct card was moved")
	
	print("✅ Move effect test passed!")
	return true

func test_channeling_three_uses_per_turn():
	"""Test that cards can be channeled 3 times per turn with gold rewards and signal emissions"""
	
	# Step 1: Create 4 goblin cards in hand
	var card1 = createCardFromName("Goblin", GameZone.e.HAND_PLAYER)
	var card2 = createCardFromName("Goblin", GameZone.e.HAND_PLAYER)
	var card3 = createCardFromName("Goblin", GameZone.e.HAND_PLAYER)
	var card4 = createCardFromName("Goblin", GameZone.e.HAND_PLAYER)
	
	# Step 2: Verify initial setup
	if not assertCardCount(4, "hand"):
		return false
	
	# Step 3: Set up signal tracking (use Dictionary to capture by reference)
	var signal_data = {"count": 0}
	var signal_callback = func(card_data: CardData):
		signal_data["count"] += 1
		print("♻️ Signal emitted for: ", card_data.cardName)
	
	game.card_channeled.connect(signal_callback)
	
	# Step 4: Store initial gold
	var initial_gold = game.game_data.player_gold.getValue()
	print("💰 Initial gold: ", initial_gold)
	
	# Step 5: Channel first card - should succeed
	print("\n--- Channeling Card 1 ---")
	var result1 = await game.channel_card(card1)
	if not assert_test_true(result1, "First channel should succeed"):
		game.card_channeled.disconnect(signal_callback)
		return false
	
	# Verify card 1 effects
	if not assertCardCount(3, "hand"):
		game.card_channeled.disconnect(signal_callback)
		return false
	if not assert_test_equal(game.game_data.player_gold.getValue(), initial_gold + 1, "Gold should increase by 1 after first channel"):
		game.card_channeled.disconnect(signal_callback)
		return false
	if not assert_test_equal(signal_data["count"], 1, "Signal should have been emitted once"):
		game.card_channeled.disconnect(signal_callback)
		return false
	if not assert_test_equal(game.game_data.channeling_remaining.value, 2, "Should have 2 channels remaining"):
		game.card_channeled.disconnect(signal_callback)
		return false
	
	# Step 6: Channel second card - should succeed
	print("\n--- Channeling Card 2 ---")
	var result2 = await game.channel_card(card2)
	if not assert_test_true(result2, "Second channel should succeed"):
		game.card_channeled.disconnect(signal_callback)
		return false
	
	# Verify card 2 effects
	if not assertCardCount(2, "hand"):
		game.card_channeled.disconnect(signal_callback)
		return false
	if not assert_test_equal(game.game_data.player_gold.getValue(), initial_gold + 2, "Gold should increase by 2 total"):
		game.card_channeled.disconnect(signal_callback)
		return false
	if not assert_test_equal(signal_data["count"], 2, "Signal should have been emitted twice"):
		game.card_channeled.disconnect(signal_callback)
		return false
	if not assert_test_equal(game.game_data.channeling_remaining.value, 1, "Should have 1 channel remaining"):
		game.card_channeled.disconnect(signal_callback)
		return false
	
	# Step 7: Channel third card - should succeed
	print("\n--- Channeling Card 3 ---")
	var result3 = await game.channel_card(card3)
	if not assert_test_true(result3, "Third channel should succeed"):
		game.card_channeled.disconnect(signal_callback)
		return false
	
	# Verify card 3 effects
	if not assertCardCount(1, "hand"):
		game.card_channeled.disconnect(signal_callback)
		return false
	if not assert_test_equal(game.game_data.player_gold.getValue(), initial_gold + 3, "Gold should increase by 3 total"):
		game.card_channeled.disconnect(signal_callback)
		return false
	if not assert_test_equal(signal_data["count"], 3, "Signal should have been emitted three times"):
		game.card_channeled.disconnect(signal_callback)
		return false
	if not assert_test_equal(game.game_data.channeling_remaining.value, 0, "Should have 0 channels remaining"):
		game.card_channeled.disconnect(signal_callback)
		return false
	
	# Step 8: Try to channel fourth card - should FAIL (no uses remaining)
	print("\n--- Attempting to Channel Card 4 (Should Fail) ---")
	var gold_before_fourth = game.game_data.player_gold.getValue()
	var result4 = await game.channel_card(card4)
	
	if not assert_test_false(result4, "Fourth channel should fail (no uses remaining)"):
		game.card_channeled.disconnect(signal_callback)
		return false
	
	# Verify card 4 stayed in hand
	if not assertCardCount(1, "hand"):
		game.card_channeled.disconnect(signal_callback)
		return false
	
	# Verify card 4 is still the same card
	var remaining_cards = game.game_data.get_cards_in_zone(GameZone.e.HAND_PLAYER)
	if not assert_test_equal(remaining_cards[0], card4, "The remaining card should be card4"):
		game.card_channeled.disconnect(signal_callback)
		return false
	
	# Verify gold did not increase
	if not assert_test_equal(game.game_data.player_gold.getValue(), gold_before_fourth, "Gold should not increase after failed channel"):
		game.card_channeled.disconnect(signal_callback)
		return false
	
	# Verify signal was not emitted again
	if not assert_test_equal(signal_data["count"], 3, "Signal should still be 3 (not emitted for failed channel)"):
		game.card_channeled.disconnect(signal_callback)
		return false
	
	# Cleanup
	game.card_channeled.disconnect(signal_callback)
	
	print("✅ Channeling three-uses-per-turn test passed!")
	return true

func test_elusive_position_swap() -> bool:
	"""Test that Elusive keyword causes position swap when another card enters the same combat zone"""
	print("=== Testing Elusive Position Swap ===")
	
	# Step 1: Create test card templates for Elusive testing
	var elusive_template = CardData.new()
	elusive_template.cardName = "Elusive Test Card"
	elusive_template.addType(CardData.CardType.CREATURE)
	elusive_template.power = 1
	elusive_template.toughness = 1
	elusive_template.goldCost = 1
	elusive_template.text_box = "Elusive"  # Keyword will be parsed by game.createCardData
	
	var regular_template_1 = CardData.new()
	regular_template_1.cardName = "Regular Card 1"
	regular_template_1.addType(CardData.CardType.CREATURE)
	regular_template_1.power = 2
	regular_template_1.toughness = 2
	regular_template_1.goldCost = 1
	
	var regular_template_2 = CardData.new()
	regular_template_2.cardName = "Regular Card 2"
	regular_template_2.addType(CardData.CardType.CREATURE)
	regular_template_2.power = 3
	regular_template_2.toughness = 3
	regular_template_2.goldCost = 1
	
	var dummy_template = CardData.new()
	dummy_template.cardName = "Dummy Card"
	dummy_template.addType(CardData.CardType.CREATURE)
	dummy_template.power = 1
	dummy_template.toughness = 1
	dummy_template.goldCost = 1
	
	# Step 2: Use game.createCardData to properly create cards with all abilities registered
	var elusive_card = game.createCardData(elusive_template, GameZone.e.LOCATION_1_PLAYER_CAMP, true)
	var regular_card_1 = game.createCardData(regular_template_1, GameZone.e.LOCATION_1_PLAYER_CAMP, true)
	var regular_card_2 = game.createCardData(regular_template_2, GameZone.e.LOCATION_1_PLAYER_CAMP, true)
	var dummy_card = game.createCardData(dummy_template, GameZone.e.LOCATION_1_PLAYER_CAMP, true)
	
	# Add keyword abilities via KeywordRegistry (same logic as production CardLoader)
	# Then register each new ability to game signals since createCardData already called subscribe_to_game_signals
	for ability in KeywordRegistry.get_all_abilities_for_card(elusive_card):
		elusive_card.add_ability(ability)
		ability.register_to_game(game)

	print("  ✅ Cards created at battlefield using game.createCardData")
	
	# Step 3: Move elusive and regular cards to combat zone 0
	var combat_zone_0 = game.game_view.combat_zones[0] as CombatZone
	await game.tryMoveCard(elusive_card, combat_zone_0)
	await test_runner.get_tree().process_frame
	await game.tryMoveCard(regular_card_1, combat_zone_0)
	await test_runner.get_tree().process_frame
	await game.tryMoveCard(regular_card_2, combat_zone_0)
	await test_runner.get_tree().process_frame
	
	# Step 3b: Move dummy card to combat zone 1 (different zone)
	var combat_zone_1 = game.game_view.combat_zones[1] as CombatZone
	await game.tryMoveCard(dummy_card, combat_zone_1)
	await test_runner.get_tree().process_frame
	
	# Step 4: Verify all cards in correct combat zones
	var elusive_zone = game.game_data.get_card_zone(elusive_card)
	if not assert_test_true(GameZone.is_combat_zone(elusive_zone), "Elusive card should be in combat zone"):
		return false
	
	# Step 5: Verify initial positions (Elusive should be first at index 0 in zone 0)
	var elusive_initial_index = game.game_data.get_card_combat_index(elusive_card)
	var regular_1_index = game.game_data.get_card_combat_index(regular_card_1)
	var regular_2_index = game.game_data.get_card_combat_index(regular_card_2)
	
	print("  📊 Initial positions in zone 0 - Elusive: %d, Regular 1: %d, Regular 2: %d" % [elusive_initial_index, regular_1_index, regular_2_index])
	
	if not assert_test_equal(elusive_initial_index, 0, "Elusive card should be at index 0 initially"):
		return false
	
	# Step 6: Resolve combat in zone 1 (different zone) - Elusive should NOT trigger
	print("  🎮 Resolving combat in zone 1 (Elusive should NOT trigger)...")
	var dummy_zone_enum = game.game_data.get_card_zone(dummy_card)
	await game.resolve_combat_for_zone(dummy_zone_enum)
	
	# Wait for trigger resolution
	await test_runner.get_tree().process_frame
	await test_runner.get_tree().process_frame
	
	# Step 7: Verify Elusive did NOT move (still at index 0)
	var elusive_after_zone_1 = game.game_data.get_card_combat_index(elusive_card)
	print("  📊 Position after zone 1 combat - Elusive: %d" % elusive_after_zone_1)
	
	if not assert_test_equal(elusive_after_zone_1, 0, "Elusive card should still be at index 0 after different zone combat"):
		return false
	
	print("  ✅ Elusive did not trigger for different combat zone")
	
	# Step 8: Resolve combat in zone 0 (where Elusive is) - Elusive SHOULD trigger
	print("  🎮 Resolving combat in zone 0 (Elusive SHOULD trigger)...")
	var elusive_zone_enum = game.game_data.get_card_zone(elusive_card)
	await game.resolve_combat_for_zone(elusive_zone_enum)
	
	# Wait for trigger resolution
	await test_runner.get_tree().process_frame
	await test_runner.get_tree().process_frame
	
	# Step 9: Verify Elusive moved to last position (index 2)
	var elusive_final_index = game.game_data.get_card_combat_index(elusive_card)
	var regular_1_final_index = game.game_data.get_card_combat_index(regular_card_1)
	var regular_2_final_index = game.game_data.get_card_combat_index(regular_card_2)
	
	print("  📊 Final positions after zone 0 combat - Elusive: %d, Regular 1: %d, Regular 2: %d" % [elusive_final_index, regular_1_final_index, regular_2_final_index])
	
	if not assert_test_equal(elusive_final_index, 2, "Elusive card should be at index 2 (last position) after its zone's combat"):
		return false
	
	print("  ✅ Elusive retreated to back position (index 2) in its own combat zone")
	print("✅ Elusive position swap test passed!")
	return true

func test_casting_condition() -> bool:
	"""Test casting conditions (CC:$) - card can only be cast when condition is met"""
	print("=== Testing Casting Condition System ===")
	
	# Step 1: Create a test card with a casting condition (YouCtrl+Grown-up)
	var test_card = CardData.new()
	test_card.cardName = "Test Conditional Spell"
	test_card.goldCost = 1
	test_card.addType(CardData.CardType.SPELL)
	test_card.addCastingCondition("YouCtrl+Grown-up")  # Can only cast if controlling a Grown-up
	test_card = game.createCardData(test_card, GameZone.e.HAND_PLAYER, true)
	
	if not assert_test_not_null(test_card, "Test card should be created"):
		return false
	
	# Step 2: Give player gold to ensure cost isn't the issue
	setPlayerGold(10)
	
	# Step 3: Create Punglynd Child in play (initially without Grown-up subtype)
	var child_card = createCardFromName("Punglynd Child", GameZone.e.LOCATION_1_PLAYER_CAMP)
	if not assert_test_not_null(child_card, "Punglynd Child should be created"):
		return false
	
	# Step 4: Verify child doesn't have Grown-up subtype yet
	if not assert_test_false("Grown-up" in child_card.subtypes, "Child should not have Grown-up subtype initially"):
		return false
	
	# Step 5: Verify card CANNOT be cast (condition not met)
	var is_castable_before = game.runtime.payment.isCardCastable(test_card)
	if not assert_test_false(is_castable_before, "Card should NOT be castable without Grown-up in play"):
		return false
	print("  ✅ Card correctly not castable when condition not met")
	
	# Step 6: Add Grown-up subtype to the child
	child_card.addSubtype("Grown-up")
	await test_runner.get_tree().process_frame  # Let the change propagate
	
	# Step 7: Verify child now has Grown-up subtype
	if not assert_test_true("Grown-up" in child_card.subtypes, "Child should have Grown-up subtype after adding it"):
		return false
	
	# Step 8: Verify card CAN NOW be cast (condition met)
	var is_castable_after = game.runtime.payment.isCardCastable(test_card)
	if not assert_test_true(is_castable_after, "Card SHOULD be castable with Grown-up in play"):
		return false
	print("  ✅ Card correctly castable when condition is met")
	
	print("✅ Casting condition test passed!")
	return true

func test_fleeting_keyword() -> bool:
	"""Test fleeting keyword - card is discarded at end of turn if still in hand"""
	print("=== Testing Fleeting Keyword ===")
	
	# Step 1: Create a test card with fleeting keyword
	var test_card = CardData.new()
	test_card.cardName = "Test Fleeting Card"
	test_card.goldCost = 1
	test_card.addType(CardData.CardType.CREATURE)
	test_card.add_keyword("fleeting")  # Add the fleeting keyword
	
	# Step 2: Add fleeting ability via KeywordRegistry (same as production code)
	for ability in KeywordRegistry.get_all_abilities_for_card(test_card):
		test_card.add_ability(ability)
	
	# Step 3: Create the card in hand and register it to game signals
	test_card = game.createCardData(test_card, GameZone.e.HAND_PLAYER, true)
	
	if not assert_test_not_null(test_card, "Test card should be created"):
		return false
	
	# Wait for card creation to complete
	await test_runner.get_tree().process_frame
	
	# Step 4: Verify card has fleeting keyword
	if not assert_test_true(test_card.has_keyword("fleeting"), "Card should have fleeting keyword"):
		return false
	
	# Step 5: Verify card has the fleeting triggered ability
	var has_fleeting_ability = false
	for ability in test_card.triggered_abilities:
		if ability.effect_type == EffectType.Type.MOVE_CARD:
			has_fleeting_ability = true
			break
	
	if not assert_test_true(has_fleeting_ability, "Card should have fleeting triggered ability"):
		return false
	
	# Step 6: Verify card is in hand
	var initial_hand_count = game.game_data.get_cards_in_zone(GameZone.e.HAND_PLAYER).size()
	if not assert_test_true(initial_hand_count >= 1, "Card should be in hand"):
		return false
	
	var card_in_hand = game.game_data.get_cards_in_zone(GameZone.e.HAND_PLAYER).has(test_card)
	if not assert_test_true(card_in_hand, "Test card should be in hand"):
		return false
	print("  ✅ Card is in hand")
	
	# Step 7: Verify card is NOT in graveyard yet
	var initial_graveyard_count = game.game_data.get_cards_in_zone(GameZone.e.GRAVEYARD_PLAYER).size()
	var card_in_graveyard_before = game.game_data.get_cards_in_zone(GameZone.e.GRAVEYARD_PLAYER).has(test_card)
	if not assert_test_false(card_in_graveyard_before, "Card should NOT be in graveyard yet"):
		return false
	
	# Step 8: End turn to trigger fleeting discard
	print("  🔄 Ending turn to trigger fleeting discard...")
	await game.onTurnStart()
	await test_runner.get_tree().process_frame
	await test_runner.get_tree().process_frame  # Extra frame for trigger resolution
	
	# Step 9: Verify card IS NOW in graveyard
	var card_in_graveyard_after = game.game_data.get_cards_in_zone(GameZone.e.GRAVEYARD_PLAYER).has(test_card)
	if not assert_test_true(card_in_graveyard_after, "Card SHOULD be in graveyard after turn end"):
		return false
	print("  ✅ Card moved to graveyard")
	
	print("✅ Fleeting keyword test passed!")
	return true

func test_delayed_effect_sacrifice() -> bool:
	"""Test delayed sacrifice effect at end of turn - creature should be sacrificed"""
	print("=== Testing Delayed Sacrifice at End of Turn ===")
	
	# Step 1: Create a creature in play
	var target_creature = createCardFromName("Goblin", GameZone.e.LOCATION_1_PLAYER_CAMP)
	print("  📦 Created creature: ", target_creature.cardName)
	
	# Step 2: Create a spell with delayed sacrifice trigger at end of turn
	var spell_card = CardData.new()
	spell_card.cardName = "Test Delayed Sacrifice Spell"
	spell_card.goldCost = 0
	spell_card.addType(CardData.CardType.SPELL)
	
	# Create spell effect with pre-parsed CreateDelayedEffect parameters
	var spell_effect = {
		"effect_type": EffectType.Type.CREATE_DELAYED_EFFECT,
		"effect_parameters": {
			"TriggerEvent": TriggeredAbility.GameEventType.END_OF_TURN,  # Trigger at end of turn
			"NestedEffectType": EffectType.Type.SACRIFICE,  # Sacrifice effect
			"NestedParameters": {
				"TargetCard": target_creature  # Will be set when spell is cast with target
			}
		}
	}
	spell_card.spell_effects.append(spell_effect)
	
	# Add spell to hand
	spell_card = game.createCardData(spell_card, GameZone.e.HAND_PLAYER, true)
	
	# Step 3: Verify orphaned_abilities is empty initially
	if not assert_test_equal(game.orphaned_abilities.size(), 0, "Should have no orphaned abilities initially"):
		return false
	
	# Step 4: Verify creature is in battlefield
	if not assertCardExists("Goblin", "play"):
		return false
	
	# Step 5: Cast the spell with the creature as target
	var selections = MatchSelections.CardPlaySelections.new()
	selections.add_spell_target(target_creature)
	
	print("  🎯 Casting delayed sacrifice spell...")
	await game.tryPlayCard(spell_card, GameZone.e.LOCATION_1_PLAYER_CAMP, selections)
	await test_runner.get_tree().process_frame
	
	# Step 6: Verify orphaned ability was created
	if not assert_test_equal(game.orphaned_abilities.size(), 1, "Should have 1 orphaned ability after casting"):
		return false
	print("  ✅ Orphaned ability created")
	
	# Step 7: Verify creature is still in play (hasn't been sacrificed yet)
	if not assertCardExists("Goblin", "play"):
		return false
	# Note: Spell card is now in graveyard, so we check that Goblin is NOT there
	var graveyard_cards = game.game_data.get_cards_in_zone(GameZone.e.GRAVEYARD_PLAYER)
	var goblin_in_graveyard = false
	for card in graveyard_cards:
		if card.cardName.to_lower() == "goblin":
			goblin_in_graveyard = true
			break
	if not assert_test_false(goblin_in_graveyard, "Goblin should NOT be in graveyard yet"):
		return false
	print("  ✅ Creature still in play (not sacrificed yet)")
	
	# Step 8: End turn to trigger the delayed sacrifice
	print("  🔄 Ending turn to trigger sacrifice...")
	await game.onTurnStart()
	await test_runner.get_tree().process_frame
	await test_runner.get_tree().process_frame  # Extra frame for trigger resolution
	
	# Step 9: Verify creature was sacrificed (moved to graveyard)
	if not assertCardExists("Goblin", "graveyard"):
		return false
	if not assertCardCount(0, "play"):
		return false
	print("  ✅ Creature sacrificed and moved to graveyard")
	
	# Step 10: Verify orphaned ability was removed (one-shot)
	if not assert_test_equal(game.orphaned_abilities.size(), 0, "Orphaned ability should be removed after triggering"):
		return false
	print("  ✅ Orphaned ability cleaned up")
	
	print("✅ Delayed sacrifice at end of turn test passed!")
	return true

func test_delayed_effect_cleanup_on_turn_end() -> bool:
	"""Test delayed sacrifice cleanup when target dies before trigger - ability should still be cleaned up"""
	print("=== Testing Delayed Sacrifice Cleanup When Target Dies Early ===")
	
	# Step 1: Create a creature in play
	var target_creature = createCardFromName("Goblin", GameZone.e.LOCATION_1_PLAYER_CAMP)
	print("  📦 Created creature: ", target_creature.cardName)
	
	# Step 2: Create a spell with delayed sacrifice trigger at end of turn
	var spell_card = CardData.new()
	spell_card.cardName = "Test Delayed Sacrifice Spell"
	spell_card.goldCost = 0
	spell_card.addType(CardData.CardType.SPELL)
	
	# Create spell effect with pre-parsed CreateDelayedEffect parameters
	var spell_effect = {
		"effect_type": EffectType.Type.CREATE_DELAYED_EFFECT,
		"effect_parameters": {
			"TriggerEvent": TriggeredAbility.GameEventType.END_OF_TURN,  # Trigger at end of turn
			"NestedEffectType": EffectType.Type.SACRIFICE,  # Sacrifice effect
			"NestedParameters": {
				"TargetCard": target_creature  # Will be set when spell is cast with target
			}
		}
	}
	spell_card.spell_effects.append(spell_effect)
	
	# Add spell to hand
	spell_card = game.createCardData(spell_card, GameZone.e.HAND_PLAYER, true)
	
	# Step 3: Verify orphaned_abilities is empty initially
	if not assert_test_equal(game.orphaned_abilities.size(), 0, "Should have no orphaned abilities initially"):
		return false
	
	# Step 4: Cast the spell with the creature as target
	var selections = MatchSelections.CardPlaySelections.new()
	selections.add_spell_target(target_creature)
	
	print("  🎯 Casting delayed sacrifice spell...")
	await game.tryPlayCard(spell_card, GameZone.e.LOCATION_1_PLAYER_CAMP, selections)
	await test_runner.get_tree().process_frame
	
	# Step 5: Verify orphaned ability was created
	if not assert_test_equal(game.orphaned_abilities.size(), 1, "Should have 1 orphaned ability after casting"):
		return false
	print("  ✅ Orphaned ability created")
	
	# Step 6: Manually move creature to graveyard BEFORE end of turn
	print("  💀 Manually sacrificing creature before end of turn...")
	var graveyard_zone = GameZone.e.GRAVEYARD_PLAYER
	await game.execute_move_card(target_creature, graveyard_zone)
	await test_runner.get_tree().process_frame
	
	# Step 7: Verify creature is in graveyard
	if not assertCardExists("Goblin", "graveyard"):
		return false
	if not assertCardCount(0, "play"):
		return false
	print("  ✅ Creature moved to graveyard early")
	
	# Step 8: Verify orphaned ability is still registered (hasn't been manually cleaned up)
	if not assert_test_equal(game.orphaned_abilities.size(), 1, "Orphaned ability should still exist"):
		return false
	
	# Step 9: End turn - orphaned ability should be cleaned up via cleanup_at_end_of_turn
	print("  🔄 Ending turn to trigger cleanup...")
	await game.onTurnStart()
	await test_runner.get_tree().process_frame
	await test_runner.get_tree().process_frame  # Extra frame for cleanup
	
	# Step 10: Verify orphaned ability was removed by end-of-turn cleanup
	if not assert_test_equal(game.orphaned_abilities.size(), 0, "Orphaned ability should be cleaned up at end of turn"):
		return false
	print("  ✅ Orphaned ability cleaned up at end of turn")
	
	print("✅ Delayed sacrifice cleanup test passed!")
	return true

func test_player_deck_building_data() -> bool:
	"""Test that PlayerDeckBuildingData builds a DeckList according to color/rarity limits and player overrides"""
	
	# --- Create test cards ---
	var red_common_a      = _make_raw_card("TestRedCommonA",      [CardData.CardColor.RED],                           CardData.Rarity.COMMON,   [CardData.CardType.CREATURE])
	var red_common_b      = _make_raw_card("TestRedCommonB",      [CardData.CardColor.RED],                           CardData.Rarity.COMMON,   [CardData.CardType.CREATURE])
	var red_uncommon      = _make_raw_card("TestRedUncommon",     [CardData.CardColor.RED],                           CardData.Rarity.UNCOMMON, [CardData.CardType.CREATURE])
	var red_rare          = _make_raw_card("TestRedRare",         [CardData.CardColor.RED],                           CardData.Rarity.RARE,     [CardData.CardType.CREATURE])
	var red_leg_mythic_1  = _make_raw_card("TestRedLegMythic1",  [CardData.CardColor.RED],                           CardData.Rarity.MYTHIC,   [CardData.CardType.CREATURE])
	var red_leg_mythic_2  = _make_raw_card("TestRedLegMythic2",  [CardData.CardColor.RED],                           CardData.Rarity.COMMON,   [CardData.CardType.LEGENDARY, CardData.CardType.CREATURE])
	var red_blue_common   = _make_raw_card("TestRedBlueCommon",  [CardData.CardColor.RED, CardData.CardColor.BLUE],  CardData.Rarity.COMMON,   [CardData.CardType.CREATURE])
	var blue_common       = _make_raw_card("TestBlueCommon",     [CardData.CardColor.BLUE],                          CardData.Rarity.COMMON,   [CardData.CardType.CREATURE])
	var black_blue_common = _make_raw_card("TestBlackBlueCommon",[CardData.CardColor.BLACK, CardData.CardColor.BLUE],CardData.Rarity.COMMON,   [CardData.CardType.CREATURE])
	
	# PlayerDeckBuildingData uses the autoload, so replace its lookup pools for
	# this scenario and restore their exact contents after the assertions.
	var saved_regular: Array[CardData] = CardLoaderAL.cardData.duplicate()
	var saved_legendary: Array[CardData] = CardLoaderAL.extraDeckCardData.duplicate()
	var saved_tokens: Array[CardData] = CardLoaderAL.tokensData.duplicate()
	var saved_opponents: Array[CardData] = CardLoaderAL.opponentCards.duplicate()
	var regular_cards: Array[CardData]  = [red_common_a, red_common_b, red_uncommon, red_rare,
											red_blue_common, blue_common, black_blue_common, red_leg_mythic_1]
	var legendary_cards: Array[CardData] = [red_leg_mythic_2]
	CardLoaderAL.cardData.assign(regular_cards)
	CardLoaderAL.extraDeckCardData.assign(legendary_cards)
	CardLoaderAL.tokensData.clear()
	CardLoaderAL.opponentCards.clear()
	
	# --- Build PlayerDeckBuildingData ---
	var builder = PlayerDeckBuildingData.new()
	
	# Limits: Red at each rarity, Black Common, everything else stays 0
	builder.set_limit(CardData.CardColor.RED,   CardData.Rarity.COMMON,   4)
	builder.set_limit(CardData.CardColor.RED,   CardData.Rarity.UNCOMMON, 3)
	builder.set_limit(CardData.CardColor.RED,   CardData.Rarity.RARE,     2)
	builder.set_limit(CardData.CardColor.RED,   CardData.Rarity.MYTHIC,   1)
	builder.set_limit(CardData.CardColor.BLACK, CardData.Rarity.COMMON,   1)
	
	# Own all test cards
	for card in regular_cards + legendary_cards:
		builder.add_owned_card(card.cardName)
	
	# TestRedCommonB: player wants only 1 copy instead of the limit of 4
	builder.set_card_count_override("TestRedCommonB", 1)
	
	# --- Build the DeckList ---
	var deck_list = builder.build_deck_list()
	
	# --- Assertions: deck_cards (non-legendary) ---
	# Expected total: 4 + 1 + 3 + 2 + 1 + 4 + 0 + 1 = 16 (includes TestRedLegMythic1 as non-legendary mythic)
	assert_test_equal(deck_list.deck_cards.size(), 16,
		"deck_cards should have 16 total (4+1+3+2+1+4+0+1)")
	
	assert_test_equal(_count_cards_by_name(deck_list.deck_cards, "TestRedCommonA"), 4,
		"TestRedCommonA: Red Common limit=4 → 4 copies")
	
	assert_test_equal(_count_cards_by_name(deck_list.deck_cards, "TestRedCommonB"), 1,
		"TestRedCommonB: player override=1 → 1 copy")
	
	assert_test_equal(_count_cards_by_name(deck_list.deck_cards, "TestRedUncommon"), 3,
		"TestRedUncommon: Red Uncommon limit=3 → 3 copies")
	
	assert_test_equal(_count_cards_by_name(deck_list.deck_cards, "TestRedRare"), 2,
		"TestRedRare: Red Rare limit=2 → 2 copies")
	
	assert_test_equal(_count_cards_by_name(deck_list.deck_cards, "TestRedLegMythic1"), 1,
		"TestRedLegMythic1: Red Mythic limit=1 → 1 copy in deck (non-legendary)")
	
	assert_test_equal(_count_cards_by_name(deck_list.deck_cards, "TestRedBlueCommon"), 4,
		"TestRedBlueCommon: max(Red Common=4, Blue Common=0) → 4 copies")
	
	assert_test_equal(_count_cards_by_name(deck_list.deck_cards, "TestBlueCommon"), 0,
		"TestBlueCommon: Blue Common limit=0 → 0 copies (absent from deck)")
	
	assert_test_equal(_count_cards_by_name(deck_list.deck_cards, "TestBlackBlueCommon"), 1,
		"TestBlackBlueCommon: max(Black Common=1, Blue Common=0) → 1 copy")
	
	# --- Assertions: extra_deck_cards (legendary) ---
	# Expected total: 4 (TestRedLegMythic2 is Red/Common/Legendary → limit=4)
	assert_test_equal(deck_list.extra_deck_cards.size(), 4,
		"extra_deck_cards should have 4 total")
	
	assert_test_equal(_count_cards_by_name(deck_list.extra_deck_cards, "TestRedLegMythic2"), 4,
		"TestRedLegMythic2: Red Common limit=4 → 4 copies in extra deck")
	
	# Restore the snapshot rather than reloading editable production files.
	CardLoaderAL.cardData.assign(saved_regular)
	CardLoaderAL.extraDeckCardData.assign(saved_legendary)
	CardLoaderAL.tokensData.assign(saved_tokens)
	CardLoaderAL.opponentCards.assign(saved_opponents)
	
	return not current_test_failed

func _count_cards_by_name(cards: Array[CardData], name: String) -> int:
	var count = 0
	for card in cards:
		if card.cardName == name:
			count += 1
	return count

func test_death_trigger_adds_gold() -> bool:
	"""Test that a creature with 'when I die, add 1 gold' triggers correctly on death.
	Verifies the full death-trigger pipeline:
	  - CARD_DIED fires before abilities are unregistered
	  - Zone check is bypassed for self-death triggers
	  - AddGold effect resolves from the trigger queue"""

	# --- Setup: build creature template with a death trigger ---
	var template = CardData.new()
	template.cardName = "Test Death Trigger Creature"
	template.playerControlled = true
	template.playerOwned = true
	template.addType(CardData.CardType.CREATURE)

	# Place on battlefield via game.createCardData so abilities are registered properly
	var creature = game.createCardData(template, GameZone.e.LOCATION_1_PLAYER_CAMP, true)
	if not assert_test_not_null(creature, "Creature should be created"):
		return false

	# Attach the death trigger manually (same pattern as the Elusive test)
	var death_ability = TriggeredAbility.new(
		creature,
		TriggeredAbility.GameEventType.CARD_DIED,
		EffectType.Type.ADD_GOLD
	)
	death_ability.trigger_conditions[TriggeredAbility.TriggerCondition.VALID_CARD] = "Card.Self"
	creature.triggered_abilities.append(death_ability)
	death_ability.register_to_game(game)

	# Verify creature is on battlefield
	if not assert_test_true(GameZone.is_in_play(game.game_data.get_card_zone(creature)), "Creature should be in play"):
		return false

	# --- Record gold before death ---
	var gold_before = game.game_data.player_gold.getValue()
	print("  🪙 Gold before death: ", gold_before)

	# --- Kill the creature ---
	await game.execute_move_card(creature, GameZone.e.GRAVEYARD_PLAYER)
	await test_runner.get_tree().process_frame
	await test_runner.get_tree().process_frame  # Extra frame for trigger queue to resolve

	# --- Verify creature is in graveyard ---
	var final_zone = game.game_data.get_card_zone(creature)
	if not assert_test_equal(final_zone, GameZone.e.GRAVEYARD_PLAYER, "Creature should be in graveyard"):
		return false

	# --- Verify gold increased by 1 ---
	var gold_after = game.game_data.player_gold.getValue()
	print("  🪙 Gold after death: ", gold_after)
	if not assert_test_equal(gold_after, gold_before + 1, "Death trigger should have added 1 gold"):
		return false

	print("✅ Death trigger test passed!")
	return true

func test_crumbling_zombie_sacrificed_by_another_card() -> bool:
	var source: CardData = _rest_scenario_creature("Sacrifice Source", GameZone.e.LOCATION_1_PLAYER_CAMP, true)
	var zombie: CardData = createCardFromName("Crumbling Zombie", GameZone.e.LOCATION_1_PLAYER_CAMP)
	if not assert_test_not_null(zombie, "Crumbling Zombie should be created"):
		return false
	await EffectFactory.execute_effect(
		EffectType.Type.SACRIFICE, {"TargetCard": zombie}, source, game)
	if not assert_test_equal(game.game_data.get_card_zone(source), GameZone.e.LOCATION_1_PLAYER_CAMP, "The original source should remain in play"):
		return false
	if not assert_test_equal(game.game_data.get_card_zone(zombie), GameZone.e.UNKNOWN, "The replaced card should be removed"):
		return false
	for ability: ReplacementAbility in zombie.replacement_abilities:
		if not assert_test_false(game.runtime.replacements._replacement_effects.has(ability.replacement_effect), "The removed zombie's replacement abilities should be unregistered"):
			return false
	for ability: TriggeredAbility in zombie.triggered_abilities:
		var signal_name: String = TriggeredAbility.EVENT_TO_SIGNAL.get(ability.game_event_trigger, "")
		if not signal_name.is_empty() and not assert_test_false(game.runtime.is_connected(signal_name, ability._on_game_event), "The removed zombie's triggers should be disconnected"):
			return false
	var camp: Array[CardData] = game.game_data.get_cards_in_zone(GameZone.e.LOCATION_1_PLAYER_CAMP)
	if not assert_test_equal(camp.filter(func(card: CardData): return card.cardName == "Upper half").size(), 1, "The replacement should create one Upper half"):
		return false
	return assert_test_equal(camp.filter(func(card: CardData): return card.cardName == "Lower half").size(), 1, "The replacement should create one Lower half")

func test_crumbling_zombie_death_replacement() -> bool:
	"""Test Crumbling Zombie's death replacement effect:
	When the zombie would die, it creates Upper half and Lower half tokens instead,
	and the zombie itself is completely removed from the game (not sent to graveyard)."""
	
	print("=== Testing Crumbling Zombie Death Replacement ===")
	
	# Step 1: Create Crumbling Zombie on battlefield (loads with its replacement effect)
	var zombie = createCardFromName("Crumbling Zombie", GameZone.e.LOCATION_1_PLAYER_CAMP)
	if not assert_test_not_null(zombie, "Crumbling Zombie should be created"):
		return false
	
	# Step 2: Verify zombie is on battlefield initially
	var initial_zone = game.game_data.get_card_zone(zombie)
	if not assert_test_equal(initial_zone, GameZone.e.LOCATION_1_PLAYER_CAMP, "Zombie should start on battlefield"):
		return false
	print("  ✅ Crumbling Zombie on battlefield")
	
	# Step 3: Count cards in play before death
	var cards_before = game.game_data.get_cards_in_zone(GameZone.e.LOCATION_1_PLAYER_CAMP).size()
	print("  📊 Cards in play before death: ", cards_before)
	
	# Step 4: Deal lethal damage to the zombie (power = 2, so 2 damage is lethal)
	print("  💀 Dealing lethal damage to Crumbling Zombie...")
	zombie.receiveDamage(2)
	print("  💀 Zombie now has ", zombie.getDamage(), " damage (power: ", zombie.power, ")")
	
	# Step 5: Run state-based actions to process the death
	print("  💀 Running state-based actions...")
	await game.resolveStateBasedAction()
	await test_runner.get_tree().process_frame
	await test_runner.get_tree().process_frame  # Extra frame for effects to resolve
	
	# Step 6: Verify the zombie is NOT in graveyard (replacement prevents normal death)
	var graveyard_cards = game.game_data.get_cards_in_zone(GameZone.e.GRAVEYARD_PLAYER)
	var zombie_in_graveyard = graveyard_cards.any(func(c): return c.cardName == "Crumbling Zombie")
	if not assert_test_false(zombie_in_graveyard, "Zombie should NOT be in graveyard (replaced by tokens)"):
		return false
	print("  ✅ Zombie not in graveyard")
	
	# Step 6: Verify the zombie is not in any zone (completely removed)
	var all_zones = [
		GameZone.e.HAND_PLAYER,
		GameZone.e.DECK_PLAYER,
		GameZone.e.LOCATION_1_PLAYER_CAMP,
		GameZone.e.GRAVEYARD_PLAYER,
		GameZone.e.EXILE_PLAYER
	]
	for zone in all_zones:
		var cards_in_zone = game.game_data.get_cards_in_zone(zone)
		var zombie_in_zone = cards_in_zone.any(func(c): return c.cardName == "Crumbling Zombie")
		if zombie_in_zone:
			print("  ❌ ERROR: Found zombie in zone ", GameZone.e.keys()[zone])
			if not assert_test_false(zombie_in_zone, "Zombie should not exist in zone " + GameZone.e.keys()[zone]):
				return false
	print("  ✅ Zombie completely removed from game")
	
	# Step 7: Verify Upper half token is in play
	var battlefield_cards = game.game_data.get_cards_in_zone(GameZone.e.LOCATION_1_PLAYER_CAMP)
	var upper_half = battlefield_cards.filter(func(c): return c.cardName == "Upper half")
	if not assert_test_equal(upper_half.size(), 1, "Should have 1 Upper half token in play"):
		print("  ❌ Expected 1 Upper half, found ", upper_half.size())
		return false
	print("  ✅ Upper half token created")
	
	# Step 8: Verify Lower half token is in play
	var lower_half = battlefield_cards.filter(func(c): return c.cardName == "Lower half")
	if not assert_test_equal(lower_half.size(), 1, "Should have 1 Lower half token in play"):
		print("  ❌ Expected 1 Lower half, found ", lower_half.size())
		return false
	print("  ✅ Lower half token created")
	
	# Step 9: Verify both tokens are Zombies with 1 power
	if upper_half.size() > 0:
		var upper = upper_half[0]
		if not assert_test_true(upper.hasType(CardData.CardType.CREATURE), "Upper half should be a Creature"):
			return false
		if not assert_test_equal(upper.power, 1, "Upper half should have 1 power"):
			return false
		if not assert_test_true("Zombie" in upper.subtypes, "Upper half should be a Zombie"):
			return false
	
	if lower_half.size() > 0:
		var lower = lower_half[0]
		if not assert_test_true(lower.hasType(CardData.CardType.CREATURE), "Lower half should be a Creature"):
			return false
		if not assert_test_equal(lower.power, 1, "Lower half should have 1 power"):
			return false
		if not assert_test_true("Zombie" in lower.subtypes, "Lower half should be a Zombie"):
			return false
	print("  ✅ Both tokens are 1 power Zombie creatures")
	
	# Step 10: Verify final card count (original cards - zombie + 2 tokens)
	var cards_after = game.game_data.get_cards_in_zone(GameZone.e.LOCATION_1_PLAYER_CAMP).size()
	var expected_count = cards_before - 1 + 2  # -1 zombie, +2 tokens
	if not assert_test_equal(cards_after, expected_count, 
		"Should have " + str(expected_count) + " cards in play (before: " + str(cards_before) + ", -1 zombie, +2 tokens)"):
		print("  ❌ Expected ", expected_count, " cards, found ", cards_after)
		return false
	print("  ✅ Correct card count after replacement")
	
	print("✅ Crumbling Zombie death replacement test passed!")
	return true

func _make_death_draw_creature(card_name: String) -> CardData:
	"""Build a creature template with a 'when I die, draw a card' triggered ability."""
	var template = CardData.new()
	template.cardName = card_name
	template.playerControlled = true
	template.playerOwned = true
	template.addType(CardData.CardType.CREATURE)
	var creature = game.createCardData(template, GameZone.e.LOCATION_1_PLAYER_CAMP, true)

	var death_ability = TriggeredAbility.new(
		creature,
		TriggeredAbility.GameEventType.CARD_DIED,
		EffectType.Type.DRAW
	)
	death_ability.trigger_conditions[TriggeredAbility.TriggerCondition.VALID_CARD] = "Card.Self"
	creature.triggered_abilities.append(death_ability)
	death_ability.register_to_game(game)
	return creature

func test_simultaneous_deaths_replacements_and_triggers() -> bool:
	"""Test that multiple simultaneous deaths are all handled correctly regardless of creation order:
	- Two Crumbling Zombies (death replaced by splitting into Upper half/Lower half tokens)
	- Two 'draw a card on death' creatures (normal death trigger)
	All four take lethal damage in the same state-based-action pass, so they conceptually die
	at the same time. Verifies replacements and triggers all resolve correctly for every permutation
	of creation order."""

	# Each entry is a distinct creation order for [zombie1, zombie2, drawer1, drawer2]
	var permutations = [
		["zombie1", "zombie2", "drawer1", "drawer2"],
		["drawer1", "drawer2", "zombie1", "zombie2"],
		["zombie1", "drawer1", "zombie2", "drawer2"],
		["drawer1", "zombie1", "drawer2", "zombie2"],
	]

	for permutation_index in range(permutations.size()):
		var order = permutations[permutation_index]
		print("=== Simultaneous Deaths permutation ", permutation_index + 1, ": ", order, " ===")

		# Fresh game instance per permutation so counts/gold aren't affected by prior runs
		await test_runner.cleanup_game()
		game = await test_runner.ensure_game_loaded()
		game.game_view.headless = true
		await test_runner.get_tree().process_frame

		var cards_by_key: Dictionary = {}
		for key in order:
			match key:
				"zombie1", "zombie2":
					cards_by_key[key] = createCardFromName("Crumbling Zombie", GameZone.e.LOCATION_1_PLAYER_CAMP)
				"drawer1", "drawer2":
					cards_by_key[key] = _make_death_draw_creature(key)

		var zombie1: CardData = cards_by_key["zombie1"]
		var zombie2: CardData = cards_by_key["zombie2"]
		var drawer1: CardData = cards_by_key["drawer1"]
		var drawer2: CardData = cards_by_key["drawer2"]

		# Ensure the deck has enough cards for both drawers' death-triggered draws
		for i in range(2):
			var deck_filler = CardData.new()
			deck_filler.cardName = "DeckFiller" + str(i)
			deck_filler.addType(CardData.CardType.CREATURE)
			game.createCardData(deck_filler, GameZone.e.DECK_PLAYER, true)

		var hand_before = game.game_data.get_cards_in_zone(GameZone.e.HAND_PLAYER).size()

		# Deal lethal damage to all four at once (power = 0 by default, so 1 damage each is lethal)
		zombie1.receiveDamage(zombie1.power + 1)
		zombie2.receiveDamage(zombie2.power + 1)
		drawer1.receiveDamage(drawer1.power + 1)
		drawer2.receiveDamage(drawer2.power + 1)

		await game.resolveStateBasedAction()
		await test_runner.get_tree().process_frame
		await test_runner.get_tree().process_frame  # Extra frame for triggers/replacements to resolve

		var battlefield_cards = game.game_data.get_cards_in_zone(GameZone.e.LOCATION_1_PLAYER_CAMP)
		var graveyard_cards = game.game_data.get_cards_in_zone(GameZone.e.GRAVEYARD_PLAYER)

		# Zombies should be fully replaced: not in graveyard, not on battlefield
		if not assert_test_false(battlefield_cards.has(zombie1) or graveyard_cards.has(zombie1),
				"Permutation " + str(permutation_index + 1) + ": zombie1 should be completely removed"):
			return false
		if not assert_test_false(battlefield_cards.has(zombie2) or graveyard_cards.has(zombie2),
				"Permutation " + str(permutation_index + 1) + ": zombie2 should be completely removed"):
			return false

		# Drawers should have died normally, moving to graveyard
		if not assert_test_true(graveyard_cards.has(drawer1),
				"Permutation " + str(permutation_index + 1) + ": drawer1 should be in graveyard"):
			return false
		if not assert_test_true(graveyard_cards.has(drawer2),
				"Permutation " + str(permutation_index + 1) + ": drawer2 should be in graveyard"):
			return false

		# Each zombie splits into 1 Upper half + 1 Lower half => 2 zombies x 2 tokens = 4 tokens total
		var upper_halves = battlefield_cards.filter(func(c): return c.cardName == "Upper half")
		var lower_halves = battlefield_cards.filter(func(c): return c.cardName == "Lower half")
		if not assert_test_equal(upper_halves.size(), 2,
				"Permutation " + str(permutation_index + 1) + ": should have 2 Upper half tokens"):
			return false
		if not assert_test_equal(lower_halves.size(), 2,
				"Permutation " + str(permutation_index + 1) + ": should have 2 Lower half tokens"):
			return false

		# Each drawer's death trigger should have drawn 1 card => hand grew by 2
		var hand_after = game.game_data.get_cards_in_zone(GameZone.e.HAND_PLAYER).size()
		if not assert_test_equal(hand_after, hand_before + 2,
				"Permutation " + str(permutation_index + 1) + ": hand should grow by 2 (one draw per drawer death)"):
			return false

		print("  ✅ Permutation ", permutation_index + 1, " resolved correctly")

	print("✅ Simultaneous deaths (replacements + triggers) test passed for all permutations!")
	return true

func _make_raw_card(card_name: String, colors: Array, rarity: CardData.Rarity, types: Array) -> CardData:
	"""Create a raw CardData with color/rarity set, not registered in any game zone.
	Use this when you need a template for CardLoader injection (e.g. deck builder tests).
	For cards that participate in game logic, use createTestCard or createCardFromName instead."""
	var c = CardData.new()
	c.cardName = card_name
	c.rarity = rarity
	for col in colors:
		c.colors.append(col)
	for t in types:
		c._types.append(t)
	return c

func test_relic_durability_after_repeated_duplication() -> bool:
	var template: CardData = CardData.new()
	template.cardName = "Repeatedly Copied Relic"
	template.addType(CardData.CardType.RELIC)
	template.addSubtype("Artifact")
	var duplicated: CardData = CardLoaderAL.duplicateCardScript(template)
	var relic: CardData = game.createCardData(duplicated, GameZone.e.LOCATION_1_PLAYER_CAMP, true)
	var plain_relic_template: CardData = CardData.new()
	plain_relic_template.cardName = "Persistent Plain Relic"
	plain_relic_template.addType(CardData.CardType.RELIC)
	var plain_relic: CardData = game.createCardData(
		plain_relic_template, GameZone.e.LOCATION_1_PLAYER_CAMP, true)
	var durability_triggers: Array[TriggeredAbility] = []
	for ability: TriggeredAbility in relic.triggered_abilities:
		if ability.effect_type == EffectType.Type.RELIC_DURABILITY_TICK:
			durability_triggers.append(ability)
	if not assert_test_equal(durability_triggers.size(), 1, "Each card should have exactly one durability trigger after duplication"):
		return false
	if not assert_test_false(durability_triggers[0].exhausts_on_use, "The durability trigger should not exhaust"):
		return false
	await game.trigger_phase("BeginningOfTurn")
	if not assert_test_equal(relic.durability, 2, "A duplicated Artifact should lose one durability on the first turn"):
		return false
	if not assert_test_equal(plain_relic.durability, 3,
			"A plain Relic without the Artifact subtype must retain its durability"):
		return false
	if not assert_test_true(durability_triggers[0].is_available(), "The durability trigger should remain available"):
		return false
	await game.trigger_phase("BeginningOfTurn")
	if not assert_test_equal(relic.durability, 1, "A duplicated Artifact should lose durability on the next turn"):
		return false
	return assert_test_equal(plain_relic.durability, 3,
		"A plain Relic must remain persistent over multiple beginning-of-turn phases")

func test_relic_durability() -> bool:
	"""Test Artifact durability ticks and sacrifice on depletion.
	Covers five cards across three beginning-of-turn triggers:
	  - artifact_permanent:     Artifact throughout → sacrificed at trigger 3
	  - artifact_loses_subtype: Artifact until after trigger 1 → stays alive
	  - creature_becomes_artifact: not Artifact until after trigger 1, then ticks
	  - creature_permanent:     Creature throughout → never ticked"""
	
	# --- Setup: place 4 cards directly on the battlefield ---
	# game.createCardData duplicates the template through duplicateCardScript,
	# which attaches the universal Artifact durability trigger before registering abilities.
	
	var tpl_relic_perm = CardData.new()
	tpl_relic_perm.cardName = "TestArtifactPermanent"
	tpl_relic_perm.addType(CardData.CardType.RELIC)
	tpl_relic_perm.addSubtype("Artifact")
	var artifact_permanent = game.createCardData(tpl_relic_perm, GameZone.e.LOCATION_1_PLAYER_CAMP, true)
	
	var tpl_relic_loses = CardData.new()
	tpl_relic_loses.cardName = "TestArtifactLosesSubtype"
	tpl_relic_loses.addType(CardData.CardType.RELIC)
	tpl_relic_loses.addSubtype("Artifact")
	var artifact_loses_subtype = game.createCardData(tpl_relic_loses, GameZone.e.LOCATION_1_PLAYER_CAMP, true)
	
	var tpl_becomes_relic = CardData.new()
	tpl_becomes_relic.cardName = "TestCreatureBecomesArtifact"
	tpl_becomes_relic.addType(CardData.CardType.CREATURE)
	var creature_becomes_artifact = game.createCardData(tpl_becomes_relic, GameZone.e.LOCATION_1_PLAYER_CAMP, true)
	
	var tpl_creature = CardData.new()
	tpl_creature.cardName = "TestCreaturePermanent"
	tpl_creature.addType(CardData.CardType.CREATURE)
	var creature_permanent = game.createCardData(tpl_creature, GameZone.e.LOCATION_1_PLAYER_CAMP, true)

	var tpl_plain_relic = CardData.new()
	tpl_plain_relic.cardName = "TestPlainRelic"
	tpl_plain_relic.addType(CardData.CardType.RELIC)
	var plain_relic = game.createCardData(tpl_plain_relic, GameZone.e.LOCATION_1_PLAYER_CAMP, true)

	# Verify all five start in play with full durability
	assert_test_equal(GameZone.is_in_play(game.game_data.get_card_zone(artifact_permanent)), true,
		"Setup: artifact_permanent starts in play")
	assert_test_equal(GameZone.is_in_play(game.game_data.get_card_zone(artifact_loses_subtype)), true,
		"Setup: artifact_loses_subtype starts in play")
	assert_test_equal(GameZone.is_in_play(game.game_data.get_card_zone(creature_becomes_artifact)), true,
		"Setup: creature_becomes_artifact starts in play")
	assert_test_equal(GameZone.is_in_play(game.game_data.get_card_zone(creature_permanent)), true,
		"Setup: creature_permanent starts in play")
	
	# --- Trigger 1 ---
	# artifact_permanent:     3 → 2
	# artifact_loses_subtype: 3 → 2
	# creature_becomes_artifact: no tick (not an Artifact yet)
	# creature_permanent:     no tick
	await game.trigger_phase("BeginningOfTurn")
	
	assert_test_equal(artifact_permanent.durability, 2,
		"Trigger 1: artifact_permanent durability = 2")
	assert_test_equal(artifact_loses_subtype.durability, 2,
		"Trigger 1: artifact_loses_subtype durability = 2")
	assert_test_equal(creature_becomes_artifact.durability, 3,
		"Trigger 1: creature_becomes_artifact is not ticked before gaining Artifact")
	assert_test_equal(creature_permanent.durability, 3,
		"Trigger 1: creature_permanent not ticked")
	assert_test_equal(plain_relic.durability, 3,
		"Trigger 1: a plain Relic without Artifact does not lose durability")
	
	# Artifact subtype changes between trigger 1 and 2
	artifact_loses_subtype._subtypes.erase("Artifact")
	artifact_loses_subtype.dirty_data.emit()
	creature_becomes_artifact.addSubtype("Artifact")
	
	# --- Trigger 2 ---
	# artifact_permanent:     2 → 1
	# artifact_loses_subtype: no tick (lost Artifact subtype)
	# creature_becomes_artifact: 3 → 2 (first tick as Artifact)
	# creature_permanent:     no tick
	await game.trigger_phase("BeginningOfTurn")
	
	assert_test_equal(artifact_permanent.durability, 1,
		"Trigger 2: artifact_permanent durability = 1")
	assert_test_equal(artifact_loses_subtype.durability, 2,
		"Trigger 2: losing Artifact stops further durability loss")
	assert_test_equal(creature_becomes_artifact.durability, 2,
		"Trigger 2: gaining Artifact enables the next beginning-of-turn tick")
	assert_test_equal(creature_permanent.durability, 3,
		"Trigger 2: creature_permanent not ticked")
	assert_test_equal(plain_relic.durability, 3,
		"Trigger 2: the plain Relic remains persistent")
	
	# --- Trigger 3 ---
	# artifact_permanent:     1 → 0 → SACRIFICED
	# artifact_loses_subtype: no tick
	# creature_becomes_artifact: 2 → 1
	# creature_permanent:     no tick
	await game.trigger_phase("BeginningOfTurn")
	
	assert_test_equal(GameZone.is_in_play(game.game_data.get_card_zone(artifact_permanent)), false,
		"Trigger 3: an Artifact is sacrificed when durability is depleted")
	assert_test_equal(GameZone.is_in_play(game.game_data.get_card_zone(artifact_loses_subtype)), true,
		"Trigger 3: the card without Artifact remains in play")
	assert_test_equal(GameZone.is_in_play(game.game_data.get_card_zone(creature_becomes_artifact)), true,
		"Trigger 3: creature_becomes_artifact remains in play after two ticks")
	assert_test_equal(GameZone.is_in_play(game.game_data.get_card_zone(creature_permanent)), true,
		"Trigger 3: creature_permanent still in play (never an Artifact)")
	assert_test_equal(creature_becomes_artifact.durability, 1,
		"Trigger 3: creature_becomes_artifact durability = 1")
	assert_test_equal(plain_relic.durability, 3,
		"Trigger 3: the plain Relic still has its original durability")
	
	return not current_test_failed

func test_alternative_resolve() -> bool:
	"""Test the AlternativeResolve mechanism on a card with the same logic as Punglynd Elder.
	Scenario 1: No eligible Punglynd Child token → CreateToken fires.
	Scenario 2: Only Grown-up tokens → excluded → CreateToken fires.
	Scenario 3: Selecting an eligible Child token applies Grown-up without creating a token."""

	var card_text = (
		"Name:TestAlternativeResolveCard\n" +
		"ManaCost:0\n" +
		"Types:Creature\n" +
		"Power:0\nToughness:0\n" +
		"T:Mode$ CardEnters | ValidCard$ Card.Self | Execute$ ElderEffect\n" +
		"SVar:ElderEffect$ AddType | ValidCard$ SourceCtrl+Token+Name<Punglynd Child>+!Grown-up | Types$ Grown-up | Duration$ Permanent | Choice$ Player | Optional$ true | NumCard$ 1 | AlternativeResolve$ ElderFallback\n" +
		"SVar:ElderFallback$ CreateToken | TokenScript$ Punglynd Child\n" +
		"CardText:Test card"
	)

	var count_children = func() -> int:
		return game.game_data.get_cards_in_zone(GameZone.e.LOCATION_1_PLAYER_CAMP).filter(
			func(c: CardData): return c.cardName.to_lower() == "punglynd child" and c.isToken
		).size()

	var count_non_grownup = func() -> int:
		return game.game_data.get_cards_in_zone(GameZone.e.LOCATION_1_PLAYER_CAMP).filter(
			func(c: CardData): return c.cardName.to_lower() == "punglynd child" and c.isToken and not ("Grown-up" in c.subtypes)
		).size()

	# Promotes all existing Punglynd Children to Grown-up so the next scenario starts clean.
	var promote_all = func():
		for c in game.game_data.get_cards_in_zone(GameZone.e.LOCATION_1_PLAYER_CAMP):
			if c.cardName.to_lower() == "punglynd child" and c.isToken and not ("Grown-up" in c.subtypes):
				c.addSubtype("Grown-up")

	# --- Scenario 1: no children present → AlternativeResolve → token created ---
	print("--- AlternativeResolve S1: no children → token created ---")
	var template1 = CardLoaderAL.parse_card_data(card_text)
	var test_card1 = game.createCardData(template1, GameZone.e.HAND_PLAYER, true)
	var children_before_s1 = count_children.call()

	await game.execute_move_card(test_card1, GameZone.e.LOCATION_1_PLAYER_CAMP)
	await test_runner.get_tree().process_frame
	await test_runner.get_tree().process_frame

	if not assert_test_equal(count_children.call(), children_before_s1 + 1,
			"S1: AlternativeResolve should create 1 Punglynd Child token"):
		return false
	print("✅ S1 passed")

	# Promote the token to Grown-up so S2 only has Grown-up children.
	promote_all.call()

	# --- Scenario 2: only Grown-up children → excluded → AlternativeResolve → token created ---
	print("--- AlternativeResolve S2: only Grown-up child → token created ---")
	var grownup_child: CardData = _make_elder_test_child(
		GameZone.e.LOCATION_1_PLAYER_CAMP, true, true, true, true)

	var template2 = CardLoaderAL.parse_card_data(card_text)
	var test_card2 = game.createCardData(template2, GameZone.e.HAND_PLAYER, true)
	var children_before_s2 = count_children.call()

	await game.execute_move_card(test_card2, GameZone.e.LOCATION_1_PLAYER_CAMP)
	await test_runner.get_tree().process_frame
	await test_runner.get_tree().process_frame

	if not assert_test_equal(count_children.call(), children_before_s2 + 1,
			"S2: Grown-up child excluded, AlternativeResolve should create token"):
		return false
	print("✅ S2 passed")

	# Promote the new token before S3 so the fresh child is the only non-Grown-up target.
	promote_all.call()

	# --- Scenario 3: non-Grown-up child present → AddType fires, no token ---
	print("--- AlternativeResolve S3: non-Grown-up child → AddType fires ---")
	var child: CardData = _make_elder_test_child(GameZone.e.LOCATION_1_PLAYER_CAMP)
	if not assert_test_false("Grown-up" in child.subtypes,
			"S3 setup: fresh child should not have Grown-up yet"):
		return false

	var template3 = CardLoaderAL.parse_card_data(card_text)
	var test_card3 = game.createCardData(template3, GameZone.e.HAND_PLAYER, true)
	var total_before_s3 = count_children.call()
	var non_grownup_before_s3 = count_non_grownup.call()  # should be 1 (just `child`)
	var selection_observations: Array = []
	_connect_elder_selection_response("select", child, selection_observations)

	await game.execute_move_card(test_card3, GameZone.e.LOCATION_1_PLAYER_CAMP)
	await test_runner.get_tree().process_frame
	await test_runner.get_tree().process_frame

	if not assert_test_equal(selection_observations.size(), 1,
			"S3: the eligible token must be explicitly presented for selection"):
		return false
	if not assert_test_equal(selection_observations[0]["pool"], [child],
			"S3: only the eligible token must be selectable"):
		return false
	if not assert_test_true(selection_observations[0]["optional"],
			"S3: the Elder-like selection must remain optional"):
		return false
	if not assert_test_equal(count_children.call(), total_before_s3,
			"S3: choosing growth must not run AlternativeResolve"):
		return false
	if not assert_test_equal(count_non_grownup.call(), non_grownup_before_s3 - 1,
			"S3: one non-Grown-up child should have gained Grown-up"):
		return false
	print("✅ S3 passed")

	print("✅ AlternativeResolve test passed!")
	return true

func test_sub_ability_move_and_pump() -> bool:
	"""Test a Death-from-the-Grave-style spell:
	  Effect 1 (mandatory):  MoveCard — return target creature from Graveyard.Player to battlefield.
	  Effect 2 (optional):   DealDamage — deal damage equal to that creature's power (Card.Remembered.Power)
							 to up to one opponent creature.
	Exercises per-effect upfront targeting, zone-scoped ValidTargets, and the Card.Remembered.Power formula.
	Two casts:
	  Cast A — both targets provided → creature returns, opponent takes damage equal to moved creature's power.
	  Cast B — only graveyard target provided → creature returns, optional damage effect fizzles."""
	print("=== Testing Death-from-the-Grave-style spell ===")

	# Helper — builds the spell inline with the same two effects as Death from the Grave
	var make_spell = func() -> CardData:
		var s = CardData.new()
		s.cardName = "Test Death From The Grave"
		s.goldCost = 1
		s.addType(CardData.CardType.SPELL)
		# Effect 1: mandatory — return target graveyard creature to battlefield
		s.spell_effects.append({
			"effect_type": EffectType.Type.MOVE_CARD,
			"effect_parameters": {
				"Origin": "Graveyard.Player",
				"Destination": "Battlefield.Player",
				"ValidTargets": "Graveyard.Player+Creature",  # zone-scoped mandatory target
			}
		})
		# Effect 2: optional — deal damage = moved creature's power to an opponent creature
		s.spell_effects.append({
			"effect_type": EffectType.Type.DEAL_DAMAGE,
			"effect_parameters": {
				"NumDamage": "Card.Remembered.Power",  # resolved at runtime
				"ValidTargets": "Creature+OppCtrl",
				"Optional": true,
			}
		})
		return game.createCardData(s, GameZone.e.HAND_PLAYER, true)

	# ── Setup ──────────────────────────────────────────────────────────────────
	# Graveyard creature: power 3
	var gc_tpl = CardData.new()
	gc_tpl.cardName = "TestGraveyardCreature"
	gc_tpl.addType(CardData.CardType.CREATURE)
	gc_tpl._power = 3
	gc_tpl._toughness = 3
	var gc = game.createCardData(gc_tpl, GameZone.e.GRAVEYARD_PLAYER, true)

	# Opponent creature: power 5 (survives 3 damage)
	var opp_tpl = CardData.new()
	opp_tpl.cardName = "TestOpponentCreature"
	opp_tpl.addType(CardData.CardType.CREATURE)
	opp_tpl._power = 5
	opp_tpl._toughness = 5
	var opp = game.createCardData(opp_tpl, GameZone.e.COMBAT_OPPONENT_1, false)

	if not assert_test_true(game.game_data.get_cards_in_zone(GameZone.e.GRAVEYARD_PLAYER).has(gc),
			"Graveyard creature should start in graveyard"):
		return false
	if not assert_test_true(GameZone.is_in_play(game.game_data.get_card_zone(opp)),
			"Opponent creature should start in play"):
		return false

	# ── Cast A: both targets → creature returns + opponent takes damage ─────────
	print("  --- Cast A: mandatory + optional target ---")
	setPlayerGold(1)
	var spell_a = make_spell.call()

	# Pre-select in effect order: [graveyard creature, opponent creature]
	var sel_a = MatchSelections.CardPlaySelections.new()
	sel_a.add_spell_target(gc)   # slot 0 → MoveCard
	sel_a.add_spell_target(opp)  # slot 1 → DealDamage
	await game.tryPlayCard(spell_a, GameZone.e.LOCATION_1_PLAYER_CAMP, sel_a)
	await test_runner.get_tree().process_frame
	await test_runner.get_tree().process_frame

	# Graveyard creature should now be on battlefield
	if not assert_test_equal(game.game_data.get_card_zone(gc), GameZone.e.LOCATION_1_PLAYER_CAMP,
			"Graveyard creature should be on battlefield after spell"):
		return false
	print("  ✅ Creature returned to battlefield")

	# Opponent creature should have taken 3 damage (gc.power = 3)
	if not assert_test_equal(opp.getDamage(), 3,
			"Opponent creature should have 3 damage (= moved creature's power)"):
		return false
	print("  ✅ Opponent took 3 damage (Card.Remembered.Power = 3)")

	# Opponent still alive — power 5 > damage 3
	if not assert_test_true(GameZone.is_in_play(game.game_data.get_card_zone(opp)),
			"Opponent creature should survive (power 5 > damage 3)"):
		return false
	print("  ✅ Opponent creature survived (5 power, 3 damage)")

	# ── Cast B: only graveyard target → optional damage fizzles ───────────────
	print("  --- Cast B: mandatory target only, optional target skipped ---")

	# Need a new graveyard creature (gc is now on battlefield)
	var gc2_tpl = CardData.new()
	gc2_tpl.cardName = "TestGraveyardCreature2"
	gc2_tpl.addType(CardData.CardType.CREATURE)
	gc2_tpl._power = 2
	gc2_tpl._toughness = 2
	var gc2 = game.createCardData(gc2_tpl, GameZone.e.GRAVEYARD_PLAYER, true)

	setPlayerGold(1)
	var spell_b = make_spell.call()

	# Pre-select only one target (the graveyard creature); no second target → DealDamage fizzles
	var sel_b = MatchSelections.CardPlaySelections.new()
	sel_b.add_spell_target(gc2)
	var opp_damage_before = opp.getDamage()  # Should be 3 from Cast A

	await game.tryPlayCard(spell_b, GameZone.e.LOCATION_1_PLAYER_CAMP, sel_b)
	await test_runner.get_tree().process_frame
	await test_runner.get_tree().process_frame

	# gc2 should be on battlefield
	if not assert_test_equal(game.game_data.get_card_zone(gc2), GameZone.e.LOCATION_1_PLAYER_CAMP,
			"Second graveyard creature should be on battlefield"):
		return false
	print("  ✅ Second creature returned to battlefield")

	# Opponent damage must NOT have changed — DealDamage had no target and fizzled
	if not assert_test_equal(opp.getDamage(), opp_damage_before,
			"Opponent damage should be unchanged when optional target is skipped"):
		return false
	print("  ✅ Optional DealDamage correctly fizzled (no second target)")

	print("✅ Death-from-the-Grave-style spell test passed!")
	return true

func test_recycle_spell_sub_ability() -> bool:
	"""Test RecycleEffect chained with AddGold via SubAbility (Mandatory$ true).
	Cast 1: graveyard has no cards → Recycle.can_execute returns false → spell fizzles → gold unchanged.
	Cast 2: 3 creatures in graveyard → Recycle exiles all 3 → SubAbility AddGold fires → +1 gold."""
	print("=== Testing Recycle SubAbility: exile 3 → AddGold ===")

	# Helper lambda — builds a fresh copy of the spell (zero cost, single effect)
	var make_spell = func() -> CardData:
		var s = CardData.new()
		s.cardName = "Test Recycle Gold Spell"
		s.goldCost = 0
		s.addType(CardData.CardType.SPELL)
		# Mandatory: true → can_execute fails cleanly when graveyard < 3,
		# so the whole spell effect skips and gold is never added.
		s.spell_effects.append({
			"effect_type": EffectType.Type.RECYCLE,
			"effect_parameters": {
				"Num": 3,
				"Mandatory": true,
				"subAbility_effect_type": "AddGold",
				"subAbility_parameters": {"Amount": 1}
			}
		})
		return game.createCardData(s, GameZone.e.HAND_PLAYER, true)

	setPlayerGold(5)
	var initial_gold = game.game_data.player_gold.getValue()

	# === Cast 1: graveyard empty → Recycle can_execute = false → no gold gained ===
	print("  --- Cast 1: empty graveyard (should fizzle) ---")
	var graveyard_before_cast1 = game.game_data.get_cards_in_zone(GameZone.e.GRAVEYARD_PLAYER).size()

	var spell1 = make_spell.call()
	await game.tryPlayCard(spell1, GameZone.e.LOCATION_1_PLAYER_CAMP)
	await test_runner.get_tree().process_frame

	if not assert_test_equal(game.game_data.player_gold.getValue(), initial_gold,
			"Gold should not change when Recycle fizzles (empty graveyard)"):
		return false
	print("  ✅ Gold unchanged after fizzled cast")

	# spell1 itself moved to graveyard after resolving; record the new graveyard size
	var graveyard_after_cast1 = game.game_data.get_cards_in_zone(GameZone.e.GRAVEYARD_PLAYER).size()

	# === Add 3 creature cards directly to the graveyard ===
	print("  --- Adding 3 creatures to graveyard ---")
	for i in range(1, 4):
		var tpl = CardData.new()
		tpl.cardName = "RecycleTarget" + str(i)
		tpl.addType(CardData.CardType.CREATURE)
		game.createCardData(tpl, GameZone.e.GRAVEYARD_PLAYER, true)

	var graveyard_before_cast2 = game.game_data.get_cards_in_zone(GameZone.e.GRAVEYARD_PLAYER).size()
	if not assert_test_equal(graveyard_before_cast2, graveyard_after_cast1 + 3,
			"Graveyard should have grown by 3"):
		return false

	var exile_before = game.game_data.get_cards_in_zone(GameZone.e.EXILE_PLAYER).size()
	var gold_before_cast2 = game.game_data.player_gold.getValue()

	# === Cast 2: 3 creatures in graveyard → Recycle succeeds → SubAbility AddGold fires ===
	print("  --- Cast 2: 3 creatures in graveyard (should succeed) ---")
	var spell2 = make_spell.call()
	await game.tryPlayCard(spell2, GameZone.e.LOCATION_1_PLAYER_CAMP)
	await test_runner.get_tree().process_frame

	# Verify 3 cards were exiled.
	var exile_after = game.game_data.get_cards_in_zone(GameZone.e.EXILE_PLAYER).size()
	if not assert_test_equal(exile_after, exile_before + 3,
			"Exile should have gained 3 recycled cards"):
		return false
	print("  ✅ 3 cards exiled")

	# Graveyard: 3 cards exiled (−3) and spell2 added (+1) → net −2
	var graveyard_after_cast2 = game.game_data.get_cards_in_zone(GameZone.e.GRAVEYARD_PLAYER).size()
	if not assert_test_equal(graveyard_after_cast2, graveyard_before_cast2 - 3 + 1,
			"Graveyard should shrink by net 2 (3 exiled, spell2 added)"):
		return false
	print("  ✅ Graveyard size decreased by 3 (plus spell added)")

	# Verify SubAbility AddGold fired: +1 gold
	if not assert_test_equal(game.game_data.player_gold.getValue(), gold_before_cast2 + 1,
			"Gold should increase by 1 from SubAbility AddGold"):
		return false
	print("  ✅ Gold +1 from SubAbility chain")

	print("✅ Recycle SubAbility test passed!")
	return true

func test_player_deck_refill_end_of_turn() -> bool:
	"""Test that the player's deck refills only at end of turn (not before) and that
	the turn and refill leave danger unchanged."""
	print("=== Testing Player Deck Refill at End of Turn ===")

	# Step 1: Build a small deck list (6 cards) and assign it as the player's deck
	var deck_templates: Array[CardData] = []
	for i in range(6):
		var tpl = CardData.new()
		tpl.cardName = "RefillTestCard" + str(i)
		tpl.addType(CardData.CardType.CREATURE)
		deck_templates.append(tpl)
	game.game_data.playerDeckList.deck_cards = deck_templates

	# Step 2: Fill the deck zone with one full copy of the deck list
	game.game_data.get_cards_in_zone(GameZone.e.DECK_PLAYER).clear()
	game.replenish_deck_zone(GameZone.e.DECK_PLAYER)

	var full_deck_size = game.game_data.get_cards_in_zone(GameZone.e.DECK_PLAYER).size()
	if not assert_test_equal(full_deck_size, 6, "Deck should start with 6 cards (a full copy)"):
		return false

	# Step 3: Draw half the deck
	var half = full_deck_size / 2
	await game.drawCard(half, true)

	var deck_size_after_draw = game.game_data.get_cards_in_zone(GameZone.e.DECK_PLAYER).size()
	if not assert_test_equal(deck_size_after_draw, full_deck_size - half,
			"Deck should have half its cards remaining after drawing"):
		return false
	print("  ✅ Drew half the deck, ", deck_size_after_draw, " cards remain")

	# Step 4: Ensure refill has NOT happened yet - the deck should still just be the remainder
	if not assert_test_equal(game.game_data.get_cards_in_zone(GameZone.e.DECK_PLAYER).size(), deck_size_after_draw,
			"Refill should not occur before end of turn"):
		return false
	print("  ✅ Refill not yet triggered before end of turn")

	# Step 5: Record danger level before ending the turn
	var danger_before: int = game.game_data.get_combat_location(0).get_total_danger()

	# Step 6: Finish the turn - triggers the end-of-turn refill check
	await game.onTurnStart()
	await test_runner.get_tree().process_frame

	# Empty tied combats draw nothing; the next turn draws three after refill.
	var deck_size_after_turn = game.game_data.get_cards_in_zone(GameZone.e.DECK_PLAYER).size()
	var expected_deck_size = deck_size_after_draw + full_deck_size - 3
	if not assert_test_equal(deck_size_after_turn, expected_deck_size,
			"Deck must account for tied combats, refill, and the turn-start draws"):
		return false
	print("  ✅ Deck refilled: ", deck_size_after_turn, " cards")

	var danger_after: int = game.game_data.get_combat_location(0).get_total_danger()
	if not assert_test_equal(danger_after, danger_before + 1,
			"Turn progression increases location danger once after calculating budgets"):
		return false
	print("  ✅ Danger increased: ", danger_before, " -> ", danger_after)

	print("✅ Player deck refill test passed!")
	return true

func test_deck_list_consumable_cards() -> bool:
	"""Test that DeckList and PlayerDeckBuildingData properly handle consumable_cards array"""
	print("=== Testing DeckList Consumable Cards Structure ===")

	# Step 1: Default DeckList initialization
	var empty_deck = DeckList.new()
	if not assert_test_equal(empty_deck.consumable_cards.size(), 0, "Default DeckList should have empty consumable_cards"):
		return false

	# Step 2: Custom DeckList initialization with consumable_cards
	var regular_card = CardData.new()
	regular_card.cardName = "RegularCard"
	var extra_card = CardData.new()
	extra_card.cardName = "ExtraCard"
	var consumable_card = CardData.new()
	consumable_card.cardName = "ConsumablePotion"

	var custom_deck = DeckList.new([regular_card], [extra_card], [consumable_card])
	if not assert_test_equal(custom_deck.deck_cards.size(), 1, "custom_deck should have 1 deck_card"):
		return false
	if not assert_test_equal(custom_deck.extra_deck_cards.size(), 1, "custom_deck should have 1 extra_deck_card"):
		return false
	if not assert_test_equal(custom_deck.consumable_cards.size(), 1, "custom_deck should have 1 consumable_card"):
		return false
	if not assert_test_equal(custom_deck.consumable_cards[0].cardName, "ConsumablePotion", "consumable_card name should match"):
		return false

	# Step 3: PlayerDeckBuildingData builds DeckList with consumable_cards
	var builder = PlayerDeckBuildingData.new()
	builder.consumable_cards.append(consumable_card)
	var built_deck = builder.build_deck_list()
	if not assert_test_equal(built_deck.consumable_cards.size(), 1, "built_deck should have 1 consumable card"):
		return false
	if not assert_test_equal(built_deck.consumable_cards[0].cardName, "ConsumablePotion", "built consumable card should match"):
		return false

	print("✅ DeckList consumable cards structure test passed!")
	return true

func test_consumable_cards_match_start_and_refill() -> bool:
	"""Test that consumable cards are added to the deck once at match start,
	and are NOT added when the deck is refilled."""
	print("=== Testing Consumable Cards at Match Start and Refill ===")

	# Step 1: Create 4 regular deck templates and 2 consumable card templates
	var regular_templates: Array[CardData] = []
	for i in range(4):
		var card = CardData.new()
		card.cardName = "RegularDeckCard" + str(i)
		card.addType(CardData.CardType.CREATURE)
		regular_templates.append(card)

	var consumable_templates: Array[CardData] = []
	for i in range(2):
		var card = CardData.new()
		card.cardName = "ConsumableItem" + str(i)
		card.addType(CardData.CardType.SPELL)
		consumable_templates.append(card)

	# Step 2: Assign to playerDeckList
	game.game_data.playerDeckList.deck_cards = regular_templates
	game.game_data.playerDeckList.consumable_cards = consumable_templates

	# Step 3: Populate decks (simulating match start)
	game.game_data.get_cards_in_zone(GameZone.e.DECK_PLAYER).clear()
	game.populate_decks()

	# Initial deck should have: 2 copies of 4 regular cards (8) + 1 copy of 2 consumables (2) = 10 cards
	var initial_deck = game.game_data.get_cards_in_zone(GameZone.e.DECK_PLAYER)
	if not assert_test_equal(initial_deck.size(), 10,
			"Initial deck should have 10 cards (8 regular + 2 consumables)"):
		return false

	var consumable_0_count = _count_cards_by_name(initial_deck, "ConsumableItem0")
	var consumable_1_count = _count_cards_by_name(initial_deck, "ConsumableItem1")
	if not assert_test_equal(consumable_0_count, 1, "ConsumableItem0 should appear exactly once in initial deck"):
		return false
	if not assert_test_equal(consumable_1_count, 1, "ConsumableItem1 should appear exactly once in initial deck"):
		return false
	print("  ✅ Consumable cards added once at match start")

	# Step 4: Draw 6 cards so 4 cards remain in the deck (deck_cards.size() == 4, triggering refill threshold)
	await game.drawCard(6, true)
	var deck_size_after_draw = game.game_data.get_cards_in_zone(GameZone.e.DECK_PLAYER).size()
	if not assert_test_equal(deck_size_after_draw, 4, "Deck should have 4 cards remaining after drawing 6"):
		return false

	# Step 5: Advance turn to trigger end-of-turn deck refill
	await game.onTurnStart()
	await test_runner.get_tree().process_frame

	# Step 6: Verify refill occurred with regular cards only
	# Four remaining + four refilled cards - three turn draws; tied combats draw nothing.
	var deck_size_after_turn = game.game_data.get_cards_in_zone(GameZone.e.DECK_PLAYER).size()
	if not assert_test_equal(deck_size_after_turn, 5,
			"Deck must account for tied combats and turn draws around the regular-card refill"):
		return false
	print("  ✅ Deck refilled to expected size without re-adding consumables")

	# Step 7: Verify that across ALL player zones (deck, hand, graveyard, etc.),
	# each consumable card still exists at most once (was never re-added during refill)
	var all_cards_in_game: Array[CardData] = []
	for zone in GameZone.e.values():
		if zone != GameZone.e.UNKNOWN:
			all_cards_in_game.append_array(game.game_data.get_cards_in_zone(zone))

	var total_consumable_0 = _count_cards_by_name(all_cards_in_game, "ConsumableItem0")
	var total_consumable_1 = _count_cards_by_name(all_cards_in_game, "ConsumableItem1")
	if not assert_test_equal(total_consumable_0, 1, "ConsumableItem0 should still only exist once in total"):
		return false
	if not assert_test_equal(total_consumable_1, 1, "ConsumableItem1 should still only exist once in total"):
		return false
	print("  ✅ Consumables were only added once and not considered on refill")

	print("✅ Consumable cards match start and refill test passed!")
	return true

func _make_weaken_template() -> CardData:
	var card_text: String = (
		"Name:Test Weaken Golem\n" +
		"Types:Creature Construct\n" +
		"Power:2\nToughness:2\n" +
		"T:Mode$ WouldFight | Execute$ WeakenOpponent\n" +
		"SVar:WeakenOpponent$ Weaken | Affected$ Card.InFrontOfMe | TargetCondition$ Target.Power>Self.Power | Duration$ EndOfTurn\n"
	)
	return CardLoaderAL.parse_card_data(card_text)

func _make_weaken_opponent(power: int) -> CardData:
	var template: CardData = CardData.new()
	template.cardName = "Test Opponent Fighter"
	template.addType(CardData.CardType.CREATURE)
	template._power = power
	template._toughness = power
	return template

func test_weaken_before_strike_power_boundary() -> bool:
	var template: CardData = _make_weaken_template()
	if not assert_test_equal(template.triggered_abilities.size(), 1, "WouldFight ability should parse"):
		return false
	var scenarios: Array[Dictionary] = [
		{"power": 5, "alive": true},
		{"power": 2, "alive": false},
		{"power": 1, "alive": true},
	]
	for index: int in range(scenarios.size()):
		var player_zone: GameZone.e = GameZone.combat_zone_for(index, true)
		var opponent_zone: GameZone.e = GameZone.combat_zone_for(index, false)
		var golem: CardData = game.createCardData(template, player_zone, true)
		var opponent: CardData = game.createCardData(_make_weaken_opponent(scenarios[index]["power"]), opponent_zone, false)
		await game.resolveCombatInZone(player_zone)
		var golem_alive: bool = GameZone.is_in_play(game.game_data.get_card_zone(golem))
		if not assert_test_equal(golem_alive, scenarios[index]["alive"], "Golem survival for opponent power " + str(scenarios[index]["power"])):
			return false
		if index == 0 and not assert_test_equal(opponent.power, 0, "Stronger opponent should be weakened before dealing damage"):
			return false
	return true

func test_weaken_before_strike_location_and_duration() -> bool:
	var template: CardData = _make_weaken_template()
	game.createCardData(template, GameZone.e.COMBAT_PLAYER_1, true)
	var opponent_target: CardData = game.createCardData(_make_weaken_opponent(5), GameZone.e.COMBAT_OPPONENT_1, false)
	var other_target: CardData = game.createCardData(_make_weaken_opponent(5), GameZone.e.COMBAT_PLAYER_2, true)
	game.createCardData(template, GameZone.e.COMBAT_OPPONENT_2, false)
	var camp_source: CardData = game.createCardData(template, GameZone.e.LOCATION_1_PLAYER_CAMP, true)
	var camp_ability: TriggeredAbility = camp_source.triggered_abilities[0]
	if not assert_test_false(camp_ability._check_trigger_conditions(camp_source, null, game.runtime, GameZone.e.COMBAT_PLAYER_1), "Camp creatures should not trigger before combat strikes"):
		return false
	await game.emit_game_event(TriggeredAbility.GameEventType.BEFORE_STRIKE, GameZone.e.COMBAT_PLAYER_1)
	if not assert_test_equal(opponent_target.power, 0, "Source should weaken its opposing creature"):
		return false
	if not assert_test_equal(other_target.power, 5, "Another location should not trigger"):
		return false
	await game.emit_game_event(TriggeredAbility.GameEventType.BEFORE_STRIKE, GameZone.e.COMBAT_PLAYER_2)
	if not assert_test_equal(other_target.power, 0, "Opponent source should weaken the opposing player creature"):
		return false
	await game.emit_game_event(TriggeredAbility.GameEventType.END_OF_TURN, null)
	if not assert_test_equal(opponent_target.power, 5, "Weaken should expire at end of turn"):
		return false
	if not assert_test_equal(other_target.power, 5, "Opponent weaken should expire at end of turn"):
		return false
	return true

func test_weaken_before_strike_columns_and_fixed_amount() -> bool:
	var template: CardData = CardLoaderAL.parse_card_data(
		"Name:Test Giant\nTypes:Creature\nPower:2\nToughness:2\n" +
		"T:Mode$ WouldFight | Execute$ WeakenOpponent\n" +
		"SVar:WeakenOpponent$ Weaken | Affected$ Card.InFrontOfMe | Pow$ 2 | Duration$ EndOfTurn\n"
	)
	template.add_keyword("Giant")
	game.createCardData(template, GameZone.e.COMBAT_PLAYER_1, true)
	var first: CardData = game.createCardData(_make_weaken_opponent(5), GameZone.e.COMBAT_OPPONENT_1, false)
	var second: CardData = game.createCardData(_make_weaken_opponent(4), GameZone.e.COMBAT_OPPONENT_1, false)
	var third: CardData = game.createCardData(_make_weaken_opponent(7), GameZone.e.COMBAT_OPPONENT_1, false)
	await game.emit_game_event(TriggeredAbility.GameEventType.BEFORE_STRIKE, GameZone.e.COMBAT_PLAYER_1)
	if not assert_test_equal(first.power, 3, "Weaken should reduce the first overlapping creature by Pow"):
		return false
	if not assert_test_equal(second.power, 2, "Giant should also affect the second overlapping creature"):
		return false
	if not assert_test_equal(third.power, 7, "Creatures outside the source's columns should not be affected"):
		return false
	return true
## === ABILITY EXHAUSTION TESTS (Triggered / Activated / Replacement) ===
## All three use "add 1 gold" as a cheap, fully repeatable, board-state-safe "situation":
## - Triggered: manually emit SPELL_CAST for the owning creature
## - Activated: call AbilityManagerAL.activateAbility() directly (no activation costs)
## - Replacement: call game.runtime.replacements.apply_replacement_effects() for a fake ADD_GOLD event
## Resting is exercised through the real flow: the creature sits alone in Location 1's Camp while
## that location's combat resolves (game.resolveCombatInZone), which is the actual "fight happens" hook.

## A minimal ReplacementEffect that just counts how many times it was allowed to apply.
class _CountingReplacementEffect extends ReplacementEffect:
	var fire_count: int = 0

	func apply_modification(effect_context: Dictionary, _game_context: MatchRuntime) -> Dictionary:
		fire_count += 1
		return effect_context

class _RestHealReplacementEffect extends ReplacementEffect:
	func apply_modification(effect_context: Dictionary, _game_context: MatchRuntime) -> Dictionary:
		effect_context["Amount"] = 2
		return effect_context

class _SelfHealReplacementEffect extends _RestHealReplacementEffect:
	func applies_to_specific(effect_context: Dictionary, _game_context: MatchRuntime) -> bool:
		return source_card_data in effect_context.get("Targets", [])

	func apply_modification(effect_context: Dictionary, _game_context: MatchRuntime) -> Dictionary:
		effect_context["Amount"] = effect_context.get("Amount", 1) + 1
		return effect_context

class _CancelHealReplacementEffect extends ReplacementEffect:
	func applies_to_specific(effect_context: Dictionary, _game_context: MatchRuntime) -> bool:
		return source_card_data in effect_context.get("Targets", [])

	func apply_modification(effect_context: Dictionary, _game_context: MatchRuntime) -> Dictionary:
		effect_context["event_was_replaced"] = true
		return effect_context

class _DamageAmountReplacementEffect extends ReplacementEffect:
	func apply_modification(effect_context: Dictionary, _game_context: MatchRuntime) -> Dictionary:
		effect_context["NumDamage"] = 1
		return effect_context

class _SubstituteEventReplacement extends ReplacementEffect:
	var count: int = 0

	func apply_modification(effect_context: Dictionary, _game_context: MatchRuntime) -> Dictionary:
		count += 1
		effect_context["event_was_replaced"] = true
		return effect_context

class _StateBoundaryEffect extends Effect:
	func create_events(parameters: Dictionary, source_card_data: CardData, game_context: MatchRuntime) -> Array[GameEventScript]:
		var damage_script = preload("res://Shared/scripts/Abilities/Events/GameEvent.gd")
		var heal_script = preload("res://Shared/scripts/Abilities/Events/GameEvent.gd")
		game_context.event_resolver.register_rule(EffectType.Type.NONE, _StateCheckRequestRule)
		return [
			damage_script.new(EffectType.Type.DEAL_DAMAGE, {"Targets": parameters["Targets"], "NumDamage": 3}, source_card_data),
			GameEventScript.new(EffectType.Type.NONE, parameters, source_card_data),
			heal_script.new(EffectType.Type.HEAL, {"Targets": parameters["Targets"], "Amount": 1}, source_card_data)
		]

class _StateCheckRequestRule extends "res://Shared/scripts/Abilities/Events/EventRule.gd":
	func apply(game_context: MatchRuntime) -> Array[CardData]:
		await game_context.resolveStateBasedAction()
		return []

class _TargetedSubstituteReplacement extends _SubstituteEventReplacement:
	var target: CardData

	func applies_to_specific(context: Dictionary, _game_context: MatchRuntime) -> bool:
		return target in context.get("Targets", [])

func test_replacement_conditional_follow_ups_use_step_outcome() -> bool:
	var source: CardData = _rest_scenario_creature("Replacement Conditions", GameZone.e.LOCATION_1_PLAYER_CAMP, true)
	var target: CardData = _rest_scenario_creature("Replacement Condition Target", GameZone.e.LOCATION_1_OPPONENT_CAMP, false)
	var script = preload("res://Shared/scripts/Abilities/Events/GameEvent.gd")
	for cancel: bool in [false, true]:
		for mode: String in ["always", "if_success", "if_failure", "when_success"]:
			var replacement: _SubstituteEventReplacement = _SubstituteEventReplacement.new(
				source, {"EventType": EffectType.Type.DEAL_DAMAGE},
				{"svar_data": {"effect_type": "Heal", "parameters": {
					"Targets": [target], "Amount": 1, "subAbility_mode": mode,
					"subAbility_effect_type": "AddGold", "subAbility_parameters": {"Amount": 7}
				}}})
			var cancellation: _CancelHealReplacementEffect = _CancelHealReplacementEffect.new(
				target, {"EventType": EffectType.Type.HEAL}, {})
			game.runtime.replacements.register_replacement_effect(replacement)
			if cancel:
				game.runtime.replacements.register_replacement_effect(cancellation)
			target.damage = 1
			setPlayerGold(0)
			game.effect_resolution_depth += 1
			var event = script.new(EffectType.Type.DEAL_DAMAGE, {"Targets": [target], "NumDamage": 1}, source)
			await game.event_resolver.resolve(event, game)
			var should_run: bool = mode == "always" or (mode == "if_failure" and cancel) or (mode in ["if_success", "when_success"] and not cancel)
			var immediate: int = game.game_data.player_gold.value
			var queued: int = game.trigger_queue.size()
			game.effect_resolution_depth -= 1
			await game.resolve_queue()
			game.runtime.replacements.unregister_replacement_effect(replacement)
			if cancel:
				game.runtime.replacements.unregister_replacement_effect(cancellation)
			if not assert_test_equal(immediate, 7 if should_run and mode != "when_success" else 0, "Replacement follow-up timing must honor " + mode):
				return false
			if not assert_test_equal(queued, 1 if should_run and mode == "when_success" else 0, "Only successful when-you-do replacements should queue"):
				return false
			if not assert_test_equal(game.game_data.player_gold.value, 7 if should_run else 0, "Replacement follow-up eligibility must honor " + mode):
				return false
	return true

func test_replacement_follow_up_runs_when_primary_cannot_execute() -> bool:
	var source: CardData = _rest_scenario_creature("Unexecutable Replacement", GameZone.e.LOCATION_1_PLAYER_CAMP, true)
	game.game_data.get_cards_in_zone(GameZone.e.GRAVEYARD_PLAYER).clear()
	for mode: String in ["always", "if_success", "if_failure", "when_success"]:
		var replacement: _SubstituteEventReplacement = _SubstituteEventReplacement.new(
			source, {"EventType": EffectType.Type.HEAL},
			{"svar_data": {"effect_type": "Recycle", "parameters": {
				"Num": 1, "subAbility_mode": mode, "subAbility_effect_type": "AddGold",
				"subAbility_parameters": {"Amount": 2}
			}}})
		game.runtime.replacements.register_replacement_effect(replacement)
		setPlayerGold(0)
		var script = preload("res://Shared/scripts/Abilities/Events/GameEvent.gd")
		await game.event_resolver.resolve(script.new(EffectType.Type.HEAL, {"Targets": [source], "Amount": 1}, source), game)
		game.runtime.replacements.unregister_replacement_effect(replacement)
		if not assert_test_equal(game.game_data.player_gold.value, 2 if mode == "if_failure" else 0, "An unavailable replacement step should take only its failure continuation (Recycle's unconditional follow-up is success-only)"):
			return false
	return true

func test_replacement_empty_event_step_runs_failure_follow_up() -> bool:
	var source: CardData = _rest_scenario_creature("Empty Replacement Step", GameZone.e.LOCATION_1_PLAYER_CAMP, true)
	var replacement: _SubstituteEventReplacement = _SubstituteEventReplacement.new(
		source, {"EventType": EffectType.Type.ADD_GOLD},
		{"svar_data": {"effect_type": "Heal", "parameters": {
			"Amount": 1, "subAbility_mode": "if_failure",
			"subAbility_effect_type": "AddGold", "subAbility_parameters": {"Amount": 3}
		}}})
	game.runtime.replacements.register_replacement_effect(replacement)
	setPlayerGold(0)
	var script = preload("res://Shared/scripts/Abilities/Events/GameEvent.gd")
	var event = script.new(EffectType.Type.ADD_GOLD, {"Amount": 1}, source)
	await game.event_resolver.resolve(event, game)
	game.runtime.replacements.unregister_replacement_effect(replacement)
	if not assert_test_equal(game.game_data.player_gold.value, 3, "Constructing no events should still allow an if-you-don't follow-up"):
		return false
	return assert_test_false(event.result.success, "A successful failure follow-up must not erase the preceding failure")

func test_replacement_results_track_all_preceding_steps() -> bool:
	var source: CardData = _rest_scenario_creature("Replacement Results", GameZone.e.LOCATION_1_PLAYER_CAMP, true)
	var target: CardData = _rest_scenario_creature("Replacement Results Target", GameZone.e.LOCATION_1_OPPONENT_CAMP, false, 10)
	for fail_first: bool in [false, true]:
		var replacement: _SubstituteEventReplacement = _SubstituteEventReplacement.new(
			source, {"EventType": EffectType.Type.HEAL},
			{"svar_data": {"effect_type": "DealDamage", "parameters": {
				"Targets": [target], "NumDamage": 2, "subAbility_effect_type": "AddGold",
				"subAbility_parameters": {
					"Amount": "PreviousResult.Damage", "subAbility_mode": "if_success",
					"subAbility_effect_type": "AddGold", "subAbility_parameters": {"Amount": "PreviousResult.LastAmount"}
				}
			}}})
		var cancellation: _CancelHealReplacementEffect = _CancelHealReplacementEffect.new(
			target, {"EventType": EffectType.Type.DEAL_DAMAGE}, {})
		game.runtime.replacements.register_replacement_effect(replacement)
		if fail_first:
			game.runtime.replacements.register_replacement_effect(cancellation)
		setPlayerGold(0)
		var script = preload("res://Shared/scripts/Abilities/Events/GameEvent.gd")
		await game.event_resolver.resolve(script.new(EffectType.Type.HEAL, {"Targets": [source], "Amount": 1}, source), game)
		game.runtime.replacements.unregister_replacement_effect(replacement)
		if fail_first:
			game.runtime.replacements.unregister_replacement_effect(cancellation)
		if not assert_test_equal(game.game_data.player_gold.value, 0 if fail_first else 4, "PreviousResult formulas and cumulative success must work within replacement chains"):
			return false
	return true

func test_queued_replacement_preserves_lineage_and_previous_result() -> bool:
	var source: CardData = _rest_scenario_creature("Queued Replacement", GameZone.e.LOCATION_1_OPPONENT_CAMP, false, 5)
	source.receiveDamage(2)
	var replacement: _SubstituteEventReplacement = _SubstituteEventReplacement.new(
		source, {"EventType": EffectType.Type.ADD_GOLD},
		{"svar_data": {"effect_type": "Heal", "parameters": {
			"Targets": [source], "Amount": 2, "subAbility_mode": "when_success",
			"subAbility_effect_type": "AddGold", "subAbility_parameters": {"Amount": "PreviousResult.LastAmount"}
		}}})
	game.runtime.replacements.register_replacement_effect(replacement)
	var before: int = game.game_data.commander_gold.value
	var script = preload("res://Shared/scripts/Abilities/Events/GameEvent.gd")
	game.effect_resolution_depth += 1
	var event = script.new(EffectType.Type.ADD_GOLD, {"Amount": 1}, source)
	await game.event_resolver.resolve(event, game)
	var immediate: int = game.game_data.commander_gold.value
	game.effect_resolution_depth -= 1
	await game.resolve_queue()
	game.runtime.replacements.unregister_replacement_effect(replacement)
	if not assert_test_equal(immediate, before, "The queued replacement continuation must not run inside the original resolution"):
		return false
	if not assert_test_equal(replacement.count, 1, "A queued continuation must retain its replacement lineage instead of replacing itself again"):
		return false
	if not assert_test_equal(game.game_data.commander_gold.value, before + 2, "The queued continuation must retain ownership and actual previous amounts"):
		return false
	return assert_test_equal(game.effect_resolution_depth, 0, "Queued replacement resolution must close its scope")

func test_queued_replacement_preserves_replaced_card_context() -> bool:
	var source: CardData = _rest_scenario_creature("Queued Removal Provider", GameZone.e.LOCATION_1_PLAYER_CAMP, true)
	var target: CardData = _rest_scenario_creature("Queued Replaced Card", GameZone.e.LOCATION_1_OPPONENT_CAMP, false)
	var replacement: _SubstituteEventReplacement = _SubstituteEventReplacement.new(
		source, {"EventType": EffectType.Type.DEAL_DAMAGE},
		{"svar_data": {"effect_type": "AddGold", "parameters": {
			"Amount": 1, "subAbility_mode": "when_success",
			"subAbility_effect_type": "RemoveCardFromPlay", "subAbility_parameters": {"Defined": "ReplacedCard"}
		}}})
	game.runtime.replacements.register_replacement_effect(replacement)
	var script = preload("res://Shared/scripts/Abilities/Events/GameEvent.gd")
	await game.event_resolver.resolve(script.new(EffectType.Type.DEAL_DAMAGE, {"Targets": [target], "NumDamage": 1}, null), game)
	game.runtime.replacements.unregister_replacement_effect(replacement)
	if not assert_test_equal(game.game_data.get_card_zone(target), GameZone.e.UNKNOWN, "A source-free queued replacement must preserve ReplacedCard"):
		return false
	return assert_test_equal(game.game_data.get_card_zone(source), GameZone.e.LOCATION_1_PLAYER_CAMP, "The queued replacement must not mistake its provider for ReplacedCard")

func test_queued_replacement_remembered_cards_are_snapshotted() -> bool:
	var source: CardData = _rest_scenario_creature("Remembered Replacement Source", GameZone.e.LOCATION_1_PLAYER_CAMP, true)
	var target: CardData = _rest_scenario_creature("Remembered Replacement Target", GameZone.e.LOCATION_1_OPPONENT_CAMP, false)
	target.damage = 2
	var replacement: _SubstituteEventReplacement = _SubstituteEventReplacement.new(
		source, {"EventType": EffectType.Type.ADD_GOLD},
		{"svar_data": {"effect_type": "Heal", "parameters": {
			"Targets": [target], "Amount": 1, "subAbility_mode": "when_success",
			"subAbility_effect_type": "Heal", "subAbility_parameters": {"Affected": "Card.Remembered", "Amount": 1}
		}}})
	game.runtime.replacements.register_replacement_effect(replacement)
	game.effect_resolution_depth += 1
	var script = preload("res://Shared/scripts/Abilities/Events/GameEvent.gd")
	var event = script.new(EffectType.Type.ADD_GOLD, {"Amount": 1}, source)
	await game.event_resolver.resolve(event, game)
	var unrelated_context: ResolutionContext = ResolutionContext.new()
	unrelated_context.remembered_cards = [source]
	var original_records: int = event.result.events.size()
	game.effect_resolution_depth -= 1
	await game.resolve_queue()
	game.runtime.replacements.unregister_replacement_effect(replacement)
	if not assert_test_equal(target.getDamage(), 0, "A queued replacement should restore its own remembered cards rather than use another resolution's cards"):
		return false
	if not assert_test_equal(original_records, 1, "The original event should record only the immediate replacement operation"):
		return false
	return assert_test_equal(event.result.events.size(), 1, "Later queued operations must not mutate the completed original result")

func test_state_checks_wait_for_all_effect_events() -> bool:
	var target: CardData = _rest_scenario_creature("Temporarily Lethal", GameZone.e.LOCATION_1_PLAYER_CAMP, true, 3)
	var effect: _StateBoundaryEffect = _StateBoundaryEffect.new()
	await effect.resolve({"Targets": [target]}, target, game)
	if not assert_test_equal(game.game_data.get_card_zone(target), GameZone.e.LOCATION_1_PLAYER_CAMP, "State checks, including explicit requests, must wait until all effect events finish"):
		return false
	if not assert_test_equal(target.getDamage(), 2, "The later healing event should prevent death"):
		return false
	return assert_test_false(game.state_based_actions_pending, "The coordinator should settle pending checks before returning")

func test_state_checks_follow_immediate_sub_abilities() -> bool:
	var target: CardData = _rest_scenario_creature("Healed By Follow-up", GameZone.e.LOCATION_1_PLAYER_CAMP, true, 3)
	await EffectFactory.execute_effect(EffectType.Type.DEAL_DAMAGE, {
		"Targets": [target], "NumDamage": 3, "subAbility_effect_type": "Heal",
		"subAbility_parameters": {"Targets": [target], "Amount": 1}
	}, target, game)
	if not assert_test_equal(game.game_data.get_card_zone(target), GameZone.e.LOCATION_1_PLAYER_CAMP, "Immediate follow-ups must finish before state checks"):
		return false
	return assert_test_equal(target.getDamage(), 2, "The follow-up should heal before lethal damage is checked")

func test_state_checks_run_after_non_damage_effect_before_triggers() -> bool:
	var target: CardData = _rest_scenario_creature("Weakened To Lethal", GameZone.e.LOCATION_1_PLAYER_CAMP, true, 5)
	target.receiveDamage(3)
	var observer: CardData = _rest_scenario_creature("Death Observer", GameZone.e.LOCATION_1_OPPONENT_CAMP, false)
	var ability: TriggeredAbility = TriggeredAbility.new(observer, TriggeredAbility.GameEventType.CARD_DIED, EffectType.Type.ADD_GOLD)
	observer.triggered_abilities.append(ability)
	ability.register_to_game(game)
	var observed_zones: Array[GameZone.e] = []
	var callback: Callable = func(_value, _old): observed_zones.append(game.game_data.get_card_zone(target))
	game.game_data.commander_gold.value_changed.connect(callback)
	await EffectFactory.execute_effect(EffectType.Type.WEAKEN, {"Targets": [target], "PowerBonus": 3, "ToughnessBonus": 3}, observer, game)
	game.game_data.commander_gold.value_changed.disconnect(callback)
	if not assert_test_equal(game.game_data.get_card_zone(target), GameZone.e.GRAVEYARD_PLAYER, "Non-damage effects should automatically cause state-based deaths"):
		return false
	return assert_test_equal(observed_zones, [GameZone.e.GRAVEYARD_PLAYER], "Death triggers should resolve only after state changes settle")

func test_external_death_replacement_finishes_before_state_recheck() -> bool:
	for side: bool in [true, false]:
		var zone: GameZone.e = GameZone.camp_zone_for(0, side)
		var provider: CardData = _rest_scenario_creature("External Death Replacement", zone, side, 10)
		var target: CardData = _rest_scenario_creature("Dying Replaced Card", zone, side, 3)
		var replacement: _SubstituteEventReplacement = _SubstituteEventReplacement.new(
			provider, {"EventType": EffectType.Type.DEATH},
			{"svar_data": {"effect_type": "DealDamage", "parameters": {
				"Targets": [provider], "NumDamage": 1,
				"subAbility_effect_type": "RemoveCardFromPlay",
				"subAbility_parameters": {"Defined": "ReplacedCard"}
			}}})
		game.runtime.replacements.register_replacement_effect(replacement)
		await EffectFactory.execute_effect(EffectType.Type.DEAL_DAMAGE, {"Targets": [target], "NumDamage": 3}, provider, game)
		game.runtime.replacements.unregister_replacement_effect(replacement)
		if not assert_test_equal(replacement.count, 1, "The pending death must not restart while its replacement is resolving"):
			return false
		if not assert_test_equal(provider.getDamage(), 1, "The replacement damage must occur exactly once"):
			return false
		if not assert_test_equal(game.game_data.get_card_zone(target), GameZone.e.UNKNOWN, "The replacement must remove the dying creature before another state check"):
			return false
	return true

func test_standalone_event_automatically_settles_state() -> bool:
	var target: CardData = _rest_scenario_creature("Standalone Damage", GameZone.e.LOCATION_1_PLAYER_CAMP, true, 3)
	var script = preload("res://Shared/scripts/Abilities/Events/GameEvent.gd")
	await game.event_resolver.resolve(script.new(EffectType.Type.DEAL_DAMAGE, {"Targets": [target], "NumDamage": 3}, null), game)
	if not assert_test_equal(game.game_data.get_card_zone(target), GameZone.e.GRAVEYARD_PLAYER, "A system event without an enclosing effect should also settle state automatically"):
		return false
	return assert_test_false(game.is_checking_state_based_actions, "State checking must not leave the coordinator locked")

func test_replacement_caused_deaths_settle_before_triggers() -> bool:
	var provider: CardData = _rest_scenario_creature("Replacement And Trigger Provider", GameZone.e.LOCATION_1_PLAYER_CAMP, true, 10)
	var first: CardData = _rest_scenario_creature("Original Death", GameZone.e.LOCATION_1_OPPONENT_CAMP, false, 3)
	var second: CardData = _rest_scenario_creature("Replacement Damage Death", GameZone.e.LOCATION_1_OPPONENT_CAMP, false, 1)
	var replacement: _TargetedSubstituteReplacement = _TargetedSubstituteReplacement.new(
		provider, {"EventType": EffectType.Type.DEATH},
		{"svar_data": {"effect_type": "DealDamage", "parameters": {
			"Targets": [second], "NumDamage": 1,
			"subAbility_effect_type": "RemoveCardFromPlay",
			"subAbility_parameters": {"Defined": "ReplacedCard"}
		}}})
	replacement.target = first
	game.runtime.replacements.register_replacement_effect(replacement)
	var ability: TriggeredAbility = TriggeredAbility.new(provider, TriggeredAbility.GameEventType.DAMAGE_DEALT, EffectType.Type.ADD_GOLD)
	ability.exhausts_on_use = false
	provider.triggered_abilities.append(ability)
	ability.register_to_game(game)
	var observed: Array = []
	var callback: Callable = func(_value, _old): observed.append([game.game_data.get_card_zone(first), game.game_data.get_card_zone(second)])
	game.game_data.player_gold.value_changed.connect(callback)
	await EffectFactory.execute_effect(EffectType.Type.DEAL_DAMAGE, {"Targets": [first], "NumDamage": 3}, provider, game)
	game.game_data.player_gold.value_changed.disconnect(callback)
	game.runtime.replacements.unregister_replacement_effect(replacement)
	if not assert_test_equal(replacement.count, 1, "The original death replacement must only resolve once"):
		return false
	return assert_test_equal(observed, [
		[GameZone.e.UNKNOWN, GameZone.e.GRAVEYARD_OPPONENT],
		[GameZone.e.UNKNOWN, GameZone.e.GRAVEYARD_OPPONENT]
	], "All deaths caused by replacement events must settle before either damage trigger")

func test_prevented_death_does_not_repeat_without_state_change() -> bool:
	var target: CardData = _rest_scenario_creature("Prevented Death", GameZone.e.LOCATION_1_PLAYER_CAMP, true, 3)
	var replacement: _SubstituteEventReplacement = _SubstituteEventReplacement.new(
		target, {"EventType": EffectType.Type.DEATH}, {})
	game.runtime.replacements.register_replacement_effect(replacement)
	await EffectFactory.execute_effect(EffectType.Type.DEAL_DAMAGE, {"Targets": [target], "NumDamage": 3}, target, game)
	game.runtime.replacements.unregister_replacement_effect(replacement)
	if not assert_test_equal(replacement.count, 1, "An unchanged prevented death must not cause an endless state-check loop"):
		return false
	return assert_test_equal(game.game_data.get_card_zone(target), GameZone.e.LOCATION_1_PLAYER_CAMP, "The prevented movement should leave the creature in play")

func test_skipped_effect_follow_up_keeps_state_scope_open() -> bool:
	var target: CardData = _rest_scenario_creature("Skipped Effect Follow-up", GameZone.e.LOCATION_1_PLAYER_CAMP, true, 3)
	target.receiveDamage(3)
	await EffectFactory.execute_effect(EffectType.Type.DEAL_DAMAGE, {
		"ValidTargets": "Creature", "NumDamage": 1, "subAbility_mode": "if_failure",
		"subAbility_effect_type": "Heal", "subAbility_parameters": {"Targets": [target], "Amount": 1}
	}, target, game)
	if not assert_test_equal(game.game_data.get_card_zone(target), GameZone.e.LOCATION_1_PLAYER_CAMP, "A skipped primary effect must not close the scope before its failure continuation"):
		return false
	if not assert_test_equal(target.getDamage(), 2, "The failure follow-up should complete before state checks"):
		return false
	return assert_test_equal(game.effect_resolution_depth, 0, "Early-return paths must close their resolution scope")

class _TakeEventOwnershipReplacement extends ReplacementEffect:
	func apply_modification(effect_context: Dictionary, _game_context: MatchRuntime) -> Dictionary:
		effect_context["eventOwner"] = Effect.GameEventScript.Owner.PLAYER if source_card_data.playerOwned else Effect.GameEventScript.Owner.OPPONENT
		effect_context["eventOwnerRole"] = source_card_data.lieutenant_role
		if modifications.has("DestinationZone"):
			effect_context["DestinationZone"] = modifications["DestinationZone"]
		if modifications.has("svar_data"):
			effect_context["event_was_replaced"] = true
		return effect_context

class _CancelLocationDamageReplacement extends ReplacementEffect:
	func applies_to_specific(effect_context: Dictionary, _game_context: MatchRuntime) -> bool:
		return effect_context.has("LocationIndex") and effect_context.get("Cause") == "Combat"

	func apply_modification(effect_context: Dictionary, _game_context: MatchRuntime) -> Dictionary:
		effect_context["event_was_replaced"] = true
		return effect_context

class _CaptureTriggerContextReplacement extends ReplacementEffect:
	var contexts: Array[Dictionary] = []

	func apply_modification(effect_context: Dictionary, _game_context: MatchRuntime) -> Dictionary:
		contexts.append(effect_context.get("EventContext", {}).duplicate(true))
		return effect_context

class _RedirectMoveReplacementEffect extends ReplacementEffect:
	func applies_to_specific(effect_context: Dictionary, _game_context: MatchRuntime) -> bool:
		return source_card_data in effect_context.get("Targets", [])

	func apply_modification(effect_context: Dictionary, _game_context: MatchRuntime) -> Dictionary:
		effect_context["DestinationZone"] = GameZone.e.HAND_PLAYER
		return effect_context

class _PowerAmountReplacementEffect extends ReplacementEffect:
	func applies_to_specific(effect_context: Dictionary, _game_context: MatchRuntime) -> bool:
		return source_card_data in effect_context.get("Targets", [])

	func apply_modification(effect_context: Dictionary, _game_context: MatchRuntime) -> Dictionary:
		effect_context["PowerBonus"] = 2
		return effect_context

class _TypeReplacementEffect extends ReplacementEffect:
	func applies_to_specific(effect_context: Dictionary, _game_context: MatchRuntime) -> bool:
		return source_card_data in effect_context.get("Targets", [])

	func apply_modification(effect_context: Dictionary, _game_context: MatchRuntime) -> Dictionary:
		effect_context["Types"] = "Relic"
		return effect_context

class _NestedEventEffect extends Effect:
	var observed_gold: Array[int] = []
	var queued_counts: Array[int] = []

	func create_events(_parameters: Dictionary, source_card_data: CardData, game_context: MatchRuntime) -> Array[GameEventScript]:
		game_context.event_resolver.register_rule(EffectType.Type.NONE, _NestedTestRule)
		return [GameEventScript.new(EffectType.Type.NONE, {"Observer": self, "Outer": true}, source_card_data)]

class _NestedInnerEventEffect extends Effect:
	var observed_gold: Array[int] = []
	var queued_counts: Array[int] = []

	func create_events(_parameters: Dictionary, source_card_data: CardData, _game_context: MatchRuntime) -> Array[GameEventScript]:
		return [GameEventScript.new(EffectType.Type.NONE, {"Observer": self, "Outer": false}, source_card_data)]

class _NestedTestRule extends "res://Shared/scripts/Abilities/Events/EventRule.gd":
	func apply(game_context: MatchRuntime) -> Array[CardData]:
		var observer: Effect = event.parameters["Observer"]
		await game_context.emit_game_event(TriggeredAbility.GameEventType.SPELL_CAST, event.source)
		if event.parameters["Outer"]:
			var nested: _NestedInnerEventEffect = _NestedInnerEventEffect.new()
			await nested.resolve({}, event.source, game_context)
			observer.observed_gold = nested.observed_gold
			observer.queued_counts = nested.queued_counts
		observer.observed_gold.append(game_context.game_data.player_gold.getValue())
		observer.queued_counts.append(game_context.trigger_queue.size())
		return [event.source]

class _TestSpellRule extends "res://Shared/scripts/Abilities/Events/EventRule.gd":
	func apply(game_context: MatchRuntime) -> Array[CardData]:
		await game_context.emit_game_event(TriggeredAbility.GameEventType.SPELL_CAST, event.source)
		return [event.source]

class _EventThenLeaveEffect extends Effect:
	func create_events(_parameters: Dictionary, source_card_data: CardData, game_context: MatchRuntime) -> Array[GameEventScript]:
		var move_script = load("res://Shared/scripts/Abilities/Events/GameEvent.gd")
		var origin: GameZone.e = game_context.game_data.get_card_zone(source_card_data)
		game_context.event_resolver.register_rule(EffectType.Type.NONE, _TestSpellRule)
		return [
			GameEventScript.new(EffectType.Type.NONE, {}, source_card_data),
			move_script.new(EffectType.Type.MOVE_CARD, {"Targets": [source_card_data], "OriginZone": origin, "DestinationZone": GameZone.e.GRAVEYARD_PLAYER}, source_card_data)
		]

class _RestDeathReplacementEffect extends ReplacementEffect:
	func applies_to_specific(effect_context: Dictionary, _game_context: MatchRuntime) -> bool:
		return effect_context.get("dying_card") == source_card_data

	func apply_modification(effect_context: Dictionary, _game_context: MatchRuntime) -> Dictionary:
		source_card_data.heal(1)
		effect_context["event_was_replaced"] = true
		return effect_context

func _rest_scenario_creature(card_name: String, zone: GameZone.e, player_side: bool, power: int = 10) -> CardData:
	var template: CardData = CardData.new()
	template.cardName = card_name
	template.addType(CardData.CardType.CREATURE)
	template._power = power
	template._toughness = power
	return game.createCardData(template, zone, player_side)

func _rest_scenario_move_on_event(source: CardData, target: CardData, event: TriggeredAbility.GameEventType) -> TriggeredAbility:
	var ability: TriggeredAbility = TriggeredAbility.new(source, event, EffectType.Type.MOVE_CARD)
	ability.effect_parameters = {"Origin": "Battlefield", "Destination": "Battlefield", "Targets": [target]}
	source.triggered_abilities.append(ability)
	ability.register_to_game(game)
	return ability

func test_rest_damage_before_combat_resolution() -> bool:
	_rest_scenario_creature("Combat Anchor", GameZone.e.COMBAT_PLAYER_1, true, 9)
	var survivor: CardData = _rest_scenario_creature("Camp Survivor", GameZone.e.LOCATION_1_PLAYER_CAMP, true)
	var after_start: CardData = _rest_scenario_creature("Damaged After Start", GameZone.e.LOCATION_1_PLAYER_CAMP, true)
	var killed: CardData = _rest_scenario_creature("Killed Before Resolution", GameZone.e.LOCATION_1_PLAYER_CAMP, true, 3)
	var lethal_after_start: CardData = _rest_scenario_creature("Killed After Start", GameZone.e.LOCATION_1_PLAYER_CAMP, true, 3)
	survivor.receiveDamage(2)
	await EffectFactory.execute_effect(EffectType.Type.DEAL_DAMAGE, {"Targets": [killed], "NumDamage": 3}, survivor, game)
	await game.start_combat_for_zone(GameZone.e.COMBAT_PLAYER_1)
	after_start.receiveDamage(2)
	await EffectFactory.execute_effect(EffectType.Type.DEAL_DAMAGE, {"Targets": [lethal_after_start], "NumDamage": 3}, survivor, game)
	if not assert_test_equal(game.game_data.get_card_zone(killed), GameZone.e.GRAVEYARD_PLAYER, "Lethal damage before combat should remove the creature"):
		return false
	if not assert_test_equal(game.game_data.get_card_zone(lethal_after_start), GameZone.e.GRAVEYARD_PLAYER, "Lethal damage after combat starts should remove the creature"):
		return false
	await game.resolve_combat_for_zone(GameZone.e.COMBAT_PLAYER_1)
	if not assert_test_equal(survivor.getDamage(), 1, "A damaged creature still in camp should heal"):
		return false
	if not assert_test_equal(after_start.getDamage(), 1, "Non-lethal damage after combat starts should be healed"):
		return false
	if not assert_test_equal(killed.getDamage(), 3, "A dead creature should not heal"):
		return false
	return assert_test_equal(lethal_after_start.getDamage(), 3, "A creature killed after start should not heal")

func test_rest_damage_during_combat_phases() -> bool:
	_rest_scenario_creature("Phase Anchor", GameZone.e.COMBAT_PLAYER_1, true, 9)
	var nonlethal: CardData = _rest_scenario_creature("Damaged Before Strikes", GameZone.e.LOCATION_1_PLAYER_CAMP, true)
	var lethal: CardData = _rest_scenario_creature("Killed Before Strikes", GameZone.e.LOCATION_1_PLAYER_CAMP, true, 3)
	game.before_strike.connect(func(_card: CardData, _zone: GameZone.e):
		nonlethal.receiveDamage(2)
		lethal.receiveDamage(3), CONNECT_ONE_SHOT)
	await game.resolve_combat_for_zone(GameZone.e.COMBAT_PLAYER_1)
	if not assert_test_equal(nonlethal.getDamage(), 1, "Non-lethal damage before strikes should be healed at rest"):
		return false
	if not assert_test_equal(game.game_data.get_card_zone(lethal), GameZone.e.GRAVEYARD_PLAYER, "Lethal damage before strikes should remove the creature before rest"):
		return false
	return assert_test_equal(lethal.getDamage(), 3, "A creature killed during combat should not rest")

func test_rest_after_death_is_replaced() -> bool:
	var creature: CardData = _rest_scenario_creature("Death Replaced", GameZone.e.LOCATION_1_PLAYER_CAMP, true, 3)
	var effect: _RestDeathReplacementEffect = _RestDeathReplacementEffect.new(
		creature, {"EventType": EffectType.Type.DEATH}, {})
	game.runtime.replacements.register_replacement_effect(effect)
	creature.receiveDamage(3)
	await game.resolve_combat_for_zone(GameZone.e.COMBAT_PLAYER_1)
	game.runtime.replacements.unregister_replacement_effect(effect)
	if not assert_test_equal(game.game_data.get_card_zone(creature), GameZone.e.LOCATION_1_PLAYER_CAMP, "The death replacement should keep the creature in camp"):
		return false
	return assert_test_equal(creature.getDamage(), 1, "The creature should heal from rest after its death is replaced")

func test_rest_fighters_survive_or_die() -> bool:
	var player: CardData = _rest_scenario_creature("Surviving Fighter", GameZone.e.COMBAT_PLAYER_1, true, 5)
	var opponent: CardData = _rest_scenario_creature("Lethal Fighter", GameZone.e.COMBAT_OPPONENT_1, false, 3)
	await game.resolve_combat_for_zone(GameZone.e.COMBAT_PLAYER_1)
	if not assert_test_equal(game.game_data.get_card_zone(player), GameZone.e.LOCATION_1_PLAYER_CAMP, "The survivor should return to camp"):
		return false
	if not assert_test_equal(player.getDamage(), 3, "The surviving fighter should not rest when returned to camp"):
		return false
	if not assert_test_equal(game.game_data.get_card_zone(opponent), GameZone.e.GRAVEYARD_OPPONENT, "The opponent should die from lethal combat damage"):
		return false
	return assert_test_equal(opponent.getDamage(), 5, "A fighter killed in combat should not rest")

func test_rest_fighter_moved_to_camp_before_strike() -> bool:
	var fighter: CardData = _rest_scenario_creature("Retreating Fighter", GameZone.e.COMBAT_PLAYER_1, true, 9)
	fighter.receiveDamage(2)
	var ability: TriggeredAbility = _rest_scenario_move_on_event(fighter, fighter, TriggeredAbility.GameEventType.BEFORE_STRIKE)
	await game.resolve_combat_for_zone(GameZone.e.COMBAT_PLAYER_1)
	ability.effect_parameters.erase("Targets")
	if not assert_test_equal(game.game_data.get_card_zone(fighter), GameZone.e.LOCATION_1_PLAYER_CAMP, "The fighter should move into camp before rest"):
		return false
	return assert_test_equal(fighter.getDamage(), 1, "A fighter moved into camp before rest should heal")

func test_rest_fighter_moved_to_camp_on_strike() -> bool:
	var fighter: CardData = _rest_scenario_creature("Retreating On Strike", GameZone.e.COMBAT_PLAYER_1, true, 9)
	fighter.receiveDamage(2)
	var ability: TriggeredAbility = _rest_scenario_move_on_event(fighter, fighter, TriggeredAbility.GameEventType.STRIKE)
	await game.resolve_combat_for_zone(GameZone.e.COMBAT_PLAYER_1)
	ability.effect_parameters.erase("Targets")
	if not assert_test_equal(game.game_data.get_card_zone(fighter), GameZone.e.LOCATION_1_PLAYER_CAMP, "The fighter should move into camp during its strike"):
		return false
	return assert_test_equal(fighter.getDamage(), 1, "A fighter in camp at the rest check should heal")

func test_rest_creature_moved_from_camp_to_combat() -> bool:
	_rest_scenario_creature("Combat Anchor", GameZone.e.COMBAT_PLAYER_1, true, 1)
	var creature: CardData = _rest_scenario_creature("Late Fighter", GameZone.e.LOCATION_1_PLAYER_CAMP, true, 3)
	creature.receiveDamage(2)
	game.before_strike.connect(func(_card: CardData, _zone: GameZone.e):
		game.execute_move_card(creature, GameZone.e.COMBAT_PLAYER_1), CONNECT_ONE_SHOT)
	await game.resolve_combat_for_zone(GameZone.e.COMBAT_PLAYER_1)
	if not assert_test_equal(game.game_data.get_card_zone(creature), GameZone.e.LOCATION_1_PLAYER_CAMP, "The late fighter should return to camp after combat"):
		return false
	return assert_test_equal(creature.getDamage(), 2, "A creature in combat at the rest check should not heal")

func test_rest_other_locations_are_isolated() -> bool:
	var local_player: CardData = _rest_scenario_creature("Local Player", GameZone.e.LOCATION_1_PLAYER_CAMP, true)
	var local_opponent: CardData = _rest_scenario_creature("Local Opponent", GameZone.e.LOCATION_1_OPPONENT_CAMP, false)
	var other_cards: Array[CardData] = [
		_rest_scenario_creature("Player Location 2", GameZone.e.LOCATION_2_PLAYER_CAMP, true),
		_rest_scenario_creature("Opponent Location 2", GameZone.e.LOCATION_2_OPPONENT_CAMP, false),
		_rest_scenario_creature("Player Location 3", GameZone.e.LOCATION_3_PLAYER_CAMP, true),
		_rest_scenario_creature("Opponent Location 3", GameZone.e.LOCATION_3_OPPONENT_CAMP, false),
	]
	for card: CardData in [local_player, local_opponent]:
		card.receiveDamage(2)
	var rest_abilities: Array[ActivatedAbility] = []
	var gold_before: Array[int] = []
	for card: CardData in other_cards:
		card.receiveDamage(2)
		var ability: ActivatedAbility = ActivatedAbility.new(card, EffectType.Type.ADD_GOLD)
		ability.exhausts_on_use = true
		ability.refreshes_on_turn_start = false
		ability.mark_exhausted()
		card.activated_abilities.append(ability)
		rest_abilities.append(ability)
		var rest_trigger: TriggeredAbility = TriggeredAbility.new(card, TriggeredAbility.GameEventType.ON_REST, EffectType.Type.ADD_GOLD)
		rest_trigger.trigger_conditions[TriggeredAbility.TriggerCondition.VALID_CARD] = "Card.Self"
		card.triggered_abilities.append(rest_trigger)
		rest_trigger.register_to_game(game)
		gold_before.append(game.game_data.get_gold_pool(card).getValue())
	await game.resolve_combat_for_zone(GameZone.e.COMBAT_PLAYER_1)
	if not assert_test_equal(local_player.getDamage(), 1, "Local player creature should rest"):
		return false
	if not assert_test_equal(local_opponent.getDamage(), 1, "Local opponent creature should rest"):
		return false
	for index: int in range(other_cards.size()):
		if not assert_test_equal(other_cards[index].getDamage(), 2, "Other locations should not heal"):
			return false
		if not assert_test_false(rest_abilities[index].is_available(), "Other locations should not refresh abilities"):
			return false
		if not assert_test_equal(game.game_data.get_gold_pool(other_cards[index]).getValue(), gold_before[index], "Other locations should not receive rest events"):
			return false
	return true

func test_rest_creature_moved_to_other_location_during_combat() -> bool:
	_rest_scenario_creature("Move Anchor", GameZone.e.COMBAT_PLAYER_1, true)
	var creature: CardData = _rest_scenario_creature("Moved to Another Camp", GameZone.e.LOCATION_1_PLAYER_CAMP, true)
	creature.receiveDamage(2)
	game.before_strike.connect(func(_card: CardData, _zone: GameZone.e):
		game.execute_move_card(creature, GameZone.e.LOCATION_2_PLAYER_CAMP), CONNECT_ONE_SHOT)
	await game.resolve_combat_for_zone(GameZone.e.COMBAT_PLAYER_1)
	if not assert_test_equal(game.game_data.get_card_zone(creature), GameZone.e.LOCATION_2_PLAYER_CAMP, "The creature should move to the other camp"):
		return false
	if not assert_test_equal(creature.getDamage(), 2, "The first location should not rest a creature moved away"):
		return false
	await game.resolve_combat_for_zone(GameZone.e.COMBAT_PLAYER_2)
	return assert_test_equal(creature.getDamage(), 1, "The creature should rest when its new location resolves")

func test_rest_late_camp_move_and_post_combat_damage() -> bool:
	var source: CardData = _rest_scenario_creature("End Combat Source", GameZone.e.LOCATION_1_PLAYER_CAMP, true)
	var moved: CardData = _rest_scenario_creature("Late Camp Arrival", GameZone.e.LOCATION_2_PLAYER_CAMP, true)
	source.receiveDamage(2)
	moved.receiveDamage(2)
	_rest_scenario_move_on_event(source, moved, TriggeredAbility.GameEventType.END_OF_COMBAT)
	game.end_of_combat.connect(func(_card: CardData, _zone: GameZone.e): source.receiveDamage(2), CONNECT_ONE_SHOT)
	await game.resolve_combat_for_zone(GameZone.e.COMBAT_PLAYER_1)
	if not assert_test_equal(source.getDamage(), 3, "Damage after resting should apply after the heal"):
		return false
	if not assert_test_equal(game.game_data.get_card_zone(moved), GameZone.e.LOCATION_1_PLAYER_CAMP, "The end-of-combat effect should move the creature into camp"):
		return false
	return assert_test_equal(moved.getDamage(), 2, "A creature entering camp after rest should not heal")

func test_rest_creature_killed_after_combat() -> bool:
	var creature: CardData = _rest_scenario_creature("Killed After Rest", GameZone.e.LOCATION_1_PLAYER_CAMP, true, 3)
	creature.receiveDamage(2)
	var ability: TriggeredAbility = TriggeredAbility.new(creature, TriggeredAbility.GameEventType.END_OF_COMBAT, EffectType.Type.DEAL_DAMAGE)
	ability.effect_parameters = {"Targets": [creature], "NumDamage": 2}
	creature.triggered_abilities.append(ability)
	ability.register_to_game(game)
	await game.resolve_combat_for_zone(GameZone.e.COMBAT_PLAYER_1)
	ability.effect_parameters.erase("Targets")
	if not assert_test_equal(creature.getDamage(), 3, "The rest heal should occur before the lethal end-of-combat damage"):
		return false
	return assert_test_equal(game.game_data.get_card_zone(creature), GameZone.e.GRAVEYARD_PLAYER, "The creature should die after resting")

func test_rest_heals_camp_creatures_on_both_sides() -> bool:
	var template: CardData = CardData.new()
	template.cardName = "Resting Creature"
	template.addType(CardData.CardType.CREATURE)
	template._power = 10
	template._toughness = 10
	var player: CardData = game.createCardData(template, GameZone.e.LOCATION_1_PLAYER_CAMP, true)
	var opponent: CardData = game.createCardData(template, GameZone.e.LOCATION_1_OPPONENT_CAMP, false)
	var fighter: CardData = _rest_scenario_creature("Resting Fighter", GameZone.e.COMBAT_PLAYER_1, true, 9)
	var other_location: CardData = game.createCardData(template, GameZone.e.LOCATION_2_PLAYER_CAMP, true)
	var relic_template: CardData = CardData.new()
	relic_template.cardName = "Resting Relic"
	relic_template.addType(CardData.CardType.RELIC)
	relic_template._power = 10
	relic_template._toughness = 10
	var relic: CardData = game.createCardData(relic_template, GameZone.e.LOCATION_1_PLAYER_CAMP, true)
	for card: CardData in [player, opponent, fighter, other_location, relic]:
		card.receiveDamage(2)
	await game.resolveCombatInZone(GameZone.e.COMBAT_PLAYER_1)
	if not assert_test_equal(player.getDamage(), 1, "The player's camp creature should heal one damage"):
		return false
	if not assert_test_equal(opponent.getDamage(), 1, "The opponent's camp creature should heal one damage"):
		return false
	if not assert_test_equal(fighter.getDamage(), 2, "A creature that fought should not rest"):
		return false
	if not assert_test_equal(other_location.getDamage(), 2, "A creature at another location should not rest"):
		return false
	return assert_test_equal(relic.getDamage(), 2, "A non-creature should not rest")

func test_rest_healing_uses_replacement_effect() -> bool:
	var creature: CardData = _make_exhaustion_test_creature("Rest Heal Replacement")
	creature.power = 10
	creature.toughness = 10
	creature.receiveDamage(3)
	var effect: _RestHealReplacementEffect = _RestHealReplacementEffect.new(
		creature, {"EventType": EffectType.Type.HEAL}, {})
	game.runtime.replacements.register_replacement_effect(effect)
	await _rest_via_combat(creature)
	game.runtime.replacements.unregister_replacement_effect(effect)
	return assert_test_equal(creature.getDamage(), 1, "A heal replacement should adjust the resting heal amount")

func test_rest_healing_replacement_is_per_creature() -> bool:
	var boosted: CardData = _rest_scenario_creature("Boosted Healing", GameZone.e.LOCATION_1_PLAYER_CAMP, true)
	var normal: CardData = _rest_scenario_creature("Normal Healing", GameZone.e.LOCATION_1_OPPONENT_CAMP, false)
	boosted.receiveDamage(3)
	normal.receiveDamage(3)
	var effect: _SelfHealReplacementEffect = _SelfHealReplacementEffect.new(
		boosted, {"EventType": EffectType.Type.HEAL}, {})
	game.runtime.replacements.register_replacement_effect(effect)
	await game.resolve_combat_for_zone(GameZone.e.COMBAT_PLAYER_1)
	game.runtime.replacements.unregister_replacement_effect(effect)
	if not assert_test_equal(boosted.getDamage(), 1, "The replacement should heal its owner by two"):
		return false
	return assert_test_equal(normal.getDamage(), 2, "The replacement should not change another creature's heal")

func test_multi_target_heal_applies_replacements_per_event() -> bool:
	var boosted: CardData = _rest_scenario_creature("Boosted Spell Heal", GameZone.e.LOCATION_1_PLAYER_CAMP, true)
	var normal: CardData = _rest_scenario_creature("Normal Spell Heal", GameZone.e.LOCATION_1_OPPONENT_CAMP, false)
	boosted.receiveDamage(3)
	normal.receiveDamage(3)
	var replacement: _SelfHealReplacementEffect = _SelfHealReplacementEffect.new(
		boosted, {"EventType": EffectType.Type.HEAL}, {})
	game.runtime.replacements.register_replacement_effect(replacement)
	var trigger: TriggeredAbility = TriggeredAbility.new(boosted, TriggeredAbility.GameEventType.CARD_HEALED, EffectType.Type.ADD_GOLD)
	trigger.exhausts_on_use = false
	boosted.triggered_abilities.append(trigger)
	trigger.register_to_game(game)
	var heal_ability: ActivatedAbility = ActivatedAbility.new(boosted, EffectType.Type.HEAL)
	heal_ability.effect_parameters = {"Targets": [boosted, normal]}
	var observed_gold: Array[int] = []
	var observer: Callable = func(_card: CardData, _context: Dictionary): observed_gold.append(game.game_data.player_gold.getValue())
	game.card_healed.connect(observer)
	setPlayerGold(0)
	await AbilityManagerAL.executeAbilityEffect(boosted, heal_ability, game)
	game.card_healed.disconnect(observer)
	game.runtime.replacements.unregister_replacement_effect(replacement)
	if not assert_test_equal(boosted.getDamage(), 1, "The self replacement should apply exactly once"):
		return false
	if not assert_test_equal(normal.getDamage(), 2, "The other target should receive the unmodified heal"):
		return false
	if not assert_test_equal(observed_gold, [0, 0], "Healing triggers should wait for the entire multi-target effect"):
		return false
	return assert_test_equal(game.game_data.player_gold.getValue(), 2, "Both healing events should trigger after the effect")

func test_heal_event_can_be_replaced_by_another_effect() -> bool:
	var source: CardData = _rest_scenario_creature("Heal Replacement", GameZone.e.LOCATION_1_PLAYER_CAMP, true)
	source.receiveDamage(2)
	var replacement: _CancelHealReplacementEffect = _CancelHealReplacementEffect.new(
		source, {"EventType": EffectType.Type.HEAL},
		{"svar_data": {"effect_type": "AddGold", "parameters": {"Amount": 7}}})
	game.runtime.replacements.register_replacement_effect(replacement)
	setPlayerGold(0)
	await EffectFactory.execute_effect(EffectType.Type.HEAL, {"Targets": [source]}, source, game)
	game.runtime.replacements.unregister_replacement_effect(replacement)
	if not assert_test_equal(source.getDamage(), 2, "The replaced healing event should not heal"):
		return false
	return assert_test_equal(game.game_data.player_gold.getValue(), 7, "The replacement effect should resolve instead")

func test_replaced_event_preserves_original_effect_source() -> bool:
	var source: CardData = _rest_scenario_creature("Original Effect Source", GameZone.e.LOCATION_1_PLAYER_CAMP, true)
	var target: CardData = _rest_scenario_creature("Replacement Owner", GameZone.e.LOCATION_1_OPPONENT_CAMP, false)
	target.receiveDamage(1)
	var replacement: _CancelHealReplacementEffect = _CancelHealReplacementEffect.new(
		target, {"EventType": EffectType.Type.HEAL},
		{"svar_data": {"effect_type": "AddGold", "parameters": {"Amount": 1}}})
	game.runtime.replacements.register_replacement_effect(replacement)
	setPlayerGold(0)
	var opponent_gold_before: int = game.game_data.get_gold_pool(target).getValue()
	await EffectFactory.execute_effect(EffectType.Type.HEAL, {"Targets": [target]}, source, game)
	game.runtime.replacements.unregister_replacement_effect(replacement)
	if not assert_test_equal(game.game_data.player_gold.getValue(), 1, "The replacement effect should keep the original effect source"):
		return false
	return assert_test_equal(game.game_data.get_gold_pool(target).getValue(), opponent_gold_before, "The replacement owner's gold should not change")

func test_damage_event_replacement_and_trigger() -> bool:
	var source: CardData = _rest_scenario_creature("Damage Source", GameZone.e.LOCATION_1_PLAYER_CAMP, true)
	var target: CardData = _rest_scenario_creature("Damage Target", GameZone.e.LOCATION_1_OPPONENT_CAMP, false)
	var replacement: _DamageAmountReplacementEffect = _DamageAmountReplacementEffect.new(
		source, {"EventType": EffectType.Type.DEAL_DAMAGE}, {})
	game.runtime.replacements.register_replacement_effect(replacement)
	var trigger: TriggeredAbility = TriggeredAbility.new(source, TriggeredAbility.GameEventType.DAMAGE_DEALT, EffectType.Type.ADD_GOLD)
	source.triggered_abilities.append(trigger)
	trigger.register_to_game(game)
	setPlayerGold(0)
	await EffectFactory.execute_effect(EffectType.Type.DEAL_DAMAGE, {"Targets": [target], "NumDamage": 3}, source, game)
	game.runtime.replacements.unregister_replacement_effect(replacement)
	if not assert_test_equal(target.getDamage(), 1, "The damage event should apply its replacement"):
		return false
	return assert_test_equal(game.game_data.player_gold.getValue(), 1, "The applied damage should emit a triggerable event")

func test_damage_trigger_preserves_event_context() -> bool:
	var source: CardData = _rest_scenario_creature("Damage Context Source", GameZone.e.LOCATION_1_PLAYER_CAMP, true)
	var target: CardData = _rest_scenario_creature("Damage Context Target", GameZone.e.LOCATION_1_OPPONENT_CAMP, false)
	var observer: CardData = _rest_scenario_creature("Damage Context Observer", GameZone.e.LOCATION_1_PLAYER_CAMP, true)
	var modifier: _DamageAmountReplacementEffect = _DamageAmountReplacementEffect.new(
		source, {"EventType": EffectType.Type.DEAL_DAMAGE}, {})
	var capture: _CaptureTriggerContextReplacement = _CaptureTriggerContextReplacement.new(
		observer, {"EventType": EffectType.Type.ADD_GOLD}, {})
	game.runtime.replacements.register_replacement_effect(modifier)
	game.runtime.replacements.register_replacement_effect(capture)
	var ability: TriggeredAbility = TriggeredAbility.new(observer, TriggeredAbility.GameEventType.DAMAGE_DEALT, EffectType.Type.ADD_GOLD)
	observer.triggered_abilities.append(ability)
	ability.register_to_game(game)
	game.effect_resolution_depth += 1
	await EffectFactory.execute_effect(EffectType.Type.DEAL_DAMAGE, {"Targets": [target], "NumDamage": 3}, source, game)
	var was_deferred: bool = capture.contexts.is_empty()
	target.receiveDamage(2)
	game.effect_resolution_depth -= 1
	await game.resolve_queue()
	game.runtime.replacements.unregister_replacement_effect(modifier)
	game.runtime.replacements.unregister_replacement_effect(capture)
	if not assert_test_true(was_deferred, "The trigger should wait for the enclosing resolution"):
		return false
	if not assert_test_equal(capture.contexts.size(), 1, "One trigger should carry its event context into the resulting effect"):
		return false
	var context: Dictionary = capture.contexts[0]
	if not assert_test_equal(context.get("source"), source, "The context should retain the damage source"):
		return false
	if not assert_test_equal(context.get("affected_card"), target, "The context should retain the affected card"):
		return false
	if not assert_test_equal(context.get("requested_amount"), 3, "The context should retain the amount before replacement"):
		return false
	if not assert_test_equal(context.get("actual_amount"), 1, "The context should retain the applied amount"):
		return false
	return assert_test_equal(context.get("event_type"), TriggeredAbility.GameEventType.DAMAGE_DEALT, "The context should identify the event type")

func test_replacement_lineage_prevents_damage_draw_cycle() -> bool:
	var source: CardData = _rest_scenario_creature("Cycle Source", GameZone.e.LOCATION_1_PLAYER_CAMP, true)
	var target: CardData = _rest_scenario_creature("Cycle Target", GameZone.e.LOCATION_1_OPPONENT_CAMP, false)
	var damage_replacement: _SubstituteEventReplacement = _SubstituteEventReplacement.new(
		source, {"EventType": EffectType.Type.DEAL_DAMAGE},
		{"svar_data": {"effect_type": "Draw", "parameters": {"Amount": 1}}})
	var draw_replacement: _SubstituteEventReplacement = _SubstituteEventReplacement.new(
		source, {"EventType": EffectType.Type.DRAW},
		{"svar_data": {"effect_type": "DealDamage", "parameters": {"Targets": [target], "NumDamage": 2}}})
	game.runtime.replacements.register_replacement_effect(damage_replacement)
	game.runtime.replacements.register_replacement_effect(draw_replacement)
	await EffectFactory.execute_effect(EffectType.Type.DEAL_DAMAGE, {"Targets": [target], "NumDamage": 3}, source, game)
	game.runtime.replacements.unregister_replacement_effect(damage_replacement)
	game.runtime.replacements.unregister_replacement_effect(draw_replacement)
	if not assert_test_equal(damage_replacement.count, 1, "The damage replacement should apply once to the lineage"):
		return false
	if not assert_test_equal(draw_replacement.count, 1, "The draw replacement should apply once to the lineage"):
		return false
	return assert_test_equal(target.getDamage(), 2, "The final replacement damage should be applied")

func test_event_owner_defaults_to_source_owner_not_controller() -> bool:
	var source: CardData = _rest_scenario_creature("Owned By Opponent", GameZone.e.LOCATION_1_PLAYER_CAMP, true)
	source.playerOwned = false
	var script = load("res://Shared/scripts/Abilities/Events/GameEvent.gd")
	var event = script.new(EffectType.Type.ADD_GOLD, {"Amount": 2}, source)
	var before: int = game.game_data.commander_gold.value
	setPlayerGold(0)
	await game.event_resolver.resolve(event, game)
	if not assert_test_equal(event.eventOwner, Effect.GameEventScript.Owner.OPPONENT, "The event should belong to the source's owner, not its controller"):
		return false
	if not assert_test_equal(game.game_data.player_gold.value, 0, "The source's controller should not receive the resource"):
		return false
	return assert_test_equal(game.game_data.commander_gold.value, before + 2, "The source's owner should receive the resource")

func test_source_free_replacement_preserves_owner_and_null_source() -> bool:
	for player_side: bool in [true, false]:
		var target_zone: GameZone.e = GameZone.camp_zone_for(0, player_side)
		var provider_zone: GameZone.e = GameZone.camp_zone_for(0, not player_side)
		var target: CardData = _rest_scenario_creature("Rest Owner", target_zone, player_side)
		target.receiveDamage(1)
		var provider: CardData = _rest_scenario_creature("Other Replacement Owner", provider_zone, not player_side)
		var replacement: _SubstituteEventReplacement = _SubstituteEventReplacement.new(
			provider, {"EventType": EffectType.Type.HEAL},
			{"svar_data": {"effect_type": "CreateToken", "parameters": {
				"TokenScript": "Upper half", "subAbility_effect_type": "AddGold",
				"subAbility_parameters": {"Amount": 2}
			}}})
		game.runtime.replacements.register_replacement_effect(replacement)
		var script = load("res://Shared/scripts/Abilities/Events/GameEvent.gd")
		var event = script.new(EffectType.Type.HEAL, {"Targets": [target], "Amount": 1, "Cause": "Rest"}, null)
		var pool: SignalInt = game.game_data.player_gold if player_side else game.game_data.commander_gold
		var before: int = pool.value
		await game.event_resolver.resolve(event, game)
		game.runtime.replacements.unregister_replacement_effect(replacement)
		if not assert_test_equal(pool.value, before + 2, "The replacement should resolve for the affected card's controller"):
			return false
		var token: CardData = event.result.affected_cards[0]
		if not assert_test_equal(token.playerOwned, player_side, "The token should belong to the event owner, not the replacement provider"):
			return false
		if not assert_test_equal(game.game_data.get_card_zone(token), target_zone, "Relative destinations should use event ownership"):
			return false
		for record: Dictionary in event.result.events:
			if not assert_test_null(record["source"], "Every replacement operation should preserve the source-free event's null source"):
				return false
	return true

func test_replacement_can_take_ownership_without_changing_source() -> bool:
	var source: CardData = _rest_scenario_creature("Original Source", GameZone.e.LOCATION_1_PLAYER_CAMP, true)
	var target: CardData = _rest_scenario_creature("Damage Target", GameZone.e.LOCATION_1_OPPONENT_CAMP, false)
	var provider: CardData = _rest_scenario_creature("Replacement Provider", GameZone.e.LOCATION_1_OPPONENT_CAMP, false)
	var replacement: _TakeEventOwnershipReplacement = _TakeEventOwnershipReplacement.new(
		provider, {"EventType": EffectType.Type.DEAL_DAMAGE},
		{"svar_data": {"effect_type": "CreateToken", "parameters": {
			"TokenScript": "Upper half", "subAbility_effect_type": "AddGold",
			"subAbility_parameters": {"Amount": 2}
		}}})
	game.runtime.replacements.register_replacement_effect(replacement)
	var script = load("res://Shared/scripts/Abilities/Events/GameEvent.gd")
	var event = script.new(EffectType.Type.DEAL_DAMAGE, {"Targets": [target], "NumDamage": 1}, source)
	var before: int = game.game_data.commander_gold.value
	await game.event_resolver.resolve(event, game)
	game.runtime.replacements.unregister_replacement_effect(replacement)
	var token: CardData = event.result.affected_cards[0]
	if not assert_test_false(token.playerOwned, "The replacement should create its token for the new event owner"):
		return false
	if not assert_test_equal(game.game_data.commander_gold.value, before + 2, "All steps of the replacement chain should inherit the new owner"):
		return false
	for record: Dictionary in event.result.events:
		if not assert_test_equal(record["source"], source, "Changing the owner must not change the original source"):
			return false
	return true

func test_in_place_replacement_changes_token_event_owner() -> bool:
	for player_side: bool in [true, false]:
		var source: CardData = _rest_scenario_creature("Token Source", GameZone.camp_zone_for(1, player_side), player_side)
		var provider: CardData = _rest_scenario_creature("Token Replacement Owner", GameZone.camp_zone_for(0, not player_side), not player_side)
		var replacement: _TakeEventOwnershipReplacement = _TakeEventOwnershipReplacement.new(
			provider, {"EventType": EffectType.Type.CREATE_TOKEN}, {})
		game.runtime.replacements.register_replacement_effect(replacement)
		var effect: CreateTokenEffect = CreateTokenEffect.new()
		var params: Dictionary = {"TokenScript": "Upper half"}
		effect._parse_parameters(params, source, game.runtime)
		var events: Array = effect.create_events(params, source, game.runtime)
		var cards: Array[CardData] = await game.event_resolver.resolve(events[0], game)
		game.runtime.replacements.unregister_replacement_effect(replacement)
		if not assert_test_equal(cards.size(), 1, "The token event should complete"):
			return false
		if not assert_test_equal(cards[0].playerOwned, not player_side, "An in-place replacement should change token ownership"):
			return false
		if not assert_test_equal(game.game_data.get_card_zone(cards[0]), GameZone.camp_zone_for(1, not player_side), "The token's relative destination should use the new owner at the creator's battlefield, not the replacement provider's"):
			return false
		if not assert_test_equal(events[0].source, source, "An in-place replacement should preserve the original source"):
			return false
	return true

func test_turn_draw_owner_is_explicit_and_source_free() -> bool:
	game.game_data.get_cards_in_zone(GameZone.e.DECK_PLAYER).clear()
	addCardToDeck(get_test_card_template("Goblin"), true)
	var deck_card: CardData = game.game_data.get_cards_in_zone(GameZone.e.DECK_PLAYER)[0]
	deck_card.playerControlled = false
	var provider: CardData = _rest_scenario_creature("Draw Replacement", GameZone.e.LOCATION_1_OPPONENT_CAMP, false)
	var replacement: _SubstituteEventReplacement = _SubstituteEventReplacement.new(
		provider, {"EventType": EffectType.Type.MOVE_CARD},
		{"svar_data": {"effect_type": "AddGold", "parameters": {"Amount": 2}}})
	game.runtime.replacements.register_replacement_effect(replacement)
	setPlayerGold(0)
	var draw_result: Dictionary = await game.drawCard(1, true, "TurnStart")
	game.runtime.replacements.unregister_replacement_effect(replacement)
	if not assert_test_equal(game.game_data.player_gold.value, 2, "The drawing player owns the automatic draw even if the drawn card has another controller"):
		return false
	return assert_test_null(draw_result["events"][0]["source"], "A turn draw replacement must not acquire a card source")

func test_source_free_replacement_retains_lieutenant_resources() -> bool:
	var lieutenant: LieutenantData = game.game_data.get_lieutenant_data_by_role("aggro")
	var target: CardData = _rest_scenario_creature("Lieutenant Rest Target", GameZone.e.LOCATION_1_OPPONENT_CAMP, false)
	target.lieutenant_role = lieutenant.role
	target.receiveDamage(1)
	var provider: CardData = _rest_scenario_creature("Player Replacement", GameZone.e.LOCATION_1_PLAYER_CAMP, true)
	game.game_data.get_cards_in_zone(lieutenant.deck_zone).clear()
	var drawn_card: CardData = game.createCardData(get_test_card_template("Goblin"), lieutenant.deck_zone, false)
	var replacement: _SubstituteEventReplacement = _SubstituteEventReplacement.new(
		provider, {"EventType": EffectType.Type.HEAL},
		{"svar_data": {"effect_type": "AddGold", "parameters": {
			"Amount": 2, "subAbility_effect_type": "Draw",
			"subAbility_parameters": {"Amount": 1}
		}}})
	game.runtime.replacements.register_replacement_effect(replacement)
	var script = load("res://Shared/scripts/Abilities/Events/GameEvent.gd")
	var event = script.new(EffectType.Type.HEAL, {"Targets": [target], "Amount": 1}, null)
	var before: int = lieutenant.gold.value
	await game.event_resolver.resolve(event, game)
	game.runtime.replacements.unregister_replacement_effect(replacement)
	if not assert_test_equal(lieutenant.gold.value, before + 2, "A source-free replacement should retain the Lieutenant gold pool"):
		return false
	if not assert_test_equal(game.game_data.get_card_zone(drawn_card), lieutenant.hand_zone, "The replacement should draw from and into the same Lieutenant's zones"):
		return false
	return assert_test_equal(drawn_card.lieutenant_role, lieutenant.role, "Drawn cards should retain the event owner's Lieutenant role")

func test_draw_owner_change_preserves_trigger_ability_ownership() -> bool:
	var source: CardData = _rest_scenario_creature("Player Draw Source", GameZone.e.LOCATION_1_PLAYER_CAMP, true)
	var provider: CardData = _rest_scenario_creature("Opponent Draw Owner", GameZone.e.LOCATION_1_OPPONENT_CAMP, false)
	game.game_data.get_cards_in_zone(GameZone.e.DECK_OPPONENT).clear()
	var drawn_card: CardData = game.createCardData(get_test_card_template("Goblin"), GameZone.e.DECK_OPPONENT, false)
	var takeover: _TakeEventOwnershipReplacement = _TakeEventOwnershipReplacement.new(
		provider, {"EventType": EffectType.Type.DRAW}, {})
	var capture: _CaptureTriggerContextReplacement = _CaptureTriggerContextReplacement.new(
		source, {"EventType": EffectType.Type.ADD_GOLD}, {})
	game.runtime.replacements.register_replacement_effect(takeover)
	game.runtime.replacements.register_replacement_effect(capture)
	var ability: TriggeredAbility = TriggeredAbility.new(source, TriggeredAbility.GameEventType.CARD_DRAWN, EffectType.Type.ADD_GOLD)
	ability.exhausts_on_use = false
	source.triggered_abilities.append(ability)
	ability.register_to_game(game)
	setPlayerGold(0)
	await EffectFactory.execute_effect(EffectType.Type.DRAW, {"Amount": 1}, source, game)
	game.runtime.replacements.unregister_replacement_effect(takeover)
	game.runtime.replacements.unregister_replacement_effect(capture)
	if not assert_test_equal(game.game_data.get_card_zone(drawn_card), GameZone.e.HAND_COMMANDER, "The draw should use the new owner's deck and hand"):
		return false
	if not assert_test_equal(capture.contexts.size(), 1, "The replaced draw should emit exactly one contextual trigger"):
		return false
	if not assert_test_equal(capture.contexts[0]["source"], source, "The draw notification should preserve its original source"):
		return false
	if not assert_test_equal(capture.contexts[0]["eventOwner"], Effect.GameEventScript.Owner.OPPONENT, "The draw notification should identify its final owner"):
		return false
	return assert_test_equal(game.game_data.player_gold.value, 1, "The independent triggered ability should still resolve for its own source owner")

func test_turn_draw_movement_can_change_owner_and_notify_once() -> bool:
	var provider: CardData = _rest_scenario_creature("Draw Movement Owner", GameZone.e.LOCATION_1_OPPONENT_CAMP, false)
	var observer: CardData = _rest_scenario_creature("Player Draw Observer", GameZone.e.LOCATION_1_PLAYER_CAMP, true)
	game.game_data.get_cards_in_zone(GameZone.e.DECK_PLAYER).clear()
	var drawn_card: CardData = game.createCardData(get_test_card_template("Goblin"), GameZone.e.DECK_PLAYER, true)
	var takeover: _TakeEventOwnershipReplacement = _TakeEventOwnershipReplacement.new(
		provider, {"EventType": EffectType.Type.MOVE_CARD}, {})
	var capture: _CaptureTriggerContextReplacement = _CaptureTriggerContextReplacement.new(
		observer, {"EventType": EffectType.Type.ADD_GOLD}, {})
	game.runtime.replacements.register_replacement_effect(takeover)
	game.runtime.replacements.register_replacement_effect(capture)
	var ability: TriggeredAbility = TriggeredAbility.new(observer, TriggeredAbility.GameEventType.CARD_DRAWN, EffectType.Type.ADD_GOLD)
	observer.triggered_abilities.append(ability)
	ability.register_to_game(game)
	await game.drawCard(1, true, "TurnStart")
	game.runtime.replacements.unregister_replacement_effect(takeover)
	game.runtime.replacements.unregister_replacement_effect(capture)
	if not assert_test_equal(game.game_data.get_card_zone(drawn_card), GameZone.e.HAND_COMMANDER, "Changing the draw movement's owner should redirect its owner-relative hand"):
		return false
	if not assert_test_equal(capture.contexts.size(), 1, "A redirected automatic draw must emit exactly one notification"):
		return false
	if not assert_test_equal(capture.contexts[0]["eventOwner"], Effect.GameEventScript.Owner.OPPONENT, "The notification should identify the final movement owner"):
		return false
	if not assert_test_equal(capture.contexts[0]["cause"], "TurnStart", "A redirected draw should preserve its original cause"):
		return false
	return assert_test_null(capture.contexts[0]["source"], "Changing a draw movement's owner must not invent a source")

func test_owner_metadata_survives_immediate_and_queued_continuations() -> bool:
	var source: CardData = _rest_scenario_creature("Continuation Source", GameZone.e.LOCATION_1_PLAYER_CAMP, true)
	for mode: String in ["if_success", "when_success"]:
		var before: int = game.game_data.commander_gold.value
		setPlayerGold(0)
		game.effect_resolution_depth += 1
		await EffectFactory.execute_effect(EffectType.Type.ADD_GOLD, {
			"Amount": 1, "eventOwner": Effect.GameEventScript.Owner.OPPONENT,
			"subAbility_mode": mode, "subAbility_effect_type": "AddGold",
			"subAbility_parameters": {"Amount": 2}
		}, source, game)
		var expected_before_queue: int = before + (1 if mode == "when_success" else 3)
		var actual_before_queue: int = game.game_data.commander_gold.value
		game.effect_resolution_depth -= 1
		await game.resolve_queue()
		if not assert_test_equal(actual_before_queue, expected_before_queue, "Ownership must survive the appropriate continuation timing"):
			return false
		if not assert_test_equal(game.game_data.commander_gold.value, before + 3, "Both continuation modes should inherit the explicit owner"):
			return false
		if not assert_test_equal(game.game_data.player_gold.value, 0, "An explicit event owner should override the original source owner"):
			return false
	return true

func test_owner_change_preserves_explicit_card_destination_redirect() -> bool:
	var source: CardData = _rest_scenario_creature("Card Creation Source", GameZone.e.LOCATION_1_PLAYER_CAMP, true)
	var provider: CardData = _rest_scenario_creature("Card Creation Owner", GameZone.e.LOCATION_1_OPPONENT_CAMP, false)
	var takeover: _TakeEventOwnershipReplacement = _TakeEventOwnershipReplacement.new(
		provider, {"EventType": EffectType.Type.CREATE_CARD},
		{"DestinationZone": GameZone.e.GRAVEYARD_PLAYER})
	game.runtime.replacements.register_replacement_effect(takeover)
	var effect: CreateCardEffect = CreateCardEffect.new()
	var params: Dictionary = {"Pool": "Archetype.Punglynd"}
	effect._parse_parameters(params, source, game.runtime)
	var events: Array = effect.create_events(params, source, game.runtime)
	var cards: Array[CardData] = await game.event_resolver.resolve(events[0], game)
	game.runtime.replacements.unregister_replacement_effect(takeover)
	if not assert_test_equal(cards.size(), 1, "The card creation event should complete"):
		return false
	if not assert_test_false(cards[0].playerOwned, "The created card should belong to the replacement's owner"):
		return false
	return assert_test_equal(game.game_data.get_card_zone(cards[0]), GameZone.e.GRAVEYARD_PLAYER, "Owner-relative hand routing must not override an explicit replacement destination")

func test_replacement_lineage_forks_for_each_event() -> bool:
	var source: CardData = _rest_scenario_creature("Fork Source", GameZone.e.LOCATION_1_PLAYER_CAMP, true)
	var target: CardData = _rest_scenario_creature("Fork Target", GameZone.e.LOCATION_1_OPPONENT_CAMP, false)
	var first: _SubstituteEventReplacement = _SubstituteEventReplacement.new(
		source, {"EventType": EffectType.Type.DEAL_DAMAGE},
		{"svar_data": {"effect_type": "AddGold", "parameters": {
			"subAbility_effect_type": "AddGold", "subAbility_parameters": {}
		}}})
	var second: _SubstituteEventReplacement = _SubstituteEventReplacement.new(
		source, {"EventType": EffectType.Type.ADD_GOLD},
		{"svar_data": {"effect_type": "DealDamage", "parameters": {"Targets": [target], "NumDamage": 1}}})
	game.runtime.replacements.register_replacement_effect(first)
	game.runtime.replacements.register_replacement_effect(second)
	var ability: TriggeredAbility = TriggeredAbility.new(source, TriggeredAbility.GameEventType.DAMAGE_DEALT, EffectType.Type.ADD_GOLD)
	ability.exhausts_on_use = false
	source.triggered_abilities.append(ability)
	ability.register_to_game(game)
	setPlayerGold(0)
	var gold_during_damage: Array[int] = []
	var observer: Callable = func(_card: CardData, _context: Dictionary):
		gold_during_damage.append(game.game_data.player_gold.getValue())
	game.damage_dealt.connect(observer)
	game.effect_resolution_depth += 1
	await EffectFactory.execute_effect(EffectType.Type.DEAL_DAMAGE, {"Targets": [target], "NumDamage": 3}, source, game)
	game.damage_dealt.disconnect(observer)
	game.runtime.replacements.unregister_replacement_effect(first)
	game.runtime.replacements.unregister_replacement_effect(second)
	game.effect_resolution_depth -= 1
	await game.resolve_queue()
	if not assert_test_equal(first.count, 1, "The first replacement should apply once"):
		return false
	if not assert_test_equal(second.count, 2, "Each sibling replacement event should have its own lineage"):
		return false
	if not assert_test_equal(gold_during_damage, [0, 0], "Triggers must wait for the full replacement chain"):
		return false
	return assert_test_equal(target.getDamage(), 2, "Both replacement damage events should resolve")

func test_successful_damage_to_draw_replacement_runs_if_you_do() -> bool:
	game.game_data.get_cards_in_zone(GameZone.e.DECK_PLAYER).clear()
	addCardToDeck(get_test_card_template("Goblin"), true)
	var source: CardData = _rest_scenario_creature("Replacement Followup", GameZone.e.LOCATION_1_PLAYER_CAMP, true)
	var target: CardData = _rest_scenario_creature("Replacement Target", GameZone.e.LOCATION_1_OPPONENT_CAMP, false)
	var replacement: _SubstituteEventReplacement = _SubstituteEventReplacement.new(
		source, {"EventType": EffectType.Type.DEAL_DAMAGE},
		{"svar_data": {"effect_type": "Draw", "parameters": {"Amount": 1}}})
	game.runtime.replacements.register_replacement_effect(replacement)
	setPlayerGold(0)
	await EffectFactory.execute_effect(EffectType.Type.DEAL_DAMAGE, {
		"Targets": [target], "NumDamage": 3, "subAbility_mode": "if_success",
		"subAbility_effect_type": "AddGold", "subAbility_parameters": {"Amount": 2}
	}, source, game)
	game.runtime.replacements.unregister_replacement_effect(replacement)
	if not assert_test_equal(target.getDamage(), 0, "The replaced damage should not happen"):
		return false
	return assert_test_equal(game.game_data.player_gold.getValue(), 2, "A completed replacement should count as success")

func test_replacement_lineage_is_inherited_by_draw_movement() -> bool:
	game.game_data.get_cards_in_zone(GameZone.e.DECK_PLAYER).clear()
	addCardToDeck(get_test_card_template("Goblin"), true)
	var source: CardData = _rest_scenario_creature("Movement Lineage", GameZone.e.LOCATION_1_PLAYER_CAMP, true)
	var replacement: _SubstituteEventReplacement = _SubstituteEventReplacement.new(
		source, {"EventType": EffectType.Type.MOVE_CARD},
		{"svar_data": {"effect_type": "Draw", "parameters": {"Amount": 1}}})
	game.runtime.replacements.register_replacement_effect(replacement)
	await game.execute_move_card(source, GameZone.e.COMBAT_PLAYER_1)
	game.runtime.replacements.unregister_replacement_effect(replacement)
	if not assert_test_equal(replacement.count, 1, "The draw's movement should inherit the replacement lineage"):
		return false
	return assert_test_equal(game.game_data.get_cards_in_zone(GameZone.e.DECK_PLAYER).size(), 0, "The replacement draw should complete")

func test_if_you_dont_runs_for_cancelled_event() -> bool:
	var source: CardData = _rest_scenario_creature("Failure Followup", GameZone.e.LOCATION_1_PLAYER_CAMP, true)
	var target: CardData = _rest_scenario_creature("Cancelled Target", GameZone.e.LOCATION_1_OPPONENT_CAMP, false)
	var replacement: _SubstituteEventReplacement = _SubstituteEventReplacement.new(
		source, {"EventType": EffectType.Type.DEAL_DAMAGE}, {})
	game.runtime.replacements.register_replacement_effect(replacement)
	setPlayerGold(0)
	await EffectFactory.execute_effect(EffectType.Type.DEAL_DAMAGE, {
		"Targets": [target], "NumDamage": 3, "subAbility_mode": "if_failure",
		"subAbility_effect_type": "AddGold", "subAbility_parameters": {"Amount": 2}
	}, source, game)
	game.runtime.replacements.unregister_replacement_effect(replacement)
	return assert_test_equal(game.game_data.player_gold.getValue(), 2, "A cancelled event should run the failure continuation")

func test_if_you_do_checks_all_preceding_steps() -> bool:
	game.game_data.get_cards_in_zone(GameZone.e.DECK_PLAYER).clear()
	var source: CardData = _rest_scenario_creature("Partial Chain", GameZone.e.LOCATION_1_PLAYER_CAMP, true)
	setPlayerGold(0)
	await EffectFactory.execute_effect(EffectType.Type.DRAW, {
		"Amount": 1, "subAbility_effect_type": "AddGold", "subAbility_parameters": {
			"Amount": 1, "subAbility_mode": "if_success",
			"subAbility_effect_type": "AddGold", "subAbility_parameters": {"Amount": 5}
		}
	}, source, game)
	return assert_test_equal(game.game_data.player_gold.getValue(), 1, "A later success must not erase a preceding failure")

func test_if_you_do_requires_every_event_in_a_group() -> bool:
	var source: CardData = _rest_scenario_creature("Group Source", GameZone.e.LOCATION_1_PLAYER_CAMP, true)
	var first: CardData = _rest_scenario_creature("Cancelled Heal", GameZone.e.LOCATION_1_PLAYER_CAMP, true)
	var second: CardData = _rest_scenario_creature("Completed Heal", GameZone.e.LOCATION_1_PLAYER_CAMP, true)
	first.receiveDamage(2)
	second.receiveDamage(2)
	var replacement: _CancelHealReplacementEffect = _CancelHealReplacementEffect.new(
		first, {"EventType": EffectType.Type.HEAL}, {})
	game.runtime.replacements.register_replacement_effect(replacement)
	setPlayerGold(0)
	await EffectFactory.execute_effect(EffectType.Type.HEAL, {
		"Targets": [first, second], "Amount": 1, "subAbility_mode": "if_success",
		"subAbility_effect_type": "AddGold", "subAbility_parameters": {"Amount": 1}
	}, source, game)
	game.runtime.replacements.unregister_replacement_effect(replacement)
	if not assert_test_equal(first.getDamage(), 2, "The first event should be cancelled"):
		return false
	if not assert_test_equal(second.getDamage(), 1, "The second event should still complete"):
		return false
	return assert_test_equal(game.game_data.player_gold.getValue(), 0, "One failed event should prevent the success continuation")

func test_conditional_svar_modes_are_parsed() -> bool:
	var source: CardData = CardData.new()
	var svars: Dictionary = {"Follow": {"effect_type": "AddGold", "parameters": {"Amount": 1}}}
	for test_case: Array in [
		["IfYouDo$ Follow", "if_success"],
		["WhenYouDo$ Follow", "when_success"],
		["IfYouDont$ Follow", "if_failure"]
	]:
		var parsed: Dictionary = CardLoaderAL.parse_single_spell_effect(
			"$ Draw | " + test_case[0], source, svars)
		var params: Dictionary = parsed.get("effect_parameters", {})
		if not assert_test_equal(params.get("subAbility_mode"), test_case[1], "The conditional SVar should retain its mode"):
			return false
		if not assert_test_equal(params.get("subAbility_effect_type"), "AddGold", "The conditional SVar should resolve its effect"):
			return false
	return true

func test_followup_uses_actual_replaced_damage() -> bool:
	var source: CardData = _rest_scenario_creature("Lifesteal Source", GameZone.e.LOCATION_1_PLAYER_CAMP, true)
	var target: CardData = _rest_scenario_creature("Lifesteal Target", GameZone.e.LOCATION_1_OPPONENT_CAMP, false)
	source.receiveDamage(4)
	var replacement: _DamageAmountReplacementEffect = _DamageAmountReplacementEffect.new(
		source, {"EventType": EffectType.Type.DEAL_DAMAGE}, {})
	game.runtime.replacements.register_replacement_effect(replacement)
	await EffectFactory.execute_effect(EffectType.Type.DEAL_DAMAGE, {
		"Targets": [target], "NumDamage": 3, "subAbility_mode": "if_success",
		"subAbility_effect_type": "Heal", "subAbility_parameters": {
			"Targets": [source], "Amount": "PreviousResult.Damage"
		}
	}, source, game)
	game.runtime.replacements.unregister_replacement_effect(replacement)
	if not assert_test_equal(target.getDamage(), 1, "The replacement should reduce damage"):
		return false
	return assert_test_equal(source.getDamage(), 3, "The follow-up should heal the actual damage dealt")

func test_when_you_do_continuation_is_queued() -> bool:
	var source: CardData = _rest_scenario_creature("Queued Continuation", GameZone.e.LOCATION_1_PLAYER_CAMP, true)
	var target: CardData = _rest_scenario_creature("Queued Target", GameZone.e.LOCATION_1_OPPONENT_CAMP, false)
	setPlayerGold(0)
	game.effect_resolution_depth += 1
	await EffectFactory.execute_effect(EffectType.Type.DEAL_DAMAGE, {
		"Targets": [target], "NumDamage": 2, "subAbility_mode": "when_success",
		"subAbility_effect_type": "AddGold", "subAbility_parameters": {"Amount": "PreviousResult.Damage"}
	}, source, game)
	var queued: int = game.trigger_queue.size()
	var before: int = game.game_data.player_gold.getValue()
	game.effect_resolution_depth -= 1
	await game.resolve_queue()
	if not assert_test_equal(before, 0, "A when-you-do continuation must not resolve immediately"):
		return false
	if not assert_test_equal(queued, 1, "A when-you-do continuation should be queued"):
		return false
	return assert_test_equal(game.game_data.player_gold.getValue(), 2, "The queued continuation should receive the recorded damage")

func test_draw_trigger_context_distinguishes_turn_and_effect() -> bool:
	game.game_data.get_cards_in_zone(GameZone.e.DECK_PLAYER).clear()
	addCardToDeck(get_test_card_template("Goblin"), true)
	addCardToDeck(get_test_card_template("Bolt"), true)
	var owner: CardData = _rest_scenario_creature("Draw Context", GameZone.e.LOCATION_1_PLAYER_CAMP, true)
	var capture: _CaptureTriggerContextReplacement = _CaptureTriggerContextReplacement.new(
		owner, {"EventType": EffectType.Type.ADD_GOLD}, {})
	game.runtime.replacements.register_replacement_effect(capture)
	var ability: TriggeredAbility = TriggeredAbility.new(owner, TriggeredAbility.GameEventType.CARD_DRAWN, EffectType.Type.ADD_GOLD)
	ability.exhausts_on_use = false
	owner.triggered_abilities.append(ability)
	ability.register_to_game(game)
	await game.drawCard(1, true, "TurnStart")
	await EffectFactory.execute_effect(EffectType.Type.DRAW, {"Amount": 1}, owner, game)
	addCardToDeck(get_test_card_template("Goblin"), true)
	var moved_card: CardData = game.game_data.get_cards_in_zone(GameZone.e.DECK_PLAYER)[0]
	await game.execute_move_card(moved_card, GameZone.e.HAND_PLAYER, GameZone.e.DECK_PLAYER, -1, "Move", owner)
	game.runtime.replacements.unregister_replacement_effect(capture)
	if not assert_test_equal(capture.contexts.size(), 3, "Automatic, effect and generic movement draws should each generate one trigger"):
		return false
	if not assert_test_equal(capture.contexts[0].get("cause"), "TurnStart", "The first draw should identify the turn-start cause"):
		return false
	if not assert_test_null(capture.contexts[0].get("source"), "The turn draw should have no card source"):
		return false
	if not assert_test_equal(capture.contexts[1].get("cause"), "Effect", "The second draw should identify the effect cause"):
		return false
	if not assert_test_equal(capture.contexts[1].get("source"), owner, "The effect draw should retain its source"):
		return false
	if not assert_test_equal(capture.contexts[1].get("origin_zone"), GameZone.e.DECK_PLAYER, "The draw should retain its origin"):
		return false
	if not assert_test_equal(capture.contexts[2].get("source"), owner, "Generic deck-to-hand movement should preserve its source"):
		return false
	if not assert_test_equal(capture.contexts[2].get("eventOwner"), Effect.GameEventScript.Owner.PLAYER, "Generic deck-to-hand movement should carry its owner"):
		return false
	return assert_test_equal(capture.contexts[1].get("destination_zone"), GameZone.e.HAND_PLAYER, "The draw should retain its destination")

func test_gold_event_applies_replacement_outside_ability_manager() -> bool:
	var source: CardData = _rest_scenario_creature("Gold Source", GameZone.e.LOCATION_1_PLAYER_CAMP, true)
	var replacement: _RestHealReplacementEffect = _RestHealReplacementEffect.new(
		source, {"EventType": EffectType.Type.ADD_GOLD}, {})
	game.runtime.replacements.register_replacement_effect(replacement)
	setPlayerGold(0)
	await EffectFactory.execute_effect(EffectType.Type.ADD_GOLD, {"Amount": 1}, source, game)
	game.runtime.replacements.unregister_replacement_effect(replacement)
	return assert_test_equal(game.game_data.player_gold.getValue(), 2, "A directly executed gold effect should apply its event replacement")

func test_move_event_replacement_is_per_card() -> bool:
	var redirected: CardData = _rest_scenario_creature("Redirected Move", GameZone.e.LOCATION_1_PLAYER_CAMP, true)
	var normal: CardData = _rest_scenario_creature("Normal Move", GameZone.e.LOCATION_1_PLAYER_CAMP, true)
	var replacement: _RedirectMoveReplacementEffect = _RedirectMoveReplacementEffect.new(
		redirected, {"EventType": EffectType.Type.MOVE_CARD}, {})
	game.runtime.replacements.register_replacement_effect(replacement)
	await EffectFactory.execute_effect(
		EffectType.Type.MOVE_CARD,
		{"Origin": "Battlefield", "Destination": "Graveyard.Player", "Targets": [redirected, normal]},
		normal, game)
	game.runtime.replacements.unregister_replacement_effect(replacement)
	if not assert_test_equal(game.game_data.get_card_zone(redirected), GameZone.e.HAND_PLAYER, "The replacement should redirect its matching card"):
		return false
	return assert_test_equal(game.game_data.get_card_zone(normal), GameZone.e.GRAVEYARD_PLAYER, "The other card should use the original destination")

func test_triggered_effect_receives_event_card() -> bool:
	var owner: CardData = _rest_scenario_creature("Switch Owner", GameZone.e.COMBAT_PLAYER_1, true)
	var triggering_card: CardData = _rest_scenario_creature("Switch Target", GameZone.e.COMBAT_PLAYER_1, true)
	var owner_index: int = game.game_data.get_card_combat_index(owner)
	var target_index: int = game.game_data.get_card_combat_index(triggering_card)
	var ability: TriggeredAbility = TriggeredAbility.new(owner, TriggeredAbility.GameEventType.SPELL_CAST, EffectType.Type.SWITCH_POSITIONS)
	ability.effect_parameters = {"SwitchWith": "TriggeredCard", "OnlySameLocation": true}
	owner.triggered_abilities.append(ability)
	ability.register_to_game(game)
	await game.emit_game_event(TriggeredAbility.GameEventType.SPELL_CAST, triggering_card)
	if not assert_test_equal(game.game_data.get_card_combat_index(owner), target_index, "The owner should move to the triggering card's position"):
		return false
	return assert_test_equal(game.game_data.get_card_combat_index(triggering_card), owner_index, "The triggering card should move to the owner's position")

func test_weaken_event_replacement_is_per_card() -> bool:
	var modified: CardData = _rest_scenario_creature("Modified Weaken", GameZone.e.LOCATION_1_PLAYER_CAMP, true, 10)
	var normal: CardData = _rest_scenario_creature("Normal Weaken", GameZone.e.LOCATION_1_PLAYER_CAMP, true, 10)
	var replacement: _PowerAmountReplacementEffect = _PowerAmountReplacementEffect.new(
		modified, {"EventType": EffectType.Type.WEAKEN}, {})
	game.runtime.replacements.register_replacement_effect(replacement)
	await EffectFactory.execute_effect(
		EffectType.Type.WEAKEN, {"Targets": [modified, normal], "PowerBonus": 1}, normal, game)
	game.runtime.replacements.unregister_replacement_effect(replacement)
	if not assert_test_equal(modified.power, 8, "The replacement should modify the matching target"):
		return false
	return assert_test_equal(normal.power, 9, "The other target should retain the original reduction")

func test_draw_effect_queues_each_draw_trigger_until_complete() -> bool:
	game.game_data.get_cards_in_zone(GameZone.e.DECK_PLAYER).clear()
	addCardToDeck(get_test_card_template("Goblin"), true)
	addCardToDeck(get_test_card_template("Bolt"), true)
	var owner: CardData = _rest_scenario_creature("Draw Trigger", GameZone.e.LOCATION_1_PLAYER_CAMP, true)
	var ability: TriggeredAbility = TriggeredAbility.new(owner, TriggeredAbility.GameEventType.CARD_DRAWN, EffectType.Type.ADD_GOLD)
	ability.exhausts_on_use = false
	owner.triggered_abilities.append(ability)
	ability.register_to_game(game)
	setPlayerGold(0)
	var gold_at_draw: Array[int] = []
	var observer: Callable = func(_card: CardData, _context: Dictionary):
		gold_at_draw.append(game.game_data.player_gold.getValue())
	game.card_drawn.connect(observer)
	await EffectFactory.execute_effect(EffectType.Type.DRAW, {"Amount": 2}, owner, game)
	game.card_drawn.disconnect(observer)
	if not assert_test_equal(gold_at_draw, [0, 0], "Draw triggers must not resolve between draws"):
		return false
	if not assert_test_equal(game.game_data.get_cards_in_zone(GameZone.e.DECK_PLAYER).size(), 0, "Both draws should complete"):
		return false
	return assert_test_equal(game.game_data.player_gold.getValue(), 2, "Each draw should trigger the non-exhausting ability")

func test_system_draw_queues_each_draw_trigger_until_batch_complete() -> bool:
	game.game_data.get_cards_in_zone(GameZone.e.DECK_PLAYER).clear()
	addCardToDeck(get_test_card_template("Goblin"), true)
	addCardToDeck(get_test_card_template("Bolt"), true)
	var owner: CardData = _rest_scenario_creature("System Draw Trigger", GameZone.e.LOCATION_1_PLAYER_CAMP, true)
	var ability: TriggeredAbility = TriggeredAbility.new(owner, TriggeredAbility.GameEventType.CARD_DRAWN, EffectType.Type.ADD_GOLD)
	ability.exhausts_on_use = false
	owner.triggered_abilities.append(ability)
	ability.register_to_game(game)
	setPlayerGold(0)
	var gold_at_draw: Array[int] = []
	var observer: Callable = func(_card: CardData, _context: Dictionary):
		gold_at_draw.append(game.game_data.player_gold.getValue())
	game.card_drawn.connect(observer)
	await game.drawCard(2, true, "TurnStart")
	game.card_drawn.disconnect(observer)
	if not assert_test_equal(gold_at_draw, [0, 0], "System draw triggers must not resolve between draws"):
		return false
	return assert_test_equal(game.game_data.player_gold.getValue(), 2, "Each system draw should trigger the ability")

func test_add_type_event_replacement_is_per_card() -> bool:
	var modified: CardData = _rest_scenario_creature("Modified Type", GameZone.e.LOCATION_1_PLAYER_CAMP, true)
	var normal: CardData = _rest_scenario_creature("Normal Type", GameZone.e.LOCATION_1_PLAYER_CAMP, true)
	var replacement: _TypeReplacementEffect = _TypeReplacementEffect.new(
		modified, {"EventType": EffectType.Type.ADD_TYPE}, {})
	game.runtime.replacements.register_replacement_effect(replacement)
	await EffectFactory.execute_effect(
		EffectType.Type.ADD_TYPE, {"Targets": [modified, normal], "Types": "Spell"}, normal, game)
	game.runtime.replacements.unregister_replacement_effect(replacement)
	if not assert_test_true(modified.hasType(CardData.CardType.RELIC), "The matching card should gain the replacement type"):
		return false
	if not assert_test_false(modified.hasType(CardData.CardType.SPELL), "The matching card should not gain the original type"):
		return false
	return assert_test_true(normal.hasType(CardData.CardType.SPELL), "The other card should gain the original type")

func test_sacrifice_event_can_be_cancelled() -> bool:
	var card: CardData = _rest_scenario_creature("Sacrifice Replacement", GameZone.e.LOCATION_1_PLAYER_CAMP, true)
	var replacement: _CancelHealReplacementEffect = _CancelHealReplacementEffect.new(
		card, {"EventType": EffectType.Type.SACRIFICE}, {})
	game.runtime.replacements.register_replacement_effect(replacement)
	await EffectFactory.execute_effect(EffectType.Type.SACRIFICE, {"Defined": "Self"}, card, game)
	game.runtime.replacements.unregister_replacement_effect(replacement)
	return assert_test_equal(game.game_data.get_card_zone(card), GameZone.e.LOCATION_1_PLAYER_CAMP, "A cancelled sacrifice should leave the card in play")

func test_move_replacement_applies_to_sacrifice() -> bool:
	var card: CardData = _rest_scenario_creature("Sacrifice Movement", GameZone.e.LOCATION_1_PLAYER_CAMP, true)
	var replacement: _RedirectMoveReplacementEffect = _RedirectMoveReplacementEffect.new(
		card, {"EventType": EffectType.Type.MOVE_CARD}, {})
	game.runtime.replacements.register_replacement_effect(replacement)
	await EffectFactory.execute_effect(EffectType.Type.SACRIFICE, {"Defined": "Self"}, card, game)
	game.runtime.replacements.unregister_replacement_effect(replacement)
	return assert_test_equal(game.game_data.get_card_zone(card), GameZone.e.HAND_PLAYER, "A movement replacement should redirect a sacrifice")

func test_system_movement_and_death_use_movement_replacements() -> bool:
	var mover: CardData = _rest_scenario_creature("System Movement", GameZone.e.LOCATION_1_PLAYER_CAMP, true)
	var dying: CardData = _rest_scenario_creature("System Death", GameZone.e.LOCATION_1_PLAYER_CAMP, true, 2)
	var move_replacement: _CancelHealReplacementEffect = _CancelHealReplacementEffect.new(
		mover, {"EventType": EffectType.Type.MOVE_CARD}, {})
	var death_replacement: _CancelHealReplacementEffect = _CancelHealReplacementEffect.new(
		dying, {"EventType": EffectType.Type.MOVE_CARD}, {})
	game.runtime.replacements.register_replacement_effect(move_replacement)
	game.runtime.replacements.register_replacement_effect(death_replacement)
	var moved: bool = await game.execute_move_card(mover, GameZone.e.COMBAT_PLAYER_1)
	dying.receiveDamage(2)
	await game.resolveStateBasedAction()
	game.runtime.replacements.unregister_replacement_effect(move_replacement)
	game.runtime.replacements.unregister_replacement_effect(death_replacement)
	if not assert_test_false(moved, "A cancelled system move should report that no move occurred"):
		return false
	if not assert_test_equal(game.game_data.get_card_zone(mover), GameZone.e.LOCATION_1_PLAYER_CAMP, "A cancelled system move should leave the card in place"):
		return false
	return assert_test_equal(game.game_data.get_card_zone(dying), GameZone.e.LOCATION_1_PLAYER_CAMP, "A generic movement replacement should be able to cancel death")

class _CaptureDrawReplacement extends ReplacementEffect:
	var contexts: Array[Dictionary] = []

	func apply_modification(context: Dictionary, _game_context: MatchRuntime) -> Dictionary:
		contexts.append({
			"stage": context["DrawStage"], "cause": context.get("Cause", "Effect"),
			"source": context["SourceCard"], "owner": context["eventOwner"],
			"role": context.get("eventOwnerRole", ""), "amount": context["Amount"]
		})
		return context

func test_every_draw_entry_point_uses_individual_draw_replacements() -> bool:
	var provider: CardData = _rest_scenario_creature("Draw Pipeline Provider", GameZone.e.LOCATION_1_PLAYER_CAMP, true)
	var capture: _CaptureDrawReplacement = _CaptureDrawReplacement.new(
		provider, {"EventType": EffectType.Type.DRAW}, {})
	game.runtime.replacements.register_replacement_effect(capture)
	var cancellation: _SubstituteEventReplacement = _SubstituteEventReplacement.new(
		provider, {"EventType": EffectType.Type.DRAW}, {})
	game.runtime.replacements.register_replacement_effect(cancellation)
	await game.drawCard(2, true, "OpeningHand")
	await game.drawCard(3, true, "TurnStart")
	await EffectFactory.execute_effect(EffectType.Type.DRAW, {"Amount": 2}, provider, game)
	for lieutenant: LieutenantData in game.game_data.lieutenant_datas:
		await game.drawLieutenantCards(lieutenant, 1)
	game.runtime.replacements.unregister_replacement_effect(capture)
	game.runtime.replacements.unregister_replacement_effect(cancellation)
	if not assert_test_equal(cancellation.count, 10, "Every individual draw from all entry points should be replaceable, even with no deck cards"):
		return false
	var expected_causes: Array[String] = ["OpeningHand", "OpeningHand", "TurnStart", "TurnStart", "TurnStart", "Effect", "Effect", "TurnStart", "TurnStart", "TurnStart"]
	for i in range(capture.contexts.size()):
		var context: Dictionary = capture.contexts[i]
		if not assert_test_equal(context["cause"], expected_causes[i], "Draw replacements must receive the original cause"):
			return false
		if not assert_test_equal(context["source"], provider if i in [5, 6] else null, "Automatic draws must stay source-free while ability draws retain their source"):
			return false
		if not assert_test_equal(context["amount"], 1, "Card-stage replacements should see exactly one draw"):
			return false
		if i >= 7 and not assert_test_equal(context["role"], game.game_data.lieutenant_datas[i - 7].role, "Lieutenant draws must carry their own role"):
			return false
	return true

func test_draw_quantity_modification_precedes_individual_replacements() -> bool:
	var provider: CardData = _rest_scenario_creature("Draw Quantity Provider", GameZone.e.LOCATION_1_PLAYER_CAMP, true)
	var per_card: _SubstituteEventReplacement = _SubstituteEventReplacement.new(
		provider, {"EventType": EffectType.Type.DRAW},
		{"svar_data": {"effect_type": "AddGold", "parameters": {"Amount": 1}}})
	game.runtime.replacements.register_replacement_effect(per_card)
	var ability: ReplacementAbility = CardLoaderAL.parse_replacement_effect(
		"Event$ Draw | DrawStage$ Instruction | ReplaceWith$ Twice",
		{"Twice": {"effect_type": "Draw", "parameters": {"Type": "Multiply", "Amount": 2}}}, provider)
	if not assert_test_not_null(ability, "The DSL must parse draw quantity modifiers"):
		return false
	ability.apply_to_game(game)
	for side: bool in [true, false]:
		var pool: SignalInt = game.game_data.player_gold if side else game.game_data.commander_gold
		var before: int = pool.value
		var result: Dictionary = await game.drawCard(3, side, "TurnStart")
		if not assert_test_equal(pool.value, before + 6, "Draw three doubled should produce six independently replaced draws"):
			return false
		if not assert_test_true(result["success"], "Successful replacements should still complete the draw instruction"):
			return false
		if not assert_test_equal(result["cards"].size(), 0, "Replacing draws with gold must not report any actual cards drawn"):
			return false
	ability.remove_from_game(game)
	game.runtime.replacements.unregister_replacement_effect(per_card)
	return assert_test_equal(per_card.count, 12, "Sibling draws must each independently apply the per-card replacement")

func test_draw_quantity_modifiers_compose_and_preserve_notifications() -> bool:
	var provider: CardData = _rest_scenario_creature("Composed Quantity", GameZone.e.LOCATION_1_PLAYER_CAMP, true)
	game.game_data.get_cards_in_zone(GameZone.e.DECK_PLAYER).clear()
	for i in range(6):
		addCardToDeck(get_test_card_template("Goblin"), true)
	var count_script = preload("res://Shared/scripts/Abilities/ReplacementEffects/ReplaceNumericParameterEffect.gd")
	var add: ReplacementEffect = count_script.new(provider,
		{"EventType": EffectType.Type.DRAW, "DrawStage": "Instruction"}, {"Type": "Add", "Amount": 1})
	var multiply: ReplacementEffect = count_script.new(provider,
		{"EventType": EffectType.Type.DRAW, "DrawStage": "Instruction"}, {"Type": "Multiply", "Amount": 2})
	game.runtime.replacements.register_replacement_effect(add)
	game.runtime.replacements.register_replacement_effect(multiply)
	var notifications: Array[CardData] = []
	var observer: Callable = func(card: CardData, _context: Dictionary): notifications.append(card)
	game.card_drawn.connect(observer)
	var result: Dictionary = await game.drawCard(2, true, "OpeningHand")
	game.card_drawn.disconnect(observer)
	game.runtime.replacements.unregister_replacement_effect(add)
	game.runtime.replacements.unregister_replacement_effect(multiply)
	if not assert_test_equal(result["cards"].size(), 6, "Quantity modifiers should compose once each: (2 + 1) * 2"):
		return false
	return assert_test_equal(notifications, result["cards"], "Each actual draw should emit one notification in draw order")

func test_entire_draw_instruction_can_be_replaced() -> bool:
	var provider: CardData = _rest_scenario_creature("Whole Instruction Replacement", GameZone.e.LOCATION_1_PLAYER_CAMP, true)
	var replacement: _SubstituteEventReplacement = _SubstituteEventReplacement.new(
		provider, {"EventType": EffectType.Type.DRAW, "DrawStage": "Instruction"},
		{"svar_data": {"effect_type": "AddGold", "parameters": {"Amount": 4}}})
	game.runtime.replacements.register_replacement_effect(replacement)
	setPlayerGold(0)
	var result: Dictionary = await game.drawCard(3, true, "TurnStart")
	game.runtime.replacements.unregister_replacement_effect(replacement)
	if not assert_test_equal(replacement.count, 1, "Instruction-stage substitutions must run once, not once per card"):
		return false
	if not assert_test_equal(game.game_data.player_gold.value, 4, "The whole instruction should be replaced with a single operation"):
		return false
	return assert_test_equal(result["cards"].size(), 0, "A fully replaced instruction must not draw cards")

func test_top_card_movement_is_replaceable_draw_for_all_decks() -> bool:
	var provider: CardData = _rest_scenario_creature("Top Movement Replacement", GameZone.e.LOCATION_1_PLAYER_CAMP, true)
	var replacement: _SubstituteEventReplacement = _SubstituteEventReplacement.new(
		provider, {"EventType": EffectType.Type.DRAW},
		{"svar_data": {"effect_type": "AddGold", "parameters": {"Amount": 1}}})
	game.runtime.replacements.register_replacement_effect(replacement)
	var decks: Array[GameZone.e] = [GameZone.e.DECK_PLAYER, GameZone.e.DECK_OPPONENT, GameZone.e.DECK_COMMANDER, GameZone.e.DECK_AGGRO, GameZone.e.DECK_CONTROL, GameZone.e.DECK_COMBO]
	var hands: Array[GameZone.e] = [GameZone.e.HAND_PLAYER, GameZone.e.HAND_COMMANDER, GameZone.e.HAND_COMMANDER, GameZone.e.HAND_AGGRO, GameZone.e.HAND_CONTROL, GameZone.e.HAND_COMBO]
	for i in range(decks.size()):
		game.game_data.get_cards_in_zone(decks[i]).clear()
		var top: CardData = game.createCardData(get_test_card_template("Goblin"), decks[i], i == 0)
		var moved: bool = await game.execute_move_card(top, hands[i], decks[i])
		if not assert_test_false(moved, "Draw prevention/substitution must intercept top-card movement before the move"):
			return false
		if not assert_test_equal(game.game_data.get_card_zone(top), decks[i], "A replaced draw must leave its original top card in the deck"):
			return false
	game.runtime.replacements.unregister_replacement_effect(replacement)
	return assert_test_equal(replacement.count, 6, "Top-to-hand movement should enter the draw pipeline for every deck")

func test_search_moves_never_trigger_or_use_draw_replacements() -> bool:
	var provider: CardData = _rest_scenario_creature("Search Observer", GameZone.e.LOCATION_1_PLAYER_CAMP, true)
	var quantity: _SubstituteEventReplacement = _SubstituteEventReplacement.new(
		provider, {"EventType": EffectType.Type.DRAW, "DrawStage": "Instruction"}, {})
	var draw: _SubstituteEventReplacement = _SubstituteEventReplacement.new(
		provider, {"EventType": EffectType.Type.DRAW}, {})
	game.runtime.replacements.register_replacement_effect(quantity)
	game.runtime.replacements.register_replacement_effect(draw)
	var notifications: Array[CardData] = []
	var observer: Callable = func(card: CardData, _context: Dictionary): notifications.append(card)
	game.card_drawn.connect(observer)
	for side: bool in [true, false]:
		var deck_zone: GameZone.e = GameZone.e.DECK_PLAYER if side else GameZone.e.DECK_OPPONENT
		var hand_zone: GameZone.e = GameZone.e.HAND_PLAYER if side else GameZone.e.HAND_COMMANDER
		game.game_data.get_cards_in_zone(deck_zone).clear()
		var top: CardData = game.createCardData(get_test_card_template("Goblin"), deck_zone, side)
		var next: CardData = game.createCardData(get_test_card_template("Bolt"), deck_zone, side)
		await game.execute_move_card(next, hand_zone, deck_zone, -1, "Search", provider)
		await game.execute_move_card(top, hand_zone, deck_zone, -1, "Search", provider)
		if not assert_test_equal(game.game_data.get_card_zone(top), hand_zone, "Searching for the top card must still bypass draw prevention"):
			return false
		if not assert_test_equal(game.game_data.get_card_zone(next), hand_zone, "Searching for a non-top card must bypass draw prevention"):
			return false
	game.card_drawn.disconnect(observer)
	game.runtime.replacements.unregister_replacement_effect(quantity)
	game.runtime.replacements.unregister_replacement_effect(draw)
	if not assert_test_equal(quantity.count + draw.count, 0, "Search moves must never enter either draw stage"):
		return false
	return assert_test_equal(notifications, [], "Search moves must never emit a draw notification")

func test_search_move_effect_and_dsl_preserve_search_classification() -> bool:
	var source: CardData = _rest_scenario_creature("Search Effect Source", GameZone.e.LOCATION_1_PLAYER_CAMP, true)
	var replacement: _SubstituteEventReplacement = _SubstituteEventReplacement.new(
		source, {"EventType": EffectType.Type.DRAW}, {})
	game.runtime.replacements.register_replacement_effect(replacement)
	var parsed: Dictionary = CardLoaderAL.parse_single_spell_effect(
		"MoveCard | Origin$ Deck.Player | Destination$ Hand.Player | Cause$ Search | Choice$ Player | NumCard$ 1", source)
	if not assert_test_equal(parsed["effect_parameters"].get("Cause"), "Search", "The card DSL must expose search classification"):
		return false
	game.game_data.get_cards_in_zone(GameZone.e.DECK_PLAYER).clear()
	var top: CardData = game.createCardData(get_test_card_template("Goblin"), GameZone.e.DECK_PLAYER, true)
	var params: Dictionary = parsed["effect_parameters"].duplicate()
	params["Targets"] = [top]
	await EffectFactory.execute_effect(EffectType.Type.MOVE_CARD, params, source, game)
	if not assert_test_equal(game.game_data.get_card_zone(top), GameZone.e.HAND_PLAYER, "An explicitly classified search effect must not be prevented as a draw"):
		return false
	var next: CardData = game.createCardData(get_test_card_template("Goblin"), GameZone.e.DECK_PLAYER, true)
	params.erase("Cause")
	params["Targets"] = [next]
	await EffectFactory.execute_effect(EffectType.Type.MOVE_CARD, params, source, game)
	game.runtime.replacements.unregister_replacement_effect(replacement)
	if not assert_test_equal(game.game_data.get_card_zone(next), GameZone.e.HAND_PLAYER, "Player-selected deck movement must automatically be classified as Search"):
		return false
	return assert_test_equal(replacement.count, 0, "Neither explicit nor player-selected search movement should enter draw replacement resolution")

func test_non_top_movement_is_not_regular_draw() -> bool:
	var source: CardData = _rest_scenario_creature("Non-top Movement", GameZone.e.LOCATION_1_PLAYER_CAMP, true)
	game.game_data.get_cards_in_zone(GameZone.e.DECK_PLAYER).clear()
	game.createCardData(get_test_card_template("Goblin"), GameZone.e.DECK_PLAYER, true)
	var selected: CardData = game.createCardData(get_test_card_template("Bolt"), GameZone.e.DECK_PLAYER, true)
	var replacement: _SubstituteEventReplacement = _SubstituteEventReplacement.new(
		source, {"EventType": EffectType.Type.DRAW}, {})
	game.runtime.replacements.register_replacement_effect(replacement)
	var notifications: Array[CardData] = []
	var observer: Callable = func(card: CardData, _context: Dictionary): notifications.append(card)
	game.card_drawn.connect(observer)
	await game.execute_move_card(selected, GameZone.e.HAND_PLAYER)
	game.card_drawn.disconnect(observer)
	game.runtime.replacements.unregister_replacement_effect(replacement)
	if not assert_test_equal(game.game_data.get_card_zone(selected), GameZone.e.HAND_PLAYER, "Moving a non-top card should remain an ordinary movement"):
		return false
	if not assert_test_equal(replacement.count, 0, "A non-top ordinary move should not invoke a regular draw replacement"):
		return false
	return assert_test_equal(notifications, [], "Moving a non-top card must not emit a regular draw notification")

class _ReplaceFirstDraw extends _SubstituteEventReplacement:
	func applies_to_specific(_context: Dictionary, _game_context: MatchRuntime) -> bool:
		return count == 0

func test_draw_sequence_reads_current_top_after_each_replacement() -> bool:
	var provider: CardData = _rest_scenario_creature("First Draw Replacement", GameZone.e.LOCATION_1_PLAYER_CAMP, true)
	game.game_data.get_cards_in_zone(GameZone.e.DECK_PLAYER).clear()
	var top: CardData = game.createCardData(get_test_card_template("Goblin"), GameZone.e.DECK_PLAYER, true)
	var next: CardData = game.createCardData(get_test_card_template("Bolt"), GameZone.e.DECK_PLAYER, true)
	var replacement: _ReplaceFirstDraw = _ReplaceFirstDraw.new(
		provider, {"EventType": EffectType.Type.DRAW},
		{"svar_data": {"effect_type": "AddGold", "parameters": {"Amount": 1}}})
	game.runtime.replacements.register_replacement_effect(replacement)
	setPlayerGold(0)
	var result: Dictionary = await game.drawCard(2, true, "TurnStart")
	game.runtime.replacements.unregister_replacement_effect(replacement)
	if not assert_test_equal(game.game_data.player_gold.value, 1, "The first replacement must finish before continuing the draw sequence"):
		return false
	if not assert_test_equal(result["cards"], [top], "The second attempt should draw the current top card, not a snapshotted second card"):
		return false
	if not assert_test_equal(game.game_data.get_card_zone(next), GameZone.e.DECK_PLAYER, "Replacing the first draw should not skip its unconsumed card"):
		return false
	return assert_test_true(result["success"], "A successful replacement and subsequent draw should complete successfully")

func test_quantity_modified_ability_draw_and_lieutenant_draw() -> bool:
	var source: CardData = _rest_scenario_creature("Ability Draw Quantity", GameZone.e.LOCATION_1_PLAYER_CAMP, true)
	var script = preload("res://Shared/scripts/Abilities/ReplacementEffects/ReplaceNumericParameterEffect.gd")
	var replacement: ReplacementEffect = script.new(source,
		{"EventType": EffectType.Type.DRAW, "DrawStage": "Instruction"}, {"Type": "Multiply", "Amount": 2})
	game.runtime.replacements.register_replacement_effect(replacement)
	game.game_data.get_cards_in_zone(GameZone.e.DECK_PLAYER).clear()
	for i in range(4):
		addCardToDeck(get_test_card_template("Goblin"), true)
	await EffectFactory.execute_effect(EffectType.Type.DRAW, {"Amount": 2}, source, game)
	if not assert_test_equal(game.game_data.get_cards_in_zone(GameZone.e.DECK_PLAYER).size(), 0, "Ability draw quantities should be modified before individual draws"):
		return false
	var lieutenant: LieutenantData = game.game_data.lieutenant_datas[0]
	game.game_data.get_cards_in_zone(lieutenant.deck_zone).clear()
	var cards: Array[CardData] = []
	for i in range(4):
		cards.append(game.createCardData(get_test_card_template("Goblin"), lieutenant.deck_zone, false))
	await game.drawLieutenantCards(lieutenant, 2)
	game.runtime.replacements.unregister_replacement_effect(replacement)
	for card: CardData in cards:
		if not assert_test_equal(game.game_data.get_card_zone(card), lieutenant.hand_zone, "Doubled Lieutenant draws should retain deck and hand routing"):
			return false
		if not assert_test_equal(card.lieutenant_role, lieutenant.role, "Doubled Lieutenant draws should tag each card"):
			return false
	return true

func test_top_movement_draw_replacement_can_change_resolving_owner() -> bool:
	var provider: CardData = _rest_scenario_creature("Top Draw Takeover", GameZone.e.LOCATION_1_OPPONENT_CAMP, false)
	game.game_data.get_cards_in_zone(GameZone.e.DECK_PLAYER).clear()
	game.game_data.get_cards_in_zone(GameZone.e.DECK_OPPONENT).clear()
	var original: CardData = game.createCardData(get_test_card_template("Goblin"), GameZone.e.DECK_PLAYER, true)
	var stolen_draw: CardData = game.createCardData(get_test_card_template("Bolt"), GameZone.e.DECK_OPPONENT, false)
	var replacement: _TakeEventOwnershipReplacement = _TakeEventOwnershipReplacement.new(
		provider, {"EventType": EffectType.Type.DRAW}, {})
	game.runtime.replacements.register_replacement_effect(replacement)
	await game.execute_move_card(original, GameZone.e.HAND_PLAYER)
	game.runtime.replacements.unregister_replacement_effect(replacement)
	if not assert_test_equal(game.game_data.get_card_zone(original), GameZone.e.DECK_PLAYER, "A taken-over top movement should no longer consume the original player's card"):
		return false
	return assert_test_equal(game.game_data.get_card_zone(stolen_draw), GameZone.e.HAND_COMMANDER, "A top-movement draw should use its new owner's deck and hand")

func test_short_deck_and_zero_draw_outcomes() -> bool:
	game.game_data.get_cards_in_zone(GameZone.e.DECK_PLAYER).clear()
	addCardToDeck(get_test_card_template("Goblin"), true)
	var result: Dictionary = await game.drawCard(2, true)
	if not assert_test_equal(result["cards"].size(), 1, "Drawing from a short deck must report only actual draws"):
		return false
	if not assert_test_false(result["success"], "A missing unreplaced individual draw must fail the instruction"):
		return false
	if not assert_test_equal(result["events"].back()["data"]["amount"], 1, "The draw instruction's final amount must report actual draws, not the requested count"):
		return false
	var zero: Dictionary = await game.drawCard(0, true)
	return assert_test_true(zero["success"], "A zero-card instruction should complete without inventing a failed draw")

func test_search_moves_still_allow_movement_replacements() -> bool:
	var source: CardData = _rest_scenario_creature("Search Movement Provider", GameZone.e.LOCATION_1_PLAYER_CAMP, true)
	game.game_data.get_cards_in_zone(GameZone.e.DECK_PLAYER).clear()
	var top: CardData = game.createCardData(get_test_card_template("Goblin"), GameZone.e.DECK_PLAYER, true)
	var replacement: _SubstituteEventReplacement = _SubstituteEventReplacement.new(
		source, {"EventType": EffectType.Type.MOVE_CARD}, {})
	game.runtime.replacements.register_replacement_effect(replacement)
	await game.execute_move_card(top, GameZone.e.HAND_PLAYER, GameZone.e.DECK_PLAYER, -1, "Search", source)
	game.runtime.replacements.unregister_replacement_effect(replacement)
	if not assert_test_equal(replacement.count, 1, "Searches must still use ordinary movement replacements"):
		return false
	return assert_test_equal(game.game_data.get_card_zone(top), GameZone.e.DECK_PLAYER, "A movement replacement must be able to prevent a search-to-hand move")

func test_replacing_individual_draw_with_more_draws_preserves_lineage() -> bool:
	var source: CardData = _rest_scenario_creature("Nested Draw Quantity", GameZone.e.LOCATION_1_PLAYER_CAMP, true)
	game.game_data.get_cards_in_zone(GameZone.e.DECK_PLAYER).clear()
	for i in range(8):
		addCardToDeck(get_test_card_template("Goblin"), true)
	var count_script = preload("res://Shared/scripts/Abilities/ReplacementEffects/ReplaceNumericParameterEffect.gd")
	var quantity: ReplacementEffect = count_script.new(source,
		{"EventType": EffectType.Type.DRAW, "DrawStage": "Instruction"}, {"Type": "Multiply", "Amount": 2})
	var individual: _SubstituteEventReplacement = _SubstituteEventReplacement.new(
		source, {"EventType": EffectType.Type.DRAW},
		{"svar_data": {"effect_type": "Draw", "parameters": {"Amount": 2}}})
	game.runtime.replacements.register_replacement_effect(quantity)
	game.runtime.replacements.register_replacement_effect(individual)
	var causes: Array[String] = []
	var observer: Callable = func(_card: CardData, context: Dictionary): causes.append(context["cause"])
	game.card_drawn.connect(observer)
	var result: Dictionary = await game.drawCard(2, true, "TurnStart")
	game.card_drawn.disconnect(observer)
	game.runtime.replacements.unregister_replacement_effect(quantity)
	game.runtime.replacements.unregister_replacement_effect(individual)
	if not assert_test_equal(individual.count, 4, "Each doubled sibling draw should apply the individual replacement once"):
		return false
	if not assert_test_equal(result["cards"].size(), 8, "Nested replacement draws must not reapply either inherited replacement"):
		return false
	if not assert_test_equal(causes, ["TurnStart", "TurnStart", "TurnStart", "TurnStart", "TurnStart", "TurnStart", "TurnStart", "TurnStart"], "Nested replacement draws must retain the originating draw cause"):
		return false
	return assert_test_true(result["success"], "Nested replacement draws should complete successfully")

func test_cancelled_draw_retries_current_top_card() -> bool:
	game.game_data.get_cards_in_zone(GameZone.e.DECK_PLAYER).clear()
	addCardToDeck(get_test_card_template("Goblin"), true)
	addCardToDeck(get_test_card_template("Bolt"), true)
	var deck: Array[CardData] = game.game_data.get_cards_in_zone(GameZone.e.DECK_PLAYER)
	var cancelled: CardData = deck[0]
	var drawn: CardData = deck[1]
	var replacement: _CancelHealReplacementEffect = _CancelHealReplacementEffect.new(
		cancelled, {"EventType": EffectType.Type.MOVE_CARD}, {})
	game.runtime.replacements.register_replacement_effect(replacement)
	var notifications: Array[CardData] = []
	var observer: Callable = func(card: CardData, _context: Dictionary): notifications.append(card)
	game.card_drawn.connect(observer)
	await game.drawCard(2, true, "TurnStart")
	game.card_drawn.disconnect(observer)
	game.runtime.replacements.unregister_replacement_effect(replacement)
	if not assert_test_equal(game.game_data.get_card_zone(cancelled), GameZone.e.DECK_PLAYER, "The cancelled card should remain in the deck"):
		return false
	if not assert_test_equal(game.game_data.get_card_zone(drawn), GameZone.e.DECK_PLAYER, "The next draw must not skip the prevented top card"):
		return false
	return assert_test_equal(notifications, [], "Neither prevented draw should emit a draw notification")

func test_channel_from_hand_uses_channel_replacements() -> bool:
	var card: CardData = _rest_scenario_creature("Channeled Card", GameZone.e.HAND_PLAYER, true)
	var replacement: _CancelHealReplacementEffect = _CancelHealReplacementEffect.new(
		card, {"EventType": EffectType.Type.CHANNEL}, {})
	game.runtime.replacements.register_replacement_effect(replacement)
	var notifications: Array[CardData] = []
	var observer: Callable = func(target: CardData): notifications.append(target)
	game.card_channeled.connect(observer)
	var before_gold: int = game.game_data.player_gold.getValue()
	var before_remaining: int = game.game_data.channeling_remaining.value
	var channeled: bool = await game.channel_card(card)
	game.card_channeled.disconnect(observer)
	game.runtime.replacements.unregister_replacement_effect(replacement)
	if not assert_test_false(channeled, "A cancelled channel should not succeed"):
		return false
	if not assert_test_equal(game.game_data.get_card_zone(card), GameZone.e.HAND_PLAYER, "The cancelled card should remain in hand"):
		return false
	if not assert_test_equal(game.game_data.player_gold.getValue(), before_gold, "A cancelled channel should not grant gold"):
		return false
	if not assert_test_equal(notifications, [], "A cancelled channel should not emit a notification"):
		return false
	return assert_test_equal(game.game_data.channeling_remaining.value, before_remaining, "A cancelled channel should not consume a use")

func test_channel_and_recycle_use_distinct_events() -> bool:
	game.game_data.get_cards_in_zone(GameZone.e.GRAVEYARD_PLAYER).clear()
	var hand_card: CardData = _rest_scenario_creature("Channel Event Target", GameZone.e.HAND_PLAYER, true)
	var grave_card: CardData = _rest_scenario_creature("Recycle Event Target", GameZone.e.GRAVEYARD_PLAYER, true)
	var movement_replacement: _CountingReplacementEffect = _CountingReplacementEffect.new(
		grave_card, {"EventType": EffectType.Type.MOVE_CARD}, {})
	game.runtime.replacements.register_replacement_effect(movement_replacement)
	var notifications: Array[CardData] = []
	var observer: Callable = func(card: CardData): notifications.append(card)
	var zone_changes: Array[CardData] = []
	var zone_observer: Callable = func(card: CardData, _origin, _destination): zone_changes.append(card)
	game.card_channeled.connect(observer)
	game.card_changed_zones.connect(zone_observer)
	var channel_result: OperationResult = await EffectFactory.execute_effect(
		EffectType.Type.CHANNEL, {"Targets": [hand_card]}, hand_card, game)
	var recycle_result: OperationResult = await EffectFactory.execute_effect(
		EffectType.Type.RECYCLE, {"Num": 1, "eventOwner": Effect.GameEventScript.Owner.PLAYER}, null, game)
	game.card_channeled.disconnect(observer)
	game.card_changed_zones.disconnect(zone_observer)
	game.runtime.replacements.unregister_replacement_effect(movement_replacement)
	if not assert_test_true(channel_result.success and recycle_result.success, "Both actions should succeed"):
		return false
	if not assert_test_equal(movement_replacement.fire_count, 1, "Recycle should invoke movement replacements"):
		return false
	if not assert_test_equal(channel_result.events[0]["event_type"], EffectType.Type.CHANNEL, "Channel should produce a channel event"):
		return false
	if not assert_test_equal(recycle_result.events[-1]["event_type"], EffectType.Type.RECYCLE_CARD, "Recycle should produce a recycle-card event"):
		return false
	if not assert_test_equal(notifications, [hand_card], "Only channeling should emit card_channeled"):
		return false
	if not assert_test_equal(zone_changes, [grave_card], "Only recycle should emit a zone movement signal"):
		return false
	return assert_test_equal(game.game_data.get_card_zone(grave_card), GameZone.e.EXILE_PLAYER, "Recycled graveyard cards enter exile")

func test_recycle_card_can_be_prevented_without_channeling() -> bool:
	game.game_data.get_cards_in_zone(GameZone.e.GRAVEYARD_PLAYER).clear()
	var card: CardData = _rest_scenario_creature("Prevented Recycle", GameZone.e.GRAVEYARD_PLAYER, true)
	var replacement: _CancelHealReplacementEffect = _CancelHealReplacementEffect.new(
		card, {"EventType": EffectType.Type.RECYCLE_CARD}, {})
	game.runtime.replacements.register_replacement_effect(replacement)
	var result: OperationResult = await EffectFactory.execute_effect(
		EffectType.Type.RECYCLE, {"Num": 1, "eventOwner": Effect.GameEventScript.Owner.PLAYER}, null, game)
	game.runtime.replacements.unregister_replacement_effect(replacement)
	if not assert_test_equal(result.status, OperationResult.Status.PREVENTED, "A recycle-card replacement should prevent recycling"):
		return false
	return assert_test_equal(game.game_data.get_card_zone(card), GameZone.e.GRAVEYARD_PLAYER, "The prevented card stays in the graveyard")

func test_card_channeled_trigger_is_parsed_and_fires() -> bool:
	var template: CardData = CardLoaderAL.parse_card_data(
		"Name:Channel Observer\nTypes:Creature\nPower:1\nToughness:1\n" +
		"T:Mode$ CardChanneled | ValidCard$ Card | Execute$ Gain\n" +
		"SVar:Gain$ AddGold | Amount$ 2")
	if not assert_test_equal(template.triggered_abilities.size(), 1, "CardChanneled trigger should parse"):
		return false
	if not assert_test_equal(template.triggered_abilities[0].game_event_trigger, TriggeredAbility.GameEventType.CARD_CHANNELED, "CardChanneled should map to its dedicated event"):
		return false
	var observer: CardData = game.createCardData(template, GameZone.e.LOCATION_1_PLAYER_CAMP, true)
	for ability: TriggeredAbility in observer.triggered_abilities:
		ability.register_to_game(game)
	var target: CardData = _rest_scenario_creature("Channel Trigger Target", GameZone.e.HAND_PLAYER, true)
	var before: int = game.game_data.player_gold.value
	var success: bool = await game.channel_card(target)
	if not assert_test_true(success, "Channel should succeed"):
		return false
	return assert_test_equal(game.game_data.player_gold.value, before + 3, "Channel gold and triggered gold should both resolve")

func test_channel_unregisters_but_recycle_retains_exile_card_abilities() -> bool:
	game.game_data.get_cards_in_zone(GameZone.e.GRAVEYARD_PLAYER).clear()
	var template: CardData = CardLoaderAL.parse_card_data(
		"Name:Channelled or Recycled Observer\nTypes:Creature\nPower:1\nToughness:1\n" +
		"T:Mode$ CardChanneled | TriggerZones$ Any | Execute$ Gain\n" +
		"SVar:Gain$ AddGold | Amount$ 2")
	var hand_card: CardData = game.createCardData(template, GameZone.e.HAND_PLAYER, true)
	var grave_card: CardData = game.createCardData(template, GameZone.e.GRAVEYARD_PLAYER, true)
	var hand_callback: Callable = hand_card.triggered_abilities[0]._event_callback()
	var grave_callback: Callable = grave_card.triggered_abilities[0]._event_callback()
	if not assert_test_true(game.card_channeled.is_connected(hand_callback) and game.card_channeled.is_connected(grave_callback), "Both card abilities should initially be registered"):
		return false
	var channel_result: bool = await game.channel_card(hand_card)
	var recycle_result: OperationResult = await EffectFactory.execute_effect(
		EffectType.Type.RECYCLE, {"Num": 1, "eventOwner": Effect.GameEventScript.Owner.PLAYER}, null, game)
	if not assert_test_true(channel_result and recycle_result.success,
			"Channel and Recycle should both complete"):
		return false
	return assert_test_true(not game.card_channeled.is_connected(hand_callback)
			and game.card_channeled.is_connected(grave_callback)
			and hand_card.current_zone == GameZone.e.UNKNOWN
			and grave_card.current_zone == GameZone.e.EXILE_PLAYER,
			"Channel removes its card and unregisters abilities, while a recycled Any-zone card remains registered in exile")

func test_channeled_card_can_trigger_before_cleanup() -> bool:
	var template: CardData = CardLoaderAL.parse_card_data(
		"Name:Channel Self\nTypes:Creature\nPower:1\nToughness:1\n" +
		"T:Mode$ CardChanneled | TriggerZones$ Hand | ValidCard$ Card.Self | Execute$ Gain\n" +
		"SVar:Gain$ AddGold | Amount$ 2")
	var card: CardData = game.createCardData(template, GameZone.e.HAND_PLAYER, true)
	var before: int = game.game_data.player_gold.value
	var success: bool = await game.channel_card(card)
	if not assert_test_true(success, "Channel should succeed"):
		return false
	return assert_test_equal(game.game_data.player_gold.value, before + 3, "The channeled card's own trigger should resolve before cleanup")

func test_channel_rejects_cards_outside_hand() -> bool:
	var card: CardData = _rest_scenario_creature("Invalid Channel Target", GameZone.e.GRAVEYARD_PLAYER, true)
	var initial_gold: int = game.game_data.player_gold.value
	var initial_uses: int = game.game_data.channeling_remaining.value
	var channeled: bool = await game.channel_card(card)
	if not assert_test_false(channeled, "A graveyard card cannot be channeled"):
		return false
	if not assert_test_equal(game.game_data.get_card_zone(card), GameZone.e.GRAVEYARD_PLAYER, "The card must remain in the graveyard"):
		return false
	if not assert_test_equal(game.game_data.player_gold.value, initial_gold, "Invalid channeling must not grant gold"):
		return false
	return assert_test_equal(game.game_data.channeling_remaining.value, initial_uses, "Invalid channeling must not consume a use")

func test_invalid_channel_does_not_invoke_replacements() -> bool:
	var hand_card: CardData = _rest_scenario_creature("No Uses", GameZone.e.HAND_PLAYER, true)
	var grave_card: CardData = _rest_scenario_creature("Wrong Zone", GameZone.e.GRAVEYARD_PLAYER, true)
	var replacement: _SubstituteEventReplacement = _SubstituteEventReplacement.new(
		hand_card, {"EventType": EffectType.Type.CHANNEL},
		{"svar_data": {"effect_type": "AddGold", "parameters": {"Amount": 5}}})
	game.runtime.replacements.register_replacement_effect(replacement)
	var before: int = game.game_data.player_gold.value
	game.game_data.channeling_remaining.value = 0
	var no_uses: bool = await game.channel_card(hand_card)
	game.game_data.channeling_remaining.value = 3
	var wrong_zone: OperationResult = await EffectFactory.execute_effect(
		EffectType.Type.CHANNEL, {"Targets": [grave_card]}, hand_card, game)
	game.runtime.replacements.unregister_replacement_effect(replacement)
	if not assert_test_false(no_uses or wrong_zone.success, "Ineligible channel actions must fail"):
		return false
	if not assert_test_equal(replacement.count, 0, "Ineligible actions must not invoke channel replacements"):
		return false
	return assert_test_equal(game.game_data.player_gold.value, before, "Ineligible actions must not run replacement effects")

func test_cancelled_sacrifice_payment_still_pays_activation_cost() -> bool:
	var source: CardData = _rest_scenario_creature("Sacrifice Payment", GameZone.e.LOCATION_1_PLAYER_CAMP, true)
	var ability: ActivatedAbility = ActivatedAbility.new(source, EffectType.Type.ADD_GOLD)
	ability.effect_parameters = {"Amount": 2}
	ability.with_activation_cost({"type": "Sacrifice", "target": "Self", "count": 1})
	var replacement: _CancelHealReplacementEffect = _CancelHealReplacementEffect.new(
		source, {"EventType": EffectType.Type.SACRIFICE}, {})
	game.runtime.replacements.register_replacement_effect(replacement)
	setPlayerGold(0)
	var activated: bool = await AbilityManagerAL.activateAbility(source, ability, game)
	game.runtime.replacements.unregister_replacement_effect(replacement)
	if not assert_test_true(activated, "Initiating the sacrifice event should pay the activation cost"):
		return false
	if not assert_test_equal(game.game_data.get_card_zone(source), GameZone.e.LOCATION_1_PLAYER_CAMP, "The replacement should prevent the sacrifice"):
		return false
	return assert_test_equal(game.game_data.player_gold.getValue(), 2, "The ability should resolve even though the sacrifice was prevented")

func test_combat_damage_is_replaceable_and_emits_context() -> bool:
	var attacker: CardData = _rest_scenario_creature("Combat Source", GameZone.e.COMBAT_PLAYER_1, true, 3)
	var defender: CardData = _rest_scenario_creature("Combat Target", GameZone.e.COMBAT_OPPONENT_1, false, 5)
	var replacement: _DamageAmountReplacementEffect = _DamageAmountReplacementEffect.new(
		attacker, {"EventType": EffectType.Type.DEAL_DAMAGE}, {})
	game.runtime.replacements.register_replacement_effect(replacement)
	var contexts: Array[Dictionary] = []
	var observer: Callable = func(_card: CardData, context: Dictionary): contexts.append(context.duplicate(true))
	game.damage_dealt.connect(observer)
	await game.resolveCombatInZone(GameZone.e.COMBAT_PLAYER_1)
	game.damage_dealt.disconnect(observer)
	game.runtime.replacements.unregister_replacement_effect(replacement)
	if not assert_test_equal(attacker.getDamage(), 1, "The opponent's combat damage should be replaced"):
		return false
	if not assert_test_equal(defender.getDamage(), 1, "The player's combat damage should be replaced"):
		return false
	if not assert_test_equal(contexts.size(), 2, "Both combat damage events should be notified"):
		return false
	if not assert_test_equal(contexts[0].get("cause"), "Combat", "Combat damage should identify its cause"):
		return false
	if not assert_test_equal(contexts[0].get("source"), attacker, "Combat damage should retain the attacker as source"):
		return false
	return assert_test_equal(contexts[0].get("requested_amount"), 3, "The original combat damage should be retained")

func test_defender_damage_events_complete_before_triggers_resolve() -> bool:
	var attacker: CardData = _rest_scenario_creature("Blocked Attacker", GameZone.e.COMBAT_PLAYER_1, true, 3)
	var defender: CardData = _rest_scenario_creature("Blocking Defender", GameZone.e.COMBAT_OPPONENT_1, false, 4)
	var ability: TriggeredAbility = TriggeredAbility.new(attacker, TriggeredAbility.GameEventType.DAMAGE_DEALT, EffectType.Type.ADD_GOLD)
	ability.exhausts_on_use = false
	attacker.triggered_abilities.append(ability)
	ability.register_to_game(game)
	setPlayerGold(0)
	var observed_gold: Array[int] = []
	var observer: Callable = func(_card: CardData, _context: Dictionary): observed_gold.append(game.game_data.player_gold.getValue())
	game.damage_dealt.connect(observer)
	game.game_view.begin_combat()
	await game._resolve_defender_block(attacker, defender)
	await game.game_view.on_combat_finished()
	game.damage_dealt.disconnect(observer)
	if not assert_test_equal(observed_gold, [0, 0], "Neither trigger should resolve between the defender's simultaneous damage events"):
		return false
	if not assert_test_equal(game.game_data.player_gold.getValue(), 2, "Both damage triggers should resolve after the exchange"):
		return false
	if not assert_test_equal(attacker.getDamage(), 4, "The attacker should receive the defender's damage"):
		return false
	return assert_test_equal(defender.getDamage(), 3, "The defender should receive the attacker's damage")

func test_unblocked_combat_location_damage_is_replaceable() -> bool:
	var attacker: CardData = _rest_scenario_creature("Unblocked Attacker", GameZone.e.COMBAT_PLAYER_1, true, 3)
	var replacement: _CancelLocationDamageReplacement = _CancelLocationDamageReplacement.new(
		attacker, {"EventType": EffectType.Type.DEAL_DAMAGE}, {})
	game.runtime.replacements.register_replacement_effect(replacement)
	var zone: CombatZone = game.game_view.get_zone_container(GameZone.e.COMBAT_PLAYER_1) as CombatZone
	var location_data = zone.location_data
	var before_capture: int = location_data.opponent_life.value
	await game.resolveCombatInZone(GameZone.e.COMBAT_PLAYER_1)
	game.runtime.replacements.unregister_replacement_effect(replacement)
	return assert_test_equal(location_data.opponent_life.value, before_capture, "A replacement should be able to cancel unblocked location damage")

func test_effect_creation_only_builds_events() -> bool:
	var source: CardData = _rest_scenario_creature("Event Builder", GameZone.e.LOCATION_1_PLAYER_CAMP, true)
	var effect: AddGoldEffect = AddGoldEffect.new()
	var parameters: Dictionary = {"Amount": 3}
	setPlayerGold(0)
	effect._parse_parameters(parameters, source, game.runtime)
	var events: Array = await effect.create_events(parameters, source, game.runtime)
	if not assert_test_equal(events.size(), 1, "The effect should build a gold event"):
		return false
	if not assert_test_equal(game.game_data.player_gold.getValue(), 0, "Creating the event should not change game state"):
		return false
	await effect.resolve(parameters, source, game)
	return assert_test_equal(game.game_data.player_gold.getValue(), 3, "The parent effect should resolve its event")

func test_factory_effects_implement_event_creation() -> bool:
	var effect_types: Array[EffectType.Type] = [
		EffectType.Type.DEAL_DAMAGE, EffectType.Type.HEAL, EffectType.Type.PUMP,
		EffectType.Type.WEAKEN, EffectType.Type.ADD_KEYWORD, EffectType.Type.CREATE_TOKEN,
		EffectType.Type.CREATE_CARD, EffectType.Type.CAST, EffectType.Type.CREATE_DELAYED_EFFECT,
		EffectType.Type.DRAW, EffectType.Type.ADD_TYPE, EffectType.Type.MOVE_CARD,
		EffectType.Type.SWITCH_POSITIONS, EffectType.Type.SACRIFICE,
		EffectType.Type.REMOVE_CARD_FROM_PLAY, EffectType.Type.ADD_GOLD,
		EffectType.Type.DRAFT, EffectType.Type.RECYCLE, EffectType.Type.CHANNEL,
		EffectType.Type.REDUCE_COST,
		EffectType.Type.RELIC_DURABILITY_TICK
	]
	for type: EffectType.Type in effect_types:
		var effect: Effect = EffectFactory.create_effect(type)
		if not assert_test_not_null(effect, "The factory must create each supported effect"):
			return false
		var script_source: String = effect.get_script().source_code
		if not assert_test_false(script_source.contains("\nfunc execute(") or script_source.contains("\nfunc resolve("), "Effects must not implement the old execution path or override the lifecycle"):
			return false
		if not assert_test_true(effect.has_method("create_events"), EffectType.type_to_string(type) + " must implement or inherit event creation"):
			return false
	return true

func test_events_are_plain_data_with_shared_rule_resolution() -> bool:
	var script = preload("res://Shared/scripts/Abilities/Events/GameEvent.gd")
	var source: CardData = _rest_scenario_creature("Plain Event Source", GameZone.e.LOCATION_1_PLAYER_CAMP, true)
	var parameters: Dictionary = {"Amount": 4}
	var event = script.new(EffectType.Type.ADD_GOLD, parameters, source)
	setPlayerGold(0)
	if not assert_test_false(event.has_method("resolve") or event.has_method("apply"), "Event data must not own execution or replacement logic"):
		return false
	if not assert_test_equal(event.get_script(), script, "Every operation must use the same event data class"):
		return false
	if not assert_test_equal(game.game_data.player_gold.getValue(), 0, "Constructing event data must not apply rules"):
		return false
	await game.event_resolver.resolve(event, game)
	if not assert_test_equal(game.game_data.player_gold.getValue(), 4, "The shared resolver must route the event to its gold rule"):
		return false
	if not assert_test_true(event.result.success, "The resolver must record the completed outcome"):
		return false
	if not assert_test_equal(event.result.events[0]["data"]["amount"], 4, "The rule must provide actual operation data"):
		return false
	return assert_test_equal(parameters, {"Amount": 4}, "Resolution must not mutate the caller's parameter dictionary")

func test_all_production_event_types_have_registered_rules() -> bool:
	var types: Array[EffectType.Type] = [
		EffectType.Type.ADD_GOLD, EffectType.Type.CAST, EffectType.Type.CREATE_TOKEN,
		EffectType.Type.CREATE_CARD, EffectType.Type.DRAFT, EffectType.Type.DEAL_DAMAGE,
		EffectType.Type.CREATE_DELAYED_EFFECT, EffectType.Type.DRAW, EffectType.Type.HEAL,
		EffectType.Type.RELIC_DURABILITY_TICK, EffectType.Type.MOVE_CARD,
		EffectType.Type.REMOVE_CARD_FROM_PLAY, EffectType.Type.SWITCH_POSITIONS,
		EffectType.Type.ADD_TYPE, EffectType.Type.ADD_KEYWORD, EffectType.Type.REDUCE_COST,
		EffectType.Type.PUMP, EffectType.Type.WEAKEN, EffectType.Type.REST
	]
	for type: EffectType.Type in types:
		if not assert_test_true(game.event_resolver.supports_event(type), EffectType.type_to_string(type) + " must have an operation rule"):
			return false
	return assert_test_false(game.event_resolver.supports_event(EffectType.Type.NONE), "Unsupported operations must not silently use a default rule")

func test_custom_event_rules_are_scoped_to_the_resolver() -> bool:
	var script = preload("res://Shared/scripts/Abilities/Events/GameEvent.gd")
	var other_resolver: EventResolver = EventResolver.new()
	if not assert_test_true(game.event_resolver.register_rule(EffectType.Type.NONE, _StateCheckRequestRule), "A rule can extend a resolver without subclassing event data"):
		return false
	var event = script.new(EffectType.Type.NONE, {}, null)
	await game.event_resolver.resolve(event, game)
	if not assert_test_true(event.result.success, "Custom rules must use the same result and resolution lifecycle"):
		return false
	return assert_test_false(other_resolver.supports_event(EffectType.Type.NONE), "Registering an extension must not change another game's resolver")

func test_base_effect_can_build_a_typed_event() -> bool:
	var effect: Effect = Effect.new(EffectType.Type.ADD_GOLD)
	var source: CardData = _rest_scenario_creature("Generic Effect Source", GameZone.e.LOCATION_1_PLAYER_CAMP, true)
	setPlayerGold(0)
	var events: Array = await effect.create_events({"Amount": 3}, source, game.runtime)
	if not assert_test_equal(events.size(), 1, "Simple effects should not require an event-builder subclass"):
		return false
	if not assert_test_equal(events[0].event_type, EffectType.Type.ADD_GOLD, "The effect must carry its operation type"):
		return false
	if not assert_test_equal(game.game_data.player_gold.getValue(), 0, "The generic builder must not mutate state"):
		return false
	await effect.resolve({"NumCards": 3}, source, game)
	return assert_test_equal(game.game_data.player_gold.getValue(), 3, "The generic path must preserve numeric aliases and the full lifecycle")

func test_numeric_replacements_compose_on_damage_and_healing() -> bool:
	var script = preload("res://Shared/scripts/Abilities/ReplacementEffects/ReplaceNumericParameterEffect.gd")
	var source: CardData = _rest_scenario_creature("Numeric Provider", GameZone.e.LOCATION_1_PLAYER_CAMP, true)
	var target: CardData = _rest_scenario_creature("Numeric Target", GameZone.e.LOCATION_1_OPPONENT_CAMP, false, 20)
	var add: ReplacementEffect = script.new(source, {"EventType": EffectType.Type.DEAL_DAMAGE}, {"Parameter": "NumDamage", "Type": "Add", "Amount": 1})
	var multiply: ReplacementEffect = script.new(source, {"EventType": EffectType.Type.DEAL_DAMAGE}, {"Parameter": "NumDamage", "Type": "Multiply", "Amount": 2})
	var heal: ReplacementEffect = script.new(source, {"EventType": EffectType.Type.HEAL}, {"Parameter": "Amount", "Type": "Multiply", "Amount": 2})
	for replacement: ReplacementEffect in [add, multiply, heal]:
		game.runtime.replacements.register_replacement_effect(replacement)
	var notifications: Array[Dictionary] = []
	var observer: Callable = func(_card: CardData, context: Dictionary): notifications.append(context)
	game.damage_dealt.connect(observer)
	await EffectFactory.execute_effect(EffectType.Type.DEAL_DAMAGE, {"Targets": [target], "NumDamage": 2}, source, game)
	game.damage_dealt.disconnect(observer)
	await EffectFactory.execute_effect(EffectType.Type.HEAL, {"Targets": [target], "Amount": 2}, source, game)
	for replacement: ReplacementEffect in [add, multiply, heal]:
		game.runtime.replacements.unregister_replacement_effect(replacement)
	if not assert_test_equal(notifications.size(), 1, "In-place numeric replacements must not create additional damage events"):
		return false
	if not assert_test_equal(notifications[0]["requested_amount"], 2, "Handlers must snapshot requested values before replacement"):
		return false
	if not assert_test_equal(notifications[0]["actual_amount"], 6, "Add then Multiply must compose on the pending damage parameter"):
		return false
	return assert_test_equal(target.getDamage(), 2, "The same numeric modifier implementation must double healing independently")

func test_numeric_replacement_dsl_targets_explicit_parameters() -> bool:
	var source: CardData = _rest_scenario_creature("Numeric DSL Provider", GameZone.e.LOCATION_1_PLAYER_CAMP, true)
	var target: CardData = _rest_scenario_creature("Numeric DSL Target", GameZone.e.LOCATION_1_OPPONENT_CAMP, false, 20)
	var svars: Dictionary = CardLoaderAL._build_svar_effects({"SVar": "DoubleDamage$ DealDamage | Parameter$ NumDamage | Type$ Multiply | Amount$ 2"})
	var ability: ReplacementAbility = CardLoaderAL.parse_replacement_effect(
		"Event$ DealDamage | ReplaceWith$ DoubleDamage", svars, source)
	if not assert_test_not_null(ability, "The loader must recognize explicit numeric parameter replacements"):
		return false
	source.replacement_abilities.append(ability)
	ability.apply_to_game(game)
	await EffectFactory.execute_effect(EffectType.Type.DEAL_DAMAGE, {"Targets": [target], "NumDamage": 3}, source, game)
	ability.remove_from_game(game)
	return assert_test_equal(target.getDamage(), 6, "Numeric modifier DSL must work for non-draw events")

func test_numeric_modifiers_validate_operations_fields_and_values() -> bool:
	var script = preload("res://Shared/scripts/Abilities/ReplacementEffects/ReplaceNumericParameterEffect.gd")
	var modifier: ReplacementEffect = script.new(null, {}, {})
	var fields: Dictionary = {
		"Amount": EffectType.Type.HEAL, "NumDamage": EffectType.Type.DEAL_DAMAGE,
		"PowerBonus": EffectType.Type.PUMP, "tokens_to_create": EffectType.Type.CREATE_TOKEN,
		"NumCard": EffectType.Type.CREATE_CARD
	}
	for parameter: String in fields:
		modifier.conditions["EventType"] = fields[parameter]
		if not assert_test_true(modifier.validate_parameters({"Parameter": parameter, "Type": "Multiply", "Amount": "0"}), "Supported numeric fields must allow zero"):
			return false
	modifier.conditions["EventType"] = EffectType.Type.HEAL
	for invalid: Dictionary in [
		{"Parameter": "SourceCard", "Type": "Add", "Amount": 1},
		{"Parameter": "eventOwner", "Type": "Add", "Amount": 1},
		{"Parameter": "NumDamage", "Type": "Divide", "Amount": 2},
		{"Parameter": "Amount", "Type": "Add", "Amount": -1},
		{"Parameter": "Amount", "Type": "Add", "Amount": "not-a-number"},
		{"Parameter": "Amount", "Type": "Add", "Amount": 1.5},
		{"Parameter": "Amount", "Type": "Add"}
	]:
		if not assert_test_false(modifier.validate_parameters(invalid), "Invalid modifiers must not become silent zero-valued operations"):
			return false
	return true

func test_queued_normal_continuations_snapshot_resolution_context() -> bool:
	var source: CardData = _rest_scenario_creature("Context Source", GameZone.e.LOCATION_1_PLAYER_CAMP, true)
	var first: CardData = _rest_scenario_creature("First Remembered", GameZone.e.LOCATION_1_PLAYER_CAMP, true)
	var second: CardData = _rest_scenario_creature("Second Remembered", GameZone.e.LOCATION_1_PLAYER_CAMP, true)
	first.damage = 3
	second.damage = 3
	var context: ResolutionContext = ResolutionContext.new()
	game.effect_resolution_depth += 1
	var result: OperationResult = await EffectFactory.execute_effect(EffectType.Type.HEAL, {
		"Targets": [first], "Amount": 1, "ResolutionContext": context,
		"subAbility_mode": "when_success", "subAbility_effect_type": "Heal",
		"subAbility_parameters": {"Affected": "Card.Remembered", "Amount": "PreviousResult.LastAmount"}
	}, source, game)
	await EffectFactory.execute_effect(EffectType.Type.HEAL, {
		"Targets": [second], "Amount": 1, "ResolutionContext": context
	}, source, game)
	var pending: int = game.trigger_queue.size()
	game.effect_resolution_depth -= 1
	await game.resolve_queue()
	if not assert_test_equal(pending, 1, "The continuation must wait for the enclosing resolution boundary"):
		return false
	if not assert_test_equal(first.getDamage(), 1, "The queued continuation must use its own remembered cards and previous amount"):
		return false
	if not assert_test_equal(second.getDamage(), 2, "Later changes to the caller's context must not change queued targets"):
		return false
	return assert_test_equal(result.events.size(), 1, "Queued operations must not mutate completed result records")

func test_independent_instruction_contexts_do_not_share_memory() -> bool:
	var source: CardData = _rest_scenario_creature("Isolated Context Source", GameZone.e.LOCATION_1_PLAYER_CAMP, true)
	var target: CardData = _rest_scenario_creature("Isolated Remembered Target", GameZone.e.LOCATION_1_PLAYER_CAMP, true)
	target.damage = 3
	var context: ResolutionContext = ResolutionContext.new()
	await EffectFactory.execute_effect(EffectType.Type.HEAL, {
		"Targets": [target], "Amount": 1, "ResolutionContext": context
	}, source, game)
	var independent: OperationResult = await EffectFactory.execute_effect(EffectType.Type.HEAL, {
		"Affected": "Card.Remembered", "Amount": 1
	}, source, game)
	if not assert_test_false(independent.success, "An independent instruction must not read another resolution's remembered cards"):
		return false
	return assert_test_equal(target.getDamage(), 2, "Only instructions explicitly sharing context can reuse remembered cards")

func test_fallback_preserves_source_free_owner_and_role() -> bool:
	var lieutenant: LieutenantData = game.game_data.lieutenant_datas[0]
	game.game_data.get_cards_in_zone(GameZone.e.GRAVEYARD_OPPONENT).clear()
	var before: int = lieutenant.gold.value
	var player_before: int = game.game_data.player_gold.value
	var result: OperationResult = await EffectFactory.execute_effect(EffectType.Type.RECYCLE, {
		"Num": 1, "eventOwner": Effect.GameEventScript.Owner.OPPONENT, "eventOwnerRole": lieutenant.role,
		"alternativeResolve_effect_type": "AddGold", "alternativeResolve_parameters": {"Amount": 4}
	}, null, game)
	if not assert_test_true(result.success, "A completed fallback replaces the unavailable primary instruction"):
		return false
	if not assert_test_equal(lieutenant.gold.value, before + 4, "Source-free fallbacks must inherit owner and Lieutenant role"):
		return false
	if not assert_test_equal(game.game_data.player_gold.value, player_before, "Fallbacks must not default to the player's resources"):
		return false
	return assert_test_null(result.events[0]["source"], "Fallbacks must not invent an original source")

func test_replacement_fallback_uses_shared_sequence_and_lineage() -> bool:
	var source: CardData = _rest_scenario_creature("Replacement Fallback Source", GameZone.e.LOCATION_1_PLAYER_CAMP, true)
	game.game_data.get_cards_in_zone(GameZone.e.GRAVEYARD_PLAYER).clear()
	var replacement: _SubstituteEventReplacement = _SubstituteEventReplacement.new(source,
		{"EventType": EffectType.Type.ADD_GOLD},
		{"svar_data": {"effect_type": "Recycle", "parameters": {
			"Num": 1, "alternativeResolve_effect_type": "AddGold",
			"alternativeResolve_parameters": {
				"Amount": 3, "subAbility_mode": "when_success", "subAbility_effect_type": "AddGold",
				"subAbility_parameters": {"Amount": "PreviousResult.LastAmount"}
			}
		}}})
	game.runtime.replacements.register_replacement_effect(replacement)
	setPlayerGold(0)
	var event = Effect.GameEventScript.new(EffectType.Type.ADD_GOLD, {"Amount": 1}, source)
	await game.event_resolver.resolve(event, game)
	game.runtime.replacements.unregister_replacement_effect(replacement)
	if not assert_test_equal(replacement.count, 1, "Fallbacks and their queued continuations must retain the pending event's lineage"):
		return false
	if not assert_test_equal(game.game_data.player_gold.value, 6, "Replacement instructions must execute AlternativeResolve and its normal continuation semantics"):
		return false
	if not assert_test_equal(event.result.status, OperationResult.Status.REPLACED, "A successful replacement fallback must count as a successful substitution"):
		return false
	return assert_test_equal(event.result.events.size(), 1, "Queued fallback work must stay outside the original completed result")

func test_fallback_runs_after_prevented_event() -> bool:
	var source: CardData = _rest_scenario_creature("Prevented Fallback", GameZone.e.LOCATION_1_PLAYER_CAMP, true)
	source.damage = 2
	var cancellation: _CancelHealReplacementEffect = _CancelHealReplacementEffect.new(
		source, {"EventType": EffectType.Type.HEAL}, {})
	game.runtime.replacements.register_replacement_effect(cancellation)
	setPlayerGold(0)
	var result: OperationResult = await EffectFactory.execute_effect(EffectType.Type.HEAL, {
		"Targets": [source], "Amount": 1, "alternativeResolve_effect_type": "AddGold",
		"alternativeResolve_parameters": {"Amount": 2}
	}, source, game)
	game.runtime.replacements.unregister_replacement_effect(cancellation)
	if not assert_test_true(result.success, "Fallbacks must also handle event-level prevention"):
		return false
	if not assert_test_equal(source.getDamage(), 2, "A prevented primary instruction must not be applied"):
		return false
	return assert_test_equal(game.game_data.player_gold.value, 2, "The shared sequence must execute the fallback after prevention")

func test_replacement_eligibility_queries_are_pure() -> bool:
	var source: CardData = _rest_scenario_creature("Pure Eligibility", GameZone.e.LOCATION_1_PLAYER_CAMP, true)
	var replacement: _CountingReplacementEffect = _CountingReplacementEffect.new(source,
		{"EventType": EffectType.Type.ADD_GOLD}, {})
	var ability: ReplacementAbility = ReplacementAbility.new(source, EffectType.Type.ADD_GOLD, replacement)
	ability.exhausts_on_use = true
	ability.is_one_time = true
	ability.apply_to_game(game)
	var eligible: bool = replacement.applies_to(EffectType.Type.ADD_GOLD, {"Amount": 1}, game.runtime)
	eligible = eligible and replacement.applies_to(EffectType.Type.ADD_GOLD, {"Amount": 1}, game.runtime)
	var available_before: bool = ability.is_available()
	await EffectFactory.execute_effect(EffectType.Type.ADD_GOLD, {"Amount": 1}, source, game)
	ability.remove_from_game(game)
	if not assert_test_true(eligible and available_before, "Repeated candidate queries must not exhaust or consume a one-time replacement"):
		return false
	if not assert_test_equal(replacement.fire_count, 1, "The selected replacement must apply once"):
		return false
	return assert_test_false(ability.is_available(), "Only actual application consumes the replacement ability")

func test_replacement_registration_order_exhausts_only_selected_candidate() -> bool:
	var source: CardData = _rest_scenario_creature("Replacement Ordering", GameZone.e.LOCATION_1_PLAYER_CAMP, true)
	var cancel: _SubstituteEventReplacement = _SubstituteEventReplacement.new(source, {"EventType": EffectType.Type.ADD_GOLD}, {})
	var later: _CountingReplacementEffect = _CountingReplacementEffect.new(source, {"EventType": EffectType.Type.ADD_GOLD}, {})
	var ability: ReplacementAbility = ReplacementAbility.new(source, EffectType.Type.ADD_GOLD, later)
	ability.exhausts_on_use = true
	game.runtime.replacements.register_replacement_effect(cancel)
	ability.apply_to_game(game)
	var result: OperationResult = await EffectFactory.execute_effect(EffectType.Type.ADD_GOLD, {"Amount": 1}, source, game)
	game.runtime.replacements.unregister_replacement_effect(cancel)
	ability.remove_from_game(game)
	if not assert_test_equal(result.status, OperationResult.Status.PREVENTED, "The first registered replacement must determine the prevented outcome"):
		return false
	return assert_test_true(ability.is_available(), "An eligible but unapplied replacement must remain available")

func test_replacement_you_control_is_relative_to_provider() -> bool:
	var script = preload("res://Shared/scripts/Abilities/ReplacementEffects/ReplaceNumericParameterEffect.gd")
	var source: CardData = _rest_scenario_creature("Opponent Filter Provider", GameZone.e.LOCATION_1_OPPONENT_CAMP, false, 20)
	var player: CardData = _rest_scenario_creature("Player Filter Target", GameZone.e.LOCATION_1_PLAYER_CAMP, true, 20)
	var opponent: CardData = _rest_scenario_creature("Opponent Filter Target", GameZone.e.LOCATION_1_OPPONENT_CAMP, false, 20)
	var replacement: ReplacementEffect = script.new(source,
		{"EventType": EffectType.Type.DEAL_DAMAGE, "ValidCard": "Card.YouCtrl"},
		{"Parameter": "NumDamage", "Type": "Multiply", "Amount": 2})
	game.runtime.replacements.register_replacement_effect(replacement)
	await EffectFactory.execute_effect(EffectType.Type.DEAL_DAMAGE, {"Targets": [player], "NumDamage": 2}, source, game)
	await EffectFactory.execute_effect(EffectType.Type.DEAL_DAMAGE, {"Targets": [opponent], "NumDamage": 2}, player, game)
	game.runtime.replacements.unregister_replacement_effect(replacement)
	if not assert_test_equal(player.getDamage(), 2, "An opponent's YouCtrl replacement must not match the human player's creatures"):
		return false
	return assert_test_equal(opponent.getDamage(), 4, "YouCtrl must match creatures controlled by the replacement provider's side")

func test_cast_outcome_and_conditionals_follow_actual_card_play() -> bool:
	var card: CardData = _rest_scenario_creature("Prevented Cast", GameZone.e.DECK_PLAYER, true)
	var cancellation: _CancelHealReplacementEffect = _CancelHealReplacementEffect.new(
		card, {"EventType": EffectType.Type.MOVE_CARD}, {})
	game.runtime.replacements.register_replacement_effect(cancellation)
	setPlayerGold(0)
	var result: OperationResult = await EffectFactory.execute_effect(EffectType.Type.CAST, {
		"Target": "Self", "subAbility_mode": "if_failure", "subAbility_effect_type": "AddGold",
		"subAbility_parameters": {"Amount": 3}
	}, card, game)
	game.runtime.replacements.unregister_replacement_effect(cancellation)
	if not assert_test_equal(result.status, OperationResult.Status.PREVENTED, "A prevented permanent play must not report a completed cast"):
		return false
	if not assert_test_equal(game.game_data.get_card_zone(card), GameZone.e.DECK_PLAYER, "The prevented cast must leave the card in its original zone"):
		return false
	if not assert_test_equal(game.game_data.player_gold.value, 3, "A prevented cast must take its failure continuation"):
		return false
	return assert_test_equal(result.events[0]["affected_cards"], [], "The failed cast must not claim to have cast the card")

func test_successful_cast_has_completed_typed_outcome() -> bool:
	var card: CardData = _rest_scenario_creature("Completed Cast", GameZone.e.DECK_PLAYER, true)
	var result: OperationResult = await EffectFactory.execute_effect(EffectType.Type.CAST, {"Target": "Self"}, card, game)
	if not assert_test_equal(result.status, OperationResult.Status.COMPLETED, "A permanent entering play must produce a completed cast outcome"):
		return false
	return assert_test_equal(result.affected_cards, [card], "A completed cast must report the card actually played")

func test_controlled_opponent_owned_attacker_captures_for_attacking_side() -> bool:
	var attacker: CardData = _rest_scenario_creature("Controlled Capture Attacker", GameZone.e.COMBAT_PLAYER_1, false, 3)
	attacker.playerControlled = true
	var zone: CombatZone = game.game_view.get_zone_container(GameZone.e.COMBAT_PLAYER_1) as CombatZone
	var location_data = zone.location_data
	var player_before: int = location_data.opponent_life.value
	var opponent_before: int = location_data.player_life.value
	await game.resolveCombatInZone(GameZone.e.COMBAT_PLAYER_1)
	if not assert_test_equal(location_data.opponent_life.value, player_before - 3, "Location damage belongs to the attacking side, not the card's original owner"):
		return false
	return assert_test_equal(location_data.player_life.value, opponent_before, "Source ownership must remain independent of combat damage attribution")

func test_numeric_modifier_rejects_fields_from_other_operations() -> bool:
	var script = preload("res://Shared/scripts/Abilities/ReplacementEffects/ReplaceNumericParameterEffect.gd")
	var modifier: ReplacementEffect = script.new(null, {"EventType": EffectType.Type.DRAW}, {})
	if not assert_test_false(modifier.validate_parameters({"Parameter": "NumDamage", "Type": "Multiply", "Amount": 2}), "Draw replacements must reject damage-only numeric fields"):
		return false
	if not assert_test_false(modifier.validate_parameters({"Parameter": "Amount", "Type": "Multiply", "Amount": 2}), "Draw quantity modifiers must target the instruction stage, not a single-card stage that ignores quantity"):
		return false
	modifier.conditions["EventType"] = EffectType.Type.MOVE_CARD
	if not assert_test_false(modifier.validate_parameters({"Parameter": "Amount", "Type": "Add", "Amount": 1}), "Movement must not silently accept unused numeric modifiers"):
		return false
	modifier.conditions["EventType"] = EffectType.Type.ADD_TYPE
	return assert_test_false(modifier.validate_parameters({"Parameter": "Amount", "Type": "Add", "Amount": 1}), "Shared handlers must declare numeric fields per operation, not per script")

func test_replacement_filters_use_shared_card_criteria() -> bool:
	var source: CardData = _rest_scenario_creature("Filter Provider", GameZone.e.LOCATION_1_OPPONENT_CAMP, false)
	var creature: CardData = _rest_scenario_creature("Filter Creature", GameZone.e.LOCATION_1_OPPONENT_CAMP, false, 4)
	creature.goldCost = 2
	creature.addSubtype("Goblin")
	var spell: CardData = CardData.new()
	spell.addType(CardData.CardType.SPELL)
	var replacement: _SubstituteEventReplacement = _SubstituteEventReplacement.new(source,
		{"EventType": EffectType.Type.MOVE_CARD, "ValidCard": "Creature"}, {})
	if not assert_test_false(replacement.applies_to(EffectType.Type.MOVE_CARD, {"Targets": [spell]}, game.runtime), "Creature filters must not match spells"):
		return false
	replacement.conditions["ValidCard"] = "Card.YouCtrl+Creature.Goblin+Cost.2+MinPower.3+MaxPower.5+Name<Filter Creature>+!Token+Card.Other"
	if not assert_test_true(replacement.applies_to(EffectType.Type.MOVE_CARD, {"Targets": [creature]}, game.runtime), "Replacement filters must share type, subtype, numeric, name and negation criteria while retaining provider perspective"):
		return false
	for filter: String in ["Creature+Spell", "Creature+Cost.3", "Creature+!Goblin", "Creature+Name<Other>", "Creature+Card.OppCtrl"]:
		replacement.conditions["ValidCard"] = filter
		if not assert_test_false(replacement.applies_to(EffectType.Type.MOVE_CARD, {"Targets": [creature]}, game.runtime), "Every plus-separated criterion must match: " + filter):
			return false
	creature.isToken = true
	replacement.conditions["ValidCard"] = "Creature+Token"
	return assert_test_true(replacement.applies_to(EffectType.Type.MOVE_CARD, {"Targets": [creature]}, game.runtime), "Token status must be checked on the actual event card")

func test_replacement_filters_reject_unsupported_syntax() -> bool:
	var source: CardData = _rest_scenario_creature("Invalid Filter Provider", GameZone.e.LOCATION_1_PLAYER_CAMP, true)
	var replacement: _SubstituteEventReplacement = _SubstituteEventReplacement.new(source,
		{"EventType": EffectType.Type.MOVE_CARD}, {})
	for filter: String in ["Card.Unsupported", "!Card.Unsupported", "Cost.invalid", "!Power.invalid", "Creature+", "Name<Missing"]:
		replacement.conditions["ValidCard"] = filter
		if not assert_test_false(replacement.applies_to(EffectType.Type.MOVE_CARD, {"Targets": [source]}, game.runtime), "Invalid criteria must be rejected rather than ignored or negated into a match: " + filter):
			return false
	return true

func test_childbearer_redirects_damage_until_end_of_turn() -> bool:
	var template: CardData = get_test_card_template("Punglynd Childbearer")
	if not assert_test_not_null(template, "Childbearer must load"):
		return false
	if not assert_test_equal(template.activated_abilities.size(), 1, "Childbearer must have its damage redirection ability"):
		return false
	var source: CardData = game.createCardData(template, GameZone.e.LOCATION_1_PLAYER_CAMP, true)
	source._power = 20
	source._toughness = 20
	var target: CardData = _rest_scenario_creature("Protected Creature", GameZone.e.LOCATION_1_PLAYER_CAMP, true)
	var other: CardData = _rest_scenario_creature("Other Creature", GameZone.e.LOCATION_1_PLAYER_CAMP, true)
	var selections := MatchSelections.CardPlaySelections.new()
	selections.ability_targets.append(target)
	setPlayerGold(0)
	if not assert_test_true(await AbilityManagerAL.activateAbility(source, source.activated_abilities[0], game, selections), "The zero-cost ability should activate"):
		return false
	await EffectFactory.execute_effect(EffectType.Type.DEAL_DAMAGE, {"Targets": [target], "NumDamage": 2}, other, game)
	await EffectFactory.execute_effect(EffectType.Type.DEAL_DAMAGE, {"Targets": [other], "NumDamage": 1}, other, game)
	if not assert_test_equal(source.damage, 2, "Damage to the selected creature should be redirected"):
		return false
	if not assert_test_equal(target.damage, 0, "The selected creature should receive no redirected damage"):
		return false
	if not assert_test_equal(other.damage, 1, "Damage to other creatures is unaffected"):
		return false
	await game.trigger_phase("EndOfTurn")
	await EffectFactory.execute_effect(EffectType.Type.DEAL_DAMAGE, {"Targets": [target], "NumDamage": 1}, other, game)
	return assert_test_equal(target.damage, 1, "The effect must expire at end of turn")

func test_childbearer_redirection_ends_when_target_leaves_play() -> bool:
	var source: CardData = game.createCardData(get_test_card_template("Punglynd Childbearer"), GameZone.e.LOCATION_1_PLAYER_CAMP, true)
	source._power = 20
	source._toughness = 20
	var target: CardData = _rest_scenario_creature("Leaving Protected Creature", GameZone.e.LOCATION_1_PLAYER_CAMP, true)
	var selections := MatchSelections.CardPlaySelections.new()
	selections.ability_targets.append(target)
	if not assert_test_true(await AbilityManagerAL.activateAbility(source, source.activated_abilities[0], game, selections), "The ability should activate"):
		return false
	await game.execute_move_card(target, GameZone.e.GRAVEYARD_PLAYER)
	await game.execute_move_card(target, GameZone.e.LOCATION_1_PLAYER_CAMP)
	await EffectFactory.execute_effect(EffectType.Type.DEAL_DAMAGE, {"Targets": [target], "NumDamage": 1}, source, game)
	if not assert_test_equal(source.damage, 0, "A creature returning to play should not restore the old redirection"):
		return false
	return assert_test_equal(target.damage, 1, "A returned creature receives damage normally")

func test_childbearer_rejects_invalid_ability_target() -> bool:
	var source: CardData = game.createCardData(get_test_card_template("Punglynd Childbearer"), GameZone.e.LOCATION_1_PLAYER_CAMP, true)
	var target: CardData = _rest_scenario_creature("Invalid Target", GameZone.e.GRAVEYARD_PLAYER, true)
	var selections := MatchSelections.CardPlaySelections.new()
	selections.ability_targets.append(target)
	if not assert_test_false(await AbilityManagerAL.activateAbility(source, source.activated_abilities[0], game, selections), "Creatures outside play cannot be selected"):
		return false
	return assert_test_equal(game.runtime.replacements.get_effect_count(), 0, "Invalid targeting must not register an effect")

func test_childbearer_redirection_ends_when_source_leaves_play() -> bool:
	var source: CardData = game.createCardData(get_test_card_template("Punglynd Childbearer"), GameZone.e.LOCATION_1_PLAYER_CAMP, true)
	source._power = 20
	source._toughness = 20
	var target: CardData = _rest_scenario_creature("Protected Target", GameZone.e.LOCATION_1_PLAYER_CAMP, true)
	var selections := MatchSelections.CardPlaySelections.new()
	selections.ability_targets.append(target)
	if not assert_test_true(await AbilityManagerAL.activateAbility(source, source.activated_abilities[0], game, selections), "The ability should activate"):
		return false
	await game.execute_move_card(source, GameZone.e.GRAVEYARD_PLAYER)
	await game.execute_move_card(source, GameZone.e.LOCATION_1_PLAYER_CAMP)
	await EffectFactory.execute_effect(EffectType.Type.DEAL_DAMAGE, {"Targets": [target], "NumDamage": 1}, source, game)
	if not assert_test_equal(source.damage, 0, "Returning Childbearer must not restore the old redirection"):
		return false
	return assert_test_equal(target.damage, 1, "The target receives damage after the source leaves play")

func test_replacement_token_filters_use_pending_token_properties() -> bool:
	var source: CardData = _rest_scenario_creature("Token Criteria Provider", GameZone.e.LOCATION_1_OPPONENT_CAMP, false)
	var replacement: _SubstituteEventReplacement = _SubstituteEventReplacement.new(source,
		{"EventType": EffectType.Type.CREATE_TOKEN,
			"ValidToken": "Card.YouCtrl+Creature.Goblin+Token+Name<goblin>"}, {})
	var parameters: Dictionary = {"TokenScript": "Goblin", "eventOwner": Effect.GameEventScript.Owner.OPPONENT}
	if not assert_test_true(replacement.applies_to(EffectType.Type.CREATE_TOKEN, parameters, game.runtime), "Pending tokens must use event ownership and token status, not template defaults"):
		return false
	for filter: String in ["Spell", "NonToken", "!Creature", "Card.OppCtrl", "Creature+!Goblin"]:
		replacement.conditions["ValidToken"] = filter
		if not assert_test_false(replacement.applies_to(EffectType.Type.CREATE_TOKEN, parameters, game.runtime), "Token creation must respect each shared criterion: " + filter):
			return false
	return true

func test_durability_nested_sacrifice_records_reach_continuations() -> bool:
	var source: CardData = _rest_scenario_creature("Durability Record Source", GameZone.e.LOCATION_1_PLAYER_CAMP, true)
	source.addType(CardData.CardType.RELIC)
	source.addSubtype("Artifact")
	source.durability = 1
	var replacement: _SubstituteEventReplacement = _SubstituteEventReplacement.new(source,
		{"EventType": EffectType.Type.SACRIFICE},
		{"svar_data": {"effect_type": "DealDamage", "parameters": {"Targets": [source], "NumDamage": 2}}})
	game.runtime.replacements.register_replacement_effect(replacement)
	setPlayerGold(0)
	var result: OperationResult = await EffectFactory.execute_effect(EffectType.Type.RELIC_DURABILITY_TICK, {
		"subAbility_mode": "if_success", "subAbility_effect_type": "AddGold",
		"subAbility_parameters": {"Amount": "PreviousResult.Damage"}
	}, source, game)
	game.runtime.replacements.unregister_replacement_effect(replacement)
	if not assert_test_true(result.success, "Completed durability loss remains successful when sacrifice is substituted"):
		return false
	if not assert_test_equal(game.game_data.player_gold.value, 2, "The enclosing continuation must see actual nested sacrifice replacement damage"):
		return false
	var damage_records: Array = result.events.filter(func(record: Dictionary): return record["event_type"] == EffectType.Type.DEAL_DAMAGE)
	if not assert_test_equal(damage_records.size(), 1, "Nested sacrifice damage must be recorded exactly once"):
		return false
	return assert_test_equal(source.getDamage(), 2, "Propagating outcomes must not execute sacrifice replacements twice")

func test_durability_success_survives_prevented_sacrifice() -> bool:
	var source: CardData = _rest_scenario_creature("Prevented Durability Sacrifice", GameZone.e.LOCATION_1_PLAYER_CAMP, true)
	source.addType(CardData.CardType.RELIC)
	source.addSubtype("Artifact")
	source.durability = 1
	var replacement: _SubstituteEventReplacement = _SubstituteEventReplacement.new(source,
		{"EventType": EffectType.Type.SACRIFICE}, {})
	game.runtime.replacements.register_replacement_effect(replacement)
	setPlayerGold(0)
	var result: OperationResult = await EffectFactory.execute_effect(EffectType.Type.RELIC_DURABILITY_TICK, {
		"subAbility_mode": "if_success", "subAbility_effect_type": "AddGold",
		"subAbility_parameters": {"Amount": 1}
	}, source, game)
	game.runtime.replacements.unregister_replacement_effect(replacement)
	if not assert_test_true(result.success, "Preventing sacrifice must not undo completed durability loss"):
		return false
	if not assert_test_equal(source.durability, 0, "The durability loss must still apply"):
		return false
	if not assert_test_equal(source.current_zone, GameZone.e.LOCATION_1_PLAYER_CAMP, "Prevented sacrifice must leave the Artifact in play"):
		return false
	return assert_test_equal(game.game_data.player_gold.value, 1, "Durability-success continuations must remain independent of sacrifice success")

func test_declined_instruction_has_explicit_outcome() -> bool:
	_rest_scenario_creature("Declined Recycle Card", GameZone.e.GRAVEYARD_PLAYER, true)
	var cancel: Callable = func(): game.selection_manager.call_deferred("cancel_selection")
	game.selection_manager.selection_started.connect(cancel, CONNECT_ONE_SHOT)
	setPlayerGold(0)
	var result: OperationResult = await EffectFactory.execute_effect(EffectType.Type.RECYCLE, {
		"Num": 1, "Mandatory": false, "eventOwner": Effect.GameEventScript.Owner.PLAYER,
		"subAbility_mode": "if_failure", "subAbility_effect_type": "AddGold", "subAbility_parameters": {"Amount": 1}
	}, null, game)
	if not assert_test_equal(result.status, OperationResult.Status.DECLINED, "Declining an optional instruction must remain distinguishable from prevention and invalid execution"):
		return false
	return assert_test_equal(game.game_data.player_gold.value, 1, "Declined outcomes must still take failure continuations")

func test_preselected_targets_do_not_bypass_instruction_conditions() -> bool:
	var source: CardData = _rest_scenario_creature("Conditional Heal Source", GameZone.e.GRAVEYARD_PLAYER, true)
	var target: CardData = _rest_scenario_creature("Conditional Heal Target", GameZone.e.LOCATION_1_PLAYER_CAMP, true)
	target.damage = 3
	setPlayerGold(0)
	var parameters: Dictionary = {
		"Targets": [target], "Amount": 1, "Condition": "IfAlive",
		"subAbility_mode": "if_failure", "subAbility_effect_type": "AddGold",
		"subAbility_parameters": {"Amount": 2}
	}
	var result: OperationResult = await EffectFactory.execute_effect(EffectType.Type.HEAL, parameters, source, game)
	if not assert_test_equal(result.status, OperationResult.Status.FAILED, "Preselected targets must not bypass a failed instruction condition"):
		return false
	if not assert_test_equal(target.getDamage(), 3, "An inactive source must not apply its conditional heal"):
		return false
	if not assert_test_equal(game.game_data.player_gold.value, 2, "A failed condition must still run failure continuations"):
		return false
	await game.execute_move_card(source, GameZone.e.LOCATION_1_PLAYER_CAMP)
	result = await EffectFactory.execute_effect(EffectType.Type.HEAL, parameters, source, game)
	if not assert_test_true(result.success, "A satisfied condition must still allow preselected targets"):
		return false
	return assert_test_equal(target.getDamage(), 2, "A valid conditional instruction must heal normally")

func test_draw_movement_replacements_inherit_resolution_context() -> bool:
	for player_side: bool in [true, false]:
		var camp: GameZone.e = GameZone.e.LOCATION_1_PLAYER_CAMP if player_side else GameZone.e.LOCATION_1_OPPONENT_CAMP
		var deck: GameZone.e = GameZone.e.DECK_PLAYER if player_side else GameZone.e.DECK_OPPONENT
		var source: CardData = _rest_scenario_creature("Draw Context Source", camp, player_side)
		var target: CardData = _rest_scenario_creature("Draw Context Remembered", camp, player_side)
		var top_card: CardData = _rest_scenario_creature("Draw Context Deck Card", deck, player_side)
		target.damage = 5
		var context: ResolutionContext = ResolutionContext.new()
		context.remembered_cards = [target]
		context.previous_result = OperationResult.new(OperationResult.Status.COMPLETED, [
			{"event_type": EffectType.Type.HEAL, "data": {"amount": 2}}
		])
		var replacement: _SubstituteEventReplacement = _SubstituteEventReplacement.new(source,
			{"EventType": EffectType.Type.MOVE_CARD},
			{"svar_data": {"effect_type": "Heal", "parameters": {
				"Affected": "Card.Remembered", "Amount": "PreviousResult.LastAmount"
			}}})
		game.runtime.replacements.register_replacement_effect(replacement)
		var result: OperationResult = await EffectFactory.execute_effect(EffectType.Type.DRAW, {
			"Amount": 2, "ResolutionContext": context, "eventOwnerRole": ""
		}, source, game)
		game.runtime.replacements.unregister_replacement_effect(replacement)
		if not assert_test_true(result.success, "Draw movement substitutions must retain the enclosing resolution context"):
			return false
		if not assert_test_equal(target.getDamage(), 1, "Each sibling movement replacement must inherit remembered cards and previous amounts independently"):
			return false
		if not assert_test_equal(replacement.count, 2, "Each draw must have independent replacement lineage"):
			return false
		if not assert_test_equal(top_card.current_zone, deck, "A substituted draw movement must leave the deck card in place"):
			return false
	return true

func test_draft_skip_reports_decline_and_preserves_fallbacks() -> bool:
	var source: CardData = _rest_scenario_creature("Declined Draft Source", GameZone.e.LOCATION_1_PLAYER_CAMP, true)
	var picker: CardChoicePicker = game.game_view.card_choice_picker
	var skip: Callable = func():
		if picker.visible:
			picker.call_deferred("skip")
	picker.visibility_changed.connect(skip)
	var parameters: Dictionary = {
		"Archetype": "Punglynd", "Mandatory": false,
		"subAbility_mode": "if_failure", "subAbility_effect_type": "AddGold",
		"subAbility_parameters": {"Amount": 1}
	}
	setPlayerGold(0)
	var declined: OperationResult = await EffectFactory.execute_effect(EffectType.Type.DRAFT, parameters, source, game)
	await game.get_tree().process_frame
	parameters["alternativeResolve_effect_type"] = "AddGold"
	parameters["alternativeResolve_parameters"] = {"Amount": 3}
	var fallback: OperationResult = await EffectFactory.execute_effect(EffectType.Type.DRAFT, parameters, source, game)
	picker.visibility_changed.disconnect(skip)
	if not assert_test_equal(declined.status, OperationResult.Status.DECLINED, "Skipping a draft must report decline rather than failure"):
		return false
	if not assert_test_true(fallback.success, "A successful fallback must still replace a declined draft"):
		return false
	return assert_test_equal(game.game_data.player_gold.value, 4, "Decline must run its failure continuation, while fallback must run only its substitute instruction")

class _NumericExtensionRule extends "res://Shared/scripts/Abilities/Events/EventRule.gd":
	static func numeric_parameters(_type: EffectType.Type) -> Dictionary:
		return {"CustomCount": 1}

	func apply(_game_context: MatchRuntime) -> Array[CardData]:
		applied_data = {"amount": event.parameters.get("CustomCount", 1)}
		return [event.source]

func test_custom_rule_can_declare_numeric_replacement_contract() -> bool:
	var script = preload("res://Shared/scripts/Abilities/ReplacementEffects/ReplaceNumericParameterEffect.gd")
	var source: CardData = _rest_scenario_creature("Numeric Extension Source", GameZone.e.LOCATION_1_PLAYER_CAMP, true)
	if not assert_test_true(game.event_resolver.register_rule(EffectType.Type.DESTROY, _NumericExtensionRule), "Custom rules must be registerable without changing built-in operation schemas"):
		return false
	var replacement: ReplacementEffect = script.new(source, {"EventType": EffectType.Type.DESTROY},
		{"Parameter": "CustomCount", "Type": "Multiply", "Amount": 3})
	game.runtime.replacements.register_replacement_effect(replacement)
	var event = Effect.GameEventScript.new(EffectType.Type.DESTROY, {"CustomCount": 2}, source)
	await game.event_resolver.resolve(event, game)
	game.runtime.replacements.unregister_replacement_effect(replacement)
	return assert_test_equal(event.result.events[0]["data"]["amount"], 6, "The generic modifier must use the active rule's numeric contract, including extensions")

func test_unavailable_instruction_reports_failed_not_prevented() -> bool:
	game.game_data.get_cards_in_zone(GameZone.e.GRAVEYARD_PLAYER).clear()
	var result: OperationResult = await EffectFactory.execute_effect(EffectType.Type.RECYCLE, {
		"Num": 1, "eventOwner": Effect.GameEventScript.Owner.PLAYER
	}, null, game)
	return assert_test_equal(result.status, OperationResult.Status.FAILED, "An unavailable instruction must be distinguished from explicit prevention and optional decline")

func test_cast_nested_movements_preserve_replacement_lineage() -> bool:
	var card: CardData = _rest_scenario_creature("Nested Cast Lineage", GameZone.e.DECK_PLAYER, true)
	var replacement: _SubstituteEventReplacement = _SubstituteEventReplacement.new(
		card, {"EventType": EffectType.Type.MOVE_CARD},
		{"svar_data": {"effect_type": "Cast", "parameters": {"Target": "Self"}}})
	game.runtime.replacements.register_replacement_effect(replacement)
	var result: OperationResult = await EffectFactory.execute_effect(EffectType.Type.CAST, {"Target": "Self"}, card, game)
	game.runtime.replacements.unregister_replacement_effect(replacement)
	if not assert_test_true(result.success, "A replacement cast may complete the card play"):
		return false
	if not assert_test_equal(replacement.count, 1, "The cast's nested movement must inherit lineage rather than replace itself recursively"):
		return false
	return assert_test_equal(card.current_zone, GameZone.e.LOCATION_1_PLAYER_CAMP, "The replacement must finish the actual permanent play")

func test_effect_cast_executes_preselected_spell_targets() -> bool:
	var target: CardData = _rest_scenario_creature("Effect Cast Target", GameZone.e.LOCATION_1_OPPONENT_CAMP, false)
	var spell: CardData = game.createCardData(get_test_card_template("Bolt"), GameZone.e.DECK_PLAYER, true)
	var result: OperationResult = await EffectFactory.execute_effect(EffectType.Type.CAST, {
		"Target": "Self", "SpellTargets": [target]
	}, spell, game)
	if not assert_test_true(result.success, "A spell cast by an effect must resolve its supplied targets"):
		return false
	return assert_test_true(target.getDamage() > 0, "Skipping payment must not silently discard spell target selections")

func test_spell_optional_target_slots_do_not_shift_later_targets() -> bool:
	var target: CardData = _rest_scenario_creature("Spell Slot Target", GameZone.e.LOCATION_1_PLAYER_CAMP, true)
	var template: CardData = CardData.new()
	template.cardName = "Optional First Target Spell"
	template.addType(CardData.CardType.SPELL)
	template.spell_effects = [
		{"effect_type": EffectType.Type.HEAL, "effect_parameters": {
			"Amount": 1, "ValidTargets": "Graveyard.Player+Creature", "Optional": true}},
		{"effect_type": EffectType.Type.DEAL_DAMAGE, "effect_parameters": {
			"NumDamage": 2, "ValidTargets": "Creature"}}
	]
	for optional_pool_available: bool in [false, true]:
		game.game_data.get_cards_in_zone(GameZone.e.GRAVEYARD_PLAYER).clear()
		if optional_pool_available:
			_rest_scenario_creature("Optional Graveyard Target", GameZone.e.GRAVEYARD_PLAYER, true)
		var spell: CardData = game.createCardData(template, GameZone.e.HAND_PLAYER, true)
		target.damage = 3
		var select: Callable = func():
			if game.selection_manager.current_selection.request.description == "Creature":
				game.selection_manager.current_selection.try_select_card(target)
			game.selection_manager.call_deferred("validate_selection")
		game.selection_manager.selection_started.connect(select)
		var selections: MatchSelections.CardPlaySelections = await game._collectAllPlayerSelections(spell)
		game.selection_manager.selection_started.disconnect(select)
		if not assert_test_equal(selections.spell_targets, [null, target], "Empty pools and confirmed-empty selections must retain the skipped optional slot"):
			return false
		setPlayerGold(10)
		var result: OperationResult = await game.tryPayAndSelectsForCardPlay(spell, selections)
		if not assert_test_true(result.success, "A skipped optional effect must not prevent casting"):
			return false
		if not assert_test_equal(target.getDamage(), 5, "Paid play must preserve slots rather than heal the mandatory damage target"):
			return false
	return true

func test_spell_optional_target_can_be_selected() -> bool:
	var target: CardData = _rest_scenario_creature("Optional Selected Target", GameZone.e.LOCATION_1_PLAYER_CAMP, true)
	target.damage = 3
	var template: CardData = CardData.new()
	template.cardName = "Optional Target Heal"
	template.addType(CardData.CardType.SPELL)
	template.spell_effects = [
		{"effect_type": EffectType.Type.HEAL, "effect_parameters": {
			"Amount": 1, "ValidTargets": "Creature", "Optional": true}}
	]
	var spell: CardData = game.createCardData(template, GameZone.e.HAND_PLAYER, true)
	var select: Callable = func():
		game.selection_manager.current_selection.try_select_card(target)
		game.selection_manager.call_deferred("validate_selection")
	game.selection_manager.selection_started.connect(select, CONNECT_ONE_SHOT)
	var result: OperationResult = await EffectFactory.execute_effect(EffectType.Type.CAST, {"Target": "Self"}, spell, game)
	if not assert_test_true(result.success, "Optional targeting must allow one target as well as none"):
		return false
	return assert_test_equal(target.getDamage(), 2, "A selected optional target must receive its own effect")

func test_effect_cast_preserves_explicit_empty_target_slots() -> bool:
	var target: CardData = _rest_scenario_creature("Preselected Slot Target", GameZone.e.LOCATION_1_PLAYER_CAMP, true)
	target.damage = 3
	var template: CardData = CardData.new()
	template.cardName = "Preselected Optional First Spell"
	template.addType(CardData.CardType.SPELL)
	template.spell_effects = [
		{"effect_type": EffectType.Type.HEAL, "effect_parameters": {
			"Amount": 1, "ValidTargets": "Creature", "Optional": true}},
		{"effect_type": EffectType.Type.DEAL_DAMAGE, "effect_parameters": {
			"NumDamage": 2, "ValidTargets": "Creature"}}
	]
	var spell: CardData = game.createCardData(template, GameZone.e.DECK_PLAYER, true)
	var result: OperationResult = await EffectFactory.execute_effect(EffectType.Type.CAST, {
		"Target": "Self", "SpellTargets": [null, target]
	}, spell, game)
	if not assert_test_true(result.success, "Free casts must preserve explicit skipped targeting slots"):
		return false
	return assert_test_equal(target.getDamage(), 5, "The later target must not be reassigned to the skipped first effect")

func test_nested_cast_damage_records_reach_enclosing_continuation() -> bool:
	var target: CardData = _rest_scenario_creature("Nested Cast Damage Target", GameZone.e.LOCATION_1_OPPONENT_CAMP, false)
	var template: CardData = CardData.new()
	template.cardName = "Nested Damage Record Spell"
	template.addType(CardData.CardType.SPELL)
	template.spell_effects = [
		{"effect_type": EffectType.Type.DEAL_DAMAGE, "effect_parameters": {
			"NumDamage": 2, "ValidTargets": "Creature"}},
		{"effect_type": EffectType.Type.DEAL_DAMAGE, "effect_parameters": {
			"NumDamage": 1, "ValidTargets": "Creature"}}
	]
	var spell: CardData = game.createCardData(template, GameZone.e.DECK_PLAYER, true)
	setPlayerGold(0)
	var result: OperationResult = await EffectFactory.execute_effect(EffectType.Type.CAST, {
		"Target": "Self", "SpellTargets": [target, target],
		"subAbility_effect_type": "AddGold", "subAbility_mode": "if_success",
		"subAbility_parameters": {"Amount": "PreviousResult.Damage"}
	}, spell, game)
	if not assert_test_true(result.success, "A completed nested spell must count as a successful cast"):
		return false
	if not assert_test_equal(game.game_data.player_gold.value, 3, "The enclosing continuation must see all actual nested damage exactly once"):
		return false
	var damage_records: Array = result.events.filter(func(record: Dictionary): return record["event_type"] == EffectType.Type.DEAL_DAMAGE)
	if not assert_test_equal(damage_records.size(), 2, "Nested outcomes must neither disappear nor be double-counted"):
		return false
	return assert_test_equal(spell.current_zone, GameZone.e.GRAVEYARD_PLAYER, "Reporting nested outcomes must preserve spell cleanup")

func test_cast_success_is_independent_of_spell_instruction_failure() -> bool:
	var target: CardData = _rest_scenario_creature("Prevented Spell Target", GameZone.e.LOCATION_1_OPPONENT_CAMP, false)
	var spell: CardData = game.createCardData(get_test_card_template("Bolt"), GameZone.e.DECK_PLAYER, true)
	var cancellation: _CancelHealReplacementEffect = _CancelHealReplacementEffect.new(
		target, {"EventType": EffectType.Type.DEAL_DAMAGE}, {})
	game.runtime.replacements.register_replacement_effect(cancellation)
	setPlayerGold(0)
	var result: OperationResult = await EffectFactory.execute_effect(EffectType.Type.CAST, {
		"Target": "Self", "SpellTargets": [target],
		"subAbility_mode": "if_success", "subAbility_effect_type": "AddGold",
		"subAbility_parameters": {"Amount": 1}
	}, spell, game)
	game.runtime.replacements.unregister_replacement_effect(cancellation)
	if not assert_test_true(result.success, "Preventing a spell instruction must not retroactively prevent the cast"):
		return false
	if not assert_test_equal(target.getDamage(), 0, "The nested instruction must remain prevented"):
		return false
	return assert_test_equal(game.game_data.player_gold.value, 1, "Cast-success continuations must use the cast outcome, not nested instruction success")

func test_invalid_preselected_spell_slots_fail_before_payment() -> bool:
	var invalid_target: CardData = _rest_scenario_creature("Graveyard Slot Target", GameZone.e.GRAVEYARD_PLAYER, true)
	for slot_case: int in range(2):
		var spell: CardData = game.createCardData(get_test_card_template("Bolt"), GameZone.e.HAND_PLAYER, true)
		var selections: MatchSelections.CardPlaySelections = MatchSelections.CardPlaySelections.new()
		match slot_case:
			0:
				selections.spell_targets = [null]
			1:
				selections.spell_targets = [invalid_target]
		setPlayerGold(10)
		var result: OperationResult = await game.tryPayAndSelectsForCardPlay(spell, selections)
		if not assert_test_equal(result.status, OperationResult.Status.FAILED, "Missing and illegal preselected targets must fail explicitly"):
			return false
		if not assert_test_equal(game.game_data.player_gold.value, 10, "Invalid target slots must be rejected before spending gold"):
			return false
		if not assert_test_equal(spell.current_zone, GameZone.e.HAND_PLAYER, "An invalid target selection must leave the spell uncast"):
			return false
	var effect_spell: CardData = game.createCardData(get_test_card_template("Bolt"), GameZone.e.DECK_PLAYER, true)
	var effect_result: OperationResult = await EffectFactory.execute_effect(EffectType.Type.CAST, {
		"Target": "Self", "SpellTargets": [null]
	}, effect_spell, game)
	if not assert_test_equal(effect_result.status, OperationResult.Status.FAILED, "Free casts must also reject empty mandatory slots"):
		return false
	return assert_test_equal(effect_spell.current_zone, GameZone.e.DECK_PLAYER, "A rejected free cast must not consume the spell")

func test_queued_cast_snapshots_target_slots_and_excludes_deferred_records() -> bool:
	var target: CardData = _rest_scenario_creature("Queued Cast Target", GameZone.e.LOCATION_1_PLAYER_CAMP, true)
	var other: CardData = _rest_scenario_creature("Later Queued Target", GameZone.e.LOCATION_1_PLAYER_CAMP, true)
	var template: CardData = CardData.new()
	template.cardName = "Queued Slot Spell"
	template.addType(CardData.CardType.SPELL)
	template.spell_effects = [
		{"effect_type": EffectType.Type.HEAL, "effect_parameters": {
			"Amount": 1, "ValidTargets": "Creature", "Optional": true}},
		{"effect_type": EffectType.Type.DEAL_DAMAGE, "effect_parameters": {
			"NumDamage": 2, "ValidTargets": "Creature"}}
	]
	var spell: CardData = game.createCardData(template, GameZone.e.DECK_PLAYER, true)
	var slots: Array[CardData] = [null, target]
	game.effect_resolution_depth += 1
	var result: OperationResult = await EffectFactory.execute_effect(EffectType.Type.ADD_GOLD, {
		"Amount": 1, "subAbility_mode": "when_success", "subAbility_effect_type": "Cast",
		"subAbility_parameters": {"Target": "Self", "SpellTargets": slots}
	}, spell, game)
	slots[1] = other
	game.effect_resolution_depth -= 1
	await game.resolve_queue()
	if not assert_test_equal(target.getDamage(), 2, "Queued casts must snapshot target slots including skipped optional targets"):
		return false
	if not assert_test_equal(other.getDamage(), 0, "Later edits to caller target slots must not retarget a queued cast"):
		return false
	return assert_test_equal(result.events.size(), 1, "Deferred cast records must not leak into the completed parent instruction")

func test_effect_cast_decline_leaves_spell_uncast() -> bool:
	_rest_scenario_creature("Declined Spell Target", GameZone.e.LOCATION_1_OPPONENT_CAMP, false)
	_rest_scenario_creature("Alternative Spell Target", GameZone.e.LOCATION_2_OPPONENT_CAMP, false)
	var spell: CardData = game.createCardData(get_test_card_template("Bolt"), GameZone.e.DECK_PLAYER, true)
	var cancel: Callable = func(): game.selection_manager.call_deferred("cancel_selection")
	game.selection_manager.selection_started.connect(cancel, CONNECT_ONE_SHOT)
	var result: OperationResult = await EffectFactory.execute_effect(EffectType.Type.CAST, {"Target": "Self"}, spell, game)
	if not assert_test_equal(result.status, OperationResult.Status.DECLINED, "A cancelled target selection must not report a successful or prevented cast"):
		return false
	return assert_test_equal(spell.current_zone, GameZone.e.DECK_PLAYER, "A cancelled effect cast must not consume the spell")

func test_effect_cast_missing_mandatory_target_reports_failure() -> bool:
	var spell: CardData = game.createCardData(get_test_card_template("Bolt"), GameZone.e.DECK_PLAYER, true)
	var result: OperationResult = await EffectFactory.execute_effect(EffectType.Type.CAST, {"Target": "Self"}, spell, game)
	if not assert_test_equal(result.status, OperationResult.Status.FAILED, "A mandatory spell with no eligible targets must fail rather than report a completed cast"):
		return false
	return assert_test_equal(spell.current_zone, GameZone.e.DECK_PLAYER, "An uncastable spell must remain in its original zone")

func test_numeric_token_control_filter_uses_provider_side() -> bool:
	var script = preload("res://Shared/scripts/Abilities/ReplacementEffects/ReplaceNumericParameterEffect.gd")
	var source: CardData = _rest_scenario_creature("Opponent Token Provider", GameZone.e.LOCATION_1_OPPONENT_CAMP, false)
	var replacement: ReplacementEffect = script.new(source,
		{"EventType": EffectType.Type.CREATE_TOKEN, "ValidToken": "Card.YouCtrl+Creature.Goblin"},
		{"Parameter": "tokens_to_create", "Type": "Multiply", "Amount": 2})
	game.runtime.replacements.register_replacement_effect(replacement)
	await EffectFactory.execute_effect(EffectType.Type.CREATE_TOKEN, {
		"TokenScript": "Goblin", "NumCard": 1, "eventOwner": Effect.GameEventScript.Owner.PLAYER
	}, source, game)
	await EffectFactory.execute_effect(EffectType.Type.CREATE_TOKEN, {
		"TokenScript": "Goblin", "NumCard": 1, "eventOwner": Effect.GameEventScript.Owner.OPPONENT
	}, source, game)
	game.runtime.replacements.unregister_replacement_effect(replacement)
	var player_tokens: Array = game.game_data.get_cards_in_zone(GameZone.e.LOCATION_1_PLAYER_CAMP).filter(func(card: CardData): return card.isToken)
	var opponent_tokens: Array = game.game_data.get_cards_in_zone(GameZone.e.LOCATION_1_OPPONENT_CAMP).filter(func(card: CardData): return card.isToken)
	if not assert_test_equal(player_tokens.size(), 1, "The provider's YouCtrl token filter must not affect the other side"):
		return false
	return assert_test_equal(opponent_tokens.size(), 2, "Token eligibility must use the pending event's side relative to the provider")

func test_numeric_replacements_respect_card_eligibility() -> bool:
	var script = preload("res://Shared/scripts/Abilities/ReplacementEffects/ReplaceNumericParameterEffect.gd")
	var source: CardData = _rest_scenario_creature("Self Modifier", GameZone.e.LOCATION_1_PLAYER_CAMP, true, 20)
	var other: CardData = _rest_scenario_creature("Other Modifier Target", GameZone.e.LOCATION_1_OPPONENT_CAMP, false, 20)
	var replacement: ReplacementEffect = script.new(source,
		{"EventType": EffectType.Type.DEAL_DAMAGE, "ValidCard": "Card.Self"},
		{"Parameter": "NumDamage", "Type": "Multiply", "Amount": 2})
	game.runtime.replacements.register_replacement_effect(replacement)
	await EffectFactory.execute_effect(EffectType.Type.DEAL_DAMAGE, {"Targets": [other], "NumDamage": 3}, source, game)
	await EffectFactory.execute_effect(EffectType.Type.DEAL_DAMAGE, {"Targets": [source], "NumDamage": 3}, other, game)
	game.runtime.replacements.unregister_replacement_effect(replacement)
	if not assert_test_equal(other.getDamage(), 3, "Numeric modifiers must not bypass shared ValidCard filtering"):
		return false
	return assert_test_equal(source.getDamage(), 6, "ValidCard must inspect the affected card, not the originating source")

func test_numeric_replacements_modify_power_and_token_count() -> bool:
	var script = preload("res://Shared/scripts/Abilities/ReplacementEffects/ReplaceNumericParameterEffect.gd")
	var source: CardData = _rest_scenario_creature("Power And Token Modifier", GameZone.e.LOCATION_1_PLAYER_CAMP, true, 20)
	var power: ReplacementEffect = script.new(source, {"EventType": EffectType.Type.PUMP},
		{"Parameter": "PowerBonus", "Type": "Multiply", "Amount": 3})
	var tokens: ReplacementEffect = script.new(source,
		{"EventType": EffectType.Type.CREATE_TOKEN, "ValidToken": "Creature.Goblin"},
		{"Parameter": "tokens_to_create", "Type": "Add", "Amount": 2})
	game.runtime.replacements.register_replacement_effect(power)
	game.runtime.replacements.register_replacement_effect(tokens)
	await EffectFactory.execute_effect(EffectType.Type.PUMP, {"Targets": [source], "PowerBonus": 2}, source, game)
	await EffectFactory.execute_effect(EffectType.Type.CREATE_TOKEN, {"TokenScript": "Goblin", "NumCard": 1}, source, game)
	game.runtime.replacements.unregister_replacement_effect(power)
	game.runtime.replacements.unregister_replacement_effect(tokens)
	if not assert_test_equal(source.power, 26, "Generic numeric modifiers must operate on the pending PowerBonus"):
		return false
	var created: Array[CardData] = game.game_data.get_cards_in_zone(GameZone.e.LOCATION_1_PLAYER_CAMP).filter(
		func(card: CardData) -> bool: return card.isToken and card.hasSubtype("Goblin"))
	return assert_test_equal(created.size(), 3, "Generic numeric modifiers must operate on normalized token counts")

func test_numeric_replacements_respect_token_eligibility() -> bool:
	var script = preload("res://Shared/scripts/Abilities/ReplacementEffects/ReplaceNumericParameterEffect.gd")
	var source: CardData = _rest_scenario_creature("Token Filter Modifier", GameZone.e.LOCATION_1_PLAYER_CAMP, true)
	var replacement: ReplacementEffect = script.new(source,
		{"EventType": EffectType.Type.CREATE_TOKEN, "ValidToken": "Creature.Dragon"},
		{"Parameter": "tokens_to_create", "Type": "Multiply", "Amount": 3})
	game.runtime.replacements.register_replacement_effect(replacement)
	await EffectFactory.execute_effect(EffectType.Type.CREATE_TOKEN, {"TokenScript": "Goblin", "NumCard": 1}, source, game)
	game.runtime.replacements.unregister_replacement_effect(replacement)
	var created: Array[CardData] = game.game_data.get_cards_in_zone(GameZone.e.LOCATION_1_PLAYER_CAMP).filter(
		func(card: CardData) -> bool: return card.isToken and card.hasSubtype("Goblin"))
	return assert_test_equal(created.size(), 1, "Numeric modifiers must not bypass shared ValidToken filtering")

func test_sacrifice_replacement_does_not_match_other_moves() -> bool:
	var card: CardData = _rest_scenario_creature("Ordinary Movement", GameZone.e.LOCATION_1_PLAYER_CAMP, true)
	var replacement: _CancelHealReplacementEffect = _CancelHealReplacementEffect.new(
		card, {"EventType": EffectType.Type.SACRIFICE}, {})
	game.runtime.replacements.register_replacement_effect(replacement)
	await EffectFactory.execute_effect(
		EffectType.Type.MOVE_CARD,
		{"Origin": "Battlefield", "Destination": "Graveyard.Player", "Targets": [card]},
		card, game)
	game.runtime.replacements.unregister_replacement_effect(replacement)
	return assert_test_equal(game.game_data.get_card_zone(card), GameZone.e.GRAVEYARD_PLAYER, "A sacrifice replacement should not prevent an ordinary move")

func test_sacrifice_checks_death_replacement_once() -> bool:
	var card: CardData = _rest_scenario_creature("Sacrifice Death", GameZone.e.LOCATION_1_PLAYER_CAMP, true)
	var replacement: _CountingReplacementEffect = _CountingReplacementEffect.new(
		card, {"EventType": EffectType.Type.DEATH}, {})
	game.runtime.replacements.register_replacement_effect(replacement)
	await EffectFactory.execute_effect(EffectType.Type.SACRIFICE, {"Defined": "Self"}, card, game)
	game.runtime.replacements.unregister_replacement_effect(replacement)
	if not assert_test_equal(replacement.fire_count, 1, "The sacrifice's movement should check death replacements once"):
		return false
	return assert_test_equal(game.game_data.get_card_zone(card), GameZone.e.GRAVEYARD_PLAYER, "The unmodified sacrifice should reach the graveyard")

func test_durability_event_applies_replacement() -> bool:
	var artifact: CardData = _rest_scenario_creature("Durability Replacement", GameZone.e.LOCATION_1_PLAYER_CAMP, true)
	artifact.addType(CardData.CardType.RELIC)
	artifact.addSubtype("Artifact")
	artifact.durability = 2
	var replacement: _RestHealReplacementEffect = _RestHealReplacementEffect.new(
		artifact, {"EventType": EffectType.Type.RELIC_DURABILITY_TICK}, {})
	game.runtime.replacements.register_replacement_effect(replacement)
	await EffectFactory.execute_effect(EffectType.Type.RELIC_DURABILITY_TICK, {}, artifact, game)
	game.runtime.replacements.unregister_replacement_effect(replacement)
	if not assert_test_equal(artifact.durability, 0, "The replacement should change the durability loss"):
		return false
	return assert_test_equal(game.game_data.get_card_zone(artifact), GameZone.e.GRAVEYARD_PLAYER, "The depleted Artifact should be sacrificed")

func test_token_creation_replacement_applies_to_batch_once() -> bool:
	var source: CardData = _rest_scenario_creature("Token Replacement Source", GameZone.e.LOCATION_1_PLAYER_CAMP, true)
	var replacement: ReplaceTokenEffect = ReplaceTokenEffect.new(
		source, {"EventType": EffectType.Type.CREATE_TOKEN, "ValidToken": "Any"},
		{"Type": "AddToken", "Amount": 1})
	game.runtime.replacements.register_replacement_effect(replacement)
	var token_ability: ActivatedAbility = ActivatedAbility.new(source, EffectType.Type.CREATE_TOKEN)
	token_ability.effect_parameters = {"TokenScript": "Punglynd Child", "NumCard": 2}
	await AbilityManagerAL.executeAbilityEffect(source, token_ability, game)
	game.runtime.replacements.unregister_replacement_effect(replacement)
	var tokens: Array[CardData] = []
	for card: CardData in game.game_data.get_cards_in_zone(GameZone.e.LOCATION_1_PLAYER_CAMP):
		if card.isToken and card.cardName == "Punglynd Child":
			tokens.append(card)
	return assert_test_equal(tokens.size(), 3, "The grouped token event should add one token to the original two")

func _replacement_lifetime_fixture() -> Dictionary:
	var source: CardData = CardData.new()
	var effect: ReplaceTokenEffect = ReplaceTokenEffect.new(source, {"EventType": EffectType.Type.CREATE_TOKEN}, {})
	var ability: ReplacementAbility = ReplacementAbility.new(source, EffectType.Type.CREATE_TOKEN, effect)
	source.add_ability(ability)
	return {"effect": effect, "source_ref": weakref(source), "matched": effect.source_card_data == source}

func test_replacement_effect_does_not_keep_source_alive() -> bool:
	var fixture: Dictionary = _replacement_lifetime_fixture()
	var effect: ReplaceTokenEffect = fixture["effect"]
	var source_ref: WeakRef = fixture["source_ref"]
	if not assert_test_true(fixture["matched"], "Replacement should refer to its live source"):
		return false
	if not assert_test_null(source_ref.get_ref(), "Replacement ability must not retain its source card"):
		return false
	return assert_test_null(effect.source_card_data, "Replacement should expose a missing source after the card is freed")

func _signal_bool_lifetime_fixture() -> Dictionary:
	var signal_bool: SignalBool = SignalBool.new(false)
	var values: Array[bool] = []
	signal_bool.value_changed.connect(func(value: bool) -> void: values.append(value))
	signal_bool.value = true
	signal_bool.value = true
	signal_bool.setValue(false)
	return {"values": values, "reference": weakref(signal_bool)}

func test_signal_bool_emits_changes_and_is_released() -> bool:
	var fixture: Dictionary = _signal_bool_lifetime_fixture()
	if not assert_test_equal(fixture["values"], [true, false], "SignalBool should emit only for value changes"):
		return false
	var reference: WeakRef = fixture["reference"]
	return assert_test_null(reference.get_ref(), "SignalBool should be freed when no longer referenced")

func test_nested_effects_detect_events_before_resolving_triggers() -> bool:
	var creature: CardData = _rest_scenario_creature("Effect Observer", GameZone.e.LOCATION_1_PLAYER_CAMP, true)
	var ability: TriggeredAbility = TriggeredAbility.new(creature, TriggeredAbility.GameEventType.SPELL_CAST, EffectType.Type.ADD_GOLD)
	ability.exhausts_on_use = false
	creature.triggered_abilities.append(ability)
	ability.register_to_game(game)
	setPlayerGold(0)
	var effect: _NestedEventEffect = _NestedEventEffect.new()
	await effect.resolve({}, creature, game)
	if not assert_test_equal(effect.queued_counts, [2, 2], "Events from nested effects should be detected and queued immediately"):
		return false
	if not assert_test_equal(effect.observed_gold, [0, 0], "Triggers must not resolve during either nested effect"):
		return false
	if not assert_test_equal(game.effect_resolution_depth, 0, "The effect resolution scope should close"):
		return false
	return assert_test_equal(game.game_data.player_gold.getValue(), 2, "Both queued triggers should resolve after the outer effect")

func test_effect_trigger_stack_resolves_latest_first() -> bool:
	var creature: CardData = _rest_scenario_creature("Stack Order", GameZone.e.LOCATION_1_PLAYER_CAMP, true)
	var first: TriggeredAbility = TriggeredAbility.new(creature, TriggeredAbility.GameEventType.SPELL_CAST, EffectType.Type.ADD_GOLD)
	first.effect_parameters = {"Amount": 1}
	var second: TriggeredAbility = TriggeredAbility.new(creature, TriggeredAbility.GameEventType.SPELL_CAST, EffectType.Type.ADD_GOLD)
	second.effect_parameters = {"Amount": 10}
	for ability: TriggeredAbility in [first, second]:
		creature.triggered_abilities.append(ability)
		ability.register_to_game(game)
	setPlayerGold(0)
	var observed: Array[int] = []
	var observer: Callable = func(new_value, _old_value): observed.append(int(new_value))
	game.game_data.player_gold.value_changed.connect(observer)
	await game.emit_game_event(TriggeredAbility.GameEventType.SPELL_CAST, creature)
	game.game_data.player_gold.value_changed.disconnect(observer)
	return assert_test_equal(observed, [10, 11], "The last queued trigger should resolve first")

func test_effect_events_detect_triggers_before_source_leaves_play() -> bool:
	var creature: CardData = _rest_scenario_creature("Leaves After Event", GameZone.e.LOCATION_1_PLAYER_CAMP, true)
	var ability: TriggeredAbility = TriggeredAbility.new(creature, TriggeredAbility.GameEventType.SPELL_CAST, EffectType.Type.ADD_GOLD)
	ability.trigger_conditions[TriggeredAbility.TriggerCondition.TRIGGER_ZONES] = GameZone.parse_trigger_zones("Battlefield")
	creature.triggered_abilities.append(ability)
	ability.register_to_game(game)
	setPlayerGold(0)
	var effect: _EventThenLeaveEffect = _EventThenLeaveEffect.new()
	await effect.resolve({}, creature, game)
	if not assert_test_equal(game.game_data.get_card_zone(creature), GameZone.e.GRAVEYARD_PLAYER, "The creature should leave play during the effect"):
		return false
	return assert_test_equal(game.game_data.player_gold.getValue(), 1, "The trigger detected before leaving play should still resolve")

func _test_rest_trigger_damage(source_is_player: bool, event: TriggeredAbility.GameEventType) -> bool:
	var player: CardData = _rest_scenario_creature("Player Resting", GameZone.e.LOCATION_1_PLAYER_CAMP, true, 2)
	var opponent: CardData = _rest_scenario_creature("Opponent Resting", GameZone.e.LOCATION_1_OPPONENT_CAMP, false, 2)
	player.receiveDamage(1)
	opponent.receiveDamage(1)
	var source: CardData = player if source_is_player else opponent
	var target: CardData = opponent if source_is_player else player
	var target_camp: GameZone.e = GameZone.e.LOCATION_1_OPPONENT_CAMP if source_is_player else GameZone.e.LOCATION_1_PLAYER_CAMP
	var target_damage_at_trigger: Array[int] = []
	var observe_rest: Callable = func(card: CardData):
		if card == source:
			target_damage_at_trigger.append(target.getDamage())
	var observe_heal: Callable = func(card: CardData, _context: Dictionary):
		if card == source:
			target_damage_at_trigger.append(target.getDamage())
	if event == TriggeredAbility.GameEventType.CARD_HEALED:
		game.card_healed.connect(observe_heal)
	else:
		game.card_rested.connect(observe_rest)
	var ability: TriggeredAbility = TriggeredAbility.new(source, event, EffectType.Type.DEAL_DAMAGE)
	ability.trigger_conditions[TriggeredAbility.TriggerCondition.VALID_CARD] = "Card.Self"
	ability.effect_parameters = {"Targets": [target], "NumDamage": 1}
	source.triggered_abilities.append(ability)
	ability.register_to_game(game)
	await game.resolve_combat_for_zone(GameZone.e.COMBAT_PLAYER_1)
	if event == TriggeredAbility.GameEventType.CARD_HEALED:
		game.card_healed.disconnect(observe_heal)
	else:
		game.card_rested.disconnect(observe_rest)
	var expected_damage_at_event: int = 1 if source_is_player and event == TriggeredAbility.GameEventType.CARD_HEALED else 0
	if not assert_test_equal(target_damage_at_trigger, [expected_damage_at_event], "The event should be detected when its creature rests"):
		return false
	if not assert_test_equal(source.getDamage(), 0, "The healing-trigger owner should have rested"):
		return false
	if not assert_test_equal(game.game_data.get_card_zone(target), target_camp, "The damaged creature should survive in camp"):
		return false
	return assert_test_equal(target.getDamage(), 1, "The damage trigger should resolve after both creatures heal")

func test_rest_player_heal_trigger_waits_for_opponent() -> bool:
	return await _test_rest_trigger_damage(true, TriggeredAbility.GameEventType.CARD_HEALED)

func test_rest_opponent_heal_trigger_waits_for_player() -> bool:
	return await _test_rest_trigger_damage(false, TriggeredAbility.GameEventType.CARD_HEALED)

func test_rest_triggers_wait_for_both_camps() -> bool:
	return await _test_rest_trigger_damage(true, TriggeredAbility.GameEventType.ON_REST)

func test_heal_event_only_when_damage_is_removed() -> bool:
	var creature: CardData = _rest_scenario_creature("Heal Event", GameZone.e.LOCATION_1_PLAYER_CAMP, true)
	var ability: TriggeredAbility = TriggeredAbility.new(creature, TriggeredAbility.GameEventType.CARD_HEALED, EffectType.Type.ADD_GOLD)
	ability.trigger_conditions[TriggeredAbility.TriggerCondition.VALID_CARD] = "Card.Self"
	ability.exhausts_on_use = false
	creature.triggered_abilities.append(ability)
	ability.register_to_game(game)
	setPlayerGold(0)
	await EffectFactory.execute_effect(EffectType.Type.HEAL, {"Targets": [creature]}, creature, game)
	if not assert_test_equal(game.game_data.player_gold.getValue(), 0, "Healing an undamaged creature should not trigger CardHealed"):
		return false
	creature.receiveDamage(1)
	await EffectFactory.execute_effect(EffectType.Type.HEAL, {"Targets": [creature]}, creature, game)
	if not assert_test_equal(creature.getDamage(), 0, "The heal effect should remove damage"):
		return false
	return assert_test_equal(game.game_data.player_gold.getValue(), 1, "Healing damage outside rest should trigger CardHealed")

func test_heal_trigger_type_parsing() -> bool:
	var trigger_type: TriggerType.Type = TriggerType.string_to_type("CardHealed")
	if not assert_test_equal(trigger_type, TriggerType.Type.CARD_HEALED, "CardHealed should parse as a healing trigger"):
		return false
	if not assert_test_equal(TriggerType.type_to_string(trigger_type), "CardHealed", "Healing trigger type should round-trip"):
		return false
	return assert_test_equal(CardLoaderAL._convert_trigger_type_to_game_event(trigger_type, {}), TriggeredAbility.GameEventType.CARD_HEALED, "CardHealed should map to the healing event")

func test_rest_refreshes_eligible_ability_types() -> bool:
	var creature: CardData = _make_exhaustion_test_creature("Rest Refresh")
	var triggered: TriggeredAbility = TriggeredAbility.new(creature, TriggeredAbility.GameEventType.SPELL_CAST, EffectType.Type.ADD_GOLD)
	var activated: ActivatedAbility = ActivatedAbility.new(creature, EffectType.Type.ADD_GOLD)
	var effect: _CountingReplacementEffect = _make_counting_replacement(creature)
	var replacement: ReplacementAbility = ReplacementAbility.new(creature, EffectType.Type.ADD_GOLD, effect)
	for ability: CardAbility in [triggered, activated, replacement]:
		ability.exhausts_on_use = true
		ability.refreshes_on_turn_start = false
		ability.mark_exhausted()
	triggered.trigger_conditions[TriggeredAbility.TriggerCondition.VALID_CARD] = "Card.Self"
	creature.triggered_abilities.append(triggered)
	creature.activated_abilities.append(activated)
	creature.replacement_abilities.append(replacement)
	triggered.register_to_game(game)
	setPlayerGold(0)
	await _rest_via_combat(creature)
	if not assert_test_true(triggered.is_available(), "Rest should refresh eligible triggered abilities"):
		return false
	if not assert_test_true(activated.is_available(), "Rest should refresh eligible activated abilities"):
		return false
	if not assert_test_true(replacement.is_available(), "Rest should refresh eligible replacement abilities"):
		return false
	await game.emit_game_event(TriggeredAbility.GameEventType.SPELL_CAST, creature)
	if not assert_test_equal(game.game_data.player_gold.getValue(), 1, "The refreshed triggered ability should fire again"):
		return false
	if not assert_test_true(await AbilityManagerAL.activateAbility(creature, activated, game), "The refreshed activated ability should activate again"):
		return false
	replacement.apply_to_game(game)
	game.runtime.replacements.apply_replacement_effects(EffectType.Type.ADD_GOLD, {}, game.runtime)
	replacement.remove_from_game(game)
	return assert_test_equal(effect.fire_count, 1, "The refreshed replacement ability should apply again")

func test_rest_emits_rest_event_for_camp_creature() -> bool:
	var creature: CardData = _make_exhaustion_test_creature("Rest Event")
	var ability: TriggeredAbility = TriggeredAbility.new(creature, TriggeredAbility.GameEventType.ON_REST, EffectType.Type.ADD_GOLD)
	ability.trigger_conditions[TriggeredAbility.TriggerCondition.VALID_CARD] = "Card.Self"
	creature.triggered_abilities.append(ability)
	ability.register_to_game(game)
	setPlayerGold(0)
	await _rest_via_combat(creature)
	return assert_test_equal(game.game_data.player_gold.getValue(), 1, "Rest should trigger the resting creature's ability")

func test_exhaust_configuration_survives_card_duplication() -> bool:
	var template: CardData = CardData.new()
	template.cardName = "Exhaust Configuration"
	template.addType(CardData.CardType.CREATURE)
	template.add_keyword("Exhaust")
	template.triggered_abilities.append(TriggeredAbility.new(template, TriggeredAbility.GameEventType.SPELL_CAST, EffectType.Type.ADD_GOLD))
	template.activated_abilities.append(ActivatedAbility.new(template, EffectType.Type.ADD_GOLD))
	template.replacement_abilities.append(ReplacementAbility.new(template, EffectType.Type.ADD_GOLD, _make_counting_replacement(template)))
	KeywordRegistry.apply_existing_ability_configuration(template)
	var creature: CardData = game.createCardData(template, GameZone.e.LOCATION_1_PLAYER_CAMP, true)
	for ability: CardAbility in [creature.triggered_abilities[0], creature.activated_abilities[0], creature.replacement_abilities[0]]:
		if not assert_test_true(ability.exhausts_on_use, "Exhaust should remain enabled on duplicated abilities"):
			return false
		if not assert_test_false(ability.refreshes_on_turn_start, "Exhaust should remain rest-refreshing after duplication"):
			return false
	return true

func _make_exhaustion_test_creature(card_name: String) -> CardData:
	var tpl = CardData.new()
	tpl.cardName = card_name
	tpl.addType(CardData.CardType.CREATURE)
	return game.createCardData(tpl, GameZone.e.LOCATION_1_PLAYER_CAMP, true)

func _rest_via_combat(_creature: CardData) -> void:
	"""Resolve Location 1's (empty) combat so its Camp occupants rest - the real Resting trigger"""
	await game.resolveCombatInZone(GameZone.e.COMBAT_PLAYER_1)

func test_triggered_ability_no_exhaust() -> bool:
	"""A triggered ability with exhausts_on_use=false should fire every time its event occurs"""
	print("=== Testing Triggered Ability: No Exhaustion ===")
	var creature = _make_exhaustion_test_creature("Test Triggered No-Exhaust")
	var ability = TriggeredAbility.new(creature, TriggeredAbility.GameEventType.SPELL_CAST, EffectType.Type.ADD_GOLD)
	ability.trigger_conditions[TriggeredAbility.TriggerCondition.VALID_CARD] = "Card.Self"
	ability.exhausts_on_use = false
	creature.triggered_abilities.append(ability)
	ability.register_to_game(game)

	setPlayerGold(0)
	await game.emit_game_event(TriggeredAbility.GameEventType.SPELL_CAST, creature)
	await game.emit_game_event(TriggeredAbility.GameEventType.SPELL_CAST, creature)

	if not assert_test_equal(game.game_data.player_gold.getValue(), 2, "Ability should fire both times (no exhaustion)"):
		return false
	print("✅ Non-exhausting triggered ability fired twice")
	return true

func test_multiple_rest_events_exhaust_at_queue_time() -> bool:
	var owner: CardData = _rest_scenario_creature("Rest Observer", GameZone.e.LOCATION_2_PLAYER_CAMP, true)
	_rest_scenario_creature("Resting Player", GameZone.e.LOCATION_1_PLAYER_CAMP, true)
	_rest_scenario_creature("Resting Opponent", GameZone.e.LOCATION_1_OPPONENT_CAMP, false)
	var once: TriggeredAbility = TriggeredAbility.new(owner, TriggeredAbility.GameEventType.ON_REST, EffectType.Type.ADD_GOLD)
	once.effect_parameters = {"Amount": 1}
	var unlimited: TriggeredAbility = TriggeredAbility.new(owner, TriggeredAbility.GameEventType.ON_REST, EffectType.Type.ADD_GOLD)
	unlimited.effect_parameters = {"Amount": 10}
	unlimited.exhausts_on_use = false
	var one_time: TriggeredAbility = TriggeredAbility.new(owner, TriggeredAbility.GameEventType.ON_REST, EffectType.Type.ADD_GOLD)
	one_time.effect_parameters = {"Amount": 100}
	one_time.exhausts_on_use = false
	one_time.is_one_time = true
	for ability: TriggeredAbility in [once, unlimited, one_time]:
		owner.triggered_abilities.append(ability)
		ability.register_to_game(game)
	var queued_counts: Array[int] = []
	var gold_at_event: Array[int] = []
	var observer: Callable = func(_card: CardData):
		queued_counts.append(game.trigger_queue.size())
		gold_at_event.append(game.game_data.player_gold.getValue())
	game.card_rested.connect(observer)
	setPlayerGold(0)
	await game.resolve_combat_for_zone(GameZone.e.COMBAT_PLAYER_1)
	game.card_rested.disconnect(observer)
	if not assert_test_equal(queued_counts, [3, 4], "Each trigger should reserve its use before the next event is dispatched"):
		return false
	if not assert_test_equal(gold_at_event, [0, 0], "Both rest events should be dispatched before triggered effects resolve"):
		return false
	if not assert_test_equal(game.game_data.player_gold.getValue(), 121, "Two simultaneous rest events should queue once, twice, and once respectively"):
		return false
	if not assert_test_false(once.is_available(), "The default trigger should exhaust when queued"):
		return false
	if not assert_test_true(unlimited.is_available(), "The non-exhausting trigger should remain available"):
		return false
	await game.trigger_phase("BetweenTurns")
	if not assert_test_true(once.is_available(), "The default trigger should refresh between turns"):
		return false
	return assert_test_false(one_time.is_available(), "A one-time trigger should stay used after the turn refresh")

func test_between_turns_refreshes_before_beginning_triggers() -> bool:
	var creature: CardData = _rest_scenario_creature("Turn Refresh", GameZone.e.LOCATION_1_PLAYER_CAMP, true)
	var beginning: TriggeredAbility = TriggeredAbility.new(creature, TriggeredAbility.GameEventType.BEGINNING_OF_TURN, EffectType.Type.ADD_GOLD)
	var activated: ActivatedAbility = ActivatedAbility.new(creature, EffectType.Type.ADD_GOLD)
	var replacement_effect: _CountingReplacementEffect = _make_counting_replacement(creature)
	var replacement: ReplacementAbility = ReplacementAbility.new(creature, EffectType.Type.ADD_GOLD, replacement_effect)
	activated.exhausts_on_use = true
	replacement.exhausts_on_use = true
	creature.triggered_abilities.append(beginning)
	creature.activated_abilities.append(activated)
	creature.replacement_abilities.append(replacement)
	beginning.register_to_game(game)
	activated.register_to_game(game)
	replacement.apply_to_game(game)
	setPlayerGold(0)
	await game.trigger_phase("BeginningOfTurn")
	activated.mark_exhausted()
	replacement.mark_exhausted()
	await game.trigger_phase("BeginningOfTurn")
	if not assert_test_equal(game.game_data.player_gold.getValue(), 1, "Beginning of turn alone must not refresh its trigger"):
		return false
	await game.trigger_phase("BetweenTurns")
	if not assert_test_true(beginning.is_available() and activated.is_available() and replacement.is_available(), "All turn-refreshing ability types should refresh between turns"):
		return false
	await game.trigger_phase("BeginningOfTurn")
	replacement.remove_from_game(game)
	return assert_test_equal(game.game_data.player_gold.getValue(), 2, "Beginning-of-turn ability should fire again after the refresh step")

func test_turn_transition_refreshes_before_beginning_of_turn() -> bool:
	var creature: CardData = _rest_scenario_creature("Turn Transition", GameZone.e.LOCATION_1_PLAYER_CAMP, true)
	var beginning: TriggeredAbility = TriggeredAbility.new(creature, TriggeredAbility.GameEventType.BEGINNING_OF_TURN, EffectType.Type.ADD_GOLD)
	creature.triggered_abilities.append(beginning)
	beginning.register_to_game(game)
	beginning.mark_exhausted()
	var observed: Array[bool] = []
	var observer: Callable = func(_card: CardData):
		observed.append(game.trigger_queue.get_all_resolvables().any(func(item): return item.ability == beginning))
	game.beginning_of_turn.connect(observer)
	await game.onTurnStart()
	await game.onTurnStart()
	game.beginning_of_turn.disconnect(observer)
	return assert_test_equal(observed, [true, true], "Each real turn transition should refresh and queue the beginning-of-turn trigger")

func test_triggered_ability_exhausts_and_rest_does_not_refresh() -> bool:
	"""Default triggered ability (exhausts_on_use=true, refreshes_on_turn_start=true) should exhaust
	after firing once, and Resting alone (not a turn refresh) should not bring it back"""
	print("=== Testing Triggered Ability: Exhausts, Rest Does Not Refresh ===")
	var creature = _make_exhaustion_test_creature("Test Triggered Exhausts")
	var ability = TriggeredAbility.new(creature, TriggeredAbility.GameEventType.SPELL_CAST, EffectType.Type.ADD_GOLD)
	ability.trigger_conditions[TriggeredAbility.TriggerCondition.VALID_CARD] = "Card.Self"
	creature.triggered_abilities.append(ability)
	ability.register_to_game(game)

	setPlayerGold(0)
	await game.emit_game_event(TriggeredAbility.GameEventType.SPELL_CAST, creature)
	if not assert_test_equal(game.game_data.player_gold.getValue(), 1, "First fire should succeed"):
		return false
	if not assert_test_false(ability.is_available(), "Ability should be exhausted after firing"):
		return false

	await game.emit_game_event(TriggeredAbility.GameEventType.SPELL_CAST, creature)
	if not assert_test_equal(game.game_data.player_gold.getValue(), 1, "Second fire should be blocked while exhausted"):
		return false

	await _rest_via_combat(creature)
	await game.emit_game_event(TriggeredAbility.GameEventType.SPELL_CAST, creature)
	if not assert_test_equal(game.game_data.player_gold.getValue(), 1, "Resting should not refresh a turn-refreshing ability"):
		return false

	print("✅ Exhausted triggered ability stayed blocked through a Rest")
	return true

func test_triggered_ability_one_time_never_refreshes() -> bool:
	"""A one-time triggered ability should fire once and never again, even after a Rest that would
	otherwise refresh it (refreshes_on_turn_start=false here)"""
	print("=== Testing Triggered Ability: One-Time Use ===")
	var creature = _make_exhaustion_test_creature("Test Triggered One-Time")
	var ability = TriggeredAbility.new(creature, TriggeredAbility.GameEventType.SPELL_CAST, EffectType.Type.ADD_GOLD)
	ability.trigger_conditions[TriggeredAbility.TriggerCondition.VALID_CARD] = "Card.Self"
	ability.refreshes_on_turn_start = false
	ability.is_one_time = true
	creature.triggered_abilities.append(ability)
	ability.register_to_game(game)

	setPlayerGold(0)
	await game.emit_game_event(TriggeredAbility.GameEventType.SPELL_CAST, creature)
	if not assert_test_equal(game.game_data.player_gold.getValue(), 1, "First fire should succeed"):
		return false

	await _rest_via_combat(creature)
	if not assert_test_false(ability.is_available(), "One-time ability should stay unavailable even after resting"):
		return false

	await game.emit_game_event(TriggeredAbility.GameEventType.SPELL_CAST, creature)
	if not assert_test_equal(game.game_data.player_gold.getValue(), 1, "One-time ability should never fire again"):
		return false

	print("✅ One-time triggered ability did not refresh after resting")
	return true

func test_activated_ability_no_exhaust() -> bool:
	"""An activated ability with exhausts_on_use=false (the default) can be activated repeatedly"""
	print("=== Testing Activated Ability: No Exhaustion ===")
	var creature = _make_exhaustion_test_creature("Test Activated No-Exhaust")
	var ability = ActivatedAbility.new(creature, EffectType.Type.ADD_GOLD)
	creature.activated_abilities.append(ability)

	setPlayerGold(0)
	var first = await AbilityManagerAL.activateAbility(creature, ability, game)
	var second = await AbilityManagerAL.activateAbility(creature, ability, game)

	if not assert_test_true(first, "First activation should succeed"):
		return false
	if not assert_test_true(second, "Second activation should also succeed (no exhaustion by default)"):
		return false
	if not assert_test_equal(game.game_data.player_gold.getValue(), 2, "Both activations should have added gold"):
		return false
	print("✅ Non-exhausting activated ability activated twice")
	return true

func test_activated_ability_exhausts_and_rest_does_not_refresh() -> bool:
	"""An activated ability explicitly opted into exhaustion (refreshes_on_turn_start left at its
	default true) should stay blocked after one use, and Resting alone should not refresh it"""
	print("=== Testing Activated Ability: Exhausts, Rest Does Not Refresh ===")
	var creature = _make_exhaustion_test_creature("Test Activated Exhausts")
	var ability = ActivatedAbility.new(creature, EffectType.Type.ADD_GOLD)
	ability.exhausts_on_use = true
	creature.activated_abilities.append(ability)

	setPlayerGold(0)
	var first = await AbilityManagerAL.activateAbility(creature, ability, game)
	if not assert_test_true(first, "First activation should succeed"):
		return false
	if not assert_test_false(ability.is_available(), "Ability should be exhausted after activating"):
		return false

	var second = await AbilityManagerAL.activateAbility(creature, ability, game)
	if not assert_test_false(second, "Second activation should be blocked while exhausted"):
		return false

	await _rest_via_combat(creature)
	var third = await AbilityManagerAL.activateAbility(creature, ability, game)
	if not assert_test_false(third, "Resting should not refresh a turn-refreshing activated ability"):
		return false
	if not assert_test_equal(game.game_data.player_gold.getValue(), 1, "Only the first activation should have added gold"):
		return false

	print("✅ Exhausted activated ability stayed blocked through a Rest")
	return true

func test_activated_ability_one_time_never_refreshes() -> bool:
	"""A one-time activated ability should fire once and never again, even after a Rest that would
	otherwise refresh it (refreshes_on_turn_start=false here)"""
	print("=== Testing Activated Ability: One-Time Use ===")
	var creature = _make_exhaustion_test_creature("Test Activated One-Time")
	var ability = ActivatedAbility.new(creature, EffectType.Type.ADD_GOLD)
	ability.exhausts_on_use = true
	ability.refreshes_on_turn_start = false
	ability.is_one_time = true
	creature.activated_abilities.append(ability)

	setPlayerGold(0)
	var first = await AbilityManagerAL.activateAbility(creature, ability, game)
	if not assert_test_true(first, "First activation should succeed"):
		return false

	await _rest_via_combat(creature)
	if not assert_test_false(ability.is_available(), "One-time ability should stay unavailable even after resting"):
		return false

	var second = await AbilityManagerAL.activateAbility(creature, ability, game)
	if not assert_test_false(second, "One-time ability should never activate again"):
		return false
	if not assert_test_equal(game.game_data.player_gold.getValue(), 1, "Only the first activation should have added gold"):
		return false

	print("✅ One-time activated ability did not refresh after resting")
	return true

func _make_counting_replacement(creature: CardData) -> _CountingReplacementEffect:
	return _CountingReplacementEffect.new(creature, {"EventType": EffectType.Type.ADD_GOLD}, {})

func test_replacement_ability_no_exhaust() -> bool:
	"""A replacement ability with exhausts_on_use=false (the default) should apply every time its event occurs"""
	print("=== Testing Replacement Ability: No Exhaustion ===")
	var creature = _make_exhaustion_test_creature("Test Replacement No-Exhaust")
	var effect = _make_counting_replacement(creature)
	var ability = ReplacementAbility.new(creature, EffectType.Type.ADD_GOLD, effect)
	creature.replacement_abilities.append(ability)
	ability.apply_to_game(game)

	game.runtime.replacements.apply_replacement_effects(EffectType.Type.ADD_GOLD, {}, game.runtime)
	game.runtime.replacements.apply_replacement_effects(EffectType.Type.ADD_GOLD, {}, game.runtime)
	ability.remove_from_game(game)

	if not assert_test_equal(effect.fire_count, 2, "Replacement should apply both times (no exhaustion)"):
		return false
	print("✅ Non-exhausting replacement ability applied twice")
	return true

func test_replacement_ability_exhausts_and_rest_does_not_refresh() -> bool:
	"""A replacement ability explicitly opted into exhaustion (refreshes_on_turn_start left at its
	default true) should stay blocked after applying once, and Resting alone should not refresh it"""
	print("=== Testing Replacement Ability: Exhausts, Rest Does Not Refresh ===")
	var creature = _make_exhaustion_test_creature("Test Replacement Exhausts")
	var effect = _make_counting_replacement(creature)
	var ability = ReplacementAbility.new(creature, EffectType.Type.ADD_GOLD, effect)
	ability.exhausts_on_use = true
	creature.replacement_abilities.append(ability)
	ability.apply_to_game(game)

	game.runtime.replacements.apply_replacement_effects(EffectType.Type.ADD_GOLD, {}, game.runtime)
	if not assert_test_equal(effect.fire_count, 1, "First application should succeed"):
		ability.remove_from_game(game)
		return false
	if not assert_test_false(ability.is_available(), "Ability should be exhausted after applying"):
		ability.remove_from_game(game)
		return false

	game.runtime.replacements.apply_replacement_effects(EffectType.Type.ADD_GOLD, {}, game.runtime)
	if not assert_test_equal(effect.fire_count, 1, "Second application should be blocked while exhausted"):
		ability.remove_from_game(game)
		return false

	await _rest_via_combat(creature)
	game.runtime.replacements.apply_replacement_effects(EffectType.Type.ADD_GOLD, {}, game.runtime)
	ability.remove_from_game(game)
	if not assert_test_equal(effect.fire_count, 1, "Resting should not refresh a turn-refreshing replacement ability"):
		return false

	print("✅ Exhausted replacement ability stayed blocked through a Rest")
	return true

func test_replacement_ability_one_time_never_refreshes() -> bool:
	"""A one-time replacement ability should apply once and never again, even after a Rest that would
	otherwise refresh it (refreshes_on_turn_start=false here)"""
	print("=== Testing Replacement Ability: One-Time Use ===")
	var creature = _make_exhaustion_test_creature("Test Replacement One-Time")
	var effect = _make_counting_replacement(creature)
	var ability = ReplacementAbility.new(creature, EffectType.Type.ADD_GOLD, effect)
	ability.exhausts_on_use = true
	ability.refreshes_on_turn_start = false
	ability.is_one_time = true
	creature.replacement_abilities.append(ability)
	ability.apply_to_game(game)

	game.runtime.replacements.apply_replacement_effects(EffectType.Type.ADD_GOLD, {}, game.runtime)
	if not assert_test_equal(effect.fire_count, 1, "First application should succeed"):
		ability.remove_from_game(game)
		return false

	await _rest_via_combat(creature)
	if not assert_test_false(ability.is_available(), "One-time ability should stay unavailable even after resting"):
		ability.remove_from_game(game)
		return false

	game.runtime.replacements.apply_replacement_effects(EffectType.Type.ADD_GOLD, {}, game.runtime)
	ability.remove_from_game(game)
	if not assert_test_equal(effect.fire_count, 1, "One-time ability should never apply again"):
		return false

	print("✅ One-time replacement ability did not refresh after resting")
	return true

func test_resting_branch_weaken_before_strike_power_boundary() -> bool:
	"""Test a 'weaken before strike' ability (same shape as Stone Golem), built from scratch as a
	custom CardData + TriggeredAbility rather than loading Stone Golem's own card file.
	Golem has power 2, TargetCondition$ Target.Power>Self.Power (strictly greater):
	  - Opponent power 5 (higher): weakened to 0 before the strike -> Golem takes 0 damage, survives.
	    Opponent still takes Golem's 2 damage and dies (power 0 = any positive damage is lethal).
	  - Opponent power 2 (same): condition is strictly '>', so no weaken -> normal trade, both deal/
	    receive 2 damage -> both meet their own lethal threshold -> Golem dies too.
	  - Opponent power 1 (lower): no weaken -> normal trade, Golem only takes 1 damage -> survives."""
	print("=== Testing Weaken-Before-Strike Ability (Stone Golem-style) ===")

	var scenarios = [
		{"opponent_power": 5, "golem_should_survive": true, "label": "higher power opponent"},
		{"opponent_power": 2, "golem_should_survive": false, "label": "same power opponent"},
		{"opponent_power": 1, "golem_should_survive": true, "label": "lower power opponent"},
	]

	for scenario in scenarios:
		print("  --- Scenario: ", scenario["label"], " (opponent power ", scenario["opponent_power"], ") ---")

		var golem_tpl = CardData.new()
		golem_tpl.cardName = "Test Weaken Golem"
		golem_tpl.addType(CardData.CardType.CREATURE)
		golem_tpl._power = 2
		golem_tpl._toughness = 2
		var golem = game.createCardData(golem_tpl, GameZone.e.COMBAT_PLAYER_1, true)

		var weaken_ability = TriggeredAbility.new(golem, TriggeredAbility.GameEventType.BEFORE_STRIKE, EffectType.Type.WEAKEN)
		weaken_ability.effect_parameters = {
			"Affected": "Card.InFrontOfMe",
			"TargetCondition": "Target.Power>Self.Power",
			"Duration": "EndOfTurn",
		}
		golem.triggered_abilities.append(weaken_ability)
		weaken_ability.register_to_game(game)

		var opponent_tpl = CardData.new()
		opponent_tpl.cardName = "Test Opponent Fighter"
		opponent_tpl.addType(CardData.CardType.CREATURE)
		opponent_tpl._power = scenario["opponent_power"]
		opponent_tpl._toughness = scenario["opponent_power"]
		game.createCardData(opponent_tpl, GameZone.e.COMBAT_OPPONENT_1, false)

		await game.resolveCombatInZone(GameZone.e.COMBAT_PLAYER_1)

		var golem_alive = GameZone.is_in_play(game.game_data.get_card_zone(golem))
		if not assert_test_equal(golem_alive, scenario["golem_should_survive"],
				scenario["label"] + ": Golem alive should be " + str(scenario["golem_should_survive"])):
			return false
		print("    ✅ Golem alive = ", golem_alive, " as expected")

	print("✅ Weaken-before-strike ability test passed for all power scenarios!")
	return true
func test_inevitable_doom_countdown_and_activation() -> bool:
	"""Countdown zero destroys player creatures at Doom's combat location; its any-player ability
	can sacrifice a non-token creature there and raises Countdown by 1 or 2 based on creature power."""
	print("=== Testing Inevitable Doom Countdown and Activation ===")
	var doom = createCardFromName("Inevitable Doom", GameZone.e.LOCATION_1_OPPONENT_CAMP, false)
	var local_player_creature = createTestCard("Doom Local Victim", 0, 2)
	await game.execute_move_card(local_player_creature, GameZone.e.COMBAT_PLAYER_1)
	var camp_victim: CardData = createCardDataForTest("Doom Camp Victim", 2, GameZone.e.LOCATION_1_PLAYER_CAMP)
	var controlled_opponent_camp: CardData = createCardDataForTest("Doom Controlled Opponent Camp", 2, GameZone.e.LOCATION_1_OPPONENT_CAMP)
	var opponent_survivor: CardData = createCardFromName("Crumbling Zombie", GameZone.e.LOCATION_1_OPPONENT_CAMP, false)
	var remote_player_creature = createCardDataForTest("Doom Remote Survivor", 2, GameZone.e.COMBAT_PLAYER_2)

	if not assert_test_equal(doom.countdown, 1, "Inevitable Doom should start with one Countdown counter"):
		return false
	await game.trigger_phase("BeginningOfTurn")
	if not assert_test_equal(game.game_data.get_card_zone(doom), GameZone.e.GRAVEYARD_OPPONENT,
			"Doom should be sacrificed after CountdownZero resolves"):
		return false
	if not assert_test_equal(game.game_data.get_card_zone(local_player_creature), GameZone.e.GRAVEYARD_PLAYER,
			"Doom should destroy player creatures at its own location"):
		return false
	if not assert_test_equal(game.game_data.get_card_zone(remote_player_creature), GameZone.e.COMBAT_PLAYER_2,
			"Doom should leave player creatures at other locations untouched"):
		return false
	if not assert_test_equal(camp_victim.current_zone, GameZone.e.GRAVEYARD_PLAYER, "Doom destroys creatures in the player's Camp"):
		return false
	if not assert_test_equal(controlled_opponent_camp.current_zone, GameZone.e.GRAVEYARD_PLAYER, "Control, not Camp side, determines Doom's victims"):
		return false
	if not assert_test_equal(opponent_survivor.current_zone, GameZone.e.LOCATION_1_OPPONENT_CAMP, "Opponent-controlled Camp creatures survive"):
		return false

	var second_doom = createCardFromName("Inevitable Doom", GameZone.e.LOCATION_1_OPPONENT_CAMP, false)
	var high_power_creature = createCardDataForTest("Doom Cost Creature", 4, GameZone.e.COMBAT_PLAYER_1)
	var raise_ability: ActivatedAbility = second_doom.activated_abilities[0]
	if not assert_test_true(raise_ability.can_be_activated_by_any_player,
			"Activator$ Any should be parsed for Inevitable Doom"):
		return false
	var selections := MatchSelections.CardPlaySelections.new()
	selections.add_sacrifice_target(high_power_creature)
	var activated := await AbilityManagerAL.activateAbility(second_doom, raise_ability, game, selections)
	if not assert_test_true(activated, "Inevitable Doom's SacHere ability should activate"):
		return false
	if not assert_test_equal(second_doom.countdown, 3,
			"Sacrificing a 4-power creature should raise Countdown by 2"):
		return false
	if not assert_test_equal(game.game_data.get_card_zone(high_power_creature), GameZone.e.GRAVEYARD_PLAYER,
			"The selected creature should be sacrificed"):
		return false

	var low_power_creature = createCardDataForTest("Doom Low-Power Cost", 3, GameZone.e.COMBAT_PLAYER_1)
	var token_creature = createCardDataForTest("Doom Token Cost", 7, GameZone.e.COMBAT_PLAYER_1)
	token_creature.isToken = true
	var low_power_selections := MatchSelections.CardPlaySelections.new()
	low_power_selections.add_sacrifice_target(low_power_creature)
	activated = await AbilityManagerAL.activateAbility(second_doom, raise_ability, game, low_power_selections)
	if not assert_test_true(activated, "Inevitable Doom should also activate with a lower-power creature"):
		return false
	if not assert_test_equal(second_doom.countdown, 4, "Sacrificing a 3-power creature should raise Countdown by 1"):
		return false
	if not assert_test_equal(game.game_data.get_card_zone(low_power_creature), GameZone.e.GRAVEYARD_PLAYER,
			"The low-power non-token creature should be sacrificed"):
		return false
	if not assert_test_equal(game.game_data.get_card_zone(token_creature), GameZone.e.COMBAT_PLAYER_1,
			"A token creature must not be a valid SacHere cost"):
		return false
	var token_selections := MatchSelections.CardPlaySelections.new()
	token_selections.add_sacrifice_target(token_creature)
	activated = await AbilityManagerAL.activateAbility(second_doom, raise_ability, game, token_selections)
	if not assert_test_false(activated, "Neither Doom cost may sacrifice a high-power token"):
		return false
	if not assert_test_equal(second_doom.countdown, 4, "Rejecting a token does not change Countdown"):
		return false
	if not assert_test_equal(game.game_data.get_card_zone(token_creature), GameZone.e.COMBAT_PLAYER_1,
			"The rejected high-power token stays in play"):
		return false

	print("✅ Inevitable Doom countdown and activation test passed!")
	return true

func test_activated_alternative_cost_power_allows_token() -> bool:
	"""Test a custom activated ability rejecting a weak token, then accepting it via its power alternative."""
	var card_text = (
		"Name:TestAlternativeCostSource\n" +
		"Types:Relic\n" +
		"AA:AB$ AddGold | Cost$ SacHere<1:Creature+NonToken> | Cost$ SacHere<1:Creature+Power>3> | Amount$ 1 | AlternativeAmount$ 2\n" +
		"CardText:Test alternative-cost card"
	)
	var source_template: CardData = CardLoaderAL.parse_card_data(card_text)
	var source_card: CardData = game.createCardData(source_template, GameZone.e.LOCATION_1_PLAYER_CAMP, true)
	var token_creature: CardData = createCardDataForTest("Alternative Cost Token", 1, GameZone.e.COMBAT_PLAYER_1)
	token_creature.isToken = true
	var ability: ActivatedAbility = source_card.activated_abilities[0]
	var selections := MatchSelections.CardPlaySelections.new()
	selections.add_sacrifice_target(token_creature)
	var gold_before: int = game.game_data.player_gold.getValue()

	var activated: bool = await AbilityManagerAL.activateAbility(source_card, ability, game, selections)
	if not assert_test_false(activated, "A 1-power token should not satisfy either sacrifice cost"):
		return false
	if not assert_test_equal(game.game_data.player_gold.getValue(), gold_before,
			"Failed activation should not add gold"):
		return false
	if not assert_test_equal(game.game_data.get_card_zone(token_creature), GameZone.e.COMBAT_PLAYER_1,
			"Failed activation should leave the token in combat"):
		return false

	token_creature.power = 4

	token_creature.toughness = 4
	activated = await AbilityManagerAL.activateAbility(source_card, ability, game, selections)
	if not assert_test_true(activated, "A 4-power token should satisfy the alternative power cost"):
		return false
	if not assert_test_equal(game.game_data.get_card_zone(token_creature), GameZone.e.GRAVEYARD_PLAYER,
			"Successful activation should sacrifice the selected token"):
		return false
	if not assert_test_equal(game.game_data.player_gold.getValue(), gold_before + 2,
			"Paying the alternative cost should apply AlternativeAmount 2"):
		return false

	return true

func test_custom_countdown_zero_trigger_resolves_before_sacrifice() -> bool:
	"""Test the universal countdown tick and queued CountdownZero effect on a custom card."""
	var template := CardData.new()
	template.cardName = "Test Countdown Source"
	template.addType(CardData.CardType.RELIC)
	var zero_ability := TriggeredAbility.new(
		template,
		TriggeredAbility.GameEventType.COUNTDOWN_REACHED_ZERO,
		EffectType.Type.ADD_GOLD
	)
	zero_ability.trigger_conditions[TriggeredAbility.TriggerCondition.VALID_CARD] = "Card.Self"
	zero_ability.trigger_conditions[TriggeredAbility.TriggerCondition.TRIGGER_ZONES] = GameZone.parse_trigger_zones("Battlefield")
	zero_ability.effect_parameters = {"Amount": 3}
	template.triggered_abilities.append(zero_ability)
	var countdown_card: CardData = game.createCardData(template, GameZone.e.LOCATION_1_PLAYER_CAMP, true)
	countdown_card.countdown = 2
	var gold_before: int = game.game_data.player_gold.getValue()

	await game.trigger_phase("BeginningOfTurn")
	if not assert_test_equal(countdown_card.countdown, 1, "First beginning-of-turn tick should reduce Countdown to 1"):
		return false
	if not assert_test_equal(game.game_data.player_gold.getValue(), gold_before,
			"CountdownZero effect should not fire before the counter reaches zero"):
		return false

	await game.trigger_phase("BeginningOfTurn")
	if not assert_test_equal(countdown_card.countdown, 0, "Second beginning-of-turn tick should reduce Countdown to 0"):
		return false
	if not assert_test_equal(game.game_data.player_gold.getValue(), gold_before + 3,
			"CountdownZero ability should add gold through the resolvable queue"):
		return false
	if not assert_test_equal(game.game_data.get_card_zone(countdown_card), GameZone.e.GRAVEYARD_PLAYER,
			"Countdown source should be sacrificed after its zero trigger resolves"):
		return false

	return true

func test_bookkeeping_no_effect_event_leaves_no_internal_stack_entries() -> bool:
	var template: CardData = CardLoaderAL.parse_card_data(
		"Name:Inactive bookkeeping\nTypes:Relic\nCardText:No countdown or artifact.")
	var source: CardData = game.createCardData(template, GameZone.e.LOCATION_1_PLAYER_CAMP, true)
	var before: int = game.game_data.player_gold.value
	game.runtime.event_batch_depth += 1
	await game.runtime.emit_game_event(TriggeredAbility.GameEventType.BEGINNING_OF_TURN, null)
	game.runtime.event_batch_depth -= 1
	if not assert_test_equal([source.countdown, game.trigger_queue.size(), game.game_data.player_gold.value],
			[0, 0, before], "An inactive countdown and non-artifact must create no stack work"):
		return false
	await game.resolve_queue()
	return assert_test_equal([source.current_zone, game.trigger_queue.size()],
			[GameZone.e.LOCATION_1_PLAYER_CAMP, 0], "A no-effect event must not sacrifice its source")

func test_bookkeeping_replaced_and_prevented_ticks_across_events() -> bool:
	var template: CardData = CardLoaderAL.parse_card_data("Name:Replacement clock\nTypes:Relic")
	var zero := TriggeredAbility.new(template, TriggeredAbility.GameEventType.COUNTDOWN_REACHED_ZERO, EffectType.Type.ADD_GOLD)
	zero.trigger_conditions[TriggeredAbility.TriggerCondition.VALID_CARD] = "Card.Self"
	zero.effect_parameters = {"Amount": 7}
	template.triggered_abilities.append(zero)
	var modified: CardData = game.createCardData(template, GameZone.e.LOCATION_1_PLAYER_CAMP, true)
	var prevented: CardData = game.createCardData(template, GameZone.e.LOCATION_2_PLAYER_CAMP, true)
	modified.countdown = 3
	prevented.countdown = 1
	var doubled := _SelfHealReplacementEffect.new(modified, {"EventType": EffectType.Type.COUNTDOWN_TICK}, {})
	var blocked := _TargetedSubstituteReplacement.new(prevented, {"EventType": EffectType.Type.COUNTDOWN_TICK}, {})
	blocked.target = prevented
	game.runtime.replacements.register_replacement_effect(doubled)
	game.runtime.replacements.register_replacement_effect(blocked)
	var observer: CardData = game.createCardData(
		CardLoaderAL.parse_card_data("Name:Two event observer\nTypes:Relic"),
		GameZone.e.LOCATION_3_PLAYER_CAMP, true)
	var ordinary := TriggeredAbility.new(observer, TriggeredAbility.GameEventType.BEGINNING_OF_TURN, EffectType.Type.ADD_GOLD)
	ordinary.effect_parameters = {"Amount": 1}
	ordinary.exhausts_on_use = false
	observer.triggered_abilities.append(ordinary)
	ordinary.register_to_game(game)
	var before: int = game.game_data.player_gold.value
	game.runtime.event_batch_depth += 1
	await game.runtime.emit_game_event(TriggeredAbility.GameEventType.BEGINNING_OF_TURN, null)
	var first_state: Array = [modified.countdown, prevented.countdown, blocked.count, game.game_data.player_gold.value]
	await game.runtime.emit_game_event(TriggeredAbility.GameEventType.BEGINNING_OF_TURN, null)
	game.runtime.event_batch_depth -= 1
	if not assert_test_equal(first_state, [1, 1, 1, before],
			"First event applies the modified tick and prevents the other without resolving normal triggers"):
		return false
	if not assert_test_equal([modified.countdown, prevented.countdown, blocked.count, game.game_data.player_gold.value],
			[0, 1, 2, before], "Second event independently applies replacements and caches its zero trigger"):
		return false
	await game.resolve_queue()
	return assert_test_equal([game.game_data.player_gold.value, modified.current_zone, prevented.current_zone],
			[before + 9, GameZone.e.GRAVEYARD_PLAYER, GameZone.e.LOCATION_2_PLAYER_CAMP],
			"Two ordinary firings and one zero firing resolve once; only the zero source is sacrificed")

func createCardDataForTest(card_name: String, power: int, zone: GameZone.e) -> CardData:
	var template := CardData.new()
	template.cardName = card_name
	template.addType(CardData.CardType.CREATURE)
	template._power = power
	template._toughness = power
	return game.createCardData(template, zone, true)

func test_doom_sacrifice_covers_all_local_zones() -> bool:
	var doom: CardData = createCardFromName("Inevitable Doom", GameZone.e.LOCATION_2_OPPONENT_CAMP, false)
	var ability: ActivatedAbility = doom.activated_abilities[0]
	for zone: GameZone.e in GameZone.zones_at_location(1):
		var victim: CardData = createCardDataForTest("Doom Local Cost", 4, zone)
		var before: int = doom.countdown
		var selections := MatchSelections.CardPlaySelections.new()
		selections.add_sacrifice_target(victim)
		if not assert_test_true(await AbilityManagerAL.activateAbility(doom, ability, game, selections), "Each local Camp and combat row supports SacHere"):
			return false
		if not assert_test_equal(doom.countdown, before + 2, "Power 4 uses the alternative effect"):
			return false
		if not assert_test_equal(victim.current_zone, GameZone.e.GRAVEYARD_PLAYER, "Local selected creature is sacrificed"):
			return false
	var remote: CardData = createCardDataForTest("Doom Remote Cost", 4, GameZone.e.LOCATION_3_PLAYER_CAMP)
	var selections := MatchSelections.CardPlaySelections.new()
	selections.add_sacrifice_target(remote)
	if not assert_test_false(await AbilityManagerAL.activateAbility(doom, ability, game, selections), "Other locations cannot pay SacHere"):
		return false
	return assert_test_equal(remote.current_zone, GameZone.e.LOCATION_3_PLAYER_CAMP, "Rejected remote creature stays put")

func test_countdown_copy_has_single_automatic_tick() -> bool:
	var template: CardData = get_test_card_template("Inevitable Doom")
	var card: CardData = game.createCardData(template, GameZone.e.LOCATION_1_OPPONENT_CAMP, false)
	card.countdown = 3
	var tick_count: int = 0
	for ability: TriggeredAbility in card.triggered_abilities:
		if ability.effect_type == EffectType.Type.COUNTDOWN_TICK:
			tick_count += 1
	if not assert_test_equal(tick_count, 1, "Repeated card duplication does not multiply automatic triggers"):
		return false
	await game.trigger_phase("BeginningOfTurn")
	if not assert_test_equal(card.countdown, 2, "Only one tick resolves per beginning phase"):
		return false
	await game.trigger_phase("BeginningOfTurn")
	return assert_test_equal(card.countdown, 1, "Automatic ticks do not exhaust between phase emissions")

func test_countdown_events_support_replacements_and_records() -> bool:
	var doom: CardData = createCardFromName("Inevitable Doom", GameZone.e.LOCATION_1_OPPONENT_CAMP, false)
	var replacement := _RestHealReplacementEffect.new(doom, {"EventType": EffectType.Type.RAISE_COUNTDOWN, "ActiveZones": "Battlefield"}, {})
	game.runtime.replacements.register_replacement_effect(replacement)
	var result: OperationResult = await EffectFactory.execute_effect(EffectType.Type.RAISE_COUNTDOWN, {"Amount": 1}, doom, game)
	if not assert_test_equal(doom.countdown, 3, "Countdown raise consumes the replacement's amount"):
		return false
	if not assert_test_true(doom in result.affected_cards, "Countdown reports the affected card"):
		return false
	return assert_test_equal(result.events[0]["data"]["amount"], 2, "Countdown record reports the actual change")

func test_doom_destroy_replacement_and_zero_sacrifice() -> bool:
	var doom: CardData = createCardFromName("Inevitable Doom", GameZone.e.LOCATION_1_OPPONENT_CAMP, false)
	var victim: CardData = createCardDataForTest("Protected Doom Victim", 2, GameZone.e.LOCATION_1_PLAYER_CAMP)
	var replacement := _TargetedSubstituteReplacement.new(victim, {"EventType": EffectType.Type.DESTROY, "ActiveZones": "Battlefield"}, {})
	replacement.target = victim
	game.runtime.replacements.register_replacement_effect(replacement)
	await game.trigger_phase("BeginningOfTurn")
	if not assert_test_equal(replacement.count, 1, "Destroy replacement intercepts the canonical movement"):
		return false
	if not assert_test_equal(victim.current_zone, GameZone.e.LOCATION_1_PLAYER_CAMP, "Prevented destruction leaves the creature in Camp"):
		return false
	return assert_test_equal(doom.current_zone, GameZone.e.GRAVEYARD_OPPONENT, "Doom's zero sacrifice still completes")

func test_sac_here_rejects_duplicate_payment_cards() -> bool:
	var source: CardData = createCardDataForTest("SacHere Source", 2, GameZone.e.LOCATION_1_PLAYER_CAMP)
	var first: CardData = createCardDataForTest("First SacHere Victim", 2, GameZone.e.COMBAT_PLAYER_1)
	createCardDataForTest("Second SacHere Victim", 2, GameZone.e.COMBAT_PLAYER_1)
	var ability := ActivatedAbility.new(source, EffectType.Type.ADD_GOLD)
	ability.activation_costs = [{"type": "SacrificeAtLocation", "count": 2, "target": "Creature"}]
	ability.effect_parameters = {"Amount": 1}
	var selections := MatchSelections.CardPlaySelections.new()
	selections.sacrifice_targets.assign([first, first])
	var gold_before: int = game.game_data.player_gold.getValue()
	if not assert_test_false(await AbilityManagerAL.activateAbility(source, ability, game, selections), "One card cannot pay a two-card sacrifice"):
		return false
	if not assert_test_equal(first.current_zone, GameZone.e.COMBAT_PLAYER_1, "Invalid payment is atomic"):
		return false
	return assert_test_equal(game.game_data.player_gold.getValue(), gold_before, "Invalid payment does not resolve the effect")

func test_alternative_activation_falls_back_when_unaffordable() -> bool:
	var source: CardData = createCardDataForTest("Alternative Gold Source", 2, GameZone.e.LOCATION_1_PLAYER_CAMP)
	var ability := ActivatedAbility.new(source, EffectType.Type.ADD_GOLD)
	ability.activation_costs = [{"type": "PayMana", "amount": 1}]
	ability.alternative_activation_costs = [[{"type": "PayMana", "amount": 5}]]
	ability.effect_parameters = {"Amount": 2, "AlternativeAmount": 10}
	game.game_data.player_gold.setValue(1)
	if not assert_test_true(await AbilityManagerAL.activateAbility(source, ability, game), "Unaffordable alternative falls back to payable base cost"):
		return false
	return assert_test_equal(game.game_data.player_gold.getValue(), 2, "Only the base cost and effect are used")

func test_lieutenant_budgets_and_commander_leftovers() -> bool:
	for lieutenant: LieutenantData in game.game_data.lieutenant_datas:
		lieutenant.player_wins = 2
		lieutenant.lieutenant_wins = 1
	game.game_data.get_combat_location(0).base_danger.value = 2
	game.game_data.setOpponentGold()
	var budgets: Array[int] = []
	for lieutenant: LieutenantData in game.game_data.lieutenant_datas:
		budgets.append(lieutenant.gold.getValue())
	if not assert_test_equal(budgets, [4, 2, 2], "Each budget uses its location's danger, not capture counts"):
		return false
	game.game_data.reset_game()
	for reset_lieutenant: LieutenantData in game.game_data.lieutenant_datas:
		if not assert_test_equal(reset_lieutenant.get_turn_budget(), 2, "New games clear capture history"):
			return false
	return assert_test_equal(game.game_data.commander_gold.getValue(), 0, "New games clear the leftmost budget")

func test_lieutenant_activated_gold_cost_uses_own_pool() -> bool:
	var source: CardData = createCardFromName("Inevitable Doom", GameZone.e.LOCATION_2_OPPONENT_CAMP, false)
	source.lieutenant_role = "control"
	var lieutenant: LieutenantData = game.game_data.get_lieutenant_data_by_role("control")
	var ability := ActivatedAbility.new(source, EffectType.Type.ADD_GOLD)
	ability.activation_costs = [{"type": "PayMana", "amount": 1}]
	ability.effect_parameters = {"Amount": 2}
	lieutenant.gold.setValue(0)
	game.game_data.player_gold.setValue(100)
	if not assert_test_false(await AbilityManagerAL.activateAbility(source, ability, game), "Player gold cannot pay a Lieutenant's activation"):
		return false
	lieutenant.gold.setValue(2)
	game.game_data.player_gold.setValue(0)
	if not assert_test_true(await AbilityManagerAL.activateAbility(source, ability, game), "Lieutenant can activate using its own gold"):
		return false
	if not assert_test_equal(lieutenant.gold.getValue(), 3, "Cost and effect both use the Lieutenant pool"):
		return false
	return assert_test_equal(game.game_data.player_gold.getValue(), 0, "Player gold remains untouched")

func test_location_capture_updates_only_own_lieutenant_budget() -> bool:
	var zones: Array[CombatZone] = game.game_view.get_combat_zones()
	var lieutenant: LieutenantData = game.game_data.get_lieutenant_data_by_role("control")
	var location: CombatLocationData = game.game_data.get_combat_location(1)
	var other: CombatLocationData = game.game_data.get_combat_location(0)
	location.reset_accumulated_danger()
	other.reset_accumulated_danger()
	await game._handle_location_captured(zones[1], true)
	game.game_data.setOpponentGold()
	if not assert_test_equal(lieutenant.gold.getValue(), 3, "Player conquest raises the defending Lieutenant's base budget"):
		return false
	await game._handle_location_captured(zones[1], false)
	game.game_data.setOpponentGold()
	if not assert_test_equal(lieutenant.gold.getValue(), 2, "Lieutenant conquest resets accumulated danger and reduces the base budget"):
		return false
	if not assert_test_equal(lieutenant.player_wins, 1, "Player wins are counted"):
		return false
	if not assert_test_equal(lieutenant.lieutenant_wins, 1, "Lieutenant wins are counted"):
		return false
	return assert_test_equal(game.game_data.get_lieutenant_data_by_role("aggro").gold.getValue(), 3, "Other locations continue accumulating danger independently")

func test_player_command_queue_owns_pending_state_and_forwards_settlement() -> bool:
	var source: CardData = createCardFromName("Goblin", GameZone.e.LOCATION_1_PLAYER_CAMP)
	var settled: Array[PlayerCommand] = []
	game.player_command_settled.connect(func(command: PlayerCommand) -> void: settled.append(command))
	var lock: PlayerControlLock.Lock = game.playerControlLock.addLock()
	var command: PlayerCommand = game.submit_player_drop(source, game.game_view.combat_zones[0])
	var snapshot: Array[PlayerCommand] = game.pending_player_commands
	snapshot.clear()
	if not assert_test_equal(game.player_commands.pending_commands(), [command], "Compatibility snapshots must not expose the queue's mutable container"):
		return false
	if not assert_test_true(game.has_pending_player_command(source), "Game facade must query the single queue owner"):
		return false
	game.playerControlLock.removeLock(lock)
	await _wait_for_player_command(command)
	if not assert_test_equal(command.status, PlayerCommand.Status.COMPLETED, "Readiness notifications must wake the extracted owner"):
		return false
	if not assert_test_equal(settled, [command], "Queue must forward completion through the existing Game signal exactly once"):
		return false
	if not assert_test_true(game.pending_player_commands.is_empty(), "Completed commands must leave the owner's pending state"):
		return false
	game.cancel_player_commands()
	game.cancel_player_commands()
	return assert_test_equal(settled, [command], "Stopping an idle queue must not settle completed work again")

func test_player_abilities_share_fifo_and_revalidate_exact_ability() -> bool:
	var source: CardData = createCardFromName("Goblin", GameZone.e.LOCATION_1_PLAYER_CAMP)
	var other: CardData = createCardFromName("Goblin", GameZone.e.LOCATION_2_PLAYER_CAMP)
	var ability := ActivatedAbility.new(source, EffectType.Type.ADD_GOLD)
	ability.effect_parameters = {"Amount": 7}
	source.activated_abilities.append(ability)
	var before: int = game.game_data.player_gold.value
	var lock: PlayerControlLock.Lock = game.playerControlLock.addLock()
	var move: PlayerCommand = game.submit_player_drop(source, game.game_view.combat_zones[0])
	var duplicate: PlayerCommand = game.submit_player_activation(source, ability)
	if not assert_test_equal(duplicate.status, PlayerCommand.Status.REJECTED, "Ability clicks cannot bypass a pending movement on the same card"):
		return false
	var other_ability := ActivatedAbility.new(other, EffectType.Type.ADD_GOLD)
	other_ability.effect_parameters = {"Amount": 9}
	other.activated_abilities.append(other_ability)
	var activation: PlayerCommand = game.submit_player_activation(other, other_ability)
	other.activated_abilities.clear()
	other.activated_abilities.append(ActivatedAbility.new(other, EffectType.Type.ADD_GOLD))
	if not assert_test_equal(game.game_data.player_gold.value, before, "Admission must not activate abilities while busy"):
		return false
	game.playerControlLock.removeLock(lock)
	await _wait_for_player_command(activation)
	if not assert_test_equal(move.status, PlayerCommand.Status.COMPLETED, "Earlier movement must resolve before activation"):
		return false
	if not assert_test_equal(activation.status, PlayerCommand.Status.REJECTED, "A removed ability cannot be replaced implicitly with a new first ability"):
		return false
	var valid: PlayerCommand = game.submit_player_activation(source, ability)
	await _wait_for_player_command(valid)
	if not assert_test_equal(valid.status, PlayerCommand.Status.COMPLETED, "Legal queued ability must execute through the gateway"):
		return false
	if not assert_test_false(game.player_commands.owns_execution(valid, PlayerCommand.ExecutionPermit.new()), "A fabricated permit cannot authorize execution"):
		return false
	return assert_test_equal(game.game_data.player_gold.value, before + 7, "Only the validated exact ability may apply its effect")

func test_player_ui_entry_points_use_command_gateway() -> bool:
	var source: String = FileAccess.get_file_as_string("res://Game/scripts/game.gd")
	var bypass := RegEx.new()
	bypass.compile("\\b(start_combat_for_zone|resolve_combat_for_zone|resolveCombatInZone|onTurnStart|activateAbility|execute_move_card|tryPlayCard|channel_card)\\s*\\(")
	for method: String in ["_on_left_click", "_on_main_action_button_pressed", "tryMoveCard", "tryActivateAbility"]:
		var body: String = source.get_slice("func " + method + "(", 1).get_slice("\nfunc ", 0)
		if not assert_test_false(body.is_empty(), "Expected UI action entry point must exist"):
			return false
		if not assert_test_null(bypass.search(body), "UI entry point " + method + " must not bypass the command executor"):
			return false
	return assert_test_true("player_control.tryMoveCard.connect(submit_player_drop)" in source, "Drop signal must route to the command gateway")

func test_turn_coordinator_preserves_phase_order_and_lock_scope() -> bool:
	var phases: Array[String] = []
	var locked: Array[bool] = []
	game.end_of_combat.connect(func(_card: CardData, _zone: GameZone.e) -> void:
		phases.append("combat")
		locked.append(game.playerControlLock.isLocked()))
	game.end_of_turn.connect(func(_card: CardData) -> void: phases.append("end"))
	game.end_of_turn_cleanup.connect(func() -> void: phases.append("cleanup"))
	game.between_turns.connect(func() -> void: phases.append("between"))
	game.beginning_of_turn.connect(func(_card: CardData) -> void: phases.append("begin"))
	game.opponent_turn_ended.connect(func() -> void:
		phases.append("opponent")
		locked.append(game.playerControlLock.isLocked()))
	var before: int = game.game_data.current_turn.value
	await game.onTurnStart()
	if not assert_test_equal(phases, ["combat", "combat", "combat", "end", "cleanup", "between", "begin", "opponent"], "Extracted coordinators must preserve combat and phase ordering"):
		return false
	if not assert_test_equal(locked, [true, true, true, true], "Turn lock must span all combat completion and opponent phases"):
		return false
	if not assert_test_equal(game.game_data.current_turn.value, before + 1, "Turn coordinator must advance exactly once"):
		return false
	if not assert_test_false(game.playerControlLock.isLocked(), "Turn completion must release every nested lock"):
		return false
	phases.clear()
	await game.onTurnStart(true)
	if not assert_test_equal(phases, ["opponent"], "Opening turn must skip end/combat/reset phases"):
		return false
	return assert_test_equal(game.game_data.current_turn.value, before + 1, "Opening-turn initialization must not increment the turn")

func test_combat_completion_draws_once_before_end_of_combat() -> bool:
	var drawn: CardData = createCardFromName("Goblin", GameZone.e.DECK_PLAYER)
	var second: CardData = createCardFromName("Goblin", GameZone.e.DECK_PLAYER)
	createCardFromName("Goblin", GameZone.e.COMBAT_PLAYER_1)
	createCardFromName("Goblin", GameZone.e.COMBAT_PLAYER_2)
	var observations: Array[bool] = []
	game.end_of_combat.connect(func(_card: CardData, _zone: GameZone.e) -> void:
		observations.append(drawn.current_zone == GameZone.e.HAND_PLAYER))
	await game.resolve_combat_for_zone(GameZone.e.COMBAT_PLAYER_1)
	if not assert_test_equal(drawn.current_zone, GameZone.e.HAND_PLAYER, "A player combat win must draw one card"):
		return false
	if not assert_test_equal(observations, [true], "Combat draw must finish before end-of-combat abilities"):
		return false
	await game.resolve_combat_for_zone(GameZone.e.COMBAT_OPPONENT_1)
	if not assert_test_equal(second.current_zone, GameZone.e.DECK_PLAYER, "Repeated resolution through the opposite-side alias must not draw twice"):
		return false
	await game.resolve_combat_for_zone(GameZone.e.COMBAT_PLAYER_2)
	return assert_test_equal(second.current_zone, GameZone.e.HAND_PLAYER, "A distinct completed location must award its own draw")

func test_combat_draw_is_additional_to_turn_draw() -> bool:
	for index: int in range(6):
		createCardFromName("Goblin", GameZone.e.DECK_PLAYER)
	for index: int in range(3):
		var zone: GameZone.e = GameZone.combat_zone_for(index, true)
		createCardFromName("Goblin", zone)
		await game.resolve_combat_for_zone(zone)
	if not assert_test_equal(game.game_data.get_cards_in_zone(GameZone.e.HAND_PLAYER).size(), 3, "Three fight wins must draw three cards before the turn starts"):
		return false
	var before: int = game.game_data.current_turn.value
	await game.onTurnStart()
	if not assert_test_equal(game.game_data.current_turn.value, before + 1, "Resolved combats must not interrupt the next turn"):
		return false
	if not assert_test_equal(game.game_data.get_cards_in_zone(GameZone.e.HAND_PLAYER).size(), 6, "Three combat-win draws must be additional to the three turn-start draws"):
		return false
	return assert_test_true(game.game_data.get_cards_in_zone(GameZone.e.DECK_PLAYER).is_empty(), "Every draw must use the normal player deck")

func test_combat_draw_uses_draw_event_and_survives_empty_deck() -> bool:
	var observer: CardData = _rest_scenario_creature("Combat Draw Observer", GameZone.e.LOCATION_1_PLAYER_CAMP, true)
	var capture: _CaptureTriggerContextReplacement = _CaptureTriggerContextReplacement.new(observer, {"EventType": EffectType.Type.ADD_GOLD}, {})
	game.runtime.replacements.register_replacement_effect(capture)
	var ability: TriggeredAbility = TriggeredAbility.new(observer, TriggeredAbility.GameEventType.CARD_DRAWN, EffectType.Type.ADD_GOLD)
	ability.exhausts_on_use = false
	observer.triggered_abilities.append(ability)
	ability.register_to_game(game)
	createCardFromName("Goblin", GameZone.e.DECK_PLAYER)
	createCardFromName("Goblin", GameZone.e.COMBAT_PLAYER_1)
	createCardFromName("Goblin", GameZone.e.COMBAT_PLAYER_2)
	await game.resolve_combat_for_zone(GameZone.e.COMBAT_PLAYER_1)
	if not assert_test_true(capture.contexts.size() == 1 and capture.contexts[0].get("cause") == "Combat", "Combat draw must fire ordinary draw triggers with its own cause"):
		return false
	await game.resolve_combat_for_zone(GameZone.e.COMBAT_PLAYER_2)
	game.runtime.replacements.unregister_replacement_effect(capture)
	return assert_test_true(game.game_data.get_combat_location(1).isCombatResolved.value and game.game_data.fight_result(1) == 1 and capture.contexts.size() == 1, "A win with an empty deck must still complete combat without a spurious card-drawn trigger")

func test_combat_flow_resolution_is_idempotent_for_both_sides() -> bool:
	createCardFromName("Goblin", GameZone.e.COMBAT_PLAYER_2)
	var completed: Array[GameZone.e] = []
	game.end_of_combat.connect(func(_card: CardData, zone: GameZone.e) -> void: completed.append(zone))
	await game.start_combat_for_zone(GameZone.e.COMBAT_PLAYER_2)
	var location: CombatLocationData = game.game_data.combatLocationDatas[1]
	if not assert_test_true(location.isCombatStarted, "Combat flow must start the requested location"):
		return false
	await game.resolve_combat_for_zone(GameZone.e.COMBAT_OPPONENT_2)
	await game.resolve_combat_for_zone(GameZone.e.COMBAT_PLAYER_2)
	if not assert_test_equal(completed, [GameZone.e.COMBAT_OPPONENT_2], "Both-side aliases must share one completion flag"):
		return false
	if not assert_test_false(location.isCombatStarted, "Resolved combat must clear its started state"):
		return false
	return assert_test_false(game.playerControlLock.isLocked(), "Repeated resolved-combat entry must not leak a lock")

func test_player_combat_and_turn_actions_wait_and_revalidate() -> bool:
	var location: CombatLocationData = game.game_data.get_combat_location(0)
	var before: int = game.game_data.current_turn.value
	var lock: PlayerControlLock.Lock = game.playerControlLock.addLock()
	var combat: PlayerCommand = game.submit_player_combat(GameZone.e.COMBAT_PLAYER_1)
	var duplicate_combat: PlayerCommand = game.submit_player_combat(GameZone.e.COMBAT_PLAYER_1)
	game._on_main_action_button_pressed()
	var turn: PlayerCommand = game.pending_player_commands.back()
	var duplicate_turn: PlayerCommand = game.submit_player_end_turn()
	await game.get_tree().process_frame
	if not assert_test_equal(combat.status, PlayerCommand.Status.QUEUED, "Combat click must wait behind rules resolution"):
		return false
	if not assert_test_equal(turn.kind, PlayerCommand.Kind.END_TURN, "Main action must submit an end-turn intent"):
		return false
	if not assert_test_equal(game.game_data.current_turn.value, before, "End turn cannot bypass a locked queue"):
		return false
	if not assert_test_equal(duplicate_combat.status, PlayerCommand.Status.REJECTED, "Duplicate combat clicks must not queue multiple starts"):
		return false
	if not assert_test_equal(duplicate_turn.status, PlayerCommand.Status.REJECTED, "Duplicate end-turn clicks must not advance twice"):
		return false
	location.isCombatStarted = true
	game.playerControlLock.removeLock(lock)
	await _wait_for_player_command(turn)
	if not assert_test_equal(combat.status, PlayerCommand.Status.REJECTED, "A stale start must not silently become combat resolution"):
		return false
	if not assert_test_equal(turn.status, PlayerCommand.Status.REJECTED, "Queued end turn must revalidate and reject when combat started while waiting"):
		return false
	return assert_test_equal(game.game_data.current_turn.value, before, "An active combat must prevent queued turn advancement")

func _wait_for_player_command(command: PlayerCommand) -> void:
	for attempt: int in range(100):
		if command.status not in [PlayerCommand.Status.QUEUED, PlayerCommand.Status.EXECUTING]:
			return
		await game.get_tree().create_timer(0.01).timeout

func test_player_commands_wait_then_execute_fifo_with_cost_revalidation() -> bool:
	var first: CardData = createTestCard("First queued creature", 2, 1)
	var second: CardData = createTestCard("Second queued creature", 2, 1)
	setPlayerGold(3)
	var lock: PlayerControlLock.Lock = game.playerControlLock.addLock()
	var one: PlayerCommand = game.submit_player_drop(first, game.game_view.combat_zones[0])
	var two: PlayerCommand = game.submit_player_drop(second, game.game_view.combat_zones[1])
	await game.get_tree().process_frame
	if not assert_test_equal(one.status, PlayerCommand.Status.QUEUED, "A busy game must accept but not execute a drop"):
		return false
	if not assert_test_equal(game.game_data.player_gold.value, 3, "Queued commands must not reserve or spend gold"):
		return false
	game.playerControlLock.removeLock(lock)
	await _wait_for_player_command(two)
	if not assert_test_equal(one.status, PlayerCommand.Status.COMPLETED, "The first affordable command must succeed"):
		return false
	if not assert_test_equal(two.status, PlayerCommand.Status.REJECTED, "The second command must revalidate the remaining gold"):
		return false
	if not assert_test_equal(game.game_data.get_card_zone(first), GameZone.e.LOCATION_1_PLAYER_CAMP, "The first command must use its recorded destination"):
		return false
	return assert_test_equal(game.game_data.get_card_zone(second), GameZone.e.HAND_PLAYER, "Rejected command must leave its card in hand")

func test_player_commands_invalidate_stale_cards_and_shutdown_clears_queue() -> bool:
	var first: CardData = createTestCard("Moving queued card", 0, 1)
	var second: CardData = createTestCard("Controlled queued card", 0, 1)
	var third: CardData = createTestCard("Shutdown queued card", 0, 1)
	var lock: PlayerControlLock.Lock = game.playerControlLock.addLock()
	var one: PlayerCommand = game.submit_player_drop(first, null)
	var duplicate: PlayerCommand = game.submit_player_drop(first, null)
	if not assert_test_equal(duplicate.status, PlayerCommand.Status.REJECTED, "A card can own only one pending command"):
		return false
	await game.execute_move_card(first, GameZone.e.LOCATION_2_PLAYER_CAMP)
	await game.execute_move_card(first, GameZone.e.HAND_PLAYER)
	var two: PlayerCommand = game.submit_player_drop(second, null)
	second.playerControlled = false
	var three: PlayerCommand = game.submit_player_drop(third, null)
	game.interactions.shutdown()
	game.playerControlLock.removeLock(lock)
	await game.get_tree().process_frame
	if not assert_test_equal(one.status, PlayerCommand.Status.REJECTED, "Leaving and reentering the source zone cannot revive an old intent"):
		return false
	if not assert_test_equal(two.status, PlayerCommand.Status.REJECTED, "Control loss invalidates a queued command immediately"):
		return false
	if not assert_test_equal(three.status, PlayerCommand.Status.CANCELLED, "Shutdown must cancel pending work"):
		return false
	return assert_test_true(game.pending_player_commands.is_empty(), "Shutdown must empty the queue")

func test_player_commands_queue_advance_retreat_and_channel() -> bool:
	var advancing: CardData = createCardFromName("Goblin", GameZone.e.LOCATION_1_PLAYER_CAMP)
	var retreating: CardData = createCardFromName("Goblin", GameZone.e.COMBAT_PLAYER_2)
	var channelled: CardData = createCardFromName("Goblin", GameZone.e.HAND_PLAYER)
	var lock: PlayerControlLock.Lock = game.playerControlLock.addLock()
	var advance: PlayerCommand = game.submit_player_drop(advancing, game.game_view.combat_zones[0])
	var retreat: PlayerCommand = game.submit_player_drop(retreating, game.game_view.combat_zones[1].ally_camp)
	var channel: PlayerCommand = game.submit_player_drop(channelled, game.game_view.extra_deck)
	game.playerControlLock.removeLock(lock)
	await _wait_for_player_command(channel)
	for command: PlayerCommand in [advance, retreat, channel]:
		if not assert_test_equal(command.status, PlayerCommand.Status.COMPLETED, "Each supported drop action must use the queue successfully"):
			return false
	if not assert_test_equal(game.game_data.get_card_zone(advancing), GameZone.e.COMBAT_PLAYER_1, "Advance must target the chosen combat zone"):
		return false
	if not assert_test_equal(game.game_data.get_card_zone(retreating), GameZone.e.LOCATION_2_PLAYER_CAMP, "Retreat must target the chosen camp"):
		return false
	if not assert_test_true(game.runtime.player_actions.is_source_available(advancing) and game.runtime.player_actions.is_source_available(retreating), "Queued movement must leave both units available"):
		return false
	return assert_test_equal(game.game_data.get_card_zone(channelled), GameZone.e.UNKNOWN, "Queued channel must remove its card through normal channel rules")

class _SuspendedCancellationEffect extends Effect:
	signal resume_creation

	func create_events(parameters: Dictionary, source: CardData, _game: MatchRuntime) -> Array[GameEventScript]:
		await resume_creation
		return [GameEventScript.new(EffectType.Type.ADD_GOLD, parameters, source)]

class _CancellationEventPair extends Effect:
	func create_events(parameters: Dictionary, source: CardData, _game: MatchRuntime) -> Array[GameEventScript]:
		return [
			GameEventScript.new(EffectType.Type.ADD_GOLD, parameters, source),
			GameEventScript.new(EffectType.Type.ADD_GOLD, parameters, source)
		]

func _run_cancellation_effect(effect: Effect, parameters: Dictionary, results: Array[OperationResult]) -> void:
	results.append(await effect.resolve(parameters, null, game))

func test_shutdown_during_end_turn_stops_turn_advance_and_releases_lock() -> bool:
	for location: CombatLocationData in game.game_data.combatLocationDatas:
		location.isCombatResolved.value = true
	var source: CardData = createCardFromName("Goblin", GameZone.e.LOCATION_1_PLAYER_CAMP)
	source.hasAttackedThisTurn = true
	var before: int = game.game_data.current_turn.value
	var opponent_ends: Array[bool] = []
	game.opponent_turn_ended.connect(func() -> void: opponent_ends.append(true))
	game.between_turns.connect(func() -> void: game.interactions.shutdown(), CONNECT_ONE_SHOT)
	var command: PlayerCommand = game.submit_player_end_turn()
	await _wait_for_player_command(command)
	await game.get_tree().process_frame
	if not assert_test_equal(command.status, PlayerCommand.Status.CANCELLED, "Shutdown must cancel an executing end-turn command"):
		return false
	if not assert_test_equal(game.game_data.current_turn.value, before, "A cancelled phase must not advance the turn"):
		return false
	if not assert_test_true(source.hasAttackedThisTurn, "Cancellation must not reset tracking for a new turn"):
		return false
	if not assert_test_true(opponent_ends.is_empty(), "Cancellation must not start or complete an opponent phase"):
		return false
	return assert_test_false(game.playerControlLock.isLocked(), "Cancelled turn must still release its lock")

func test_shutdown_during_combat_stops_end_turn_and_remaining_locations() -> bool:
	var source: CardData = createCardFromName("Goblin", GameZone.e.LOCATION_1_OPPONENT_CAMP, false)
	var later: CardData = createCardFromName("Goblin", GameZone.e.COMBAT_PLAYER_2)
	var before: int = game.game_data.current_turn.value
	var attacks: Array[CardData] = []
	game.attack_declared.connect(func(card: CardData) -> void:
		attacks.append(card)
		game.interactions.shutdown())
	var command: PlayerCommand = game.submit_player_end_turn()
	await _wait_for_player_command(command)
	await game.get_tree().process_frame
	if not assert_test_equal(command.status, PlayerCommand.Status.CANCELLED, "Shutdown during combat must cancel the outer end-turn"):
		return false
	if not assert_test_equal(attacks, [source], "No later location may attack after shutdown"):
		return false
	if not assert_test_equal(later.current_zone, GameZone.e.COMBAT_PLAYER_2, "Unresolved fighters must not move after shutdown"):
		return false
	if not assert_test_equal(game.game_data.current_turn.value, before, "Cancelled combat must not fall through to turn advancement"):
		return false
	if not assert_test_false(game.game_data.combatLocationDatas[0].isCombatResolved.value, "Interrupted combat must not be marked resolved"):
		return false
	if not assert_test_equal(game.state_based_defer_depth, 0, "Cancellation must balance deferred state checks"):
		return false
	return assert_test_false(game.playerControlLock.isLocked(), "Every nested combat and turn lock must be released")

func test_shutdown_stops_suspended_event_creation_and_fallback() -> bool:
	var before: int = game.game_data.player_gold.value
	var effect := _SuspendedCancellationEffect.new()
	var results: Array[OperationResult] = []
	_run_cancellation_effect(effect, {
		"Amount": 7, "eventOwner": Effect.GameEventScript.Owner.PLAYER,
		"alternativeResolve_effect_type": "AddGold",
		"alternativeResolve_parameters": {"Amount": 9}
	}, results)
	game.interactions.shutdown()
	effect.resume_creation.emit()
	if not assert_test_equal(results.size(), 1, "Suspended resolution must unwind when it resumes"):
		return false
	if not assert_test_equal(results[0].status, OperationResult.Status.CANCELLED, "Shutdown must have a distinct cancellation result"):
		return false
	if not assert_test_true(results[0].events.is_empty(), "Cancelled event construction must not resolve events"):
		return false
	return assert_test_equal(game.game_data.player_gold.value, before, "Neither resumed events nor fallback effects may mutate state")

func test_shutdown_stops_remaining_events_and_queued_continuation() -> bool:
	var before: int = game.game_data.player_gold.value
	game.game_data.player_gold.value_changed.connect(
		func(_new: int, _old: int) -> void: game.interactions.shutdown(), CONNECT_ONE_SHOT)
	var result: OperationResult = await _CancellationEventPair.new().resolve({
		"Amount": 1, "eventOwner": Effect.GameEventScript.Owner.PLAYER,
		"subAbility_mode": "when_success", "subAbility_effect_type": "AddGold",
		"subAbility_parameters": {"Amount": 9}
	}, null, game)
	if not assert_test_equal(result.status, OperationResult.Status.CANCELLED, "Cancellation during an event must propagate to its instruction"):
		return false
	if not assert_test_equal(game.game_data.player_gold.value, before + 1, "Already applied work stays, but later events cannot execute"):
		return false
	if not assert_test_false(game.trigger_queue.has_resolvables(), "Cancelled instructions cannot schedule a continuation"):
		return false
	return assert_test_equal(game.event_batch_depth, 0, "Cancelled events must unwind batch depth")

func test_shutdown_blocks_pending_continuations_and_direct_events() -> bool:
	var before: int = game.game_data.player_gold.value
	game.effect_resolution_depth += 1
	await EffectFactory.execute_effect(EffectType.Type.ADD_GOLD, {
		"Amount": 1, "eventOwner": Effect.GameEventScript.Owner.PLAYER,
		"subAbility_mode": "when_success", "subAbility_effect_type": "AddGold",
		"subAbility_parameters": {"Amount": 9}
	}, null, game)
	game.effect_resolution_depth -= 1
	if not assert_test_true(game.trigger_queue.has_resolvables(), "Test must begin with a queued continuation"):
		return false
	game.interactions.shutdown()
	await game.resolve_queue()
	var event := Effect.GameEventScript.new(EffectType.Type.ADD_GOLD, {
		"Amount": 11, "eventOwner": Effect.GameEventScript.Owner.PLAYER
	}, null)
	await game.event_resolver.resolve(event, game)
	if not assert_test_equal(event.result.status, OperationResult.Status.CANCELLED, "Direct event entry points must reject shutdown work"):
		return false
	return assert_test_equal(game.game_data.player_gold.value, before + 1, "Shutdown blocks queued and newly requested gameplay work")

func test_shutdown_during_queued_continuation_cancels_outer_effect() -> bool:
	var before: int = game.game_data.player_gold.value
	game.game_data.player_gold.value_changed.connect(
		func(new_value: int, _old: int) -> void:
			if new_value == before + 3:
				game.interactions.shutdown())
	var result: OperationResult = await EffectFactory.execute_effect(EffectType.Type.ADD_GOLD, {
		"Amount": 1, "eventOwner": Effect.GameEventScript.Owner.PLAYER,
		"subAbility_mode": "when_success", "subAbility_effect_type": "AddGold",
		"subAbility_parameters": {"Amount": 2}
	}, null, game)
	if not assert_test_equal(result.status, OperationResult.Status.CANCELLED, "Shutdown during queue resolution must cancel the outer effect"):
		return false
	if not assert_test_equal(game.game_data.player_gold.value, before + 3, "Cancellation must preserve already applied mutations"):
		return false
	if not assert_test_equal(game.effect_resolution_depth, 0, "Cancelled queue resolution must unwind effect depth"):
		return false
	if not assert_test_equal(game.event_batch_depth, 0, "Cancelled queue resolution must unwind event depth"):
		return false
	return assert_test_false(game.is_resolving_triggers, "Cancelled queue resolution must release the queue guard")

func _resolve_effect_in_session(_session: InteractionCoordinator.Session, effect: _SuspendedCancellationEffect, results: Array[OperationResult]) -> void:
	_run_cancellation_effect(effect, {
		"Amount": 7, "eventOwner": Effect.GameEventScript.Owner.PLAYER
	}, results)
	await effect.resume_creation

func _run_cancellable_resolution(effect: _SuspendedCancellationEffect, results: Array[OperationResult]) -> void:
	await game.interactions.run(InteractionCoordinator.Kind.ABILITY,
		_resolve_effect_in_session.bind(effect, results))

func test_cancelled_session_cannot_resume_effects_after_unlocking() -> bool:
	var before: int = game.game_data.player_gold.value
	var effect := _SuspendedCancellationEffect.new()
	var results: Array[OperationResult] = []
	_run_cancellable_resolution(effect, results)
	var context := ResolutionContext.new()
	context.bind_interaction(game.interactions)
	var snapshot: ResolutionContext = context.snapshot()
	game.interactions.cancel_current()
	if not assert_test_true(snapshot.is_cancelled(), "Snapshots must retain cancellation after their session is removed"):
		return false
	var fresh: OperationResult = await EffectFactory.execute_effect(EffectType.Type.ADD_GOLD, {
		"Amount": 1, "eventOwner": Effect.GameEventScript.Owner.PLAYER
	}, null, game)
	effect.resume_creation.emit()
	if not assert_test_true(fresh.success, "Cancelling one session must not stop unrelated new operations"):
		return false
	if not assert_test_equal(results[0].status, OperationResult.Status.CANCELLED, "Old suspended work cannot adopt a newly available interaction scope"):
		return false
	return assert_test_equal(game.game_data.player_gold.value, before + 1, "Only the fresh operation may mutate state")

func _complete_managed_interaction(session: InteractionCoordinator.Session, coordinator: InteractionCoordinator, cleanup_observations: Array[bool]) -> bool:
	session.add_cleanup(func() -> void: cleanup_observations.append(coordinator.is_busy()))
	return false

func test_managed_interaction_early_return_cleans_before_unlocking() -> bool:
	var coordinator := InteractionCoordinator.new()
	var observations: Array[bool] = []
	var result: Variant = await coordinator.run(InteractionCoordinator.Kind.CAST,
		_complete_managed_interaction.bind(coordinator, observations))
	if not assert_test_equal(result, false, "Managed runner preserves an operation's early failure"):
		return false
	if not assert_test_equal(observations, [true], "Cleanup must run while input is still restricted"):
		return false
	return assert_test_false(coordinator.is_busy(), "Early returns cannot leak a lock")

func _hold_managed_interaction(session: InteractionCoordinator.Session, events: Array[String]) -> void:
	session.add_cleanup(func() -> void: events.append("cleanup"))
	await session.settled

func _run_held_interaction(coordinator: InteractionCoordinator, events: Array[String], results: Array) -> void:
	results.append(await coordinator.run(InteractionCoordinator.Kind.CAST, _hold_managed_interaction.bind(events)))

func test_managed_interaction_rejects_concurrent_roots_and_closes_once() -> bool:
	var coordinator := InteractionCoordinator.new()
	var events: Array[String] = []
	var results: Array = []
	_run_held_interaction(coordinator, events, results)
	var observations: Array[bool] = []
	var rejected: Variant = await coordinator.run(InteractionCoordinator.Kind.ABILITY,
		_complete_managed_interaction.bind(coordinator, observations))
	if not assert_test_null(rejected, "Unrelated root interactions must be rejected"):
		return false
	if not assert_test_true(observations.is_empty(), "Rejected interactions must not execute side effects"):
		return false
	coordinator.shutdown()
	coordinator.shutdown()
	if not assert_test_equal(events, ["cleanup"], "Repeated close paths must execute cleanup exactly once"):
		return false
	if not assert_test_equal(results, [null], "Cancellation must release the managed caller"):
		return false
	return assert_test_false(coordinator.is_busy(), "Shutdown releases restrictions")

func test_player_interface_reports_any_player_activation_result() -> bool:
	var doom: CardData = createCardFromName("Inevitable Doom", GameZone.e.LOCATION_1_OPPONENT_CAMP, false)
	var victim: CardData = createCardDataForTest("Doom Interface Victim", 4, GameZone.e.LOCATION_1_PLAYER_CAMP)
	var ability: ActivatedAbility = doom.activated_abilities[0]
	var interface_card := Card.new()
	interface_card.cardData = doom
	ability.exhausted = true
	var exhausted_result: bool = await game.tryActivateAbility(interface_card)
	var victim_zone_after_failure: GameZone.e = victim.current_zone
	ability.exhausted = false
	ability.can_be_activated_by_any_player = false
	var ordinary_result: bool = await game.tryActivateAbility(interface_card)
	ability.can_be_activated_by_any_player = true
	var any_player_result: bool = await game.tryActivateAbility(interface_card)
	interface_card.free()
	if not assert_test_false(exhausted_result, "Exhausted activations report failure through the interface"):
		return false
	if not assert_test_equal(victim_zone_after_failure, GameZone.e.LOCATION_1_PLAYER_CAMP, "Failed activation does not pay its cost"):
		return false
	if not assert_test_false(ordinary_result, "Player cannot activate an ordinary opponent ability"):
		return false
	if not assert_test_true(any_player_result, "Any-player permission allows opponent Doom activation"):
		return false
	return assert_test_equal(doom.countdown, 3, "Interface activation applies the high-power alternative")

func test_adventure_opening_fight_precedes_exploration() -> bool:
	AdventureRunAL.start_run()
	var run: AdventureRunState = AdventureRunAL.state
	var offer: Array[AdventureRunState.EventKind] = run.offer.duplicate()
	var starting_phase: AdventureRunState.Phase = run.phase
	var fight_kind: AdventureRunState.FightKind = run.active_fight
	var starting_slot: int = run.active_slot
	game.game_data.player_life.setValue(3)
	var destination: String = game._record_combat_result(true)
	AdventureRunAL.clear_run()
	if not assert_test_equal(starting_phase, AdventureRunState.Phase.IN_COMBAT, "A new run starts in its first fight"):
		return false
	if not assert_test_equal(fight_kind, AdventureRunState.FightKind.NORMAL, "The first fight is normal"):
		return false
	if not assert_test_equal(starting_slot, -1, "The opening fight does not consume an event"):
		return false
	if not assert_test_equal(destination, "res://adventure/adventure_ui.tscn", "Winning the opening fight opens Adventure"):
		return false
	if not assert_test_equal(run.phase, AdventureRunState.Phase.EXPLORING, "Victory enables exploration"):
		return false
	if not assert_test_equal(run.exploration_points, 1, "Opening victory grants a normal fight reward"):
		return false
	if not assert_test_equal(run.boss_meter, 1, "Opening victory advances the boss meter"):
		return false
	return assert_test_equal(run.offer, offer, "Opening victory preserves the choices for exploration")

func test_adventure_opening_defeat_ends_run() -> bool:
	AdventureRunAL.start_run()
	var run: AdventureRunState = AdventureRunAL.state
	game.game_data.player_life.setValue(0)
	var destination: String = game._record_combat_result(false)
	AdventureRunAL.clear_run()
	if not assert_test_equal(destination, "res://adventure/adventure_ui.tscn", "Opening defeat opens the run result screen"):
		return false
	if not assert_test_equal(run.phase, AdventureRunState.Phase.LOST, "Opening defeat ends the run"):
		return false
	return assert_test_equal(run.exploration_points, 0, "Opening defeat gives no reward")

func test_admin_win_fight_reports_adventure_victory_once() -> bool:
	AdventureRunAL.start_run()
	var run: AdventureRunState = AdventureRunAL.state
	var combat := Game.new()
	combat.game_data = GameData.new()
	combat.game_data.player_life.setValue(2)
	var console_scene: PackedScene = load("res://Game/scenes/AdminConsole.tscn")
	var console: AdminConsole = console_scene.instantiate()
	console.game = combat
	test_runner.add_child(console)
	var win_button: Button = console.get_node("WinFight")
	win_button.pressed.emit()
	win_button.pressed.emit()
	var finished: bool = combat.combat_finished
	console.free()
	combat.free()
	AdventureRunAL.clear_run()
	if not assert_test_true(finished, "Admin win ends combat"):
		return false
	if not assert_test_equal(run.phase, AdventureRunState.Phase.EXPLORING, "Admin win continues to exploration"):
		return false
	if not assert_test_equal(run.life, 2, "Admin win preserves remaining life"):
		return false
	if not assert_test_equal(run.exploration_points, 1, "Repeated admin wins award EP only once"):
		return false
	return assert_test_equal(run.boss_meter, 1, "Admin win advances boss pacing normally")

func test_adventure_event_offer_and_destroy() -> bool:
	var run := AdventureRunState.new()
	if not assert_test_equal(run.offer.size(), 3, "Adventure offers exactly three events"):
		return false
	var fight_slot: int = run.offer.find(AdventureRunState.EventKind.FIGHT)
	if not assert_test_true(fight_slot >= 0, "Adventure always offers a fight"):
		return false
	if not assert_test_false(run.destroy_event(fight_slot), "Fight events cannot be destroyed"):
		return false
	var slot: int = 0 if fight_slot != 0 else 1
	var other_slot: int = 3 - fight_slot - slot
	var other: AdventureRunState.EventKind = run.offer[other_slot]
	if not assert_test_true(run.destroy_event(slot), "Non-fight events can be destroyed"):
		return false
	if not assert_test_equal(run.offer[other_slot], other, "Unused offer slots are preserved"):
		return false
	if not assert_test_equal(run.exploration_points, 1, "Destroying an event grants one EP"):
		return false
	return assert_test_equal(run.boss_meter, 1, "Gaining EP raises the boss meter equally")

func test_adventure_normal_fight_handoff_and_life() -> bool:
	var run := AdventureRunState.new()
	AdventureRunAL.state = run
	var slot: int = run.offer.find(AdventureRunState.EventKind.FIGHT)
	if not assert_test_true(run.begin_fight(slot), "A fight begins from its event card"):
		return false
	game.game_data.player_life.setValue(2)
	var destination: String = game._record_combat_result(true)
	AdventureRunAL.clear_run()
	if not assert_test_equal(destination, "res://adventure/adventure_ui.tscn", "Combat returns to Adventure"):
		return false
	if not assert_test_equal(run.phase, AdventureRunState.Phase.EXPLORING, "A normal victory continues the run"):
		return false
	if not assert_test_equal(run.life, 2, "Remaining life is carried across fights"):
		return false
	if not assert_test_equal(run.exploration_points, 1, "A normal victory grants one EP"):
		return false
	if not assert_test_equal(run.boss_meter, 1, "Fight rewards also increase the boss meter"):
		return false
	return assert_test_true(run.offer.has(AdventureRunState.EventKind.FIGHT), "Replacement retains a playable fight")

func test_adventure_defeat_ends_run_without_reward() -> bool:
	var run := AdventureRunState.new()
	run.begin_fight(run.offer.find(AdventureRunState.EventKind.FIGHT))
	if not assert_test_true(run.finish_fight(false, 0), "Combat loss is recorded"):
		return false
	if not assert_test_equal(run.phase, AdventureRunState.Phase.LOST, "Loss ends the run"):
		return false
	if not assert_test_equal(run.exploration_points, 0, "A loss gives no fight reward"):
		return false
	return assert_test_false(run.finish_fight(false, 0), "A result cannot be applied twice")

func test_adventure_boss_threshold_and_six_victories() -> bool:
	var run := AdventureRunState.new()
	run.exploration_points = 30
	run.boss_meter = 10
	if not assert_test_false(run.can_spend_points(1), "Spending EP is locked when a boss is pending"):
		return false
	if not assert_test_true(run.can_spend_points(0), "Free actions remain available when a boss is pending"):
		return false
	for index in range(6):
		run.boss_meter = 10 if index != 1 else 12
		var slot: int = run.offer.find(AdventureRunState.EventKind.FIGHT)
		if not assert_test_true(run.begin_fight(slot), "A pending boss must be entered as a fight"):
			return false
		var expected: AdventureRunState.FightKind = AdventureRunState.FightKind.MID_BOSS if index % 2 == 0 else AdventureRunState.FightKind.ULTIMATE_BOSS
		if not assert_test_equal(run.active_fight, expected, "Bosses alternate starting with a mid boss"):
			return false
		var before_ep: int = run.exploration_points
		if not assert_test_true(run.finish_fight(true, 2), "Boss victory is accepted"):
			return false
		if not assert_test_equal(run.exploration_points, before_ep + 5, "Boss victory grants five EP"):
			return false
		if not assert_test_equal(run.boss_meter, 7 if index == 1 else 5, "Boss reward increases meter before subtracting ten"):
			return false
		if not assert_test_equal(run.bosses_won, index + 1, "Boss victory counts once"):
			return false
		if index < 5 and not assert_test_equal(run.phase, AdventureRunState.Phase.EXPLORING, "Run continues before sixth boss"):
			return false
	return assert_test_equal(run.phase, AdventureRunState.Phase.WON, "Sixth boss victory wins the run")

func test_adventure_offer_replacement_preserves_fight() -> bool:
	var run := AdventureRunState.new()
	for _i in range(30):
		var slot: int = run.offer.find(AdventureRunState.EventKind.FIGHT)
		if not assert_test_true(slot >= 0, "Every offer contains an enterable fight"):
			return false
		if not assert_test_true(run.begin_fight(slot), "An offered fight can start"):
			return false
		if not assert_test_true(run.finish_fight(true, 3), "A fight can finish"):
			return false
		if run.phase == AdventureRunState.Phase.WON:
			break
	return assert_test_true(run.phase == AdventureRunState.Phase.EXPLORING or run.phase == AdventureRunState.Phase.WON, "Repeated fights keep valid run state")

func test_adventure_combat_standalone_result_unchanged() -> bool:
	AdventureRunAL.clear_run()
	return assert_test_equal(game._record_combat_result(true), "res://MainMenu/scenes/MainMenu.tscn", "Standalone combat returns to the main menu")

func test_adventure_spending_and_boss_lock() -> bool:
	var run := AdventureRunState.new()
	run.exploration_points = 4
	run.boss_meter = 9
	if not assert_test_true(run.spend_points(2), "Affordable EP services can be paid"):
		return false
	if not assert_test_equal(run.exploration_points, 2, "Service subtracts its data-provided cost"):
		return false
	if not assert_test_equal(run.boss_meter, 9, "Spending EP does not reduce the boss meter"):
		return false
	run.boss_meter = 10
	if not assert_test_false(run.spend_points(1), "Boss pending blocks EP spending"):
		return false
	return assert_test_equal(run.exploration_points, 2, "Rejected payment does not spend EP")

func test_adventure_early_boss_can_make_meter_negative() -> bool:
	var run := AdventureRunState.new()
	var before: Array[AdventureRunState.EventKind] = run.offer.duplicate()
	if not assert_test_true(run.challenge_boss(), "Boss may be challenged at zero meter"):
		return false
	if not assert_test_equal(run.active_fight, AdventureRunState.FightKind.MID_BOSS, "The first early boss is a mid boss"):
		return false
	if not assert_test_true(run.finish_fight(true, 2), "Early boss victory is accepted"):
		return false
	if not assert_test_equal(run.boss_meter, -5, "Early boss reward and reduction can leave a negative meter"):
		return false
	if not assert_test_equal(run.exploration_points, 5, "Early boss still awards five EP"):
		return false
	if not assert_test_equal(run.offer, before, "Challenging a boss preserves all three offered events"):
		return false
	if not assert_test_true(run.challenge_boss(), "The next boss can be challenged early"):
		return false
	return assert_test_equal(run.active_fight, AdventureRunState.FightKind.ULTIMATE_BOSS, "The next boss alternates to ultimate")

func test_adventure_screen_offers_cards_and_challenge_button() -> bool:
	var run := AdventureRunState.new()
	AdventureRunAL.state = run
	var scene: PackedScene = load("res://adventure/adventure_ui.tscn")
	var screen: Control = scene.instantiate()
	test_runner.add_child(screen)
	var cards: HBoxContainer = screen.get_node("Layout/Offer")
	var boss: Button = screen.get_node("Layout/Boss")
	var count: int = cards.get_child_count()
	var boss_visible: bool = boss.visible
	var boss_label: String = boss.text
	var non_fight_slot: int = 0 if run.offer[0] != AdventureRunState.EventKind.FIGHT else 1
	var card: AdventureEventCard = cards.get_child(non_fight_slot)
	card._held = true
	card._on_hold()
	var service_message: String = screen.get_node("Layout/Message").text
	card.destroy_requested.emit(non_fight_slot)
	var refreshed_count: int = cards.get_child_count()
	var ep: int = run.exploration_points
	screen.free()
	AdventureRunAL.clear_run()
	if not assert_test_equal(count, 3, "Adventure screen renders three event cards"):
		return false
	if not assert_test_true(boss_visible and boss_label.contains("mid"), "Early boss button is visible"):
		return false
	if not assert_test_true(service_message.contains("not available yet"), "Unimplemented services report their status"):
		return false
	if not assert_test_equal(refreshed_count, 3, "Destroying a card refreshes exactly one offer slot"):
		return false
	return assert_test_equal(ep, 1, "The UI destruction action updates run state")

func test_adventure_screen_mouse_hold_and_drag() -> bool:
	var run := AdventureRunState.new()
	AdventureRunAL.state = run
	var scene: PackedScene = load("res://adventure/adventure_ui.tscn")
	var screen: Control = scene.instantiate()
	test_runner.add_child(screen)
	await test_runner.get_tree().process_frame
	var cards: HBoxContainer = screen.get_node("Layout/Offer")
	var service_slot: int = 0 if run.offer[0] != AdventureRunState.EventKind.FIGHT else 1
	var service: Control = cards.get_child(service_slot)
	var start_pos: Vector2 = service.get_global_rect().get_center()
	_adventure_mouse_button(start_pos, true)
	await test_runner.get_tree().create_timer(AdventureEventCard.HOLD_SECONDS + 0.1).timeout
	_adventure_mouse_button(start_pos, false)
	await test_runner.get_tree().process_frame
	var service_message: String = screen.get_node("Layout/Message").text
	_adventure_mouse_button(start_pos, true)
	var drop_pos := Vector2(screen.get_viewport_rect().size.x * 0.9, start_pos.y)
	var screen_drop_pos: Vector2 = screen.get_viewport().get_screen_transform() * drop_pos
	var motion := InputEventMouseMotion.new()
	motion.position = screen_drop_pos
	motion.global_position = screen_drop_pos
	motion.button_mask = MOUSE_BUTTON_MASK_LEFT
	Input.parse_input_event(motion)
	await test_runner.get_tree().process_frame
	_adventure_mouse_button(drop_pos, false)
	await test_runner.get_tree().process_frame
	var points: int = run.exploration_points
	var meter: int = run.boss_meter
	screen.free()
	AdventureRunAL.clear_run()
	if not assert_test_true(service_message.contains("not available yet"), "Holding a service displays its status"):
		return false
	if not assert_test_equal(points, 1, "Dragging a service to the drop zone awards EP"):
		return false
	return assert_test_equal(meter, 1, "Dragging a service also advances the boss meter")

func _adventure_mouse_button(position: Vector2, pressed: bool) -> void:
	var event := InputEventMouseButton.new()
	var screen_position: Vector2 = test_runner.get_viewport().get_screen_transform() * position
	event.position = screen_position
	event.global_position = screen_position
	event.button_index = MOUSE_BUTTON_LEFT
	event.pressed = pressed
	event.button_mask = MOUSE_BUTTON_MASK_LEFT if pressed else 0
	Input.parse_input_event(event)

func test_adventure_combat_restores_shield_and_carries_life() -> bool:
	var run := AdventureRunState.new()
	run.life = 2
	run.begin_fight(run.offer.find(AdventureRunState.EventKind.FIGHT))
	AdventureRunAL.state = run
	var scene: PackedScene = load("res://Game/scenes/game_controller.tscn")
	var next_game: Game = scene.instantiate()
	next_game.doStartGame = false
	test_runner.add_child(next_game)
	var life: int = next_game.game_data.player_life.getValue()
	var shield: int = next_game.game_data.player_shield.getValue()
	next_game.free()
	AdventureRunAL.clear_run()
	if not assert_test_equal(life, 2, "Combat starts with life remaining from the run"):
		return false
	return assert_test_equal(shield, 3, "Shield is restored for each fight")

func test_adventure_combat_result_is_reported_once() -> bool:
	var run := AdventureRunState.new()
	run.begin_fight(run.offer.find(AdventureRunState.EventKind.FIGHT))
	AdventureRunAL.state = run
	var isolated := Game.new()
	isolated.game_data = GameData.new()
	isolated.game_data.player_life.setValue(2)
	isolated._finish_combat(true)
	isolated._finish_combat(true)
	isolated.free()
	AdventureRunAL.clear_run()
	if not assert_test_equal(run.exploration_points, 1, "Repeated combat-end checks award the fight only once"):
		return false
	return assert_test_equal(run.life, 2, "Reported result preserves remaining life")

func test_admin_cast_ignores_conditions_and_costs_and_keeps_controller_role() -> bool:
	var runtime := MatchRuntime.new(_RuntimePresentation.new())
	var template: CardData = CardLoaderAL.parse_card_data(
		"Name:Admin Forced Enemy\nManaCost:8\nTypes:Creature\nPower:2\nToughness:2\n" +
		"CC:$ LocationDanger>=99\n" +
		"AC:$ SacrificePermanent | ValidCard$ Card.YouCtrl+Creature | Count 3")
	if not assert_test_true(template.castingConditions.size() == 1
			and template.additionalCosts.size() == 1,
			"Fixture must carry both a failing condition and an unpayable additional cost"):
		runtime.shutdown()
		return false
	var lieutenant: LieutenantData = runtime.data.get_lieutenant_data_by_role("aggro")
	var lieutenant_index: int = runtime.data.lieutenant_datas.find(lieutenant)
	var lieutenant_camp: GameZone.e = GameZone.camp_zone_for(lieutenant_index, false)
	var lieutenant_combat: GameZone.e = GameZone.combat_zone_for(lieutenant_index, false)
	lieutenant.gold.setValue(0)
	var watcher: CardData = _runtime_creature(runtime, "Admin zone-change watcher",
		GameZone.e.LOCATION_1_PLAYER_CAMP, true)
	var zone_trigger := TriggeredAbility.new(watcher,
		TriggeredAbility.GameEventType.CARD_CHANGED_ZONES, EffectType.Type.ADD_GOLD)
	zone_trigger.effect_parameters = {"Amount": 1}
	zone_trigger.trigger_conditions = {
		TriggeredAbility.TriggerCondition.VALID_CARD: "Card.OppCtrl",
		TriggeredAbility.TriggerCondition.ORIGIN: "Battlefield",
		TriggeredAbility.TriggerCondition.DESTINATION: "Combat",
	}
	watcher.triggered_abilities.append(zone_trigger)
	zone_trigger.register_to_game(runtime)
	var lieutenant_card: CardData = runtime.createCardData(template, lieutenant.hand_zone, false)
	lieutenant_card.lieutenant_role = lieutenant.role
	var changes: Array = []
	runtime.card_changed_zones.connect(func(card: CardData, origin: GameZone.e,
			destination: GameZone.e) -> void:
		if card == lieutenant_card:
			changes.append([origin, destination]))
	var passed: bool = await runtime.casting.play_admin(lieutenant_card,
		lieutenant_combat, false)
	if not assert_test_true(passed
			and lieutenant_card.current_zone == lieutenant_camp
			and lieutenant_card.lieutenant_role == lieutenant.role
			and not lieutenant_card.played_by_general
			and lieutenant.gold.getValue() == 0
			and changes == [[lieutenant.hand_zone, lieutenant_camp]],
			"Admin cast bypasses conditions and costs, keeps its role, and publishes normal entry movement"):
		runtime.shutdown()
		return false
	var player_gold: int = runtime.data.player_gold.getValue()
	if not assert_test_true(await runtime.execute_move_card(lieutenant_card, lieutenant_combat),
			"Admin-created permanent must still use normal battlefield movement"):
		runtime.shutdown()
		return false
	await runtime.resolve_queue()
	if not assert_test_equal(changes, [
			[lieutenant.hand_zone, lieutenant_camp],
			[lieutenant_camp, lieutenant_combat],
		], "Admin-cast cards retain the ordinary zone-change event sequence"):
		runtime.shutdown()
		return false
	if not assert_test_equal(runtime.data.player_gold.getValue(), player_gold + 1,
			"An existing registered zone-change trigger still resolves after the admin cast"):
		runtime.shutdown()
		return false

	runtime.data.encounter_deck_list.general_deck = DeckList.new([template])
	var general_card: CardData = runtime.createCardData(template, GameZone.e.HAND_COMMANDER, false)
	passed = await runtime.casting.play_admin(general_card, GameZone.e.COMBAT_OPPONENT_3, true)
	if not assert_test_true(passed
			and general_card.current_zone == GameZone.e.LOCATION_3_OPPONENT_CAMP
			and general_card.played_by_general
			and general_card.lieutenant_role.is_empty(),
			"Admin General casts use General provenance rather than a Lieutenant role"):
		runtime.shutdown()
		return false
	var budgets: Array[int] = []
	for data: LieutenantData in runtime.data.lieutenant_datas:
		budgets.append(data.gold.getValue())
	passed = assert_test_equal(budgets, [0, 0, 0],
		"Neither admin cast spends gold, including the General's printed cost")
	runtime.shutdown()
	return passed

func test_normal_and_admin_spell_cast_emit_once_and_resolve_registered_trigger() -> bool:
	var runtime := MatchRuntime.new(_RuntimePresentation.new())
	var watcher: CardData = _runtime_creature(runtime, "SpellCast watcher",
		GameZone.e.LOCATION_1_PLAYER_CAMP, true)
	var triggered := TriggeredAbility.new(watcher,
		TriggeredAbility.GameEventType.SPELL_CAST, EffectType.Type.ADD_GOLD)
	triggered.effect_parameters = {"Amount": 1}
	triggered.exhausts_on_use = false
	watcher.triggered_abilities.append(triggered)
	triggered.register_to_game(runtime)
	var events: Array[CardData] = []
	runtime.spell_cast.connect(func(card: CardData) -> void: events.append(card))
	var starting_gold: int = runtime.data.player_gold.getValue()

	var normal_spell: CardData = runtime.createCardData(
		_general_spell_template("Normal SpellCast Event", 0), GameZone.e.HAND_PLAYER, true)
	var normal_played: bool = await runtime.casting.play(
		normal_spell, GameZone.e.LOCATION_1_PLAYER_CAMP, null, false)
	await runtime.resolve_queue()
	var target: CardData = _runtime_creature(runtime, "Automatic admin target",
		GameZone.e.LOCATION_2_OPPONENT_CAMP, false, 3)
	var target_power: int = target.power
	var admin_spell_template: CardData = _general_spell_template("Admin SpellCast Event", 0)
	admin_spell_template.spell_effects = [{
		"effect_type": EffectType.Type.PUMP,
		"effect_parameters": {
			"ValidTargets": "Creature+Card.OppCtrl",
			"PowerBonus": 1,
			"Duration": "Permanent",
		},
	}]
	var admin_spell: CardData = runtime.createCardData(
		admin_spell_template, GameZone.e.HAND_COMMANDER, false)
	var admin_played: bool = await runtime.casting.play_admin(
		admin_spell, GameZone.e.COMBAT_OPPONENT_2, true)
	await runtime.resolve_queue()
	if not assert_test_true(normal_played and admin_played
			and events == [normal_spell, admin_spell]
			and target.power == target_power + 1,
			"Normal and admin spells emit once; admin automatically selects its sole legal target"):
		runtime.shutdown()
		return false
	if not assert_test_equal(runtime.data.player_gold.getValue(), starting_gold + 2,
			"The registered SpellCast TriggeredAbility must resolve once for each successful path"):
		runtime.shutdown()
		return false

	if not assert_test_true(await runtime.execute_move_card(target, GameZone.e.HAND_AGGRO),
			"Remove the sole valid target before testing mandatory-target failure"):
		runtime.shutdown()
		return false
	var no_target_template: CardData = _general_spell_template("Uncastable Admin Spell", 0)
	no_target_template.spell_effects = [{
		"effect_type": EffectType.Type.DEAL_DAMAGE,
		"effect_parameters": {"ValidTargets": "Creature+Card.OppCtrl", "NumDamage": 1},
	}]
	var no_target_spell: CardData = runtime.createCardData(
		no_target_template, GameZone.e.HAND_AGGRO, false)
	var failed: bool = await runtime.casting.play_admin(
		no_target_spell, GameZone.e.COMBAT_OPPONENT_1, false)
	if not assert_test_true(not failed and events.size() == 2
			and no_target_spell.current_zone == GameZone.e.HAND_AGGRO
			and not runtime.interactions.is_busy(),
			"Failed mandatory targeting emits no SpellCast, preserves origin, and releases the cast session"):
		runtime.shutdown()
		return false
	runtime.shutdown()
	return true
