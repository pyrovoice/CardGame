extends RefCounted
class_name CombatResolver

const RestGameEffectScript = preload("res://Shared/scripts/Abilities/Effects/RestGameEffect.gd")
const GameEventScript = preload("res://Shared/scripts/Abilities/Events/GameEvent.gd")

var _game_ref: WeakRef
var _game: MatchRuntime:
	get:
		return _game_ref.get_ref() as MatchRuntime

func _init(game: MatchRuntime) -> void:
	_game_ref = weakref(game)

func declare_attackers(zone: GameZone.e) -> void:
	var data: GameData = _game.game_data
	var index: int = GameZone.location_index_of(zone)
	var location: CombatLocationData = data.get_combat_location(index)
	var reset_revision: int = location.reset_revision
	var generation: int = location.combat_generation
	var fighters: Array[Dictionary] = []
	for player_side: bool in [true, false]:
		var columns: Dictionary = data.get_combatants(index, player_side)
		var ordered: Array[CardData] = []
		ordered.assign(columns.keys())
		ordered.sort_custom(func(first: CardData, second: CardData) -> bool:
			return columns[first] < columns[second])
		for card: CardData in ordered:
			if not card.hasType(CardData.CardType.CREATURE):
				continue
			fighters.append({"card": card, "zone": card.current_zone, "revision": card.zone_revision,
				"participation_revision": data.get_participation_revision(card)})
			if player_side:
				card.hasAttackedThisTurn = true
	_game.trigger_queue.begin_batch()
	for entry: Dictionary in fighters:
		if _game.is_gameplay_cancelled() or _game.game_data != data \
				or location.reset_revision != reset_revision or location.combat_generation != generation:
			break
		var card: CardData = entry["card"]
		if card.zone_revision != entry["revision"] or data.get_card_zone(card) != entry["zone"] \
				or data.get_combat_column(card) < 0 \
				or data.get_participation_revision(card) != entry["participation_revision"]:
			continue
		await _game.emit_game_event(TriggeredAbility.GameEventType.ATTACK_DECLARED, card)
	_game.trigger_queue.end_batch()
	if not _game.is_gameplay_cancelled():
		await _game.resolve_queue()
	_close_reset_combat(data, location, index, reset_revision, generation)

func resolve_combat(
		zone: GameZone.e,
		on_strikes_start: Callable = Callable(),
		on_damage_resolved: Callable = Callable(),
		declare_first: bool = false,
		on_fight_metadata: Callable = Callable(),
		on_fight_completed: Callable = Callable()
) -> void:
	var lock: PlayerControlLock.Lock = _game.playerControlLock.addLock()
	var data: GameData = _game.game_data
	var index: int = GameZone.location_index_of(zone)
	var location: CombatLocationData = data.get_combat_location(index)
	var initial_reset_revision: int = location.reset_revision
	var combat_generation: int = location.combat_generation
	await _resolve_combat(zone, on_strikes_start, on_damage_resolved, declare_first,
		on_fight_metadata, on_fight_completed)
	_close_reset_combat(data, location, index, initial_reset_revision, combat_generation)
	_game.playerControlLock.removeLock(lock)

func _close_reset_combat(data: GameData, location: CombatLocationData, index: int,
		reset_revision: int, generation: int) -> void:
	# Capture resets life but does not close the old combat. Do not disturb a
	# newer start (or a replacement GameData/location) while unwinding it.
	if location.reset_revision != reset_revision and _game.game_data == data \
			and data.get_combat_location(index) == location \
			and location.combat_generation == generation:
		if location.isCombatStarted:
			location.combat_available = true
		location.isCombatStarted = false
		if data.is_combat_position_locked(GameZone.combat_zone_for(index, true)) \
				or data.is_combat_position_locked(GameZone.combat_zone_for(index, false)):
			data.unlock_combat_positions(index)

