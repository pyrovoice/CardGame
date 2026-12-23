extends RefCounted
class_name SourceCardView

## A source's effective data at one evaluation point. Identity remains the
## registered CardData; characteristics are copied from permitted live state
## or that same card's latest permitted-zone snapshot.
var _identity: WeakRef
var zone: GameZone.e = GameZone.e.UNKNOWN
var is_live: bool = false
var power: int
var toughness: int
var cost: int
var countdown: int
var attacked_this_turn: bool
var card_name: String
var is_token: bool
var has_replace: bool
var types: Array[int] = []
var subtypes: Array[String] = []
var keywords: Array[String] = []
var colors: Array[int] = []
var location_index: int = -1
var player_controlled: bool
var player_owned: bool
var lieutenant_role: String = ""

static func resolve(card: CardData, game: MatchRuntime, permitted_zones: Array) -> SourceCardView:
	if not game:
		return null
	return resolve_in_data(card, game.game_data, permitted_zones)

static func resolve_in_data(card: CardData, data: GameData, permitted_zones: Array) -> SourceCardView:
	var state: Dictionary = _locate(card, data, permitted_zones)
	if state.is_empty():
		return null
	var view: SourceCardView = SourceCardView.new()
	view._identity = weakref(card)
	view.is_live = state["live"]
	if view.is_live:
		view.zone = state["zone"]
		view._capture_live(card)
	else:
		view._capture_snapshot(state["snapshot"])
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
	if zone != GameZone.e.UNKNOWN and zone in permitted_zones:
		return {"zone": zone, "live": true}
	var information: LastKnownInformation = card.last_known_information_in_zones(permitted_zones)
	if information == null:
		return {}
	return {"live": false, "snapshot": information}

static func from_snapshot(card: CardData, information: LastKnownInformation) -> SourceCardView:
	if not card or not information:
		return null
	var view: SourceCardView = SourceCardView.new()
	view._identity = weakref(card)
	view._capture_snapshot(information)
	return view

func _capture_live(card: CardData) -> void:
	power = card.power
	toughness = card.toughness
	cost = card.goldCost
	countdown = card.countdown
	attacked_this_turn = card.hasAttackedThisTurn
	card_name = card.cardName
	is_token = card.isToken
	has_replace = card.hasAdditionalCosts() and card.additionalCosts.any(
		func(cost_entry: Dictionary) -> bool: return cost_entry.get("cost_type", "") == "Replace")
	for card_type: CardData.CardType in card.types:
		types.append(card_type)
	subtypes.assign(card.subtypes)
	keywords.assign(card.keywords)
	for card_color: CardData.CardColor in card.colors:
		colors.append(card_color)
	location_index = GameZone.location_index_of(zone)
	player_controlled = card.playerControlled
	player_owned = card.playerOwned
	lieutenant_role = card.lieutenant_role

func _capture_snapshot(information: LastKnownInformation) -> void:
	zone = information.zone
	power = information.power
	toughness = information.toughness
	cost = information.cost
	countdown = information.countdown
	attacked_this_turn = information.attacked_this_turn
	card_name = information.card_name
	is_token = information.is_token
	has_replace = information.has_replace
	types.assign(information.types)
	subtypes.assign(information.subtypes)
	keywords.assign(information.keywords)
	colors.assign(information.colors)
	location_index = information.location_index
	player_controlled = information.player_controlled
	player_owned = information.player_owned
	lieutenant_role = information.lieutenant_role

func has_type(card_type: CardData.CardType) -> bool:
	return card_type in types

func has_subtype(subtype: String) -> bool:
	return subtype in subtypes

## Identity is used only to decide whether these characteristics apply to a card.
func is_for(card: CardData) -> bool:
	return card != null and _identity != null and _identity.get_ref() == card
