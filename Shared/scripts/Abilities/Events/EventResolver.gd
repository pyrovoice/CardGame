extends RefCounted
class_name EventResolver

const GameEventScript = preload("res://Shared/scripts/Abilities/Events/GameEvent.gd")
const EventRuleScript = preload("res://Shared/scripts/Abilities/Events/EventRule.gd")
const Owner = GameEventScript.Owner

const BUILTIN_RULES: Dictionary[EffectType.Type, Script] = {
	EffectType.Type.ADD_GOLD: preload("res://Shared/scripts/Abilities/Events/Rules/AddGoldRule.gd"),
	EffectType.Type.LOSE_GOLD: preload("res://Shared/scripts/Abilities/Events/Rules/LoseGoldRule.gd"),
	EffectType.Type.REFRESH_COMBAT: preload("res://Shared/scripts/Abilities/Events/Rules/RefreshCombatRule.gd"),
	EffectType.Type.CAST: preload("res://Shared/scripts/Abilities/Events/Rules/CastCardRule.gd"),
	EffectType.Type.CREATE_TOKEN: preload("res://Shared/scripts/Abilities/Events/Rules/CreateTokensRule.gd"),
	EffectType.Type.DEAL_DAMAGE: preload("res://Shared/scripts/Abilities/Events/Rules/DealDamageRule.gd"),
	EffectType.Type.ADD_LOCATION_SHIELD: preload("res://Shared/scripts/Abilities/Events/Rules/AddLocationShieldRule.gd"),
	EffectType.Type.SPREAD_DAMAGE: preload("res://Shared/scripts/Abilities/Events/Rules/SpreadDamageRule.gd"),
	EffectType.Type.ADD_CAST_DISCOUNT: preload("res://Shared/scripts/Abilities/Events/Rules/AddCastDiscountRule.gd"),
	EffectType.Type.DUPLICATE: preload("res://Shared/scripts/Abilities/Events/Rules/DuplicateRule.gd"),
	EffectType.Type.REDIRECT_DAMAGE: preload("res://Shared/scripts/Abilities/Events/Rules/RedirectDamageRule.gd"),
	EffectType.Type.CREATE_DELAYED_EFFECT: preload("res://Shared/scripts/Abilities/Events/Rules/DelayedAbilityRule.gd"),
	EffectType.Type.DRAW: preload("res://Shared/scripts/Abilities/Events/Rules/DrawCardRule.gd"),
	EffectType.Type.RELIC_DURABILITY_TICK: preload("res://Shared/scripts/Abilities/Events/Rules/DurabilityRule.gd"),
	EffectType.Type.HEAL: preload("res://Shared/scripts/Abilities/Events/Rules/HealRule.gd"),
	EffectType.Type.MOVE_CARD: preload("res://Shared/scripts/Abilities/Events/Rules/MoveCardRule.gd"),
	EffectType.Type.CHANNEL: preload("res://Shared/scripts/Abilities/Events/Rules/ChannelRule.gd"),
	EffectType.Type.RECYCLE_CARD: preload("res://Shared/scripts/Abilities/Events/Rules/RecycleCardRule.gd"),
	EffectType.Type.REMOVE_CARD_FROM_PLAY: preload("res://Shared/scripts/Abilities/Events/Rules/RemoveCardRule.gd"),
	EffectType.Type.SWITCH_POSITIONS: preload("res://Shared/scripts/Abilities/Events/Rules/SwitchPositionsRule.gd"),
	EffectType.Type.ADD_TYPE: preload("res://Shared/scripts/Abilities/Events/Rules/CardPropertyRule.gd"),
	EffectType.Type.ADD_COLOR: preload("res://Shared/scripts/Abilities/Events/Rules/AddColorRule.gd"),
	EffectType.Type.ADD_KEYWORD: preload("res://Shared/scripts/Abilities/Events/Rules/CardPropertyRule.gd"),
	EffectType.Type.CHANGE_ART: preload("res://Shared/scripts/Abilities/Events/Rules/CardPropertyRule.gd"),
	EffectType.Type.REDUCE_COST: preload("res://Shared/scripts/Abilities/Events/Rules/CardPropertyRule.gd"),
	EffectType.Type.INCREASE_COST: preload("res://Shared/scripts/Abilities/Events/Rules/CardPropertyRule.gd"),
	EffectType.Type.CREATE_CARD: preload("res://Shared/scripts/Abilities/Events/Rules/CreateCardsRule.gd"),
	EffectType.Type.DRAFT: preload("res://Shared/scripts/Abilities/Events/Rules/CreateCardsRule.gd"),
	EffectType.Type.PUMP: preload("res://Shared/scripts/Abilities/Events/Rules/PowerChangeRule.gd"),
	EffectType.Type.WEAKEN: preload("res://Shared/scripts/Abilities/Events/Rules/PowerChangeRule.gd"),
	EffectType.Type.REST: preload("res://Shared/scripts/Abilities/Events/Rules/RestRule.gd"),
	EffectType.Type.COUNTDOWN_TICK: preload("res://Shared/scripts/Abilities/Events/Rules/CountdownRule.gd"),
	EffectType.Type.RAISE_COUNTDOWN: preload("res://Shared/scripts/Abilities/Events/Rules/CountdownRule.gd"),
}

