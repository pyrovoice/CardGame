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
static func select(filter: String, pool: Array[CardData], source: CardData = null) -> Array[CardData]:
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
					cards = cards.filter(func(card: CardData) -> bool: return card.cardName.nocasecmp_to(name) == 0)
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
						cards = cards.filter(func(card: CardData) -> bool: return card.hasType(CardData.CardType.CREATURE))
					"Relic":
						cards = cards.filter(func(card: CardData) -> bool: return card.hasType(CardData.CardType.RELIC))
					"Legendary":
						cards = cards.filter(func(card: CardData) -> bool: return card.hasType(CardData.CardType.LEGENDARY))
					"Instant", "Spell", "Sorcery":
						cards = cards.filter(func(card: CardData) -> bool: return card.hasType(CardData.CardType.SPELL))
					"YouCtrl", "You Control":
						cards = cards.filter(func(card: CardData) -> bool: return card.playerControlled)
					"OppCtrl", "Opponent Control":
						cards = cards.filter(func(card: CardData) -> bool: return not card.playerControlled)
					"Token":
						cards = cards.filter(func(card: CardData) -> bool: return card.isToken)
					"NonToken":
						cards = cards.filter(func(card: CardData) -> bool: return not card.isToken)
					"HasReplace":
						cards = cards.filter(func(card: CardData) -> bool:
							return card.hasAdditionalCosts() and card.additionalCosts.any(
								func(cost: Dictionary) -> bool: return cost.get("cost_type", "") == "Replace"))
					"Cost":
						if index + 1 < tokens.size():
							var cost: int = int(tokens[index + 1])
							cards = cards.filter(func(card: CardData) -> bool: return card.goldCost == cost)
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
								cards = cards.filter(func(card: CardData) -> bool: return int(card.get(stat)) > threshold)
							else:
								cards = []
						else:
							cards = cards.filter(func(card: CardData) -> bool: return card.hasSubtype(key))
				index += 1
		for card: CardData in cards:
			if card not in result:
				result.append(card)
	return result
