extends CardAbility
class_name StaticAbility

## Static ability that provides continuous effects while in play (S: effects)
## Example: "Other Goblins you control get +1/+1"
## Note: Use ReplacementAbility for R: effects that modify how effects resolve

var affected_cards: Array[WeakRef] = []  # Cards currently affected by this ability
var _game_ref: WeakRef
var _zone_lifecycle_game_ref: WeakRef
var _observed_cards: Array[WeakRef] = []

func _init(p_owner: CardData, p_effect: EffectType.Type):
	super(p_owner)
	effect_type = p_effect

func permits_cost(_payer: CardData, _cost: Dictionary, _candidate: CardData) -> bool:
	return true

## Keep only a weak context while outside play; no game signals are connected.
func prepare_zone_lifecycle(game: MatchRuntime) -> void:
	if effect_type == EffectType.Type.SET_BASE_STATS:
		_zone_lifecycle_game_ref = weakref(game)

func activate_for_zone(zone: GameZone.e) -> void:
	if effect_type != EffectType.Type.SET_BASE_STATS or not GameZone.is_in_play(zone) \
			or not _zone_lifecycle_game_ref:
		return
	var game: MatchRuntime = _zone_lifecycle_game_ref.get_ref() as MatchRuntime
	if game and (not _game_ref or _game_ref.get_ref() != game):
		apply_to_game(game)

func forget_zone_lifecycle() -> void:
	_zone_lifecycle_game_ref = null

func apply_to_game(host: Object) -> void:
	var game: MatchRuntime = MatchContext.from_host(host)
	"""Apply this static ability to the game (for future continuous effects)"""
	prepare_zone_lifecycle(game)
	var owner: CardData = get_owner()
	if effect_type == EffectType.Type.SET_BASE_STATS and (not owner or not GameZone.is_in_play(owner.current_zone)):
		if _game_ref:
			remove_from_game(game)
		return
	if _game_ref and _game_ref.get_ref() != game:
		remove_from_game(_game_ref.get_ref())
	_game_ref = weakref(game)
	if not game.readiness_changed.is_connected(_refresh_display):
		game.readiness_changed.connect(_refresh_display)
	if effect_type == EffectType.Type.SET_BASE_STATS:
		if not game.game_data.zone_card_changed.is_connected(_on_zone_card_changed):
			game.game_data.zone_card_changed.connect(_on_zone_card_changed)
		if not game.game_data.compartments_changed.is_connected(_on_query_changed):
			game.game_data.compartments_changed.connect(_on_query_changed)
		if owner and not owner.command_state_changed.is_connected(_on_query_changed):
			owner.command_state_changed.connect(_on_query_changed)
		if owner and not owner.zone_changed.is_connected(_on_owner_zone_changed):
			owner.zone_changed.connect(_on_owner_zone_changed)
		_sync_observed_cards()
	_refresh_display()

func remove_from_game(_host: Object) -> void:
	var game: MatchRuntime = _game_ref.get_ref() as MatchRuntime if _game_ref else null
	"""Remove this static ability from the game"""
	if game and game.readiness_changed.is_connected(_refresh_display):
		game.readiness_changed.disconnect(_refresh_display)
	if game and game.game_data.zone_card_changed.is_connected(_on_zone_card_changed):
		game.game_data.zone_card_changed.disconnect(_on_zone_card_changed)
	if game and game.game_data.compartments_changed.is_connected(_on_query_changed):
		game.game_data.compartments_changed.disconnect(_on_query_changed)
	var owner: CardData = get_owner()
	if owner and owner.command_state_changed.is_connected(_on_query_changed):
		owner.command_state_changed.disconnect(_on_query_changed)
	if owner and owner.zone_changed.is_connected(_on_owner_zone_changed):
		owner.zone_changed.disconnect(_on_owner_zone_changed)
	for reference: WeakRef in _observed_cards:
		var card: CardData = reference.get_ref() as CardData
		if card:
			_disconnect_observed_card(card)
	_observed_cards.clear()
	_game_ref = null
	_refresh_display()

func _on_owner_zone_changed(_from_zone: GameZone.e, to_zone: GameZone.e) -> void:
	var owner: CardData = get_owner()
	if not GameZone.is_in_play(to_zone) and (not owner or not GameZone.is_in_play(owner.current_zone)):
		remove_from_game(null)

