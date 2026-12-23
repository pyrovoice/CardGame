extends RefCounted
class_name ReplacementEffect

## Base class for replacement effects that modify how effects resolve
## Each replacement effect type should extend this and implement apply_modification()

var _source_card_data: WeakRef
var source_card_data: CardData:
	get:
		return _source_card_data.get_ref() if _source_card_data else null
var conditions: Dictionary  ## Conditions for when this effect applies (EventType, ActiveZones, ValidToken, etc.)
var modifications: Dictionary  ## The modifications to apply (Type, Amount, etc.)
var owning_ability: WeakRef  ## Back-reference to the ReplacementAbility that owns this effect (for exhaustion checks)

func _init(source: CardData, cond: Dictionary, mods: Dictionary):
	_source_card_data = weakref(source) if source else null
	conditions = cond
	modifications = mods

## Apply the modification to the effect context
## @param effect_context: Dictionary - The effect context being modified
## @param game_context: MatchRuntime - The game context for accessing game state
## @return: Dictionary - The modified effect context
func apply_modification(effect_context: Dictionary, game_context: MatchRuntime) -> Dictionary:
	push_error("ReplacementEffect.apply_modification() must be implemented by subclass")
	return effect_context

func replaced_event_status() -> OperationResult.Status:
	return OperationResult.Status.PREVENTED

## Check if this replacement effect applies to the given effect
## @param effect_type: EffectType.Type - The type of effect being checked (e.g., EffectType.Type.CREATE_TOKEN)
## @param effect_context: Dictionary - The effect context to check
## @param game_context: MatchRuntime - The game context for accessing game state
## @return: bool - True if this effect should apply
func applies_to(effect_type: EffectType.Type, effect_context: Dictionary, game_context: MatchRuntime) -> bool:
	# Check if the source card still exists in game data (headless-safe).
	if not source_card_data:
		return false
	var source_zone = game_context.game_data.get_card_zone(source_card_data)
	if source_zone == GameZone.e.UNKNOWN:
		return false
	
	# Check ActiveZones condition
	var active_zones = conditions.get("ActiveZones", "Any")
	if active_zones != "Any":
		if not _is_zone_valid(active_zones, source_zone):
			return false
	var source_view: SourceCardView = source_view_for(game_context)
	if not source_view:
		return false
	
	# Check event type match
	var required_event_type = conditions.get("EventType", EffectType.Type.NONE)
	if required_event_type == EffectType.Type.NONE:
		return false
	if effect_type == EffectType.Type.DRAW and conditions.get("DrawStage", "Card") != effect_context.get("DrawStage", "Instruction"):
		return false
	
	if required_event_type != effect_type:
		if effect_type != EffectType.Type.MOVE_CARD:
			return false
		match required_event_type:
			EffectType.Type.DESTROY:
				if effect_context.get("Cause", "") != "Destroy":
					return false
			EffectType.Type.SACRIFICE:
				if effect_context.get("Cause", "") != "Sacrifice":
					return false
			EffectType.Type.DEATH:
				var origin: GameZone.e = effect_context.get("OriginZone", GameZone.e.UNKNOWN)
				var destination: GameZone.e = effect_context.get("DestinationZone", GameZone.e.UNKNOWN)
				if not GameZone.is_in_play(origin) or destination not in [GameZone.e.GRAVEYARD_PLAYER, GameZone.e.GRAVEYARD_OPPONENT]:
					return false
			_:
				return false
	if not _matches_valid_card(effect_context, source_view) \
			or not _matches_valid_token(effect_context, source_view):
		return false
	
	var ability: ReplacementAbility = owning_ability.get_ref() if owning_ability else null
	if ability and not ability.is_available():
		return false
	
	# Check effect-specific conditions (override in subclasses)
	return applies_to_specific(effect_context, game_context)

func mark_applied() -> void:
	var ability: ReplacementAbility = owning_ability.get_ref() if owning_ability else null
	if ability:
		ability.mark_exhausted()

## Effect-specific condition checking - override in subclasses
## @param effect_context: Dictionary - The effect context to check
## @param game_context: MatchRuntime - The game context
## @return: bool - True if this effect should apply
func applies_to_specific(effect_context: Dictionary, game_context: MatchRuntime) -> bool:
	return true

func _matches_valid_card(context: Dictionary, source_view: SourceCardView) -> bool:
	var valid_card: String = conditions.get("ValidCard", "Any")
	if valid_card == "Any":
		return true
	var event_card: CardData = context.get("dying_card")
	var event_targets: Array = context.get("Targets", [])
	if not event_card and event_targets.size() == 1 and event_targets[0] is CardData:
		event_card = event_targets[0]
	if not event_card:
		return false
	return _matches_filter(event_card, valid_card, event_card.playerControlled,
		event_card.isToken, true, source_view.player_controlled)

func source_view_for(game_context: MatchRuntime) -> SourceCardView:
	var source: CardData = source_card_data
	if not source or not game_context:
		return null
	var ability: ReplacementAbility = owning_ability.get_ref() if owning_ability else null
	if ability and ability.get_owner() != source:
		return null
	var active_zones: String = str(conditions.get("ActiveZones", "Any"))
	var permitted_zones: Array = GameZone.e.values()
	permitted_zones.erase(GameZone.e.UNKNOWN)
	if active_zones != "Any":
		permitted_zones = GameZone.parse_trigger_zones(active_zones)
	return SourceCardView.resolve(source, game_context, permitted_zones)

