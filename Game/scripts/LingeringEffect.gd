extends TriggeredAbility
class_name LingeringEffect

## Canonical controller-owned ability, with an optional display and instruction bundle.
## Timing names, predicates and follow-up configurations are data, not effect rules.
enum BindingPhase { SCHEDULE, TRIGGER, RESOLUTION }

class BindingResult extends RefCounted:
	var success: bool = false
	var instructions: Array[Dictionary] = []
	var error: String = ""

## Factories return plain descriptors: no Callable/RefCounted reader is persisted.
class ValueBinding:
	static func context_value(parameter: String, phase: BindingPhase, path: String) -> Dictionary:
		return {"parameter": parameter, "phase": phase, "kind": "Context", "value": path}

	static func constant(parameter: String, phase: BindingPhase, value: Variant) -> Dictionary:
		return {"parameter": parameter, "phase": phase, "kind": "Constant", "value": value}

	static func formula(parameter: String, phase: BindingPhase, expression: String) -> Dictionary:
		return {"parameter": parameter, "phase": phase, "kind": "Formula", "value": expression}

## These fields comprise the persistent configuration, for *all* owned abilities.
const STATE_FIELDS: Array[String] = [
	"instructions", "timing_event", "scope_filters", "trigger_filters", "resolution_filters",
	"expire_after_scope_event", "not_before_turn", "delay_turns", "follow_up", "schedule_context",
	"location_index", "recipient_location_index", "display_card", "require_display_at_resolution",
	"remove_display_on_trigger", "remove_on_capture", "cancel_on_presentation_failure", "controller",
	"controller_role", "source_controller", "source_controller_role", "source_zones",
	"present_trigger", "one_shot", "cleanup_at_end_of_turn",
	"cancel_trigger_event",
	"game_event_trigger", "effect_type", "effect_parameters",
	"trigger_conditions", "description", "exhausted", "refreshes_on_turn_start",
	"exhausts_on_use", "is_one_time", "_used_up", "presentation_member",
	"presentation_group_id",
]

var real_source: CardData
var instructions: Array[Dictionary] = []
## Empty subscribes through the normal TriggeredAbility event infrastructure.
var timing_event: StringName = &""
## Equality predicates on context paths. Scope limits both triggering and expiry.
var scope_filters: Dictionary = {}
var trigger_filters: Dictionary = {}
var resolution_filters: Dictionary = {}
var expire_after_scope_event: bool = false
var not_before_turn: int = 0
var delay_turns: int = 0
## An independent configuration for another wrapper, with any ordinary effect.
## Omitted instructions inherit the already-bound instruction bundle.
var follow_up: Dictionary = {}
var schedule_context: Dictionary = {}
var location_index: int = -1
## The triggering event's location, independent of the source/display scope.
var recipient_location_index: int = -1
var location: CombatLocationData
var display_card: CardData
var require_display_at_resolution: bool = false
var remove_display_on_trigger: bool = false
var remove_on_capture: bool = false
var cancel_on_presentation_failure: bool = false
## The resolving controller is pinned at registration; source perspective is
## live/LKI unless explicitly configured.
var controller: int = Effect.GameEventScript.Owner.UNASSIGNED
var controller_role: String = ""
var source_controller: int = Effect.GameEventScript.Owner.UNASSIGNED
var source_controller_role: String = ""
var source_zones: Array = []
var present_trigger: bool = true
var one_shot: bool = true
var cleanup_at_end_of_turn: bool = false
## An independent queued trigger removes this registration when it resolves.
var cancel_trigger_event: StringName = &""
## Set only on the transient queued cancellation, never on a persisted effect.
var cancellation_target: LingeringEffect
var presentation_group_id: int = 0
var state_record: Dictionary = {}
var controller_generation: int = -1
var _scheduled: bool = false
var _active_cancellation: InteractionCoordinator.CancellationScope
var last_binding_error: String = ""

func _init(source: CardData, trigger: GameEventType = GameEventType.END_OF_TURN,
		instruction_type: EffectType.Type = EffectType.Type.NONE) -> void:
	super(source, trigger, instruction_type)
	real_source = source
	one_shot = true
	refreshes_on_turn_start = false
	exhausts_on_use = false

