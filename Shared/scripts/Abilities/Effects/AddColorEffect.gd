extends Effect
class_name AddColorEffect

## Gain one absent color; selection and mutation happen in the replaceable rule.
const COLORS: Dictionary = {
	"Blue": CardData.CardColor.BLUE,
	"Black": CardData.CardColor.BLACK,
	"Green": CardData.CardColor.GREEN,
	"White": CardData.CardColor.WHITE,
	"Red": CardData.CardColor.RED,
}

## Reject the entire list on any invalid entry, including empty comma entries.
static func parse_colors(value: Variant) -> Array[CardData.CardColor]:
	var result: Array[CardData.CardColor] = []
	if not value is String or value.strip_edges().is_empty():
		return result
	for entry: String in value.split(",", true):
		var name: String = entry.strip_edges()
		if not COLORS.has(name):
			return []
		var color: CardData.CardColor = COLORS[name]
		if color not in result:
			result.append(color)
	return result

func validate_parameters(parameters: Dictionary) -> bool:
	if parameters.get("Defined", "") != "Self" \
			or str(parameters.get("Choice", "")).to_lower() != "random" \
			or parameters.get("Duration", "Permanent") != "Permanent":
		return false
	for selector: String in ["Affected", "Target", "ValidTargets", "ValidTgts",
			"ValidCard", "ValidCards", "SourceValidTargets", "Origin", "Destination",
			"ChoiceMode", "ChoiceMin", "ChoiceMax", "NumCard", "NumCards", "NumTarget"]:
		if parameters.has(selector):
			return false
	return not parse_colors(parameters.get("Colors")).is_empty()

func create_events(parameters: Dictionary, context: EffectExecutionContext) -> Array[GameEventScript]:
	# LKI may supply characteristics but is not a writable Self.
	if context.source_live_zone() == GameZone.e.UNKNOWN:
		return []
	return [context.source_event(EffectType.Type.ADD_COLOR, parameters)]
