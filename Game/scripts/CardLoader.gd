extends Node
class_name CardLoader

const DslValidator = preload("res://Game/scripts/CardDslValidator.gd")
## Per-card failure state: nested parsers retain their existing return types.
const INVALID_DSL_META: StringName = &"_card_loader_invalid_dsl"
const DELAYED_CONTROL_FIELDS: Array[String] = [
	"Bind", "TriggerEvent", "Effect", "TriggerValid", "TriggerLocation", "LingeringText",
	"Timing", "Recipient", "AmountFrom", "Lifetime", "RemoveOnCapture", "ResolutionCondition", "CancelTrigger",
]
const PHASE_EVENTS: Dictionary = {
	"EndOfTurn": TriggeredAbility.GameEventType.END_OF_TURN,
	"BeginningOfTurn": TriggeredAbility.GameEventType.BEGINNING_OF_TURN,
	"CardDrawn": TriggeredAbility.GameEventType.CARD_DRAWN,
	"CardDies": TriggeredAbility.GameEventType.CARD_DIED,
	"EndOfCombat": TriggeredAbility.GameEventType.END_OF_COMBAT,
	"FightWon": TriggeredAbility.GameEventType.FIGHT_WON,
}

enum Archetype {
	UNKNOWN,
	PUNGLYND,
	NECROMANCER,
	MAMORIGAMI,
	# Add more archetypes as new folders are created
}

var cardData: Array[CardData] = []
var extraDeckCardData: Array[CardData] = []
var tokensData: Array[CardData] = []
var opponentCards: Array[CardData] = []

# Dictionary mapping Archetype enum to Array[CardData]
var archetype_pools: Dictionary = {}

# Named sub-pools that aren't playable archetypes (e.g. effect reward pools)
# Keyed by folder name string. Cards here are NOT added to cardData.
var card_pools: Dictionary = {}  # String → Array[CardData]

func _ready():
	# Initialize archetype pools with properly typed arrays
	for archetype in Archetype.values():
		var pool: Array[CardData] = []
		archetype_pools[archetype] = pool
	# Initialize named card pools
	card_pools["Punglynd_Corrupted"] = []
	load_all_cards()

func _parse_refresh(card: CardData) -> bool:
	var seen: Dictionary = {}
	for part: String in card.refresh_condition.split("|"):
		var pieces: PackedStringArray = part.split("$", true, 1)
		if pieces.size() != 2:
			push_error("CardLoader: malformed Refresh on " + card.cardName)
			return false
		var key: String = pieces[0].strip_edges()
		var value: String = pieces[1].strip_edges()
		if key in seen:
			push_error("CardLoader: duplicate Refresh parameter '" + key + "' on " + card.cardName)
			return false
		seen[key] = true
		match key:
			"Mode":
				if value not in ["LoseHeartOrArmor", "TurnStart"]:
					push_error("CardLoader: unsupported Refresh mode '" + value + "' on " + card.cardName)
					return false
				card.refresh_event = value
			"ValidPlayer":
				if value != "Player" or card.refresh_event == "TurnStart":
					push_error("CardLoader: unsupported Refresh ValidPlayer '" + value + "' on " + card.cardName)
					return false
				card.refresh_player_filter = value
			_:
				push_error("CardLoader: unsupported Refresh parameter '" + key + "' on " + card.cardName)
				return false
	if card.refresh_event.is_empty():
		push_error("CardLoader: missing Refresh mode on " + card.cardName)
		return false
	return true

# Parse card data from text content (can be from file or string)
func parse_card_data(card_text: String) -> CardData:
	var card_data = CardData.new()
	var properties = {}
	
	# Parse the text line by line
	var lines = card_text.split("\n")
	var card_text_started = false
	var card_text_content = []
	
	for i in range(lines.size()):
		var line = lines[i].strip_edges()
		
		# If we've started reading CardText, collect all remaining lines
		if card_text_started:
			card_text_content.append(lines[i])  # Keep original formatting/indentation
			continue
			
		if line.is_empty():
			continue
			
		# Check if this line starts CardText
		if line.begins_with("CardText:"):
			card_text_started = true
			# Get the text after "CardText:" on the same line (if any)
			var first_line = line.substr(9).strip_edges()
			if not first_line.is_empty():
				card_text_content.append(first_line)
			continue

		# Unlike CardText, the optional compact text is a single-line field.
		if line.begins_with("CardTextSmall:"):
			properties["CardTextSmall"] = line.substr(14).strip_edges()
			continue
			
		# Parse key:value pairs for non-CardText lines
		if ":" in line:
			var parts = line.split(":", false, 1)
			if parts.size() >= 2:
				var key = parts[0].strip_edges()
				var value = parts[1].strip_edges()
				
				# Handle keys that can have multiple values (store as array)
				if key in ["SVar", "T", "R", "AA", "A", "K", "E", "S", "CC", "DV", "Q", "AC", "AC$"]:
					if not properties.has(key):
						properties[key] = []
					properties[key].append(value if key == "K" else DslValidator.normalize(value))
				else:
					properties[key] = value
	
	# Set card properties
	if "Name" in properties:
		card_data.cardName = properties["Name"]
	var dsl_error: String = DslValidator.validate(properties, self)
	if not dsl_error.is_empty():
		push_error("CardLoader: " + dsl_error + " on " + card_data.cardName)
		return null
	
	if "ManaCost" in properties:
		var printed_cost: String = properties["ManaCost"]
		while printed_cost.ends_with("X"):
			card_data.x_cost_count += 1
			printed_cost = printed_cost.left(-1)
		if not printed_cost.is_empty() and (not printed_cost.is_valid_int() or int(printed_cost) < 0):
			push_error("CardLoader: invalid ManaCost on " + card_data.cardName)
			return null
		if printed_cost.is_empty() and card_data.x_cost_count == 0:
			push_error("CardLoader: invalid ManaCost on " + card_data.cardName)
			return null
		card_data.goldCost = int(printed_cost) if not printed_cost.is_empty() else 0
	if "MaxX" in properties:
		var maximum: String = properties["MaxX"]
		if not maximum.is_valid_int() or int(maximum) < 0 or card_data.x_cost_count == 0:
			push_error("CardLoader: invalid MaxX on " + card_data.cardName)
			return null
		card_data.max_x = int(maximum)
	if "MinX" in properties:
		var minimum: String = properties["MinX"]
		if not minimum.is_valid_int() or int(minimum) < 0 or card_data.x_cost_count == 0:
			push_error("CardLoader: invalid MinX on " + card_data.cardName)
			return null
		card_data.min_x = int(minimum)
		if card_data.max_x >= 0 and card_data.min_x > card_data.max_x:
			push_error("CardLoader: MinX exceeds MaxX on " + card_data.cardName)
			return null
	
	if "Power" in properties:
		var printed_power: String = properties["Power"]
		card_data.power_is_x = printed_power.ends_with("X")
		if printed_power.ends_with("*Paid.Sacrifices"):
			var coefficient: String = printed_power.trim_suffix("*Paid.Sacrifices")
			if not _is_unsigned_decimal(coefficient):
				push_error("CardLoader: invalid Power on " + card_data.cardName)
				return null
			card_data.power_sacrifice_coefficient = int(coefficient)
		elif card_data.power_is_x:
			var coefficient: String = printed_power.left(-1)
			if not coefficient.is_empty() and not _is_unsigned_decimal(coefficient):
				push_error("CardLoader: invalid Power on " + card_data.cardName)
				return null
			card_data.power_x_coefficient = int(coefficient) if not coefficient.is_empty() else 1
		else:
			card_data.power = int(properties["Power"])
	if "Toughness" in properties:
		var printed_toughness: String = properties["Toughness"]
		card_data.toughness_is_x = printed_toughness.ends_with("X")
		if printed_toughness.ends_with("*Paid.Sacrifices"):
			var coefficient: String = printed_toughness.trim_suffix("*Paid.Sacrifices")
			if not _is_unsigned_decimal(coefficient):
				push_error("CardLoader: invalid Toughness on " + card_data.cardName)
				return null
			card_data.toughness_sacrifice_coefficient = int(coefficient)
		elif card_data.toughness_is_x:
			var coefficient: String = printed_toughness.left(-1)
			if not coefficient.is_empty() and not _is_unsigned_decimal(coefficient):
				push_error("CardLoader: invalid Toughness on " + card_data.cardName)
				return null
			card_data.toughness_x_coefficient = int(coefficient) if not coefficient.is_empty() else 1
		else:
			card_data.toughness = int(properties["Toughness"])
	
	if "Color" in properties:
		var color_parts = properties["Color"].split(",")
		for color_str in color_parts:
			var color = _parse_color(color_str.strip_edges())
			if color != CardData.CardColor.NONE:
				card_data.colors.append(color)
	
	if "Rarity" in properties:
		card_data.rarity = _parse_rarity(properties["Rarity"])
	
	if "Durability" in properties:
		card_data.durability = int(properties["Durability"])
	
	if "Countdown" in properties:
		card_data.countdown = int(properties["Countdown"])
	if "Refresh" in properties:
		card_data.refresh_condition = properties["Refresh"]
		if not _parse_refresh(card_data):
			return null
	if "RefreshValue" in properties:
		var refresh_value: String = properties["RefreshValue"]
		if not refresh_value.is_valid_int() or int(refresh_value) < 1:
			push_error("CardLoader: invalid RefreshValue on " + card_data.cardName)
			return null
		card_data.refresh_base = int(refresh_value)
	if "LocationBackground" in properties:
		var value: String = properties["LocationBackground"].to_lower()
		if value in ["true", "false"]:
			card_data.location_background = value == "true"
		else:
			push_error("CardLoader: invalid LocationBackground value '" + value + "'")
	for keyword: String in properties.get("K", []):
		var printed_keyword: String = keyword.strip_edges()
		card_data.add_keyword(printed_keyword)
		if printed_keyword not in card_data.printed_keywords:
			card_data.printed_keywords.append(printed_keyword)
	for query_line: String in properties.get("Q", []):
		var query_parts: Array = Array(query_line.split(" | "))
		var query: Dictionary = _parse_effect_parameters_from_parts(query_parts)
		if query.get("Zone", "") != "Graveyard.Controller" \
				or query.get("Add", "") != "TrackedExile" \
				or query.get("Scope", "") != "SameControllerAtLocationOrGeneral":
			push_error("CardLoader: unsupported zone query modifier on " + card_data.cardName)
			continue
		card_data.zone_query_modifiers.append(query)
	for display_line: String in properties.get("DV", []):
		var display_parts: PackedStringArray = display_line.split("$", false, 1)
		if display_parts.size() != 2:
			push_warning("CardLoader: malformed display value on " + card_data.cardName)
			continue
		var display_name: String = display_parts[0].strip_edges()
		var display_definition: PackedStringArray = display_parts[1].strip_edges().split(" | ")
		if display_definition.is_empty():
			continue
		var display_parameter_parts: Array = []
		for part: String in display_definition.slice(1):
			display_parameter_parts.append(part)
		var display_query: Dictionary = _parse_effect_parameters_from_parts(display_parameter_parts)
		display_query["Query"] = display_definition[0].strip_edges()
		display_query["Name"] = display_name
		card_data.display_values.append(display_query)
	
	if "CardTextSmall" in properties:
		card_data.text_box_small = properties["CardTextSmall"]

	# Set CardText from collected content
	if card_text_content.size() > 0:
		card_data.text_box = "\n".join(card_text_content).strip_edges()
	_normalize_legacy_elusive(card_data)
	
	# Parse types and subtypes
	if "Types" in properties:
		var types_text = properties["Types"]
		var type_parts = types_text.split(" ")
		
		# Parse all types (can have multiple types like "Boss Creature")
		for i in range(type_parts.size()):
			var type_part = type_parts[i].strip_edges()
			if type_part == "Lingering":
				push_error("CardLoader: Lingering is not a card type on " + card_data.cardName)
				return null
			if CardData.isValidCardTypeString(type_part):
				# Use centralized conversion method
				var card_type = CardData.stringToCardType(type_part)
				card_data.addType(card_type)
			else:
				# If it's not a main type, treat it as a subtype
				if type_part != "" and card_data._subtypes.size() < 3:
					card_data.addSubtype(type_part)
	
	# Parse abilities
	var abilities = parse_abilities(properties, card_data)
	if card_data.has_meta(INVALID_DSL_META):
		return null
	for ability in abilities:
		if ability:
			var validation_error: String = DslValidator.validate_ability(ability)
			if not validation_error.is_empty():
				push_error("CardLoader: " + validation_error + " on " + card_data.cardName)
				return null
			card_data.add_ability(ability)
	
	# Add automatic triggered abilities for special keywords
	_add_keyword_triggered_abilities(card_data)
	
	# Let keywords (e.g. Exhaust) reconfigure abilities already attached to this card
	KeywordRegistry.apply_existing_ability_configuration(card_data)
	
	# Parse additional costs
	card_data.additionalCosts = parse_additional_costs(properties)
	for cost: Dictionary in card_data.additionalCosts:
		if cost.has("invalid_recycle_cost") or (cost.get("cost_type", "") == "Recycle" and card_data.x_cost_count == 0):
			push_error("CardLoader: invalid Recycle casting cost on " + card_data.cardName)
			return null
	
	# Parse casting conditions
	card_data.castingConditions = parse_casting_conditions(properties)
	
	# Parse spell effects (for spell cards)
	if card_data.hasType(CardData.CardType.SPELL):
		var svar_effects_for_spell = _build_svar_effects(properties, card_data)
		card_data.spell_effects = parse_spell_effects(properties, card_data, svar_effects_for_spell)
		if card_data.has_meta(INVALID_DSL_META):
			return null
		for instruction: Dictionary in card_data.spell_effects:
			var validation_error: String = DslValidator.validate_instruction(
				instruction["effect_type"], instruction["effect_parameters"])
			if not validation_error.is_empty():
				push_error("CardLoader: E: " + validation_error + " on " + card_data.cardName)
				return null
	card_data.location_choice = properties.get("LocationChoice", "")
	card_data.general_timing = properties.get("GeneralTiming", "BeforeLieutenants")
	if card_data.general_timing not in ["BeforeLieutenants", "AfterLieutenants"]:
		push_error("CardLoader: invalid GeneralTiming '%s' on %s" % [card_data.general_timing, card_data.cardName])
		return null
	if properties.has("LingeringTrigger") or properties.has("LingeringRemoveOnCapture"):
		push_error("CardLoader: obsolete Lingering card fields on " + card_data.cardName)
		return null
	
	card_data.capture_original_stats()
	return card_data