func expected_source_zones() -> Array:
	if not source_zones.is_empty():
		return source_zones.duplicate()
	return super.expected_source_zones()

func _trigger_filter_evaluation() -> Dictionary:
	return {
		"controller_is_player": controller == Effect.GameEventScript.Owner.PLAYER,
		"owner_known": controller in [Effect.GameEventScript.Owner.PLAYER, Effect.GameEventScript.Owner.OPPONENT],
	}

static func from_configuration(source: CardData, configuration: Dictionary) -> LingeringEffect:
	var ability: LingeringEffect = LingeringEffect.new(source)
	for key: String in configuration:
		if key not in STATE_FIELDS:
			push_error("LingeringEffect: unknown configuration field " + key)
			return null
		var value: Variant = configuration[key]
		if key == "instructions":
			ability.instructions.assign(value)
		else:
			ability.set(key, value.duplicate(true) if value is Array or value is Dictionary else value)
	return ability

## Prepare before publishing a listener, record or display. No partial binding commits.
func prepare_registration(game: MatchRuntime) -> bool:
	if source_zones.is_empty():
		var configured_zones: Variant = trigger_conditions.get(TriggerCondition.TRIGGER_ZONES, [])
		source_zones = configured_zones.duplicate() if configured_zones is Array and not configured_zones.is_empty() \
			else Effect.default_source_zones()
	if controller == Effect.GameEventScript.Owner.UNASSIGNED:
		if source_controller != Effect.GameEventScript.Owner.UNASSIGNED:
			controller = source_controller
			controller_role = source_controller_role
		elif real_source:
			var source_context: EffectExecutionContext = EffectExecutionContext.new(
				{CardAbility.SOURCE_ZONES: source_zones}, real_source, game)
			var source_view: SourceCardView = source_context.source_view()
			if source_view:
				controller = Effect.GameEventScript.Owner.PLAYER if source_view.player_controlled \
					else Effect.GameEventScript.Owner.OPPONENT
				controller_role = source_view.lieutenant_role if not source_view.player_controlled else ""
	if _scheduled:
		return true
	if delay_turns < 0:
		push_error("LingeringEffect: delay_turns cannot be negative")
		return false
	var entries: Array[Dictionary] = instructions.duplicate(true)
	if entries.is_empty() and effect_type != EffectType.Type.NONE:
		entries.append({"effect_type": effect_type, "effect_parameters": effect_parameters.duplicate(true)})
	var bound: BindingResult = bind_values(entries, BindingPhase.SCHEDULE, game, schedule_context)
	if not bound.success:
		return false
	if bound.instructions.is_empty() and follow_up.is_empty():
		push_error("LingeringEffect: no instruction or follow-up was configured")
		return false
	instructions = bound.instructions
	not_before_turn = maxi(not_before_turn, game.data.current_turn.value + delay_turns)
	_scheduled = true
	return true

func register_to_game(host: Object) -> void:
	var game: MatchRuntime = MatchContext.from_host(host)
	if not prepare_registration(game):
		return
	game_ref = weakref(game)
	if location_index >= 0:
		location = game.data.get_combat_location(location_index)
	if timing_event.is_empty():
		super.register_to_game(game)
	elif refreshes_on_turn_start and not game.between_turns.is_connected(_on_refresh_signal):
		game.between_turns.connect(_on_refresh_signal)

func unregister_from_game(host: Object) -> void:
	# Also disconnects refresh for named-timing registrations.
	super.unregister_from_game(host)

func refresh() -> void:
	super.refresh()
	_sync_state()

func is_player_facing() -> bool:
	if cancellation_target:
		return true
	if not present_trigger:
		return false
	for instruction: Dictionary in instructions:
		if effect_is_player_facing(instruction["effect_type"], instruction["effect_parameters"]):
			return true
	return false