func _resolve_combat(
		zone: GameZone.e,
		on_strikes_start: Callable,
		on_damage_resolved: Callable,
		declare_first: bool,
		on_fight_metadata: Callable,
		on_fight_completed: Callable
) -> void:
	if _game.is_gameplay_cancelled():
		return
	print("🔥 === Resolving Combat in Zone ===")
	var player_zone: GameZone.e
	var opponent_zone: GameZone.e
	if zone >= GameZone.e.COMBAT_PLAYER_1 and zone <= GameZone.e.COMBAT_PLAYER_3:
		player_zone = zone
		opponent_zone = (zone + 3) as GameZone.e
	else:
		opponent_zone = zone
		player_zone = (zone - 3) as GameZone.e
	var player_cards: Array[CardData] = _game.game_data.get_cards_in_zone(player_zone).duplicate()
	var opponent_cards: Array[CardData] = _game.game_data.get_cards_in_zone(opponent_zone).duplicate()
	var participation_revisions: Dictionary = {}
	for card: CardData in player_cards + opponent_cards:
		participation_revisions[card] = [_game.game_data.get_participation_revision(card), card.zone_revision]
	var location_index: int = GameZone.location_index_of(player_zone)
	var location: CombatLocationData = _game.game_data.get_combat_location(location_index)
	var initial_reset_revision: int = location.reset_revision
	var initial_generation: int = location.combat_generation
	# Raw encounters have no first-click declaration step.
	if declare_first or not location.isCombatStarted:
		await declare_attackers(player_zone)
		if _game.is_gameplay_cancelled():
			return
	if location.reset_revision == initial_reset_revision and location.combat_generation == initial_generation:
		await _game.emit_game_event(TriggeredAbility.GameEventType.BEFORE_STRIKE, player_zone)
		if _game.is_gameplay_cancelled():
			return
	# Keep strike, death and post-combat triggers waiting through the combat step.
	_game.trigger_queue.begin_batch()
	await _resolve_combat_step(player_cards, opponent_cards, participation_revisions, player_zone, opponent_zone,
		location_index, location, initial_reset_revision, initial_generation,
		on_strikes_start, on_damage_resolved, on_fight_metadata, on_fight_completed)
	_game.trigger_queue.end_batch()
	if not _game.is_gameplay_cancelled():
		await _game.resolve_queue()

func _resolve_combat_step(player_cards: Array[CardData], opponent_cards: Array[CardData], participation_revisions: Dictionary,
		player_zone: GameZone.e, opponent_zone: GameZone.e, location_index: int,
		location: CombatLocationData, initial_reset_revision: int, initial_generation: int,
		on_strikes_start: Callable, on_damage_resolved: Callable, on_fight_metadata: Callable,
		on_fight_completed: Callable) -> void:
	var captured_before_strikes: bool = location.reset_revision != initial_reset_revision \
		or location.combat_generation != initial_generation
	# Pre-strike triggers can capture the location. Check its revision as well
	# as live rows: a capture replacement may leave a fighter in its row, but
	# that fighter must not strike against the reset location.
	var live_player_cards: Array[CardData] = []
	var live_opponent_cards: Array[CardData] = []
	if not captured_before_strikes:
		for card: CardData in _game.game_data.get_cards_in_zone(player_zone):
			if not participation_revisions.has(card) \
					or [_game.game_data.get_participation_revision(card), card.zone_revision] == participation_revisions[card]:
				live_player_cards.append(card)
		for card: CardData in _game.game_data.get_cards_in_zone(opponent_zone):
			if not participation_revisions.has(card) \
					or [_game.game_data.get_participation_revision(card), card.zone_revision] == participation_revisions[card]:
				live_opponent_cards.append(card)
	player_cards = live_player_cards
	opponent_cards = live_opponent_cards
	var player_entries: Array[Dictionary] = _assign_columns(player_cards)
	var opponent_entries: Array[Dictionary] = _assign_columns(opponent_cards)
	var columns: int = maxi(_entries_end(player_entries), _entries_end(opponent_entries))
	if columns > 0 and on_strikes_start.is_valid():
		on_strikes_start.call()
	var first_strike_eligible: Array[CardData] = []
	for card: CardData in player_cards + opponent_cards:
		if card.has_keyword("First Strike"):
			first_strike_eligible.append(card)
	var first_strike_cards: Array[CardData] = []
	if not first_strike_eligible.is_empty():
		var no_prior_strikes: Array[CardData] = []
		_game.presentation.begin_combat()
		_game.state_based_defer_depth += 1
		first_strike_cards = await _resolve_strike_phase(
			player_entries, opponent_entries, player_zone, location_index,
			initial_reset_revision, initial_generation, true, first_strike_eligible, no_prior_strikes)
		await _game.presentation.finish_combat()
		_game.state_based_defer_depth -= 1
		if _game.is_gameplay_cancelled() or location.reset_revision != initial_reset_revision \
				or location.combat_generation != initial_generation:
			return
		_game.request_state_based_actions()
		await _game.resolution.settle_combat_state_checks()
		if _game.is_gameplay_cancelled() or location.reset_revision != initial_reset_revision \
				or location.combat_generation != initial_generation:
			return
		_game.trigger_queue.end_batch()
		await _game.resolve_queue()
		_game.trigger_queue.begin_batch()
		if _game.is_gameplay_cancelled() or location.reset_revision != initial_reset_revision \
				or location.combat_generation != initial_generation:
			return
		player_cards = _creatures_in_combat_zone(player_zone)
		opponent_cards = _creatures_in_combat_zone(opponent_zone)
		player_entries = _assign_columns(player_cards)
		opponent_entries = _assign_columns(opponent_cards)
	_game.presentation.begin_combat()
	_game.state_based_defer_depth += 1
	await _resolve_strike_phase(
		player_entries, opponent_entries, player_zone, location_index,
		initial_reset_revision, initial_generation, false, first_strike_eligible, first_strike_cards)
	await _game.presentation.finish_combat()
	_game.state_based_defer_depth -= 1
	if _game.is_gameplay_cancelled() or location.reset_revision != initial_reset_revision \
			or location.combat_generation != initial_generation:
		return
	if on_fight_metadata.is_valid():
		var metadata: Dictionary = _snapshot_combat_end(location_index)
		var recorded: Variant = on_fight_metadata.call(metadata)
		if recorded == false:
			return
	_game.request_state_based_actions()
	await _game.resolution.settle_combat_state_checks()
	if _game.is_gameplay_cancelled() or location.reset_revision != initial_reset_revision \
			or location.combat_generation != initial_generation:
		return
	# Freeze both groups together, before the win draw or any rest/return action.
	var combat_context: Dictionary = _snapshot_combat_end(location_index)
	if on_damage_resolved.is_valid():
		var completed: Variant = await on_damage_resolved.call(combat_context)
		if completed == false:
			return
	if _game.is_gameplay_cancelled() or not _combat_end_is_current(combat_context):
		return
	await _rest_camped_creatures(combat_context)
	if _game.is_gameplay_cancelled() or not _combat_end_is_current(combat_context):
		return
	_game.game_data.unlock_combat_positions(GameZone.location_index_of(player_zone))
	if _game.is_gameplay_cancelled() or not _combat_end_is_current(combat_context):
		return
	_game.game_data.get_combat_location(GameZone.location_index_of(player_zone)).isCombatStarted = false
	if not _game.is_gameplay_cancelled() and _combat_end_is_current(combat_context) \
			and on_fight_completed.is_valid():
		on_fight_completed.call()