# Parse spell effects from card properties
func parse_spell_effects(properties: Dictionary, card_data: CardData, svar_effects: Dictionary = {}) -> Array[Dictionary]:
	var spell_effects: Array[Dictionary] = []
	
	# Look for E: lines (Effect lines for spells)
	if properties.has("E"):
		var effect_lines = properties["E"]
		# Handle both single string and array of strings
		if typeof(effect_lines) == TYPE_STRING:
			effect_lines = [effect_lines]
		
		for effect_line in effect_lines:
			var effect_dict = parse_single_spell_effect(effect_line, card_data, svar_effects)
			if effect_dict:
				spell_effects.append(effect_dict)
	
	return spell_effects

# Parse a single spell effect line (same parsing as triggered abilities)
func parse_single_spell_effect(effect_text: String, card_data: CardData, svar_effects: Dictionary = {}) -> Dictionary:
	var effect_type_str: String = ""
	
	# Remove the initial "$ " if present
	if effect_text.begins_with("$ "):
		effect_text = effect_text.substr(2)
	
	var parts = effect_text.split(" | ")
	
	# First pass: detect effect type
	for part in parts:
		part = part.strip_edges()
		if EffectType.is_valid_string(part):
			effect_type_str = part
			break
	
	# Special handling for CreateDelayedEffect - parse nested effect at load time
	if effect_type_str == "CreateDelayedEffect":
		var delayed: Dictionary = _parse_create_delayed_effect_dict(parts, card_data)
		if not delayed.is_empty():
			_embed_continuations(delayed["effect_parameters"], svar_effects)
		return delayed
	
	# Standard effect parsing - use shared parameter parser
	var parameters = _parse_effect_parameters_from_parts(parts)
	
	if effect_type_str.is_empty():
		return {}
	
	# Validate effect type before converting
	if not _is_valid_effect_type(effect_type_str):
		push_error("❌ [CARD LOAD ERROR] Invalid effect type '" + effect_type_str + "' in spell effect for card: " + card_data.cardName)
		push_error("   Valid types: DealDamage, Pump, Draw, CreateToken, CreateCard, Cast, AddType, AddKeyword, MoveCard, SwitchPositions, etc.")
		return {}
	
	# Embed sub-ability chain if SVars are available
	if not svar_effects.is_empty():
		_embed_continuations(parameters, svar_effects)
	
	# Convert to EffectType enum
	var effect_type = EffectType.string_to_type(effect_type_str)
	
	# Return simple dictionary with effect type and parameters
	return {
		"effect_type": effect_type,
		"effect_parameters": parameters
	}

# Shared helper to parse effect parameters from parts array
func _parse_effect_parameters_from_parts(parts: Array) -> Dictionary:
	"""Extract effect parameters from parts array (used by both SVar and spell effect parsing)"""
	var parameters: Dictionary = {}
	
	for part in parts:
		part = part.strip_edges()
		var separator: int = part.find("$")
		if separator < 0:
			continue
		var raw_value: String = part.substr(separator + 1)
		var spaced_value: String = raw_value.strip_edges()
		match part.substr(0, separator):
			"ValidTgts", "ValidTargets":
				parameters["ValidTargets"] = spaced_value
			"AlternativeValidTgts", "AlternativeValidTargets":
				parameters["AlternativeValidTargets"] = spaced_value
			"SourceValidTargets":
				parameters["SourceValidTargets"] = raw_value.strip_edges()
			"ValidCards":
				parameters["ValidCards"] = spaced_value
			"ValidCard":
				parameters["ValidCard"] = spaced_value
			"ForEach":
				parameters["ForEach"] = spaced_value
			"TokenScript":
				parameters["TokenScript"] = spaced_value
			"NumCards":
				parameters["NumCards"] = spaced_value
			"NumCard":
				var count: String = spaced_value.strip_edges()
				parameters["NumCard"] = int(count) if count.is_valid_int() else count
			"Location":
				parameters["Location"] = spaced_value.strip_edges()
			"NumDmg":
				var val: String = spaced_value.strip_edges()
				parameters["NumDamage"] = int(val) if val.is_valid_int() else val
			"Strongest":
				var value: String = spaced_value.to_lower()
				if value in ["true", "false"]:
					parameters["Strongest"] = value == "true"
				else:
					push_error("CardLoader: invalid Strongest value '" + value + "'")
					parameters["Strongest"] = value
			"Num":
				parameters["Num"] = spaced_value
			"Pow":
				var power_bonus: String = spaced_value.strip_edges()
				parameters["PowerBonus"] = int(power_bonus) if power_bonus.is_valid_int() else power_bonus
			"PowerBonus":
				parameters["PowerBonus"] = spaced_value.strip_edges()
			"ToughnessBonus":
				parameters["ToughnessBonus"] = spaced_value.strip_edges()
			"CountValid":
				parameters["CountValid"] = raw_value.strip_edges()
			"Pool":
				parameters["Pool"] = spaced_value
			"Type":
				parameters["Type"] = spaced_value
			"Parameter":
				parameters["Parameter"] = spaced_value.strip_edges()
			"Types":
				parameters["Types"] = spaced_value
			"Colors":
				parameters["Colors"] = spaced_value
			"KW":
				parameters["KW"] = spaced_value.strip_edges()
			"Art":
				parameters["Art"] = spaced_value.strip_edges()
			"Amount":
				parameters["Amount"] = spaced_value
			"AmountFrom":
				parameters["AmountFrom"] = raw_value.strip_edges()
			"Timing":
				parameters["Timing"] = raw_value.strip_edges()
			"Recipient":
				parameters["Recipient"] = raw_value.strip_edges()
			"Target":
				parameters["Target"] = spaced_value
			"Defined":
				parameters["Defined"] = spaced_value
			"Duration":
				parameters["Duration"] = spaced_value
			"Origin":
				parameters["Origin"] = spaced_value
			"Destination":
				parameters["Destination"] = spaced_value
			"Zone":
				parameters["Zone"] = raw_value.strip_edges()
			"Add":
				parameters["Add"] = raw_value.strip_edges()
			"Scope":
				parameters["Scope"] = raw_value.strip_edges()
			"Choice":
				parameters["Choice"] = spaced_value
			"ChoiceMode":
				parameters["ChoiceMode"] = raw_value.strip_edges()
			"ChoiceMin":
				parameters["ChoiceMin"] = raw_value.strip_edges()
			"ChoiceMax":
				parameters["ChoiceMax"] = raw_value.strip_edges()
			"Cause":
				parameters["Cause"] = spaced_value.strip_edges()
			"Condition":
				parameters["Condition"] = spaced_value
			"Modif":
				parameters["Modif"] = spaced_value
			"Mandatory":
				parameters["Mandatory"] = spaced_value.strip_edges().to_lower() != "false"
			"Optional":
				parameters["Optional"] = raw_value.strip_edges().to_lower() == "true"
			"Archetype":
				parameters["Archetype"] = spaced_value
			"AlternativeResolve":
				parameters["alternativeResolve"] = spaced_value
			"IfNotFound":
				parameters["alternativeResolve"] = spaced_value
			"FollowUp":
				parameters["followUp"] = spaced_value
			"IfPaid":
				parameters["ifPaid"] = spaced_value
			"IfYouDo":
				parameters["subAbility"] = spaced_value.strip_edges()
				parameters["subAbility_mode"] = "if_success"
			"WhenYouDo":
				parameters["subAbility"] = spaced_value.strip_edges()
				parameters["subAbility_mode"] = "when_success"
			"IfYouDont":
				parameters["subAbility"] = spaced_value.strip_edges()
				parameters["subAbility_mode"] = "if_failure"
			"SubAbility":
				parameters["subAbility"] = spaced_value
			"Affected":
				parameters["Affected"] = spaced_value
			"TrackExile":
				var value: String = spaced_value.strip_edges().to_lower()
				if value in ["true", "false"]:
					parameters["TrackExile"] = value == "true"
				else:
					push_error("CardLoader: invalid TrackExile value '" + value + "'")
			"RefreshReward":
				var value: String = raw_value.strip_edges().to_lower()
				if value in ["true", "false"]:
					parameters["RefreshReward"] = value == "true"
				else:
					push_error("CardLoader: invalid RefreshReward value '" + value + "'")
					parameters["RefreshReward"] = value
			"TargetCondition":
				parameters["TargetCondition"] = spaced_value
			_:
				if part.begins_with("Alternative"):
					var alternative_parts: PackedStringArray = part.split("$", false, 1)
					if alternative_parts.size() == 2:
						parameters[alternative_parts[0].strip_edges()] = alternative_parts[1].strip_edges()
	
	return parameters

