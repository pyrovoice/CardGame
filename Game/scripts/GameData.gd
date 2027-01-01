extends RefCounted
class_name GameData

const CardHistoryScript = preload("res://Shared/scripts/CardHistory.gd")

## GameData - Single Source of Truth for All Game State
## 
## This class maintains all game state as pure data:
## - Player stats (Soulfire, gold, etc.) using SignalInt for UI reactivity
## - Card locations and positions (CardData instances)
## - Combat zone tracking
## - Can be serialized/deserialized for save/load and undo

# Player stats using SignalInt
var player_life: SignalInt # Soulfire; the name is retained for existing game-state contracts.
var player_shield: SignalInt
var player_points: SignalInt
var player_gold: SignalInt
signal resetting
## Pure snapshots of controller-owned wrappers; only the lingering controller executes them.
var scheduled_effects: Array[Dictionary] = []
var commander_gold: SignalInt  # Legacy alias for the leftmost Lieutenant's budget.
var channeling_remaining: SignalInt
var combatLocationDatas: Array[CombatLocationData] = []
# Game state using SignalInt
var current_turn: SignalInt
var _fight_results: Dictionary = {}
var _fight_result_history: Dictionary = {}
var fight_results_revision: int = 0
signal fight_wins_changed
signal cast_cost_discounts_changed
var next_cast_cost_discounts: Array[Dictionary] = []
var _next_cast_cost_discount_id: int = 1
var _cards_with_cost_reductions: Array[CardData] = []

func add_card_cost_reduction(card: CardData, amount: int, duration: String) -> void:
	if card not in _cards_with_cost_reductions:
		_cards_with_cost_reductions.append(card)
	card.add_cost_reduction(amount, duration)
	cast_cost_discounts_changed.emit()

func add_card_cost_increase(card: CardData, amount: int, duration: String) -> void:
	if card not in _cards_with_cost_reductions:
		_cards_with_cost_reductions.append(card)
	card.add_cost_increase(amount, duration)
	cast_cost_discounts_changed.emit()

func clear_card_cost_reductions(duration: String) -> void:
	var changed: bool = false
	for card: CardData in _cards_with_cost_reductions.duplicate():
		var ids: Array[int] = card.cost_reduction_ids(duration)
		card.remove_cost_reductions(ids)
		changed = changed or not ids.is_empty()
		if card.cost_reductions.is_empty():
			_cards_with_cost_reductions.erase(card)
	if changed:
		cast_cost_discounts_changed.emit()

func consume_card_cost_reductions(card: CardData, ids: Array[int]) -> void:
	card.remove_cost_reductions(ids)
	if card.cost_reductions.is_empty():
		_cards_with_cost_reductions.erase(card)
	if not ids.is_empty():
		cast_cost_discounts_changed.emit()

## One result per combat generation; fight_result exposes the latest at a location.
func record_fight_result(index: int, player_damage: int, opponent_damage: int, generation: int = -1) -> bool:
	if index < 0 or index >= combatLocationDatas.size():
		return false
	if generation < 0:
		generation = combatLocationDatas[index].combat_generation
	var history: Array = _fight_result_history.get(index, [])
	for entry: Dictionary in history:
		if entry["generation"] == generation:
			return false
	var result: int = 1 if player_damage > opponent_damage else (-1 if opponent_damage > player_damage else 0)
	history.append({"generation": generation, "result": result})
	_fight_result_history[index] = history
	_fight_results[index] = result
	if result != 0:
		fight_wins_changed.emit()
	return true

func fight_result(index: int) -> int:
	return int(_fight_results.get(index, 0))

func has_fight_result(index: int) -> bool:
	return _fight_results.has(index)

func fights_won_this_turn(player_side: bool) -> int:
	var winner: int = 1 if player_side else -1
	var count: int = 0
	for history: Array in _fight_result_history.values():
		for entry: Dictionary in history:
			if entry["result"] == winner:
				count += 1
	return count

func add_next_cast_cost_discount(controller_is_player: bool, valid_cards: String, amount: int) -> int:
	if amount <= 0 or not CardFilter.is_valid(valid_cards):
		push_error("GameData: invalid next-cast cost discount")
		return -1
	var discount_id: int = _next_cast_cost_discount_id
	_next_cast_cost_discount_id += 1
	next_cast_cost_discounts.append({
		"id": discount_id,
		"controller_is_player": controller_is_player,
		"valid_cards": valid_cards,
		"amount": amount,
	})
	cast_cost_discounts_changed.emit()
	return discount_id

func get_next_cast_cost_discounts(card: CardData) -> Array[Dictionary]:
	var matching: Array[Dictionary] = []
	if not card:
		return matching
	var candidates: Array[CardData] = [card]
	for discount: Dictionary in next_cast_cost_discounts:
		if bool(discount.get("controller_is_player", false)) != card.playerControlled:
			continue
		var filter: CardFilter.Compiled = CardFilter.compile(str(discount.get("valid_cards", "")))
		if filter and filter.select(candidates, card, null,
				{"controller_is_player": card.playerControlled}).has(card):
			matching.append(discount.duplicate(true))
	return matching

func consume_next_cast_cost_discounts(discount_ids: Array[int]) -> void:
	var changed: bool = false
	for discount_id: int in discount_ids:
		for index: int in range(next_cast_cost_discounts.size()):
			if int(next_cast_cost_discounts[index].get("id", -1)) == discount_id:
				next_cast_cost_discounts.remove_at(index)
				changed = true
				break
	if changed:
		cast_cost_discounts_changed.emit()

func clear_next_cast_cost_discounts() -> void:
	if next_cast_cost_discounts.is_empty():
		return
	next_cast_cost_discounts.clear()
	cast_cost_discounts_changed.emit()

func discard_fight_result(index: int, revision: int, generation: int = -1) -> void:
	if revision != fight_results_revision or not _fight_result_history.has(index):
		return
	var history: Array = _fight_result_history[index]
	for position: int in range(history.size() - 1, -1, -1):
		var entry: Dictionary = history[position]
		if generation >= 0 and entry["generation"] != generation:
			continue
		history.remove_at(position)
		if history.is_empty():
			_fight_result_history.erase(index)
			_fight_results.erase(index)
		else:
			_fight_results[index] = history.back()["result"]
		if entry["result"] != 0:
			fight_wins_changed.emit()
		return

func _reset_fight_results(notify: bool = true) -> bool:
	var had_wins: bool = fights_won_this_turn(true) > 0 or fights_won_this_turn(false) > 0
	_fight_results.clear()
	_fight_result_history.clear()
	fight_results_revision += 1
	if had_wins and notify:
		fight_wins_changed.emit()
	return had_wins

# Deck configurations
var playerDeckList: DeckList
var opponentDeckList: DeckList
var encounter_deck_list: EncounterDeckList  # Aggro/Control/Combo Lieutenant decks + Commander deck
var lieutenant_datas: Array[LieutenantData] = []

