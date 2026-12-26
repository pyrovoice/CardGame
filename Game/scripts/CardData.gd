class_name CardData extends Resource

# Signal emitted when card data changes (types, subtypes, damage, etc.)
signal dirty_data

# Completed model transitions, independent of runtime gameplay ability events.
signal zone_changed(from_zone: GameZone.e, to_zone: GameZone.e)

# Define the card types
enum CardType { CREATURE, SPELL, RELIC, LEGENDARY, TOKEN }

enum CardColor { NONE, BLUE, BLACK, GREEN, WHITE, RED }
enum Rarity { COMMON, UNCOMMON, RARE, MYTHIC }

var cardName: String
var goldCost: int
var x_cost_count: int = 0
var min_x: int = 0
var max_x: int = -1
var x_value: int = 0:
	set(value):
		if x_value != value:
			x_value = value
			dirty_data.emit()
var colors: Array[CardColor] = []  # Colors this card belongs to (empty = colorless)
var rarity: Rarity = Rarity.COMMON
var durability: int = 3  # Artifact durability; decremented each turn while in play as an Artifact
var countdown: int = 0  # Countdown charge counters; 0 = not a Countdown card
var refresh_base: int = 1
var refresh_condition: String = ""  # Printed Refresh definition; empty means one-use.
var refresh_event: String = ""
var refresh_player_filter: String = ""
var refresh_remaining: int = 0:
	set(value):
		if refresh_remaining != value:
			refresh_remaining = value
			dirty_data.emit()
var is_extra_deck_slot: bool = false

# Core properties with _ prefix are modified through _get() interception
var _types: Array[CardType] = []
#Goblin, Fire, Elemental... Can have up to 3
var _subtypes: Array[String] = []
var _power: int
var _toughness: int
var power_is_x: bool = false
var toughness_is_x: bool = false
var power_x_coefficient: int = 1
var toughness_x_coefficient: int = 1
var power: int:
	get:
		return power_for_x(x_value)
	set(value):
		_power = value
var toughness: int:
	get:
		return _apply_modification_layers("toughness", x_value * toughness_x_coefficient if toughness_is_x else _toughness)
	set(value):
		_toughness = value
var text_box: String
var text_box_small: String
# Abilities from the card textBox - split by type for clarity and type safety
var triggered_abilities: Array[TriggeredAbility] = []
var activated_abilities: Array[ActivatedAbility] = []
var static_abilities: Array[StaticAbility] = []  # S: effects - continuous effects like "Goblins get +1 power"
var replacement_abilities: Array[ReplacementAbility] = []  # R: effects - replacement effects like "create one more token"
# Spell effects - stored as simple dictionaries with effect_type and effect_parameters
# Format: [{effect_type: EffectType.Type, effect_parameters: Dictionary}]
var spell_effects: Array[Dictionary] = []
var location_choice: String = ""
var general_timing: String = "BeforeLieutenants"
# Keyword abilities (separate from complex abilities)
var _keywords: Array[String] = []  # Simple keywords like "Flying", "Spellshield"
# Currently retained intrinsic keywords; gameplay continues to use _keywords.
var printed_keywords: Array[String] = []
# Copies must not reinterpret unchanged text after an intrinsic keyword is removed.
var _legacy_elusive_normalized: bool = false
# Additional costs beyond gold cost (sacrifice, replace, etc.)
var additionalCosts: Array[Dictionary] = []
var display_values: Array[Dictionary] = []
var zone_query_modifiers: Array[Dictionary] = []
# Casting conditions (must be met to cast the card)
var castingConditions: Array[String] = []  # Filter strings like "YouCtrl+Grown-up"
# Card artwork texture
signal art_changed

var location_background: bool = false  # Hidden presentation metadata, not an ability.
var cardArt: Texture2D:
	set(value):
		if cardArt == value:
			return
		cardArt = value
		art_changed.emit()
# Controller and ownership properties
signal command_state_changed

var playerControlled: bool:
	set(value):
		var changed: bool = playerControlled != value
		playerControlled = value
		if changed:
			command_state_changed.emit()
