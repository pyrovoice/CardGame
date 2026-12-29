extends Control
class_name GameUI

@onready var player_life_label: Label = $PlayerLife
@onready var player_shield_label: Label = $PlayerShield  
@onready var turn_label: Label = $Turn
@onready var player_point: Label = $PlayerPoint
@onready var opponent_gold: Label = $TextureRect2/OpponentGold
@onready var player_gold: Label = $TextureRect/PlayerGold

var game_data: GameData

func _ready():
	# Wait for game data to be set
	pass

func setup_game_data(data: GameData):
	"""Connect to GameData SignalInt signals"""
	game_data = data
	
	# Connect to SignalInt value_changed signals
	game_data.player_life.value_changed.connect(_on_player_life_changed)
	game_data.player_shield.value_changed.connect(_on_player_shield_changed)
	game_data.player_points.value_changed.connect(_on_player_points_changed)
	game_data.player_gold.value_changed.connect(_on_player_gold_changed)
	game_data.archetype_gold_changed.connect(_update_player_gold)
	game_data.current_turn.value_changed.connect(_on_turn_changed)
	for lieutenant in game_data.lieutenant_datas:
		lieutenant.gold.value_changed.connect(_on_opponent_gold_changed)
	# Initial UI update
	_update_all_ui()

func _update_all_ui():
	"""Update all UI elements with current game state"""
	if game_data:
		_on_player_life_changed(game_data.player_life.value, game_data.player_life.value)
		_on_player_shield_changed(game_data.player_shield.value, game_data.player_shield.value)
		_on_player_points_changed(game_data.player_points.value, game_data.player_points.value)
		_on_player_gold_changed(game_data.player_gold.value, game_data.player_gold.value)
		_on_turn_changed(game_data.current_turn.value, game_data.current_turn.value)
		_on_opponent_gold_changed(0.0, 0.0)

func _on_player_life_changed(new_value: float, _old_value: float):
	"""Update the Soulfire display"""
	if player_life_label:
		player_life_label.text = "Soulfire: " + str(int(new_value))

func _on_player_shield_changed(new_value: float, _old_value: float):
	"""Update player shield display"""
	if player_shield_label:
		player_shield_label.text = "Shield: " + str(int(new_value))

func _on_player_points_changed(new_value: float, old_value: float):
	"""Update player points display"""
	if player_point:
		player_point.text = str(int(new_value))
	print("Player Points: ", old_value, " -> ", new_value)

func _on_player_gold_changed(new_value: float, old_value: float):
	"""Update player gold display"""
	_update_player_gold()
	print("Player Gold: ", old_value, " -> ", new_value)

func _update_player_gold() -> void:
	if not player_gold or not game_data:
		return
	var text: String = str(game_data.player_gold.value)
	var balances: Dictionary = game_data.get_archetype_gold_balances()
	var keys: Array = balances.keys()
	keys.sort()
	var tooltip: String = "Gold: %d" % game_data.player_gold.value
	for archetype_id: String in keys:
		var amount: int = int(balances[archetype_id])
		text += "+%d" % amount
		tooltip += "\n%s only: %d" % [archetype_id.capitalize(), amount]
	player_gold.text = text
	player_gold.tooltip_text = tooltip if not keys.is_empty() else ""

func _on_opponent_gold_changed(_new_value: float, _old_value: float):
	"""Display the combined Lieutenant budgets"""
	if opponent_gold and game_data:
		var total: float = 0.0
		for lieutenant in game_data.lieutenant_datas:
			total += lieutenant.gold.value
		opponent_gold.text = str(int(total))

func _on_turn_changed(new_value: float, _old_value: float):
	"""Update turn display"""
	if turn_label:
		turn_label.text = "Turn: " + str(int(new_value))
