class_name ThunderCone
extends Node3D
## A crisp shockwave cone blasting forward from a point (a palm strike):
## rings racing out to a bright mouth, lightning forks inside it and a spray
## of sparks. ThunderCone.spawn(parent, origin, facing, length, half_angle, colour)

const SHADER := preload("res://core/feel/shaders/shock_cone.gdshader")

var _material: ShaderMaterial
var _cone: MeshInstance3D
var _age := 0.0
var _duration := 0.3


## origin: the attacker's feet. facing: blast direction. length: reach in metres.
## half_angle_degrees: half the cone's opening. color: the cone; core: rings and
## mouth. lightning: fork and spark colour (alpha 0 = none).
static func spawn(parent: Node, origin: Vector3, facing: Vector3, length: float, half_angle_degrees: float,
		color: Color, core: Color, lightning: Color = Color(0.0, 0.0, 0.0, 0.0), duration: float = 0.3,
		height: float = 1.0) -> ThunderCone:
	var fx := ThunderCone.new()
	fx._duration = maxf(duration, 0.1)
	parent.add_child(fx)
	var dir := FxKit.flat(facing)
	var apex := origin + Vector3.UP * height + dir * 0.3
	fx.global_position = apex
	fx.rotation.y = FxKit.yaw(dir)
	var mouth := length * tan(deg_to_rad(clampf(half_angle_degrees, 5.0, 75.0)))
	fx._material = FxKit.shader_material(SHADER, {"color": color, "core_color": core})
	# The funnel is built along +Y; tip it forward so +Y points down -Z.
	fx._cone = FxKit.mesh_node(fx, FxKit.funnel(0.08, mouth, length, 28, 6), fx._material)
	fx._cone.rotation.x = -PI * 0.5
	FxKit.flash_light(parent, apex + dir * length * 0.4, color, 3.0, length + 2.0, fx._duration)

	if lightning.a > 0.0:
		var side := dir.cross(Vector3.UP)
		for i in 3:
			var end := apex + dir * length * randf_range(0.7, 1.0) + side * randf_range(-mouth, mouth) * 0.8 + Vector3.UP * randf_range(-0.4, 0.4) * mouth
			LightningArc.spawn(parent, apex, end, lightning, 0.12, 0.05, 0.25)
		var s := FxKit.Burst.new()
		s.amount = 16
		s.lifetime = 0.35
		s.color = FxKit.hdr(lightning, 3.0)
		s.end_color = Color(lightning.r, lightning.g, lightning.b, 0.0)
		s.size = 0.06
		s.radius = 0.2
		s.direction = dir
		s.spread = half_angle_degrees
		s.speed_min = 4.0
		s.speed_max = 9.0
		s.damping = 6.0
		s.gravity = Vector3.ZERO
		FxKit.burst(parent, apex, s)
	return fx


func _process(delta: float) -> void:
	_age += delta
	var t := clampf(_age / _duration, 0.0, 1.0)
	_material.set_shader_parameter("progress", ease(t, 0.5))
	_material.set_shader_parameter("fade", 1.0 - clampf((t - 0.5) / 0.5, 0.0, 1.0))
	var s := lerpf(0.55, 1.0, ease(t, 0.3))
	_cone.scale = Vector3(s, lerpf(0.4, 1.0, ease(t, 0.3)), s)
	if t >= 1.0:
		queue_free()