var playerOwned: bool       # Whether this card is owned by the player
var lieutenant_role: String = ""  # Which opponent Lieutenant owns this card ("aggro", "control", "combo"), empty if not applicable
var played_by_general: bool = false
var casting_location: int = -1
var hasAttackedThisTurn: bool = false  # Track if the card attacked this turn
var temporary_effects: Array[TemporaryEffect] = []  # Track temporary effects applied to this card
var isToken = false
var zone_revision: int = 0
var last_battlefield_location: int = -1
## Most recent effective battlefield characteristics, refreshed on each true exit.
var last_known_battlefield_information: LastKnownInformation
## Latest exit from each exact zone, ordered by this card's zone revision.
var last_known_zone_information: Dictionary = {}
var current_zone: GameZone.e = GameZone.e.UNKNOWN:
	set(value):
		if GameZone.is_in_play(value):
			last_battlefield_location = GameZone.location_index_of(value)
		if current_zone != value:
			zone_revision += 1
		current_zone = value
		# Membership is already committed by GameData. Activate zone-scoped
		# characteristics before any observer can read this new zone.
		for ability: StaticAbility in static_abilities:
			ability.activate_for_zone(value)
		command_state_changed.emit()
var damage: int = 0  # Damage dealt to this card this turn
var is_facedown: bool = true  # Whether the card is face-down
var _original_stats: Dictionary[String, int] = {}

func power_for_x(value: int) -> int:
	return _apply_modification_layers("power", value * power_x_coefficient if power_is_x else _power)

func _init() -> void:
	# Intrinsic, lifetime-bound binding also applies to unbound cards and fresh copies.
	zone_changed.connect(_on_zone_changed)

# Display grouping only, not card identity; unknown or unsafe state conservatively returns false.
func is_equal(other: CardData) -> bool:
	if other == null:
		return false
	var a: CardData = self
	var b: CardData = other
	if a.get_script() != CardData or b.get_script() != CardData \
			or not a.get_meta_list().is_empty() or not b.get_meta_list().is_empty():
		return false
	if not a.temporary_effects.is_empty() or not b.temporary_effects.is_empty() \
			or not a.replacement_abilities.is_empty() or not b.replacement_abilities.is_empty() \
			or not a.display_values.is_empty() or not b.display_values.is_empty() \
			or not a.zone_query_modifiers.is_empty() or not b.zone_query_modifiers.is_empty():
		return false
	if a.cardArt != b.cardArt \
			or not _same_abilities(a.triggered_abilities, b.triggered_abilities, a, b) \
			or not _same_presentation_groups(a.triggered_abilities, b.triggered_abilities) \
			or not _same_abilities(a.activated_abilities, b.activated_abilities, a, b) \
			or not _same_abilities(a.static_abilities, b.static_abilities, a, b) \
			or not _same_values(a._hand_group_state(), b._hand_group_state()):
		return false
	for effect: Dictionary in a.spell_effects:
		if typeof(effect.get("effect_type")) != TYPE_INT or effect["effect_type"] not in EffectType.Type.values():
			return false
	return true

func _hand_group_state() -> Array:
	return [cardName, goldCost, x_cost_count, min_x, max_x, x_value, colors, rarity,
		durability, countdown, refresh_base, refresh_condition, refresh_event, refresh_player_filter,
		refresh_remaining, is_extra_deck_slot, _types, _subtypes, _power, _toughness,
		power_is_x, toughness_is_x, power_x_coefficient, toughness_x_coefficient, power, toughness,
		text_box, text_box_small, spell_effects,
		location_choice, general_timing, _keywords, printed_keywords, _legacy_elusive_normalized, additionalCosts,
		castingConditions, location_background, playerControlled, playerOwned, lieutenant_role,
		played_by_general, casting_location, hasAttackedThisTurn, isToken,
		last_battlefield_location, current_zone, damage, is_facedown, _original_stats]

