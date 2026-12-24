extends RefCounted
class_name GameUtility

## Utility class containing helper methods for Game operations
## This class is designed to be used with a Game instance passed as parameter

## REMOVED: _getTargetZone - Cannot determine player/opponent distinction from Node alone
## Use game_data.get_card_zone(card_data) for accurate zone information instead

static func find_container_for_card_data(game: Game, cardData: CardData) -> CardContainer:
	"""Find which container currently has this CardData - queries GameData"""
	if not game.game_data:
		return null
	
	# Query GameData to find which zone contains the card
	if game.game_data.get_cards_in_zone(GameZone.e.DECK_PLAYER).has(cardData):
		return game.game_view.deck
	elif game.game_data.get_cards_in_zone(GameZone.e.DECK_OPPONENT).has(cardData):
		return game.game_view.deck_opponent
	elif game.game_data.get_cards_in_zone(GameZone.e.GRAVEYARD_PLAYER).has(cardData):
		return game.game_view.graveyard
	elif game.game_data.get_cards_in_zone(GameZone.e.GRAVEYARD_OPPONENT).has(cardData):
		return game.game_view.graveyard_opponent
	elif game.game_data.get_cards_in_zone(GameZone.e.EXTRA_DECK_PLAYER).has(cardData):
		return game.game_view.extra_deck
	return null

## REMOVED: getCardZone - Use game.game_data.get_card_zone(card_data) instead
## The old function returned generic zones and relied on Card views, which doesn't work in headless mode.
## GameData.get_card_zone() returns specific zones (HAND_PLAYER, BATTLEFIELD_PLAYER, etc.) and works in all modes.

static func get_graveyard_for_controller(game: Game, is_player_controlled: bool) -> Graveyard:
	"""Get the appropriate graveyard for a card based on its controller"""
	if is_player_controlled:
		return game.game_view.graveyard
	else:
		return game.game_view.graveyard_opponent

static func get_cards_in_graveyard(game: Game, is_player_controlled: bool) -> Array[CardData]:
	"""Get all cards in the graveyard for the specified controller"""
	if is_player_controlled:
		return game.game_data.get_cards_in_zone(GameZone.e.GRAVEYARD_PLAYER)
	else:
		return game.game_data.get_cards_in_zone(GameZone.e.GRAVEYARD_OPPONENT)

static func _calculate_game_popup_position(game: Game) -> Vector2:
	"""Calculate the position for card popup in game view (left side of screen)"""
	var viewport_size = game.get_viewport().get_visible_rect().size
	# Use the actual enlarged viewport height for positioning
	var ENLARGED_CARD_HEIGHT = 600  # Same constant as in PlayerControl
	var POPUP_LEFT_MARGIN = 5       # Same constant as in PlayerControl
	var vertical_center = (viewport_size.y - ENLARGED_CARD_HEIGHT) / 2
	return Vector2(POPUP_LEFT_MARGIN, vertical_center)

static func _card_matches_requirement(card: Card, requirement: Dictionary) -> bool:
	return card_data_matches_requirement(card.cardData, requirement)

static func card_data_matches_requirement(card: CardData, requirement: Dictionary) -> bool:
	var valid_card_filter = requirement.get("valid_card", "Any")
	if valid_card_filter == "Any":
		return true
	
	return card in CardFilter.select(valid_card_filter, [card])

