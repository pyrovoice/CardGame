extends CardContainer
class_name Graveyard

@onready var card_count: Label3D = $CardCount

# Set the default visibility for graveyard
func _ready():
	is_hidden_for_owner = false
	is_hidden_for_opponent = false  # Graveyard is usually visible to both players

func set_card_count(count: int) -> void:
	card_count.text = str(count)