func _same_abilities(first: Array, second: Array, owner_a: CardData, owner_b: CardData) -> bool:
	if first.size() != second.size():
		return false
	for index: int in range(first.size()):
		var a: CardAbility = first[index]
		var b: CardAbility = second[index]
		if not a or not b or a.get_script() != b.get_script() or a.get_owner() != owner_a or b.get_owner() != owner_b \
				or a.effect_type not in EffectType.Type.values() \
				or not a.get_meta_list().is_empty() or not b.get_meta_list().is_empty():
			return false
		var state_a: Array = [a.effect_type, a.effect_parameters, a.targeting_requirements,
			a.description, a.exhausted, a.refreshes_on_turn_start, a.exhausts_on_use, a.is_one_time, a._used_up]
		var state_b: Array = [b.effect_type, b.effect_parameters, b.targeting_requirements,
			b.description, b.exhausted, b.refreshes_on_turn_start, b.exhausts_on_use, b.is_one_time, b._used_up]
		if a.get_script() == TriggeredAbility:
			var ta: TriggeredAbility = a as TriggeredAbility
			var tb: TriggeredAbility = b as TriggeredAbility
			if ta.game_event_trigger not in TriggeredAbility.GameEventType.values() \
					or not _same_runtime(ta.game_ref, tb.game_ref):
				return false
			state_a.append_array([ta.game_event_trigger, ta.trigger_conditions, ta.presentation_member])
			state_b.append_array([tb.game_event_trigger, tb.trigger_conditions, tb.presentation_member])
		elif a.get_script() == ActivatedAbility:
			var aa: ActivatedAbility = a as ActivatedAbility
			var ab: ActivatedAbility = b as ActivatedAbility
			state_a.append_array([aa.activation_costs, aa.alternative_activation_costs, aa.can_be_activated_by_any_player])
			state_b.append_array([ab.activation_costs, ab.alternative_activation_costs, ab.can_be_activated_by_any_player])
			if not _same_runtime(aa.game_ref, ab.game_ref):
				return false
		elif a.get_script() == StaticAbility:
			var sa: StaticAbility = a as StaticAbility
			var sb: StaticAbility = b as StaticAbility
			if not sa.affected_cards.is_empty() or not sb.affected_cards.is_empty() \
					or not sa._observed_cards.is_empty() or not sb._observed_cards.is_empty() \
					or not _same_runtime(sa._game_ref, sb._game_ref) \
					or not _same_runtime(sa._zone_lifecycle_game_ref, sb._zone_lifecycle_game_ref):
				return false
		else:
			return false
		if not _same_values(state_a, state_b):
			return false
	return true

func _same_runtime(a: WeakRef, b: WeakRef) -> bool:
	if not a or not b:
		return a == b
	var runtime: Object = a.get_ref()
	return runtime is MatchRuntime and runtime == b.get_ref()

func _same_presentation_groups(first: Array, second: Array) -> bool:
	var groups: Dictionary = {}
	var reverse_groups: Dictionary = {}
	var members: Dictionary = {}
	for index: int in range(first.size()):
		var a: TriggeredAbility = first[index]
		var b: TriggeredAbility = second[index]
		var group_a: TriggeredAbility.PresentationGroup = a.presentation_group
		var group_b: TriggeredAbility.PresentationGroup = b.presentation_group
		if (group_a == null) != (group_b == null):
			return false
		if group_a == null:
			continue
		if (groups.has(group_a) and groups[group_a] != group_b) \
				or (reverse_groups.has(group_b) and reverse_groups[group_b] != group_a):
			return false
		groups[group_a] = group_b
		reverse_groups[group_b] = group_a
		if a.presentation_member < 0:
			return false
		var info: Array = members.get(group_a, [0, -1])
		info[0] += 1
		info[1] = maxi(info[1], a.presentation_member)
		members[group_a] = info
	for group_a: TriggeredAbility.PresentationGroup in groups:
		var group_b: TriggeredAbility.PresentationGroup = groups[group_a]
		var info: Array = members[group_a]
		var last: int = info[1]
		if info[0] == 1 and last != 0:
			return false
		for group: TriggeredAbility.PresentationGroup in [group_a, group_b]:
			# A completed group, like a single-member group, starts a new
			# ticket on its next member. An in-progress ticket can still be
			# shared with queued effects, so it is not safe to group cards.
			if not ((group.last_member == -1 and group.ticket == null) \
					or (group.last_member == last and group.ticket != null)):
				return false
	return true

