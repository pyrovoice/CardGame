extends FleetingKeyword
class_name EphemeralKeyword

func get_keyword_name() -> String:
	return "Ephemeral"

func register_abilities(card: CardData) -> Array[CardAbility]:
	var abilities: Array[CardAbility] = super.register_abilities(card)
	for ability: CardAbility in abilities:
		ability.effect_parameters["Cause"] = "Discard"
	return abilities
