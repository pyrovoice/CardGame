extends Control
class_name AdminConsole

@onready var add_gold_button: Button = $AddPlayerGold
@onready var add_card_button: Button = $AddCardToPlayerHand
@onready var close_button: Button = $CloseButton
@onready var card_name_input: TextEdit = $TextEdit
@onready var draw_button: Button = $Draw
@onready var win_fight_button: Button = $WinFight
@onready var enemy_card_input: TextEdit = $EnemyCardName
@onready var enemy_location: OptionButton = $EnemyLocation
@onready var play_enemy_button: Button = $PlayEnemyCard
@onready var enemy_card_status: Label = $EnemyCardStatus

@export var game: Game

func _ready():
	# Connect button signals
	add_gold_button.pressed.connect(_on_add_gold_pressed)
	add_card_button.pressed.connect(_on_add_card_pressed)
	draw_button.pressed.connect(_on_draw_card)
	win_fight_button.pressed.connect(_on_win_fight_pressed)
	play_enemy_button.pressed.connect(_on_play_enemy_pressed)
	close_button.pressed.connect(_on_close_pressed)
	for location: String in ["Random", "Left", "Middle", "Right"]:
		enemy_location.add_item(location)
	enemy_location.select(0)
	
func _on_add_gold_pressed():
	"""Set player gold to 99"""
	if game and game.game_data:
		game.game_data.player_gold.setValue(99)
		print("Admin: Set player gold to 99")

func _on_draw_card():
	game.drawCard(3)

func _on_win_fight_pressed() -> void:
	if not is_instance_valid(game) or not game.game_data:
		push_error("Admin: cannot win fight without an active game")
		return
	game._finish_combat(true)
	
func _on_add_card_pressed():
	"""Add a card to player hand based on the input text"""
	if not game:
		print("Admin Error: No game reference")
		return
	
	var card_name = card_name_input.text.strip_edges()
	if card_name.is_empty():
		print("Admin Error: No card name entered")
		return
	
	# Try to get card data using CardLoaderAL
	var card_data = CardLoaderAL.getCardByName(card_name)
	if not card_data:
		print("Admin Error: Card '", card_name, "' not found")
		return
	
	# Create card through controller - handles data, view, signals, and zone registration
	game.createCardData(card_data, GameZone.e.HAND_PLAYER, true)
	game.game_view.arrange_hand(game.activeHand)

func _on_play_enemy_pressed() -> void:
	if not is_instance_valid(game) or not game.runtime or not game.game_data:
		enemy_card_status.text = "No active game."
		push_warning("Admin: cannot play an enemy card without an active game")
		return
	var card_name: String = enemy_card_input.text.strip_edges()
	var template: CardData
	for candidate: CardData in CardLoaderAL.opponentCards:
		if candidate.cardName.to_lower() == card_name.to_lower():
			template = candidate
			break
	if not template:
		enemy_card_status.text = "Enemy card not found: " + card_name
		push_warning("Admin: enemy card not found: " + card_name)
		return
	var location_index: int = enemy_location.selected - 1
	if location_index < 0:
		location_index = randi_range(0, 2)
	if location_index >= game.game_data.combatLocationDatas.size() \
			or location_index >= game.game_data.lieutenant_datas.size():
		enemy_card_status.text = "Invalid location."
		push_warning("Admin: invalid enemy location")
		return
	var is_general: bool = false
	var encounter: EncounterDeckList = game.game_data.encounter_deck_list
	if encounter and encounter.general_deck:
		for general_card: CardData in encounter.general_deck.deck_cards:
			if general_card and general_card.cardName.to_lower() == card_name.to_lower():
				is_general = true
				break
	var lieutenant: LieutenantData = game.game_data.lieutenant_datas[location_index]
	var origin: GameZone.e = GameZone.e.HAND_COMMANDER if is_general else lieutenant.hand_zone
	var card: CardData = game.runtime.createCardData(template, origin, false)
	if not card:
		enemy_card_status.text = "Could not create enemy card."
		push_warning("Admin: could not create enemy card " + card_name)
		return
	if not is_general:
		card.lieutenant_role = lieutenant.role
	enemy_card_status.text = ""
	play_enemy_button.disabled = true
	hide()
	var played: bool = await game.runtime.casting.play_admin(
		card, GameZone.combat_zone_for(location_index, false), is_general)
	if not is_instance_valid(game):
		return
	if not played:
		if card.current_zone == origin:
			game.runtime.unregister_card_abilities(card)
			if game.game_data.destroy_card(card):
				game.runtime.presentation.destroy_card(card)
			else:
				push_error("Admin: could not clean up failed enemy card " + card_name)
		enemy_card_status.text = "Could not play enemy card: " + card_name
	play_enemy_button.disabled = false
	show()

func _on_close_pressed():
	"""Close the admin console"""
	hide()
