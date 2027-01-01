extends Effect
class_name MoveCardEffect

## Effect that moves a card from one zone to another (e.g., graveyard stealing, library search)

func _move_card_event(card: CardData, parameters: Dictionary, context: EffectExecutionContext, from_zone: GameZone.e = GameZone.e.UNKNOWN) -> GameEventScript:
	var event_params: Dictionary = parameters.duplicate()
	event_params["Targets"] = [card]
	if parameters.has("DestinationZone"):
		event_params["DestinationZone"] = parameters["DestinationZone"]
	elif parameters.get("Destination", "") == "Hand.TargetController":
		event_params["DestinationZone"] = context.controller_hand_zone(card)
	else:
		event_params["DestinationZone"] = context.resolve_combat_selector(dest_zone, parameters, card, true)
		event_params["OwnerRelativeDestination"] = parameters.get("Destination", "Battlefield")
		event_params["OwnerDestinationZone"] = event_params["DestinationZone"]
	if parameters.get("Destination", "") == "Battlefield" and parameters.get("Location", "") == "Source":
		var location_index: int = context.source_location(parameters)
		event_params["DestinationZone"] = GameZone.camp_zone_for(
			location_index, event_owner == GameEventScript.Owner.PLAYER)
	var actual_origin: GameZone.e = context.target_zone(card)
	event_params["OriginZone"] = from_zone if from_zone != GameZone.e.UNKNOWN else actual_origin
	event_params["Cause"] = parameters.get("Cause", "Search" if GameZone.is_deck_zone(event_params["OriginZone"]) and choice_type == "Player" else "Move")
	event_params["dying_card"] = card
	event_params["from_zone"] = event_params["OriginZone"]
	return context.event(EffectType.Type.MOVE_CARD, event_params)