func _creatures_in_combat_zone(zone: GameZone.e) -> Array[CardData]:
	var creatures: Array[CardData] = []
	for card: CardData in _game.game_data.get_cards_in_zone(zone):
		if card.hasType(CardData.CardType.CREATURE):
			creatures.append(card)
	return creatures

func _resolve_strike_phase(player_entries: Array[Dictionary], opponent_entries: Array[Dictionary],
		player_zone: GameZone.e, location_index: int, expected_revision: int,
		expected_generation: int, first_strike_phase: bool,
		first_strike_eligible: Array[CardData], already_struck: Array[CardData]) -> Array[CardData]:
	var struck: Array[CardData] = []
	var columns: int = maxi(_entries_end(player_entries), _entries_end(opponent_entries))
	for column: int in range(columns):
		if _game.is_gameplay_cancelled() or not _combat_revision_is_current(
				location_index, expected_revision, expected_generation):
			break
		var player_entry: Dictionary = _entry_at_column(player_entries, column)
		if not player_entry.is_empty():
			var player_card: CardData = player_entry["card"]
			if (not first_strike_phase or player_card in first_strike_eligible) \
					and player_card not in already_struck and player_card not in struck \
					and _combat_entry_is_current(player_entry, location_index, true):
				struck.append(player_card)
				await _resolve_strike(player_card, _find_live_overlapping(
					player_entry, opponent_entries, location_index, false),
					true, location_index, expected_revision, expected_generation)
			if _game.is_gameplay_cancelled() or not _combat_revision_is_current(
					location_index, expected_revision, expected_generation):
				break
		var opponent_entry: Dictionary = _entry_at_column(opponent_entries, column)
		if not opponent_entry.is_empty():
			var opponent_card: CardData = opponent_entry["card"]
			if (not first_strike_phase or opponent_card in first_strike_eligible) \
					and opponent_card not in already_struck and opponent_card not in struck \
					and _combat_entry_is_current(opponent_entry, location_index, false):
				struck.append(opponent_card)
				await _resolve_strike(opponent_card,
					_find_live_overlapping(opponent_entry, player_entries, location_index, true), false,
					location_index, expected_revision, expected_generation)
	return struck

