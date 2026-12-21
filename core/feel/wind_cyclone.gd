class_name WindCyclone
extends Node3D
## High-quality reusable Storm Wind effects (Image 1 look):
##   - `WindCyclone.wrap()`  — thick silky turquoise-white wind shroud hugging a dashing character.
##   - `WindCyclone.trail()` — braided thick turquoise/cobalt/white double-helix wind streams
##                             + speed slipstreams + electric blue-white lightning arcs along a dash.
##   - `WindCyclone.spawn()` — lush swirling turquoise cyclone + subtle sandy-dust skirt on the floor.

const WIND_SHADER := preload("res://core/feel/shaders/storm_wind_ribbon.gdshader")
const SWIRL_SHADER := preload("res://core/feel/shaders/floor_swirl.gdshader")
const FADE_IN := 0.06

const DEEP_BLUE := Color(0.05, 0.34, 0.96, 1.0)
const TURQUOISE := Color(0.06, 0.88, 0.84, 1.0)
const ICY_WHITE := Color(0.92, 1.0, 1.0, 1.0)
const DUST_WARM := Color(0.56, 0.47, 0.35, 1.0)

var _materials: Array[ShaderMaterial] = []
var _spinners: Array[Node3D] = []
var _spin_speeds: Array[float] = []
var _age := 0.0
var _duration := 0.35
var _fade_out := 0.14
var _grow := false
var _reveal_time := 0.0


## Thick silky wind shroud wrapped around `target` while dashing.
static func wrap(target: Node3D, radius: float, height: float, color: Color, core: Color, duration: float = 0.3) -> WindCyclone:
	var fx := WindCyclone.new()
	fx._duration = maxf(duration, 0.12)
	target.add_child(fx)
	var spinner := Node3D.new()
	fx.add_child(spinner)
	for strand in 3:
		var points := PackedVector3Array()
		var sides := PackedVector3Array()
		var count := 36
		for k in count + 1:
			var t := float(k) / count
			var a := t * TAU * 1.8 + TAU * float(strand) / 3.0
			var r := radius * lerpf(1.12, 0.72, t)
			points.append(Vector3(cos(a) * r, lerpf(0.18, height, t), sin(a) * r))
			sides.append(Vector3.UP)
		fx._add_wind_ribbon(spinner, points, sides, 0.52, DEEP_BLUE, color.lerp(TURQUOISE, 0.6), core, 1.0, 0.86, 0.45)
	fx._spinners.append(spinner)
	fx._spin_speeds.append(-13.5)
	return fx


