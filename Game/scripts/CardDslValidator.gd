extends RefCounted
class_name CardDslValidator

const ABILITY_FIELDS: Dictionary = {
	"T": ["Mode", "Origin", "Destination", "OriginLocation", "ResolutionCondition",
		"ValidCard", "ValidActivatingPlayer", "TriggerZones", "Phase", "Condition",
		"Subtype", "ExhaustsOnUse", "Execute", "TriggerDescription"],
	"R": ["Event", "ActiveZones", "ValidToken", "ValidCard", "DrawStage",
		"RedirectTo", "ReplaceWith", "Description"],
}
const REFERENCES: Array[String] = [
	"SubAbility", "FollowUp", "IfPaid", "IfYouDo", "WhenYouDo", "IfYouDont",
	"AlternativeResolve", "IfNotFound",
]
const NUMERIC_FIELDS: Array[String] = [
	"NumDmg", "NumCard", "NumCards", "Num", "Amount", "Pow", "PowerBonus",
	"ToughnessBonus", "ChoiceMin", "ChoiceMax", "NumTarget",
]
const NUMERIC_EXPRESSIONS: Array[String] = [
	"Card.Source.Power", "Card.SourceTarget.Power", "Card.Remembered.Power",
	"Card.Remembered.Toughness", "FightsWonThisTurn",
	"PreviousResult.Damage", "PreviousResult.LastAmount",
]

static func normalize(line: String) -> String:
	var fields: PackedStringArray = line.split("|")
	for index: int in range(fields.size()):
		var part: String = fields[index].strip_edges()
		var separator: int = part.find("$")
		if separator >= 0:
			part = part.substr(0, separator).strip_edges() + "$ " + part.substr(separator + 1).strip_edges()
		fields[index] = part
	return " | ".join(fields)

## Validate syntax and references without reading printed rules or mutating the catalog.
static func validate(properties: Dictionary, loader: CardLoader) -> String:
	var definitions: Dictionary = {}
	for line: String in properties.get("SVar", []):
		var pair: PackedStringArray = line.split("$", true, 1)
		if pair.size() != 2 or pair[0].is_empty() or pair[1].strip_edges().is_empty():
			return "malformed SVar '" + line + "'"
		var name: String = pair[0].strip_edges()
		if definitions.has(name):
			return "duplicate SVar '" + name + "'"
		definitions[name] = pair[1].strip_edges()
	for name: String in definitions:
		var error: String = _effect_line(definitions[name], definitions, loader, true)
		if not error.is_empty():
			return "SVar " + name + ": " + error
	var completed: Dictionary = {}
	for name: String in definitions:
		if _has_cycle(name, definitions, {}, completed):
			return "cyclic SVar reference at '" + name + "'"
	for kind: String in ["T", "R", "A", "AA", "S", "E"]:
		for line: String in properties.get(kind, []):
			var error: String = _ability_line(kind, line, definitions, loader) \
				if kind != "E" else _effect_line(line.trim_prefix("$ "), definitions, loader)
			if not error.is_empty():
				return kind + ": " + error
			if kind == "E" and _spell_targets_depend_on_payment(line.trim_prefix("$ "), definitions):
				return "E: targeted repetitions depending on payment require a separate queued effect"
	for kind: String in ["AC", "AC$"]:
		for line: String in properties.get(kind, []):
			var error: String = _additional_cost(line, loader)
			if not error.is_empty():
				return kind + ": " + error
	for definition: String in loader.parse_casting_conditions(properties):
		if ActionCondition.parse(definition) == null:
			return "CC: invalid casting condition '" + definition + "'"
	return ""

static func _spell_targets_depend_on_payment(line: String, definitions: Dictionary) -> bool:
	var fields: Dictionary = {}
	for part: String in line.split(" | ").slice(1):
		var pair: PackedStringArray = part.split("$", true, 1)
		if pair.size() == 2:
			fields[pair[0]] = pair[1].strip_edges()
	if str(fields.get("ForEach", "")).begins_with("Paid.") \
			and (fields.has("ValidTgts") or fields.has("ValidTargets")):
		return true
	for key: String in ["SubAbility", "FollowUp", "IfPaid", "IfYouDo", "IfYouDont",
			"AlternativeResolve", "IfNotFound"]:
		var name: String = fields.get(key, "")
		if definitions.has(name) and _spell_targets_depend_on_payment(definitions[name], definitions):
			return true
	return false