# === CARD TRACKING (Data Model) ===
# Unified zone tracking - all zones use the same pattern (PRIVATE: use get_cards_in_zone())
var _cards_by_zone: Dictionary = {}  # GameZone.e -> Array[CardData]
var _extra_deck_slots: Array[ExtraDeckSlot] = []
var _pending_extra_deck_casts: Dictionary[CardData, bool] = {}
var _compartment_cards: Dictionary[CardData, Array] = {}
var _compartment_sources: Dictionary[CardData, CardData] = {}
var _tracked_exile_cards: Dictionary[CardData, Array] = {}
var _tracked_exile_sources: Dictionary[CardData, CardData] = {}
var _combat_columns: Dictionary[CardData, int] = {}
var _participation_revisions: Dictionary[CardData, int] = {}
var card_history: CardHistoryScript = CardHistoryScript.new()
var _battlefield_signatures: Dictionary[CardData, Array] = {}
var _battlefield_callbacks: Dictionary[CardData, Callable] = {}
var _locked_combat_zones: Array[GameZone.e] = []
var _combat_deployment_ends: Dictionary = {}
signal combat_positions_changed(zone: GameZone.e)
signal battlefield_characteristics_changed(index: int)
signal zone_card_changed(zone: GameZone.e, card: CardData, added: bool, deferred_draw: bool)
signal compartments_changed
signal game_reset
signal player_resources_lost(amount: int)

func add_extra_deck_slot(slot: ExtraDeckSlot) -> void:
	if slot and not _extra_deck_slots.has(slot):
		_extra_deck_slots.append(slot)

func get_extra_deck_slots() -> Array[ExtraDeckSlot]:
	return _extra_deck_slots.duplicate()

func set_extra_deck_cast_pending(card: CardData, pending: bool) -> void:
	if pending:
		_pending_extra_deck_casts[card] = true
	else:
		_pending_extra_deck_casts.erase(card)

func is_pending_extra_deck_cast(card: CardData) -> bool:
	return _pending_extra_deck_casts.has(card) \
		and get_card_zone(card) == GameZone.e.EXTRA_DECK_PLAYER

func extra_deck_slot_for_template(template: CardData) -> ExtraDeckSlot:
	for slot: ExtraDeckSlot in _extra_deck_slots:
		if slot.template == template:
			return slot
	return null

func _battlefield_signature(card: CardData) -> Array:
	return [card.playerControlled, card.hasType(CardData.CardType.CREATURE),
		card.get_combat_size(), card.has_keyword("Elusive")]

func _observe_battlefield_card(card: CardData) -> void:
	_battlefield_signatures[card] = _battlefield_signature(card)
	var callback: Callable = _on_battlefield_card_changed.bind(weakref(card))
	_battlefield_callbacks[card] = callback
	if not card.dirty_data.is_connected(callback):
		card.dirty_data.connect(callback)
	if not card.command_state_changed.is_connected(callback):
		card.command_state_changed.connect(callback)

func _unobserve_battlefield_card(card: CardData) -> void:
	if not _battlefield_callbacks.has(card):
		return
	var callback: Callable = _battlefield_callbacks[card]
	if card.dirty_data.is_connected(callback):
		card.dirty_data.disconnect(callback)
	if card.command_state_changed.is_connected(callback):
		card.command_state_changed.disconnect(callback)
	_battlefield_signatures.erase(card)
	_battlefield_callbacks.erase(card)

func _on_battlefield_card_changed(reference: WeakRef) -> void:
	var card: CardData = reference.get_ref() as CardData
	if not card or not _battlefield_signatures.has(card):
		return
	var signature: Array = _battlefield_signature(card)
	if signature != _battlefield_signatures[card]:
		_battlefield_signatures[card] = signature
		battlefield_characteristics_changed.emit(GameZone.location_index_of(card.current_zone))

func lock_combat_positions(index: int) -> void:
	var player_zone: GameZone.e = GameZone.combat_zone_for(index, true)
	var opponent_zone: GameZone.e = GameZone.combat_zone_for(index, false)
	if player_zone not in _locked_combat_zones and opponent_zone not in _locked_combat_zones \
			and not _combat_deployment_ends.has(index):
		# Preserve the preview's possible extent even if deployment effects
		# remove earlier fighters, leaving legitimate gaps in the locked row.
		_combat_deployment_ends[index] = _opponent_preview_extent(index)
	for player_side: bool in [true, false]:
		var zone: GameZone.e = GameZone.combat_zone_for(index, player_side)
		if zone in _locked_combat_zones:
			continue
		var column: int = 0
		for card: CardData in get_cards_in_zone(zone):
			if not _combat_columns.has(card):
				_combat_columns[card] = column
			column = maxi(column, _combat_columns[card] + card.get_combat_size())
		_locked_combat_zones.append(zone)

func unlock_combat_positions(index: int) -> void:
	# Finish both mutations before notifying observers: a notification may
	# synchronously start a new combat and lock both rows again.
	for player_side: bool in [true, false]:
		var zone: GameZone.e = GameZone.combat_zone_for(index, player_side)
		for card: CardData in get_cards_in_zone(zone):
			_combat_columns.erase(card)
			_participation_revisions[card] = get_participation_revision(card) + 1
		_locked_combat_zones.erase(zone)
	_combat_deployment_ends.erase(index)
	for player_side: bool in [true, false]:
		var zone: GameZone.e = GameZone.combat_zone_for(index, player_side)
		combat_positions_changed.emit(zone)

## Abort declaration without discarding precombat assignments or effect moves.
## The combat controller publishes the position notifications after the phase changes.
func release_combat_positions_for_retry(index: int) -> void:
	for player_side: bool in [true, false]:
		_locked_combat_zones.erase(GameZone.combat_zone_for(index, player_side))
	_combat_deployment_ends.erase(index)

func get_combat_column(card: CardData) -> int:
	return _combat_columns.get(card, -1)

func get_participation_revision(card: CardData) -> int:
	return _participation_revisions.get(card, 0)

## Combat membership is independent of the physical battlefield array.
func get_combatants(index: int, player_side: bool) -> Dictionary:
	var result: Dictionary = {}
	var zone: GameZone.e = GameZone.battlefield_zone_for(index, player_side)
	if zone == GameZone.e.UNKNOWN:
		return result
	for card: CardData in get_cards_in_zone(zone):
		if _combat_columns.has(card):
			result[card] = _combat_columns[card]
	return result

func set_combatant_column(card: CardData, column: int) -> bool:
	if not is_instance_valid(card) or column < 0 or not card.hasType(CardData.CardType.CREATURE):
		return false
	var physical: GameZone.e = get_card_zone(card)
	var index: int = GameZone.location_index_of(physical)
	if index < 0 or physical != GameZone.battlefield_zone_for(index, GameZone.is_player_zone(physical)):
		return false
	var row: GameZone.e = GameZone.combat_zone_for(index, GameZone.is_player_zone(physical))
	if not is_combat_column_free(card, row, column):
		return false
	if not _combat_columns.has(card):
		_participation_revisions[card] = get_participation_revision(card) + 1
	_combat_columns[card] = column
	combat_positions_changed.emit(row)
	return true

func remove_combatant(card: CardData) -> bool:
	if not _combat_columns.has(card):
		return false
	var physical: GameZone.e = get_card_zone(card)
	_combat_columns.erase(card)
	_participation_revisions[card] = get_participation_revision(card) + 1
	var index: int = GameZone.location_index_of(physical)
	if index >= 0:
		combat_positions_changed.emit(GameZone.combat_zone_for(index, GameZone.is_player_zone(physical)))
	return true