## Image 1 dash trail: braided thick turquoise & cobalt-blue wind ribbons + outer slipstreams
## + crackling electric blue-white lightning arcs sweeping from `from` to `to`.
static func trail(parent: Node, from: Vector3, to: Vector3, radius: float, color: Color, core: Color,
		travel_time: float = 0.2, duration: float = 0.52, height: float = 0.9,
		lightning: Color = Color(0.0, 0.0, 0.0, 0.0)) -> WindCyclone:
	var fx := WindCyclone.new()
	fx._duration = maxf(duration, travel_time + 0.16)
	fx._reveal_time = maxf(travel_time, 0.01)
	fx._fade_out = fx._duration - travel_time
	parent.add_child(fx)
	fx.global_position = from + Vector3.UP * height
	var flat_dir := FxKit.flat(to - from)
	fx.rotation.y = FxKit.yaw(flat_dir)
	var length := Vector2(to.x - from.x, to.z - from.z).length()
	var turns := maxf(length / 3.1, 1.05)
	var primary := color.lerp(TURQUOISE, 0.65)

	# 1. Two thick intertwining helical primary wind ribbons (the signature braided wind in Image 1)
	for strand in 2:
		var points := PackedVector3Array()
		var sides := PackedVector3Array()
		var count := 52
		for k in count + 1:
			var t := float(k) / count
			var a := t * TAU * turns + PI * float(strand)
			var r := radius * lerpf(0.52, 1.05, sin(t * PI * 0.75))
			points.append(Vector3(cos(a) * r, sin(a) * r * 0.55, -t * length))
		for k in count + 1:
			var tangent := points[mini(k + 1, count)] - points[maxi(k - 1, 0)]
			var radial := Vector3(points[k].x, points[k].y, 0.0).normalized()
			if radial.length_squared() < 0.001:
				radial = Vector3.UP
			sides.append(radial.cross(tangent).normalized())
		fx._add_wind_ribbon(fx, points, sides, 0.68, DEEP_BLUE, primary, core, 0.0, 0.92, 0.65)

	# 2. Two sleek high-speed outer horizontal slipstream ribbons framing the dash body
	for side_i: float in [-1.0, 1.0]:
		var spts := PackedVector3Array()
		var ssides := PackedVector3Array()
		var count := 32
		for k in count + 1:
			var t := float(k) / count
			var x := side_i * radius * lerpf(0.75, 1.15, t) + sin(t * PI * 2.0) * 0.14
			var y := lerpf(0.28, -0.10, t) * side_i
			spts.append(Vector3(x, y, -t * length))
			ssides.append(Vector3.UP)
		fx._add_wind_ribbon(fx, spts, ssides, 0.40, DEEP_BLUE, primary, ICY_WHITE, 0.0, 0.72, 0.30)

	# 3. Crisp electric blue-white lightning arcs & forward wind motes
	if lightning.a > 0.0:
		LightningArc.spawn(parent, from + Vector3.UP * height, to + Vector3.UP * height, lightning, travel_time + 0.16, 0.075, 0.34)
		LightningArc.spawn(parent, from + Vector3.UP * (height * 0.58), to + Vector3.UP * (height * 1.18), core.lerp(primary, 0.35), travel_time + 0.12, 0.055, 0.26)
		var sparks := FxKit.Burst.new()
		sparks.amount = 20
		sparks.lifetime = 0.42
		sparks.color = FxKit.hdr(lightning, 2.8)
		sparks.end_color = Color(primary.r, primary.g, primary.b, 0.0)
		sparks.size = 0.075
		sparks.radius = radius * 0.6
		sparks.direction = flat_dir
		sparks.spread = 42.0
		sparks.speed_min = 2.8
		sparks.speed_max = 7.2
		sparks.damping = 3.8
		FxKit.burst(parent, from.lerp(to, 0.55) + Vector3.UP * height, sparks)
	return fx


## Image 1 launch cyclone: lush layered turquoise swirling wind spirals + subtle sandy dust skirt
## left behind at the dash origin.
static func spawn(parent: Node, position: Vector3, radius: float, height: float, color: Color, core: Color,
		duration: float = 1.0, lightning: Color = Color(0.0, 0.0, 0.0, 0.0)) -> WindCyclone:
	var fx := WindCyclone.new()
	fx._duration = maxf(duration, 0.35)
	fx._fade_out = minf(0.32, fx._duration * 0.42)
	fx._grow = true
	parent.add_child(fx)
	fx.global_position = position + Vector3.UP * FxKit.FLOOR_LIFT
	var primary := color.lerp(TURQUOISE, 0.65)

	# 1. Outer warm dusty-wind ground skirt (subtle earthy swirl from Image 1)
	var dust_spin := Node3D.new()
	dust_spin.position.y = 0.10
	dust_spin.rotation_degrees.x = -90.0
	fx.add_child(dust_spin)
	for i in 2:
		var dmesh := VoidVortex._build_spiral_ribbon(
			radius * 0.72, radius * 1.38,
			float(i) * PI, float(i) * PI + TAU * 0.78,
			0.55, 0.08, 28, 0.2 * float(i), 0.0
		)
		var dmat := fx._make_wind_mat(Color(0.32, 0.27, 0.20), DUST_WARM, Color(0.76, 0.70, 0.58), 1.0, 0.52, 0.0, 0.85)
		FxKit.mesh_node(dust_spin, dmesh, dmat)
	fx._spinners.append(dust_spin)
	fx._spin_speeds.append(-4.2)

	# 2. Layered thick turquoise-cyan & icy-white swirling cyclone ribbons
	for i in 3:
		var spinner := Node3D.new()
		spinner.position.y = 0.14 + float(i) * (height * 0.18)
		spinner.rotation_degrees = Vector3(-86.0 + float(i % 2) * 8.0, float(i) * 120.0, 0.0)
		fx.add_child(spinner)
		var r_in := radius * (0.28 + float(i) * 0.16)
		var r_out := r_in + radius * (0.68 - float(i) * 0.10)
		var rmesh := VoidVortex._build_spiral_ribbon(
			r_in, r_out,
			0.0, TAU * 0.88,
			0.48 - float(i) * 0.06, 0.07, 32, 0.15 * float(i), 0.0
		)
		var rmat := fx._make_wind_mat(DEEP_BLUE, primary, core, 1.0, 0.86 - float(i) * 0.10, 0.50, 1.75)
		FxKit.mesh_node(spinner, rmesh, rmat)
		fx._spinners.append(spinner)
		fx._spin_speeds.append(-7.5 - float(i) * 2.2)

	# 3. Ground floor swirl glow
	var swirl := FxKit.shader_material(SWIRL_SHADER, {"color": primary, "core_color": core, "energy": 1.35, "arms": 6.0, "seed": randf()})
	FxKit.mesh_node(fx, FxKit.floor_quad(radius * 2.4), swirl)
	fx._materials.append(swirl)

	# 4. Orbiting wind sparks & crackling lightning
	var s := FxKit.Burst.new()
	s.amount = 18
	s.lifetime = fx._duration
	s.explosiveness = 0.28
	s.color = FxKit.hdr(core, 2.2)
	s.end_color = Color(primary.r, primary.g, primary.b, 0.0)
	s.size = 0.07
	s.shape = 1
	s.radius = radius * 0.72
	s.direction = Vector3.UP
	s.spread = 14.0
	s.speed_min = 1.0
	s.speed_max = 2.6
	s.orbit = 1.2
	s.gravity = Vector3.ZERO
	s.damping = 0.45
	FxKit.burst(parent, fx.global_position, s)

	if lightning.a > 0.0:
		for i in 2:
			var a := randf() * TAU
			var p0 := position + Vector3(cos(a) * radius * 0.55, 0.2, sin(a) * radius * 0.55)
			var p1 := position + Vector3(cos(a + 1.8) * radius * 0.75, height * 0.72, sin(a + 1.8) * radius * 0.75)
			LightningArc.spawn(parent, p0, p1, lightning, 0.20, 0.06, 0.26)
	return fx


