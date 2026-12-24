extends RefCounted
class_name ActionCondition

class Exists extends ActionCondition:
	var filter: CardFilter.Compiled

	func is_met(_card: CardData, game: MatchRuntime, _destination: GameZone.e) -> bool:
		return not filter.select(game.game_data.get_cards_in_play()).is_empty()

class InPlayCount extends ActionCondition:
	var filter: CardFilter.Compiled
	var maximum: int

	func is_met(card: CardData, game: MatchRuntime, _destination: GameZone.e) -> bool:
		var pool: Array[CardData] = game.game_data.get_cards_in_play()
		pool.erase(card)
		return filter.select(pool, card).size() <= maximum

class Location extends ActionCondition:
	var filter: CardFilter.Compiled
	var threshold: int
	var at_most: bool = false

	func is_met(card: CardData, game: MatchRuntime, destination: GameZone.e) -> bool:
		var index: int = GameZone.location_index_of(destination)
		if index < 0:
			index = card.last_battlefield_location
		if index < 0 or index >= game.game_data.combatLocationDatas.size():
			return false
		if filter == null:
			return game.game_data.get_combat_location(index).get_total_danger() >= threshold
		var pool: Array[CardData] = []
		for zone: GameZone.e in GameZone.zones_at_location(index):
			pool.append_array(game.game_data.get_cards_in_zone(zone))
		var count: int = filter.select(pool, card).size()
		return count <= threshold if at_most else count >= threshold

static func parse(text: String) -> ActionCondition:
	if text.begins_with("InPlayCount"):
		if text.begins_with("InPlayCount<="):
			var parts: PackedStringArray = text.trim_prefix("InPlayCount<=").split(":", true, 1)
			if parts.size() == 2 and parts[0].is_valid_int() and int(parts[0]) >= 0:
				var result := InPlayCount.new()
				result.maximum = int(parts[0])
				result.filter = CardFilter.compile(parts[1])
				if result.filter:
					return result
		push_warning("Invalid in-play count casting condition: " + text)
		return null
	for prefix: String in ["LocationDanger>=", "LocationCount>=", "LocationCount<="]:
		if not text.begins_with(prefix):
			continue
		var fields: PackedStringArray = text.trim_prefix(prefix).split(":", true, 1)
		var location := Location.new()
		location.at_most = prefix == "LocationCount<="
		if fields[0].is_valid_int():
			location.threshold = int(fields[0])
			if prefix == "LocationDanger>=" and fields.size() == 1:
				return location
			if fields.size() == 2 and not fields[1].is_empty() \
					and (not location.at_most or location.threshold >= 0):
				location.filter = CardFilter.compile(fields[1])
				if location.filter:
					return location
		push_warning("Invalid location casting condition: " + text)
		return null
	var exists := Exists.new()
	exists.filter = CardFilter.compile(text)
	return exists if exists.filter else null

func is_met(_card: CardData, _game: MatchRuntime, _destination: GameZone.e) -> bool:
	push_error("ActionCondition: missing condition implementation")
	return false
