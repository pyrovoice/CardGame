extends Node3D
class_name LocationFill

@onready var control: FlexibleProgressBar = $Sprite3D/SubViewport/Control

@export var isPlayer = true

func setup_life_bar(life: SignalInt, maximum: int) -> void:
	"""Bind remaining location life; the display alone floors overkill at zero."""
	if !isPlayer:
		control.material.set_shader_parameter("fluid_shadow_color", Color(2.613, 0.0, 0.15))
	life.value_changed.connect(setCurrentValue)
	# Set initial values
	setMaximum(maximum)
	setCurrentValue(life.value)
	
func setMaximum(new_value: int, _old_value: int = 0) -> void:
	"""Update maximum value (called by SignalInt.value_changed)"""
	if control:
		control.set_max_value(new_value)
		control.material.set_shader_parameter("segment_count", new_value)

func setCurrentValue(new_value: int, _old_value: int = 0) -> void:
	"""Update current value (called by SignalInt.value_changed)"""
	if control:
		control.set_bar_value(maxi(0, new_value))
