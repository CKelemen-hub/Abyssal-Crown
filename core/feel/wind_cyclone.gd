class_name WindCyclone
extends Node3D
## Wind spirals. WindCyclone.wrap() winds a tight spiral around a moving
## character; WindCyclone.trail() lays a twisting spiral along a path (a
## dash); WindCyclone.spawn() leaves a small spinning cyclone on the floor.

const SHADER := preload("res://core/feel/shaders/wind_streak.gdshader")
const SWIRL_SHADER := preload("res://core/feel/shaders/floor_swirl.gdshader")
const VEFECTS_WIND_PATH := "res://Vefects/Wind VFX/VFX/Particles/VFX_Wind_Flows_02_Fast.tscn"
const FADE_IN := 0.08

var _materials: Array[ShaderMaterial] = []
var _spinners: Array[Node3D] = []
var _spin_speeds: Array[float] = []
var _age := 0.0
var _duration := 0.3
var _fade_out := 0.12
var _grow := false
var _reveal_time := 0.0


## A tight spiral wrapped around `target`, following it. radius and height of
## the spiral in metres.
static func wrap(target: Node3D, radius: float, height: float, color: Color, core: Color, duration: float = 0.3) -> WindCyclone:
	var fx := WindCyclone.new()
	fx._duration = maxf(duration, 0.1)
	target.add_child(fx)
	var spinner := Node3D.new()
	fx.add_child(spinner)
	for strand in 2:
		var points := PackedVector3Array()
		var sides := PackedVector3Array()
		var count := 36
		for k in count + 1:
			var t := float(k) / count
			var a := t * TAU * 2.2 + PI * strand
			var r := radius * lerpf(1.0, 0.75, t)
			points.append(Vector3(cos(a) * r, lerpf(0.15, height, t), sin(a) * r))
			sides.append(Vector3.UP)
		fx._add_ribbon(spinner, points, sides, 0.3, color, core, 1.0)
	fx._spinners.append(spinner)
	fx._spin_speeds.append(-14.0)
	return fx


## A twisting double spiral along a straight path, revealed from `from` to
## `to` over `travel_time` (the dash), then fading.
static func trail(parent: Node, from: Vector3, to: Vector3, radius: float, color: Color, core: Color,
		travel_time: float = 0.2, duration: float = 0.45, height: float = 0.9,
		lightning: Color = Color(0.0, 0.0, 0.0, 0.0)) -> WindCyclone:
	var fx := WindCyclone.new()
	fx._duration = maxf(duration, travel_time + 0.1)
	fx._reveal_time = maxf(travel_time, 0.01)
	fx._fade_out = fx._duration - travel_time
	parent.add_child(fx)
	fx.global_position = from + Vector3.UP * height
	var flat_dir := FxKit.flat(to - from)
	fx.rotation.y = FxKit.yaw(flat_dir)
	var length := Vector2(to.x - from.x, to.z - from.z).length()
	var turns := maxf(length / 2.2, 1.0)
	for strand in 2:
		var points := PackedVector3Array()
		var sides := PackedVector3Array()
		var count := 48
		for k in count + 1:
			var t := float(k) / count
			var a := t * TAU * turns + PI * strand
			# Tight at the start, a little wider where he is now.
			var r := radius * lerpf(0.6, 1.0, t)
			points.append(Vector3(cos(a) * r, sin(a) * r * 0.6, -t * length))
		for k in count + 1:
			var tangent := points[mini(k + 1, count)] - points[maxi(k - 1, 0)]
			var radial := Vector3(points[k].x, points[k].y, 0.0).normalized()
			sides.append(radial.cross(tangent).normalized())
		fx._add_ribbon(fx, points, sides, 0.22, color, core, 0.0)
	if lightning.a > 0.0:
		LightningArc.spawn(parent, from + Vector3.UP * height, to + Vector3.UP * height, lightning, travel_time + 0.14, 0.07, 0.34)
		LightningArc.spawn(parent, from + Vector3.UP * (height * 0.55), to + Vector3.UP * (height * 1.2), core.lerp(color, 0.4), travel_time + 0.1, 0.05, 0.26)
		var sparks := FxKit.Burst.new()
		sparks.amount = 16
		sparks.lifetime = 0.38
		sparks.color = FxKit.hdr(lightning, 2.8)
		sparks.end_color = Color(color.r, color.g, color.b, 0.0)
		sparks.size = 0.07
		sparks.radius = radius * 0.5
		sparks.direction = flat_dir
		sparks.spread = 45.0
		sparks.speed_min = 2.5
		sparks.speed_max = 6.5
		sparks.damping = 4.0
		FxKit.burst(parent, from.lerp(to, 0.5) + Vector3.UP * height, sparks)
	return fx


