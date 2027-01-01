extends "res://Shared/scripts/Abilities/Events/EventRule.gd"

const AddColorEffectScript = preload("res://Shared/scripts/Abilities/Effects/AddColorEffect.gd")

func can_continue(game_context: MatchRuntime) -> bool:
	if not super.can_continue(game_context):
		return false
	var context: EffectExecutionContext = EffectExecutionContext.new(
		event.parameters, event.source, game_context)
	return context.source_live_zone() != GameZone.e.UNKNOWN

func apply(_game_context: MatchRuntime) -> Array[CardData]:
	var targets: Array = event.parameters.get("Targets", [])
	var effect: Effect = AddColorEffectScript.new()
	if not effect.validate_parameters(event.parameters) or targets.size() != 1 \
			or targets[0] != event.source or not event.source:
		application_succeeded = false
		return []
	var card: CardData = event.source
	var effective_colors: Array[CardData.CardColor] = card.get_effective_colors()
	var eligible: Array[CardData.CardColor] = []
	for color: CardData.CardColor in AddColorEffectScript.parse_colors(event.parameters.get("Colors")):
		if color not in effective_colors:
			eligible.append(color)
	if eligible.is_empty():
		return []
	var chosen: CardData.CardColor = eligible[randi_range(0, eligible.size() - 1)]
	# Base colors are never cleared by zone changes or turn cleanup.
	card.colors.append(chosen)
	applied_data["color"] = chosen
	card.dirty_data.emit()
	return [card]