func has_display(game: MatchRuntime) -> bool:
	return display_card != null and location_index >= 0 \
		and location_index < game.data.combatLocationDatas.size() \
		and game.data.get_combat_location(location_index) == location \
		and display_card in location.lingering_effects

func is_attached_to(game: MatchRuntime) -> bool:
	return game_ref != null and game_ref.get_ref() == game \
		and controller_generation == game.lingering_controller.generation

func can_resolve(game: MatchRuntime) -> bool:
	if cancellation_target:
		return is_attached_to(game) and cancellation_target in game.lingering_controller.effects \
			and (not cancellation_target.display_card or cancellation_target.has_display(game))
	return is_attached_to(game) and (not require_display_at_resolution or has_display(game)) \
		and (not remove_on_capture or self in game.lingering_controller.effects)

func on_timing_event(name: StringName, context: Dictionary) -> void:
	if cancel_trigger_event == name and not cancel_trigger_event.is_empty():
		_queue_cancellation(context)
	if timing_event == name:
		_queue_game_event(null, null, null, context)

func _queue_cancellation(event_details: Dictionary) -> void:
	var game: MatchRuntime = game_ref.get_ref() as MatchRuntime if game_ref else null
	if not game or game.is_gameplay_cancelled() or not is_attached_to(game) \
			or self not in game.lingering_controller.effects:
		return
	if display_card and not has_display(game):
		game.lingering_controller.unregister(self)
		return
	var trigger: LingeringEffect = LingeringEffect.new(real_source)
	trigger.cancellation_target = self
	trigger.game_ref = weakref(game)
	trigger.controller_generation = controller_generation
	trigger.description = "At end of turn, remove this lingering effect."
	var details: Dictionary = event_details.duplicate(true)
	details["event_type"] = cancel_trigger_event
	var context: Dictionary = {
		"EventContext": details,
		"TriggerPresentationTicket": PresentationTicket.new(),
	}
	if display_card:
		context["PresentationOrigin"] = game.presentation.capture_combat_lingering_origin(display_card, location_index)
	game.trigger_queue.add_resolvable(display_card if display_card else real_source, trigger, context)