func create_events(parameters: Dictionary, context: EffectExecutionContext) -> Array[GameEventScript]:
	print("🔍 [MOVE DEBUG] MoveCardEffect.create_events called")
	print("  Parameters: ", parameters)
	print("  Source card present: ", context.has_source())
	if parameters.get("Destination", "") == "Battlefield" and parameters.get("Location", "") == "Source" \
			and not context.valid_location(context.source_location(parameters)):
		_event_creation_failed = true
		push_error("MoveCardEffect: Location$ Source requires a valid source location")
		return []
	
	# condition, defined, origin_zone, dest_zone, and targets are already parsed by _parse_parameters()
	print("  Defined parameter: '", defined, "' (length: ", defined.length(), ")")
	print("  Origin zone enum: ", origin_zone)
	print("  Destination zone enum: ", dest_zone)
	
	# Check condition using controller method
	if not condition.is_empty() and not context.condition_matches(condition):
		print("  ❌ Condition check failed, returning early")
		return []

	if parameters.get("Affected", "") == "Card.Triggered":
		var details: Dictionary = parameters.get("EventContext", {})
		var card: CardData = parameters.get("TriggeredCardData")
		if not card or card.zone_revision != details.get("zone_revision", -1):
			return []
		if details.get("event_type") == TriggeredAbility.GameEventType.ATTACK_DECLARED:
			if not context.is_combatant(card) or context.participation_revision(card) \
					!= details.get("participation_revision", -1):
				return []
			var card_zone: GameZone.e = context.target_zone(card)
			var triggered_parameters: Dictionary = parameters.duplicate()
			triggered_parameters["LogicalOriginZone"] = GameZone.combat_zone_for(
				GameZone.location_index_of(card_zone), GameZone.is_player_zone(card_zone))
			triggered_parameters["OriginParticipationRevision"] = context.participation_revision(card)
			return [_move_card_event(card, triggered_parameters, context)]
		elif context.target_zone(card) != details.get("destination_zone", GameZone.e.UNKNOWN):
			return []
		return [_move_card_event(card, parameters, context)]

	if parameters.get("Strongest", false):
		var location_index: int = context.source_location(parameters)
		var source_view: SourceCardView = context.source_view()
		if not context.valid_location(location_index) or not source_view:
			_event_creation_failed = true
			push_error("MoveCard: Strongest$ True requires a valid source location")
			return []
		var strongest: Array[CardData] = context.strongest_opponent_at_location(
			parameters, location_index, source_view.player_controlled)
		if strongest.is_empty():
			return []
		return [_move_card_event(strongest[0], parameters, context)]
	
	# Affected$ Card.Remembered — operate on remembered cards, bypassing zone filtering
	var affected: Array[CardData] = context.affected_cards(parameters)
	if not affected.is_empty():
		var moved: Array[GameEventScript] = []
		for card in affected:
			moved.append(_move_card_event(card, parameters, context))
		return moved
	
	# Pre-selected Targets (from upfront spell targeting via ValidTgts$) —
	# move each specific card to the destination, regardless of its current zone.
	if not targets.is_empty():
		var moved: Array[GameEventScript] = []
		for card in targets:
			moved.append(_move_card_event(card, parameters, context))
		return moved
	
	# Determine perspective for zone resolution based on who controls the card
	var from_player_perspective: bool = event_owner != GameEventScript.Owner.OPPONENT
	print("  From player perspective: ", from_player_perspective)
	
	print("  Origin zone enum: ", origin_zone, " (", GameZone.e.keys()[origin_zone] if origin_zone < GameZone.e.size() else "INVALID", ")")
	print("  Destination zone enum: ", dest_zone, " (", GameZone.e.keys()[dest_zone] if dest_zone < GameZone.e.size() else "INVALID", ")")
	
	if origin_zone == GameZone.e.UNKNOWN or dest_zone == GameZone.e.UNKNOWN:
		push_error("Invalid zones detected")
		print("  ❌ Invalid zones detected, returning early")
		return []
	
	# Handle "Defined$ Self" - move the source card itself
	if defined == "Self":
		if not context.has_source():
			push_error("MoveCardEffect: Self requires an original source")
			return []
		var self_params: Dictionary = parameters.duplicate()
		var self_origin: GameZone.e = context.resolve_combat_selector(origin_zone, parameters)
		if self_origin == GameZone.e.UNKNOWN or not context.source_is_in_zone(self_origin):
			return []
		if parameters.has("DestinationZone"):
			self_params["DestinationZone"] = parameters["DestinationZone"]
		elif parameters.get("Destination", "") == "Battlefield" and parameters.get("Location", "") == "Source":
			self_params["DestinationZone"] = GameZone.battlefield_zone_for(
				context.source_location(parameters), event_owner == GameEventScript.Owner.PLAYER)
		else:
			var source_zone: GameZone.e = context.source_live_zone()
			var destination: GameZone.e = context.resolve_combat_selector(dest_zone, parameters)
			if GameZone.is_camp_zone(destination) or GameZone.is_combat_zone(destination):
				if GameZone.is_battlefield_zone(source_zone):
					var side: bool = GameZone.is_player_zone(destination)
					if str(parameters.get("Destination", "")) in ["Camp", "Combat"]:
						side = GameZone.is_player_zone(source_zone)
					destination = GameZone.combat_zone_for(GameZone.location_index_of(source_zone), side) \
						if GameZone.is_combat_zone(destination) else \
						GameZone.camp_zone_for(GameZone.location_index_of(source_zone), side)
			self_params["DestinationZone"] = destination
			self_params["OwnerRelativeDestination"] = parameters.get("Destination", "Battlefield")
			self_params["OwnerDestinationZone"] = destination
		self_params["OriginZone"] = context.source_live_zone()
		if GameZone.is_camp_zone(self_origin) or GameZone.is_combat_zone(self_origin):
			self_params["LogicalOriginZone"] = self_origin
			self_params["OriginParticipationRevision"] = context.source_participation_revision()
		self_params["Cause"] = parameters.get("Cause", "Search" if GameZone.is_deck_zone(origin_zone) and choice_type == "Player" else "Move")
		return [context.source_move_event(self_params)]
	
	# Get cards from origin zone using GameData
	var selection_zone: GameZone.e = context.resolve_combat_selector(origin_zone, parameters)
	var origin_cards: Array[CardData] = context.cards_for_effect(selection_zone, parameters)
	var selection_origins: Dictionary = {}
	for card: CardData in origin_cards:
		selection_origins[card] = [context.target_zone(card), card.zone_revision,
			context.participation_revision(card)]
	
	# Filter and select cards using base class method
	var selected_cards: Array[CardData] = await context.filter_and_select(self, origin_cards, parameters)
	
	if selected_cards.is_empty():
		print("⚠️ No cards selected from origin zone")
		return []
	
	# Move all selected cards
	var moved: Array[GameEventScript] = []
	var current_candidates: Array[CardData] = context.cards_for_effect(selection_zone, parameters)
	for selected_card in selected_cards:
		var snapshot: Array = selection_origins.get(selected_card, [])
		if snapshot.is_empty() or selected_card not in current_candidates \
				or context.target_zone(selected_card) != snapshot[0] \
				or selected_card.zone_revision != snapshot[1] \
				or ((GameZone.is_camp_zone(selection_zone) or GameZone.is_combat_zone(selection_zone)) \
					and context.participation_revision(selected_card) != snapshot[2]):
			push_warning("MoveCardEffect: selected card is no longer in its original zone")
			continue
		print("📦 Moving ", selected_card.cardName, " to destination")
		var selected_parameters: Dictionary = parameters.duplicate()
		if GameZone.is_camp_zone(selection_zone) or GameZone.is_combat_zone(selection_zone):
			selected_parameters["LogicalOriginZone"] = selection_zone
			selected_parameters["OriginParticipationRevision"] = snapshot[2]
		moved.append(_move_card_event(selected_card, selected_parameters, context, snapshot[0]))
	
	return moved

