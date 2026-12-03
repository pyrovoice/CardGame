extends Effect
class_name SwitchPositionsEffect

## Effect that switches positions between two cards in combat
## Used by the Elusive keyword

func create_events(parameters: Dictionary, source_card_data: CardData, game_context: MatchRuntime) -> Array[GameEventScript]:
	if not source_card_data:
		push_error("SwitchPositionsEffect: an original source is required")
		return []
	# switch_with, only_same_location, and triggered_card_data are already parsed by _parse_parameters()
	print("🔄 [SWITCH] ", source_card_data.cardName, " switching positions with: ", switch_with)
	
	# Verify source card is in a combat zone
	var source_zone = game_context.game_data.get_card_zone(source_card_data)
	if not GameZone.is_combat_zone(source_zone):
		print("⚠️ Source card is not in a combat zone")
		return []
	
	# Determine the target card to switch with
	var target_card_data: CardData = null
	
	if switch_with == "TriggeredCard":
		target_card_data = triggered_card_data
		if not target_card_data:
			print("⚠️ No TriggeredCardData in parameters")
			return []
	elif switch_with == "LastOther":
		var cards_in_zone = game_context.game_data.get_cards_in_zone(source_zone)
		
		if cards_in_zone.size() <= 1:
			print("⚠️ No other cards in combat zone to switch with")
			return []
		
		for i in range(cards_in_zone.size() - 1, -1, -1):
			if cards_in_zone[i] != source_card_data:
				target_card_data = cards_in_zone[i]
				break
		
		if not target_card_data:
			print("⚠️ Could not find another card to switch with")
			return []
	else:
		print("⚠️ Unknown SwitchWith value: ", switch_with)
		return []
	
	# Verify target card is in a combat zone
	var target_zone = game_context.game_data.get_card_zone(target_card_data)
	if not GameZone.is_combat_zone(target_zone):
		print("⚠️ Triggered card is not in a combat zone")
		return []
	
	# Check if both cards are in the same combat location (if required)
	if only_same_location:
		if source_zone != target_zone:
			print("⚠️ Cards are not in the same combat location")
			return []
	
	var event_params: Dictionary = parameters.duplicate()
	event_params["TargetCard"] = target_card_data
	event_params["Targets"] = [source_card_data, target_card_data]
	return [GameEventScript.new(EffectType.Type.SWITCH_POSITIONS, event_params, source_card_data)]

func validate_parameters(parameters: Dictionary) -> bool:
	return parameters.has("SwitchWith")

func get_description(parameters: Dictionary) -> String:
	var switch_with = parameters.get("SwitchWith", "unknown")
	return "Switch positions with " + switch_with
