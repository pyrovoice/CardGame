extends Keyword
class_name SurvivorKeyword

func get_keyword_name() -> String:
	return "Survivor"

func register_abilities(card: CardData) -> Array[CardAbility]:
	var replacement: ReplacementEffect = SurvivorReplacementEffect.new(
		card, {"EventType": EffectType.Type.SACRIFICE, "ActiveZones": "Battlefield"}, {})
	var ability: ReplacementAbility = ReplacementAbility.new(card, EffectType.Type.SACRIFICE, replacement)
	var result: Array[CardAbility] = [ability]
	return result

func on_apply(card: CardData, game: MatchRuntime) -> void:
	for ability: ReplacementAbility in card.replacement_abilities:
		if ability.replacement_effect is SurvivorReplacementEffect:
			ability.apply_to_game(game)
			return
	for ability: CardAbility in register_abilities(card):
		card.add_ability(ability)
		(ability as ReplacementAbility).apply_to_game(game)
