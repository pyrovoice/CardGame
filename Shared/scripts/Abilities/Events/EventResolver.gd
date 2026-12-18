extends RefCounted
class_name EventResolver

const GameEventScript = preload("res://Shared/scripts/Abilities/Events/GameEvent.gd")
const EventRuleScript = preload("res://Shared/scripts/Abilities/Events/EventRule.gd")
const Owner = GameEventScript.Owner

const BUILTIN_RULES: Dictionary = {
	EffectType.Type.ADD_GOLD: "res://Shared/scripts/Abilities/Events/Rules/AddGoldRule.gd",
	EffectType.Type.CAST: "res://Shared/scripts/Abilities/Events/Rules/CastCardRule.gd",
	EffectType.Type.CREATE_TOKEN: "res://Shared/scripts/Abilities/Events/Rules/CreateTokensRule.gd",
	EffectType.Type.DEAL_DAMAGE: "res://Shared/scripts/Abilities/Events/Rules/DealDamageRule.gd",
	EffectType.Type.REDIRECT_DAMAGE: "res://Shared/scripts/Abilities/Events/Rules/RedirectDamageRule.gd",
	EffectType.Type.CREATE_DELAYED_EFFECT: "res://Shared/scripts/Abilities/Events/Rules/DelayedAbilityRule.gd",
	EffectType.Type.DRAW: "res://Shared/scripts/Abilities/Events/Rules/DrawCardRule.gd",
	EffectType.Type.RELIC_DURABILITY_TICK: "res://Shared/scripts/Abilities/Events/Rules/DurabilityRule.gd",
	EffectType.Type.HEAL: "res://Shared/scripts/Abilities/Events/Rules/HealRule.gd",
	EffectType.Type.MOVE_CARD: "res://Shared/scripts/Abilities/Events/Rules/MoveCardRule.gd",
	EffectType.Type.CHANNEL: "res://Shared/scripts/Abilities/Events/Rules/ChannelRule.gd",
	EffectType.Type.RECYCLE_CARD: "res://Shared/scripts/Abilities/Events/Rules/RecycleCardRule.gd",
	EffectType.Type.REMOVE_CARD_FROM_PLAY: "res://Shared/scripts/Abilities/Events/Rules/RemoveCardRule.gd",
	EffectType.Type.SWITCH_POSITIONS: "res://Shared/scripts/Abilities/Events/Rules/SwitchPositionsRule.gd",
	EffectType.Type.ADD_TYPE: "res://Shared/scripts/Abilities/Events/Rules/CardPropertyRule.gd",
	EffectType.Type.ADD_KEYWORD: "res://Shared/scripts/Abilities/Events/Rules/CardPropertyRule.gd",
	EffectType.Type.CHANGE_ART: "res://Shared/scripts/Abilities/Events/Rules/CardPropertyRule.gd",
	EffectType.Type.REDUCE_COST: "res://Shared/scripts/Abilities/Events/Rules/CardPropertyRule.gd",
	EffectType.Type.CREATE_CARD: "res://Shared/scripts/Abilities/Events/Rules/CreateCardsRule.gd",
	EffectType.Type.DRAFT: "res://Shared/scripts/Abilities/Events/Rules/CreateCardsRule.gd",
	EffectType.Type.PUMP: "res://Shared/scripts/Abilities/Events/Rules/PowerChangeRule.gd",
	EffectType.Type.WEAKEN: "res://Shared/scripts/Abilities/Events/Rules/PowerChangeRule.gd",
	EffectType.Type.REST: "res://Shared/scripts/Abilities/Events/Rules/RestRule.gd",
	EffectType.Type.COUNTDOWN_TICK: "res://Shared/scripts/Abilities/Events/Rules/CountdownRule.gd",
	EffectType.Type.RAISE_COUNTDOWN: "res://Shared/scripts/Abilities/Events/Rules/CountdownRule.gd",
}

var _rules: Dictionary = BUILTIN_RULES.duplicate()

static func numeric_parameters_for(type: EffectType.Type) -> Dictionary:
	if not BUILTIN_RULES.has(type):
		return {}
	var script: Script = load(BUILTIN_RULES[type])
	return script.numeric_parameters(type)

func numeric_parameters(type: EffectType.Type) -> Dictionary:
	if not _rules.has(type):
		return {}
	var script: Script = load(_rules[type]) if _rules[type] is String else _rules[type]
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
	var rule_script: Script = load(_rules[event.event_type]) if _rules[event.event_type] is String else _rules[event.event_type]
	var rule: EventRuleScript = rule_script.new(event)
	rule.resolver = self
	if not rule.can_begin(game_context):
		event.result = OperationResult.new(OperationResult.Status.FAILED)
		return []
	game_context.event_batch_depth += 1
	var prepared: GameEventScript = rule.prepare_event(game_context)
	if prepared:
		var prepared_cards: Array[CardData] = await resolve(prepared, game_context, applied_replacements)
		event.result = prepared.result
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
		if not matching:
			break
		lineage.append(matching)
		matching.mark_applied()
		var previous_role: String = event.parameters.get("eventOwnerRole", "")
		var previous_parameters: Dictionary = event.parameters.duplicate()
		event.parameters = matching.apply_modification(event.parameters, game_context)
		# A later redirect supersedes the earlier compartment assignment.
		if previous_parameters.has("CompartmentSource") \
				and event.parameters.get("DestinationZone") != previous_parameters.get("DestinationZone") \
				and event.parameters.get("CompartmentSource") == previous_parameters["CompartmentSource"]:
			event.parameters.erase("CompartmentSource")
		event.parameters["SourceCard"] = event.source
		var modified_owner: Owner = GameEventScript.infer_owner(event.parameters, event.source)
		if modified_owner != event.eventOwner and event.parameters.get("eventOwnerRole", "") == previous_role:
			event.parameters["eventOwnerRole"] = ""
		event.eventOwner = modified_owner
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
				event.result = await resolve_replacement_chain(event, replacement_data, replaced_card, lineage, game_context)
				cards.assign(event.result.affected_cards)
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
	var effect: Effect = EffectFactory.create_effect(type)
	if not effect:
		return OperationResult.new(OperationResult.Status.FAILED)
	var parameters: Dictionary = data.get("parameters", {}).duplicate()
	var context: ResolutionContext = ResolutionContext.from_parameters(event.parameters).snapshot()
	context.lineage.assign(lineage)
	parameters["ResolutionContext"] = context
	parameters["eventOwner"] = event.eventOwner
	parameters["eventOwnerRole"] = event.parameters.get("eventOwnerRole", "")
	if replaced_card:
		parameters["ReplacedCard"] = replaced_card
	if event.parameters.has("EventContext") and not parameters.has("EventContext"):
		parameters["EventContext"] = event.parameters["EventContext"]
	if not parameters.has("Cause"):
		parameters["Cause"] = event.parameters.get("DrawCause", event.parameters.get("Cause", "Effect"))
	var result: OperationResult = await effect._resolve(parameters, event.source, game_context)
	if result.success:
		result.status = OperationResult.Status.REPLACED
	return result

static func drawn_cards_from_records(records: Array) -> Array[CardData]:
	var drawn: Array[CardData] = []
	for record: Dictionary in records:
		if record.get("event_type") == EffectType.Type.MOVE_CARD and record.get("data", {}).get("draw", false):
			drawn.append(record["data"]["target"])
	return drawn
