extends ReplacementEffect
class_name DefenderReplacementEffect

## Defender: if an opposing creature attacks and no creature is there to block it,
## this creature is considered blocking it instead (the attack never reaches the location).

func applies_to_specific(effect_context: Dictionary, game_context: MatchRuntime) -> bool:
	var attacking_card: CardData = effect_context.get("attacking_card")
	var location_index: int = effect_context.get("location_index", -1)
	if not attacking_card or location_index < 0:
		return false
	var source_view: SourceCardView = source_view_for(game_context)
	if not source_view:
		return false

	# Only blocks the opposing side, and only at its own location
	if attacking_card.playerControlled == source_view.player_controlled:
		return false
	var defender_zone: GameZone.e = game_context.game_data.get_card_zone(source_card_data)
	return GameZone.is_combat_zone(defender_zone) and GameZone.location_index_of(defender_zone) == location_index

func apply_modification(effect_context: Dictionary, _game_context: MatchRuntime) -> Dictionary:
	var modified_context = effect_context.duplicate()
	modified_context["event_was_replaced"] = true
	modified_context["blocking_card"] = source_card_data
	var attacker: CardData = effect_context.get("attacking_card")
	print("  🛡️ [DEFENDER] ", source_card_data.cardName, " blocks the unblocked attack from ", attacker.cardName if attacker else "unknown")
	return modified_context

func get_description() -> String:
	return source_card_data.cardName + " blocks unblocked attacks at its location (Defender)"
