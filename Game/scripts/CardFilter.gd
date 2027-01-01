extends RefCounted
class_name CardFilter

const NUMERIC_CRITERIA: Dictionary = {
	"Cost": ["cost", "equal"], "MinCost": ["cost", "min"], "MaxCost": ["cost", "max"],
	"Power": ["power", "equal"], "MinPower": ["power", "min"], "MaxPower": ["power", "max"],
	"Toughness": ["toughness", "equal"], "MinToughness": ["toughness", "min"],
	"MaxToughness": ["toughness", "max"],
}

class Compiled:
	var _branches: Array[Array]
	var _needs_source: bool = false

	func _init(branches: Array[Array]) -> void:
		_branches = branches
		for branch: Array in branches:
			for condition: Dictionary in branch:
				for term: Dictionary in condition["terms"]:
					_needs_source = _needs_source or term["kind"] in ["Self", "Other"]

	func select(pool: Array[CardData], source: CardData = null,
			candidate_view: SourceCardView = null, evaluation: Dictionary = {}) -> Array[CardData]:
		if _needs_source and source == null:
			push_error("CardFilter: Self/Other requires a source card")
			return []
		var result: Array[CardData] = []
		for branch: Array in _branches:
			var default_controller: Variant = evaluation.get("default_controller_is_player")
			var explicit_controller: bool = false
			for condition: Dictionary in branch:
				for term: Dictionary in condition["terms"]:
					if term["kind"] in ["YouCtrl", "You Control", "OppCtrl", "Opponent Control"]:
						explicit_controller = true
			for card: CardData in pool:
				if default_controller != null and not explicit_controller \
						and CardFilter._controller(card, candidate_view) != default_controller:
					continue
				var matches_branch: bool = true
				for condition: Dictionary in branch:
					if not CardFilter._matches_condition(card, condition, source, candidate_view, evaluation):
						matches_branch = false
						break
				if matches_branch and card not in result:
					result.append(card)
		return result

	func select_in_pool_order(pool: Array[CardData], source: CardData = null) -> Array[CardData]:
		var selected: Dictionary = {}
		for card: CardData in select(pool, source):
			selected[card] = true
		return pool.filter(func(card: CardData) -> bool: return selected.has(card))

static func is_valid(filter: String) -> bool:
	return not _compile(filter).is_empty()

static func compile(filter: String) -> Compiled:
	var branches: Array[Array] = _compile(filter)
	if branches.is_empty():
		push_warning("CardFilter: invalid filter '" + filter + "'")
		return null
	return Compiled.new(branches)

## Controller criteria are player-relative unless an explicit perspective is supplied.
## Candidate overrides describe an event's not-yet-created token, never mutate its template.
static func select(filter: String, pool: Array[CardData], source: CardData = null,
		candidate_view: SourceCardView = null, evaluation: Dictionary = {}) -> Array[CardData]:
	var compiled: Compiled = compile(filter)
	if compiled == null:
		return []
	return compiled.select(pool, source, candidate_view, evaluation)

static func _compile(filter: String) -> Array[Array]:
	if filter.strip_edges().is_empty():
		return _compile("Card")
	if filter.strip_edges() != filter:
		return []
	var result: Array[Array] = []
	for branch: String in filter.split("/", true):
		var conditions: Array[Dictionary] = []
		for text: String in branch.split("+", true):
			var condition: Dictionary = _compile_condition(text.strip_edges())
			if condition.is_empty():
				return []
			conditions.append(condition)
		result.append(conditions)
	return result

