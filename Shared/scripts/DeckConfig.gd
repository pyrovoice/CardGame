extends Node
## Global deck configuration that persists between scenes
## MainMenu sets this up before transitioning to game

var player_deck_building_data: PlayerDeckBuildingData = null
var current_archetype_id: String = ""
var current_archetype_power: Dictionary = {}

func setup_default_decks() -> void:
	load_deck_from_file("res://DeckData/Punglynd.json")

func load_deck_from_file(path: String) -> bool:
	var file: FileAccess = FileAccess.open(path, FileAccess.READ)
	if not file:
		push_error("DeckConfig: could not open deck file: " + path)
		return false

	var json: JSON = JSON.new()
	var err: Error = json.parse(file.get_as_text())
	file.close()
	if err != OK:
		push_error("DeckConfig: JSON parse error in '%s': %s" % [path, json.get_error_message()])
		return false

	var parsed: Variant = json.get_data()
	if typeof(parsed) != TYPE_DICTIONARY:
		push_error("DeckConfig: expected a deck object in '%s'" % path)
		return false

	var data: Dictionary = parsed
	if typeof(data.get("name")) != TYPE_STRING or typeof(data.get("limits")) != TYPE_ARRAY or typeof(data.get("cards")) != TYPE_ARRAY:
		push_error("DeckConfig: expected name, limits and cards in '%s'" % path)
		return false
	var archetype_power: Dictionary = {}
	if data.has("archetype_power"):
		if not _is_valid_archetype_power(data["archetype_power"]):
			push_error("DeckConfig: invalid archetype_power in '%s'" % path)
			return false
		archetype_power = data["archetype_power"].duplicate(true)
		var parameters: Dictionary = archetype_power["effect_parameters"]
		if parameters.has("NumCard"):
			if not _is_valid_count(parameters["NumCard"]):
				push_error("DeckConfig: invalid archetype power NumCard in '%s'" % path)
				return false
			parameters["NumCard"] = int(parameters["NumCard"])

	# Build separately so a malformed file never replaces the previous configuration.
	var building_data: PlayerDeckBuildingData = PlayerDeckBuildingData.new()
	for entry: Variant in data["limits"]:
		if typeof(entry) != TYPE_DICTIONARY:
			push_error("DeckConfig: invalid limit entry in '%s'" % path)
			return false
		if typeof(entry.get("color")) != TYPE_STRING or typeof(entry.get("rarity")) != TYPE_STRING or not _is_valid_count(entry.get("count")):
			push_error("DeckConfig: invalid limit entry in '%s'" % path)
			return false
		var color: CardData.CardColor = _parse_color(entry["color"])
		var rarity: CardData.Rarity = _parse_rarity(entry["rarity"])
		building_data.set_limit(color, rarity, int(entry["count"]))

	for entry: Variant in data["cards"]:
		if typeof(entry) != TYPE_DICTIONARY:
			push_error("DeckConfig: invalid card entry in '%s'" % path)
			return false
		if typeof(entry.get("card")) != TYPE_STRING or not _is_valid_count(entry.get("count")):
			push_error("DeckConfig: invalid card entry in '%s'" % path)
			return false
		var card_name: String = entry["card"]
		if card_name.strip_edges().is_empty() or building_data.owns_card(card_name):
			push_error("DeckConfig: empty or duplicate card name in '%s'" % path)
			return false
		building_data.add_configured_card(card_name, int(entry["count"]))

	current_archetype_id = (data["name"] as String).to_lower()
	current_archetype_power = archetype_power
	player_deck_building_data = building_data
	return true

func _is_valid_archetype_power(value: Variant) -> bool:
	if typeof(value) != TYPE_DICTIONARY:
		return false
	var power: Dictionary = value
	if typeof(power.get("source_name")) != TYPE_STRING or (power["source_name"] as String).strip_edges().is_empty():
		return false
	if typeof(power.get("trigger")) != TYPE_STRING or not TriggeredAbility.GameEventType.has(power["trigger"]):
		return false
	if typeof(power.get("effect")) != TYPE_STRING or not EffectType.is_valid_string(power["effect"]):
		return false
	for field: String in ["one_shot", "exhausts_on_use", "refreshes_on_turn_start"]:
		if typeof(power.get(field)) != TYPE_BOOL:
			return false
	return typeof(power.get("effect_parameters")) == TYPE_DICTIONARY

func _is_valid_count(value: Variant) -> bool:
	# JSON numbers can be parsed as floats, including integer-valued numbers.
	if typeof(value) != TYPE_INT and typeof(value) != TYPE_FLOAT:
		return false
	if typeof(value) == TYPE_INT:
		return value >= 0
	var number: float = value
	return is_finite(number) and number >= 0.0 and number < 9223372036854775808.0 and floor(number) == number

func _parse_color(color_str: String) -> CardData.CardColor:
	match color_str.to_lower():
		"blue":  return CardData.CardColor.BLUE
		"black": return CardData.CardColor.BLACK
		"green": return CardData.CardColor.GREEN
		"white": return CardData.CardColor.WHITE
		"red":   return CardData.CardColor.RED
		_:       return CardData.CardColor.NONE

func _parse_rarity(rarity_str: String) -> CardData.Rarity:
	match rarity_str.to_lower():
		"uncommon": return CardData.Rarity.UNCOMMON
		"rare":     return CardData.Rarity.RARE
		"mythic":   return CardData.Rarity.MYTHIC
		_:          return CardData.Rarity.COMMON

func clear_decks() -> void:
	player_deck_building_data = null
	current_archetype_id = ""
	current_archetype_power = {}

func has_deck_configuration() -> bool:
	return player_deck_building_data != null