func _queue_game_event(event_card_data: CardData, from_zone: Variant,
		to_zone: Variant, event_details: Dictionary) -> void:
	event_details = event_details.duplicate(true)
	if from_zone != null:
		event_details["OriginLocationIndex"] = GameZone.location_index_of(from_zone)
	var ticket: PresentationTicket = presentation_group.for_member(presentation_member) \
		if presentation_group else PresentationTicket.new()
	var game: MatchRuntime = game_ref.get_ref() as MatchRuntime if game_ref else null
	if not game or game.is_gameplay_cancelled() or not is_attached_to(game):
		return
	if _used_up and (require_display_at_resolution or remove_on_capture):
		return
	if display_card and not has_display(game):
		game.lingering_controller.unregister(self)
		return
	if game.data.current_turn.value < not_before_turn or not matches_filters(scope_filters, event_details):
		return
	if not matches_filters(trigger_filters, event_details):
		if expire_after_scope_event:
			game.lingering_controller.unregister(self)
		return
	if not is_available() or not _check_trigger_conditions(
			real_source, event_card_data, game, from_zone, to_zone):
		if expire_after_scope_event:
			game.lingering_controller.unregister(self)
		return
	var subtype_filter: String = trigger_conditions.get(TriggerCondition.SUBTYPE, "")
	if not subtype_filter.is_empty() and event_details.get("subtype", "") != subtype_filter:
		if expire_after_scope_event:
			game.lingering_controller.unregister(self)
		return
	var details: Dictionary = event_details.duplicate(true)
	details["event_type"] = game_event_trigger if timing_event.is_empty() else timing_event
	details["affected_card"] = event_card_data
	# Event metadata may describe another card, not this wrapper's source.
	details.erase("SourceControllerIsPlayer")
	details.erase("SourceControllerRole")
	var source_context: EffectExecutionContext = EffectExecutionContext.new(
		{CardAbility.SOURCE_ZONES: source_zones}, real_source, game)
	var source_view: SourceCardView = source_context.source_view()
	var source_index: int = -1
	var source_is_player: Variant = null
	var source_role: String = ""
	if source_view:
		source_index = source_view.location_index
		source_is_player = source_view.player_controlled
		source_role = source_view.lieutenant_role
	details["SourceLocationIndex"] = location_index if location_index >= 0 else source_index
	if source_controller != Effect.GameEventScript.Owner.UNASSIGNED:
		source_is_player = source_controller == Effect.GameEventScript.Owner.PLAYER
		source_role = source_controller_role
	if source_is_player != null:
		details["SourceControllerIsPlayer"] = source_is_player
		details["SourceControllerRole"] = "" if source_is_player else source_role
	details["ScheduleContext"] = schedule_context.duplicate(true)
	var context: Dictionary = {"EventContext": details, "TriggerPresentationTicket": ticket}
	if game.event_resolution_context:
		context["ResolutionContext"] = game.event_resolution_context.for_trigger()
	context[CardAbility.SOURCE_ZONES] = source_zones.duplicate()
	var recipient_index: int = int(event_details.get("LocationIndex", event_details.get("OriginLocationIndex", -1)))
	if recipient_index < 0:
		recipient_index = recipient_location_index if recipient_location_index >= 0 else location_index
	context["_RecipientLocationIndex"] = recipient_index
	if location_index >= 0:
		context["SourceLocationIndex"] = location_index
	if controller != Effect.GameEventScript.Owner.UNASSIGNED:
		context["eventOwner"] = controller
		context["eventOwnerRole"] = controller_role
	elif source_view and game_event_trigger in [GameEventType.DAMAGE_DEALT, GameEventType.CARD_CHANGED_ZONES]:
		context["eventOwner"] = Effect.GameEventScript.Owner.PLAYER if source_view.player_controlled \
			else Effect.GameEventScript.Owner.OPPONENT
		context["eventOwnerRole"] = source_view.lieutenant_role if not source_view.player_controlled else ""
	if event_card_data:
		context["TriggeredCardData"] = event_card_data
	var ending: Dictionary = game.combat.ending_context()
	if not ending.is_empty():
		context["CombatEndingContext"] = ending
	var bound: BindingResult = bind_values(instructions, BindingPhase.TRIGGER, game, details)
	if not bound.success:
		return
	context["LingeringInstructions"] = bound.instructions
	var consumes_registration: bool = one_shot or expire_after_scope_event
	var retain_until_resolution: bool = require_display_at_resolution or remove_on_capture
	var removes_display: bool = consumes_registration and not retain_until_resolution
	if display_card and (remove_display_on_trigger or removes_display):
		context["PresentationOrigin"] = game.presentation.capture_combat_lingering_origin(display_card, location_index)
	mark_exhausted()
	# One-shot consumption and scoped expiry use the same controller path.
	if consumes_registration:
		if retain_until_resolution:
			_used_up = true
			_sync_state()
		else:
			game.lingering_controller.unregister(self, removes_display)
	else:
		_sync_state()
	var queue_source: CardData = display_card if display_card else real_source
	if effect_type in [EffectType.Type.RELIC_DURABILITY_TICK, EffectType.Type.COUNTDOWN_TICK,
			EffectType.Type.CHANGE_ART] and not is_player_facing():
		game.trigger_queue.add_immediate(queue_source, self, context)
	else:
		game.trigger_queue.add_resolvable(queue_source, self, context)

func bind_values(entries: Array[Dictionary], phase: BindingPhase, game: MatchRuntime,
		context: Dictionary) -> BindingResult:
	var result: BindingResult = BindingResult.new()
	for entry: Dictionary in entries:
		var instruction: Dictionary = entry.duplicate(true)
		var remaining: Array[Dictionary] = []
		for binding: Dictionary in instruction.get("bindings", []):
			if int(binding.get("phase", -1)) != phase:
				remaining.append(binding)
				continue
			var binding_parameters: Dictionary = instruction["effect_parameters"].duplicate()
			binding_parameters[CardAbility.SOURCE_ZONES] = source_zones
			var value: Variant = read_binding(binding, real_source, game, context,
				binding_parameters, controller)
			if value == null or not binding_value_matches(str(binding["parameter"]), value):
				result.error = "LingeringEffect: could not bind " + str(binding.get("parameter", "")) \
					+ " at " + BindingPhase.keys()[phase]
				last_binding_error = result.error
				result.instructions.clear()
				push_error(result.error)
				return result
			instruction["effect_parameters"][binding["parameter"]] = value
		instruction["bindings"] = remaining
		result.instructions.append(instruction)
	result.success = true
	last_binding_error = ""
	return result

