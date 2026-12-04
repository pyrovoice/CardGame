extends RefCounted
class_name ResolutionCoordinator

const GameEventScript = preload("res://Shared/scripts/Abilities/Events/GameEvent.gd")

var _game_ref: WeakRef
var _game: MatchRuntime:
	get:
		return _game_ref.get_ref() as MatchRuntime

var event_resolver := EventResolver.new()
var trigger_queue := ResolvableQueue.new()
var is_resolving_triggers: bool = false:
	set(value):
		is_resolving_triggers = value
		_game.schedule_player_commands()
var effect_depth: int = 0:
	set(value):
		effect_depth = value
		_game.schedule_player_commands()
var event_batch_depth: int = 0:
	set(value):
		event_batch_depth = value
		_game.schedule_player_commands()
var state_checks_pending: bool = false
var is_checking_state: bool = false:
	set(value):
		is_checking_state = value
		_game.schedule_player_commands()
var state_defer_depth: int = 0:
	set(value):
		state_defer_depth = value
		_game.schedule_player_commands()
var countdown_sacrifices: Array[GameEventScript] = []

func _init(game: MatchRuntime) -> void:
	_game_ref = weakref(game)

func resolve_effect(effect: Effect, parameters: Dictionary, source: CardData) -> OperationResult:
	var context: ResolutionContext = ResolutionContext.from_parameters(parameters)
	context.bind_interaction(_game.interactions)
	if context.is_cancelled():
		return OperationResult.new(OperationResult.Status.CANCELLED)
	parameters = parameters.duplicate()
	parameters["ResolutionContext"] = context
	effect_depth += 1
	var result: OperationResult = await effect._resolve(parameters, source, _game)
	effect_depth -= 1
	if context.is_cancelled() or result.status == OperationResult.Status.CANCELLED:
		result.status = OperationResult.Status.CANCELLED
		return result
	request_state_checks()
	await resolve_queue()
	if context.is_cancelled():
		result.status = OperationResult.Status.CANCELLED
	return result

func request_state_checks() -> void:
	if not is_checking_state:
		state_checks_pending = true

func _state_snapshot() -> Array:
	var state: Array = [_game.game_data.player_life.value, _game.game_data.player_points.value]
	for card: CardData in _game.game_data.get_cards_in_play():
		state.append([card, card.current_zone, card.getDamage(), card.power, card.toughness])
	return state

func _settle_state_checks() -> void:
	if not state_checks_pending or state_defer_depth > 0:
		return
	is_checking_state = true
	state_checks_pending = false
	while true:
		var before: Array = _state_snapshot()
		await _game._apply_state_based_actions()
		if _game.is_gameplay_cancelled() or before == _state_snapshot():
			break
	is_checking_state = false

func resolve_queue() -> void:
	var cancellation: InteractionCoordinator.CancellationScope = _game.interactions.cancellation_scope()
	if cancellation.is_cancelled():
		return
	if effect_depth > 0 or event_batch_depth > 0 or is_checking_state:
		return
	await _game.presentation.flush_resolved_events()
	if cancellation.is_cancelled():
		return
	await _settle_state_checks()
	if cancellation.is_cancelled():
		return
	await _game.presentation.flush_resolved_events()
	if cancellation.is_cancelled():
		return
	if is_resolving_triggers:
		print("⚠️ [RESOLVABLE QUEUE] Already resolving, skipping nested resolution")
		return
	if not trigger_queue.has_resolvables() and countdown_sacrifices.is_empty():
		return
	print("🔄 [RESOLVABLE QUEUE] Starting resolution (", trigger_queue.size(), " resolvables)")
	is_resolving_triggers = true
	while not cancellation.is_cancelled() and (trigger_queue.has_resolvables() or not countdown_sacrifices.is_empty()):
		while not cancellation.is_cancelled() and trigger_queue.has_resolvables():
			var queued: ResolvableQueue.QueuedResolvable = trigger_queue.get_next_resolvable()
			if not queued:
				break
			if queued.ability is Dictionary and queued.ability.get("type") == "InstructionContinuation":
				await EffectFactory.execute_effect(
					queued.ability["effect_type"], queued.event_context,
					queued.source_card_data, _game)
			else:
				print("  ⚡ Resolving: ", queued.source_card_data.cardName, " - ", queued.ability.get_description())
				await _game.abilities.executeAbilityEffect(queued.source_card_data, queued.ability, _game, queued.event_context)
		if not cancellation.is_cancelled() and not countdown_sacrifices.is_empty():
			var sacrifice: GameEventScript = countdown_sacrifices.pop_front()
			if GameZone.is_in_play(_game.game_data.get_card_zone(sacrifice.source)):
				sacrifice.parameters["OriginZone"] = _game.game_data.get_card_zone(sacrifice.source)
				var context: ResolutionContext = ResolutionContext.from_parameters(sacrifice.parameters)
				await event_resolver.resolve(sacrifice, _game, context.lineage)
	is_resolving_triggers = false
	print("✅ [RESOLVABLE QUEUE] Resolution complete")

func defer_countdown_sacrifice(card: CardData, context: ResolutionContext) -> void:
	for pending: GameEventScript in countdown_sacrifices:
		if pending.source == card:
			return
	countdown_sacrifices.append(GameEventScript.new(EffectType.Type.MOVE_CARD, {
		"Targets": [card], "Cause": "Sacrifice",
		"DestinationZone": GameZone.e.GRAVEYARD_PLAYER if card.playerOwned else GameZone.e.GRAVEYARD_OPPONENT,
		"ResolutionContext": context, "eventOwner": context.event_owner, "eventOwnerRole": context.owner_role,
	}, card))