static func _implemented(name: String) -> bool:
	return EffectType.is_valid_string(name) and EffectFactory.supports(EffectType.string_to_type(name))

static func _effect_line(line: String, definitions: Dictionary, loader: CardLoader,
		allow_modifier: bool = false) -> String:
	var parts: PackedStringArray = line.split(" | ")
	var effect_name: String = parts[0]
	if not _implemented(effect_name) and not (allow_modifier and effect_name == "ReplaceToken"):
		return "unsupported effect '" + effect_name + "'"
	var fields: Dictionary = {}
	for part: String in parts.slice(1):
		var key: String = part.get_slice("$", 0)
		if effect_name == "CreateDelayedEffect" and key in loader.DELAYED_CONTROL_FIELDS:
			continue
		if fields.has(key):
			return "duplicate field '" + key + "'"
		fields[key] = part.get_slice("$", 1).strip_edges()
		var error: String = _effect_field(part, definitions, loader)
		if not error.is_empty():
			return error
		if key in ["Origin", "Destination"] and effect_name != "MoveCard":
			var zone: GameZone.e = Effect.try_parse_destination(fields[key], true)
			if GameZone.is_camp_zone(zone) or GameZone.is_combat_zone(zone):
				return "Camp and Combat selectors require MoveCard"
		if fields[key] == "Hand.TargetController" \
				and (key != "Destination" or effect_name != "MoveCard"):
			return "Hand.TargetController is only supported by MoveCard"
		if fields[key] == "Hand.OpponentAtLocation" and key != "Origin":
			return "Hand.OpponentAtLocation is only supported as an origin"
		if key == "Duration" and fields[key] == "UntilPlayed" and effect_name not in ["ReduceCost", "IncreaseCost"]:
			return "UntilPlayed is only supported by ReduceCost and IncreaseCost"
	if effect_name == "ReduceCost":
		var selector_valid: bool = (fields.get("Defined", "") == "LastDrafted" and not fields.has("Affected")) \
			or (fields.get("Affected", "") == "Card.Remembered" and not fields.has("Defined"))
		if not selector_valid:
			return "ReduceCost requires Defined$ LastDrafted or Affected$ Card.Remembered"
		if fields.get("Duration", "Permanent") not in ["Permanent", "EndOfTurn", "UntilPlayed"]:
			return "unsupported ReduceCost duration"
	if effect_name == "SpreadDamage" and fields.get("Location", "") != "Source":
		return "SpreadDamage requires Location$ Source"
	if effect_name == "IncreaseCost" and fields.get("Duration", "Permanent") not in ["Permanent", "EndOfTurn", "UntilPlayed"]:
		return "unsupported IncreaseCost duration"
	if effect_name == "AddColor":
		var error: String = _add_color_fields(fields)
		if not error.is_empty():
			return error
	return _field_constraints(fields)

static func _add_color_fields(fields: Dictionary) -> String:
	for key: String in fields:
		if key not in ["AB", "Cost", "Description", "Activator", "Defined", "Colors",
				"Choice", "Duration", "Condition", "ForEach", "SpellDescription"] \
				and key not in REFERENCES:
			return "unsupported AddColor field '" + key + "'"
	var effect: Effect = EffectFactory.create_effect(EffectType.Type.ADD_COLOR)
	if not effect.validate_parameters(fields):
		return "AddColor requires Defined$ Self, Choice$ Random, and a nonempty valid Colors$ list; only Permanent duration is supported"
	return ""

