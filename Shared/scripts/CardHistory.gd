extends RefCounted
class_name CardHistory

## Match-scoped, immutable snapshots of each card's most recent zone departure.
var _zone_information: Dictionary[CardData, Dictionary] = {}
var _battlefield_exits: Dictionary[CardData, LastKnownInformation] = {}

func capture_zone(card: CardData, zone: GameZone.e, was_combatant: bool,
		leaving_battlefield: bool, combat_column: int = -1) -> LastKnownInformation:
	var information: LastKnownInformation = capture_snapshot(card, zone, was_combatant, combat_column)
	if information == null:
		return null
	if not _zone_information.has(card):
		_zone_information[card] = {}
	var zone_information: Dictionary = _zone_information[card]
	zone_information[zone] = information
	if leaving_battlefield and GameZone.is_in_play(zone):
		_battlefield_exits[card] = information
	return information

## Capture characteristics without recording a zone departure.
static func capture_snapshot(card: CardData, zone: GameZone.e, was_combatant: bool,
		combat_column: int = -1) -> LastKnownInformation:
	if not card:
		push_error("CardHistory.capture_zone requires a card")
		return null
	if zone == GameZone.e.UNKNOWN:
		push_error("CardHistory.capture_zone requires a known source zone")
		return null
	var effective_types: Array[int] = []
	for card_type: CardData.CardType in card.get("types"):
		effective_types.append(card_type)
	var effective_subtypes: Array[String] = []
	effective_subtypes.assign(card.get("subtypes"))
	var effective_keywords: Array[String] = []
	effective_keywords.assign(card.get("keywords"))
	var effective_colors: Array[int] = []
	for card_color: CardData.CardColor in card.get_effective_colors():
		effective_colors.append(card_color)
	return LastKnownInformation.new({
		"power": card.power,
		"toughness": card.toughness,
		"cost": card.effective_gold_cost(),
		"countdown": card.countdown,
		"attacked_this_turn": card.hasAttackedThisTurn,
		"card_name": card.cardName,
		"is_token": card.isToken,
		"has_replace": card.hasAdditionalCosts() and card.additionalCosts.any(
			func(cost: Dictionary) -> bool: return cost.get("cost_type", "") == "Replace"),
		"casting_location": card.casting_location,
		"played_by_general": card.played_by_general,
		"was_combatant": GameZone.is_battlefield_zone(zone) and was_combatant,
		"combat_column": combat_column,
		"combat_size": card.get_combat_size(),
		"types": effective_types,
		"subtypes": effective_subtypes,
		"keywords": effective_keywords,
		"colors": effective_colors,
		"zone": zone,
		"battlefield_zone": zone if GameZone.is_in_play(zone) else GameZone.e.UNKNOWN,
		"location_index": GameZone.location_index_of(zone),
		"player_controlled": card.playerControlled,
		"player_owned": card.playerOwned,
		"lieutenant_role": card.lieutenant_role,
		"zone_revision": card.zone_revision,
	})
## The most recent true battlefield exit; intermediate battlefield moves do not replace it.
func last_battlefield(card: CardData) -> LastKnownInformation:
	return _battlefield_exits.get(card)

## Select the newest snapshot among permitted zones, preserving revision-based selection.
func last_in_zones(card: CardData, zones: Array) -> LastKnownInformation:
	if not card:
		return null
	var latest: LastKnownInformation
	for zone: GameZone.e in zones:
		var information: LastKnownInformation = last_in_zone(card, zone)
		if information and (latest == null or information.zone_revision > latest.zone_revision):
			latest = information
	return latest

func last_in_zone(card: CardData, zone: GameZone.e) -> LastKnownInformation:
	if not card or zone == GameZone.e.UNKNOWN:
		return null
	var zones: Dictionary = _zone_information.get(card, {})
	var information: LastKnownInformation = zones.get(zone)
	if information == null and (GameZone.is_camp_zone(zone) or GameZone.is_combat_zone(zone)):
		var physical: GameZone.e = GameZone.battlefield_zone_for(
			GameZone.location_index_of(zone), GameZone.is_player_zone(zone))
		information = zones.get(physical)
		if information and information.was_combatant != GameZone.is_combat_zone(zone):
			return null
	return information

func clear() -> void:
	_zone_information.clear()
	_battlefield_exits.clear()

func duplicate_state() -> Variant:
	var copy: Variant = get_script().new()
	var copied_information: Dictionary[int, LastKnownInformation] = {}
	for card: CardData in _zone_information:
		var copied_zones: Dictionary = {}
		for zone: GameZone.e in _zone_information[card]:
			var information: LastKnownInformation = _zone_information[card][zone]
			var copied: LastKnownInformation = information.duplicate_snapshot()
			copied_zones[zone] = copied
			copied_information[information.get_instance_id()] = copied
		copy._zone_information[card] = copied_zones
	for card: CardData in _battlefield_exits:
		var information: LastKnownInformation = _battlefield_exits[card]
		var instance_id: int = information.get_instance_id()
		copy._battlefield_exits[card] = copied_information[instance_id] \
			if copied_information.has(instance_id) else information.duplicate_snapshot()
	return copy
