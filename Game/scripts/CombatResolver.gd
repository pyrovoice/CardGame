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
		var combat_zone: GameZone.e = GameZone.combat_zone_for(index, player_side)
		for card: CardData in data.get_cards_in_zone(combat_zone):
			if not card.hasType(CardData.CardType.CREATURE):
				continue
			fighters.append({"card": card, "zone": combat_zone, "revision": card.zone_revision})
			if player_side:
				card.hasAttackedThisTurn = true
	_game.trigger_queue.begin_batch()
	for entry: Dictionary in fighters:
		if _game.is_gameplay_cancelled() or _game.game_data != data \
				or location.reset_revision != reset_revision or location.combat_generation != generation:
			break
		var card: CardData = entry["card"]
		if card.zone_revision != entry["revision"] or data.get_card_zone(card) != entry["zone"]:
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
	await _resolve_combat_step(player_cards, opponent_cards, player_zone, opponent_zone,
		location_index, location, initial_reset_revision, initial_generation,
		on_strikes_start, on_damage_resolved, on_fight_metadata, on_fight_completed)
	_game.trigger_queue.end_batch()
	if not _game.is_gameplay_cancelled():
		await _game.resolve_queue()

func _resolve_combat_step(player_cards: Array[CardData], opponent_cards: Array[CardData],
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
		for card: CardData in player_cards:
			if _game.game_data.get_card_zone(card) == player_zone:
				live_player_cards.append(card)
		for card: CardData in opponent_cards:
			if _game.game_data.get_card_zone(card) == opponent_zone:
				live_opponent_cards.append(card)
	player_cards = live_player_cards
	opponent_cards = live_opponent_cards
	var player_entries: Array[Dictionary] = _assign_columns(player_cards)
	var opponent_entries: Array[Dictionary] = _assign_columns(opponent_cards)
	var columns: int = maxi(_entries_end(player_entries), _entries_end(opponent_entries))
	if columns > 0 and on_strikes_start.is_valid():
		on_strikes_start.call()
	var resolved: Array[CardData] = []
	_game.presentation.begin_combat()
	_game.state_based_defer_depth += 1
	for column: int in range(columns):
		if _game.is_gameplay_cancelled() or location.reset_revision != initial_reset_revision \
				or location.combat_generation != initial_generation:
			break
		var player_entry: Dictionary = _entry_at_column(player_entries, column)
		if not player_entry.is_empty() and player_entry["card"] not in resolved:
			resolved.append(player_entry["card"])
			await _resolve_strike(player_entry["card"], _find_overlapping(player_entry, opponent_entries), true, location_index, initial_reset_revision, initial_generation)
			if _game.is_gameplay_cancelled() or location.reset_revision != initial_reset_revision \
					or location.combat_generation != initial_generation:
				break
		var opponent_entry: Dictionary = _entry_at_column(opponent_entries, column)
		if not opponent_entry.is_empty() and opponent_entry["card"] not in resolved:
			resolved.append(opponent_entry["card"])
			await _resolve_strike(opponent_entry["card"], _find_overlapping(opponent_entry, player_entries), false, location_index, initial_reset_revision, initial_generation)
	# Presentation completion also releases collection state on cancellation.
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
	_game.presentation.begin_movement_batch()
	for entry: Dictionary in combat_context["returns"]:
		if _game.is_gameplay_cancelled() or not _combat_end_is_current(combat_context):
			break
		var card: CardData = entry["card"]
		var frontline: GameZone.e = entry["zone"]
		if card.zone_revision != entry["revision"] or _game.game_data.get_card_zone(card) != frontline:
			continue
		var request := MoveRequest.new(card, GameZone.camp_zone_for_combat(frontline))
		request.origin = frontline
		request.combat_return = on_damage_resolved.is_valid()
		request.combat_end_context = combat_context
		await _game.execute_move_request(request)
	await _game.presentation.finish_movement_batch()
	if _game.is_gameplay_cancelled() or not _combat_end_is_current(combat_context):
		return
	_game.game_data.get_combat_location(GameZone.location_index_of(player_zone)).isCombatStarted = false
	_game.game_data.unlock_combat_positions(GameZone.location_index_of(player_zone))
	if not _game.is_gameplay_cancelled() and _combat_end_is_current(combat_context) \
			and on_fight_completed.is_valid():
		on_fight_completed.call()

func _snapshot_combat_end(index: int) -> Dictionary:
	var context: Dictionary = {
		"zone": GameZone.combat_zone_for(index, true),
		"participants": [], "camp": [], "returns": [],
		"location_index": index,
		"reset_revision": _game.game_data.get_combat_location(index).reset_revision,
		"combat_generation": _game.game_data.get_combat_location(index).combat_generation,
		"fight_results_revision": _game.game_data.fight_results_revision,
	}
	for player_side: bool in [true, false]:
		for card: CardData in _game.game_data.get_cards_in_zone(GameZone.combat_zone_for(index, player_side)):
			context["returns"].append({"card": card, "zone": card.current_zone, "revision": card.zone_revision})
			if card.hasType(CardData.CardType.CREATURE):
				context["participants"].append(card)
		for card: CardData in _game.game_data.get_cards_in_zone(GameZone.camp_zone_for(index, player_side)):
			if card.hasType(CardData.CardType.CREATURE):
				context["camp"].append({
					"card": card, "zone": card.current_zone, "revision": card.zone_revision,
					"location_index": index, "reset_revision": context["reset_revision"],
					"combat_generation": context["combat_generation"],
					"fight_results_revision": context["fight_results_revision"],
				})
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
	var snapshots: Dictionary = {}
	for entry: Dictionary in context["camp"]:
		var card: CardData = entry["card"]
		if card.zone_revision == entry["revision"] and _game.game_data.get_card_zone(card) == entry["zone"]:
			creatures.append(card)
			snapshots[card] = entry
	if not creatures.is_empty():
		var effect: Effect = RestGameEffectScript.new()
		await effect.resolve({"Targets": creatures, "RestSnapshots": snapshots}, null, _game)

func _assign_columns(cards: Array[CardData]) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	var cursor: int = 0
	for card: CardData in cards:
		var width: int = card.get_combat_size()
		var column: int = _game.game_data.get_combat_column(card)
		if column < 0:
			column = cursor
		result.append({"card": card, "start": column, "end": column + width})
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

func get_creatures_in_front(card: CardData) -> Array[CardData]:
	var zone: GameZone.e = _game.game_data.get_card_zone(card)
	if not GameZone.is_combat_zone(zone):
		return []
	var index: int = GameZone.location_index_of(zone)
	var player_side: bool = zone in [GameZone.e.COMBAT_PLAYER_1, GameZone.e.COMBAT_PLAYER_2, GameZone.e.COMBAT_PLAYER_3]
	var own: Array[Dictionary] = _assign_columns(_game.game_data.get_cards_in_zone(zone))
	var opposite: GameZone.e = GameZone.combat_zone_for(index, not player_side)
	var others: Array[Dictionary] = _assign_columns(_game.game_data.get_cards_in_zone(opposite))
	for entry: Dictionary in own:
		if entry["card"] == card:
			return _find_overlapping(entry, others)
	return []

func _combat_revision_is_current(location_index: int, expected_revision: int, expected_generation: int) -> bool:
	if expected_revision < 0 and expected_generation < 0:
		return true
	var location: CombatLocationData = _game.game_data.get_combat_location(location_index)
	return (expected_revision < 0 or location.reset_revision == expected_revision) \
		and (expected_generation < 0 or location.combat_generation == expected_generation)

func _resolve_strike(attacker: CardData, targets: Array[CardData], player_side: bool,
		location_index: int, expected_revision: int, expected_generation: int) -> void:
	if targets.is_empty():
		var defender: CardData = _find_defender(attacker, location_index)
		if not _combat_revision_is_current(location_index, expected_revision, expected_generation):
			return
		if defender:
			await resolve_defender_block(attacker, defender, location_index, player_side, expected_revision, expected_generation)
		else:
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

func _find_defender(attacker: CardData, location_index: int) -> CardData:
	var context: Dictionary = {"attacking_card": attacker, "location_index": location_index}
	for replacement: ReplacementEffect in _game.replacements._replacement_effects:
		if replacement.applies_to(EffectType.Type.CREATURE_ATTACK, context, _game):
			replacement.mark_applied()
			var modified: Dictionary = replacement.apply_modification(context, _game)
			if modified.get("event_was_replaced", false):
				return modified.get("blocking_card")
	return null

func resolve_defender_block(attacker: CardData, defender: CardData, location_index: int = -1,
		player_side: bool = true, expected_revision: int = -1, expected_generation: int = -1) -> void:
	# Legacy callers supply only the fighters. Snapshot the attacking row.
	if location_index < 0:
		var attacker_zone: GameZone.e = _game.game_data.get_card_zone(attacker)
		location_index = GameZone.location_index_of(attacker_zone)
		player_side = attacker_zone in [GameZone.e.COMBAT_PLAYER_1, GameZone.e.COMBAT_PLAYER_2, GameZone.e.COMBAT_PLAYER_3]
	_game.presentation.record_combat_hit(attacker, defender)
	_game.presentation.record_combat_hit(defender, attacker)
	var attacker_damage: int = attacker.power
	var defender_damage: int = defender.power
	_game.event_batch_depth += 1
	var counterstrike: GameEventScript = GameEventScript.new(EffectType.Type.DEAL_DAMAGE, {
		"Targets": [attacker], "NumDamage": defender_damage, "Cause": "Combat"
	}, defender)
	await _game.event_resolver.resolve(counterstrike, _game)
	if not _game.is_gameplay_cancelled() and _combat_revision_is_current(location_index, expected_revision, expected_generation):
		await _resolve_trample(counterstrike, attacker, not player_side, location_index)
		await _game.emit_game_event(TriggeredAbility.GameEventType.STRIKE, defender)
	if not _game.is_gameplay_cancelled() and _combat_revision_is_current(location_index, expected_revision, expected_generation):
		var strike: GameEventScript = GameEventScript.new(EffectType.Type.DEAL_DAMAGE, {
			"Targets": [defender], "NumDamage": attacker_damage, "Cause": "Combat"
		}, attacker)
		await _game.event_resolver.resolve(strike, _game)
		if not _game.is_gameplay_cancelled() and _combat_revision_is_current(location_index, expected_revision, expected_generation):
			await _resolve_trample(strike, defender, player_side, location_index)
			await _game.emit_game_event(TriggeredAbility.GameEventType.STRIKE, attacker)
	_game.event_batch_depth -= 1
	if not _game.is_gameplay_cancelled():
		await _game.resolve_queue()
