extends Keyword
class_name CorruptedKeyword

func get_keyword_name() -> String:
	return "Corrupted"

func stat_bonus(card: CardData, property_name: String) -> int:
	if property_name in ["power", "toughness"] and GameZone.is_in_play(card.current_zone):
		return card.get_original_stat("goldCost")
	return 0

func on_battlefield_death(card: CardData, game: MatchRuntime) -> void:
	var ability: LingeringEffect = LingeringEffect.new(
		card, TriggeredAbility.GameEventType.CARD_DIED, EffectType.Type.CREATE_CARD)
	ability.controller = Effect.GameEventScript.Owner.PLAYER
	ability.source_controller = Effect.GameEventScript.Owner.PLAYER
	ability.trigger_conditions[TriggeredAbility.TriggerCondition.VALID_CARD] = "Card.Self"
	ability.effect_parameters = {
		"Pool": "Punglynd_Corrupted",
		"Num": 1,
		"IncludeLegendary": true,
	}
	game.lingering_controller.register(ability)
