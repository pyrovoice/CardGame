extends Node

## AnimationsManager - Centralized non-card animation system
## Card presentation is orchestrated by GameView and executed by CardAnimator.

func show_floating_text(scene_node: Node3D, text_position: Vector3, text: String, color: Color) -> Tween:
	"""Show floating text animation at the specified position"""
	# Create a Label3D for the floating text
	var floating_label = Label3D.new()
	floating_label.text = text
	floating_label.modulate = color
	floating_label.font_size = 48
	floating_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	
	# Add to scene
	scene_node.add_child(floating_label)
	floating_label.global_position = text_position + Vector3(0, 0.1, 0)  # Start slightly above the position
	
	# Create animation tween
	var tween = scene_node.create_tween()
	tween.set_parallel(true)  # Allow multiple properties to animate simultaneously
	
	# Animate upward movement and fade out
	var end_position = text_position + Vector3(0, 2, 0)  # Move up 2 units
	tween.tween_property(floating_label, "global_position", end_position, 2.0)
	tween.tween_property(floating_label, "modulate:a", 0.0, 2.0)  # Fade out alpha
	
	# Scale animation for emphasis
	floating_label.scale = Vector3.ZERO
	tween.tween_property(floating_label, "scale", Vector3.ONE, 0.3)
	
	tween.finished.connect(floating_label.queue_free)
	return tween