func commit_combatants(index: int, players: Dictionary, opponents: Dictionary) -> void:
	for side: bool in [true, false]:
		for card: CardData in get_combatants(index, side):
			_combat_columns.erase(card)
			_participation_revisions[card] = get_participation_revision(card) + 1
	for card: CardData in players:
		_combat_columns[card] = players[card]
		_participation_revisions[card] = get_participation_revision(card) + 1
	for card: CardData in opponents:
		_combat_columns[card] = opponents[card]
		_participation_revisions[card] = get_participation_revision(card) + 1

func _on_combat_location_reset(index: int) -> void:
	unlock_combat_positions(index)

func is_combat_position_locked(zone: GameZone.e) -> bool:
	return zone in _locked_combat_zones

## Include legacy, unassigned rows in the same sequential layout used by combat.
func combat_row_columns(zone: GameZone.e) -> Dictionary:
	var columns: Dictionary = {}
	var cursor: int = 0
	for card: CardData in get_cards_in_zone(zone):
		var column: int = _combat_columns.get(card, cursor)
		columns[card] = column
		cursor = maxi(cursor, column + card.get_combat_size())
	return columns

func is_combat_column_free(card: CardData, zone: GameZone.e, column: int) -> bool:
	if not GameZone.is_combat_zone(zone) or column < 0:
		return false
	var columns: Dictionary = combat_row_columns(zone)
	for other: CardData in get_cards_in_zone(zone):
		if other == card:
			continue
		var start: int = columns[other]
		if column < start + other.get_combat_size() and start < column + card.get_combat_size():
			return false
	return true

## Freeze the declared preview extent before start notifications can mutate it.
func reserve_combat_deployment_columns(index: int, columns: Dictionary) -> void:
	var end: int = 0
	for fighter: CardData in columns:
		end = maxi(end, int(columns[fighter]) + fighter.get_combat_size())
	_combat_deployment_ends[index] = end

## Upper bound for an explicit placement, including the opponent camp preview.
func _combat_column_limit(card: CardData, zone: GameZone.e) -> int:
	var index: int = GameZone.location_index_of(zone)
	var end: int = maxi(_opponent_preview_extent(index), _combat_deployment_ends.get(index, 0))
	for side: bool in [true, false]:
		var row: Dictionary = combat_row_columns(GameZone.combat_zone_for(index, side))
		for other: CardData in row:
			if other != card:
				end = maxi(end, row[other] + other.get_combat_size())
	return end

func _opponent_preview_extent(index: int) -> int:
	var end: int = 0
	for zone: GameZone.e in [GameZone.combat_zone_for(index, false), GameZone.camp_zone_for(index, false)]:
		for fighter: CardData in get_cards_in_zone(zone):
			if fighter.hasType(CardData.CardType.CREATURE):
				end += fighter.get_combat_size()
	return end

## Freeze the current implicit layout before adding an explicitly positioned fighter.
func materialize_combat_row(zone: GameZone.e) -> void:
	var columns: Dictionary = combat_row_columns(zone)
	for card: CardData in columns:
		_combat_columns[card] = columns[card]

func get_available_combat_columns(card: CardData, zone: GameZone.e) -> Array[int]:
	var result: Array[int] = []
	if not is_combat_position_locked(zone):
		return result
	var end: int = _combat_column_limit(card, zone)
	var occupants: Array[CardData] = get_cards_in_zone(zone)
	for other: CardData in occupants:
		if other != card:
			end = maxi(end, _combat_columns[other] + other.get_combat_size())
	var width: int = card.get_combat_size()
	for column: int in range(end + 1):
		var available: bool = true
		for other: CardData in occupants:
			if other == card:
				continue
			var start: int = _combat_columns[other]
			if column < start + other.get_combat_size() and start < column + width:
				available = false
				break
		if available:
			result.append(column)
	return result

func exchange_combat_columns(first: CardData, second: CardData) -> void:
	if not _combat_columns.has(first) or not _combat_columns.has(second):
		return
	var left: CardData = first if _combat_columns[first] < _combat_columns[second] else second
	var right: CardData = second if left == first else first
	var left_column: int = _combat_columns[left]
	var right_column: int = _combat_columns[right]
	var width_difference: int = right.get_combat_size() - left.get_combat_size()
	# Swapping differently sized spans moves the intervening spans, preserving gaps.
	var zone: GameZone.e = GameZone.combat_zone_for(
		GameZone.location_index_of(first.current_zone), GameZone.is_player_zone(first.current_zone))
	for card: CardData in get_cards_in_zone(zone):
		if card != left and card != right and _combat_columns[card] > left_column and _combat_columns[card] < right_column:
			_combat_columns[card] += width_difference
	_combat_columns[right] = left_column
	_combat_columns[left] = right_column + width_difference
	combat_positions_changed.emit(zone)

func _init():
	# Initialize SignalInt values
	player_life = SignalInt.new(3)
	player_shield = SignalInt.new(3)
	player_points = SignalInt.new(0)
	player_gold = SignalInt.new(3)  # Starting gold
	channeling_remaining = SignalInt.new(3)  # Channeling uses per turn
	current_turn = SignalInt.new(1)
	for index: int in range(3):
		var location := CombatLocationData.new()
		location.location_reset.connect(_on_combat_location_reset.bind(index))
		combatLocationDatas.append(location)
	
	# Initialize empty deck lists (will be populated in game.gd)
	playerDeckList = DeckList.new([])
	opponentDeckList = DeckList.new([])
	encounter_deck_list = EncounterDeckList.new()
	lieutenant_datas = [
		LieutenantData.new("aggro", GameZone.e.DECK_AGGRO, GameZone.e.HAND_AGGRO),
		LieutenantData.new("control", GameZone.e.DECK_CONTROL, GameZone.e.HAND_CONTROL),
		LieutenantData.new("combo", GameZone.e.DECK_COMBO, GameZone.e.HAND_COMBO),
	]
	commander_gold = lieutenant_datas[0].gold
	
	# Initialize all zone arrays
	for zone in GameZone.e.values():
		if zone != GameZone.e.UNKNOWN and not GameZone.is_camp_zone(zone) and not GameZone.is_combat_zone(zone):
			var zone_cards: Array[CardData] = []
			_cards_by_zone[zone] = zone_cards

func damage_player(amount: float):
	"""Apply damage to the player, shield absorbs damage first"""
	var previous_shield: int = player_shield.value
	var previous_life: int = player_life.value
	var remaining_damage = amount
	
	# Shield absorbs damage first
	if player_shield.value > 0:
		var shield_damage = min(player_shield.value, remaining_damage)
		player_shield.value -= shield_damage
		remaining_damage -= shield_damage
	
	# Remaining damage goes to Soulfire.
	if remaining_damage > 0:
		player_life.value -= remaining_damage
	var lost: int = maxi(0, previous_shield - player_shield.value) + maxi(0, previous_life - player_life.value)
	if lost > 0:
		player_resources_lost.emit(lost)

func add_player_points(amount: int):
	"""Add points to the player's score"""
	player_points.value += amount

