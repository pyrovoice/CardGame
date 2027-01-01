extends RefCounted
class_name EffectExecutionContext

const GameEventScript = preload("res://Shared/scripts/Abilities/Events/GameEvent.gd")

# Backend references are used only by this central adapter, never by effects.
var _source: CardData
var _game: MatchRuntime
var _source_zones: Array = []
var _valid_source_binding: bool = true
var _had_bound_source: bool = false
var _original_parameters: Dictionary

func _init(parameters: Dictionary, source: CardData, game: MatchRuntime) -> void:
	_source = source
	_game = game
	_original_parameters = parameters
	_had_bound_source = parameters.has("BoundSourceCardData")
	_valid_source_binding = not parameters.has("BoundSourceCardData") \
		or parameters["BoundSourceCardData"] == source
	var zones: Variant = parameters.get(CardAbility.SOURCE_ZONES, Effect.default_source_zones())
	if zones is Array:
		_source_zones.assign(zones)

## Resolve again at each evaluation, rather than holding a stale source snapshot.
func source_view() -> SourceCardView:
	if not _valid_source_binding:
		return null
	return SourceCardView.resolve(_source, _game, _source_zones)

## Events retain the original source for rules, attribution and replacement effects.
func event(type: EffectType.Type, parameters: Dictionary) -> GameEventScript:
	var event_parameters: Dictionary = _copy_graph(parameters, false)
	return _make_event(type, event_parameters, _source)

## Use when the instruction acts on its source rather than a selected target.
func source_event(type: EffectType.Type, parameters: Dictionary) -> GameEventScript:
	var event_parameters: Dictionary = _copy_graph(parameters, false)
	event_parameters["Targets"] = [_source]
	return _make_event(type, event_parameters, _source)

func source_target_event(type: EffectType.Type, parameters: Dictionary) -> GameEventScript:
	var event_parameters: Dictionary = _copy_graph(parameters, false)
	event_parameters["TargetCard"] = _source
	event_parameters["Targets"] = [_source]
	return _make_event(type, event_parameters, _source)

func source_and_target_event(type: EffectType.Type, parameters: Dictionary, target: CardData) -> GameEventScript:
	var event_parameters: Dictionary = _copy_graph(parameters, false)
	event_parameters["TargetCard"] = target
	event_parameters["Targets"] = [_source, target]
	return _make_event(type, event_parameters, _source)

func source_sacrifice_event(parameters: Dictionary) -> GameEventScript:
	var zone: GameZone.e = source_live_zone()
	if not GameZone.is_in_play(zone):
		return null
	var event_parameters: Dictionary = _copy_graph(parameters, false)
	event_parameters["OriginZone"] = zone
	event_parameters["DestinationZone"] = GameZone.e.GRAVEYARD_PLAYER if _source.playerOwned else GameZone.e.GRAVEYARD_OPPONENT
	event_parameters["Cause"] = "Sacrifice"
	event_parameters["dying_card"] = _source
	event_parameters["from_zone"] = zone
	event_parameters["Targets"] = [_source]
	return _make_event(EffectType.Type.MOVE_CARD, event_parameters, _source)

func source_move_event(parameters: Dictionary) -> GameEventScript:
	var event_parameters: Dictionary = _copy_graph(parameters, false)
	event_parameters["dying_card"] = _source
	event_parameters["from_zone"] = event_parameters["OriginZone"]
	event_parameters["Targets"] = [_source]
	return _make_event(EffectType.Type.MOVE_CARD, event_parameters, _source)

func event_from_target(type: EffectType.Type, parameters: Dictionary, target: CardData) -> GameEventScript:
	var event_parameters: Dictionary = _copy_graph(parameters, false)
	return _make_event(type, event_parameters, target)

func _make_event(type: EffectType.Type, event_parameters: Dictionary, event_source: CardData) -> GameEventScript:
	_restore_hidden_metadata(event_parameters)
	if _had_bound_source:
		event_parameters["BoundSourceCardData"] = _source
	return GameEventScript.new(type, event_parameters, event_source, true)

func unattributed_event(type: EffectType.Type, parameters: Dictionary) -> GameEventScript:
	return GameEventScript.new(type, parameters, null)

func has_source() -> bool:
	return _source != null and _valid_source_binding