static func read_binding(binding: Dictionary, source: CardData, game: MatchRuntime,
		context: Dictionary, parameters: Dictionary,
		default_owner: int = Effect.GameEventScript.Owner.UNASSIGNED) -> Variant:
	match binding.get("kind", ""):
		"Constant":
			return binding.get("value")
		"Context":
			var value: Variant = context_value(context, str(binding.get("value", "")))
			if binding.get("operation", "") == "HalfUp":
				if not value is int or value < 0:
					return null
				var amount: int = value
				return (amount >> 1) + (amount & 1)
			return value
		"Formula":
			var expression: String = str(binding.get("value", ""))
			if expression in ["Card.Source.Power", "Card.SourceTarget.Power"]:
				return Effect.resolve_power_formula(expression, source, game, parameters)
			if expression == "FightsWonThisTurn":
				var owner: int = parameters.get("eventOwner", default_owner)
				var source_view: SourceCardView = Effect.resolve_source_view(parameters, source, game) \
					if owner == Effect.GameEventScript.Owner.UNASSIGNED else null
				if owner == Effect.GameEventScript.Owner.UNASSIGNED and not source_view:
					return null
				var player_side: bool = source_view.player_controlled \
					if owner == Effect.GameEventScript.Owner.UNASSIGNED else owner == Effect.GameEventScript.Owner.PLAYER
				return game.data.fights_won_this_turn(player_side)
			if expression.is_valid_int() or expression in ["Card.Remembered.Power", "Card.Remembered.Toughness"]:
				return Effect.resolve_numeric(expression, ResolutionContext.from_parameters(parameters))
	return null

## Called by the instruction resolver only after explicit targets are revalidated.
static func bind_resolution_values(parameters: Dictionary, source: CardData, game: MatchRuntime) -> bool:
	var bindings: Array = parameters.get("_LingeringResolutionBindings", [])
	var staged: Dictionary = parameters.duplicate()
	var values: Dictionary = {}
	for binding: Dictionary in bindings:
		var value: Variant = read_binding(binding, source, game,
			parameters.get("EventContext", {}), staged)
		if value == null or not binding_value_matches(str(binding["parameter"]), value):
			push_error("LingeringEffect: could not bind " + str(binding.get("parameter", "")))
			return false
		staged[binding["parameter"]] = value
		values[binding["parameter"]] = value
	parameters.merge(values, true)
	parameters.erase("_LingeringResolutionBindings")
	return true

static func binding_value_matches(parameter: String, value: Variant) -> bool:
	if parameter in ["Amount", "NumCard", "NumCards", "Num", "NumDamage", "PowerBonus", "ToughnessBonus"]:
		return value is int
	if parameter == "Duration":
		return (value is String or value is StringName) and (value in Effect.DURATIONS or value == "UntilPlayed")
	if parameter in ["TokenScript", "Types", "KW"]:
		return value is String or value is StringName
	return true