var _rules: Dictionary[EffectType.Type, Script] = BUILTIN_RULES.duplicate()

static func numeric_parameters_for(type: EffectType.Type) -> Dictionary:
	if not BUILTIN_RULES.has(type):
		return {}
	var script: Script = BUILTIN_RULES[type]
	return script.numeric_parameters(type)

func numeric_parameters(type: EffectType.Type) -> Dictionary:
	if not _rules.has(type):
		return {}
	var script: Script = _rules[type]
	return script.numeric_parameters(type)

func supports_event(type: EffectType.Type) -> bool:
	return _rules.has(type)

func register_rule(type: EffectType.Type, rule_script: Script) -> bool:
	if _rules.has(type):
		push_error("EventResolver: a rule is already registered for " + EffectType.type_to_string(type))
		return false
	var base: Script = rule_script
	while base and base != EventRuleScript:
		base = base.get_base_script()
	if not base:
		push_error("EventResolver: rules must extend EventRule")
		return false
	_rules[type] = rule_script
	return true

func resolve(event: GameEventScript, host: Object, applied_replacements: Array = []) -> Array[CardData]:
	var game_context: MatchRuntime = MatchContext.from_host(host)
	if event.resolution_started:
		push_error("EventResolver: an event can only be resolved once")
		return []
	event.resolution_started = true
	var context: ResolutionContext = ResolutionContext.from_parameters(event.parameters)
	context.bind_interaction(game_context.interactions)
	event.parameters["ResolutionContext"] = context
	if context.is_cancelled():
		event.result = OperationResult.new(OperationResult.Status.CANCELLED)
		return []
	if not supports_event(event.event_type):
		push_error("EventResolver: no rule registered for " + EffectType.type_to_string(event.event_type))
		event.result = OperationResult.new(OperationResult.Status.FAILED)
		return []
	var rule_script: Script = _rules[event.event_type]
	var rule: EventRuleScript = rule_script.new(event)
	rule.resolver = self
	if not rule.can_begin(game_context):
		event.result = OperationResult.new(OperationResult.Status.FAILED)
		return []
	game_context.event_batch_depth += 1
	var prepared: GameEventScript = rule.prepare_event(game_context)
	if prepared:
		var prepared_cards: Array[CardData] = await resolve(prepared, game_context, applied_replacements)
		event.result = prepared.result.snapshot()
		# A prepared child may itself be replaced; that does not mean the
		# enclosing operation was replaced.
		event.result.was_replaced = false
		game_context.event_batch_depth -= 1
		if context.is_cancelled():
			event.result.status = OperationResult.Status.CANCELLED
			return prepared_cards
		game_context.request_state_based_actions()
		await game_context.resolve_queue()
		if context.is_cancelled():
			event.result.status = OperationResult.Status.CANCELLED
		return prepared_cards
	var lineage: Array = applied_replacements.duplicate()
	rule.inherited_lineage = lineage.duplicate()
	var cards: Array[CardData] = []
	var replaced: bool = false
	while true:
		if context.is_cancelled():
			event.result = OperationResult.new(OperationResult.Status.CANCELLED)
			game_context.event_batch_depth -= 1
			return []
		var matching: ReplacementEffect = null
		for replacement: ReplacementEffect in game_context.replacements._replacement_effects.duplicate():
			if replacement not in lineage and replacement.applies_to(event.event_type, event.parameters, game_context):
				matching = replacement
				break
		if not rule.can_continue(game_context):
			event.result = OperationResult.new(OperationResult.Status.FAILED)
			replaced = true
			break
		if not matching:
			break
		lineage.append(matching)
		matching.mark_applied()
		if not rule.can_continue(game_context):
			event.result = OperationResult.new(OperationResult.Status.FAILED)
			replaced = true
			break
		event.patch(matching.apply_modification(event.parameters, game_context))
		# A replacement can synchronously invalidate a combat-end rule action.
		# Do not run further replacements or its replacement chain afterwards.
		if not rule.can_continue(game_context):
			event.result = OperationResult.new(OperationResult.Status.FAILED, [], [],
				event.parameters.get("event_was_replaced", false))
			replaced = true
			break
		if event.parameters.get("event_was_replaced", false):
			replaced = true
			var replacement_data: Dictionary = matching.modifications.get("svar_data", {})
			if replacement_data.is_empty():
				event.result = OperationResult.new(matching.replaced_event_status())
			else:
				var replaced_card: CardData = event.parameters.get("dying_card")
				var targets: Array = event.parameters.get("Targets", [])
				if not replaced_card and targets.size() == 1 and targets[0] is CardData:
					replaced_card = targets[0]
				var chain: OperationResult = await resolve_replacement_chain(event, replacement_data, replaced_card, lineage, game_context)
				event.result = chain.snapshot()
				cards.assign(event.result.affected_cards)
			event.result.was_replaced = true
			break
	if not replaced:
		rule.active_lineage = lineage
		cards = await rule.apply(game_context)
		var record: Dictionary = {
			"event_type": event.event_type, "source": event.source, "eventOwner": event.eventOwner,
			"eventOwnerRole": event.parameters.get("eventOwnerRole", ""),
			"affected_cards": cards.duplicate(),
			"success": rule.application_succeeded, "data": rule.applied_data.duplicate()
		}
		record["status"] = OperationResult.Status.COMPLETED if rule.application_succeeded else rule.failure_status
		if not context.is_cancelled():
			game_context.presentation.queue_resolved_event(record)
		var records: Array = rule.additional_records.duplicate()
		records.append(record)
		event.result = OperationResult.new(OperationResult.Status.COMPLETED if rule.application_succeeded else rule.failure_status, records, cards)
	game_context.event_batch_depth -= 1
	if context.is_cancelled():
		event.result.status = OperationResult.Status.CANCELLED
		return cards
	game_context.request_state_based_actions()
	await game_context.resolve_queue()
	if context.is_cancelled():
		event.result.status = OperationResult.Status.CANCELLED
	return cards

func resolve_replacement_chain(event: GameEventScript, data: Dictionary, replaced_card: CardData, lineage: Array, game_context: MatchRuntime) -> OperationResult:
	var type: EffectType.Type = EffectType.string_to_type(data.get("effect_type", ""))
	var parameters: Dictionary = data.get("parameters", {}).duplicate()
	if replaced_card:
		parameters["ReplacedCard"] = replaced_card
	var replacement: GameEventScript = event.replaced_with(type, parameters)
	if not replacement:
		return OperationResult.new(OperationResult.Status.FAILED)
	var context: ResolutionContext = ResolutionContext.from_parameters(replacement.parameters)
	context.lineage.assign(lineage)
	var result: OperationResult = await replacement.resolve_instruction(game_context)
	if result.success:
		result.status = OperationResult.Status.REPLACED
	return result

static func drawn_cards_from_records(records: Array) -> Array[CardData]:
	var drawn: Array[CardData] = []
	for record: Dictionary in records:
		if record.get("event_type") == EffectType.Type.MOVE_CARD and record.get("data", {}).get("draw", false):
			drawn.append(record["data"]["target"])
	return drawn
