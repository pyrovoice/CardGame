extends Object
class_name ArchetypeEffectLibrary

## Builds and registers the passive ability configured by a deck's JSON definition.

static func create_and_register(configuration: Dictionary, game: MatchRuntime) -> void:
	for ability: LingeringEffect in create_abilities(configuration):
		game.lingering_controller.register(ability)

static func create_abilities(configuration: Dictionary) -> Array[LingeringEffect]:
	var result: Array[LingeringEffect] = []
	if configuration.is_empty():
		return result
	var trigger_name: String = configuration.get("trigger", "")
	var trigger_value: int = TriggeredAbility.GameEventType.get(trigger_name, -1)
	var effect_name: String = configuration.get("effect", "")
	var effect_type: EffectType.Type = EffectType.string_to_type(effect_name)
	var source_name: String = configuration.get("source_name", "")
	var effect_parameters: Variant = configuration.get("effect_parameters")
	if trigger_value < 0 or effect_type == EffectType.Type.NONE or source_name.strip_edges().is_empty() \
			or typeof(effect_parameters) != TYPE_DICTIONARY:
		push_error("ArchetypeEffectLibrary: invalid archetype power configuration")
		return result
	for field: String in ["one_shot", "exhausts_on_use", "refreshes_on_turn_start"]:
		if typeof(configuration.get(field)) != TYPE_BOOL:
			push_error("ArchetypeEffectLibrary: invalid archetype power configuration")
			return result

	var source: CardData = CardData.new()
	source.cardName = source_name
	source.playerControlled = true
	source.playerOwned = true
	var ability: LingeringEffect = LingeringEffect.new(source, trigger_value, effect_type)
	ability.controller = Effect.GameEventScript.Owner.PLAYER
	ability.source_controller = Effect.GameEventScript.Owner.PLAYER
	ability.one_shot = configuration["one_shot"]
	ability.exhausts_on_use = configuration["exhausts_on_use"]
	ability.refreshes_on_turn_start = configuration["refreshes_on_turn_start"]
	ability.effect_parameters = effect_parameters.duplicate(true)
	result.append(ability)
	return result
