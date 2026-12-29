extends Node
class_name KeywordManager

static var keywords: Dictionary = {}

static func _static_init():
	# Initialize keywords with their reminder text
	initialize_keywords()

static func initialize_keywords():
	keywords["Flying"] = "Flying is a key word with an effect. I'm going to make it very long, just to check that it's well integrate with the rest. Is this long enough? Let's see."
	keywords["Ganking"] = "Ganking is a key word with an effect"
	keywords["Trample"] = "Excess combat damage this creature deals to each blocking creature damages the opposing location life."
	keywords["Survivor"] = "When this creature would be sacrificed because its location is conquered, it loses Survivor instead."
	keywords["First Strike"] = "First Strike is a key word with an effect"
	keywords["Double Strike"] = "Double Strike is a key word with an effect"
	keywords["Haste"] = "Haste is a key word with an effect"
	keywords["Vigilance"] = "Vigilance is a key word with an effect"
	keywords["Lifelink"] = "Lifelink is a key word with an effect"
	keywords["Deathtouch"] = "Deathtouch is a key word with an effect"
	keywords["Replace"] = "Play on top of another card to reduce my cost by the replaced card's cost."
	keywords["Grown-up"] = "This creature is ready to be replaced! (no direct effect)"
	keywords["Dustaway"] = "If this card would leave the battlefield, it ceases to exist."
	keywords["Countdown"] = "This card enters with 3 Countdown counter on it. At the beginning of each turn, remove a Countdown counter. When there is no Countdown counter left, sacrifice this card."
	keywords["Elusive"] = "Only Elusive creatures can block this opposing creature. Elusive creatures can block either type."
	keywords["Giant"] = "This creature occupies two combat columns."
	keywords["Explode"] = "Deal that much damage, one at a time, to random opposing creatures at this location that would survive it. Deal any remaining damage to the opposing location life."
	keywords["Freeze"] = "A frozen creature has 0 power after all other modifiers. Freeze ends after it strikes, at end of turn, or when it leaves play."
	keywords["Frozen"] = keywords["Freeze"]
	keywords["Innert"] = "This creature does not attack or block attacks while innert."
	keywords["fleeting"] = "This card is discarded at the end of your turn."
	keywords["Ephemeral"] = "This card cannot be channeled and is discarded at the end of your turn."

static func get_keyword_text(keyword: String) -> String:
	if keywords.has(keyword):
		return keywords[keyword]
	if keyword.begins_with("Duplicate "):
		var count_text: String = keyword.trim_prefix("Duplicate ")
		if count_text.is_valid_int() and int(count_text) > 0:
			return "When this card enters play, create %s free ephemeral copies of it in your hand, then lose Duplicate." % count_text
	return ""

static func parse_keywords_from_text(card_text: String) -> Array[String]:
	var found_keywords: Array[String] = []
	for keyword in keywords:
		if card_text.contains(keyword):
			found_keywords.append(keyword)
	
	return found_keywords

static func keywords_for_card(card: CardData) -> Array[String]:
	var found: Array[String] = parse_keywords_from_text(card.text_box)
	for keyword: String in card.keywords:
		if not get_keyword_text(keyword).is_empty() and keyword not in found:
			found.append(keyword)
	return found

static func add_keyword(keyword: String, reminder_text: String):
	keywords[keyword] = reminder_text