# Helper to parse CreateDelayedEffect for spell effects (returns Dictionary)
func _parse_create_delayed_effect_dict(parts: Array, card_data: CardData) -> Dictionary:
	var controls: Dictionary = {}
	var specs: Array[Dictionary] = []
	var bound_parameters: Dictionary = {}
	for raw_part: Variant in parts:
		var part: String = str(raw_part).strip_edges()
		if part == "CreateDelayedEffect":
			continue
		var pair: PackedStringArray = part.split("$", true, 1)
		if pair.size() != 2 or pair[1].strip_edges().is_empty():
			return _invalid_delayed_dsl("malformed field " + part, card_data)
		var key: String = pair[0].strip_edges()
		var value: String = pair[1].strip_edges()
		if key == "Bind":
			var binding: Dictionary = _parse_delayed_binding(value)
			if binding.is_empty():
				return _invalid_delayed_dsl("invalid Bind$ " + value, card_data)
			if bound_parameters.has(binding["parameter"]):
				return _invalid_delayed_dsl("duplicate binding for " + binding["parameter"], card_data)
			bound_parameters[binding["parameter"]] = true
			specs.append(binding)
		elif key in DELAYED_CONTROL_FIELDS:
			if controls.has(key):
				return _invalid_delayed_dsl("duplicate " + key, card_data)
			controls[key] = value
		elif _parse_effect_parameters_from_parts([part]).is_empty():
			return _invalid_delayed_dsl("unsupported field " + key, card_data)
	var trigger_name: String = controls.get("TriggerEvent", "")
	if trigger_name not in ["EndOfTurn", "BeginningOfTurn", "CardDrawn", "EndOfCombat", "CardDies",
			"ControllerWinsCombat", "CombatCompleted", "PlayerTurnResourcesReady", "OpponentTurnResourcesReady"]:
		return _invalid_delayed_dsl("unsupported TriggerEvent$ " + trigger_name, card_data)
	var nested_type: String = controls.get("Effect", "")
	if not _is_valid_effect_type(nested_type) or not EffectFactory.supports(EffectType.string_to_type(nested_type)):
		return _invalid_delayed_dsl("unsupported or missing Effect$ " + nested_type, card_data)
	if controls.get("Timing", "Trigger") not in ["Trigger", "EndOfTurn", "BeginningOfTurn", "NextTurn"]:
		return _invalid_delayed_dsl("unsupported Timing$", card_data)
	if controls.get("Recipient", "Controller") not in ["Controller", "OpponentAtLocation", "Player", "LieutenantAtLocation"]:
		return _invalid_delayed_dsl("unsupported Recipient$", card_data)
	if controls.get("Lifetime", "OnceThisTurn") not in ["Once", "OnceThisTurn", "EndOfTurn"]:
		return _invalid_delayed_dsl("unsupported Lifetime$", card_data)
	if controls.get("CancelTrigger", "") not in ["", "EndOfTurn"]:
		return _invalid_delayed_dsl("unsupported CancelTrigger$", card_data)
	if controls.has("CancelTrigger") and trigger_name == "EndOfTurn":
		return _invalid_delayed_dsl("CancelTrigger$ EndOfTurn requires a different primary trigger", card_data)
	if controls.has("ResolutionCondition") and (trigger_name != "CombatCompleted" \
			or controls["ResolutionCondition"] != "ControllerWonCombat"):
		return _invalid_delayed_dsl("unsupported delayed ResolutionCondition$", card_data)
	var remove_on_capture: String = str(controls.get("RemoveOnCapture", "False")).to_lower()
	if remove_on_capture not in ["true", "false"]:
		return _invalid_delayed_dsl("RemoveOnCapture$ requires True or False", card_data)
	if controls.get("TriggerLocation", "") not in ["", "Source"]:
		return _invalid_delayed_dsl("TriggerLocation$ supports only Source", card_data)
	if controls.get("TriggerLocation", "") == "Source" and trigger_name not in [
			"CardDies", "EndOfCombat", "ControllerWinsCombat", "CombatCompleted"]:
		return _invalid_delayed_dsl("TriggerLocation$ Source requires a location-bearing event", card_data)
	if controls.has("TriggerValid") and trigger_name not in ["CardDies", "CardDrawn"]:
		return _invalid_delayed_dsl("TriggerValid$ requires CardDies or CardDrawn", card_data)
	var nested_parameters: Dictionary = _parse_effect_parameters_from_parts(parts)
	if nested_parameters.has("Location") and nested_parameters["Location"] != "Source":
		return _invalid_delayed_dsl("Location$ supports only Source", card_data)
	if trigger_name == "ControllerWinsCombat" and controls.get("TriggerLocation", "") != "Source" \
			and nested_parameters.get("Location", "") != "Source":
		return _invalid_delayed_dsl("ControllerWinsCombat requires Location$ Source or TriggerLocation$ Source", card_data)
	if controls.has("AmountFrom"):
		if bound_parameters.has("Amount"):
			return _invalid_delayed_dsl("AmountFrom$ conflicts with Bind$ Amount", card_data)
		var amount_binding: Dictionary = _parse_delayed_binding("Amount:Trigger:" + controls["AmountFrom"])
		if amount_binding.is_empty():
			return _invalid_delayed_dsl("unsupported AmountFrom$", card_data)
		specs.append(amount_binding)
	for binding: Dictionary in specs:
		if binding["kind"] == "CombatDecision" and (trigger_name not in ["ControllerWinsCombat", "CombatCompleted"] \
				or binding["phase"] == LingeringEffect.BindingPhase.SCHEDULE):
			return _invalid_delayed_dsl("CombatDecision binding requires a combat decision trigger and Trigger/Resolution phase", card_data)
	var named_timing: bool = trigger_name in ["ControllerWinsCombat", "CombatCompleted",
		"PlayerTurnResourcesReady", "OpponentTurnResourcesReady"]
	var trigger_event: TriggeredAbility.GameEventType = TriggeredAbility.GameEventType.END_OF_COMBAT \
		if named_timing else parse_game_event_from_string(trigger_name)
	var parameters: Dictionary = {
		"TriggerEvent": trigger_event,
		"TriggerEventName": trigger_name,
		"NestedEffectType": EffectType.string_to_type(nested_type),
		"NestedParameters": nested_parameters,
		"TriggerValid": controls.get("TriggerValid", ""),
		"TriggerLocation": controls.get("TriggerLocation", ""),
		"LingeringText": controls.get("LingeringText", ""),
		"CombatLingering": trigger_name == "ControllerWinsCombat",
		"Timing": controls.get("Timing", "Trigger"),
		"Recipient": controls.get("Recipient", "Controller"),
		"Lifetime": controls.get("Lifetime", ""),
		"ResolutionCondition": controls.get("ResolutionCondition", ""),
		"RemoveOnCapture": remove_on_capture == "true",
		"CancelTrigger": controls.get("CancelTrigger", ""),
		"BindingSpecifications": specs,
	}
	return {"effect_type": EffectType.Type.CREATE_DELAYED_EFFECT, "effect_parameters": parameters}

func _parse_delayed_binding(text: String) -> Dictionary:
	var fields: PackedStringArray = text.split(":", true, 2)
	if fields.size() != 3:
		return {}
	var parameter: String = fields[0].strip_edges()
	parameter = {"NumDmg": "NumDamage", "Pow": "PowerBonus"}.get(parameter, parameter)
	if parameter not in ["Amount", "NumCard", "NumCards", "Num", "NumDamage",
			"PowerBonus", "ToughnessBonus", "TokenScript", "Types", "KW", "Duration"]:
		return {}
	var phases: Dictionary = {"Schedule": LingeringEffect.BindingPhase.SCHEDULE,
		"Trigger": LingeringEffect.BindingPhase.TRIGGER, "Resolution": LingeringEffect.BindingPhase.RESOLUTION}
	var phase_name: String = fields[1].strip_edges()
	if not phases.has(phase_name):
		return {}
	var expression: String = fields[2].strip_edges()
	var binding: Dictionary = {"parameter": parameter, "phase": phases[phase_name]}
	if expression.is_valid_int():
		binding.merge({"kind": "Constant", "value": int(expression)})
	elif expression.begins_with("Literal<") and expression.ends_with(">") and expression.length() > 9:
		binding.merge({"kind": "Constant", "value": expression.substr(8, expression.length() - 9)})
	elif expression in ["Card.Source.Power", "Card.SourceTarget.Power", "Card.Remembered.Power",
			"Card.Remembered.Toughness", "FightsWonThisTurn"]:
		binding.merge({"kind": "Formula", "value": expression})
	elif expression in ["CombatDecision.OpponentLifeDamage", "HalfUp<CombatDecision.OpponentLifeDamage>"]:
		binding.merge({"kind": "CombatDecision", "value": "CombatDecision.OpponentLifeDamage"})
		if expression.begins_with("HalfUp<"):
			binding["operation"] = "HalfUp"
	elif expression.begins_with("Event.") or expression.begins_with("Schedule."):
		var path: String = expression.substr(expression.find(".") + 1)
		for component: String in path.split("."):
			if not component.is_valid_identifier():
				return {}
		if expression.begins_with("Schedule.") and phases[phase_name] != LingeringEffect.BindingPhase.SCHEDULE:
			path = "ScheduleContext." + path
		binding.merge({"kind": "Context", "value": path})
	else:
		return {}
	if binding["kind"] == "Constant" and not LingeringEffect.binding_value_matches(parameter, binding["value"]):
		return {}
	if parameter in ["TokenScript", "Types", "KW", "Duration"] and binding["kind"] in ["Formula", "CombatDecision"]:
		return {}
	return binding

