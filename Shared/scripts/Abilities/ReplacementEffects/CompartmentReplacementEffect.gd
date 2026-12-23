extends ReplacementEffect
class_name CompartmentReplacementEffect

func applies_to_specific(effect_context: Dictionary, game_context: MatchRuntime) -> bool:
	var source: CardData = source_card_data
	if effect_context.has("CompartmentSource") or not source:
		return false
	var source_view: SourceCardView = source_view_for(game_context)
	if not source_view or not GameZone.is_in_play(game_context.game_data.get_card_zone(source)):
		return false
	var event_card: CardData = effect_context.get("dying_card")
	var targets: Array = effect_context.get("Targets", [])
	if not event_card and targets.size() == 1 and targets[0] is CardData:
		event_card = targets[0]
	if event_card == source:
		return false
	var graveyard_zone: GameZone.e = GameZone.e.GRAVEYARD_PLAYER if source_view.player_controlled \
		else GameZone.e.GRAVEYARD_OPPONENT
	if effect_context.get("DestinationZone", GameZone.e.UNKNOWN) != graveyard_zone:
		return false
	if effect_context.get("EventType", conditions.get("EventType")) == EffectType.Type.MOVE_CARD:
		var origin: GameZone.e = effect_context.get("OriginZone", GameZone.e.UNKNOWN)
		return (source_view.player_controlled and GameZone.is_opponent_zone(origin)) \
			or (not source_view.player_controlled and GameZone.is_player_zone(origin))
	return true

func apply_modification(effect_context: Dictionary, _game_context: MatchRuntime) -> Dictionary:
	var modified: Dictionary = effect_context.duplicate()
	modified["CompartmentSource"] = source_card_data
	return modified

func validate_parameters(_parameters: Dictionary) -> bool:
	return true

func get_description() -> String:
	return "Places qualifying graveyard entries in the source's compartment"