func source_live_zone() -> GameZone.e:
	if not has_source() or not _game:
		return GameZone.e.UNKNOWN
	for permitted_zone: Variant in _source_zones:
		if not permitted_zone is int or permitted_zone == GameZone.e.UNKNOWN \
				or permitted_zone not in GameZone.e.values():
			return GameZone.e.UNKNOWN
	var zone: GameZone.e = _game.game_data.get_card_zone(_source)
	if zone != GameZone.e.UNKNOWN:
		for permitted_zone: GameZone.e in _source_zones:
			if _source in _game.game_data.get_cards_in_zone(permitted_zone) \
					or (permitted_zone == zone and _game.game_data.is_pending_extra_deck_cast(_source)):
				return zone
	return GameZone.e.UNKNOWN

func target_zone(card: CardData) -> GameZone.e:
	return _game.game_data.get_card_zone(card)

func source_is_combatant() -> bool:
	return has_source() and _game.game_data.get_combat_column(_source) >= 0

func is_combatant(card: CardData) -> bool:
	return is_instance_valid(card) and _game.game_data.get_combat_column(card) >= 0

func participation_revision(card: CardData) -> int:
	return _game.game_data.get_participation_revision(card)

## Camp and Combat are location-relative participant selectors, not physical zones.
func resolve_combat_selector(zone: GameZone.e, parameters: Dictionary,
		card: CardData = null, destination: bool = false) -> GameZone.e:
	if not destination and parameters.get("Origin", "") == "Hand.OpponentAtLocation":
		var event_owner: int = int(parameters.get(
			"eventOwner", GameEventScript.Owner.UNASSIGNED))
		if not parameters.has("eventOwner"):
			var view: SourceCardView = source_view()
			if view:
				event_owner = GameEventScript.Owner.PLAYER if view.player_controlled \
					else GameEventScript.Owner.OPPONENT
		if event_owner == GameEventScript.Owner.UNASSIGNED \
				or event_owner not in GameEventScript.Owner.values():
			push_error("Hand.OpponentAtLocation requires a controller")
			return GameZone.e.UNKNOWN
		if event_owner == GameEventScript.Owner.OPPONENT:
			return GameZone.e.HAND_PLAYER
		var index: int = source_location(parameters)
		if index < 0 or index >= _game.game_data.lieutenant_datas.size():
			push_error("Hand.OpponentAtLocation requires a source location")
			return GameZone.e.UNKNOWN
		return _game.game_data.lieutenant_datas[index].hand_zone
	if not GameZone.is_camp_zone(zone) and not GameZone.is_combat_zone(zone):
		return zone
	var location: int = -1
	var player_side: bool = GameZone.is_player_zone(zone)
	if card:
		var actual: GameZone.e = target_zone(card)
		if GameZone.is_battlefield_zone(actual):
			location = GameZone.location_index_of(actual)
			if destination and str(parameters.get("Destination", "")) in ["Camp", "Combat"]:
				player_side = GameZone.is_player_zone(actual)
	if location < 0:
		location = source_location(parameters)
	if location < 0 and has_source():
		location = GameZone.location_index_of(source_live_zone())
	if location < 0 and has_source():
		location = _source.casting_location
	if location < 0:
		return GameZone.e.UNKNOWN
	return GameZone.combat_zone_for(location, player_side) if GameZone.is_combat_zone(zone) \
		else GameZone.camp_zone_for(location, player_side)

func source_is_in_zone(zone: GameZone.e) -> bool:
	return has_source() and source_live_zone() != GameZone.e.UNKNOWN \
		and (_source in _game.game_data.get_cards_in_zone(zone) \
			or (zone == GameZone.e.EXTRA_DECK_PLAYER and _game.game_data.is_pending_extra_deck_cast(_source)))

func source_participation_revision() -> int:
	return _game.game_data.get_participation_revision(_source) if has_source() else -1

func cards_in_zone(zone: GameZone.e) -> Array[CardData]:
	return _game.game_data.get_cards_in_zone(zone)

func cards_in_play() -> Array[CardData]:
	return _game.data.get_cards_in_play()

func cards_for_effect(zone: GameZone.e, parameters: Dictionary) -> Array[CardData]:
	return _game.game_data.get_cards_for_effect(zone, _source,
		parameters.get("GeneralControllerIsPlayer"), _source_zones)

func matching_cards(filter: String) -> Array[CardData]:
	return _game._matches_card_filter(filter)

