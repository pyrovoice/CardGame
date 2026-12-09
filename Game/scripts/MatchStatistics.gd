extends RefCounted
class_name MatchStatistics

## Small declarative counters over a semantic stream. No card references/history.
signal event_published(event: MatchStatisticEvent)

enum Scope { MATCH, LOCATION }

const CHILDREN_CREATED: StringName = &"children_created"
const GROWN_UP_CHILDREN_REPLACED: StringName = &"grown_up_children_replaced"
const PLAYER_CREATURES_FOUGHT: StringName = &"player_creatures_fought"
const LOCATION_PLAYER_CREATURES_FOUGHT: StringName = &"location_player_creatures_fought"
const PLAYER_CREATURES_DIED: StringName = &"player_creatures_died"
const OPPONENT_CREATURES_DIED: StringName = &"opponent_creatures_died"
const PLAYER_CREATURES_DIED_FROM_STRIKE_PHASE_DAMAGE: StringName = &"player_creatures_died_from_strike_phase_damage"
const OPPONENT_CREATURES_DIED_FROM_STRIKE_PHASE_DAMAGE: StringName = &"opponent_creatures_died_from_strike_phase_damage"

class CounterDefinition:
	var id: StringName
	var event_kind: MatchStatisticEvent.Kind
	var scope: Scope
	var equals: Dictionary
	var contains: Dictionary

	func _init(counter_id: StringName, kind: MatchStatisticEvent.Kind, counter_scope: Scope = Scope.MATCH, equal_facts: Dictionary = {}, contained_facts: Dictionary = {}) -> void:
		id = counter_id
		event_kind = kind
		scope = counter_scope
		equals = equal_facts.duplicate(true)
		contains = contained_facts.duplicate(true)

	func matches(event: MatchStatisticEvent) -> bool:
		if event.kind != event_kind:
			return false
		for key: Variant in equals:
			if not event.facts.has(key) or event.facts[key] != equals[key]:
				return false
		for key: Variant in contains:
			var values: Variant = event.facts.get(key)
			if not values is Array or contains[key] not in values:
				return false
		return true

var _definitions: Array[CounterDefinition] = []
var _match_values: Dictionary[StringName, int] = {}
var _location_values: Array[Dictionary] = []
var _locations: Array[CombatLocationData] = []

func _init(locations: Array[CombatLocationData], definitions: Array[CounterDefinition] = []) -> void:
	bind_locations(locations)
	var effective_definitions: Array[CounterDefinition] = default_definitions() if definitions.is_empty() else definitions
	for definition: CounterDefinition in effective_definitions:
		if _match_values.has(definition.id) or (not _location_values.is_empty() and _location_values[0].has(definition.id)):
			push_error("Duplicate match statistic: " + String(definition.id))
			continue
		_definitions.append(CounterDefinition.new(definition.id, definition.event_kind, definition.scope, definition.equals, definition.contains))
		if definition.scope == Scope.MATCH:
			_match_values[definition.id] = 0
		else:
			for values: Dictionary in _location_values:
				values[definition.id] = 0

## Compatibility with runtime model replacement: retain match totals, but never
## let an old model's reset clear the new model's isolated location counters.
func bind_locations(locations: Array[CombatLocationData]) -> void:
	for index: int in range(_locations.size()):
		_locations[index].reset_committed.disconnect(_on_location_reset.bind(index))
	_locations = locations.duplicate()
	_location_values.clear()
	for index: int in range(_locations.size()):
		var values: Dictionary = {}
		for definition: CounterDefinition in _definitions:
			if definition.scope == Scope.LOCATION:
				values[definition.id] = 0
		_location_values.append(values)
		_locations[index].reset_committed.connect(_on_location_reset.bind(index))

static func default_definitions() -> Array[CounterDefinition]:
	var player: Dictionary = {"controller_is_player": true}
	var child: Dictionary = {"controller_is_player": true, "is_token": true, "card_name": "Punglynd Child"}
	var created_child: Dictionary = {"created_for_player": true, "is_token": true, "card_name": "Punglynd Child"}
	var creature: Dictionary = {"types": CardData.CardType.CREATURE}
	return [
		CounterDefinition.new(CHILDREN_CREATED, MatchStatisticEvent.Kind.TOKEN_CREATED, Scope.MATCH, created_child),
		CounterDefinition.new(GROWN_UP_CHILDREN_REPLACED, MatchStatisticEvent.Kind.CAST_COST_REPLACED, Scope.MATCH, child, {"subtypes": "Grown-up"}),
		CounterDefinition.new(PLAYER_CREATURES_FOUGHT, MatchStatisticEvent.Kind.CREATURE_FOUGHT, Scope.MATCH, player, creature),
		CounterDefinition.new(LOCATION_PLAYER_CREATURES_FOUGHT, MatchStatisticEvent.Kind.CREATURE_FOUGHT, Scope.LOCATION, player, creature),
		CounterDefinition.new(PLAYER_CREATURES_DIED, MatchStatisticEvent.Kind.CREATURE_DIED, Scope.MATCH, player, creature),
		CounterDefinition.new(OPPONENT_CREATURES_DIED, MatchStatisticEvent.Kind.CREATURE_DIED, Scope.MATCH, {"controller_is_player": false}, creature),
		CounterDefinition.new(PLAYER_CREATURES_DIED_FROM_STRIKE_PHASE_DAMAGE, MatchStatisticEvent.Kind.CREATURE_DIED, Scope.MATCH, {"controller_is_player": true, "strike_phase_damage_death": true}, creature),
		CounterDefinition.new(OPPONENT_CREATURES_DIED_FROM_STRIKE_PHASE_DAMAGE, MatchStatisticEvent.Kind.CREATURE_DIED, Scope.MATCH, {"controller_is_player": false, "strike_phase_damage_death": true}, creature),
	]

func get_count(id: StringName, location_index: int = -1) -> int:
	if location_index == -1:
		if _match_values.has(id):
			return _match_values[id]
		push_error("Unknown match-scoped statistic: " + String(id))
		return 0
	if location_index < 0 or location_index >= _location_values.size():
		push_error("Invalid statistic location: " + str(location_index))
		return 0
	if not _location_values[location_index].has(id):
		push_error("Unknown location-scoped statistic: " + String(id))
		return 0
	return int(_location_values[location_index][id])

func publish(event: MatchStatisticEvent) -> void:
	if event.kind == MatchStatisticEvent.Kind.LOCATION_RESET:
		if event.location_index < 0 or event.location_index >= _location_values.size():
			return
		var values: Dictionary = _location_values[event.location_index]
		for id: Variant in values:
			values[id] = 0
	for definition: CounterDefinition in _definitions:
		if not definition.matches(event):
			continue
		if definition.scope == Scope.MATCH:
			_match_values[definition.id] += 1
		elif event.location_index >= 0 and event.location_index < _location_values.size():
			var values: Dictionary = _location_values[event.location_index]
			values[definition.id] = int(values[definition.id]) + 1
	event_published.emit(event)

func _on_location_reset(revision: int, index: int) -> void:
	publish(MatchStatisticEvent.new(MatchStatisticEvent.Kind.LOCATION_RESET, index, {"reset_revision": revision}))
