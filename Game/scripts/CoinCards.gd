extends RefCounted
class_name CoinCards

const HAND_EMPTY_TIMING: StringName = &"CoinHandEmpty"

static func queue_channel_bonus(game: MatchRuntime, card: CardData, was_coin: bool, coin_bonus: String) -> void:
	if not was_coin:
		return
	if coin_bonus == "None":
		return
	if game.data.non_copper_coin_channeled_turn == game.data.current_turn.value:
		return
	game.data.non_copper_coin_channeled_turn = game.data.current_turn.value
	var effect_type: EffectType.Type = EffectType.Type.ADD_GOLD
	var parameters: Dictionary = {"Amount": 1}
	match coin_bonus:
		"Gold":
			pass
		"Archetype":
			parameters["_CoinArchetypeGold"] = true
		"Draw":
			effect_type = EffectType.Type.CREATE_DELAYED_EFFECT
			parameters = {"DelayedConfiguration": {
				"timing_event": HAND_EMPTY_TIMING,
				"source_zones": [GameZone.e.HAND_PLAYER],
				"controller": Effect.GameEventScript.Owner.PLAYER,
				"source_controller": Effect.GameEventScript.Owner.PLAYER,
				"schedule_context": {"CoinTurn": game.data.current_turn.value},
				"cleanup_at_end_of_turn": true,
				"instructions": [{"effect_type": EffectType.Type.DRAW, "effect_parameters": {"Amount": 1}}],
			}}
		_:
			push_warning("CoinCards: unknown non-copper bonus '" + coin_bonus + "' on " + card.cardName)
			return
	var ability := TriggeredAbility.new(card, TriggeredAbility.GameEventType.CARD_CHANNELED, effect_type)
	ability.effect_parameters = parameters
	ability.description = card.text_box
	game.trigger_queue.add_resolvable(card, ability, {
		"eventOwner": Effect.GameEventScript.Owner.PLAYER,
		CardAbility.SOURCE_ZONES: [GameZone.e.HAND_PLAYER],
	})