func resolve_queued(game: MatchRuntime, context: Dictionary) -> OperationResult:
	if game.is_gameplay_cancelled():
		return OperationResult.new(OperationResult.Status.CANCELLED)
	if not can_resolve(game):
		return OperationResult.new(OperationResult.Status.PREVENTED)
	if cancellation_target:
		game.lingering_controller.unregister(cancellation_target)
		return OperationResult.new(OperationResult.Status.COMPLETED)
	var event_context: Dictionary = context.get("EventContext", {})
	for path: String in resolution_filters:
		if context_value(event_context, path) == null:
			push_error("LingeringEffect: missing resolution condition value " + path)
			_finish_retained_resolution(game)
			return OperationResult.new(OperationResult.Status.FAILED)
	if not matches_filters(resolution_filters, event_context):
		_finish_retained_resolution(game)
		return OperationResult.new(OperationResult.Status.COMPLETED)
	var resolution_condition: String = trigger_conditions.get(TriggerCondition.RESOLUTION_CONDITION, "")
	if not resolution_condition.is_empty() and not game.abilities.evaluateCondition(
			resolution_condition, real_source, game, null, source_zones):
		_finish_retained_resolution(game)
		return OperationResult.new(OperationResult.Status.FAILED)
	if require_display_at_resolution or remove_on_capture:
		_active_cancellation = InteractionCoordinator.CancellationScope.new()
		_active_cancellation.parent = game.interactions.cancellation_scope()
	var entries: Array[Dictionary] = []
	entries.assign(context.get("LingeringInstructions", instructions))
	if not follow_up.is_empty():
		var configuration: Dictionary = follow_up.duplicate(true)
		if not configuration.has("instructions"):
			configuration["instructions"] = entries
		if not configuration.has("schedule_context"):
			configuration["schedule_context"] = context.get("EventContext", {}).duplicate(true)
		if not configuration.has("source_zones"):
			configuration["source_zones"] = source_zones.duplicate()
		if not configuration.has("recipient_location_index"):
			configuration["recipient_location_index"] = context.get("_RecipientLocationIndex", recipient_location_index)
		for key: String in ["location_index", "controller", "controller_role",
				"source_controller", "source_controller_role"]:
			if not configuration.has(key):
				configuration[key] = get(key)
		var delayed: LingeringEffect = from_configuration(real_source, configuration)
		var prepared: bool = delayed != null and await game.abilities.prepare_lingering_targets(delayed, game)
		var still_valid: bool = can_resolve(game)
		var registered: bool = prepared and still_valid \
			and game.lingering_controller.register(delayed)
		_finish_retained_resolution(game)
		if not still_valid:
			return OperationResult.new(OperationResult.Status.PREVENTED)
		return OperationResult.new(OperationResult.Status.COMPLETED if registered else OperationResult.Status.FAILED)
	var result: OperationResult = OperationResult.new()
	for instruction: Dictionary in entries:
		if game.is_gameplay_cancelled():
			result.status = OperationResult.Status.CANCELLED
			_finish_retained_resolution(game)
			return result
		if not can_resolve(game):
			result.status = OperationResult.Status.PREVENTED
			_finish_retained_resolution(game)
			return result
		var parameters: Dictionary = instruction["effect_parameters"].duplicate(true)
		parameters["_LingeringTimingResolved"] = true
		parameters["_LingeringResolutionBindings"] = instruction.get("bindings", [])
		var execution_context: Dictionary = context.duplicate()
		execution_context[CardAbility.SOURCE_ZONES] = source_zones.duplicate()
		execution_context.erase("LingeringInstructions")
		var resolution_context: ResolutionContext = ResolutionContext.from_parameters(context).snapshot()
		resolution_context.bind_interaction(game.interactions)
		if _active_cancellation:
			_active_cancellation.parent = resolution_context.cancellation
			resolution_context.cancellation = _active_cancellation
		execution_context["ResolutionContext"] = resolution_context
		var step: OperationResult = await game.abilities.executeAbilityEffect(real_source, {
			"effect_type": EffectType.type_to_string(instruction["effect_type"]),
			"effect_parameters": parameters,
		}, game, execution_context)
		result.events.append_array(step.events)
		result.affected_cards.append_array(step.affected_cards)
		if not step.success:
			result.status = step.status
		if _active_cancellation and _active_cancellation.cancelled and not game.is_gameplay_cancelled() \
				and not (_active_cancellation.parent and _active_cancellation.parent.is_cancelled()):
			result.status = OperationResult.Status.PREVENTED
			_finish_retained_resolution(game)
			return result
		if game.is_gameplay_cancelled() or resolution_context.is_cancelled() \
				or step.status == OperationResult.Status.CANCELLED:
			result.status = OperationResult.Status.CANCELLED
			_finish_retained_resolution(game)
			return result
		if not can_resolve(game):
			result.status = OperationResult.Status.PREVENTED
			_finish_retained_resolution(game)
			return result
	_finish_retained_resolution(game)
	return result