func _invalid_delayed_dsl(message: String, card: CardData) -> Dictionary:
	card.set_meta(INVALID_DSL_META, true)
	push_error("CardLoader: CreateDelayedEffect " + message + " on " + card.cardName)
	return {}

# Parse abilities from card properties
func parse_abilities(properties: Dictionary, card_data: CardData) -> Array[CardAbility]:
	var abilities: Array[CardAbility] = []
	var svar_effects: Dictionary = _build_svar_effects(properties, card_data)
	if card_data.has_meta(INVALID_DSL_META):
		return abilities
	
	# Second pass: parse triggered abilities and activated abilities
	for key in properties.keys():
		if key == "S":
			for line: String in properties[key]:
				var parts: PackedStringArray = line.split(" | ")
				var parameters: Dictionary = _parse_effect_parameters_from_parts(Array(parts).slice(1))
				if parts[0] == "AB$ SetBaseStats":
					if parameters.get("Zone", "") != "Graveyard.Controller" or parameters.get("CountValid", "") not in ["Creature", "Card"]:
						push_error("Unsupported SetBaseStats query: " + line)
						card_data.set_meta(INVALID_DSL_META, true)
						continue
					var base_ability := StaticAbility.new(card_data, EffectType.Type.SET_BASE_STATS)
					base_ability.effect_parameters = parameters
					abilities.append(base_ability)
					continue
				if parts[0] == "AB$ AllColors":
					abilities.append(StaticAbility.new(card_data, EffectType.Type.SET_ALL_COLORS))
					continue
				if parts[0] != "AB$ Pump" or not parameters.has("CountValid") or not (parameters.has("PowerBonus") or parameters.has("ToughnessBonus")):
					push_error("Unsupported static stat ability: " + line)
					card_data.set_meta(INVALID_DSL_META, true)
					continue
				var ability := StaticAbility.new(card_data, EffectType.Type.PUMP)
				ability.effect_parameters = parameters
				abilities.append(ability)
		elif key == "T":
			var trigger_lines = properties[key]
			# Handle both single string and array of strings
			if typeof(trigger_lines) == TYPE_STRING:
				trigger_lines = [trigger_lines]
			
			for trigger_line in trigger_lines:
				var trigger_abilities = _parse_multiple_triggered_abilities(trigger_line, svar_effects, card_data)
				for trigger_ability in trigger_abilities:
					if trigger_ability:
						abilities.append(trigger_ability)
		elif key == "R":
			var replacement_lines = properties[key]
			# Handle both single string and array of strings
			if typeof(replacement_lines) == TYPE_STRING:
				replacement_lines = [replacement_lines]
			
			for replacement_line in replacement_lines:
				var replacement_effect = parse_replacement_effect(replacement_line, svar_effects, card_data)
				if replacement_effect:
					abilities.append(replacement_effect)
				else:
					card_data.set_meta(INVALID_DSL_META, true)
		elif key == "AA" or key == "A":
			var activated_lines = properties[key]
			# Handle both single string and array of strings
			if typeof(activated_lines) == TYPE_STRING:
				activated_lines = [activated_lines]
			
			for activated_line in activated_lines:
				var activated_ability = parse_activated_ability(activated_line, svar_effects, card_data)
				if activated_ability:
					abilities.append(activated_ability)
				else:
					card_data.set_meta(INVALID_DSL_META, true)
	
	return abilities

# Helper to parse triggered abilities that may have multiple effects
func _parse_multiple_triggered_abilities(trigger_text: String, svar_effects: Dictionary, card_data: CardData) -> Array[TriggeredAbility]:
	"""Parse a trigger that may have multiple Execute$ effects separated by &"""
	var abilities: Array[TriggeredAbility] = []
	
	# First, parse the base trigger to extract the Execute$ part
	var execute_effects: Array[String] = []
	var base_trigger = trigger_text
	
	# Look for Execute$ in the trigger text
	if " Execute$ " in trigger_text or "|Execute$" in trigger_text:
		var parts = trigger_text.split(" | ")
		for i in range(parts.size()):
			var part = parts[i].strip_edges()
			if part.begins_with("Execute$"):
				# Extract the effect names (may be multiple separated by &)
				var effect_names_str = part.substr(9)  # Remove "Execute$ "
				
				# Split by & if there are multiple effects
				if "&" in effect_names_str:
					var effect_names = effect_names_str.split("&")
					for effect_name in effect_names:
						execute_effects.append(effect_name.strip_edges())
				else:
					execute_effects.append(effect_names_str.strip_edges())
				
				# Create base trigger without Execute$ for reuse
				var base_parts = parts.duplicate()
				base_parts.remove_at(i)
				base_trigger = " | ".join(base_parts)
				break
	
	# If no effects found, return empty array
	if execute_effects.is_empty():
		return abilities
	
	# Create a triggered ability for each effect
	var presentation_group: TriggeredAbility.PresentationGroup = TriggeredAbility.PresentationGroup.new()
	for effect_name in execute_effects:
		# Reconstruct trigger with single Execute$
		var single_trigger = base_trigger + " | Execute$ " + effect_name
		var ability = parse_triggered_ability(single_trigger, svar_effects, card_data)
		if ability:
			ability.presentation_group = presentation_group
			ability.presentation_member = abilities.size()
			abilities.append(ability)
		else:
			card_data.set_meta(INVALID_DSL_META, true)
	
	return abilities

# Parse a single triggered ability
func parse_triggered_ability(trigger_text: String, svar_effects: Dictionary, card_data: CardData) -> TriggeredAbility:
	var trigger_type: TriggerType.Type = TriggerType.Type.CARD_ENTERS
	var trigger_conditions: Dictionary = {}
	var effect_parameters: Dictionary = {}
	var effect_name: String = ""
	var exhausts_on_use: bool = true
	var trigger_description: String = ""
	
	var trigger_parts = trigger_text.split(" | ")
	
	# Parse trigger conditions and parameters
	for part in trigger_parts:
		part = part.strip_edges()
		if part.begins_with("Mode$"):
			var mode = part.substr(6)  # Remove "Mode$ "
			trigger_type = TriggerType.string_to_type(mode)
		elif part.begins_with("Origin$"):
			trigger_conditions[TriggeredAbility.TriggerCondition.ORIGIN] = part.substr(8)
		elif part.begins_with("Destination$"):
			trigger_conditions[TriggeredAbility.TriggerCondition.DESTINATION] = part.substr(13)
		elif part.begins_with("OriginLocation$"):
			var origin_location: String = part.substr(16).strip_edges()
			if origin_location != "Source":
				push_error("CardLoader: unsupported OriginLocation '" + origin_location + "'")
				return null
			trigger_conditions[TriggeredAbility.TriggerCondition.ORIGIN_LOCATION] = origin_location
		elif part.begins_with("ResolutionCondition$"):
			trigger_conditions[TriggeredAbility.TriggerCondition.RESOLUTION_CONDITION] = part.substr(21).strip_edges()
		elif part.begins_with("ValidCard$"):
			trigger_conditions[TriggeredAbility.TriggerCondition.VALID_CARD] = part.substr(11)
		elif part.begins_with("ValidActivatingPlayer$"):
			trigger_conditions[TriggeredAbility.TriggerCondition.VALID_ACTIVATING_PLAYER] = part.substr(23)
		elif part.begins_with("TriggerZones$"):
			trigger_conditions[TriggeredAbility.TriggerCondition.TRIGGER_ZONES] = part.substr(14)
		elif part.begins_with("Phase$"):
			trigger_conditions[TriggeredAbility.TriggerCondition.PHASE] = part.substr(7).strip_edges()
		elif part.begins_with("Condition$"):
			trigger_conditions[TriggeredAbility.TriggerCondition.CONDITION] = part.substr(11)
		elif part.begins_with("Subtype$"):
			trigger_conditions[TriggeredAbility.TriggerCondition.SUBTYPE] = part.substr(8).strip_edges()
		elif part.begins_with("ExhaustsOnUse$"):
			var value: String = part.substr(14).strip_edges().to_lower()
			if value == "true" or value == "false":
				exhausts_on_use = value == "true"
			else:
				push_warning("Invalid ExhaustsOnUse value '" + value + "' for card: " + card_data.cardName)
		elif part.begins_with("Execute$"):
			effect_name = part.substr(9)
		elif part.begins_with("TriggerDescription$"):
			trigger_description = part.trim_prefix("TriggerDescription$").strip_edges()
	
	# Get effect parameters from SVar
	if effect_name in svar_effects:
		var svar_data = svar_effects[effect_name]
		effect_parameters = svar_data.get("parameters", {})
		# Use the effect type from SVar if available
		if not svar_data.get("effect_type", "").is_empty():
			effect_name = svar_data["effect_type"]
		
		_embed_continuations(effect_parameters, svar_effects)
	
	# Set default trigger zone to Battlefield if not specified
	if not trigger_conditions.has(TriggeredAbility.TriggerCondition.TRIGGER_ZONES):
		trigger_conditions[TriggeredAbility.TriggerCondition.TRIGGER_ZONES] = GameZone.parse_trigger_zones("Battlefield")
	else:
		# Convert the string zone to enum array
		var zone_str = trigger_conditions[TriggeredAbility.TriggerCondition.TRIGGER_ZONES]
		trigger_conditions[TriggeredAbility.TriggerCondition.TRIGGER_ZONES] = GameZone.parse_trigger_zones(zone_str)
	
	# Convert trigger type to GameEventType
	var game_event = _convert_trigger_type_to_game_event(trigger_type, trigger_conditions)
	
	# Validate effect name before converting
	if not _is_valid_effect_type(effect_name):
		push_error("❌ [CARD LOAD ERROR] Invalid effect type '" + effect_name + "' in triggered ability for card: " + card_data.cardName)
		push_error("   Valid types: DealDamage, Pump, Draw, CreateToken, CreateCard, Cast, AddType, AddKeyword, MoveCard, SwitchPositions, etc.")
		return null
	
	# Convert effect name to EffectType
	var effect_type = EffectType.string_to_type(effect_name)
	
	# Create the TriggeredAbility instance directly
	var ability = TriggeredAbility.new(card_data, game_event, effect_type)
	ability.trigger_conditions = trigger_conditions
	ability.effect_parameters = effect_parameters
	ability.exhausts_on_use = exhausts_on_use
	ability.description = trigger_description
	
	return ability