func _same_values(a: Variant, b: Variant, depth: int = 0) -> bool:
	if typeof(a) != typeof(b) or depth > 16:
		return false
	if a is Array:
		if a.size() != b.size():
			return false
		for index: int in range(a.size()):
			if not _same_values(a[index], b[index], depth + 1):
				return false
		return true
	if a is Dictionary:
		if a.size() != b.size():
			return false
		for key: Variant in a:
			if typeof(key) not in [TYPE_STRING, TYPE_STRING_NAME, TYPE_INT] or not b.has(key) \
					or not _same_values(a[key], b[key], depth + 1):
				return false
		return true
	if typeof(a) not in [TYPE_NIL, TYPE_BOOL, TYPE_INT, TYPE_FLOAT, TYPE_STRING, TYPE_STRING_NAME]:
		return false
	return a == b

func getArt() -> Texture2D:
	return cardArt if cardArt != null else preload("res://icon.svg")

func get_cost_text() -> String:
	if x_cost_count == 0:
		return str(goldCost)
	return (str(goldCost) if goldCost != 0 else "") + "X".repeat(x_cost_count)

func capture_original_stats() -> void:
	if _original_stats.is_empty():
		_original_stats = {"power": _power, "toughness": _toughness, "goldCost": goldCost, "durability": durability}

func capture_last_known_zone_information(from_zone: GameZone.e, leaving_play: bool = false) -> void:
	var effective_types: Array[int] = []
	for card_type: CardType in get("types"):
		effective_types.append(card_type)
	var effective_subtypes: Array[String] = []
	effective_subtypes.assign(get("subtypes"))
	var effective_keywords: Array[String] = []
	effective_keywords.assign(get("keywords"))
	var effective_colors: Array[int] = []
	for card_color: CardColor in colors:
		effective_colors.append(card_color)
	var information: LastKnownInformation = LastKnownInformation.capture(
		power, toughness, effective_types, effective_subtypes, effective_keywords,
		effective_colors, from_zone, playerControlled, playerOwned, lieutenant_role,
		zone_revision)
	if information:
		information.cost = goldCost
		information.countdown = countdown
		information.attacked_this_turn = hasAttackedThisTurn
		information.card_name = cardName
		information.is_token = isToken
		information.has_replace = hasAdditionalCosts() and additionalCosts.any(
			func(cost: Dictionary) -> bool: return cost.get("cost_type", "") == "Replace")
		information.casting_location = casting_location
		information.played_by_general = played_by_general
		last_known_zone_information[from_zone] = information
		if leaving_play:
			last_known_battlefield_information = information

func capture_last_known_battlefield_information(from_zone: GameZone.e) -> void:
	if not GameZone.is_in_play(from_zone):
		push_error("CardData: battlefield information requires a battlefield zone")
		return
	capture_last_known_zone_information(from_zone, true)

func last_known_information_in_zones(zones: Array) -> LastKnownInformation:
	var latest: LastKnownInformation
	for zone: Variant in zones:
		var information: LastKnownInformation = last_known_zone_information.get(zone)
		if information and (latest == null or information.zone_revision > latest.zone_revision):
			latest = information
	return latest

func get_last_known_battlefield_power() -> Variant:
	if last_known_battlefield_information == null:
		return null
	return last_known_battlefield_information.power

func get_original_stat(stat: String) -> int:
	return _original_stats.get(stat, get(stat))

## Preserve the original-stat comparison for cards without a computed base.
func get_stat_display_reference(stat: String) -> int:
	var override: Variant = _static_base_override(stat)
	if override != null:
		return int(override)
	if stat == "power" and power_is_x:
		return x_value * power_x_coefficient
	if stat == "toughness" and toughness_is_x:
		return x_value * toughness_x_coefficient
	return get_original_stat(stat)

