extends RefCounted
class_name EffectFactory

const IMPLEMENTATIONS: Dictionary = {
	EffectType.Type.DEAL_DAMAGE: preload("res://Shared/scripts/Abilities/Effects/DealDamageEffect.gd"),
	EffectType.Type.REDIRECT_DAMAGE: preload("res://Shared/scripts/Abilities/Effects/RedirectDamageEffect.gd"),
	EffectType.Type.DESTROY: preload("res://Shared/scripts/Abilities/Effects/DestroyEffect.gd"),
	EffectType.Type.HEAL: preload("res://Shared/scripts/Abilities/Effects/HealGameEffect.gd"),
	EffectType.Type.PUMP: preload("res://Shared/scripts/Abilities/Effects/PumpEffect.gd"),
	EffectType.Type.WEAKEN: preload("res://Shared/scripts/Abilities/Effects/WeakenEffect.gd"),
	EffectType.Type.ADD_KEYWORD: preload("res://Shared/scripts/Abilities/Effects/AddKeywordEffect.gd"),
	EffectType.Type.CREATE_TOKEN: preload("res://Shared/scripts/Abilities/Effects/CreateTokenEffect.gd"),
	EffectType.Type.CREATE_CARD: preload("res://Shared/scripts/Abilities/Effects/CreateCardEffect.gd"),
	EffectType.Type.CAST: preload("res://Shared/scripts/Abilities/Effects/CastEffect.gd"),
	EffectType.Type.CREATE_DELAYED_EFFECT: preload("res://Shared/scripts/Abilities/Effects/CreateDelayedEffectEffect.gd"),
	EffectType.Type.DRAW: preload("res://Shared/scripts/Abilities/Effects/DrawCardEffect.gd"),
	EffectType.Type.ADD_TYPE: preload("res://Shared/scripts/Abilities/Effects/AddTypeEffect.gd"),
	EffectType.Type.ADD_COLOR: preload("res://Shared/scripts/Abilities/Effects/AddColorEffect.gd"),
	EffectType.Type.CHANGE_ART: preload("res://Shared/scripts/Abilities/Effects/ChangeArtEffect.gd"),
	EffectType.Type.MOVE_CARD: preload("res://Shared/scripts/Abilities/Effects/MoveCardEffect.gd"),
	EffectType.Type.SWITCH_POSITIONS: preload("res://Shared/scripts/Abilities/Effects/SwitchPositionsEffect.gd"),
	EffectType.Type.SACRIFICE: preload("res://Shared/scripts/Abilities/Effects/SacrificeEffect.gd"),
	EffectType.Type.REMOVE_CARD_FROM_PLAY: preload("res://Shared/scripts/Abilities/Effects/RemoveCardFromPlayEffect.gd"),
	EffectType.Type.ADD_GOLD: preload("res://Shared/scripts/Abilities/Effects/AddGoldEffect.gd"),
	EffectType.Type.LOSE_GOLD: preload("res://Shared/scripts/Abilities/Effects/LoseGoldEffect.gd"),
	EffectType.Type.REFRESH_COMBAT: preload("res://Shared/scripts/Abilities/Effects/RefreshCombatEffect.gd"),
	EffectType.Type.ADD_LOCATION_SHIELD: preload("res://Shared/scripts/Abilities/Effects/AddLocationShieldEffect.gd"),
	EffectType.Type.SPREAD_DAMAGE: preload("res://Shared/scripts/Abilities/Effects/SpreadDamageEffect.gd"),
	EffectType.Type.ADD_CAST_DISCOUNT: preload("res://Shared/scripts/Abilities/Effects/AddCastDiscountEffect.gd"),
	EffectType.Type.DUPLICATE: preload("res://Shared/scripts/Abilities/Effects/DuplicateEffect.gd"),
	EffectType.Type.DRAFT: preload("res://Shared/scripts/Abilities/Effects/DraftEffect.gd"),
	EffectType.Type.RECYCLE: preload("res://Shared/scripts/Abilities/Effects/RecycleEffect.gd"),
	EffectType.Type.CHANNEL: preload("res://Shared/scripts/Abilities/Effects/ChannelEffect.gd"),
	EffectType.Type.REDUCE_COST: preload("res://Shared/scripts/Abilities/Effects/ReduceCostEffect.gd"),
	EffectType.Type.INCREASE_COST: preload("res://Shared/scripts/Abilities/Effects/IncreaseCostEffect.gd"),
	EffectType.Type.RELIC_DURABILITY_TICK: preload("res://Shared/scripts/Abilities/Effects/RelicDurabilityEffect.gd"),
}
const GENERIC_EFFECTS: Array[EffectType.Type] = [
	EffectType.Type.RECYCLE_CARD, EffectType.Type.COUNTDOWN_TICK, EffectType.Type.RAISE_COUNTDOWN,
]

static func supports(effect_type: EffectType.Type) -> bool:
	return IMPLEMENTATIONS.has(effect_type) or effect_type in GENERIC_EFFECTS

static func create_effect(effect_type: EffectType.Type) -> Effect:
	if effect_type in GENERIC_EFFECTS:
		return Effect.new(effect_type)
	if IMPLEMENTATIONS.has(effect_type):
		var implementation: GDScript = IMPLEMENTATIONS[effect_type]
		return implementation.new()
	push_error("Unknown effect type: " + str(effect_type))
	return null

static func execute_effect(effect_type: EffectType.Type, parameters: Dictionary, source_card_data: CardData, host: Object) -> OperationResult:
	var game_context: MatchRuntime = MatchContext.from_host(host)
	"""Convenience method to create and run an effect in one call"""
	var effect = create_effect(effect_type)
	if effect:
		return await effect.resolve(parameters, source_card_data, game_context)
	push_error("Failed to create effect for type: " + EffectType.type_to_string(effect_type))
	return OperationResult.new(OperationResult.Status.FAILED)
