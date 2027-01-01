extends RefCounted
class_name SourceCardView

## Read live characteristics from the card or frozen characteristics from its
## selected, centrally recorded exit snapshot.
var _card: CardData
var _data: GameData
var _snapshot: LastKnownInformation

var zone: GameZone.e:
	get:
		return _snapshot.zone if _snapshot else _card.current_zone
var is_live: bool:
	get:
		return _snapshot == null
var power: int:
	get:
		return _snapshot.power if _snapshot else _card.power
var toughness: int:
	get:
		return _snapshot.toughness if _snapshot else _card.toughness
var cost: int:
	get:
		return _snapshot.cost if _snapshot else _card.effective_gold_cost()
var countdown: int:
	get:
		return _snapshot.countdown if _snapshot else _card.countdown
var attacked_this_turn: bool:
	get:
		return _snapshot.attacked_this_turn if _snapshot else _card.hasAttackedThisTurn
var card_name: String:
	get:
		return _snapshot.card_name if _snapshot else _card.cardName
var is_token: bool:
	get:
		return _snapshot.is_token if _snapshot else _card.isToken
var has_replace: bool:
	get:
		if _snapshot:
			return _snapshot.has_replace
		return _card.hasAdditionalCosts() and _card.additionalCosts.any(
			func(cost_entry: Dictionary) -> bool: return cost_entry.get("cost_type", "") == "Replace")
var types: Array[int]:
	get:
		var result: Array[int] = []
		result.assign(_snapshot.types if _snapshot else _card.types)
		return result
var subtypes: Array[String]:
	get:
		var result: Array[String] = []
		result.assign(_snapshot.subtypes if _snapshot else _card.subtypes)
		return result
var keywords: Array[String]:
	get:
		var result: Array[String] = []
		result.assign(_snapshot.keywords if _snapshot else _card.keywords)
		return result
var colors: Array[int]:
	get:
		var result: Array[int] = []
		if _snapshot:
			result.assign(_snapshot.colors)
		else:
			result.assign(_card.get_effective_colors())
		return result
var location_index: int:
	get:
		return _snapshot.location_index if _snapshot \
			else GameZone.location_index_of(_card.current_zone)
var combat_column: int:
	get:
		if _snapshot:
			return _snapshot.combat_column
		return _data.get_combat_column(_card) if _data else -1
var combat_size: int:
	get:
		return _snapshot.combat_size if _snapshot else _card.get_combat_size()
var was_combatant: bool:
	get:
		if _snapshot:
			return _snapshot.was_combatant
		return combat_column >= 0
var player_controlled: bool:
	get:
		return _snapshot.player_controlled if _snapshot else _card.playerControlled
var player_owned: bool:
	get:
		return _snapshot.player_owned if _snapshot else _card.playerOwned
var lieutenant_role: String:
	get:
		return _snapshot.lieutenant_role if _snapshot else _card.lieutenant_role

static func resolve(card: CardData, game: MatchRuntime, permitted_zones: Array) -> SourceCardView:
	if not game:
		return null
	return resolve_in_data(card, game.game_data, permitted_zones)

static func resolve_in_data(card: CardData, data: GameData, permitted_zones: Array) -> SourceCardView:
	var state: Dictionary = _locate(card, data, permitted_zones)
	if state.is_empty():
		return null
	var view: SourceCardView = SourceCardView.new()
	view._card = card
	view._data = data
	if not state["live"]:
		view._snapshot = state["snapshot"]
	return view

## Zone queries may themselves determine a card's power, so do not read stats here.
static func resolve_zone_context(card: CardData, data: GameData, permitted_zones: Array) -> Dictionary:
	var state: Dictionary = _locate(card, data, permitted_zones)
	if state.is_empty():
		return {}
	if state["live"]:
		var zone: GameZone.e = state["zone"]
		return {"zone": zone, "location": GameZone.location_index_of(zone),
			"controller": card.playerControlled, "casting_location": card.casting_location,
			"general": card.played_by_general}
	var information: LastKnownInformation = state["snapshot"]
	return {"zone": information.zone, "location": information.location_index,
		"controller": information.player_controlled, "casting_location": information.casting_location,
		"general": information.played_by_general}

static func _locate(card: CardData, data: GameData, permitted_zones: Array) -> Dictionary:
	if not card or not data or permitted_zones.is_empty():
		return {}
	for permitted_zone: Variant in permitted_zones:
		if not permitted_zone is int or permitted_zone == GameZone.e.UNKNOWN \
				or permitted_zone not in GameZone.e.values():
			return {}
	var zone: GameZone.e = data.get_card_zone(card)
	if zone != GameZone.e.UNKNOWN:
		for permitted_zone: GameZone.e in permitted_zones:
			if card in data.get_cards_in_zone(permitted_zone) \
					or (permitted_zone == zone and data.is_pending_extra_deck_cast(card)):
				return {"zone": zone, "live": true}
	var information: LastKnownInformation = data.card_history.last_in_zones(card, permitted_zones)
	if information == null:
		return {}
	return {"live": false, "snapshot": information}

static func from_snapshot(card: CardData, information: LastKnownInformation) -> SourceCardView:
	if not card or not information:
		return null
	var view: SourceCardView = SourceCardView.new()
	view._card = card
	view._snapshot = information
	return view

func has_type(card_type: CardData.CardType) -> bool:
	return card_type in types

func has_subtype(subtype: String) -> bool:
	return subtype in subtypes

## Match the candidate to the card associated with these characteristics.
func is_for(card: CardData) -> bool:
	return card != null and _card == card