static func _effect_field(part: String, definitions: Dictionary, loader: CardLoader) -> String:
	var pair: PackedStringArray = part.split("$", true, 1)
	if pair.size() != 2 or (pair[1].strip_edges().is_empty() \
			and pair[0] != "SpellDescription"):
		return "malformed field '" + part + "'"
	var key: String = pair[0]
	var value: String = pair[1].strip_edges()
	if key in REFERENCES:
		if not definitions.has(value):
			return "unknown SVar '" + value + "' in " + key
		return "" if _implemented(str(definitions[value]).get_slice(" | ", 0)) \
			else "unsupported executable SVar '" + value + "'"
	if key == "SpellDescription":
		return ""
	var base_key: String = key.trim_prefix("Alternative")
	if base_key != "NumTarget" and loader._parse_effect_parameters_from_parts([base_key + "$ " + value]).is_empty():
		return "unsupported field '" + key + "'"
	if base_key in ["Mandatory", "Optional", "TrackExile", "RefreshReward", "Strongest"] \
			and value.to_lower() not in ["true", "false"]:
		return "invalid boolean in '" + key + "'"
	if base_key in NUMERIC_FIELDS and not value.is_valid_int() and value not in NUMERIC_EXPRESSIONS:
		return "invalid numeric expression '" + value + "' in " + key
	if base_key in ["ChoiceMin", "ChoiceMax"] and value.is_valid_int() and int(value) < 0:
		return "invalid choice bound in '" + key + "'"
	if base_key == "ForEach":
		var path: PackedStringArray = value.split(".")
		if path.size() != 4 or path[0] != "Paid" \
				or path[1] not in ["Sacrifices", "Replacements", "Recycled"] \
				or path[2] != "Colors" or path[3] not in ["Red", "Green", "Blue", "White", "Black"]:
			return "unsupported ForEach '" + value + "'"
	if base_key in ["ValidCard", "ValidCards", "ValidTgts", "ValidTargets", "SourceValidTargets", "CountValid"] \
			and not CardFilter.is_valid(value):
		return "invalid filter '" + value + "'"
	if base_key == "Condition" and value != "IfAlive":
		return "unsupported effect condition '" + value + "'"
	if base_key == "TargetCondition" and not MatchAbilities.is_condition_supported(value):
		return "unsupported target condition '" + value + "'"
	if base_key == "Target" and value not in TargetResolver.TARGETS:
		return "unsupported Target '" + value + "'"
	if base_key == "Choice" and value.to_lower() not in ["random", "player"]:
		return "unsupported Choice '" + value + "'"
	if base_key == "ChoiceMode" and value.to_lower() not in ["exact", "upto", "atleast"]:
		return "unsupported ChoiceMode '" + value + "'"
	if base_key == "Duration" and value not in Effect.DURATIONS and value != "UntilPlayed":
		return "unsupported Duration '" + value + "'"
	if base_key in ["Origin", "Destination"] \
			and Effect.try_parse_destination(value, true) == GameZone.e.UNKNOWN:
		return "unsupported zone '" + value + "' in " + key
	return ""