func _add_wind_ribbon(holder: Node3D, points: PackedVector3Array, sides: PackedVector3Array, width: float,
		deep: Color, primary: Color, core: Color, reveal: float, opacity: float, bolt_str: float) -> void:
	var mat := _make_wind_mat(deep, primary, core, reveal, opacity, bolt_str, 1.75)
	FxKit.mesh_node(holder, FxKit.ribbon(points, sides, width), mat)


func _make_wind_mat(deep: Color, primary: Color, core: Color, reveal: float, opacity: float, bolt_str: float, energy: float) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = WIND_SHADER
	mat.set_shader_parameter("deep_color", deep)
	mat.set_shader_parameter("primary_color", primary)
	mat.set_shader_parameter("core_color", core)
	mat.set_shader_parameter("bolt_color", Color(0.75, 0.94, 1.0))
	mat.set_shader_parameter("energy", energy)
	mat.set_shader_parameter("scroll_speed", 4.6)
	mat.set_shader_parameter("reveal", reveal)
	mat.set_shader_parameter("fade", 1.0)
	mat.set_shader_parameter("opacity", opacity)
	mat.set_shader_parameter("lightning_strength", bolt_str)
	mat.set_shader_parameter("seed", randf() * 25.0)
	_materials.append(mat)
	return mat


func _process(delta: float) -> void:
	_age += delta
	for i in _spinners.size():
		_spinners[i].rotation.y += delta * _spin_speeds[i]
	var fade := 1.0 - clampf((_age - (_duration - _fade_out)) / maxf(_fade_out, 0.01), 0.0, 1.0)
	if _grow:
		var g := ease(clampf(_age / FADE_IN, 0.0, 1.0), 0.35)
		scale = Vector3(lerpf(0.35, 1.0, g), lerpf(0.25, 1.0, g), lerpf(0.35, 1.0, g))
		fade *= g
	var rev := 1.0 if _reveal_time <= 0.0 else ease(clampf(_age / _reveal_time, 0.0, 1.0), 0.45)
	for mat in _materials:
		mat.set_shader_parameter("fade", fade)
		if _reveal_time > 0.0:
			mat.set_shader_parameter("reveal", rev)
	if _age >= _duration:
		queue_free()