# Helper to parse game event directly from string (for delayed effects)
func parse_game_event_from_string(event_str: String) -> TriggeredAbility.GameEventType:
	"""Convert trigger event string to GameEventType enum (e.g., 'EndOfTurn' -> END_OF_TURN)"""
	if PHASE_EVENTS.has(event_str):
		return PHASE_EVENTS[event_str]
	push_error("CardLoader: unsupported trigger event " + event_str)
	return TriggeredAbility.GameEventType.END_OF_TURN

# Helper to convert TriggerType.Type to TriggeredAbility.GameEventType
func _convert_trigger_type_to_game_event(trigger_type: TriggerType.Type, conditions: Dictionary) -> TriggeredAbility.GameEventType:
	"""Convert TriggerType.Type enum to TriggeredAbility.GameEventType"""
	match trigger_type:
		TriggerType.Type.DAMAGE_TAKEN:
			return TriggeredAbility.GameEventType.DAMAGE_DEALT
		TriggerType.Type.SUBTYPE_ADDED:
			return TriggeredAbility.GameEventType.SUBTYPE_ADDED
		TriggerType.Type.CARD_ENTERS:
			return TriggeredAbility.GameEventType.CARD_ENTERED_PLAY
		TriggerType.Type.CARD_ATTACKS:
			return TriggeredAbility.GameEventType.ATTACK_DECLARED
		TriggerType.Type.CARD_DRAWN:
			return TriggeredAbility.GameEventType.CARD_DRAWN
		TriggerType.Type.CHANGED_ZONE:
			return TriggeredAbility.GameEventType.CARD_CHANGED_ZONES
		TriggerType.Type.PHASE:
			# For phase triggers, check the Phase condition
			var phase = conditions.get(TriggeredAbility.TriggerCondition.PHASE, "")
			# Use the new helper function
			return parse_game_event_from_string(phase)
		TriggerType.Type.STRIKE:
			return TriggeredAbility.GameEventType.STRIKE
		TriggerType.Type.Card_DIES:
			return TriggeredAbility.GameEventType.CARD_DIED
		TriggerType.Type.RESTS:
			return TriggeredAbility.GameEventType.ON_REST
		TriggerType.Type.CARD_HEALED:
			return TriggeredAbility.GameEventType.CARD_HEALED
		TriggerType.Type.CARD_CHANNELED:
			return TriggeredAbility.GameEventType.CARD_CHANNELED
		TriggerType.Type.WOULD_FIGHT:
			return TriggeredAbility.GameEventType.BEFORE_STRIKE
		TriggerType.Type.COUNTDOWN_ZERO:
			return TriggeredAbility.GameEventType.COUNTDOWN_REACHED_ZERO
		_:
			push_warning("Unknown TriggerType: " + str(trigger_type))
			return TriggeredAbility.GameEventType.CARD_ENTERED_PLAY  # Default fallback

# Add automatic triggered abilities for special keywords
func _add_keyword_triggered_abilities(card_data: CardData):
	"""Delegate to KeywordRegistry — each Keyword subclass handles its own ability setup."""
	for ability in KeywordRegistry.get_all_abilities_for_card(card_data):
		card_data.add_ability(ability)

# Validate if an effect type string is valid
func _is_valid_effect_type(effect_type_str: String) -> bool:
	return EffectType.is_valid_string(effect_type_str)

# Build the SVar lookup dictionary from card properties.
# Extracted so it can be shared between parse_abilities and parse_spell_effects.
func _build_svar_effects(properties: Dictionary, card_data: CardData = null) -> Dictionary:
	var svar_effects: Dictionary = {}
	if properties.has("SVar"):
		var svar_lines = properties["SVar"]
		if typeof(svar_lines) == TYPE_STRING:
			svar_lines = [svar_lines]
		for svar_line in svar_lines:
			var svar_parts = svar_line.split("$", false, 1)
			if svar_parts.size() >= 2:
				var svar_name = svar_parts[0].strip_edges()
				var svar_definition = svar_parts[1].strip_edges()
				var svar_parts_def = svar_definition.split(" | ")
				if svar_parts_def[0].strip_edges() == "CreateDelayedEffect":
					var delayed_source: CardData = card_data if card_data else CardData.new()
					var delayed: Dictionary = _parse_create_delayed_effect_dict(Array(svar_parts_def), delayed_source)
					if not delayed.is_empty():
						svar_effects[svar_name] = {
							"effect_type": "CreateDelayedEffect",
							"parameters": delayed["effect_parameters"],
						}
					continue
				svar_effects[svar_name] = {
					"effect_type": svar_parts_def[0].strip_edges(),
					"parameters": _parse_effect_parameters_from_parts(svar_parts_def.slice(1))
				}
	return svar_effects

func _embed_continuations(params: Dictionary, svar_effects: Dictionary) -> void:
	if params.has("NestedParameters"):
		_embed_continuations(params["NestedParameters"], svar_effects)
	var alt_name: String = params.get("alternativeResolve", "")
	if not alt_name.is_empty() and alt_name in svar_effects:
		var alt_svar: Dictionary = svar_effects[alt_name]
		var alt_params: Dictionary = alt_svar.get("parameters", {}).duplicate()
		_embed_continuations(alt_params, svar_effects)
		params["alternativeResolve_effect_type"] = alt_svar.get("effect_type", "")
		params["alternativeResolve_parameters"] = alt_params
	var sub_name: String = params.get("subAbility", "")
	if sub_name.is_empty():
		sub_name = params.get("ifPaid", "")    # alias: conditional sub-ability after cost paid
		if not sub_name.is_empty():
			params["subAbility_mode"] = "if_success"
	if sub_name.is_empty():
		sub_name = params.get("followUp", "") # alias: post-success chain (e.g. DraftEffect)
	if sub_name.is_empty() or sub_name not in svar_effects:
		return
	var sub_svar = svar_effects[sub_name]
	var sub_params: Dictionary = sub_svar.get("parameters", {}).duplicate()
	_embed_continuations(sub_params, svar_effects)
	params["subAbility_effect_type"] = sub_svar.get("effect_type", "")
	params["subAbility_parameters"] = sub_params

func _parse_color(color_str: String) -> CardData.CardColor:
	"""Convert a color string to CardData.CardColor enum"""
	match color_str.to_lower():
		"blue":   return CardData.CardColor.BLUE
		"black":  return CardData.CardColor.BLACK
		"green":  return CardData.CardColor.GREEN
		"white":  return CardData.CardColor.WHITE
		"red":    return CardData.CardColor.RED
		_:        return CardData.CardColor.NONE

func _parse_rarity(rarity_str: String) -> CardData.Rarity:
	"""Convert a rarity string to CardData.Rarity enum"""
	match rarity_str.to_lower():
		"uncommon": return CardData.Rarity.UNCOMMON
		"rare":     return CardData.Rarity.RARE
		"mythic", "legendary mythic": return CardData.Rarity.MYTHIC
		_:          return CardData.Rarity.COMMON

# Parse a single replacement effect
func parse_replacement_effect(replacement_text: String, svar_effects: Dictionary, card_data: CardData) -> ReplacementAbility:
	"""
	Parse a replacement effect (R:) that modifies how effects resolve.
	Example: "If one or more Goblin token would be created, create that many plus one instead"
	
	Note: This returns a ReplacementAbility that registers an AbilityModifier
	which intercepts and modifies effects as they resolve.
	"""
	var event_type: String = ""
	var replacement_conditions: Dictionary = {}
	var effect_name: String = ""
	var effect_parameters: Dictionary = {}
	var description: String = ""
	
	var replacement_parts = replacement_text.split(" | ")
	
	# Parse replacement conditions and parameters
	for part in replacement_parts:
		part = part.strip_edges()
		if part.begins_with("Event$"):
			event_type = part.substr(7)  # Remove "Event$ "
		elif part.begins_with("ActiveZones$"):
			replacement_conditions["ActiveZones"] = part.substr(13)
		elif part.begins_with("ValidToken$"):
			replacement_conditions["ValidToken"] = part.substr(12)
		elif part.begins_with("ValidCard$"):
			replacement_conditions["ValidCard"] = part.substr(11)
		elif part.begins_with("DrawStage$"):
			replacement_conditions["DrawStage"] = part.substr(10).strip_edges()
		elif part.begins_with("RedirectTo$"):
			replacement_conditions["RedirectTo"] = part.substr(11).strip_edges()
		elif part.begins_with("ReplaceWith$"):
			effect_name = part.substr(13)
		elif part.begins_with("Description$"):
			description = part.substr(13)
	
	# Get effect parameters from SVar
	var original_effect_name = effect_name  # Preserve the SVar name before it gets overwritten
	if effect_name in svar_effects:
		var svar_data = svar_effects[effect_name]
		effect_parameters = svar_data.get("parameters", {})
		# Embed the SVar's own SubAbility$ chain (e.g. CreateToken -> SubAbility CreateToken -> ...)
		_embed_continuations(effect_parameters, svar_effects)
		# Store the complete SVar data so a full-substitution replacement can execute the chain
		effect_parameters["svar_data"] = svar_data
		# Use the effect type from SVar
		if not svar_data.get("effect_type", "").is_empty():
			effect_name = svar_data["effect_type"]
	
	# Validate event type before converting
	if not _is_valid_effect_type(event_type):
		push_error("❌ [CARD LOAD ERROR] Invalid event type '" + event_type + "' in replacement effect for card: " + card_data.cardName)
		push_error("   Valid types: Death, DealDamage, Pump, Draw, CreateToken, CreateCard, Cast, AddType, AddKeyword, MoveCard, SwitchPositions, etc.")
		return null
	
	# Replacement abilities are keyed by the event they replace (e.g., CreateToken, Death)
	var effect_type: EffectType.Type = EffectType.string_to_type(event_type)
	
	# Build conditions with event type
	var conditions: Dictionary = replacement_conditions.duplicate()
	conditions["EventType"] = effect_type
	if conditions.has("RedirectTo") and conditions["RedirectTo"] != "Compartment":
		push_error("CardLoader: unsupported replacement destination " + str(conditions["RedirectTo"]))
		return null
	if conditions.get("RedirectTo", "") == "Compartment" \
			and event_type not in ["MoveCard", "CreateCard", "CreateToken"]:
		push_error("CardLoader: Compartment only supports MoveCard, CreateCard, and CreateToken")
		return null
	if event_type == "Draw" and conditions.get("DrawStage", "Card") not in ["Instruction", "Card"]:
		push_error("CardLoader: DrawStage must be Instruction or Card")
		return null
	
	# Build modifications from effect parameters
	var modifications = effect_parameters.duplicate()
	# Store the original SVar name to execute (not the resolved effect_type)
	modifications["effect_name"] = original_effect_name
	
	# Explicit numeric modifiers change parameters; other SVars substitute events.
	var replacement_effect_instance: ReplacementEffect
	if conditions.get("RedirectTo", "") == "Compartment":
		replacement_effect_instance = preload(
			"res://Shared/scripts/Abilities/ReplacementEffects/CompartmentReplacementEffect.gd"
		).new(card_data, conditions, modifications)
	else:
		replacement_effect_instance = _create_replacement_effect(card_data, event_type, conditions, modifications)
	if not replacement_effect_instance:
		push_error("Failed to create replacement effect for ", effect_name)
		return null
	
	# Create ReplacementAbility instance
	var ability = ReplacementAbility.new(card_data, effect_type, replacement_effect_instance)
	ability.effect_parameters = effect_parameters
	ability.effect_parameters["event_type"] = event_type
	ability.effect_parameters["replacement_conditions"] = replacement_conditions
	ability.effect_parameters["description"] = description
	
	return ability