static func _ability_line(kind: String, line: String, definitions: Dictionary, loader: CardLoader) -> String:
	var fields: Dictionary = {}
	var text: String = "AB" + line if kind == "AA" and line.begins_with("$ ") else line
	for part: String in text.split(" | "):
		var pair: PackedStringArray = part.split("$", true, 1)
		if pair.size() != 2 or (pair[1].strip_edges().is_empty() \
				and pair[0] not in ["Description", "TriggerDescription"]):
			return "malformed field '" + part + "'"
		var key: String = pair[0]
		var value: String = pair[1].strip_edges()
		if fields.has(key) and key != "Cost":
			return "duplicate field '" + key + "'"
		fields[key] = value
		if ABILITY_FIELDS.has(kind):
			if key not in ABILITY_FIELDS[kind]:
				return "unsupported field '" + key + "'"
			if key in ["Condition", "ResolutionCondition"] and not MatchAbilities.is_condition_supported(value):
				return "unsupported trigger condition '" + value + "'"
			if key in ["ValidCard", "ValidToken"] and not CardFilter.is_valid(value):
				return "invalid filter '" + value + "'"
			if key == "ExhaustsOnUse" and value.to_lower() not in ["true", "false"]:
				return "invalid boolean in ExhaustsOnUse"
		elif key == "AB":
			if not _implemented(value) and not (kind == "S" and value in ["SetBaseStats", "AllColors"]):
				return "unsupported ability effect '" + value + "'"
		elif key == "Cost" and kind in ["A", "AA"]:
			var costs: Array[Dictionary] = loader.parse_activation_costs(value)
			if costs.is_empty():
				return "empty activation cost"
			for cost: Dictionary in costs:
				if cost.get("type") == "Unknown":
					return "unsupported activation cost '" + value + "'"
				if cost.get("type") == "Sacrifice" and (int(cost.get("count", 1)) < 1 \
						or str(cost.get("target", "")).is_empty() \
						or not CardFilter.is_valid(str(cost.get("target", "Card")))):
					return "invalid sacrifice cost '" + value + "'"
				if cost.get("type") == "PayMana" and int(cost.get("amount", 0)) < 0:
					return "invalid gold cost '" + value + "'"
				if cost.get("type") == "Tap" and cost.get("target") != "Self":
					return "unsupported tap cost '" + value + "'"
		elif key in ["Description", "Activator"] and kind in ["A", "AA"]:
			if key == "Activator" and value != "Any":
				return "unsupported Activator '" + value + "'"
		else:
			var error: String = _effect_field(part, definitions, loader)
			if not error.is_empty():
				return error
	if kind == "T":
		if not TriggerType.is_valid_string(fields.get("Mode", "")) \
				or fields.get("Mode") in ["CardPlayed", "CARD_PLAYED"]:
			return "unsupported or missing Mode '" + str(fields.get("Mode", "")) + "'"
		if fields["Mode"] == "Phase" and not loader.PHASE_EVENTS.has(fields.get("Phase", "")):
			return "unsupported or missing Phase '" + str(fields.get("Phase", "")) + "'"
		if not fields.has("Execute"):
			return "missing Execute"
		for name: String in str(fields["Execute"]).split("&"):
			name = name.strip_edges()
			if not definitions.has(name) and not _implemented(name):
				return "unknown Execute '" + name + "'"
			if definitions.has(name) and not _implemented(str(definitions[name]).get_slice(" | ", 0)):
				return "unsupported executable SVar '" + name + "'"
	elif kind == "R":
		if not EffectType.is_valid_string(fields.get("Event", "")):
			return "unsupported or missing Event"
		var replacement: String = fields.get("ReplaceWith", "")
		if fields.get("RedirectTo", "") != "Compartment" and not definitions.has(replacement):
			return "unknown ReplaceWith '" + replacement + "'"
	elif not fields.has("AB"):
		return "missing AB"
	if fields.get("Duration", "") == "UntilPlayed" and fields.get("AB", "") not in ["ReduceCost", "IncreaseCost"]:
		return "UntilPlayed is only supported by ReduceCost and IncreaseCost"
	if fields.get("AB", "") == "ReduceCost":
		var selector_valid: bool = (fields.get("Defined", "") == "LastDrafted" and not fields.has("Affected")) \
			or (fields.get("Affected", "") == "Card.Remembered" and not fields.has("Defined"))
		if not selector_valid or fields.get("Duration", "Permanent") not in ["Permanent", "EndOfTurn", "UntilPlayed"]:
			return "invalid ReduceCost selector or duration"
	if fields.get("AB", "") == "IncreaseCost" and fields.get("Duration", "Permanent") not in ["Permanent", "EndOfTurn", "UntilPlayed"]:
		return "unsupported IncreaseCost duration"
	if fields.get("AB", "") == "AddColor":
		var error: String = _add_color_fields(fields)
		if not error.is_empty():
			return error
	return _field_constraints(fields)

static func _field_constraints(fields: Dictionary) -> String:
	var continuations: Dictionary = {}
	for key: String in fields:
		if key not in REFERENCES:
			continue
		var branch: String = "fallback" if key in ["AlternativeResolve", "IfNotFound"] else "continuation"
		if continuations.has(branch):
			return "conflicting " + branch + " fields '" + continuations[branch] + "' and '" + key + "'"
		continuations[branch] = key
	for prefix: String in ["", "Alternative"]:
		var minimum: String = fields.get(prefix + "ChoiceMin", "")
		var maximum: String = fields.get(prefix + "ChoiceMax", "")
		if minimum.is_valid_int() and maximum.is_valid_int() and int(minimum) > int(maximum):
			return "inconsistent choice bounds"
	return ""

static func validate_ability(ability: CardAbility) -> String:
	if ability is StaticAbility:
		return ""
	var parameters: Dictionary = ability.effect_parameters.duplicate()
	var effect_type: EffectType.Type = ability.effect_type
	if ability is ReplacementAbility:
		if not ability.replacement_effect is ReplaceEventEffect:
			return ""
		var definition: Dictionary = parameters.get("svar_data", {})
		effect_type = EffectType.string_to_type(definition.get("effect_type", ""))
		parameters = definition.get("parameters", {})
	elif ability is ActivatedAbility:
		parameters.merge(ability.targeting_requirements, false)
	if not ability is ReplacementAbility:
		for selector: String in ["Target", "ValidTargets", "ValidCards"]:
			if parameters.has(selector):
				parameters["Targets"] = []
	return validate_instruction(effect_type, parameters)

