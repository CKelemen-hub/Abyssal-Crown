class_name BurstEffect
extends MeshInstance3D
## An expanding glow that fades out. BurstEffect.ring() makes a shockwave along
## the floor; BurstEffect.ball() makes an impact flash.


static func ring(parent: Node, center: Vector3, radius: float, color: Color, duration: float = 0.4) -> void:
	var torus := TorusMesh.new()
	torus.inner_radius = 0.85
	torus.outer_radius = 1.0
	torus.rings = 64
	var fx := _create(parent, torus, color, Vector3(center.x, 0.12, center.z))
	fx.scale = Vector3(0.2, 0.2, 0.2)
	_animate(fx, Vector3(radius, 0.2, radius), duration)


static func ball(parent: Node, center: Vector3, radius: float, color: Color, duration: float = 0.2) -> void:
	var sphere := SphereMesh.new()
	sphere.radius = 1.0
	sphere.height = 2.0
	var fx := _create(parent, sphere, color, center)
	fx.scale = Vector3.ONE * radius * 0.3
	_animate(fx, Vector3.ONE * radius, duration)


static func _create(parent: Node, mesh: Mesh, color: Color, pos: Vector3) -> BurstEffect:
	var fx := BurstEffect.new()
	fx.mesh = mesh
	fx.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	fx.material_override = Glow.material(color, 2.0, 0.9)
	parent.add_child(fx)
	fx.global_position = pos
	return fx


static func _animate(fx: BurstEffect, end_scale: Vector3, duration: float) -> void:
	var mat := fx.material_override as StandardMaterial3D
	var tween := fx.create_tween().set_parallel(true)
	tween.tween_property(fx, "scale", end_scale, duration).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	tween.tween_property(mat, "albedo_color:a", 0.0, duration).set_ease(Tween.EASE_IN)
	tween.chain().tween_callback(fx.queue_free)