# Helper to create appropriate ReplacementEffect instance based on the event being replaced
func _create_replacement_effect(source: CardData, event_type_str: String, conditions: Dictionary, modifications: Dictionary) -> ReplacementEffect:
	var effect: ReplacementEffect = null
	if modifications.has("Parameter") or (event_type_str == "Draw" and conditions.get("DrawStage", "Card") == "Instruction" and modifications.get("Type", "") in ["Multiply", "Add"]):
		effect = preload("res://Shared/scripts/Abilities/ReplacementEffects/ReplaceNumericParameterEffect.gd").new(source, conditions, modifications)
	elif event_type_str == "CreateToken":
		effect = ReplaceTokenEffect.new(source, conditions, modifications)
	else:
		effect = ReplaceEventEffect.new(source, conditions, modifications)
	
	# Validate parameters
	if not effect.validate_parameters(modifications):
			push_error("CardLoader: invalid replacement parameters for " + event_type_str)
			return null
	
	return effect

# Parse a single activated ability
func parse_activated_ability(activated_text: String, svar_effects: Dictionary, card_data: CardData) -> ActivatedAbility:
	var effect_type_str: String = ""
	var activation_costs: Array[Dictionary] = []
	var activation_cost_options: Array[Array] = []
	var target_conditions: Dictionary = {}
	var effect_parameters: Dictionary = {}
	var description: String = ""
	var ability_any_player: bool = false
	
	var activated_parts = activated_text.split(" | ")
	
	# Parse activated ability conditions and parameters
	for part in activated_parts:
		part = part.strip_edges()
		if part.begins_with("AB$ "):
			# New format: "AB$ Draw" (e.g., "A:AB$ Draw | Cost$ ...")
			effect_type_str = part.substr(4).strip_edges()
		elif part.begins_with("$ "):
			# Old format: "$ PumpAll" (e.g., "AA:$ PumpAll | Cost$ ...")
			effect_type_str = part.substr(2).strip_edges()
		elif part.begins_with("Cost$"):
			# Repeated Cost$ fields are mutually exclusive payment options.
			var cost_string = part.substr(6)  # Remove "Cost$ "
			activation_cost_options.append(parse_activation_costs(cost_string))
		elif part.begins_with("ValidCards$"):
			target_conditions["ValidCards"] = part.substr(12)
		elif part.begins_with("ValidCard$"):
			effect_parameters["ValidCard"] = part.substr(11)
		elif part.begins_with("ValidTargets$") or part.begins_with("ValidTgts$"):
			target_conditions.merge(_parse_effect_parameters_from_parts([part]), true)
		elif part.begins_with("NumTarget$"):
			effect_parameters["NumTarget"] = part.substr(11)
		elif part.begins_with("Description$"):
			description = part.substr(13)
		elif part.begins_with("Activator$"):
			ability_any_player = part.substr(10).strip_edges() == "Any"
		else:
			effect_parameters.merge(_parse_effect_parameters_from_parts([part]), true)
	
	# Validate effect type before converting
	if effect_type_str.is_empty():
		push_error("❌ [CARD LOAD ERROR] No effect type specified in activated ability for card: " + card_data.cardName)
		return null
	
	if not _is_valid_effect_type(effect_type_str):
		push_error("❌ [CARD LOAD ERROR] Invalid effect type '" + effect_type_str + "' in activated ability for card: " + card_data.cardName)
		return null
	
	# Convert effect name to EffectType
	var effect_type = EffectType.string_to_type(effect_type_str)
	_embed_continuations(effect_parameters, svar_effects)
	
	# Create ActivatedAbility instance
	var ability = ActivatedAbility.new(card_data, effect_type)
	if not activation_cost_options.is_empty():
		ability.activation_costs = activation_cost_options[0]
		for option_index in range(1, activation_cost_options.size()):
			ability.alternative_activation_costs.append(activation_cost_options[option_index])
	ability.effect_parameters = effect_parameters
	ability.targeting_requirements = target_conditions
	ability.description = description
	ability.can_be_activated_by_any_player = ability_any_player
	return ability

# Parse activation costs from cost string (e.g., "T Sac<1:Card.Creature>" or "Sac.Self+Pay.1")
func parse_activation_costs(cost_string: String) -> Array[Dictionary]:
	var costs: Array[Dictionary] = []
	
	# Parse costs - can be space-separated (new format) or +-separated (old format)
	var cost_parts: Array[String] = []
	
	# Check if this uses the new format with angle brackets
	if "<" in cost_string:
		# New format: parse space-separated costs, but preserve content inside <>
		var temp_parts = cost_string.split(" ", false)
		var i = 0
		while i < temp_parts.size():
			var part = temp_parts[i]
			
			# If this part contains '<', check if it also contains '>'
			if "<" in part:
				if ">" in part:
					# Complete part with both brackets
					cost_parts.append(part.strip_edges())
				else:
					# Incomplete - need to combine with following parts until we find '>'
					var combined = part
					i += 1
					while i < temp_parts.size():
						combined += " " + temp_parts[i]
						if ">" in temp_parts[i]:
							break
						i += 1
					cost_parts.append(combined.strip_edges())
			else:
				# Regular part without brackets
				if not part.strip_edges().is_empty():
					cost_parts.append(part.strip_edges())
			
			i += 1
	else:
		# Old format: parse +-separated costs
		var packed_array = cost_string.split("+")
		for item in packed_array:
			cost_parts.append(item.strip_edges())
	
	for cost_part in cost_parts:
		if cost_part.is_empty():
			continue
		var malformed: bool = cost_part.begins_with("Pay.") and not cost_part.substr(4).is_valid_int()
		if cost_part.begins_with("Sac<") or cost_part.begins_with("SacHere<"):
			var content: String = cost_part.substr(cost_part.find("<") + 1).trim_suffix(">")
			if ":" in content:
				var fields: PackedStringArray = content.split(":", true, 1)
				malformed = not fields[0].strip_edges().is_valid_int() or fields[1].strip_edges().is_empty()
		if malformed:
			costs.append({"type": "Unknown", "raw": cost_part})
			continue
		
		var cost_data = {}
		
		# Check for tap cost (new format: T)
		if cost_part == "T":
			cost_data["type"] = "Tap"
			cost_data["target"] = "Self"
		# Sacrifice a card matching the filter from either side at this card's location.
		elif cost_part.begins_with("SacHere<") and cost_part.ends_with(">"):
			cost_data["type"] = "Sacrifice"
			cost_data["location"] = "Source"
			cost_data["controller"] = "Any"
			var inner_content = cost_part.substr(8, cost_part.length() - 9)
			if ":" in inner_content:
				var parts = inner_content.split(":", false, 1)
				cost_data["count"] = int(parts[0].strip_edges())
				cost_data["target"] = parts[1].strip_edges()
			else:
				cost_data["count"] = 1
				cost_data["target"] = inner_content.strip_edges()
		# Check for sacrifice with filter (new format: Sac<count:filter> or Sac<filter>)
		elif cost_part.begins_with("Sac<") and cost_part.ends_with(">"):
			cost_data["type"] = "Sacrifice"
			# Extract the content from between < and >
			var inner_content = cost_part.substr(4, cost_part.length() - 5)
			
			# Check if there's a count prefix (e.g., "1:Card.Creature")
			if ":" in inner_content:
				var parts = inner_content.split(":", false, 1)
				cost_data["count"] = int(parts[0].strip_edges())
				cost_data["target"] = parts[1].strip_edges()
			else:
				# No count specified, default to 1
				cost_data["count"] = 1
				cost_data["target"] = inner_content.strip_edges()
		# Old format sacrifice (Sac.Self)
		elif cost_part.begins_with("Sac."):
			cost_data["type"] = "Sacrifice"
			cost_data["target"] = cost_part.substr(4)  # Remove "Sac."
			cost_data["count"] = 1
		# Old format mana payment (Pay.1)
		elif cost_part.begins_with("Pay."):
			cost_data["type"] = "PayMana"
			cost_data["amount"] = int(cost_part.substr(4))  # Remove "Pay." and convert to int
		# Old format tap (Tap.Self)
		elif cost_part.begins_with("Tap."):
			cost_data["type"] = "Tap"
			cost_data["target"] = cost_part.substr(4)  # Remove "Tap."
		else:
			# Generic cost parsing for future expansion
			cost_data["type"] = "Unknown"
			cost_data["raw"] = cost_part
		
		if not cost_data.is_empty():
			costs.append(cost_data)
	
	return costs

# Parse additional costs from card properties
func _is_unsigned_decimal(value: String) -> bool:
	if value.is_empty():
		return false
	for index: int in range(value.length()):
		if value.unicode_at(index) < 48 or value.unicode_at(index) > 57:
			return false
	return true

func parse_additional_costs(properties: Dictionary) -> Array[Dictionary]:
	var additional_costs: Array[Dictionary] = []
	
	# Look for AC$ lines (Additional Cost)
	for key in properties.keys():
		if key == "AC$" or key == "AC":
			var cost_lines: Array = properties[key] if properties[key] is Array else [properties[key]]
			for cost_line: String in cost_lines:
				var cost_data: Dictionary = parse_single_additional_cost(cost_line)
				if not cost_data.is_empty():
					additional_costs.append(cost_data)
	
	return additional_costs