static func get_zone_from_string(game: Game, zone: String, from_perspective_of_player_owned: bool = true) -> Node:
	"""Get the container node for a zone string
	
	Supported zones:
	- Graveyard.Player / Graveyard.Opponent / Graveyard.Controller
	- Deck.Player / Deck.Opponent / Deck.Controller
	- Hand.Player / Hand.Opponent / Hand.Controller
	- ExtraDeck.Player
	- CombatZone.X.Y.Player/Opponent (where X is zone index 0-2, Y is slot index)
	
	Args:
		game: The game instance
		zone: Zone string (e.g., "Graveyard.Opponent", "Deck.Controller")
		from_perspective_of_player_owned: If true (default), interpret zones from player's perspective.
			If false (for opponent-controlled cards), "Opponent" refers to player's zones.
			This should typically be set to the card's playerControlled value.
	"""
	# Handle .Controller - convert to .Player or .Opponent based on perspective
	var resolved_zone = zone
	if ".Controller" in zone:
		# Controller always means "my zones" - replace based on who controls the card
		if from_perspective_of_player_owned:
			resolved_zone = zone.replace(".Controller", ".Player")
		else:
			resolved_zone = zone.replace(".Controller", ".Opponent")
	# For opponent-controlled cards, swap Player/Opponent perspective
	elif not from_perspective_of_player_owned:
		if ".Player" in zone:
			resolved_zone = zone.replace(".Player", ".Opponent")
		elif ".Opponent" in zone:
			resolved_zone = zone.replace(".Opponent", ".Player")
	
	match resolved_zone:
		"Graveyard.Player":
			return game.game_view.graveyard
		"Graveyard.Opponent":
			return game.game_view.graveyard_opponent
		"Deck.Player":
			return game.game_view.deck
		"Deck.Opponent":
			return game.game_view.deck_opponent
		"Hand.Player":
			return game.game_view.player_hand
		"Hand.Opponent":
			# Ambiguous across the 3 Lieutenant hands - falls back to the Commander's hand
			return game.game_view.commander_hand
		"ExtraDeck.Player":
			return game.game_view.extra_deck
		_:
			# Check for CombatZone patterns
			if zone.begins_with("CombatZone."):
				var parts = zone.split(".")
				if parts.size() >= 2:
					var zone_index = int(parts[1])
					if zone_index >= 0 and zone_index < game.game_view.combat_zones.size():
						# Return the CombatZone itself - cards are placed in appropriate GridContainer3D based on controller
						return game.game_view.combat_zones[zone_index]
			push_error("Unknown zone: " + zone)
			return null

static func _requiresPlayerSelection(additional_costs: Array[Dictionary]) -> bool:
	"""Check if any additional costs require player selection (like sacrifice)"""
	for cost_data in additional_costs:
		var cost_type = cost_data.get("cost_type", "")
		if cost_type == "SacrificePermanent":
			return true  # Sacrifice always requires player selection
		# Add other cost types that require selection here
	return false

static func getControllerCards(game: Game, playerSide = true) -> Array[Card]:
	"""Get all cards the player/opponent currently controls in play (MVC pattern - queries GameData)"""
	var controlled_cards: Array[Card] = []
	
	# Query GameData for cards in appropriate zones
	var zones: Array[GameZone.e] = []
	if playerSide:
		zones = [
			GameZone.e.LOCATION_1_PLAYER_CAMP,
			GameZone.e.LOCATION_2_PLAYER_CAMP,
			GameZone.e.LOCATION_3_PLAYER_CAMP,
			GameZone.e.COMBAT_PLAYER_1,
			GameZone.e.COMBAT_PLAYER_2,
			GameZone.e.COMBAT_PLAYER_3
		]
	else:
		zones = [
			GameZone.e.LOCATION_1_OPPONENT_CAMP,
			GameZone.e.LOCATION_2_OPPONENT_CAMP,
			GameZone.e.LOCATION_3_OPPONENT_CAMP,
			GameZone.e.COMBAT_OPPONENT_1,
			GameZone.e.COMBAT_OPPONENT_2,
			GameZone.e.COMBAT_OPPONENT_3
		]
	
	# Collect CardData from all zones
	for zone in zones:
		var cards_in_zone = game.game_data.get_cards_in_zone(zone)
		for card_data in cards_in_zone:
			var card: Card = game.game_view.get_card_view(card_data)
			if card and is_instance_valid(card):
				controlled_cards.append(card)
	
	return controlled_cards

static func reparentWithoutMoving(object: Node3D, newParent: Node3D):
	var globalPosBefore = object.global_position
	if object.get_parent():
		object.reparent(newParent)
	else:
		newParent.add_child(object)
	object.global_position = globalPosBefore
	
static func reparentCardWithoutMovingRepresentation(card: Card, newParent, cardNewPosition: Vector3 = Vector3.INF):
	var globalPosBefore = card.card_representation.global_position
	if cardNewPosition == null || cardNewPosition == Vector3.INF:
		cardNewPosition = card.position
	if card.get_parent():
		card.reparent(newParent)
	else:
		newParent.add_child(card)
	card.position = cardNewPosition
	card.card_representation.global_position = globalPosBefore
