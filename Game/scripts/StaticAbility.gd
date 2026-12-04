extends CardAbility
class_name StaticAbility

## Static ability that provides continuous effects while in play (S: effects)
## Example: "Other Goblins you control get +1/+1"
## Note: Use ReplacementAbility for R: effects that modify how effects resolve

var affected_cards: Array[WeakRef] = []  # Cards currently affected by this ability
var _game_ref: WeakRef

func _init(p_owner: CardData, p_effect: EffectType.Type):
	super(p_owner)
	effect_type = p_effect

func apply_to_game(host: Object):
	var game: MatchRuntime = MatchContext.from_host(host)
	"""Apply this static ability to the game (for future continuous effects)"""
	_game_ref = weakref(game)
	if not game.readiness_changed.is_connected(_refresh_display):
		game.readiness_changed.connect(_refresh_display)
	_refresh_display()

func remove_from_game(host: Object):
	var game: MatchRuntime = MatchContext.from_host(host)
	"""Remove this static ability from the game"""
	if game.readiness_changed.is_connected(_refresh_display):
		game.readiness_changed.disconnect(_refresh_display)
	_game_ref = null
	_refresh_display()

func _refresh_display() -> void:
	var owner: CardData = get_owner()
	if owner:
		owner.dirty_data.emit()

func stat_bonus(stat: String) -> int:
	var parameter: String = "PowerBonus" if stat == "power" else "ToughnessBonus" if stat == "toughness" else ""
	if parameter.is_empty() or not effect_parameters.has(parameter) or not _game_ref:
		return 0
	var game: MatchRuntime = _game_ref.get_ref() as MatchRuntime
	var owner: CardData = get_owner()
	if not game or not owner or not GameZone.is_combat_zone(owner.current_zone):
		return 0
	var count: int = 0
	for card: CardData in game.game_data.get_cards_in_zone(owner.current_zone):
		if card == owner or card.playerControlled != owner.playerControlled:
			continue
		for filter: String in effect_parameters["CountValid"].split("/"):
			if GameUtility.matchesCardDataCriteria(card, GameUtility.parseCriteria(filter)):
				count += 1
				break
	return count * int(effect_parameters[parameter])

## Conversion methods for backward compatibility

func to_dictionary() -> Dictionary:
	"""Convert to dictionary format for backward compatibility"""
	return {
		"type": "StaticAbility",
		"effect_type": EffectType.type_to_string(effect_type),
		"effect_parameters": effect_parameters.duplicate(),
		"targeting_requirements": targeting_requirements.duplicate()
	}

static func from_dictionary(owner: CardData, dict: Dictionary) -> StaticAbility:
	"""Create a StaticAbility from dictionary format"""
	var effect_str = dict.get("effect_type", "")
	var effect = EffectType.string_to_type(effect_str)
	
	var ability = StaticAbility.new(owner, effect)
	ability.effect_parameters = dict.get("effect_parameters", {})
	ability.targeting_requirements = dict.get("targeting_requirements", {})
	
	return ability
