extends RefCounted
class_name LastKnownInformation

## Effective characteristics captured immediately before a card leaves a zone.
var power: int
var toughness: int
var cost: int
var countdown: int
var attacked_this_turn: bool
var card_name: String
var is_token: bool
var has_replace: bool
var casting_location: int = -1
var played_by_general: bool
var types: Array[int] = []
var subtypes: Array[String] = []
var keywords: Array[String] = []
var colors: Array[int] = []
var zone: GameZone.e
var battlefield_zone: GameZone.e
var location_index: int
var player_controlled: bool
var player_owned: bool
var lieutenant_role: String
var zone_revision: int

static func capture(p_power: int, p_toughness: int, p_types: Array[int],
		p_subtypes: Array[String], p_keywords: Array[String], p_colors: Array[int],
		zone: GameZone.e, p_player_controlled: bool, p_player_owned: bool,
		p_lieutenant_role: String, revision: int) -> LastKnownInformation:
	if zone == GameZone.e.UNKNOWN:
		push_error("LastKnownInformation.capture requires a known source zone")
		return null
	var information := LastKnownInformation.new()
	information.power = p_power
	information.toughness = p_toughness
	information.types.assign(p_types)
	information.subtypes.assign(p_subtypes)
	information.keywords.assign(p_keywords)
	information.colors.assign(p_colors)
	information.zone = zone
	information.battlefield_zone = zone if GameZone.is_in_play(zone) else GameZone.e.UNKNOWN
	information.location_index = GameZone.location_index_of(zone)
	information.player_controlled = p_player_controlled
	information.player_owned = p_player_owned
	information.lieutenant_role = p_lieutenant_role
	information.zone_revision = revision
	return information
