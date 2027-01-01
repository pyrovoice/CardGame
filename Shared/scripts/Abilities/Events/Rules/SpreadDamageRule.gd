extends "res://Shared/scripts/Abilities/Events/EventRule.gd"

static func numeric_parameters(_type: EffectType.Type) -> Dictionary:
	return {"NumCard": 1, "NumDamage": 1}

func apply(game_context: MatchRuntime) -> Array[CardData]:
	var index: int = int(event.parameters.get("LocationIndex", -1))
	var hit_count: int = resolve_numeric(event.parameters.get("NumCard", 0))
	var damage: int = resolve_numeric(event.parameters.get("NumDamage", 0))
	if not require_owner():
		return []
	if index < 0 or index >= game_context.data.combatLocationDatas.size() \
			or hit_count < 0 or damage <= 0:
		push_error("SpreadDamageEvent: invalid location or damage count")
		application_succeeded = false
		return []
	var controller_is_player: bool = event.eventOwner == Owner.PLAYER
	var opposing_player_side: bool = not controller_is_player
	var zones: Array[GameZone.e] = [
		GameZone.combat_zone_for(index, opposing_player_side),
		GameZone.camp_zone_for(index, opposing_player_side),
		GameZone.combat_zone_for(index, controller_is_player),
		GameZone.camp_zone_for(index, controller_is_player),
	]
	# Legacy SpreadDamage cards implicitly target opposing creatures.
	var valid_cards: String = str(event.parameters.get("ValidCards", "Creature.OppCtrl"))
	var filter: CardFilter.Compiled = CardFilter.compile(valid_cards)
	if filter == null:
		application_succeeded = false
		return []
	var hit_targets: Array[CardData] = []
	for hit_index: int in range(hit_count):
		var battlefield_cards: Array[CardData] = []
		for zone: GameZone.e in zones:
			battlefield_cards.append_array(game_context.data.get_cards_in_zone(zone))
		var matching_cards: Array[CardData] = filter.select(
			battlefield_cards, event.source, null,
			{"controller_is_player": controller_is_player})
		var candidates: Array[CardData] = []
		for card: CardData in matching_cards:
			if card.hasType(CardData.CardType.CREATURE) \
					and card.get_remaining_life() > damage:
				candidates.append(card)
		if candidates.is_empty():
			var life_damage: GameEventScript = event.child_event(EffectType.Type.DEAL_DAMAGE, {
				"Affected": "OpponentLife",
				"Location": "Source",
				"NumDamage": (hit_count - hit_index) * damage,
				"SourceLocationIndex": index,
				"Cause": "Effect",
			})
			var life_result: OperationResult = await life_damage.resolve_instruction(game_context)
			if not life_result.success:
				application_succeeded = false
				return hit_targets
			break
		var target: CardData = candidates[randi_range(0, candidates.size() - 1)]
		var child: GameEventScript = event.child_event(EffectType.Type.DEAL_DAMAGE, {
			"Targets": [target],
			"NumDamage": damage,
			"Cause": "Effect",
		})
		var result: OperationResult = await child.resolve_instruction(game_context)
		if not result.success:
			application_succeeded = false
			return hit_targets
		hit_targets.append(target)
	applied_data = {"amount": hit_targets.size(), "targets": hit_targets.duplicate(), "location_index": index}
	return hit_targets