func add_gold(amount: int):
	"""Add gold to the player's resources"""
	player_gold.value += amount

func spend_gold(amount: int, card_data: CardData) -> bool:
	"""Spend gold from the appropriate pool for this card if enough is available, returns true if successful"""
	var gold = get_gold_pool(card_data)
	if amount == 0:
		return true
	if gold.getValue() >= amount:
		gold.setValue(gold.getValue() - amount)
		return true
	return false

func has_gold(amount: int, card_data: CardData) -> bool:
	"""Check if the appropriate pool for this card has enough gold"""
	return amount == 0 or get_gold_pool(card_data).getValue() >= amount

func get_gold_pool(card_data: CardData) -> SignalInt:
	"""Resolve the player's or owning Lieutenant's gold pool."""
	if card_data.playerControlled:
		return player_gold
	var lieutenant = get_lieutenant_data_by_role(card_data.lieutenant_role)
	if lieutenant:
		return lieutenant.gold
	push_warning("Opponent card '%s' has no Lieutenant role; using the leftmost budget" % card_data.cardName)
	return lieutenant_datas[0].gold

func start_new_turn():
	"""Start a new turn and reset channeling uses"""
	_reset_fight_results()
	clear_next_cast_cost_discounts()
	for location: CombatLocationData in combatLocationDatas:
		location.reset_turn_damage()
		location.reset_location_shields()
		location.combat_reward_charges = 1
	current_turn.value += 1
	# Reset channeling uses
	channeling_remaining.value = 3

func is_player_defeated() -> bool:
	"""Check if the player has been defeated"""
	return player_life.value <= 0

func get_game_state() -> Dictionary:
	"""Get the current game state as a dictionary"""
	return {
		"player_life": player_life.value,
		"player_shield": player_shield.value,
		"player_points": player_points.value,
		"player_gold": player_gold.value,
		"scheduled_effects": _serialize_scheduled_value(scheduled_effects),
		"current_turn": current_turn.value,
		"fight_results": _fight_results.duplicate(),
		"fight_result_history": _fight_result_history.duplicate(true),
		"combat_locations": _serialize_combat_locations(),
		"lieutenants": _serialize_lieutenants()
	}

func reset_game():
	"""Reset the game to initial state"""
	resetting.emit()
	card_history.clear()
	clear_card_cost_reductions("EndOfTurn")
	clear_card_cost_reductions("UntilPlayed")
	var had_fight_wins: bool = _reset_fight_results(false)
	player_life.value = 3
	player_shield.value = 3
	player_points.value = 0
	player_gold.value = 3
	scheduled_effects.clear()
	commander_gold.value = 0
	current_turn.value = 1
	
	# Reset both sides' location life without replacing reactive bindings.
	for c: CombatLocationData in combatLocationDatas:
		c.reset_life()
		c.reset_turn_damage()
		c.reset_location_shields()
		c.combat_reward_charges = 1
		c.clear_lingering()
		c.base_danger.value = 0
		c.accumulated_danger.value = 0
	clear_next_cast_cost_discounts()
	_next_cast_cost_discount_id = 1
	reset_combat_resolution_flags()
	
	# New combat: reset each Lieutenant's since-last-conquest refill counter
	for lieutenant in lieutenant_datas:
		lieutenant.reset_since_last_conquest()
		lieutenant.player_wins = 0
		lieutenant.lieutenant_wins = 0
	clear_all_compartments()
	clear_all_tracked_exiles()
	if had_fight_wins:
		fight_wins_changed.emit()
	game_reset.emit()

func reset_combat_resolution_flags():
	"""Reset all combat resolution flags at start of turn"""
	for index: int in range(combatLocationDatas.size()):
		unlock_combat_positions(index)
		var c: CombatLocationData = combatLocationDatas[index]
		c.combat_available = true
		c.isCombatStarted = false
		c.isCombatResolved.setValue(false)

func get_lieutenant_data(zone: GameZone.e) -> LieutenantData:
	for lieutenant in lieutenant_datas:
		if lieutenant.deck_zone == zone:
			return lieutenant
	return null

func get_lieutenant_data_by_role(role: String) -> LieutenantData:
	for lieutenant in lieutenant_datas:
		if lieutenant.role == role:
			return lieutenant
	return null

func setOpponentGold() -> void:
	"""Calculate each Lieutenant's budget from its location's danger, then advance danger."""
	for index: int in range(combatLocationDatas.size()):
		var location: CombatLocationData = combatLocationDatas[index]
		if index < lieutenant_datas.size():
			var lieutenant: LieutenantData = lieutenant_datas[index]
			var budget: int = lieutenant.get_turn_budget(location.get_total_danger())
			lieutenant.gold.setValue(budget)
		# The budget above uses this turn's starting danger; danger rises immediately after.
		location.increase_accumulated_danger()
	for index: int in range(combatLocationDatas.size(), lieutenant_datas.size()):
		var lieutenant: LieutenantData = lieutenant_datas[index]
		var budget: int = LieutenantData.BASE_BUDGET
		lieutenant.gold.setValue(budget)

func debug_player_resources():
	"""Debug function to print current player resources"""
	print("=== PLAYER RESOURCES ===")
	print("Soulfire: ", player_life.value)
	print("Shield: ", player_shield.value)
	print("Gold: ", player_gold.value)
	print("Points: ", player_points.value)
	print("Turn: ", current_turn.value)
	print("========================")

func get_combat_location(index: int) -> CombatLocationData:
	if index < 0 or index >= combatLocationDatas.size():
		push_error("GameData: invalid combat location index " + str(index))
		return null
	return combatLocationDatas[index]

## Sum effective creature power by controller, regardless of which side holds the card.
func get_location_strength(location_index: int, player_controlled: bool) -> int:
	if location_index < 0 or location_index >= combatLocationDatas.size():
		push_error("GameData: invalid combat location index " + str(location_index))
		return 0
	var strength: int = 0
	for zone: GameZone.e in GameZone.zones_at_location(location_index):
		for card: CardData in get_cards_in_zone(zone):
			if card.playerControlled == player_controlled and card.hasType(CardData.CardType.CREATURE):
				strength += card.power
	return strength

# === CARD DATA MODEL METHODS ===

## Get all cards currently in play (Camp + combat)
func get_cards_in_play() -> Array[CardData]:
	var result: Array[CardData] = []
	for index: int in range(combatLocationDatas.size()):
		for player_side: bool in [true, false]:
			result.append_array(get_cards_in_zone(GameZone.battlefield_zone_for(index, player_side)))
	return result

## Get cards controlled by player
func get_player_controlled_cards() -> Array[CardData]:
	return get_cards_in_play().filter(func(c): return c.playerControlled)

## Get cards controlled by opponent
func get_opponent_controlled_cards() -> Array[CardData]:
	return get_cards_in_play().filter(func(c): return not c.playerControlled)

## Get cards owned by player (regardless of control)
func get_player_owned_cards() -> Array[CardData]:
	return get_cards_in_play().filter(func(c): return c.playerOwned)

## Get cards owned by opponent (regardless of control)
func get_opponent_owned_cards() -> Array[CardData]:
	return get_cards_in_play().filter(func(c): return not c.playerOwned)

