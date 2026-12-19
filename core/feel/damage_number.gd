class_name DamageNumber
extends Label3D
## A damage number that pops up, floats and fades. Use DamageNumber.spawn().


static func spawn(parent: Node, world_position: Vector3, amount: float, color: Color = Color.WHITE, big: bool = false) -> void:
	var label := DamageNumber.new()
	label.text = str(roundi(amount))
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.no_depth_test = true
	label.font_size = 110 if big else 72
	label.outline_size = 18
	label.modulate = color
	label.outline_modulate = Color(0.0, 0.0, 0.0, 0.85)
	label.pixel_size = 0.006
	parent.add_child(label)
	var jitter := Vector3(randf_range(-0.35, 0.35), 0.0, randf_range(-0.2, 0.2))
	label.global_position = world_position + jitter
	var rise_to := label.position + Vector3(0.0, 1.0, 0.0)
	var tween := label.create_tween()
	tween.tween_property(label, "position", rise_to, 0.6).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tween.parallel().tween_property(label, "modulate:a", 0.0, 0.25).set_delay(0.35)
	tween.tween_callback(label.queue_free)
