extends Resource
class_name EncounterDeckList

const OpponentPowerScript = preload("res://Game/scripts/OpponentPower.gd")

## Holds the decks for all three Lieutenants and the General in one encounter.
## Loaded from DeckData/Opponents/<EncounterName>.json via load_from_file().

var encounter_name: String = ""
var aggro_deck: DeckList = DeckList.new()
var control_deck: DeckList = DeckList.new()
var combo_deck: DeckList = DeckList.new()
var general_name: String = ""
var general_deck: DeckList = DeckList.new()
var starting_soulfire: int = 6
var starting_shield: int = 0
var power_type: String = ""
# Legacy aliases retained for existing encounter integrations.
var commander_name: String:
	get:
		return general_name
	set(value):
		general_name = value
var commander_deck: DeckList:
	get:
		return general_deck
	set(value):
		general_deck = value

static func load_from_file(path: String) -> EncounterDeckList:
	var file = FileAccess.open(path, FileAccess.READ)
	if not file:
		push_error("EncounterDeckList: could not open file: " + path)
		return null

	var json = JSON.new()
	var err = json.parse(file.get_as_text())
	file.close()
	if err != OK:
		push_error("EncounterDeckList: JSON parse error in '%s': %s" % [path, json.get_error_message()])
		return null

	var data: Dictionary = json.get_data()
	var encounter = EncounterDeckList.new()
	encounter.encounter_name = data.get("name", "")
	for field: String in ["soulfire", "shield"]:
		if data.has(field):
			var value: Variant = data[field]
			if (typeof(value) != TYPE_INT and typeof(value) != TYPE_FLOAT) \
					or not is_finite(float(value)) or float(value) != floor(float(value)) \
					or float(value) < (1.0 if field == "soulfire" else 0.0) \
					or float(value) >= 9223372036854775808.0:
				push_error("EncounterDeckList: invalid " + field + " in " + path)
				return null
			if field == "soulfire":
				encounter.starting_soulfire = int(value)
			else:
				encounter.starting_shield = int(value)
	if data.has("power"):
		if typeof(data["power"]) != TYPE_STRING or not OpponentPowerScript.is_supported(data["power"]):
			push_error("EncounterDeckList: unsupported opponent power in " + path)
			return null
		encounter.power_type = data["power"]

	var lieutenants: Dictionary = data.get("lieutenants", {})
	encounter.aggro_deck = _build_deck_list(lieutenants.get("aggro", []))
	encounter.control_deck = _build_deck_list(lieutenants.get("control", []))
	encounter.combo_deck = _build_deck_list(lieutenants.get("combo", []))

	var general: Dictionary = data.get("general", data.get("commander", {}))
	encounter.general_name = general.get("name", "")
	encounter.general_deck = _build_deck_list(general.get("cards", []))

	return encounter

# Expands {"card": name, "count": N} entries into N duplicated CardData templates each,
# mirroring PlayerDeckBuildingData.build_deck_list() so the deck can be replenished the same way.
static func _build_deck_list(entries: Array) -> DeckList:
	var deck_cards: Array[CardData] = []

	for entry in entries:
		var card_name: String = entry.get("card", "")
		var count: int = entry.get("count", 0)
		if card_name.is_empty() or count <= 0:
			continue

		var template: CardData = CardLoaderAL.getCardByName(card_name)
		if not template:
			push_warning("EncounterDeckList: card '%s' not found in CardLoader" % card_name)
			continue

		for _i in range(count):
			deck_cards.append(CardLoaderAL.duplicateCardScript(template))

	return DeckList.new(deck_cards)