func validate_card_destination(card_data: CardData, zone: GameZone.e) -> bool:
	if GameZone.is_combat_zone(zone) and not card_data.hasType(CardData.CardType.CREATURE):
		push_warning("Cannot place non-creature %s in combat" % card_data.cardName)
		return false
	return true

## Add a card to a specific zone
func add_card_to_zone(card_data: CardData, zone: GameZone.e, index: int = -1, deferred_draw: bool = false,
		compartment_source: CardData = null) -> int:
	if not card_data:
		push_error("GameData.add_card_to_zone: card_data is null")
		return -1
	if not validate_card_destination(card_data, zone):
		return -1
	if GameZone.is_camp_zone(zone) or GameZone.is_combat_zone(zone):
		zone = GameZone.battlefield_zone_for(GameZone.location_index_of(zone), GameZone.is_player_zone(zone))
	if not _cards_by_zone.has(zone):
		push_error("GameData.add_card_to_zone: Cannot add to UNKNOWN or invalid zone")
		return -1
	return _commit_card_to_zone(card_data, zone, index, -1, deferred_draw, compartment_source)

## Shared add/move commit path; callers validate destination and selected column first.
func _commit_card_to_zone(card_data: CardData, zone: GameZone.e, index: int, combat_column: int, deferred_draw: bool,
		compartment_source: CardData = null, entry_effects: Array[TemporaryEffect] = []) -> int:
	if not validate_card_destination(card_data, zone):
		return -1
	if compartment_source and (compartment_source == card_data \
			or not GameZone.is_in_play(get_card_zone(compartment_source)) \
			or zone not in [GameZone.e.GRAVEYARD_PLAYER, GameZone.e.GRAVEYARD_OPPONENT]):
		push_error("GameData: compartment cards require another in-play source and a graveyard destination")
		return -1
	var from_zone: GameZone.e = card_data.current_zone
	if from_zone != GameZone.e.UNKNOWN \
			and (not _cards_by_zone.has(from_zone) or not _cards_by_zone[from_zone].has(card_data)):
		return -1
	if from_zone == zone:
		_cards_by_zone[zone].erase(card_data)
		if index >= 0 and index < _cards_by_zone[zone].size():
			_cards_by_zone[zone].insert(index, card_data)
		else:
			_cards_by_zone[zone].append(card_data)
		if combat_column >= 0 and get_combat_column(card_data) != combat_column:
			if not _combat_columns.has(card_data):
				_participation_revisions[card_data] = get_participation_revision(card_data) + 1
			_combat_columns[card_data] = combat_column
			combat_positions_changed.emit(GameZone.combat_zone_for(
				GameZone.location_index_of(zone), GameZone.is_player_zone(zone)))
		return _cards_by_zone[zone].find(card_data)
	# Remove from previous zone if exists
	if from_zone != GameZone.e.UNKNOWN:
		var removalSuccess: bool = _detach_card_from_zone(card_data, zone)
		if !removalSuccess:
			return -1
	for effect: TemporaryEffect in entry_effects:
		card_data.add_temporary_effect(effect)
	# Add to zone array
	# Insert at specified index or append to end
	if combat_column >= 0:
		_combat_columns[card_data] = combat_column
		_participation_revisions[card_data] = get_participation_revision(card_data) + 1
	var result: int
	if compartment_source:
		index = -1
	elif zone in [GameZone.e.GRAVEYARD_PLAYER, GameZone.e.GRAVEYARD_OPPONENT]:
		for position: int in range(_cards_by_zone[zone].size()):
			if _compartment_sources.has(_cards_by_zone[zone][position]):
				if index < 0 or index > position:
					index = position
				break
	if index >= 0 and index < _cards_by_zone[zone].size():
		_cards_by_zone[zone].insert(index, card_data)
		result = index
	else:
		_cards_by_zone[zone].append(card_data)
		result = _cards_by_zone[zone].size()
	# Controller/location observers may query membership synchronously.
	card_data.current_zone = zone
	if GameZone.is_battlefield_zone(zone) and card_data.current_zone == zone \
			and _cards_by_zone[zone].has(card_data):
		_observe_battlefield_card(card_data)
	if compartment_source:
		_track_compartment_card(card_data, compartment_source)
	# Publish only the real transition, after membership and placement are committed.
	if from_zone != zone:
		card_data.zone_changed.emit(from_zone, zone)
	zone_card_changed.emit(zone, card_data, true, deferred_draw)
	return result

## Remove a card from its current zone. The legacy destination hint is retained
## for call compatibility; this operation always commits a real removal to UNKNOWN.
@warning_ignore("unused_parameter")
func remove_card_from_zone(card_data: CardData, destination: GameZone.e = GameZone.e.UNKNOWN) -> bool:
	if not card_data:
		return false
	var from_zone: GameZone.e = card_data.current_zone
	if from_zone == GameZone.e.UNKNOWN or not _cards_by_zone.has(from_zone) \
			or not _cards_by_zone[from_zone].has(card_data):
		return false
	if not _detach_card_from_zone(card_data, GameZone.e.UNKNOWN):
		return false
	card_data.zone_changed.emit(from_zone, GameZone.e.UNKNOWN)
	return true

## Internal detachment preserves membership notifications without publishing a
## transient UNKNOWN transition during a move.
func _detach_card_from_zone(card_data: CardData, destination: GameZone.e) -> bool:
	if not card_data:
		return false
	
	var zone: GameZone.e = card_data.current_zone
	if zone == GameZone.e.UNKNOWN:
		return false
	if not _cards_by_zone.has(zone) or not _cards_by_zone[zone].has(card_data):
		return false
	if not card_history.capture_zone(card_data, zone, _combat_columns.has(card_data),
			GameZone.is_in_play(zone) and not GameZone.is_in_play(destination),
			get_combat_column(card_data)):
		push_error("GameData: failed to capture card history before removal")
		return false

	# Remove from zone array
	if GameZone.is_battlefield_zone(zone):
		_unobserve_battlefield_card(card_data)
	_cards_by_zone[zone].erase(card_data)
	_combat_columns.erase(card_data)
	_participation_revisions.erase(card_data)
	_untrack_compartment_card(card_data)
	untrack_exiled_card(card_data)
	
	# Clear card's zone tracking
	card_data.current_zone = GameZone.e.UNKNOWN
	zone_card_changed.emit(zone, card_data, false, false)
	return true

## Move a card from one zone to another
func move_card(card_data: CardData, to_zone: GameZone.e, index: int = -1, combat_column: int = -1,
		deferred_draw: bool = false, compartment_source: CardData = null,
		entry_effects: Array[TemporaryEffect] = []) -> int:
	if not card_data:
		push_error("GameData.move_card: card_data is null")
		return -1
	if not validate_card_destination(card_data, to_zone):
		return -1
	if GameZone.is_camp_zone(to_zone) or GameZone.is_combat_zone(to_zone):
		to_zone = GameZone.battlefield_zone_for(GameZone.location_index_of(to_zone), GameZone.is_player_zone(to_zone))
	if not _cards_by_zone.has(to_zone):
		push_error("GameData.move_card: Cannot move to UNKNOWN or invalid zone")
		return -1
	var row: GameZone.e = GameZone.combat_zone_for(GameZone.location_index_of(to_zone), GameZone.is_player_zone(to_zone))
	if combat_column >= 0 and (not is_combat_column_free(card_data, row, combat_column) \
			or combat_column > _combat_column_limit(card_data, row)):
		push_warning("GameData.move_card: selected combat column is no longer available")
		return -1
	if card_data.current_zone == GameZone.e.UNKNOWN:
		return -1
	return _commit_card_to_zone(card_data, to_zone, index, combat_column, deferred_draw,
		compartment_source, entry_effects)

