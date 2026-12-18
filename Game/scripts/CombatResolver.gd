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

func resolve_zone(
		zone: GameZone.e,
		on_strikes_start: Callable = Callable(),
		on_damage_resolved: Callable = Callable()
) -> void:
	var lock: PlayerControlLock.Lock = _game.playerControlLock.addLock()
	await _resolve_zone(zone, on_strikes_start, on_damage_resolved)
	_game.playerControlLock.removeLock(lock)

func _resolve_zone(
		zone: GameZone.e,
		on_strikes_start: Callable,
		on_damage_resolved: Callable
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
	for card: CardData in player_cards:
		card.hasAttackedThisTurn = true
	for card: CardData in player_cards:
		if location.reset_revision != initial_reset_revision:
			break
		if _game.game_data.get_card_zone(card) != player_zone:
			continue
		await _game.emit_game_event(TriggeredAbility.GameEventType.ATTACK_DECLARED, card)
		if _game.is_gameplay_cancelled():
			return
	for card: CardData in opponent_cards:
		if location.reset_revision != initial_reset_revision:
			break
		if _game.game_data.get_card_zone(card) != opponent_zone:
			continue
		await _game.emit_game_event(TriggeredAbility.GameEventType.ATTACK_DECLARED, card)
		if _game.is_gameplay_cancelled():
			return
	if location.reset_revision == initial_reset_revision:
		await _game.emit_game_event(TriggeredAbility.GameEventType.BEFORE_STRIKE, player_zone)
		if _game.is_gameplay_cancelled():
			return
	var captured_before_strikes: bool = location.reset_revision != initial_reset_revision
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
		if _game.is_gameplay_cancelled():
			break
		var player_entry: Dictionary = _entry_at_column(player_entries, column)
		if not player_entry.is_empty() and player_entry["card"] not in resolved:
			resolved.append(player_entry["card"])
			await _resolve_strike(player_entry["card"], _find_overlapping(player_entry, opponent_entries), true, location_index)
			if _game.is_gameplay_cancelled():
				break
		var opponent_entry: Dictionary = _entry_at_column(opponent_entries, column)
		if not opponent_entry.is_empty() and opponent_entry["card"] not in resolved:
			resolved.append(opponent_entry["card"])
			await _resolve_strike(opponent_entry["card"], _find_overlapping(opponent_entry, player_entries), false, location_index)
	# Presentation completion also releases collection state on cancellation.
	await _game.presentation.finish_combat()
	_game.state_based_defer_depth -= 1
	if _game.is_gameplay_cancelled():
		return
	_game.request_state_based_actions()
	await _game.resolve_queue()
	if _game.is_gameplay_cancelled():
		return
	if on_damage_resolved.is_valid():
		var completed: Variant = await on_damage_resolved.call()
		if completed == false:
			return
	if _game.is_gameplay_cancelled():
		return
	await _rest_camped_creatures(GameZone.location_index_of(player_zone))
	if _game.is_gameplay_cancelled():
		return
	_game.presentation.begin_movement_batch()
	for frontline: GameZone.e in [player_zone, opponent_zone]:
		for card: CardData in _game.game_data.get_cards_in_zone(frontline).duplicate():
			if _game.is_gameplay_cancelled():
				break
			await _game.execute_move_card(card, GameZone.camp_zone_for_combat(frontline))
	await _game.presentation.finish_movement_batch()
	if _game.is_gameplay_cancelled():
		return
	_game.game_data.get_combat_location(GameZone.location_index_of(player_zone)).isCombatStarted = false
	_game.game_data.unlock_combat_positions(GameZone.location_index_of(player_zone))

func _rest_camped_creatures(index: int) -> void:
	if index < 0:
		return
	var creatures: Array[CardData] = []
	for player_side: bool in [true, false]:
		for card: CardData in _game.game_data.get_cards_in_zone(GameZone.camp_zone_for(index, player_side)):
			if card.hasType(CardData.CardType.CREATURE):
				creatures.append(card)
	if not creatures.is_empty():
		var effect: Effect = RestGameEffectScript.new()
		await effect.resolve({"Targets": creatures}, null, _game)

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

func _resolve_strike(attacker: CardData, targets: Array[CardData], player_side: bool, location_index: int) -> void:
	await _game.emit_game_event(TriggeredAbility.GameEventType.STRIKE, attacker)
	if _game.is_gameplay_cancelled():
		return
	if targets.is_empty():
		var defender: CardData = _find_defender(attacker, location_index)
		if defender:
			await resolve_defender_block(attacker, defender, location_index, player_side)
		else:
			_game.presentation.record_combat_hit(attacker, null)
			await _game.event_resolver.resolve(GameEventScript.new(EffectType.Type.DEAL_DAMAGE, {
				"LocationIndex": location_index, "NumDamage": attacker.power,
				"PlayerDamage": player_side, "Cause": "Combat"
			}, attacker), _game)
		return
	var damage: int = attacker.power
	_game.event_batch_depth += 1
	for target: CardData in targets:
		if _game.is_gameplay_cancelled():
			break
		_game.presentation.record_combat_hit(attacker, target)
		var event := GameEventScript.new(EffectType.Type.DEAL_DAMAGE, {
			"Targets": [target], "NumDamage": damage, "Cause": "Combat"
		}, attacker)
		await _game.event_resolver.resolve(event, _game)
		if _game.is_gameplay_cancelled():
			break
		for record: Dictionary in event.result.events:
			if record.get("event_type") != EffectType.Type.DEAL_DAMAGE or record.get("source") != attacker:
				continue
			var data: Dictionary = record.get("data", {})
			var damaged: CardData = data.get("target")
			if damaged and data.get("amount", 0) > 0 and "Corrupted" in damaged.keywords:
				CorruptedKeyword.on_combat_received(damaged, attacker, _game)
		await _resolve_trample(event, target, player_side, location_index)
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

func resolve_defender_block(attacker: CardData, defender: CardData, location_index: int = -1, player_side: bool = true) -> void:
	# Legacy callers supply only the fighters. Snapshot the attacking row
	# before STRIKE triggers can move either card or change its controller.
	if location_index < 0:
		var attacker_zone: GameZone.e = _game.game_data.get_card_zone(attacker)
		location_index = GameZone.location_index_of(attacker_zone)
		player_side = attacker_zone in [GameZone.e.COMBAT_PLAYER_1, GameZone.e.COMBAT_PLAYER_2, GameZone.e.COMBAT_PLAYER_3]
	await _game.emit_game_event(TriggeredAbility.GameEventType.STRIKE, defender)
	if _game.is_gameplay_cancelled():
		return
	_game.presentation.record_combat_hit(attacker, defender)
	_game.presentation.record_combat_hit(defender, attacker)
	var attacker_damage: int = attacker.power
	var defender_damage: int = defender.power
	_game.event_batch_depth += 1
	var counterstrike: GameEventScript = GameEventScript.new(EffectType.Type.DEAL_DAMAGE, {
		"Targets": [attacker], "NumDamage": defender_damage, "Cause": "Combat"
	}, defender)
	await _game.event_resolver.resolve(counterstrike, _game)
	await _resolve_trample(counterstrike, attacker, not player_side, location_index)
	if not _game.is_gameplay_cancelled():
		var strike: GameEventScript = GameEventScript.new(EffectType.Type.DEAL_DAMAGE, {
			"Targets": [defender], "NumDamage": attacker_damage, "Cause": "Combat"
		}, attacker)
		await _game.event_resolver.resolve(strike, _game)
		await _resolve_trample(strike, defender, player_side, location_index)
	_game.event_batch_depth -= 1
	if not _game.is_gameplay_cancelled():
		await _game.resolve_queue()