func filter_cards(filter: String, cards: Array[CardData]) -> Array[CardData]:
	var compiled: CardFilter.Compiled = CardFilter.compile(filter)
	if compiled == null:
		return []
	return compiled.select_in_pool_order(cards, _source if has_source() else null)

func affected_cards(parameters: Dictionary) -> Array[CardData]:
	if parameters.get("Affected", "") == "StrongestOpponent":
		var index: int = source_location(parameters)
		if not has_source() or not valid_location(index):
			push_error("StrongestOpponent requires a source location")
			return []
		var event_owner: int = int(parameters.get(
			"eventOwner", GameEventScript.Owner.UNASSIGNED))
		var controller_is_player: bool
		if event_owner == GameEventScript.Owner.PLAYER:
			controller_is_player = true
		elif event_owner == GameEventScript.Owner.OPPONENT:
			controller_is_player = false
		else:
			var view: SourceCardView = source_view()
			if not view:
				push_error("StrongestOpponent requires source controller information")
				return []
			controller_is_player = view.player_controlled
		return strongest_opponent_at_location(parameters, index,
			controller_is_player)
	return Effect.resolve_affected(parameters, _source, _game)

func resolved_targets(parameters: Dictionary) -> Array[CardData]:
	if parameters.get("Target", "") == "Self":
		push_error("EffectExecutionContext: use a source event for Self")
		return []
	return TargetResolver.resolve_targets(parameters, _source, _game)

func condition_matches(condition: String) -> bool:
	return _game.check_effect_condition(condition, _source, _source_zones)

func target_condition_matches(condition: String, target: CardData) -> bool:
	return _game.abilities.evaluateCondition(condition, _source, _game, target, _source_zones)

func fights_won(player_side: bool) -> int:
	return _game.data.fights_won_this_turn(player_side)

func source_location(parameters: Dictionary) -> int:
	var event_context: Dictionary = parameters.get("EventContext", {})
	if event_context.has("event_type"):
		return int(event_context.get("SourceLocationIndex", -1))
	if parameters.has("SourceLocationIndex"):
		return int(parameters["SourceLocationIndex"])
	var view: SourceCardView = source_view()
	return view.location_index if view else -1

func valid_location(index: int) -> bool:
	return index >= 0 and index < _game.data.combatLocationDatas.size()

func strongest_opponent_at_location(parameters: Dictionary, index: int,
		source_controller: bool) -> Array[CardData]:
	var event_owner: int = int(parameters.get("eventOwner", GameEventScript.Owner.UNASSIGNED))
	if event_owner == GameEventScript.Owner.PLAYER:
		source_controller = true
	elif event_owner == GameEventScript.Owner.OPPONENT:
		source_controller = false
	var pool: Array[CardData] = []
	for zone: GameZone.e in [
			GameZone.camp_zone_for(index, not source_controller),
			GameZone.combat_zone_for(index, not source_controller),
			GameZone.camp_zone_for(index, source_controller),
			GameZone.combat_zone_for(index, source_controller)]:
		pool.append_array(cards_for_effect(zone, parameters))
	var candidates: Array[CardData] = CardFilter.select(
		parameters.get("ValidCards", "Creature.OppCtrl"), pool, _source, null,
		{"controller_is_player": source_controller})
	candidates = candidates.filter(
		func(card: CardData) -> bool: return card.playerControlled != source_controller)
	if candidates.is_empty():
		return []
	var strongest_power: int = candidates[0].power
	for candidate: CardData in candidates:
		strongest_power = maxi(strongest_power, candidate.power)
	var tied: Array[CardData] = candidates.filter(
		func(card: CardData) -> bool: return card.power == strongest_power)
	return [tied[randi_range(0, tied.size() - 1)]]

func recipient_role(parameters: Dictionary, owner: GameEventScript.Owner) -> String:
	return GameEventScript.recipient_role(parameters, owner, _game.data.lieutenant_datas)

func hand_zone_for_role(role: String) -> GameZone.e:
	var lieutenant: LieutenantData = _game.game_data.get_lieutenant_data_by_role(role)
	return lieutenant.hand_zone if lieutenant else GameZone.e.HAND_COMMANDER

func controller_hand_zone(card: CardData) -> GameZone.e:
	return GameZone.e.HAND_PLAYER if card.playerControlled else hand_zone_for_role(card.lieutenant_role)

func last_drafted_card() -> CardData:
	return _game.last_drafted_card