func can_execute(parameters: Dictionary, context: EffectExecutionContext) -> bool:
	"""Returns false when no valid cards exist in the origin zone (or condition fails)."""
	if origin_zone == GameZone.e.EXTRA_DECK_PLAYER and targets.is_empty() \
			and defined != "Self" and parameters.get("Affected", "") not in ["Card.Triggered", "Card.Remembered", "Card.InFrontOfMe"]:
		if condition.is_empty() or context.condition_matches(condition):
			print("NOT IMPLEMENTED YET")
		return false
	print("🔍 [MOVE CAN_EXECUTE] Called with parameters: ", parameters.keys())
	print("  Has Targets in parameters: ", parameters.has("Targets"))
	if parameters.has("Targets"):
		print("  Targets count: ", parameters.get("Targets", []).size())
	
	# Base class handles pre-selected targets, conditions, and parsing
	var super_result: bool = super.can_execute(parameters, context)
	print("🔍 [MOVE CAN_EXECUTE] super.can_execute returned: ", super_result)
	print("  targets instance var size: ", targets.size())
	print("  defined: '", defined, "'")
	print("  origin_zone: ", origin_zone)
	
	if not super_result:
		return false
	if event_owner == GameEventScript.Owner.UNASSIGNED:
		var destination: String = str(parameters.get("Destination", "Battlefield"))
		var origin: String = str(parameters.get("Origin", "Graveyard.Player"))
		var needs_origin: bool = targets.is_empty() and defined != "Self" \
			and parameters.get("Affected", "") != "Card.Triggered"
		if (not parameters.has("DestinationZone") and not destination.ends_with(".Player")) \
				or (needs_origin and not origin.ends_with(".Player")):
			push_warning("MoveCardEffect: relative zones require an effect controller")
			return false
	if parameters.get("Affected", "") == "Card.Triggered":
		return parameters.get("TriggeredCardData") != null
	if parameters.get("Strongest", false):
		if not context.valid_location(context.source_location(parameters)) or not context.source_view():
			push_error("MoveCard: Strongest$ True requires a valid source location")
			return false
		return true
	if parameters.get("Affected", "") in ["Card.Remembered", "Card.InFrontOfMe"]:
		return not context.affected_cards(parameters).is_empty()

	# If base class returned true and we have pre-selected targets, we're good
	if not targets.is_empty():
		print("  ✅ Pre-selected targets exist - returning true")
		return true

	if defined == "Self":
		print("  ✅ Self move - returning true")
		return true  # Moving self is always a valid action

	if origin_zone == GameZone.e.UNKNOWN:
		print("  ❌ Unknown origin zone - returning false")
		return false

	var selection_zone: GameZone.e = context.resolve_combat_selector(origin_zone, parameters)
	var origin_cards: Array[CardData] = context.cards_for_effect(selection_zone, parameters)
	print("  origin_cards count: ", origin_cards.size())

	if valid_card.is_empty():
		var result = not origin_cards.is_empty()
		print("  No ValidCard filter, result: ", result)
		return result

	return not context.filter_cards(valid_card, origin_cards).is_empty()

func validate_parameters(parameters: Dictionary) -> bool:
	return parameters.has("Origin") and parameters.has("Destination")

func get_description(parameters: Dictionary) -> String:
	var origin = parameters.get("Origin", "unknown")
	var destination = parameters.get("Destination", "unknown")
	var valid_card = parameters.get("ValidCard", "card")
	var num_cards = parameters.get("NumCard", 1)
	var count_text = str(num_cards) + " " + valid_card if num_cards > 1 else valid_card
	return "Move " + count_text + " from " + origin + " to " + destination