static func _compile_condition(text: String) -> Dictionary:
	if text.is_empty() or text.strip_edges() != text:
		return {}
	var negated: bool = text.begins_with("!")
	var criterion: String = text.substr(1) if negated else text
	if criterion.begins_with("Card."):
		var property: String = criterion.trim_prefix("Card.").get_slice(".", 0)
		if not property in ["Any", "Self", "Other", "YouCtrl", "OppCtrl", "You Control",
				"Opponent Control", "NonToken", "HasReplace", "Frozen", "Instant", "Sorcery"] \
				and not CardData.isValidCardTypeString(property) \
				and not NUMERIC_CRITERIA.has(property) and not property.begins_with("Name<") \
				and not property.begins_with("Power>") and not property.begins_with("Toughness>") \
				and property != "Multicolor":
			return {}
	criterion = criterion.trim_prefix("Card.")
	var terms: Array[Dictionary] = []
	if criterion.begins_with("Name<"):
		if not criterion.ends_with(">") or criterion.length() <= 6:
			return {}
		var card_name: String = criterion.substr(5, criterion.length() - 6)
		if card_name.strip_edges() != card_name or "<" in card_name or ">" in card_name:
			return {}
		terms.append({"kind": "Name", "value": card_name})
	else:
		var tokens: PackedStringArray = criterion.split(".", true)
		var index: int = 0
		while index < tokens.size():
			var token: String = tokens[index]
			if token.is_empty() or token.strip_edges() != token:
				return {}
			if NUMERIC_CRITERIA.has(token):
				if index + 1 >= tokens.size() or not tokens[index + 1].is_valid_int():
					return {}
				var numeric: Array = NUMERIC_CRITERIA[token]
				terms.append({"kind": "Number", "stat": numeric[0], "comparison": numeric[1],
					"value": int(tokens[index + 1])})
				index += 1
			elif token.begins_with("Power>") or token.begins_with("Toughness>"):
				var stat: String = "power" if token.begins_with("Power>") else "toughness"
				var value: String = token.substr(6 if stat == "power" else 10)
				if not value.is_valid_int():
					return {}
				terms.append({"kind": "Number", "stat": stat, "comparison": "greater", "value": int(value)})
			elif token == "Name" or token.contains("<") or token.contains(">") \
					or token.contains(":") or token.contains("!") or token.contains("$") \
					or token.contains("|"):
				return {}
			else:
				terms.append({"kind": token})
			index += 1
	return {"terms": terms, "negated": negated}

static func _matches_condition(card: CardData, condition: Dictionary, source: CardData,
		view: SourceCardView, evaluation: Dictionary) -> bool:
	var matches: bool = true
	for term: Dictionary in condition["terms"]:
		if term["kind"] in ["YouCtrl", "You Control", "OppCtrl", "Opponent Control"] \
				and not evaluation.get("owner_known", true):
			return false
		if not _matches_term(card, term, source, view, evaluation):
			matches = false
			break
	return not matches if condition["negated"] else matches

static func _matches_term(card: CardData, term: Dictionary, source: CardData,
		view: SourceCardView, evaluation: Dictionary) -> bool:
	var kind: String = term["kind"]
	match kind:
		"Card", "Any":
			return true
		"Self":
			return card == source
		"Other":
			return card != source
		"Instant", "Sorcery":
			return _has_type(card, CardData.CardType.SPELL, view)
		"YouCtrl", "You Control", "OppCtrl", "Opponent Control":
			var controller: bool = evaluation.get("candidate_controller", _controller(card, view))
			var perspective: bool = evaluation.get("controller_is_player", true)
			return controller == perspective if kind in ["YouCtrl", "You Control"] else controller != perspective
		"Token", "NonToken":
			var token: bool = evaluation.get("candidate_token", _is_token(card, view))
			return token if kind == "Token" else not token
		"HasReplace":
			return _has_replace(card, view)
		"Frozen":
			return "Frozen" in view.keywords if view and view.is_for(card) \
				else card.has_keyword("Frozen")
		"Multicolor":
			return view.colors.size() > 1 if view and view.is_for(card) \
				else card.get_effective_colors().size() > 1
		"Name":
			return _name(card, view).nocasecmp_to(term["value"]) == 0
		"Number":
			var actual: int = _value(card, term["stat"], view)
			var required: int = term["value"]
			match term["comparison"]:
				"equal": return actual == required
				"min": return actual >= required
				"max": return actual <= required
				"greater": return actual > required
	if CardData.isValidCardTypeString(kind):
		return _has_type(card, CardData.stringToCardType(kind), view)
	return _has_subtype(card, kind, view)

## Explicit battlefield targets share this wildcard behavior at selection and resolution.
static func select_battlefield(filter: String, pool: Array[CardData], source: CardData) -> Array[CardData]:
	return select(filter, pool, source)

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
	return card.effective_gold_cost() if property == "cost" else int(card.get(property))