## A small spinning cyclone on the floor at `position`: two twisting funnels
## and a swirl on the ground. radius: its reach in metres.
static func spawn(parent: Node, position: Vector3, radius: float, height: float, color: Color, core: Color,
		duration: float = 1.0, lightning: Color = Color(0.0, 0.0, 0.0, 0.0)) -> WindCyclone:
	var fx := WindCyclone.new()
	fx._duration = maxf(duration, 0.3)
	fx._fade_out = minf(0.3, fx._duration * 0.4)
	fx._grow = true
	parent.add_child(fx)
	fx.global_position = position + Vector3.UP * FxKit.FLOOR_LIFT
	for i in 2:
		var spinner := Node3D.new()
		fx.add_child(spinner)
		var mat := FxKit.shader_material(SHADER, {
			"color": color,
			"core_color": core,
			"energy": 1.3 - i * 0.4,
			"core_energy": 1.8,
			"slant": 1.2 + i * 0.5,
			"rows": 5.0,
			"streak_length": 1.5,
			"scroll": 1.2 + i * 0.8,
			"fade_low": 0.15,
			"fade_high": 0.4,
			"fresnel": 0.2,
			"gaps": 0.5,
			"seed": randf() * 10.0,
		})
		var r := radius * (0.9 - i * 0.25)
		FxKit.mesh_node(spinner, FxKit.funnel(r * 0.3, r, height * (1.0 - i * 0.2), 28, 6, 1.5), mat)
		fx._materials.append(mat)
		fx._spinners.append(spinner)
		fx._spin_speeds.append(-7.0 - i * 4.0)
	var swirl := FxKit.shader_material(SWIRL_SHADER, {"color": color, "core_color": core, "energy": 1.4, "seed": randf()})
	FxKit.mesh_node(fx, FxKit.floor_quad(radius * 2.6), swirl)
	fx._materials.append(swirl)
	var wind_xz := maxf(radius * 0.014, 0.025)
	var wind_y := maxf(height * 0.04, 0.06)
	_spawn_vefects(fx, VEFECTS_WIND_PATH, Vector3(0.0, 0.15, 0.0), Vector3(wind_xz, wind_y, wind_xz))
	var s := FxKit.Burst.new()
	s.amount = 16
	s.lifetime = fx._duration
	s.explosiveness = 0.3
	s.color = FxKit.hdr(core, 2.0)
	s.end_color = Color(color.r, color.g, color.b, 0.0)
	s.size = 0.07
	s.shape = 1
	s.radius = radius * 0.6
	s.direction = Vector3.UP
	s.spread = 10.0
	s.speed_min = 1.0
	s.speed_max = 2.5
	s.orbit = 0.8
	s.gravity = Vector3.ZERO
	s.damping = 0.5
	FxKit.burst(parent, fx.global_position, s)
	if lightning.a > 0.0:
		for i in 2:
			var a := randf() * TAU
			var p0 := position + Vector3(cos(a) * radius * 0.5, 0.2, sin(a) * radius * 0.5)
			var p1 := position + Vector3(cos(a + 1.8) * radius * 0.7, height * 0.85, sin(a + 1.8) * radius * 0.7)
			LightningArc.spawn(parent, p0, p1, lightning, 0.18, 0.055, 0.25)
	return fx


func _add_ribbon(holder: Node3D, points: PackedVector3Array, sides: PackedVector3Array, width: float, color: Color, core: Color, taper: float) -> void:
	var mat := FxKit.shader_material(SHADER, {
		"color": color,
		"core_color": core,
		"energy": 2.0,
		"core_energy": 2.2,
		"taper": taper,
		"rows": 2.0,
		"streak_length": 3.0,
		"scroll": 4.0,
		"fade_low": 0.4,
		"fade_high": 0.4,
		"gaps": 0.3,
		"reveal": 0.0 if _reveal_time > 0.0 else 1.0,
		"seed": randf() * 10.0,
	})
	FxKit.mesh_node(holder, FxKit.ribbon(points, sides, width), mat)
	_materials.append(mat)


func _process(delta: float) -> void:
	_age += delta
	for i in _spinners.size():
		_spinners[i].rotation.y += _spin_speeds[i] * delta
	var fade := clampf(_age / FADE_IN, 0.0, 1.0) * (1.0 - clampf((_age - (_duration - _fade_out)) / _fade_out, 0.0, 1.0))
	if _reveal_time > 0.0:
		fade = 1.0 - clampf((_age - _reveal_time) / _fade_out, 0.0, 1.0)
	for mat in _materials:
		mat.set_shader_parameter("fade", fade)
		if _reveal_time > 0.0:
			mat.set_shader_parameter("reveal", clampf(_age / _reveal_time, 0.0, 1.0))
	if _grow:
		var g := ease(clampf(_age / 0.15, 0.0, 1.0), 0.4)
		scale = Vector3(lerpf(0.3, 1.0, g), lerpf(0.5, 1.0, g), lerpf(0.3, 1.0, g))
	if _age >= _duration:
		queue_free()


static func _spawn_vefects(parent_node: Node3D, path: String, local_pos: Vector3, scale_v: Vector3) -> Node3D:
	if parent_node == null or not ResourceLoader.exists(path):
		return null
	var scene: PackedScene = load(path)
	if scene == null:
		return null
	var inst := scene.instantiate()
	if not (inst is Node3D):
		inst.queue_free()
		return null
	var vfx := inst as Node3D
	vfx.position = local_pos
	vfx.scale = scale_v
	parent_node.add_child(vfx)
	_activate_vefects_particles(vfx)
	return vfx


static func _activate_vefects_particles(node: Node) -> void:
	if node is GPUParticles3D:
		var p := node as GPUParticles3D
		if p.visible:
			if p.one_shot:
				p.restart()
			p.emitting = true
	for child in node.get_children():
		_activate_vefects_particles(child)
