extends "res://Shared/scripts/Abilities/Events/EventRule.gd"

static func numeric_parameters(type: EffectType.Type) -> Dictionary:
	return {"Amount": 1} if type == EffectType.Type.REDUCE_COST else {}

func apply(game_context: MatchRuntime) -> Array[CardData]:
	var event_targets: Array = event.parameters.get("Targets", [])
	if event_targets.size() != 1 or not event_targets[0] is CardData:
		push_error("CardPropertyEvent: expected exactly one valid target")
		application_succeeded = false
		return []
	var card: CardData = event_targets[0]
	var duration: String = event.parameters.get("Duration", "Permanent")
	match event.event_type:
		EffectType.Type.CHANGE_ART:
			var art_name: String = event.parameters.get("Art", "")
			var texture: Texture2D = CardLoaderAL.load_card_art(art_name)
			if texture == null:
				push_error("ChangeArt: artwork not found: " + art_name)
				application_succeeded = false
				return []
			card.cardArt = texture
			card.dirty_data.emit()
		EffectType.Type.ADD_KEYWORD:
			var keyword: String = event.parameters.get("KW", "")
			if keyword.is_empty():
				push_error("CardPropertyEvent: keyword is required")
				application_succeeded = false
				return []
			CardModifier.modify_card(card, "keyword", {"keyword": keyword}, duration, game_context)
		EffectType.Type.ADD_TYPE:
			var types: String = event.parameters.get("Types", "")
			if types.is_empty():
				push_error("CardPropertyEvent: types are required")
				application_succeeded = false
				return []
			for type_part: String in types.split(" "):
				type_part = type_part.strip_edges()
				if type_part.is_empty():
					continue
				if CardData.isValidCardTypeString(type_part):
					CardModifier.modify_card(card, "type", {"type": type_part}, duration)
				else:
					var already_present: bool = type_part in card.subtypes
					CardModifier.modify_card(card, "subtype", {"subtype": type_part}, duration)
					if not already_present and type_part in card.subtypes:
						await game_context.emit_game_event(TriggeredAbility.GameEventType.SUBTYPE_ADDED, card, {
							"source": event.source, "subtype": type_part
						})
		EffectType.Type.REDUCE_COST:
			var amount: int = resolve_numeric(event.parameters.get("Amount", 1))
			var cost_before: int = card.goldCost
			card.goldCost = max(0, card.goldCost - amount)
			applied_data["amount"] = cost_before - card.goldCost
			card.dirty_data.emit()
		_:
			push_error("CardPropertyEvent: unsupported event type")
			application_succeeded = false
			return []
	return [card]