func _snapshot_combat_end(index: int) -> Dictionary:
	var context: Dictionary = {
		"zone": GameZone.combat_zone_for(index, true),
		"participants": [], "camp": [],
		"location_index": index,
		"reset_revision": _game.game_data.get_combat_location(index).reset_revision,
		"combat_generation": _game.game_data.get_combat_location(index).combat_generation,
		"fight_results_revision": _game.game_data.fight_results_revision,
	}
	for player_side: bool in [true, false]:
		for card: CardData in _game.game_data.get_cards_in_zone(GameZone.combat_zone_for(index, player_side)):
			if card.hasType(CardData.CardType.CREATURE):
				context["participants"].append(card)
		for card: CardData in _game.game_data.get_cards_in_zone(GameZone.camp_zone_for(index, player_side)):
			if card.hasType(CardData.CardType.CREATURE):
				context["camp"].append(card)
	return context

func _combat_end_is_current(context: Dictionary) -> bool:
	return combat_end_is_current(_game, context)

static func combat_end_is_current(game: MatchRuntime, context: Dictionary) -> bool:
	var location: CombatLocationData = game.game_data.get_combat_location(context["location_index"])
	return game.game_data.fight_results_revision == context["fight_results_revision"] \
		and location.reset_revision == context["reset_revision"] \
		and location.combat_generation == context["combat_generation"]

func _rest_camped_creatures(context: Dictionary) -> void:
	var creatures: Array[CardData] = []
	creatures.assign(context["camp"])
	if not creatures.is_empty():
		var effect: Effect = RestGameEffectScript.new()
		var combat_end_context: Dictionary = {
			"location_index": context["location_index"],
			"reset_revision": context["reset_revision"],
			"combat_generation": context["combat_generation"],
			"fight_results_revision": context["fight_results_revision"],
		}
		await effect.resolve({"Targets": creatures, "CombatEndContext": combat_end_context}, null, _game)

func _assign_columns(cards: Array[CardData]) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	var cursor: int = 0
	for card: CardData in cards:
		var width: int = card.get_combat_size()
		var column: int = _game.game_data.get_combat_column(card)
		if column < 0:
			column = cursor
		result.append({"card": card, "start": column, "end": column + width,
			"participation_revision": _game.game_data.get_participation_revision(card),
			"zone_revision": card.zone_revision})
		cursor = maxi(cursor, column + width)
	return result

static func _entries_end(entries: Array[Dictionary]) -> int:
	var end: int = 0
	for entry: Dictionary in entries:
		end = maxi(end, entry["end"])
	return end

static func _entry_at_column(entries: Array[Dictionary], column: int) -> Dictionary:
	for entry: Dictionary in entries:
		if entry["start"] <= column and column < entry["end"]:
			return entry
	return {}

static func _find_overlapping(entry: Dictionary, others: Array[Dictionary]) -> Array[CardData]:
	var result: Array[CardData] = []
	for other: Dictionary in others:
		if entry["start"] < other["end"] and other["start"] < entry["end"]:
			result.append(other["card"])
	return result

func _combat_entry_is_current(entry: Dictionary, index: int, player_side: bool) -> bool:
	var card: CardData = entry["card"]
	return _game.game_data.get_combatants(index, player_side).has(card) \
		and _game.game_data.get_participation_revision(card) == entry["participation_revision"] \
		and card.zone_revision == entry["zone_revision"]

func _find_live_overlapping(entry: Dictionary, others: Array[Dictionary],
		index: int, player_side: bool) -> Array[CardData]:
	var result: Array[CardData] = []
	for other: Dictionary in others:
		if _combat_entry_is_current(other, index, player_side) \
				and entry["start"] < other["end"] and other["start"] < entry["end"]:
			result.append(other["card"])
	return result

func get_creatures_in_front(card: CardData, source_view: SourceCardView = null) -> Array[CardData]:
	var use_source_view: bool = source_view != null and source_view.is_for(card)
	var zone: GameZone.e = _game.game_data.get_card_zone(card)
	if use_source_view:
		zone = source_view.zone
	if not GameZone.is_in_play(zone):
		return []
	var historical_source: bool = use_source_view and not source_view.is_live
	if historical_source:
		if not source_view.was_combatant or source_view.combat_column < 0:
			return []
	elif _game.game_data.get_combat_column(card) < 0:
		return []
	var index: int = GameZone.location_index_of(zone)
	var player_side: bool = GameZone.is_player_zone(zone)
	var source_entry: Dictionary = {}
	if historical_source:
		source_entry = {
			"card": card,
			"start": source_view.combat_column,
			"end": source_view.combat_column + source_view.combat_size,
		}
	else:
		var own_zone: GameZone.e = GameZone.combat_zone_for(index, player_side)
		var own: Array[Dictionary] = _assign_columns(_game.game_data.get_cards_in_zone(own_zone))
		for entry: Dictionary in own:
			if entry["card"] == card:
				source_entry = entry
				break
	if source_entry.is_empty():
		return []
	var opposite: GameZone.e = GameZone.combat_zone_for(index, not player_side)
	var others: Array[Dictionary] = _assign_columns(_game.game_data.get_cards_in_zone(opposite))
	return _find_overlapping(source_entry, others)