func get_printed_stat_text(stat: String) -> String:
	if not GameZone.is_in_play(current_zone):
		if stat == "power" and power_is_x:
			return (str(power_x_coefficient) if power_x_coefficient != 1 else "") + "X"
		if stat == "toughness" and toughness_is_x:
			return (str(toughness_x_coefficient) if toughness_x_coefficient != 1 else "") + "X"
	return str(power if stat == "power" else toughness)

func _static_base_override(stat: String) -> Variant:
	if stat in ["power", "toughness"]:
		for ability: StaticAbility in static_abilities:
			var value: Variant = ability.stat_base(stat)
			if value != null:
				return value
	return null

func get_remaining_life(deferred_damage: int = 0) -> int:
	return maxi(0, int(self.toughness) - damage + deferred_damage)

func receiveDamage(v: int):
	damage += v
	dirty_data.emit()

func heal(v: int):
	damage = max(damage - v, 0)
	dirty_data.emit()

func getDamage() -> int:
	return damage

func reset_damage():
	damage = 0
	dirty_data.emit()

func get_combat_size() -> int:
	"""How many combat columns this creature occupies (Giant occupies 2, everything else 1)"""
	return 2 if has_keyword("Giant") else 1

## Property interception - automatically applies temporary effects
func _get(property):
	"""Intercept property reads to apply temporary effects"""
	# Don't intercept properties that already start with underscore (base properties)
	if property.begins_with("_"):
		return null  # Let normal property access continue
	
	var base_prop = "_" + property
	
	# Check if this is a managed property
	if base_prop in self:
		# get() will call _get("_power") which returns null, allowing normal access
		var base_value = get(base_prop)
		return _apply_modification_layers(property, base_value)
	
	return null  # Let normal property access continue

func _set(property, value):
	"""Intercept property writes to redirect to base properties"""
	# Don't intercept properties that already start with underscore
	if property.begins_with("_"):
		return false  # Let normal property assignment continue
	
	var base_prop = "_" + property
	
	# Check if this is a managed property
	if base_prop in self:
		# set() will call _set("_power") which returns false, allowing normal access
		set(base_prop, value)
		return true
	
	return false  # Let normal property assignment continue

func _apply_modification_layers(property_name: String, base_value):
	"""Apply temporary effect modifications in layers"""
	var result = base_value
	var base_override: Variant = _static_base_override(property_name)
	if base_override != null:
		result = base_override
	
	# For arrays, duplicate to avoid modifying base
	if result is Array:
		result = result.duplicate()
	
	# Layer 1: Additive modifications
	for effect in temporary_effects:
		if effect.property_name == property_name and effect.modification_type == TemporaryEffect.ModificationType.ADDITIVE:
			result = _apply_additive_effect(result, effect)
	if result is int:
		for ability: StaticAbility in static_abilities:
			result += ability.stat_bonus(property_name)
	
	# Layer 2: Replacement effects (override everything)
	for effect in temporary_effects:
		if effect.property_name == property_name and effect.modification_type == TemporaryEffect.ModificationType.REPLACEMENT:
			result = effect.replacement_value
			break  # First replacement wins
	
	return result

func _apply_additive_effect(current_value, effect: TemporaryEffect):
	"""Apply an additive effect based on the value type"""
	if current_value is int:
		# For power, add the bonus
		return current_value + effect.power_bonus
	elif current_value is Array:
		# For keywords/types/subtypes, add to array
		if effect.keyword != "" and effect.keyword not in current_value:
			current_value.append(effect.keyword)
		elif effect.type_to_add != "":
			var card_type = CardData.stringToCardType(effect.type_to_add)
			if card_type not in current_value:
				current_value.append(card_type)
		elif effect.subtype_to_add != "" and effect.subtype_to_add not in current_value:
			current_value.append(effect.subtype_to_add)
	
	return current_value
	
