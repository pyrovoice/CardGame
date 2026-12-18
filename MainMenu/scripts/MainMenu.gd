extends Control
class_name MainMenu

@onready var play_game_button: Button = $VBoxContainer/PlayGameButton
@onready var card_album_button: Button = $VBoxContainer/CardAlbumButton
@onready var progression_button: Button = $VBoxContainer/ProgressionButton
@onready var test_button: Button = $TestButton
const RUN_START_VIEW = "uid://bc42aha2a06yq"

func _ready():
	# Connect button signals
	play_game_button.pressed.connect(_on_play_game_pressed)
	card_album_button.pressed.connect(_on_card_album_pressed)
	progression_button.pressed.connect(_on_progression_pressed)
	test_button.pressed.connect(_on_test_button_pressed)

func _on_play_game_pressed():
	get_tree().change_scene_to_file(RUN_START_VIEW)

func _on_card_album_pressed():
	get_tree().change_scene_to_file("res://CardAlbum/scenes/CardAlbum.tscn")

func _on_progression_pressed() -> void:
	var result: Error = get_tree().change_scene_to_file("res://MetaProgression/meta_tree_screen.tscn")
	if result != OK:
		push_error("MainMenu: could not open progression: %s" % error_string(result))

func _on_quit_pressed():
	get_tree().quit()

func _on_test_button_pressed():
	# Load game scene but with test mode enabled
	get_tree().change_scene_to_file("res://Test/TestGameRunner.tscn")