func _combat_revision_is_current(location_index: int, expected_revision: int, expected_generation: int) -> bool:
	if expected_revision < 0 and expected_generation < 0:
		return true
	var location: CombatLocationData = _game.game_data.get_combat_location(location_index)
	return (expected_revision < 0 or location.reset_revision == expected_revision) \
		and (expected_generation < 0 or location.combat_generation == expected_generation)

func _resolve_strike(attacker: CardData, targets: Array[CardData], player_side: bool,
		location_index: int, expected_revision: int, expected_generation: int) -> void:
	if targets.is_empty():
		if not _combat_revision_is_current(location_index, expected_revision, expected_generation):
			return
		_game.presentation.record_combat_hit(attacker, null)
		await _game.event_resolver.resolve(GameEventScript.new(EffectType.Type.DEAL_DAMAGE, {
			"LocationIndex": location_index, "NumDamage": attacker.power,
			"PlayerDamage": player_side, "Cause": "Combat"
		}, attacker), _game)
		if not _game.is_gameplay_cancelled() and _combat_revision_is_current(location_index, expected_revision, expected_generation):
			await _game.emit_game_event(TriggeredAbility.GameEventType.STRIKE, attacker)
		return
	var damage: int = attacker.power
	_game.event_batch_depth += 1
	for target: CardData in targets:
		if _game.is_gameplay_cancelled() or not _combat_revision_is_current(location_index, expected_revision, expected_generation):
			break
		_game.presentation.record_combat_hit(attacker, target)
		var event := GameEventScript.new(EffectType.Type.DEAL_DAMAGE, {
			"Targets": [target], "NumDamage": damage, "Cause": "Combat"
		}, attacker)
		await _game.event_resolver.resolve(event, _game)
		if _game.is_gameplay_cancelled() or not _combat_revision_is_current(location_index, expected_revision, expected_generation):
			break
		for record: Dictionary in event.result.events:
			if record.get("event_type") != EffectType.Type.DEAL_DAMAGE or record.get("source") != attacker:
				continue
			var data: Dictionary = record.get("data", {})
			var damaged: CardData = data.get("target")
			if damaged and data.get("amount", 0) > 0 and "Corrupted" in damaged.keywords:
				CorruptedKeyword.on_combat_received(damaged, attacker, _game)
		await _resolve_trample(event, target, player_side, location_index)
	if not _game.is_gameplay_cancelled() and _combat_revision_is_current(location_index, expected_revision, expected_generation):
		await _game.emit_game_event(TriggeredAbility.GameEventType.STRIKE, attacker)
	_game.event_batch_depth -= 1
	if not _game.is_gameplay_cancelled():
		await _game.resolve_queue()

func _resolve_trample(event: GameEventScript, blocker: CardData, player_side: bool, location_index: int) -> void:
	if _game.is_gameplay_cancelled() or event.result.status != OperationResult.Status.COMPLETED:
		return
	if not event.source or "Trample" not in event.source.keywords:
		return
	for record: Dictionary in event.result.events:
		if record.get("event_type") != EffectType.Type.DEAL_DAMAGE or not record.get("success", false):
			continue
		var data: Dictionary = record.get("data", {})
		# Results can contain other damage events. Only this strike's own hit
		# on its intended blocker can overflow, never a redirect or follow-up.
		if data.get("damage_event_id") != event.get_instance_id() \
				or data.get("target") != blocker or not data.get("combat_damage", false):
			continue
		var amount: int = data.get("amount", 0)
		var remaining_life: int = data["remaining_life_before_damage"]
		var excess: int = amount - remaining_life
		if amount > 0 and excess > 0 and location_index >= 0:
			await _game.event_resolver.resolve(GameEventScript.new(EffectType.Type.DEAL_DAMAGE, {
				"LocationIndex": location_index, "NumDamage": excess,
				"PlayerDamage": player_side, "Cause": "Combat"
			}, event.source), _game)
		return