# Parse a single additional cost line
func parse_single_additional_cost(cost_text: String) -> Dictionary:
	var cost_data: Dictionary = {}
	var parts = cost_text.split(" | ")
	
	for part in parts:
		part = part.strip_edges()
		
		# Cost types
		if part == "SacrificePermanent" or part == "$ SacrificePermanent":
			cost_data["cost_type"] = "SacrificePermanent"
		elif part == "Replace" or part == "$ Replace":
			cost_data["cost_type"] = "Replace"
		elif part == "CastDiscount" or part == "$ CastDiscount":
			cost_data["cost_type"] = "CastDiscount"
		elif part == "CostReduction" or part == "$ CostReduction":
			cost_data["cost_type"] = "CostReduction"
		elif part == "Recycle" or part == "$ Recycle":
			cost_data["cost_type"] = "Recycle"
		# Parameters
		elif part.begins_with("ValidCard$"):
			cost_data["valid_card"] = part.substr(11)
		elif part.begins_with("ValidCardAlt$"):
			cost_data["valid_card_alt"] = part.substr(14)
		elif part.begins_with("Count "):
			cost_data["count"] = int(part.substr(6))
		elif part.begins_with("MinCount "):
			cost_data["min_count"] = int(part.substr(9))
		elif part.begins_with("AddReduction "):
			cost_data["add_reduction"] = int(part.substr(13))
		elif part.begins_with("Amount$"):
			var amount: String = part.substr(7).strip_edges()
			cost_data["_amount_text"] = amount
		# Add more cost types as needed (PayLife, DiscardCard, etc.)
	
	if cost_data.get("cost_type", "") == "Recycle":
		var expression: String = cost_data.get("_amount_text", "")
		var coefficient: String = expression.left(-1) if expression.ends_with("X") else ""
		if not expression.ends_with("X") or (not coefficient.is_empty() and not _is_unsigned_decimal(coefficient)):
			cost_data["invalid_recycle_cost"] = true
		else:
			cost_data["x_multiplier"] = int(coefficient) if not coefficient.is_empty() else 1
	elif cost_data.has("_amount_text"):
		var amount: String = cost_data["_amount_text"]
		if amount == "FightsWonThisTurn":
			cost_data["amount_formula"] = amount
		else:
			cost_data["amount"] = int(amount)
	cost_data.erase("_amount_text")
	return cost_data

# Parse casting conditions from card properties
func parse_casting_conditions(properties: Dictionary) -> Array[String]:
	var casting_conditions: Array[String] = []
	
	# Look for CC$ lines (Casting Condition)
	for key in properties.keys():
		if key == "CC$" or key == "CC":
			var condition_line = properties[key]
			# Handle both single string and array of strings
			if typeof(condition_line) == TYPE_STRING:
				# Remove "$ " prefix if present
				if condition_line.begins_with("$ "):
					condition_line = condition_line.substr(2)
				casting_conditions.append(condition_line.strip_edges())
			else:
				for condition in condition_line:
					if condition.begins_with("$ "):
						condition = condition.substr(2)
					casting_conditions.append(condition.strip_edges())
	
	return casting_conditions

# Load a card from a text file
func load_card_art(card_name: String) -> Texture2D:
	"""Load card art texture for the given card name"""
	for extension: String in ["png", "jpeg", "jpg"]:
		var art_path: String = "res://Assets/CardArts/" + card_name + "." + extension
		if ResourceLoader.exists(art_path):
			var texture: Texture2D = load(art_path) as Texture2D
			if texture:
				return texture
	
	return null


func load_card_from_file(file_path: String, archetype: Archetype = Archetype.UNKNOWN) -> CardData:
	var file = FileAccess.open(file_path, FileAccess.READ)
	if not file:
		push_error("Could not open file: " + file_path)
		return null
	
	var file_content = file.get_as_text()
	file.close()
	
	var card_data = parse_card_data(file_content)
	if not card_data:
		return null
	
	# Extract card name from file path to load corresponding art
	if card_data and card_data.cardName:
		card_data.cardArt = load_card_art(card_data.cardName)
	
	# Add to archetype pool
	if archetype != Archetype.UNKNOWN:
		archetype_pools[archetype].append(card_data)
	
	if card_data.hasType(CardData.CardType.LEGENDARY):
		extraDeckCardData.push_back(card_data)
	else:
		cardData.push_back(card_data)
	return card_data

func load_token_from_file(file_path: String, archetype: Archetype = Archetype.UNKNOWN) -> CardData:
	"""Load a token card file - tokens are NOT added to cardData/extraDeckCardData"""
	var file = FileAccess.open(file_path, FileAccess.READ)
	if not file:
		push_error("Could not open file: " + file_path)
		return null
	
	var file_content = file.get_as_text()
	file.close()
	
	var card_data = parse_card_data(file_content)
	
	# Extract card name from file path to load corresponding art
	if card_data and card_data.cardName:
		card_data.cardArt = load_card_art(card_data.cardName)
	
	# Add to archetype pool
	if archetype != Archetype.UNKNOWN:
		archetype_pools[archetype].append(card_data)
	
	return card_data

func load_opponent_card_from_file(file_path: String, archetype: Archetype = Archetype.UNKNOWN) -> CardData:
	var file = FileAccess.open(file_path, FileAccess.READ)
	if not file:
		push_error("Could not open file: " + file_path)
		return null
	
	var file_content = file.get_as_text()
	file.close()
	
	var card_data = parse_card_data(file_content)
	
	# Set opponent ownership property
	if card_data:
		card_data.playerOwned = false
		
		# Add to archetype pool
		if archetype != Archetype.UNKNOWN:
			archetype_pools[archetype].append(card_data)
	
	# Extract card name from file path to load corresponding art
	if card_data and card_data.cardName:
		card_data.cardArt = load_card_art(card_data.cardName)
	
	return card_data

# Load all cards from the Cards/Cards directory
func load_all_cards():
	if cardData.size() > 0:
		cardData = []
		extraDeckCardData = []
		tokensData = []
		opponentCards = []
	# Load regular cards (recursively supports subdirectories)
	var dir = DirAccess.open("res://Cards/Cards/")
	
	if not dir:
		push_error("Could not open Cards/Cards directory")
	else:
		_load_cards_from_directory_recursive("res://Cards/Cards/", dir, false, "res://Cards/Cards")
		print("Loaded ", cardData.size() + extraDeckCardData.size(), " regular cards")
	
	# Load tokens (recursively supports subdirectories)
	var token_dir = DirAccess.open("res://Cards/Tokens/")
	
	if not token_dir:
		push_error("Could not open Cards/Tokens directory")
	else:
		# Tokens need special handling since they go in tokensData array
		token_dir.list_dir_begin()
		var token_file_name = token_dir.get_next()
		
		while token_file_name != "":
			var full_path = "res://Cards/Tokens/" + token_file_name
			
			if token_dir.current_is_dir():
				# Skip special directories
				if token_file_name != "." and token_file_name != "..":
					# Recursively search token subdirectories
					var sub_dir = DirAccess.open(full_path)
					if sub_dir:
						_load_tokens_from_directory_recursive(full_path, sub_dir)
			elif token_file_name.ends_with(".txt"):
				# Extract archetype from folder structure
				var archetype = _extract_archetype_from_path(full_path, "res://Cards/Tokens")
				
				var token_data = load_token_from_file(full_path, archetype)
				if token_data:
					tokensData.push_back(token_data)
			
			token_file_name = token_dir.get_next()
		
		print("Loaded ", tokensData.size(), " tokens")
	
	# Load opponent cards
	var opponent_dir = DirAccess.open("res://Cards/OpponentCards/")
	
	if not opponent_dir:
		push_error("Could not open Cards/OpponentCards directory")
	else:
		_load_cards_from_directory_recursive("res://Cards/OpponentCards/", opponent_dir, true, "res://Cards/OpponentCards")
		print("Loaded ", opponentCards.size(), " opponent cards")
	
	# Print archetype pool summary
	for archetype in Archetype.values():
		var pool_size = archetype_pools[archetype].size()
		if pool_size > 0:
			print("Archetype ", Archetype.keys()[archetype], ": ", pool_size, " cards")

func _load_cards_from_directory_recursive(base_path: String, dir: DirAccess, is_opponent: bool = false, root_path: String = ""):
	"""Recursively load card files from a directory and its subdirectories"""
	dir.list_dir_begin()
	var file_name = dir.get_next()
	
	while file_name != "":
		var full_path = base_path + "/" + file_name
		
		if dir.current_is_dir():
			# Skip special directories
			if file_name != "." and file_name != "..":
				# Recursively search subdirectories
				var sub_dir = DirAccess.open(full_path)
				if sub_dir:
					_load_cards_from_directory_recursive(full_path, sub_dir, is_opponent, root_path)
		elif file_name.ends_with(".txt"):
			# Check if this card belongs to a named sub-pool (not a playable archetype)
			var pool_name = _get_named_pool_from_path(full_path, root_path)
			if not pool_name.is_empty():
				var card = load_token_from_file(full_path)  # doesn't add to cardData
				if card:
					if pool_name not in card_pools:
						var empty: Array[CardData] = []
						card_pools[pool_name] = empty
					card_pools[pool_name].append(card)
			else:
				# Regular archetype card loading
				var archetype = _extract_archetype_from_path(full_path, root_path)
				if is_opponent:
					var opponent_card = load_opponent_card_from_file(full_path, archetype)
					if opponent_card:
						opponentCards.push_back(opponent_card)
				load_card_from_file(full_path, archetype)
		
		file_name = dir.get_next()
	
	dir.list_dir_end()

func _load_tokens_from_directory_recursive(base_path: String, dir: DirAccess):
	"""Recursively load token files from a directory and its subdirectories"""
	dir.list_dir_begin()
	var file_name = dir.get_next()
	
	while file_name != "":
		var full_path = base_path + "/" + file_name
		
		if dir.current_is_dir():
			# Skip special directories
			if file_name != "." and file_name != "..":
				# Recursively search subdirectories
				var sub_dir = DirAccess.open(full_path)
				if sub_dir:
					_load_tokens_from_directory_recursive(full_path, sub_dir)
		elif file_name.ends_with(".txt"):
			# Extract archetype from folder structure
			var archetype = _extract_archetype_from_path(full_path, "res://Cards/Tokens")
			
			# Load token file
			var token_data = load_token_from_file(full_path, archetype)
			if token_data:
				tokensData.push_back(token_data)
		
		file_name = dir.get_next()
	
	dir.list_dir_end()

func _get_named_pool_from_path(file_path: String, root_path: String) -> String:
	"""Return the card_pools key if this file lives in a named sub-pool folder, else ''."""
	var relative_path = file_path.replace(root_path + "/", "")
	if relative_path.begins_with("/"):
		relative_path = relative_path.substr(1)
	if not "/" in relative_path:
		return ""
	var folder_name = relative_path.split("/")[0]
	if folder_name in card_pools:
		return folder_name
	return ""