func _sync_observed_cards() -> void:
	var game: MatchRuntime = _game_ref.get_ref() as MatchRuntime if _game_ref else null
	if not game:
		return
	var candidates: Array[CardData] = []
	for zone: GameZone.e in [GameZone.e.GRAVEYARD_PLAYER, GameZone.e.GRAVEYARD_OPPONENT,
			GameZone.e.EXILE_PLAYER, GameZone.e.EXILE_OPPONENT]:
		candidates.append_array(game.game_data.get_cards_in_zone(zone))
	var owner: CardData = get_owner()
	candidates.erase(owner)
	var previously_observed: Array[CardData] = []
	for reference: WeakRef in _observed_cards:
		var card: CardData = reference.get_ref() as CardData
		if not card:
			continue
		previously_observed.append(card)
		if card not in candidates:
			_disconnect_observed_card(card)
	_observed_cards.clear()
	for card: CardData in candidates:
		if card not in previously_observed:
			card.dirty_data.connect(_on_query_changed)
			card.command_state_changed.connect(_on_query_changed)
		_observed_cards.append(weakref(card))

func _disconnect_observed_card(card: CardData) -> void:
	if card.dirty_data.is_connected(_on_query_changed):
		card.dirty_data.disconnect(_on_query_changed)
	if card.command_state_changed.is_connected(_on_query_changed):
		card.command_state_changed.disconnect(_on_query_changed)

func _on_zone_card_changed(zone: GameZone.e, _card: CardData, _added: bool, _deferred_draw: bool) -> void:
	if zone not in [GameZone.e.GRAVEYARD_PLAYER, GameZone.e.GRAVEYARD_OPPONENT,
			GameZone.e.EXILE_PLAYER, GameZone.e.EXILE_OPPONENT]:
		return
	_sync_observed_cards()
	_on_query_changed()

func _on_query_changed() -> void:
	var owner: CardData = get_owner()
	if not owner or not GameZone.is_in_play(owner.current_zone):
		return
	var game: MatchRuntime = _game_ref.get_ref() as MatchRuntime if _game_ref else null
	if game:
		game.request_state_based_actions()
		owner.dirty_data.emit()

func _refresh_display() -> void:
	var owner: CardData = get_owner()
	if owner:
		owner.dirty_data.emit()

## A computed base is a characteristic, not an accumulating stat modification.
func stat_base(stat: String) -> Variant:
	if effect_type != EffectType.Type.SET_BASE_STATS or stat not in ["power", "toughness"] or not _game_ref:
		return null
	var game: MatchRuntime = _game_ref.get_ref() as MatchRuntime
	var owner: CardData = get_owner()
	if not game or not owner or not GameZone.is_in_play(owner.current_zone):
		return null
	var zone: GameZone.e = GameZone.e.GRAVEYARD_PLAYER if owner.playerControlled else GameZone.e.GRAVEYARD_OPPONENT
	var count: int = 0
	for card: CardData in game.game_data.get_cards_for_effect(zone, owner):
		if effect_parameters.get("CountValid", "") == "Card" or card.hasType(CardData.CardType.CREATURE):
			count += 1
	return count

func stat_bonus(stat: String) -> int:
	var parameter: String = "PowerBonus" if stat == "power" else "ToughnessBonus" if stat == "toughness" else ""
	if parameter.is_empty() or not effect_parameters.has(parameter) or not _game_ref:
		return 0
	var game: MatchRuntime = _game_ref.get_ref() as MatchRuntime
	var owner: CardData = get_owner()
	if not game or not owner or game.game_data.get_combat_column(owner) < 0:
		return 0
	var pool: Array[CardData] = []
	var zone: GameZone.e = GameZone.combat_zone_for(
		GameZone.location_index_of(owner.current_zone), GameZone.is_player_zone(owner.current_zone))
	for card: CardData in game.game_data.get_cards_in_zone(zone):
		if card != owner and card.playerControlled == owner.playerControlled:
			pool.append(card)
	return CardFilter.select(effect_parameters["CountValid"], pool, owner).size() * int(effect_parameters[parameter])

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
