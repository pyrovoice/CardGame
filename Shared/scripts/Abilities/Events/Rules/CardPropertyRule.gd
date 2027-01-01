extends "res://Shared/scripts/Abilities/Events/EventRule.gd"

static func numeric_parameters(type: EffectType.Type) -> Dictionary:
	return {"Amount": 1} if type in [EffectType.Type.REDUCE_COST, EffectType.Type.INCREASE_COST] else {}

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
						await emit_game_event(game_context, TriggeredAbility.GameEventType.SUBTYPE_ADDED, card, {
							"source": event.source, "subtype": type_part
						})
		EffectType.Type.REDUCE_COST:
			var amount: int = resolve_numeric(event.parameters.get("Amount", 1))
			if amount < 0 or duration not in ["Permanent", "EndOfTurn", "UntilPlayed"]:
				push_error("ReduceCost: invalid amount or duration")
				application_succeeded = false
				return []
			var cost_before: int = card.effective_gold_cost()
			if duration == "Permanent":
				card.goldCost = maxi(0, card.goldCost - amount)
				card.dirty_data.emit()
				game_context.game_data.cast_cost_discounts_changed.emit()
			elif amount > 0:
				game_context.game_data.add_card_cost_reduction(card, amount, duration)
			applied_data["amount"] = cost_before - card.effective_gold_cost()
		EffectType.Type.INCREASE_COST:
			var amount: int = resolve_numeric(event.parameters.get("Amount", 1))
			if amount < 0 or duration not in ["Permanent", "EndOfTurn", "UntilPlayed"]:
				push_error("IncreaseCost: invalid amount or duration")
				application_succeeded = false
				return []
			var cost_before: int = card.effective_gold_cost()
			if duration == "Permanent":
				card.goldCost += amount
				card.dirty_data.emit()
				game_context.game_data.cast_cost_discounts_changed.emit()
			elif amount > 0:
				game_context.game_data.add_card_cost_increase(card, amount, duration)
			applied_data["amount"] = card.effective_gold_cost() - cost_before
		_:
			push_error("CardPropertyEvent: unsupported event type")
			application_succeeded = false
			return []
	return [card]
