extends RefCounted
class_name CardFilter

## Validate the structure used by count conditions without rejecting arbitrary subtypes.
static func is_valid(filter: String) -> bool:
	if filter.strip_edges() != filter or filter.is_empty():
		return false
	for branch: String in filter.split("/", true):
		for condition: String in branch.split("+", true):
			if condition.is_empty() or condition.strip_edges() != condition:
				return false
			var criterion: String = condition.trim_prefix("Card.")
			if criterion.begins_with("Name<"):
				if not criterion.ends_with(">") or criterion.length() <= 6:
					return false
				var name: String = criterion.substr(5, criterion.length() - 6)
				if name.strip_edges() != name or name.is_empty() or "<" in name or ">" in name:
					return false
			else:
				if "<" in criterion or ":" in criterion or criterion == "Name":
					return false
				var tokens: PackedStringArray = condition.split(".", true)
				var index: int = 0
				while index < tokens.size():
					var token: String = tokens[index]
					if token.is_empty():
						return false
					if token == "Cost":
						if index + 1 >= tokens.size() or not tokens[index + 1].is_valid_int():
							return false
						index += 1
					elif token.begins_with("Power>"):
						if not token.substr(6).is_valid_int():
							return false
					elif token.begins_with("Toughness>"):
						if not token.substr(10).is_valid_int():
							return false
					elif ">" in token:
						return false
					index += 1
	return true

## Matches the trigger/payment filter dialect against an explicit pool.
static func select(filter: String, pool: Array[CardData], source: CardData = null,
		candidate_view: SourceCardView = null) -> Array[CardData]:
	var result: Array[CardData] = []
	for branch: String in filter.split("/"):
		var cards: Array[CardData] = pool.duplicate()
		for condition: String in branch.split("+"):
			var criterion: String = condition.trim_prefix("Card.")
			if criterion.begins_with("Name<"):
				if not is_valid(condition):
					push_warning("Invalid card name filter: " + condition)
					cards = []
				else:
					var name: String = criterion.substr(5, criterion.length() - 6)
					cards = cards.filter(func(card: CardData) -> bool: return _name(card, candidate_view).nocasecmp_to(name) == 0)
				continue
			var tokens: PackedStringArray = condition.split(".")
			var index: int = 0
			while index < tokens.size():
				var key: String = tokens[index]
				match key:
					"", "Card":
						pass
					"Other":
						if not source:
							push_error("_matches_card_filter: Other requires a source card")
							cards = []
						else:
							cards = cards.filter(func(card: CardData) -> bool: return card != source)
					"Creature":
						cards = cards.filter(func(card: CardData) -> bool: return _has_type(card, CardData.CardType.CREATURE, candidate_view))
					"Relic":
						cards = cards.filter(func(card: CardData) -> bool: return _has_type(card, CardData.CardType.RELIC, candidate_view))
					"Legendary":
						cards = cards.filter(func(card: CardData) -> bool: return _has_type(card, CardData.CardType.LEGENDARY, candidate_view))
					"Instant", "Spell", "Sorcery":
						cards = cards.filter(func(card: CardData) -> bool: return _has_type(card, CardData.CardType.SPELL, candidate_view))
					"YouCtrl", "You Control":
						cards = cards.filter(func(card: CardData) -> bool: return _controller(card, candidate_view))
					"OppCtrl", "Opponent Control":
						cards = cards.filter(func(card: CardData) -> bool: return not _controller(card, candidate_view))
					"Token":
						cards = cards.filter(func(card: CardData) -> bool: return _is_token(card, candidate_view))
					"NonToken":
						cards = cards.filter(func(card: CardData) -> bool: return not _is_token(card, candidate_view))
					"HasReplace":
						cards = cards.filter(func(card: CardData) -> bool: return _has_replace(card, candidate_view))
					"Cost":
						if index + 1 < tokens.size():
							var cost: int = int(tokens[index + 1])
							cards = cards.filter(func(card: CardData) -> bool: return _value(card, "cost", candidate_view) == cost)
							index += 1
						else:
							cards = []
					_:
						if key.begins_with("Power>") or key.begins_with("Toughness>"):
							var threshold_text: String = key.substr(6)
							var stat: String = "power"
							if key.begins_with("Toughness>"):
								stat = "toughness"
								threshold_text = key.substr(10)
							if threshold_text.is_valid_int():
								var threshold: int = int(threshold_text)
								cards = cards.filter(func(card: CardData) -> bool: return _value(card, stat, candidate_view) > threshold)
							else:
								cards = []
						else:
							cards = cards.filter(func(card: CardData) -> bool: return _has_subtype(card, key, candidate_view))
				index += 1
		for card: CardData in cards:
			if card not in result:
				result.append(card)
	return result

## Explicit battlefield targets share this wildcard behavior at selection and resolution.
static func select_battlefield(filter: String, pool: Array[CardData], source: CardData) -> Array[CardData]:
	return select("Card" if filter == "Any" else filter, pool, source)

static func _has_type(card: CardData, type: CardData.CardType, view: SourceCardView) -> bool:
	return view.has_type(type) if view and view.is_for(card) else card.hasType(type)

static func _has_subtype(card: CardData, subtype: String, view: SourceCardView) -> bool:
	return view.has_subtype(subtype) if view and view.is_for(card) else card.hasSubtype(subtype)

static func _controller(card: CardData, view: SourceCardView) -> bool:
	return view.player_controlled if view and view.is_for(card) else card.playerControlled

static func _name(card: CardData, view: SourceCardView) -> String:
	return view.card_name if view and view.is_for(card) else card.cardName

static func _is_token(card: CardData, view: SourceCardView) -> bool:
	return view.is_token if view and view.is_for(card) else card.isToken

static func _has_replace(card: CardData, view: SourceCardView) -> bool:
	if view and view.is_for(card):
		return view.has_replace
	return card.hasAdditionalCosts() and card.additionalCosts.any(
		func(cost: Dictionary) -> bool: return cost.get("cost_type", "") == "Replace")

static func _value(card: CardData, property: String, view: SourceCardView) -> int:
	if view and view.is_for(card):
		return int(view.get(property))
	return card.goldCost if property == "cost" else int(card.get(property))
