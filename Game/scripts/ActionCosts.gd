extends RefCounted
class_name ActionCosts

const MAX_INT_VALUE: int = 9223372036854775807
const PaidCostScript = preload("res://Shared/scripts/Abilities/Events/PaidCost.gd")

class Context:
	var card: CardData
	var game: MatchRuntime
	var destination: GameZone.e = GameZone.e.UNKNOWN
	var x: int = 0
	var selected: Array[CardData] = []
	var general: bool = false
	var cast_discount: int = 0
	var cast_discount_ids: Array[int] = []
	var paid: PaidCostScript

	func _init(p_card: CardData, p_game: MatchRuntime) -> void:
		card = p_card
		game = p_game
		if card and game:
			for discount: Dictionary in game.game_data.get_next_cast_cost_discounts(card):
				cast_discount += int(discount.get("amount", 0))
				cast_discount_ids.append(int(discount.get("id", -1)))

class Sacrifice:
	var definition: Dictionary
	var _filter: CardFilter.Compiled

	func _init(data: Dictionary) -> void:
		definition = data.duplicate(true)
		var target: String = str(definition.get("target", "Card"))
		if target != "Self":
			_filter = CardFilter.compile(target if not target.is_empty() else "Card")

	func candidates(source: CardData, game: MatchRuntime) -> Array[CardData]:
		var pool: Array[CardData] = game.game_data.get_cards_in_play()
		var location: int = GameZone.location_index_of(game.game_data.get_card_zone(source))
		if definition.get("location", "") == "Source" and location < 0:
			return []
		var matching: Array[CardData] = []
		if definition.get("target", "") == "Self":
			matching.append(source)
		elif _filter:
			var evaluation: Dictionary = {"controller_is_player": source.playerControlled}
			if definition.get("controller", "Default") == "Default":
				evaluation["default_controller_is_player"] = source.playerControlled
			matching = _filter.select(pool, source, null, evaluation)
		var result: Array[CardData] = []
		for card: CardData in matching:
			if card not in pool:
				continue
			if definition.get("controller", "Default") == "Source" and card.playerControlled != source.playerControlled:
				continue
			if definition.get("location", "") == "Source" \
					and GameZone.location_index_of(game.game_data.get_card_zone(card)) != location:
				continue
			if not _cost_is_permitted(source, card, game):
				continue
			result.append(card)
		return result

	func _cost_is_permitted(source: CardData, candidate: CardData, game: MatchRuntime) -> bool:
		for permanent: CardData in game.game_data.get_cards_in_play():
			for ability: StaticAbility in permanent.static_abilities:
				if not ability.permits_cost(source, definition.duplicate(true), candidate):
					return false
		return true

	func label() -> String:
		if definition.get("target", "") == "Self":
			return "Sacrifice this card"
		var count: int = int(definition.get("min_count", definition.get("count", 1)))
		var qualifier: String = "at least " if definition.has("min_count") else ""
		return "Sacrifice %s%d %s" % [qualifier, count, str(definition.get("target", "Card"))]

class Modifier:
	func reduction(_context: Context) -> int:
		return 0

class Replace extends Modifier:
	var definition: Dictionary
	var _primary: CardFilter.Compiled
	var _alternative: CardFilter.Compiled

	func _init(data: Dictionary) -> void:
		definition = data.duplicate(true)
		if not str(data.get("valid_card", "")).is_empty():
			_primary = CardFilter.compile(data["valid_card"])
		if not str(data.get("valid_card_alt", "")).is_empty():
			_alternative = CardFilter.compile(data["valid_card_alt"])

	func candidates(source: CardData, game: MatchRuntime) -> Array[CardData]:
		var pool: Array[CardData] = game.game_data.get_player_controlled_cards() \
			if source.playerControlled else game.game_data.get_opponent_controlled_cards()
		var result: Array[CardData] = []
		var evaluation: Dictionary = {"controller_is_player": source.playerControlled}
		for filter: CardFilter.Compiled in [_primary, _alternative]:
			if filter:
				for card: CardData in filter.select(pool, source, null, evaluation):
					if card not in result:
						result.append(card)
		return result

	func reduction(context: Context) -> int:
		if context.general or not context.game:
			return 0
		var pool: Array[CardData] = candidates(context.card, context.game)
		for card: CardData in context.selected:
			if card not in pool:
				continue
			return amount_for(card, context.card)
		return 0

	func amount_for(card: CardData, source: CardData) -> int:
		var amount: int = card.effective_gold_cost()
		var selected: Array[CardData] = [card]
		if _alternative and not _alternative.select(selected, source, null,
				{"controller_is_player": source.playerControlled}).is_empty():
			amount += int(definition.get("add_reduction", 0))
		return amount

class EmptyLocationDiscount extends Modifier:
	var amount: int

	func _init(value: int) -> void:
		amount = value

	func reduction(context: Context) -> int:
		if not context.game or context.general or GameZone.location_index_of(context.destination) < 0:
			return 0
		for zone: GameZone.e in GameZone.zones_at_location(GameZone.location_index_of(context.destination)):
			for creature: CardData in context.game.game_data.get_cards_in_zone(zone):
				if creature.playerControlled == context.card.playerControlled and creature.hasType(CardData.CardType.CREATURE):
					return 0
		return amount

