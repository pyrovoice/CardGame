extends CardAbility
class_name ActivatedAbility

## Activated ability that players manually trigger
## Handles activation costs and player-initiated effects

var activation_costs: Array[Dictionary] = []  # Gold/sacrifice costs; legacy self-tap entries are ignored.
var game_ref: WeakRef  # Reference to game node (for the refresh-on-turn-start listener)
var alternative_activation_costs: Array[Array] = []  # Mutually exclusive Cost$ branches after the first
var can_be_activated_by_any_player: bool = false

func _init(p_owner: CardData, p_effect: EffectType.Type):
	super(p_owner)
	effect_type = p_effect
	exhausts_on_use = false  # Unlike triggered abilities, activating doesn't exhaust by default

## Game signal registration - unlike TriggeredAbility, this only ever listens for
## the between-turns step to auto-refresh. Activation itself is always player/AI-initiated,
## never signal-driven.

func register_to_game(host: Object) -> void:
	var game: MatchRuntime = MatchContext.from_host(host)
	game_ref = weakref(game)
	if refreshes_on_turn_start and not game.is_connected("between_turns", _on_refresh_signal):
		game.connect("between_turns", _on_refresh_signal)

func unregister_from_game(host: Object) -> void:
	var game: MatchRuntime = MatchContext.from_host(host)
	if game.is_connected("between_turns", _on_refresh_signal):
		game.disconnect("between_turns", _on_refresh_signal)

func _on_refresh_signal() -> void:
	refresh()

## Builder methods

func with_activation_cost(cost_data: Dictionary) -> ActivatedAbility:
	"""Add an activation cost"""
	activation_costs.append(cost_data)
	return self

func has_activation_costs() -> bool:
	return not activation_costs.is_empty()

## Conversion methods for backward compatibility

func to_dictionary() -> Dictionary:
	"""Convert to dictionary format for backward compatibility"""
	return {
		"type": "ActivatedAbility",
		"effect_type": EffectType.type_to_string(effect_type),
		"effect_parameters": effect_parameters.duplicate(),
		"activation_costs": activation_costs.duplicate(),
		"alternative_activation_costs": alternative_activation_costs.duplicate(true),
		"targeting_requirements": targeting_requirements.duplicate(),
		"can_be_activated_by_any_player": can_be_activated_by_any_player
	}

static func from_dictionary(owner: CardData, dict: Dictionary) -> ActivatedAbility:
	"""Create an ActivatedAbility from dictionary format"""
	var effect_str = dict.get("effect_type", "")
	var effect = EffectType.string_to_type(effect_str)
	
	var ability = ActivatedAbility.new(owner, effect)
	ability.effect_parameters = dict.get("effect_parameters", {})
	ability.activation_costs = dict.get("activation_costs", [])
	ability.alternative_activation_costs = dict.get("alternative_activation_costs", [])
	ability.targeting_requirements = dict.get("targeting_requirements", {})
	ability.can_be_activated_by_any_player = dict.get("can_be_activated_by_any_player", false)
	
	return ability
