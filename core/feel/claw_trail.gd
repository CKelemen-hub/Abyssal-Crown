class_name ClawTrail
extends Node3D
## Claw-mark trails of translucent wind: a few parallel streaks that rake
## along a strike (straight for a thrust, curved for a sweep), crackling with
## electric sparks. ClawTrail.spawn(parent, origin, facing, reach, arc, colour)

const SHADER := preload("res://core/feel/shaders/wind_streak.gdshader")
const SWEEP_SHARE := 0.35

var _materials: Array[ShaderMaterial] = []
var _age := 0.0
var _duration := 0.3


## origin: the attacker's feet. facing: the strike direction. reach: how far
## it goes. arc_degrees: below 30 makes straight thrust marks (a jab), above
## makes curved sweep marks (a kick). color: the wind; core: the brightest
## streaks. sparks: electric spark colour (alpha 0 = none).
static func spawn(parent: Node, origin: Vector3, facing: Vector3, reach: float, arc_degrees: float,
		color: Color, core: Color, sparks: Color = Color(0.0, 0.0, 0.0, 0.0), duration: float = 0.3,
		claws: int = 3, mirror: bool = false, height: float = 1.0) -> ClawTrail:
	var fx := ClawTrail.new()
	fx._duration = maxf(duration, 0.08)
	parent.add_child(fx)
	fx.global_position = origin + Vector3.UP * height
	fx.rotation.y = FxKit.yaw(facing)
	if mirror:
		fx.scale.x = -1.0
	var straight := arc_degrees < 30.0
	var band_width := clampf(reach * 0.13, 0.16, 0.36)
	var gap := band_width * 1.42
	var center_idx := (claws - 1) * 0.5
	for i in claws:
		var rel := i - center_idx
		var dist_from_center := absf(rel) / maxf(center_idx, 1.0)
		var offset := rel * gap
		# Center talon reaches furthest; outer talons curve inward slightly like a dragon claw rake (storm_lmb.mp4 / VX-2b).
		var claw_reach := reach * lerpf(1.06, 0.86, dist_from_center)
		var y_fan := (1.0 - dist_from_center) * 0.12 - 0.04
		var points := PackedVector3Array()
		var sides := PackedVector3Array()
		var count := 18
		for k in count + 1:
			var t := float(k) / count
			if straight:
				var z := -lerpf(claw_reach * 0.16, claw_reach, t)
				# Pronounced dragon-talon hook curving inward at the tip.
				var hook := sin(t * PI) * 0.09 * claw_reach - pow(t, 2.2) * rel * 0.09
				var y_arc := y_fan + sin(t * PI) * 0.1 - t * 0.14
				points.append(Vector3(offset + hook, y_arc, z))
				sides.append(Vector3.RIGHT)
			else:
				var half := deg_to_rad(arc_degrees) * 0.5
				var a := lerpf(-half, half, t)
				var pinch := 1.0 - pow(t, 2.5) * 0.22
				var r := claw_reach * 0.74 + offset * pinch
				var d := Vector3(-sin(a), 0.0, -cos(a))
				points.append(d * r + Vector3.UP * (y_fan + sin(t * PI) * 0.08))
				sides.append(d)
		var mat := FxKit.shader_material(SHADER, {
			"color": color,
			"core_color": core,
			"energy": 2.35,
			"core_energy": 2.9,
			"taper": 1.0,
			"reveal": 0.0,
			"rows": 2.0,
			"streak_length": 1.35,
			"scroll": 3.8,
			"gaps": 0.26,
			"seed": randf() * 10.0,
		})
		FxKit.mesh_node(fx, FxKit.ribbon(points, sides, band_width * lerpf(1.12, 0.76, dist_from_center)), mat)
		fx._materials.append(mat)

	var dir := FxKit.flat(facing)
	var tip := origin + Vector3.UP * height + dir * reach * 0.85

	if sparks.a > 0.0:
		var s := FxKit.Burst.new()
		s.amount = 22
		s.lifetime = 0.42
		s.color = FxKit.hdr(sparks, 3.0)
		s.end_color = Color(color.r, color.g, color.b, 0.0)
		s.size = 0.078
		s.radius = reach * 0.38
		s.direction = dir
		s.spread = 70.0
		s.speed_min = 2.4
		s.speed_max = 7.0
		s.damping = 4.2
		FxKit.burst(parent, tip, s)
		# Kicked-up floor dust & pebbles (from storm_lmb.mp4).
		var dust := FxKit.Burst.new()
		dust.amount = 12
		dust.lifetime = 0.45
		dust.additive = false
		dust.color = Color(0.52, 0.62, 0.7, 0.52)
		dust.end_color = Color(0.52, 0.62, 0.7, 0.0)
		dust.size = 0.3
		dust.size_end = 0.62
		dust.radius = reach * 0.28
		dust.direction = (dir + Vector3.UP * 0.35).normalized()
		dust.spread = 52.0
		dust.speed_min = 1.4
		dust.speed_max = 3.5
		dust.gravity = Vector3(0.0, -2.5, 0.0)
		FxKit.burst(parent, origin + dir * reach * 0.55 + Vector3.UP * 0.15, dust)
		# Electric forks crackling across the claw rake.
		var basis := Basis(Vector3.UP, FxKit.yaw(dir))
		for i in 5:
			var t := randf_range(-0.5, 0.5)
			var along := Vector3(randf_range(-0.25, 0.25), 0.0, -reach * randf_range(0.4, 0.98)) if straight else Vector3(-sin(t * deg_to_rad(arc_degrees)), 0.0, -cos(t * deg_to_rad(arc_degrees))) * reach * 0.78
			var a := origin + Vector3.UP * height + basis * along
			var b := a + Vector3(randf_range(-0.6, 0.6), randf_range(-0.24, 0.24), randf_range(-0.6, 0.6))
			LightningArc.spawn(parent, a, b, sparks, 0.16, 0.055, 0.18)
	return fx


func _process(delta: float) -> void:
	_age += delta
	var t := _age / _duration
	for i in _materials.size():
		var ti := clampf((t - i * 0.06) / SWEEP_SHARE, 0.0, 1.0)
		_materials[i].set_shader_parameter("reveal", ease(ti, 0.4))
		_materials[i].set_shader_parameter("fade", 1.0 - clampf((t - SWEEP_SHARE) / (1.0 - SWEEP_SHARE), 0.0, 1.0))
	if t >= 1.0:
		queue_free()
