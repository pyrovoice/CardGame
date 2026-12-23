extends Effect
class_name SwitchPositionsEffect

## Effect that switches positions between two cards in combat
## Used by the Elusive keyword

func create_events(parameters: Dictionary, context: EffectExecutionContext) -> Array[GameEventScript]:
	if not context.has_source():
		push_error("SwitchPositionsEffect: an original source is required")
		return []
	# switch_with, only_same_location, and triggered_card_data are already parsed by _parse_parameters()
	print("🔄 [SWITCH] Source switching positions with: ", switch_with)
	
	# Verify source card is in a combat zone
	var source_zone: GameZone.e = context.source_live_zone()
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
		target_card_data = context.last_other_in_source_combat()
		if not target_card_data:
			print("⚠️ Could not find another card to switch with")
			return []
	else:
		print("⚠️ Unknown SwitchWith value: ", switch_with)
		return []
	
	# Verify target card is in a combat zone
	var target_zone: GameZone.e = context.target_zone(target_card_data)
	if not GameZone.is_combat_zone(target_zone):
		print("⚠️ Triggered card is not in a combat zone")
		return []
	
	# Check if both cards are in the same combat location (if required)
	if only_same_location:
		if source_zone != target_zone:
			print("⚠️ Cards are not in the same combat location")
			return []
	
	var event_params: Dictionary = parameters.duplicate()
	return [context.source_and_target_event(EffectType.Type.SWITCH_POSITIONS, event_params, target_card_data)]

func validate_parameters(parameters: Dictionary) -> bool:
	return parameters.has("SwitchWith")

func get_description(parameters: Dictionary) -> String:
	var switch_with = parameters.get("SwitchWith", "unknown")
	return "Switch positions with " + switch_with