func describe() -> String:
	var subtypes_str = ""
	if self.subtypes.size() > 0:
		subtypes_str = ", subtypes: [" + ", ".join(self.subtypes) + "]"
	
	var abilities_str = ""
	var total_abilities = triggered_abilities.size() + activated_abilities.size() + static_abilities.size() + replacement_abilities.size() + spell_effects.size()
	if total_abilities > 0:
		abilities_str = ", abilities: " + str(total_abilities)
	
	var additional_costs_str = ""
	if hasAdditionalCosts():
		additional_costs_str = ", additional costs: " + getAdditionalCostDescription()
	
	var types_str = getTypesAsString()
	
	return "Card(name: %s, goldCost: %d, types: %s%s, power/toughness: %d/%d%s%s, text: %s)" % [
		cardName,
		goldCost,
		types_str,
		subtypes_str,
		self.power,  # Use property accessor to get modified value
		self.toughness,
		abilities_str,
		additional_costs_str,
		text_box
	]
	
func getTypeAsString(card_type: CardType) -> String:
	"""Convert a single CardType enum to string"""
	return CardData.cardTypeToString(card_type)

# Static utility methods for CardType conversions
static func cardTypeToString(card_type: CardType) -> String:
	"""Convert a CardType enum to string - centralized conversion"""
	match card_type:
		CardType.CREATURE: return "Creature"
		CardType.SPELL: return "Spell"
		CardType.RELIC: return "Relic"
		CardType.LEGENDARY: return "Legendary"
		CardType.TOKEN: return "Token"
	return "Unknown"

static func stringToCardType(type_string: String) -> CardType:
	"""Convert a string to CardType enum - centralized conversion"""
	match type_string.strip_edges():
		"Creature": return CardType.CREATURE
		"Spell": return CardType.SPELL
		"Relic": return CardType.RELIC
		"Legendary": return CardType.LEGENDARY
		"Token": return CardType.TOKEN
	push_error("Unknown card type string: " + type_string)
	return CardType.CREATURE  # Default fallback

static func isValidCardTypeString(type_string: String) -> bool:
	"""Check if a string represents a valid card type"""
	match type_string.strip_edges():
		"Creature", "Spell", "Relic", "Legendary", "Token":
			return true
	return false

static func getAllCardTypeStrings() -> Array[String]:
	"""Get all valid card type strings for validation/UI purposes"""
	return ["Creature", "Spell", "Relic", "Legendary", "Token"]

func getTypesAsString() -> String:
	"""Get all types as a space-separated string"""
	var current_types = self.types  # Use property accessor
	if current_types.is_empty():
		return ""
	var type_strings: Array[String] = []
	for card_type in current_types:
		type_strings.append(getTypeAsString(card_type))
	return " ".join(type_strings)

func getSubtypesAsString() -> String:
	"""Get subtypes as a space-separated string"""
	var current_subtypes = self.subtypes  # Use property accessor
	if current_subtypes.is_empty():
		return ""
	return " ".join(current_subtypes)

func getFullTypeString() -> String:
	"""Get the full type string including subtypes (e.g., 'Boss Creature Goblin')"""
	var types_str = getTypesAsString()
	var subtype_str = getSubtypesAsString()
	if subtype_str != "":
		return types_str + " " + subtype_str
	return types_str

func hasType(card_type: CardType) -> bool:
	"""Check if this card has a specific type (including temporary types)"""
	return card_type in self.types  # Use property accessor

func hasSubtype(card_type: String) -> bool:
	"""Check if this card has a specific subtype (including temporary subtypes)"""
	return card_type in self.subtypes  # Use property accessor
	
func addType(card_type: CardType):
	"""Add a type to this card if it doesn't already have it"""
	if card_type not in _types:
		_types.append(card_type)
		dirty_data.emit()

func addSubtype(subtype: String):
	"""Add a subtype to this card if it doesn't already have it"""
	if subtype not in _subtypes:
		_subtypes.append(subtype)
		dirty_data.emit()

func removeType(card_type: CardType):
	"""Remove a type from this card"""
	if card_type in _types:
		_types.erase(card_type)
		dirty_data.emit()

func hasAdditionalCosts() -> bool:
	"""Check if this card has any additional costs beyond gold"""
	return not additionalCosts.is_empty()

