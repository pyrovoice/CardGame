extends Keyword
class_name DuplicateKeyword

const PREFIX: String = "Duplicate "

func get_keyword_name() -> String:
	return "Duplicate"

func should_register_for(card: CardData) -> bool:
	for keyword: String in card._keywords:
		if keyword.begins_with(PREFIX):
			return true
	return false

func register_abilities(card: CardData) -> Array[CardAbility]:
	for keyword: String in card._keywords:
		if not keyword.begins_with(PREFIX):
			continue
		var count_text: String = keyword.trim_prefix(PREFIX)
		if not count_text.is_valid_int() or int(count_text) <= 0:
			push_error("DuplicateKeyword: expected a positive count in '" + keyword + "'")
			return []
		var ability := TriggeredAbility.new(
			card,
			TriggeredAbility.GameEventType.CARD_ENTERED_PLAY,
			EffectType.Type.DUPLICATE
		)
		ability.effect_parameters = {"Amount": int(count_text), "DuplicateKeyword": keyword}
		ability.trigger_conditions[TriggeredAbility.TriggerCondition.VALID_CARD] = "Card.Self"
		ability.trigger_conditions[TriggeredAbility.TriggerCondition.TRIGGER_ZONES] = \
			GameZone.parse_trigger_zones("Battlefield")
		var abilities: Array[CardAbility] = [ability]
		return abilities
	return []