class FightDiscount extends Modifier:
	func reduction(context: Context) -> int:
		return context.game.game_data.fights_won_this_turn(context.card.playerControlled) if context.game else 0

class Recycle:
	var multiplier: int

	func _init(value: int) -> void:
		multiplier = value

var valid: bool = true
var gold: int = 0
var x_multiplier: int = 0
var sacrifices: Array[Sacrifice] = []
var replacements: Array[Replace] = []
var recycling: Array[Recycle] = []
var modifiers: Array[Modifier] = []
var _labels: PackedStringArray = []

static func for_cast(card: CardData) -> ActionCosts:
	var result: ActionCosts = for_additional(card.additionalCosts)
	result.gold = card.goldCost
	result.x_multiplier = card.x_cost_count
	return result

static func for_additional(costs: Array[Dictionary]) -> ActionCosts:
	var result := ActionCosts.new()
	for data: Dictionary in costs:
		match str(data.get("cost_type", "")):
			"SacrificePermanent":
				var cost: Dictionary = {"type": "Sacrifice", "target": data.get("valid_card", "Card.Creature"),
					"controller": data.get("controller", "Default"),
					"location": data.get("location", "")}
				if data.has("min_count"):
					cost["min_count"] = data["min_count"]
				else:
					cost["count"] = data.get("count", 1)
				result.sacrifices.append(Sacrifice.new(cost))
			"Replace":
				var replace := Replace.new(data)
				result.replacements.append(replace)
				result.modifiers.append(replace)
			"Recycle":
				result.recycling.append(Recycle.new(int(data.get("x_multiplier", 0))))
			"CastDiscount":
				result.modifiers.append(EmptyLocationDiscount.new(int(data.get("amount", 1))))
			"CostReduction":
				if data.get("amount_formula", "") == "FightsWonThisTurn":
					result.modifiers.append(FightDiscount.new())
			_:
				push_error("ActionCosts: unsupported casting cost " + str(data.get("cost_type", "")))
				result.valid = false
	return result

static func for_activation(costs: Array[Dictionary]) -> ActionCosts:
	var result := ActionCosts.new()
	for data: Dictionary in costs:
		match str(data.get("type", "")):
			"Sacrifice":
				var sacrifice := Sacrifice.new(data)
				result.sacrifices.append(sacrifice)
				result._labels.append(sacrifice.label())
			"PayMana":
				result.gold += int(data.get("amount", 0))
				result._labels.append("Pay %d gold" % int(data.get("amount", 0)))
			"Tap":
				result._labels.append("Tap this card")
				if data.get("target", "") != "Self":
					print("Unsupported tap target: ", data.get("target", ""))
					result.valid = false
			_:
				print("Unknown cost type: ", data.get("type", ""))
				result.valid = false
	return result

func label() -> String:
	return ", ".join(_labels) if not _labels.is_empty() else "No cost"

func reduction(context: Context) -> int:
	var total: int = context.cast_discount
	if context.card:
		total += context.card.cost_reduction_amount()
	for modifier: Modifier in modifiers:
		total += modifier.reduction(context)
	return total

func gold_cost(context: Context) -> int:
	return gold_cost_after_reduction(context.x, reduction(context))

func gold_cost_after_reduction(x: int, discount: int) -> int:
	var base: int = gold - discount
	if base >= 0:
		return maxi(0, base + x_multiplier * x)
	if x_multiplier <= 0:
		return 0
	var credit: int = -base
	# Remove fully discounted X units before multiplying.
	var covered_x: int = credit / x_multiplier
	if x <= covered_x:
		return 0
	return (x - covered_x - 1) * x_multiplier + (x_multiplier - credit % x_multiplier)

func maximum_affordable_x(budget: int, discount: int) -> int:
	var balance: int = maxi(0, budget) - gold
	if discount < 0:
		if balance < 0 or discount < -balance:
			return -1
		balance += discount
		discount = 0
	elif balance < 0:
		if discount < -balance:
			return -1
		discount += balance
		balance = 0
	if x_multiplier <= 0:
		return 0
	return _quotient_of_sum(balance, discount, x_multiplier)

static func _quotient_of_sum(first: int, second: int, divisor: int) -> int:
	# Divide the parts separately so the numerator never overflows.
	var first_quotient: int = first / divisor
	var second_quotient: int = second / divisor
	if first_quotient > MAX_INT_VALUE - second_quotient:
		return MAX_INT_VALUE
	var result: int = first_quotient + second_quotient
	if first % divisor >= divisor - second % divisor:
		return mini(result, MAX_INT_VALUE - 1) + 1
	return result

func recycle_multiplier() -> int:
	var total: int = 0
	for cost: Recycle in recycling:
		total += cost.multiplier
	return total