func choose_card(choices: Array[CardData], optional: bool) -> Variant:
	return await _game.choose_card(choices, optional, _source)

func select_cards(request: SelectionRequest) -> Variant:
	request.with_source_card(_source)
	return await _game.select_cards(request)

func filter_and_select(effect: Effect, cards: Array[CardData], parameters: Dictionary,
		optional: bool = false) -> Array[CardData]:
	var valid_card: String = parameters.get("ValidCard", "Card")
	var filtered_cards: Array[CardData] = filter_cards(valid_card, cards)
	if filtered_cards.is_empty():
		print("No valid cards found matching ", valid_card)
		return []
	var request: SelectionRequest = effect.make_selection_request(filtered_cards, parameters, optional)
	if request == null:
		return []
	return await effect.select_cards(request, parameters.get("Choice", "Random"), self)

func last_other_in_source_combat() -> CardData:
	var zone: GameZone.e = source_live_zone()
	if not source_is_combatant():
		return null
	var combatants: Dictionary = _game.game_data.get_combatants(
		GameZone.location_index_of(zone), GameZone.is_player_zone(zone))
	var last: CardData
	var last_column: int = -1
	for card: CardData in combatants:
		if card != _source and combatants[card] > last_column:
			last = card
			last_column = combatants[card]
	return last

## Remove sequencing-only identity metadata before invoking extension code.
static func effect_parameters(parameters: Dictionary) -> Dictionary:
	return _copy_graph(parameters, true)

static func _is_backend(value: Variant) -> bool:
	return value is MatchRuntime or value is MatchContext

static func _is_hidden_entry(key: Variant, value: Variant) -> bool:
	return ((key is String or key is StringName) and key in ["BoundSourceCardData", "SourceCard"]) \
		or _is_backend(key) or _is_backend(value)

## Copy container graphs iteratively. Identity is tracked rather than compared
## by value: equality on a cyclic Array or Dictionary is itself recursive.
static func _copy_graph(root: Variant, sanitize: bool) -> Variant:
	var originals: Array = []
	var copies: Array = []
	var result: Variant = _copy_value(root, sanitize, originals, copies)
	var cursor: int = 0
	while cursor < originals.size():
		var original: Variant = originals[cursor]
		var copy: Variant = copies[cursor]
		if original is Dictionary:
			for key: Variant in original:
				var value: Variant = original[key]
				if sanitize and _is_hidden_entry(key, value):
					copy.erase(key)
				else:
					copy[key] = _copy_value(value, sanitize, originals, copies)
		else:
			for index: int in range(original.size()):
				copy[index] = _copy_value(original[index], sanitize, originals, copies)
		cursor += 1
	return result

static func _copy_value(value: Variant, sanitize: bool, originals: Array, copies: Array) -> Variant:
	if sanitize and _is_backend(value):
		return null
	if not value is Dictionary and not value is Array:
		return value
	for index: int in range(originals.size()):
		if is_same(originals[index], value):
			return copies[index]
	# Shallow duplication retains typed container information without following
	# its edges. The worklist fills those edges after registering the identity.
	var copy: Variant = value.duplicate(false)
	originals.append(value)
	copies.append(copy)
	return copy

func _restore_hidden_metadata(parameters: Dictionary) -> void:
	var originals: Array = [_original_parameters]
	var destinations: Array = [parameters]
	var cursor: int = 0
	while cursor < originals.size():
		var original: Variant = originals[cursor]
		var destination: Variant = destinations[cursor]
		if original is Dictionary and destination is Dictionary:
			for key: Variant in original:
				var value: Variant = original[key]
				if _is_hidden_entry(key, value):
					if not destination.has(key):
						destination[key] = value
				elif destination.has(key):
					_queue_matching_containers(value, destination[key], originals, destinations)
		elif original is Array and destination is Array:
			for index: int in range(mini(original.size(), destination.size())):
				if _is_backend(original[index]) and destination[index] == null:
					destination[index] = original[index]
				else:
					_queue_matching_containers(original[index], destination[index], originals, destinations)
		cursor += 1

static func _queue_matching_containers(original: Variant, destination: Variant,
		originals: Array, destinations: Array) -> void:
	if not ((original is Dictionary and destination is Dictionary) \
			or (original is Array and destination is Array)):
		return
	for index: int in range(originals.size()):
		if is_same(originals[index], original) and is_same(destinations[index], destination):
			return
	originals.append(original)
	destinations.append(destination)