static func validate_instruction(effect_type: EffectType.Type, parameters: Dictionary) -> String:
	if not EffectFactory.supports(effect_type):
		return "unsupported executable effect " + EffectType.type_to_string(effect_type)
	if parameters.has("Target") and parameters["Target"] not in TargetResolver.TARGETS:
		return "unsupported Target '" + str(parameters["Target"]) + "'"
	for reference: String in ["subAbility", "ifPaid", "followUp", "alternativeResolve"]:
		var prefix: String = "alternativeResolve" if reference == "alternativeResolve" else "subAbility"
		if parameters.has(reference) and not parameters.has(prefix + "_effect_type"):
			return "unresolved continuation '" + str(parameters[reference]) + "'"
	var checked: Dictionary = parameters.duplicate()
	if parameters.get("Target", "") in TargetResolver.TARGETS or (parameters.has("ValidCards") \
			and (str(parameters.get("Choice", "")).to_lower() == "player" \
			or (str(parameters.get("Choice", "")).to_lower() == "random" and parameters.has("NumCard")))):
		checked["Targets"] = []
	var effect: Effect = EffectFactory.create_effect(effect_type)
	if not effect.validate_parameters(checked):
		return "invalid or missing required parameters for " + EffectType.type_to_string(effect_type)
	if effect_type == EffectType.Type.CREATE_DELAYED_EFFECT:
		var nested: Dictionary = parameters.get("NestedParameters", {}).duplicate()
		for binding: Dictionary in parameters.get("BindingSpecifications", []):
			nested[binding["parameter"]] = binding.get("value", "__bound_value__")
		var error: String = validate_instruction(parameters["NestedEffectType"], nested)
		if not error.is_empty():
			return "delayed " + error
	for prefix: String in ["subAbility", "alternativeResolve"]:
		if parameters.has(prefix + "_effect_type"):
			var error: String = validate_instruction(
				EffectType.string_to_type(parameters[prefix + "_effect_type"]),
				parameters.get(prefix + "_parameters", {}))
			if not error.is_empty():
				return prefix + ": " + error
	var alternative: Dictionary = {}
	for key: String in parameters:
		if key.begins_with("Alternative"):
			alternative[key.trim_prefix("Alternative")] = parameters[key]
	if not alternative.is_empty():
		checked.merge(alternative, true)
		if not effect.validate_parameters(checked):
			return "invalid alternative parameters for " + EffectType.type_to_string(effect_type)
	return ""

static func _has_cycle(name: String, definitions: Dictionary, visiting: Dictionary,
		completed: Dictionary) -> bool:
	if visiting.has(name):
		return true
	if completed.has(name):
		return false
	visiting[name] = true
	for part: String in str(definitions[name]).split(" | ").slice(1):
		var pair: PackedStringArray = part.split("$", true, 1)
		if pair.size() == 2 and pair[0] in REFERENCES:
			var reference: String = pair[1].strip_edges()
			if definitions.has(reference) and _has_cycle(reference, definitions, visiting, completed):
				return true
	visiting.erase(name)
	completed[name] = true
	return false

static func _additional_cost(line: String, loader: CardLoader) -> String:
	var parsed: Dictionary = loader.parse_single_additional_cost(line)
	var cost_type: String = parsed.get("cost_type", "")
	if cost_type.is_empty():
		return "unsupported additional cost '" + line + "'"
	var has_count: bool = false
	var has_min_count: bool = false
	for part: String in line.split(" | ").slice(1):
		if part.begins_with("Count ") or part.begins_with("MinCount ") or part.begins_with("AddReduction "):
			has_count = has_count or part.begins_with("Count ")
			has_min_count = has_min_count or part.begins_with("MinCount ")
			var number: String = part.get_slice(" ", 1)
			if not number.is_valid_int() or int(number) < 0:
				return "invalid additional cost '" + part + "'"
		elif part.begins_with("Amount$ "):
			var amount: String = part.trim_prefix("Amount$ ")
			if cost_type != "Recycle" and not amount.is_valid_int() and amount != "FightsWonThisTurn":
				return "invalid additional cost amount '" + amount + "'"
		elif part.begins_with("ValidCard$ ") or part.begins_with("ValidCardAlt$ "):
			if not CardFilter.is_valid(part.split("$ ", true, 1)[1]):
				return "invalid additional cost filter '" + part + "'"
		else:
			return "unsupported additional cost field '" + part + "'"
	if cost_type == "SacrificePermanent" and has_count and has_min_count:
		return "SacrificePermanent cannot specify both Count and MinCount"
	return ""