## Completely destroy a card - remove from all tracking
func destroy_card(card_data: CardData) -> bool:
	"""Remove a card entirely from the game (for channeling, exile, etc.)
	
	Args:
		card_data: The card to destroy
	
	Returns:
		bool: True if card was successfully destroyed
	"""
	if not card_data:
		return false
	
	# Remove from current zone
	var success = remove_card_from_zone(card_data)
	if not success:
		push_warning("destroy_card: Failed to remove card from zone: ", card_data.cardName)
		return false
	
	# Card is now removed from all zone tracking
	card_data.current_zone = GameZone.e.UNKNOWN
	return true

## Get the zone a card is currently in (with verification)
func get_card_zone(card_data: CardData) -> GameZone.e:
	if not card_data:
		return GameZone.e.UNKNOWN
	
	var claimed_zone = card_data.current_zone
	
	# Verify card is actually in the claimed zone
	if claimed_zone != GameZone.e.UNKNOWN:
		if _cards_by_zone.has(claimed_zone) and _cards_by_zone[claimed_zone].has(card_data):
			return claimed_zone
		
		# Card claims a zone but isn't actually there - data corruption!
		push_warning("GameData.get_card_zone: Card '%s' claims zone %s but isn't in that zone array. Searching all zones..." % [card_data.cardName, GameZone.get_as_string(claimed_zone)])
	
	# Card doesn't know its zone or verification failed - search all zones
	var actual_zone = _find_card_in_zones(card_data)
	if actual_zone != GameZone.e.UNKNOWN:
		push_warning("GameData.get_card_zone: Card '%s' found in zone %s. Updating card's zone tracking." % [card_data.cardName, GameZone.get_as_string(actual_zone)])
		card_data.current_zone = actual_zone
		return actual_zone
	return GameZone.e.UNKNOWN

func card_matches_zone_selector(card: CardData, zone: GameZone.e, selector: GameZone.e) -> bool:
	if zone == selector:
		return true
	if not card or not (GameZone.is_camp_zone(selector) or GameZone.is_combat_zone(selector)):
		return false
	var physical: GameZone.e = GameZone.battlefield_zone_for(
		GameZone.location_index_of(selector), GameZone.is_player_zone(selector))
	if zone != physical:
		return false
	if get_card_zone(card) == zone:
		return _combat_columns.has(card) == GameZone.is_combat_zone(selector)
	var snapshot: LastKnownInformation = card_history.last_in_zone(card, zone)
	return snapshot != null and snapshot.was_combatant == GameZone.is_combat_zone(selector)

## Search all zones to find a card (slow - only called when verification fails)
func _find_card_in_zones(card_data: CardData) -> GameZone.e:
	for zone in _cards_by_zone:
		if _cards_by_zone[zone].has(card_data):
			return zone
	return GameZone.e.UNKNOWN

## Get array index of card in its combat or Camp zone (returns -1 if not in play)
func get_card_combat_index(card_data: CardData) -> int:
	var zone = get_card_zone(card_data)
	if not GameZone.is_battlefield_zone(zone):
		return -1
	if _combat_columns.has(card_data):
		var cards: Array[CardData] = []
		cards.assign(get_combatants(GameZone.location_index_of(zone), GameZone.is_player_zone(zone)).keys())
		cards.sort_custom(func(a: CardData, b: CardData) -> bool:
			return _combat_columns[a] < _combat_columns[b])
		return cards.find(card_data)
	return get_cards_in_zone(zone).find(card_data)

## Get a snapshot of the card order in a specific zone.
func get_cards_in_zone(zone: GameZone.e) -> Array[CardData]:
	if GameZone.is_camp_zone(zone) or GameZone.is_combat_zone(zone):
		var result: Array[CardData] = []
		var physical: GameZone.e = GameZone.battlefield_zone_for(
			GameZone.location_index_of(zone), GameZone.is_player_zone(zone))
		for card: CardData in _cards_by_zone.get(physical, []):
			if _combat_columns.has(card) == GameZone.is_combat_zone(zone):
				result.append(card)
		return result
	if not _cards_by_zone.has(zone):
		return []
	if zone == GameZone.e.EXTRA_DECK_PLAYER:
		var cards: Array[CardData] = []
		for card: CardData in _cards_by_zone[zone]:
			if not _pending_extra_deck_casts.has(card):
				cards.append(card)
		return cards
	return (_cards_by_zone[zone] as Array[CardData]).duplicate()

func shuffle_deck(zone: GameZone.e) -> void:
	if not GameZone.is_deck_zone(zone) or not _cards_by_zone.has(zone):
		push_error("GameData.shuffle_deck: invalid deck zone")
		return
	_cards_by_zone[zone].shuffle()

func get_visible_cards_in_zone(zone: GameZone.e) -> Array[CardData]:
	var result: Array[CardData] = []
	for card: CardData in get_cards_in_zone(zone):
		if not _compartment_sources.has(card):
			result.append(card)
	return result

func get_cards_for_effect(zone: GameZone.e, source: CardData, general_controller: Variant = null,
		source_zones: Variant = null) -> Array[CardData]:
	var result: Array[CardData] = get_cards_in_zone(zone)
	if (not source and not general_controller is bool) \
			or zone not in [GameZone.e.GRAVEYARD_PLAYER, GameZone.e.GRAVEYARD_OPPONENT]:
		return result
	var source_context: Dictionary
	if source:
		if source_zones != null and not source_zones is Array:
			push_error("GameData: invalid effect source zones")
			return []
		var permitted_zones: Array = source_zones if source_zones != null \
			else GameZone.parse_trigger_zones("Battlefield")
		source_context = SourceCardView.resolve_zone_context(source, self, permitted_zones)
		if source_context.is_empty():
			push_warning("GameData: effect source is unavailable; tracked graveyard cards are excluded")
			return result
	for tracker: CardData in _tracked_exile_cards:
		if not GameZone.is_in_play(get_card_zone(tracker)) \
				or (source_context["controller"] if source else general_controller) != tracker.playerControlled:
			continue
		var contributes: bool = false
		for modifier: Dictionary in tracker.zone_query_modifiers:
			if modifier.get("Zone", "") == "Graveyard.Controller" \
					and modifier.get("Add", "") == "TrackedExile" \
					and modifier.get("Scope", "") == "SameControllerAtLocationOrGeneral":
				contributes = true
				break
		if not contributes:
			continue
		var tracker_graveyard: GameZone.e = GameZone.e.GRAVEYARD_PLAYER if tracker.playerControlled \
			else GameZone.e.GRAVEYARD_OPPONENT
		if zone != tracker_graveyard:
			continue
		if source and not source_context["general"]:
			var source_location: int = source_context["location"]
			if source_location < 0 and not GameZone.is_in_play(source_context["zone"]):
				source_location = source_context["casting_location"]
			if source_location != GameZone.location_index_of(tracker.current_zone):
				continue
		for card: CardData in _tracked_exile_cards[tracker]:
			if get_card_zone(card) in [GameZone.e.EXILE_PLAYER, GameZone.e.EXILE_OPPONENT]:
				result.append(card)
	return result

