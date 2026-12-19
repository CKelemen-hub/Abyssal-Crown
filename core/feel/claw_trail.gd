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
	var band_width := clampf(reach * 0.14, 0.18, 0.4)
	var gap := band_width * 1.3
	for i in claws:
		var offset := (i - (claws - 1) * 0.5) * gap
		var points := PackedVector3Array()
		var sides := PackedVector3Array()
		var count := 16
		for k in count + 1:
			var t := float(k) / count
			if straight:
				# Slightly hooked, like a raking claw.
				var z := -lerpf(reach * 0.2, reach, t)
				points.append(Vector3(offset + sin(t * PI) * 0.06 * reach, 0.0, z))
				sides.append(Vector3.RIGHT)
			else:
				var half := deg_to_rad(arc_degrees) * 0.5
				var a := lerpf(-half, half, t)
				var r := reach * 0.72 + offset
				var d := Vector3(-sin(a), 0.0, -cos(a))
				points.append(d * r)
				sides.append(d)
		var mat := FxKit.shader_material(SHADER, {
			"color": color,
			"core_color": core,
			"energy": 2.4,
			"core_energy": 2.6,
			"taper": 1.0,
			"reveal": 0.0,
			"rows": 2.0,
			"streak_length": 1.2,
			"scroll": 3.0,
			"gaps": 0.32,
			"seed": randf() * 10.0,
		})
		FxKit.mesh_node(fx, FxKit.ribbon(points, sides, band_width * (1.0 if i == floori(claws * 0.5) else 0.8)), mat)
		fx._materials.append(mat)

	if sparks.a > 0.0:
		var dir := FxKit.flat(facing)
		var tip := origin + Vector3.UP * height + dir * reach * 0.8
		var s := FxKit.Burst.new()
		s.amount = 18
		s.lifetime = 0.38
		s.color = FxKit.hdr(sparks, 3.2)
		s.end_color = Color(color.r, color.g, color.b, 0.0)
		s.size = 0.075
		s.radius = reach * 0.35
		s.direction = dir
		s.spread = 75.0
		s.speed_min = 2.2
		s.speed_max = 6.5
		s.damping = 4.5
		FxKit.burst(parent, tip, s)
		# Kicked-up floor dust & pebbles (from storm_lmb.mp4).
		var dust := FxKit.Burst.new()
		dust.amount = 10
		dust.lifetime = 0.42
		dust.additive = false
		dust.color = Color(0.55, 0.62, 0.68, 0.55)
		dust.end_color = Color(0.55, 0.62, 0.68, 0.0)
		dust.size = 0.32
		dust.size_end = 0.6
		dust.radius = reach * 0.25
		dust.direction = (dir + Vector3.UP * 0.35).normalized()
		dust.spread = 50.0
		dust.speed_min = 1.2
		dust.speed_max = 3.2
		dust.gravity = Vector3(0.0, -2.5, 0.0)
		FxKit.burst(parent, origin + dir * reach * 0.55 + Vector3.UP * 0.15, dust)
		# Short forks along the strike path.
		var basis := Basis(Vector3.UP, FxKit.yaw(dir))
		for i in 4:
			var t := randf_range(-0.5, 0.5)
			var along := Vector3(0.0, 0.0, -reach * randf_range(0.45, 0.95)) if straight else Vector3(-sin(t * deg_to_rad(arc_degrees)), 0.0, -cos(t * deg_to_rad(arc_degrees))) * reach * 0.78
			var a := origin + Vector3.UP * height + basis * along
			var b := a + Vector3(randf_range(-0.55, 0.55), randf_range(-0.22, 0.22), randf_range(-0.55, 0.55))
			LightningArc.spawn(parent, a, b, sparks, 0.16, 0.05, 0.18)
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