func _matches_valid_token(context: Dictionary, source_view: SourceCardView) -> bool:
	var valid_token: String = conditions.get("ValidToken", "Any")
	if valid_token == "Any":
		return true
	var token_script: String = context.get("TokenScript", "")
	if token_script.is_empty():
		return false
	var token: CardData = CardLoaderAL.getCardByName(token_script)
	if not token:
		return false
	var owner: int = context.get("eventOwner", Effect.GameEventScript.Owner.UNASSIGNED)
	return _matches_filter(token, valid_token, owner == Effect.GameEventScript.Owner.PLAYER,
		true, owner != Effect.GameEventScript.Owner.UNASSIGNED, source_view.player_controlled)

func _matches_filter(card: CardData, filter: String, player_controlled: bool, is_token: bool,
		owner_known: bool = true, source_player_controlled: bool = false) -> bool:
	for part: String in filter.split("+"):
		if not _matches_filter_part(card, part.strip_edges(), player_controlled, is_token,
				owner_known, source_player_controlled):
			return false
	return true

func _matches_filter_part(card: CardData, part: String, player_controlled: bool,
		is_token: bool, owner_known: bool, source_player_controlled: bool) -> bool:
	if part.begins_with("!"):
		if not _valid_filter_part(part.substr(1)):
			return false
		if not owner_known and part.trim_prefix("!") in ["Card.YouCtrl", "YouCtrl", "Card.OppCtrl", "OppCtrl"]:
			return false
		return not _matches_filter_part(card, part.substr(1), player_controlled, is_token,
			owner_known, source_player_controlled)
	if not _valid_filter_part(part):
		return false
	match part:
		"Any", "Card":
			return true
		"Card.Self":
			return card == source_card_data
		"Card.Other", "Other":
			return card != source_card_data
		"Card.YouCtrl", "YouCtrl":
			return owner_known and player_controlled == source_player_controlled
		"Card.OppCtrl", "OppCtrl":
			return owner_known and player_controlled != source_player_controlled
		"Token":
			return is_token
		"NonToken":
			return not is_token
	if part.begins_with("Creature."):
		return card.hasType(CardData.CardType.CREATURE) and card.hasSubtype(part.substr(9))
	var criteria: Dictionary = GameUtility.parseCriteria(part)
	if CardData.isValidCardTypeString(part):
		criteria["subtypes"] = []
		criteria["card_types"] = [part]
	return GameUtility.matchesCardDataCriteria(card, criteria)

func _valid_filter_part(part: String) -> bool:
	if part.begins_with("!"):
		return _valid_filter_part(part.substr(1))
	if part in ["Any", "Card", "Card.Self", "Card.Other", "Other", "Card.YouCtrl", "YouCtrl", "Card.OppCtrl", "OppCtrl"]:
		return true
	for prefix: String in ["Cost.", "MinCost.", "MaxCost.", "Power.", "MinPower.", "MaxPower."]:
		if part.begins_with(prefix):
			var value: String = part.substr(prefix.length())
			if value.is_valid_int() and int(value) >= 0:
				return true
			push_error("ReplacementEffect: invalid numeric filter " + part)
			return false
	if part.begins_with("Creature.") and part.length() > 9:
		return true
	if part.begins_with("Name<") and part.ends_with(">") and part.length() > 6:
		return true
	if part.is_empty() or part.contains(".") or part.contains("<") or part.contains(">"):
		push_error("ReplacementEffect: unsupported filter criterion " + part)
		return false
	# Bare names are valid subtype criteria in the shared filter grammar.
	return true

## Validate that required parameters are present
## @param parameters: Dictionary - Effect parameters to validate
## @return: bool - True if parameters are valid
func validate_parameters(parameters: Dictionary) -> bool:
	# Base implementation - override in subclasses for specific validation
	return true

## Get a human-readable description of this effect
## @return: String - Description of the effect
func get_description() -> String:
	return "Generic replacement effect"

## Helper methods

func _is_zone_valid(zone_condition: String, actual_zone: GameZone.e) -> bool:
	"""Check if the actual zone meets the specified zone condition"""
	if zone_condition == "Any":
		return true
	
	match zone_condition:
		"Battlefield":
			return GameZone.is_in_play(actual_zone)
		"Combat":
			return GameZone.is_combat_zone(actual_zone)
		"Hand":
			return GameZone.is_hand_zone(actual_zone)
		"Graveyard":
			return actual_zone in [GameZone.e.GRAVEYARD_PLAYER, GameZone.e.GRAVEYARD_OPPONENT]
		"Deck":
			return actual_zone in [GameZone.e.DECK_PLAYER, GameZone.e.DECK_OPPONENT]
		"Exile":
			return actual_zone in [GameZone.e.EXILE_PLAYER, GameZone.e.EXILE_OPPONENT]
		_:
			return false