func track_exiled_card(card: CardData, source: CardData) -> void:
	if not card or not source or card == source or not GameZone.is_in_play(get_card_zone(source)) \
			or get_card_zone(card) not in [GameZone.e.EXILE_PLAYER, GameZone.e.EXILE_OPPONENT]:
		push_error("GameData: tracked exile requires an exiled card and an in-play source")
		return
	untrack_exiled_card(card)
	if not _tracked_exile_cards.has(source):
		_tracked_exile_cards[source] = []
		source.command_state_changed.connect(_on_tracked_source_changed)
	_tracked_exile_cards[source].append(card)
	_tracked_exile_sources[card] = source
	compartments_changed.emit()

func untrack_exiled_card(card: CardData) -> void:
	if not _tracked_exile_sources.has(card):
		return
	var source: CardData = _tracked_exile_sources[card]
	_tracked_exile_sources.erase(card)
	_tracked_exile_cards[source].erase(card)
	if _tracked_exile_cards[source].is_empty():
		_tracked_exile_cards.erase(source)
		source.command_state_changed.disconnect(_on_tracked_source_changed)
	compartments_changed.emit()

func _on_tracked_source_changed() -> void:
	compartments_changed.emit()

func clear_tracked_exiles(source: CardData) -> void:
	if not _tracked_exile_cards.has(source):
		return
	for card: CardData in _tracked_exile_cards[source]:
		_tracked_exile_sources.erase(card)
	_tracked_exile_cards.erase(source)
	source.command_state_changed.disconnect(_on_tracked_source_changed)
	compartments_changed.emit()

func clear_all_tracked_exiles() -> void:
	var had_cards: bool = not _tracked_exile_cards.is_empty()
	for source: CardData in _tracked_exile_cards:
		source.command_state_changed.disconnect(_on_tracked_source_changed)
	_tracked_exile_cards.clear()
	_tracked_exile_sources.clear()
	if had_cards:
		compartments_changed.emit()

func _track_compartment_card(card: CardData, source: CardData) -> void:
	if not _compartment_cards.has(source):
		_compartment_cards[source] = []
	_compartment_cards[source].append(card)
	_compartment_sources[card] = source
	compartments_changed.emit()

func _untrack_compartment_card(card: CardData) -> void:
	if not _compartment_sources.has(card):
		return
	var source: CardData = _compartment_sources[card]
	_compartment_sources.erase(card)
	_compartment_cards[source].erase(card)
	if _compartment_cards[source].is_empty():
		_compartment_cards.erase(source)
	compartments_changed.emit()

func take_compartment_cards(source: CardData) -> Array[Dictionary]:
	var cards: Array[Dictionary] = []
	if not _compartment_cards.has(source):
		return cards
	for card: CardData in _compartment_cards[source]:
		cards.append({"card": card, "zone": get_card_zone(card), "revision": card.zone_revision})
		_compartment_sources.erase(card)
	_compartment_cards.erase(source)
	compartments_changed.emit()
	return cards

func clear_all_compartments() -> void:
	var had_cards: bool = not _compartment_cards.is_empty()
	_compartment_cards.clear()
	_compartment_sources.clear()
	if had_cards:
		compartments_changed.emit()

func get_compartment_count(source: CardData, zone: GameZone.e) -> int:
	var count: int = 0
	for card: CardData in _compartment_cards.get(source, []):
		if get_card_zone(card) == zone:
			count += 1
	return count

func resolve_display_value(card: CardData, query: Dictionary) -> String:
	var query_type: String = query.get("Query", "")
	if query_type == "TrackedExileCount":
		return str(_tracked_exile_cards.get(card, []).size())
	if query_type == "CompartmentCount":
		var tracked_zone: GameZone.e = parse_zone_string_to_enum(
			query.get("Zone", "Graveyard.Controller"), card.playerControlled
		)
		return str(get_compartment_count(card, tracked_zone))
	if query_type != "ZoneCount":
		push_warning("GameData: unsupported display query " + query_type)
		return ""
	var zone_name: String = query.get("Zone", "")
	var zone: GameZone.e = parse_zone_string_to_enum(zone_name, card.playerControlled)
	if zone == GameZone.e.UNKNOWN:
		return ""
	return str(get_cards_for_effect(zone, card).size())

## Parse zone string to GameZone.e enum
func parse_zone_string_to_enum(zone_str: String, from_player_perspective: bool) -> GameZone.e:
	"""Parse zone string to GameZone.e enum
	
	Args:
		zone_str: Zone string like "Graveyard.Opponent", "Deck.Player", "Hand.Controller"
		from_player_perspective: If true, "Opponent" = opponent zones. If false (opponent card), "Opponent" = player zones.
	
	Returns:
		GameZone.e enum
	"""
	# Handle .Controller - convert based on perspective
	var resolved_zone = zone_str
	if ".Controller" in zone_str:
		if from_player_perspective:
			resolved_zone = zone_str.replace(".Controller", ".Player")
		else:
			resolved_zone = zone_str.replace(".Controller", ".Opponent")
	# For opponent-controlled cards, swap Player/Opponent perspective
	elif not from_player_perspective:
		if ".Player" in zone_str:
			resolved_zone = zone_str.replace(".Player", ".Opponent")
		elif ".Opponent" in zone_str:
			resolved_zone = zone_str.replace(".Opponent", ".Player")
	
	# Map to GameZone.e enum
	match resolved_zone:
		"Graveyard.Player":
			return GameZone.e.GRAVEYARD_PLAYER
		"Graveyard.Opponent":
			return GameZone.e.GRAVEYARD_OPPONENT
		"Exile.Player":
			return GameZone.e.EXILE_PLAYER
		"Exile.Opponent":
			return GameZone.e.EXILE_OPPONENT
		"Deck.Player":
			return GameZone.e.DECK_PLAYER
		"Deck.Opponent":
			return GameZone.e.DECK_OPPONENT
		"Hand.Player":
			return GameZone.e.HAND_PLAYER
		"Hand.Opponent":
			# Ambiguous across the 3 Lieutenant hands - falls back to the Commander's hand
			return GameZone.e.HAND_COMMANDER
		"ExtraDeck.Player":
			return GameZone.e.EXTRA_DECK_PLAYER
		"Battlefield.Player":
			return GameZone.battlefield_zone_for(0, true)
		_:
			push_error("Unknown zone string: ", zone_str, " (resolved to: ", resolved_zone, ")")
			return GameZone.e.UNKNOWN