func _finish_retained_resolution(game: MatchRuntime) -> void:
	_active_cancellation = null
	if _used_up and (require_display_at_resolution or remove_on_capture):
		game.lingering_controller.unregister(self)

func cancel_active_resolution() -> void:
	if _active_cancellation:
		_active_cancellation.cancelled = true

static func context_value(context: Dictionary, path: String) -> Variant:
	var value: Variant = context
	for component: String in path.split("."):
		if not value is Dictionary or not value.has(component):
			return null
		value = value[component]
	return value

static func matches_filters(filters: Dictionary, context: Dictionary) -> bool:
	for path: String in filters:
		var actual: Variant = context_value(context, path)
		if actual == null or actual != filters[path]:
			return false
	return true

func has_valid_bindings() -> bool:
	for instruction: Dictionary in instructions:
		if not instruction.has("effect_type") or not instruction.get("effect_parameters") is Dictionary:
			return false
		var raw_bindings: Variant = instruction.get("bindings", [])
		if not raw_bindings is Array:
			return false
		for raw_binding: Variant in raw_bindings:
			if not raw_binding is Dictionary:
				return false
			var binding: Dictionary = raw_binding
			if not binding.get("phase") is int or not binding.get("parameter") is String \
					or not String(binding["parameter"]).is_valid_identifier():
				return false
			var phase: int = binding["phase"]
			if phase < BindingPhase.SCHEDULE or phase > BindingPhase.RESOLUTION \
					or binding.get("kind", "") not in ["Constant", "Context", "Formula"]:
				return false
			if binding.has("operation") and (binding["operation"] != "HalfUp" \
					or binding["kind"] != "Context" or binding["parameter"] not in [
						"Amount", "NumCard", "NumCards", "Num", "NumDamage", "PowerBonus", "ToughnessBonus"]):
				return false
			if binding["kind"] == "Constant":
				if binding.get("value") == null:
					return false
			else:
				if not binding.get("value") is String or String(binding["value"]).is_empty():
					return false
				var expression: String = binding["value"]
				if binding["kind"] == "Formula" and not expression.is_valid_int() \
						and expression not in ["Card.Source.Power", "Card.SourceTarget.Power",
							"Card.Remembered.Power", "Card.Remembered.Toughness", "FightsWonThisTurn"]:
					return false
				if binding["kind"] == "Context":
					for component: String in expression.split("."):
						if not component.is_valid_identifier():
							return false
	return true

static func is_persistent_value(value: Variant) -> bool:
	if value is Dictionary:
		for key: Variant in value:
			if not is_persistent_value(key) or not is_persistent_value(value[key]):
				return false
		return true
	if value is Array:
		for item: Variant in value:
			if not is_persistent_value(item):
				return false
		return true
	return value == null or value is bool or value is int or value is float \
		or value is String or value is StringName or value is CardData

func to_state() -> Dictionary:
	var state: Dictionary = {"source": real_source, "scheduled": _scheduled}
	for key: String in STATE_FIELDS:
		var value: Variant = get(key)
		state[key] = value.duplicate(true) if value is Array or value is Dictionary else value
	return state

static func from_state(record: Dictionary) -> LingeringEffect:
	var configuration: Dictionary = record.duplicate()
	configuration.erase("source")
	configuration.erase("scheduled")
	var delayed: LingeringEffect = from_configuration(record["source"], configuration)
	if delayed:
		delayed._scheduled = record.get("scheduled", false)
		delayed.state_record = record
	return delayed

func _sync_state() -> void:
	var game: MatchRuntime = game_ref.get_ref() as MatchRuntime if game_ref else null
	if game and self in game.lingering_controller.effects:
		game.lingering_controller.sync_state(self)
