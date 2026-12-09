extends Area3D
class_name ResolveFightButton

@onready var resolve_fight: Label3D = $ResolveFight

func set_state(is_started: bool, is_resolved: bool) -> void:
	if is_resolved:
		resolve_fight.text = "Done"
		resolve_fight.modulate = Color.GREEN
	elif is_started:
		resolve_fight.text = "Resolve"
		resolve_fight.modulate = Color.WHITE
	else:
		resolve_fight.text = "Fight"
		resolve_fight.modulate = Color.WHITE
