extends RefCounted
class_name LingeringEffectController

## One controller for visible lingerings, invisible delayed instructions and passives.
var _game_ref: WeakRef
var _game: MatchRuntime:
	get:
		return _game_ref.get_ref() as MatchRuntime

var effects: Array[LingeringEffect] = []
var generation: int = 0
var _presentation_groups: Dictionary = {}
## Retain exact emitters, not lookups through the replaceable runtime model.
var _resetting_signal: Signal
var _display_signals: Array[Signal] = []

func _init(game: MatchRuntime) -> void:
	_game_ref = weakref(game)
	game.timed_effect_event.connect(_on_timed_effect_event)
	_resetting_signal = game.data.resetting
	_resetting_signal.connect(clear)
	for location: CombatLocationData in game.data.combatLocationDatas:
		location.lingering_effects_changed.connect(_on_displays_changed)
		_display_signals.append(location.lingering_effects_changed)

func _on_timed_effect_event(name: StringName, context: Dictionary) -> void:
	# Preserve location/display insertion order within the shared trigger batch.
	var wave: Array[LingeringEffect] = effects.duplicate()
	for location: CombatLocationData in _game.data.combatLocationDatas:
		for display: CardData in location.lingering_effects.duplicate():
			for effect: LingeringEffect in wave:
				if effect.display_card == display and effect in effects:
					effect.on_timing_event(name, context)
	for effect: LingeringEffect in wave:
		if not effect.display_card and effect in effects:
			effect.on_timing_event(name, context)

func _on_displays_changed() -> void:
	for effect: LingeringEffect in effects.duplicate():
		if effect.display_card and not effect.has_display(_game):
			unregister(effect)

func register(effect: LingeringEffect) -> bool:
	if effect == null:
		return false
	if effect in effects:
		return true
	var location: CombatLocationData = null
	if effect.location_index >= 0 and effect.location_index < _game.data.combatLocationDatas.size():
		location = _game.data.combatLocationDatas[effect.location_index]
	if effect.location_index < -1 or (effect.location_index >= 0 and not location) \
			or ((effect.display_card or effect.remove_on_capture) and not location) \
			or (effect.require_display_at_resolution and not effect.display_card):
		push_error("Lingering configuration has an invalid or missing required source location")
		_discard_registration(effect)
		return false
	if not effect.has_valid_bindings() or not LingeringEffect.is_persistent_value(effect.to_state()):
		push_error("Lingering configuration requires valid data-only instructions and bindings")
		_discard_registration(effect)
		return false
	if not effect.prepare_registration(_game):
		_discard_registration(effect)
		return false
	for instruction: Dictionary in effect.instructions:
		var parameters: Dictionary = instruction["effect_parameters"]
		if Effect.requires_target(parameters) \
				and not parameters.has(InstructionSequence.EXPLICIT_TARGET_FILTER):
			push_error("LingeringEffectController: explicit targets must be prepared before registration")
			_discard_registration(effect)
			return false
	effect.controller_generation = generation
	if effect.presentation_group:
		effect.presentation_group_id = effect.presentation_group.get_instance_id()
		_presentation_groups[effect.presentation_group_id] = effect.presentation_group
	elif effect.presentation_group_id != 0:
		if not _presentation_groups.has(effect.presentation_group_id):
			_presentation_groups[effect.presentation_group_id] = TriggeredAbility.PresentationGroup.new()
		effect.presentation_group = _presentation_groups[effect.presentation_group_id]
	effects.append(effect)
	effect.register_to_game(_game)
	if effect.state_record.is_empty():
		effect.state_record = effect.to_state()
		_game.data.scheduled_effects.append(effect.state_record)
	if effect.display_card and not effect.has_display(_game):
		location.add_lingering(effect.display_card)
	return true

func _discard_registration(effect: LingeringEffect) -> void:
	_remove_record(effect)
	if effect.display_card and effect.location_index >= 0 \
			and effect.location_index < _game.data.combatLocationDatas.size():
		_game.data.combatLocationDatas[effect.location_index].remove_lingering(effect.display_card)

func _remove_record(effect: LingeringEffect) -> void:
	for index: int in range(_game.data.scheduled_effects.size()):
		if is_same(_game.data.scheduled_effects[index], effect.state_record):
			_game.data.scheduled_effects.remove_at(index)
			break

func sync_state(ability: LingeringEffect) -> void:
	if ability not in effects:
		return
	var snapshot: Dictionary = ability.to_state()
	ability.state_record.clear()
	ability.state_record.merge(snapshot)

func unregister(ability: LingeringEffect, remove_display: bool = true) -> void:
	if not ability or ability not in effects:
		return
	ability.cancel_active_resolution()
	ability.unregister_from_game(_game)
	effects.erase(ability)
	# Identity, not dictionary equality: identical scheduled instructions stay separate.
	_remove_record(ability)
	if remove_display and ability.has_display(_game):
		ability.location.remove_lingering(ability.display_card)

func cleanup_end_of_turn() -> void:
	for ability: LingeringEffect in effects.duplicate():
		if ability.cleanup_at_end_of_turn:
			unregister(ability)

func cleanup_capture(location_index: int) -> void:
	for ability: LingeringEffect in effects.duplicate():
		if ability.location_index == location_index and ability.remove_on_capture:
			unregister(ability)

## Explicit match reset/destruction of scheduled work, including queued wrappers.
func clear() -> void:
	generation += 1
	for ability: LingeringEffect in effects.duplicate():
		unregister(ability)
	# Includes displays whose one-shot wrapper is already retained by the queue.
	for location: CombatLocationData in _game.data.combatLocationDatas:
		location.clear_lingering()
	_presentation_groups.clear()

func restore_scheduled_effects() -> void:
	for record: Dictionary in _game.data.scheduled_effects.duplicate():
		var ability: LingeringEffect = LingeringEffect.from_state(record)
		if ability:
			register(ability)

## Runtime detachment is NOT expiration. Leave model records and displays intact.
func shutdown() -> void:
	for ability: LingeringEffect in effects:
		sync_state(ability)
		ability.cancel_active_resolution()
		ability.unregister_from_game(_game)
	generation += 1
	effects.clear()
	_presentation_groups.clear()
	if _game.timed_effect_event.is_connected(_on_timed_effect_event):
		_game.timed_effect_event.disconnect(_on_timed_effect_event)
	if _resetting_signal.get_object() and _resetting_signal.is_connected(clear):
		_resetting_signal.disconnect(clear)
	for display_signal: Signal in _display_signals:
		if display_signal.get_object() and display_signal.is_connected(_on_displays_changed):
			display_signal.disconnect(_on_displays_changed)
	_display_signals.clear()
