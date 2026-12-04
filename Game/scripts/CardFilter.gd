extends RefCounted
class_name CardFilter

## Matches the trigger/payment filter dialect against an explicit pool.
static func select(filter: String, pool: Array[CardData], source: CardData = null) -> Array[CardData]:
	var result: Array[CardData] = []
	for branch: String in filter.split("/"):
		var cards: Array[CardData] = pool.duplicate()
		for condition: String in branch.split("+"):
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