func getAdditionalCosts() -> Array[Dictionary]:
	"""Get all additional costs for this card"""
	return additionalCosts.duplicate()

func addAdditionalCost(cost_data: Dictionary):
	"""Add an additional cost to this card"""
	additionalCosts.append(cost_data)

func hasCastingConditions() -> bool:
	"""Check if this card has any casting conditions"""
	return not castingConditions.is_empty()

func getCastingConditions() -> Array[String]:
	"""Get all casting conditions for this card"""
	return castingConditions.duplicate()

func addCastingCondition(condition: String):
	"""Add a casting condition to this card"""
	castingConditions.append(condition)

func getAdditionalCostDescription() -> String:
	"""Get a human-readable description of additional costs"""
	if additionalCosts.is_empty():
		return ""
	
	var descriptions: Array[String] = []
	for cost in additionalCosts:
		var desc = _formatAdditionalCostDescription(cost)
		if desc != "":
			descriptions.append(desc)
	
	return ", ".join(descriptions)

func _formatAdditionalCostDescription(cost_data: Dictionary) -> String:
	"""Format a single additional cost for display"""
	if not cost_data.has("cost_type"):
		return ""
	
	match cost_data.get("cost_type", ""):
		"SacrificePermanent":
			var count = cost_data.get("count", 1)
			var valid_card = cost_data.get("valid_card", "Card")
			return "Sacrifice %d %s" % [count, _formatValidCardDescription(valid_card)]
		_:
			return "Additional cost"

func _formatValidCardDescription(valid_card: String) -> String:
	"""Format ValidCard string for human reading"""
	# Convert "Card.YouCtrl+Goblin" to "Goblin you control"
	var parts = valid_card.split("+")
	var descriptors: Array[String] = []
	var has_you_ctrl = false
	
	for part in parts:
		if part.contains("YouCtrl"):
			has_you_ctrl = true
		elif part != "Card":
			descriptors.append(part)
	
	var result = " ".join(descriptors) if not descriptors.is_empty() else "permanent"
	if has_you_ctrl:
		result += " you control"
	
	return result


func reset_attack_tracking():
	"""Reset attack tracking at the start of turn"""
	hasAttackedThisTurn = false

func reset_turn_tracking():
	"""Reset all turn-based tracking (movement, attacks, etc.) at start of turn"""
	reset_attack_tracking()

# Temporary effects tracking methods
func add_temporary_effect(effect: TemporaryEffect):
	"""Add a temporary effect to this card"""
	temporary_effects.append(effect)

func subscribe_to_game_signals(host: Object):
	var game: MatchRuntime = MatchContext.from_host(host)
	"""Subscribe to game signals and register all abilities"""
	# Register all triggered abilities to game signals
	for ability in triggered_abilities:
		ability.register_to_game(game)
	
	# Register activated abilities (refresh-on-turn-start listener only)
	for ability in activated_abilities:
		ability.register_to_game(game)
	
	# Apply static abilities to game
	for ability in static_abilities:
		ability.apply_to_game(game)
	
	# Register replacement effects
	for ability in replacement_abilities:
		ability.apply_to_game(game)
	
	# Subscribe to end_of_turn for temporary effect cleanup
	# Note: All cards subscribe since they can gain temporary effects at any time
	if game.has_signal("end_of_turn"):
		if not game.is_connected("end_of_turn", _on_end_of_turn):
			game.end_of_turn.connect(_on_end_of_turn)

func unsubscribe_from_game_signals(host: Object):
	var game: MatchRuntime = MatchContext.from_host(host)
	"""Unsubscribe from game signals when card is removed"""
	if game and is_instance_valid(game):
		if game.has_signal("end_of_turn") and game.is_connected("end_of_turn", _on_end_of_turn):
			game.end_of_turn.disconnect(_on_end_of_turn)