func _extract_archetype_from_path(file_path: String, root_path: String) -> Archetype:
	"""Extract archetype enum from file path based on subfolder name"""
	# Remove root path to get relative path
	var relative_path = file_path.replace(root_path + "/", "")
	
	# Strip leading slash if present (handles double slash issues)
	if relative_path.begins_with("/"):
		relative_path = relative_path.substr(1)
	
	# If there's no subfolder (file directly in root), return UNKNOWN
	if not "/" in relative_path:
		return Archetype.UNKNOWN
	
	# Get the first folder name
	var folder_name = relative_path.split("/")[0].to_upper()
	
	# Map folder name to archetype enum
	var result: Archetype
	match folder_name:
		"PUNGLYND":
			result = Archetype.PUNGLYND
		"NECROMANCER":
			result = Archetype.NECROMANCER
		"MAMORIGAMI":
			result = Archetype.MAMORIGAMI
		_:
			result = Archetype.UNKNOWN
	return result

func get_archetype_pool(archetype: Archetype) -> Array[CardData]:
	"""Get all cards belonging to a specific archetype"""
	if archetype in archetype_pools:
		var pool = archetype_pools[archetype]
		if pool is Array:
			return pool
	var empty_pool: Array[CardData] = []
	return empty_pool

func get_card_pool(pool_name: String) -> Array[CardData]:
	"""Get all cards belonging to a named sub-pool (non-archetype reward/effect pools)"""
	if pool_name in card_pools:
		var pool = card_pools[pool_name]
		if pool is Array:
			return pool
	var empty_pool: Array[CardData] = []
	return empty_pool

# Get a random opponent card
func getRandomOpponentCard() -> CardData:
	if opponentCards.size() > 0:
		return opponentCards[randi_range(0, opponentCards.size() - 1)]
	return null

func getRandomCard() -> CardData:
	return cardData[randi_range(0, cardData.size() - 1)]

# Helper functions to duplicate abilities with new owner reference
func _duplicate_triggered_ability(original: TriggeredAbility, new_owner: CardData) -> TriggeredAbility:
	# Debug logging for Grave Whisperer
	
	var copy = TriggeredAbility.new(new_owner, original.game_event_trigger, original.effect_type)
	copy.effect_parameters = original.effect_parameters.duplicate()
	copy.trigger_conditions = original.trigger_conditions.duplicate()
	copy.targeting_requirements = original.targeting_requirements.duplicate()
	copy.description = original.description
	copy.presentation_member = original.presentation_member
	_copy_ability_exhaustion_configuration(original, copy)
	return copy

func _duplicate_activated_ability(original: ActivatedAbility, new_owner: CardData) -> ActivatedAbility:
	var copy = ActivatedAbility.new(new_owner, original.effect_type)
	copy.effect_parameters = original.effect_parameters.duplicate()
	copy.targeting_requirements = original.targeting_requirements.duplicate()
	_copy_ability_exhaustion_configuration(original, copy)
	copy.alternative_activation_costs = original.alternative_activation_costs.duplicate(true)
	copy.can_be_activated_by_any_player = original.can_be_activated_by_any_player
	for cost in original.activation_costs:
		copy.activation_costs.append(cost.duplicate())
	return copy

func _duplicate_static_ability(original: StaticAbility, new_owner: CardData) -> StaticAbility:
	var copy = StaticAbility.new(new_owner, original.effect_type)
	copy.effect_parameters = original.effect_parameters.duplicate()
	copy.targeting_requirements = original.targeting_requirements.duplicate()
	return copy

func _duplicate_replacement_ability(original: ReplacementAbility, new_owner: CardData) -> ReplacementAbility:
	# Duplicate the replacement effect so it references the new owner
	var new_replacement_effect: ReplacementEffect = null
	if original.replacement_effect:
		# Create a new instance of the same type with updated owner
		var original_effect = original.replacement_effect
		new_replacement_effect = original_effect.get_script().new(
			new_owner,  # Use the new owner instead of the original
			original_effect.conditions.duplicate(),
			original_effect.modifications.duplicate()
		)
	
	var copy = ReplacementAbility.new(new_owner, original.effect_type, new_replacement_effect)
	copy.effect_parameters = original.effect_parameters.duplicate()
	copy.targeting_requirements = original.targeting_requirements.duplicate()
	_copy_ability_exhaustion_configuration(original, copy)
	return copy

func _copy_ability_exhaustion_configuration(original: CardAbility, copy: CardAbility) -> void:
	copy.exhausts_on_use = original.exhausts_on_use
	copy.refreshes_on_turn_start = original.refreshes_on_turn_start
	copy.is_one_time = original.is_one_time

## Legacy cards and programmatic templates used a standalone printed keyword line.
func _normalize_legacy_elusive(card: CardData) -> void:
	if card._legacy_elusive_normalized:
		return
	card._legacy_elusive_normalized = true
	for line: String in card.text_box.split("\n"):
		if line.strip_edges() == "Elusive":
			card.add_keyword("Elusive")
			if "Elusive" not in card.printed_keywords:
				card.printed_keywords.append("Elusive")
			return

# Custom deep copy method for CardData objects to replace broken duplicate() method
func duplicateCardScript(original: CardData) -> CardData:
	if not original:
		return null
	
	# Create a new CardData instance
	var copy = CardData.new()
	
	# Copy basic properties
	copy.cardName = original.cardName
	copy.goldCost = original.goldCost
	copy.x_cost_count = original.x_cost_count
	copy.min_x = original.min_x
	copy.max_x = original.max_x
	copy.power_is_x = original.power_is_x
	copy.toughness_is_x = original.toughness_is_x
	copy.power_x_coefficient = original.power_x_coefficient
	copy.toughness_x_coefficient = original.toughness_x_coefficient
	copy.power_sacrifice_coefficient = original.power_sacrifice_coefficient
	copy.toughness_sacrifice_coefficient = original.toughness_sacrifice_coefficient
	copy._power = original._power
	copy._toughness = original._toughness
	copy.text_box = original.text_box
	copy.text_box_small = original.text_box_small
	copy.colors = original.colors.duplicate()
	copy.rarity = original.rarity
	copy.durability = original.durability
	copy.countdown = original.countdown
	copy.refresh_base = original.refresh_base
	copy.refresh_condition = original.refresh_condition
	copy.refresh_event = original.refresh_event
	copy.refresh_player_filter = original.refresh_player_filter
	copy.location_choice = original.location_choice
	copy.general_timing = original.general_timing
	copy.location_background = original.location_background
	copy.display_values = original.display_values.duplicate(true)
	copy.zone_query_modifiers = original.zone_query_modifiers.duplicate(true)
	copy._original_stats = original._original_stats.duplicate()
	copy.capture_original_stats()
	
	# Deep copy types array
	copy._types = original._types.duplicate()
	
	# Deep copy subtypes array
	copy._subtypes = original._subtypes.duplicate()
	
	# Deep copy keywords array
	copy._keywords = original._keywords.duplicate()
	copy.printed_keywords = original.printed_keywords.duplicate()
	copy._legacy_elusive_normalized = original._legacy_elusive_normalized
	_normalize_legacy_elusive(copy)
	
	# Deep copy additional costs
	var costs: Array[Dictionary] = []
	for cost in original.additionalCosts:
		costs.append(cost.duplicate())
	copy.additionalCosts = costs
	
	# Deep copy casting conditions
	copy.castingConditions = original.castingConditions.duplicate()
	
	# Deep copy abilities - each ability needs to reference the new card
	var presentation_groups: Dictionary = {}
	for ability in original.triggered_abilities:
		if ability.effect_type in [EffectType.Type.RELIC_DURABILITY_TICK, EffectType.Type.COUNTDOWN_TICK]:
			continue
		var duplicated: TriggeredAbility = _duplicate_triggered_ability(ability, copy)
		if ability.presentation_group:
			if not presentation_groups.has(ability.presentation_group):
				presentation_groups[ability.presentation_group] = TriggeredAbility.PresentationGroup.new()
			duplicated.presentation_group = presentation_groups[ability.presentation_group]
		copy.triggered_abilities.append(duplicated)
	
	for ability in original.activated_abilities:
		copy.activated_abilities.append(_duplicate_activated_ability(ability, copy))
	
	for ability in original.static_abilities:
		copy.static_abilities.append(_duplicate_static_ability(ability, copy))
	
	for ability in original.replacement_abilities:
		copy.replacement_abilities.append(_duplicate_replacement_ability(ability, copy))
	
	# Deep copy spell_effects (simple dictionaries)
	for spell_effect in original.spell_effects:
		copy.spell_effects.append(spell_effect.duplicate(true))  # deep duplicate
	
	# Copy card art reference (texture resources are shared, not duplicated)
	copy.cardArt = original.cardArt
	
	# Copy controller/ownership properties
	copy.playerControlled = original.playerControlled
	copy.playerOwned = original.playerOwned
	
	# Don't copy runtime state (these should be fresh for new cards)
	copy.hasAttackedThisTurn = false
	var temp_effects: Array[TemporaryEffect] = []
	copy.temporary_effects = temp_effects
	
	# All cards can gain or lose the Artifact subtype while in play.
	var relic_trigger = TriggeredAbility.new(copy, TriggeredAbility.GameEventType.BEGINNING_OF_TURN, EffectType.Type.RELIC_DURABILITY_TICK)
	relic_trigger.exhausts_on_use = false
	relic_trigger.trigger_conditions[TriggeredAbility.TriggerCondition.TRIGGER_ZONES] = GameZone.parse_trigger_zones("Battlefield")
	relic_trigger.trigger_conditions[TriggeredAbility.TriggerCondition.CONDITION] = "Self.HasSubtype+Artifact"
	copy.triggered_abilities.append(relic_trigger)
	
	# Add universal Countdown-tick trigger to every card.
	# It checks countdown > 0 before enqueuing, so cards without a Countdown never pay the cost.
	var countdown_trigger = TriggeredAbility.new(copy, TriggeredAbility.GameEventType.BEGINNING_OF_TURN, EffectType.Type.COUNTDOWN_TICK)
	countdown_trigger.exhausts_on_use = false
	countdown_trigger.trigger_conditions[TriggeredAbility.TriggerCondition.TRIGGER_ZONES] = GameZone.parse_trigger_zones("Battlefield")
	countdown_trigger.trigger_conditions[TriggeredAbility.TriggerCondition.CONDITION] = "Self.HasCountdown+Active"
	copy.triggered_abilities.append(countdown_trigger)
	
	return copy

func getCardByName(n: String) -> CardData:
	var f = cardData.filter(func(c:CardData): return c.cardName.to_lower() == n.to_lower())
	if f.size() >0:
		return duplicateCardScript(f[0])
	f = extraDeckCardData.filter(func(c:CardData): return c.cardName.to_lower() == n.to_lower())
	if f.size() >0:
		return duplicateCardScript(f[0])
	f = tokensData.filter(func(c:CardData): return c.cardName.to_lower() == n.to_lower())
	if f.size() >0:
		return duplicateCardScript(f[0])
	f = opponentCards.filter(func(c:CardData): return c.cardName.to_lower() == n.to_lower())
	if f.size() >0:
		return duplicateCardScript(f[0])
	return null