## Serialize complete game state to dictionary (for save/load/undo)
func serialize() -> Dictionary:
	var data: Dictionary = {
		"version": 1,
		"player_stats": {
			"life": player_life.value,
			"shield": player_shield.value,
			"points": player_points.value,
			"gold": player_gold.value,
			"commander_gold": commander_gold.value,
			"current_turn": current_turn.value
		},
		"zones": {},
		"positions": {},
		"combat_spots": {},
		"compartments": {},
		"tracked_exiles": {},
		"fight_results": _fight_results.duplicate(),
		"fight_result_history": _fight_result_history.duplicate(true),
		"scheduled_effects": _serialize_scheduled_value(scheduled_effects),
		"combat_locations": _serialize_combat_locations(),
		"lieutenants": _serialize_lieutenants()
	}
	
	# Serialize each zone (use GameZone.get_as_string() for keys)
	for zone in _cards_by_zone:
		data["zones"][GameZone.get_as_string(zone)] = _serialize_card_array(_cards_by_zone[zone])
	for card: CardData in _combat_columns:
		data["combat_spots"][str(card.get_instance_id())] = _combat_columns[card]
	for source: CardData in _compartment_cards:
		var tracked_cards: Array[CardData] = []
		for card: CardData in _compartment_cards[source]:
			tracked_cards.append(card)
		data["compartments"][str(source.get_instance_id())] = _serialize_card_array(tracked_cards)
	for source: CardData in _tracked_exile_cards:
		var tracked_cards: Array[CardData] = []
		tracked_cards.assign(_tracked_exile_cards[source])
		data["tracked_exiles"][str(source.get_instance_id())] = _serialize_card_array(tracked_cards)
	
	return data

func _serialize_combat_locations() -> Array[Dictionary]:
	var locations: Array[Dictionary] = []
	for location: CombatLocationData in combatLocationDatas:
		locations.append(location.serialize())
	return locations

func _serialize_lieutenants() -> Array[Dictionary]:
	var lieutenants: Array[Dictionary] = []
	for lieutenant: LieutenantData in lieutenant_datas:
		lieutenants.append({
			"role": lieutenant.role,
			"gold": lieutenant.gold.value,
			"total_refills": lieutenant.total_refills,
			"refills_since_reset": lieutenant.refills_since_reset,
			"player_wins": lieutenant.player_wins,
			"lieutenant_wins": lieutenant.lieutenant_wins,
		})
	return lieutenants

func _serialize_scheduled_value(value: Variant) -> Variant:
	if value is CardData:
		return value.get_instance_id()
	if value is Dictionary:
		var result: Dictionary = {}
		for key: Variant in value:
			result[_serialize_scheduled_value(key)] = _serialize_scheduled_value(value[key])
		return result
	if value is Array:
		var result: Array = []
		for item: Variant in value:
			result.append(_serialize_scheduled_value(item))
		return result
	return value

func _serialize_card_array(cards: Array[CardData]) -> Array:
	var result = []
	for card in cards:
		result.append(card.get_instance_id())
	return result

## Create a deep copy for undo system
func duplicate_state() -> GameData:
	var copy: GameData = GameData.new()
	
	# Copy player stats (SignalInt values)
	copy.player_life.value = player_life.value
	copy.player_shield.value = player_shield.value
	copy.player_points.value = player_points.value
	copy.player_gold.value = player_gold.value
	copy.scheduled_effects = scheduled_effects.duplicate(true)
	copy.commander_gold.value = commander_gold.value
	copy.current_turn.value = current_turn.value
	copy._fight_results = _fight_results.duplicate()
	copy._fight_result_history = _fight_result_history.duplicate(true)
	copy.fight_results_revision = fight_results_revision
	copy.card_history = card_history.duplicate_state()
	# Zone arrays and their card identities are shallow-copied below; preserve
	# the same slot identities referenced by those cards' extra-deck origins.
	copy._extra_deck_slots = _extra_deck_slots.duplicate()
	copy._pending_extra_deck_casts = _pending_extra_deck_casts.duplicate()
	copy.next_cast_cost_discounts = next_cast_cost_discounts.duplicate(true)
	copy._next_cast_cost_discount_id = _next_cast_cost_discount_id
	copy._cards_with_cost_reductions = _cards_with_cost_reductions.duplicate()
	copy.combatLocationDatas.clear()
	for location: CombatLocationData in combatLocationDatas:
		var copied_location: CombatLocationData = location.duplicate_state()
		copied_location.location_reset.connect(copy._on_combat_location_reset.bind(copy.combatLocationDatas.size()))
		copy.combatLocationDatas.append(copied_location)
	for lieutenant: LieutenantData in lieutenant_datas:
		var copied_lieutenant: LieutenantData = copy.get_lieutenant_data_by_role(lieutenant.role)
		copied_lieutenant.gold.value = lieutenant.gold.value
		copied_lieutenant.total_refills = lieutenant.total_refills
		copied_lieutenant.refills_since_reset = lieutenant.refills_since_reset
		copied_lieutenant.player_wins = lieutenant.player_wins
		copied_lieutenant.lieutenant_wins = lieutenant.lieutenant_wins
	copy._combat_columns = _combat_columns.duplicate()
	copy._participation_revisions = _participation_revisions.duplicate()
	copy._locked_combat_zones = _locked_combat_zones.duplicate()
	copy._combat_deployment_ends = _combat_deployment_ends.duplicate()
	
	# Deep copy all zone arrays
	for zone in _cards_by_zone:
		copy._cards_by_zone[zone] = _cards_by_zone[zone].duplicate()
		if GameZone.is_battlefield_zone(zone):
			for card: CardData in copy._cards_by_zone[zone]:
				copy._observe_battlefield_card(card)
	copy._compartment_cards = _compartment_cards.duplicate(true)
	copy._compartment_sources = _compartment_sources.duplicate()
	copy._tracked_exile_cards = _tracked_exile_cards.duplicate(true)
	copy._tracked_exile_sources = _tracked_exile_sources.duplicate()
	for source: CardData in copy._tracked_exile_cards:
		source.command_state_changed.connect(copy._on_tracked_source_changed)
	
	return copy

## Debug: Print current state
func print_game_state() -> void:
	print("=== Complete Game State ===")
	print("Soulfire: ", player_life.value, " | Shield: ", player_shield.value, " | Gold: ", player_gold.value)
	print("Turn: ", current_turn.value)
	print("")
	print("Player Hand: ", get_cards_in_zone(GameZone.e.HAND_PLAYER).size(), " cards")
	print("Aggro Hand: ", get_cards_in_zone(GameZone.e.HAND_AGGRO).size(), " cards")
	print("Control Hand: ", get_cards_in_zone(GameZone.e.HAND_CONTROL).size(), " cards")
	print("Combo Hand: ", get_cards_in_zone(GameZone.e.HAND_COMBO).size(), " cards")
	print("Commander Hand: ", get_cards_in_zone(GameZone.e.HAND_COMMANDER).size(), " cards")
	print("Player Camp (Loc 1): ", get_cards_in_zone(GameZone.e.LOCATION_1_PLAYER_CAMP).size(), " cards")
	print("Player Graveyard: ", get_cards_in_zone(GameZone.e.GRAVEYARD_PLAYER).size(), " cards")
	print("Opponent Graveyard: ", get_cards_in_zone(GameZone.e.GRAVEYARD_OPPONENT).size(), " cards")
	print("Total Zones: ", _cards_by_zone.size())
	print("===========================")