func _on_end_of_turn(event_card_data: CardData = null):
	"""Handle end of turn cleanup for temporary effects"""
	var effects_to_remove = get_temporary_effects_by_duration(TemporaryEffect.Duration.END_OF_TURN)
	
	if effects_to_remove.size() > 0:
		print("  🗑️ [CARDDATA] ", cardName, " removing ", effects_to_remove.size(), " end-of-turn effect(s)")
		
		for effect in effects_to_remove:
			clear_temporary_effect(effect)
		
		dirty_data.emit()

func _on_zone_changed(from_zone: GameZone.e, to_zone: GameZone.e) -> void:
	if GameZone.is_in_play(from_zone) and not GameZone.is_in_play(to_zone):
		clear_non_permanent_temporary_effects()
		x_value = 0

func has_temporary_effects() -> bool:
	"""Check if this card has any temporary effects"""
	return temporary_effects.size() > 0

func has_temporary_effect(effect_type: EffectType.Type) -> bool:
	"""Check if this card has a temporary effect of a specific type"""
	for effect in temporary_effects:
		if effect.matches_type(effect_type):
			return true
	return false

func get_temporary_effects_by_duration(duration: TemporaryEffect.Duration) -> Array[TemporaryEffect]:
	"""Get all temporary effects with a specific duration"""
	var matching_effects: Array[TemporaryEffect] = []
	for effect in temporary_effects:
		if effect.matches_duration(duration):
			matching_effects.append(effect)
	return matching_effects

func clear_temporary_effect(effect: TemporaryEffect) -> void:
	"""Remove a specific temporary effect from this card"""
	var toughness_before: int = self.toughness
	temporary_effects.erase(effect)
	var lost_bonus_health: int = maxi(0, toughness_before - int(self.toughness))
	damage = maxi(0, damage - lost_bonus_health)

func clear_non_permanent_temporary_effects() -> void:
	"""Clear effects on leaving play, retaining permanent effects and base properties."""
	var effects_to_remove: Array[TemporaryEffect] = []
	for effect: TemporaryEffect in temporary_effects:
		if effect.duration != TemporaryEffect.Duration.PERMANENT:
			effects_to_remove.append(effect)
	if effects_to_remove.is_empty():
		return
	for effect: TemporaryEffect in effects_to_remove:
		clear_temporary_effect(effect)
	dirty_data.emit()

## Ability management methods

func add_ability(ability: CardAbility):
	"""Add an ability to this card - routes to appropriate array based on type"""
	if ability is TriggeredAbility:
		triggered_abilities.append(ability)
	elif ability is ActivatedAbility:
		activated_abilities.append(ability)
	elif ability is ReplacementAbility:
		replacement_abilities.append(ability)
	elif ability is StaticAbility:
		static_abilities.append(ability)
	else:
		push_warning("Unknown ability type: " + str(ability))
	dirty_data.emit()

func get_all_abilities() -> Array[CardAbility]:
	"""Get all abilities combined (for backward compatibility)
	Note: Does not include spell_effects, which are stored as dictionaries"""
	var all_abilities: Array[CardAbility] = []
	all_abilities.append_array(triggered_abilities)
	all_abilities.append_array(activated_abilities)
	all_abilities.append_array(static_abilities)
	all_abilities.append_array(replacement_abilities)
	return all_abilities

func add_keyword(keyword: String):
	"""Add a keyword ability to this card"""
	if keyword not in _keywords:
		_keywords.append(keyword)
		dirty_data.emit()

func remove_keyword(keyword: String) -> void:
	"""Remove the base keyword and any keyword grants currently on this card."""
	if keyword == "Elusive":
		_legacy_elusive_normalized = true
	var changed: bool = _keywords.has(keyword)
	_keywords.erase(keyword)
	printed_keywords.erase(keyword)
	for effect: TemporaryEffect in temporary_effects.duplicate():
		if effect.property_name == "keywords" and effect.matches_keyword(keyword):
			clear_temporary_effect(effect)
			changed = true
	if changed:
		dirty_data.emit()

func has_keyword(keyword: String) -> bool:
	"""Check if this card has a specific keyword (including temporary ones)"""
	return keyword in self.keywords  # Property accessor automatically includes temp effects
