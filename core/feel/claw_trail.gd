class_name ClawTrail
extends Node3D
## Image 2 style Susanoo LMB Crescent Wind-Wing Slash:
## Built from the same high-quality thick painterly Storm Wind shader as Gale Step,
## sculpted into a lush crescent arc with cobalt-blue outer rim, silky turquoise-white
## wind layers, crackling electric lightning veins & subtle dusty outer air-wake.

const WIND_SHADER := preload("res://core/feel/shaders/storm_wind_ribbon.gdshader")
const SWEEP_SHARE := 0.32

const DEEP_BLUE := Color(0.015, 0.08, 0.46, 1.0)
const TURQUOISE := Color(0.08, 0.38, 1.0, 1.0)
const ICY_WHITE := Color(0.84, 0.94, 1.0, 1.0)
const DUST_WARM := Color(0.50, 0.44, 0.36, 1.0)

var _materials: Array[ShaderMaterial] = []
var _age := 0.0
var _duration := 0.32


## origin: the attacker's feet. facing: strike direction. reach: slash reach in metres.
## arc_degrees: crescent sweep angle (always rendered as a dynamic crescent wing).
static func spawn(parent: Node, origin: Vector3, facing: Vector3, reach: float, arc_degrees: float,
		color: Color, core: Color, sparks: Color = Color(0.0, 0.0, 0.0, 0.0), duration: float = 0.32,
		_claws: int = 3, mirror: bool = false, height: float = 0.96) -> ClawTrail:
	var fx := ClawTrail.new()
	fx._duration = maxf(duration, 0.14)
	parent.add_child(fx)
	fx.global_position = origin + Vector3.UP * height
	fx.rotation.y = FxKit.yaw(facing)
	if mirror:
		fx.scale.x = -1.0

	var primary := color.lerp(TURQUOISE, 0.65)
	# Ensure every LMB hit reads as a rich sweeping crescent wind-wing (even jab/Hit 1!)
	var sweep_deg := clampf(maxf(arc_degrees, 138.0), 130.0, 210.0)
	var half := deg_to_rad(sweep_deg) * 0.5
	var base_r := reach * 0.86

	# 1. Primary Thick Sculpted Crescent Storm-Wing (deep cobalt -> electric storm blue + dense lightning!)
	fx._add_crescent_layer(
		base_r, half,
		clampf(reach * 0.48, 0.76, 1.38),
		0.0, 0.08,
		DEEP_BLUE, primary, core, 1.95, 0.96, 1.95
	)

	# 2. Secondary Inner High-Voltage Lightning Crest
	fx._add_crescent_layer(
		base_r * 0.78, half * 0.92,
		clampf(reach * 0.30, 0.48, 0.88),
		0.11, -0.06,
		primary, ICY_WHITE, core, 2.1, 0.88, 1.65
	)

	# 3. Outer Warm Dusty Air-Wake Ribbon (matches the earthy air-kick framing the crescent in Image 2)
	fx._add_crescent_layer(
		base_r * 1.09, half * 1.04,
		clampf(reach * 0.30, 0.44, 0.82),
		-0.12, 0.04,
		Color(0.30, 0.26, 0.20), DUST_WARM, Color(0.78, 0.72, 0.60), 0.95, 0.52, 0.0
	)

	var dir := FxKit.flat(facing)
	var tip := origin + Vector3.UP * height + dir * (reach * 0.85)

	if sparks.a > 0.0:
		# Electric blue-white spark spray bursting off the crescent arc
		var s := FxKit.Burst.new()
		s.amount = 24
		s.lifetime = 0.40
		s.color = FxKit.hdr(sparks, 3.2)
		s.end_color = Color(primary.r, primary.g, primary.b, 0.0)
		s.size = 0.082
		s.radius = reach * 0.46
		s.direction = dir
		s.spread = 74.0
		s.speed_min = 2.6
		s.speed_max = 7.4
		s.damping = 4.0
		FxKit.burst(parent, tip, s)

		# Small dark wind-kicked dust motes along the outer edge (Image 2)
		var dust := FxKit.Burst.new()
		dust.amount = 14
		dust.lifetime = 0.42
		dust.additive = false
		dust.color = Color(0.18, 0.16, 0.14, 0.68)
		dust.end_color = Color(0.18, 0.16, 0.14, 0.0)
		dust.size = 0.12
		dust.size_end = 0.04
		dust.radius = reach * 0.55
		dust.direction = (dir + Vector3.UP * 0.25).normalized()
		dust.spread = 68.0
		dust.speed_min = 2.0
		dust.speed_max = 5.2
		dust.gravity = Vector3(0.0, -4.5, 0.0)
		FxKit.burst(parent, origin + dir * (reach * 0.68) + Vector3.UP * 0.35, dust)

		# 6 crackling 3D lightning arcs tracing right along the crescent wind wing!
		var basis := Basis(Vector3.UP, FxKit.yaw(dir))
		var sign_x := -1.0 if mirror else 1.0
		for i in 6:
			var t0 := lerpf(-0.46, 0.36, float(i) / 5.0)
			var t1 := t0 + randf_range(0.18, 0.30)
			var a0 := t0 * deg_to_rad(sweep_deg)
			var a1 := t1 * deg_to_rad(sweep_deg)
			var r0 := base_r * randf_range(0.82, 1.06)
			var r1 := base_r * randf_range(0.84, 1.08)
			var p0 := origin + Vector3.UP * (height + randf_range(-0.10, 0.14)) + basis * Vector3(-sin(a0) * r0 * sign_x, 0.0, -cos(a0) * r0)
			var p1 := origin + Vector3.UP * (height + randf_range(-0.10, 0.14)) + basis * Vector3(-sin(a1) * r1 * sign_x, 0.0, -cos(a1) * r1)
			LightningArc.spawn(parent, p0, p1, sparks, 0.19, 0.06, 0.20)
	return fx


## Builds a sculpted, tapered 3D crescent wind-wing ribbon (sharp tips, thick sweeping belly).
func _add_crescent_layer(
	radius: float,
	half_arc: float,
	peak_width: float,
	y_offset: float,
	y_tilt: float,
	deep: Color,
	primary: Color,
	core: Color,
	energy: float,
	opacity: float,
	bolt_str: float
) -> void:
	var segs := 32
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	var inner_pts: Array[Vector3] = []
	var outer_pts: Array[Vector3] = []
	for k in segs + 1:
		var t := float(k) / float(segs)
		var a := lerpf(-half_arc, half_arc, t)
		# Tapered crescent width: razor-sharp at tips (t=0,1), lush thick belly in the middle
		var w := peak_width * pow(sin(t * PI), 0.62)
		var r_mid := radius * (0.94 + 0.10 * sin(t * PI))
		var r_in := maxf(r_mid - w * 0.45, 0.12)
		var r_out := r_mid + w * 0.55
		var y_curve := y_offset + sin(t * PI) * 0.10 + (t - 0.5) * y_tilt
		var d := Vector3(-sin(a), 0.0, -cos(a))
		inner_pts.append(d * r_in + Vector3(0.0, y_curve - w * 0.08, 0.0))
		outer_pts.append(d * r_out + Vector3(0.0, y_curve + w * 0.06, 0.0))

	for k in segs:
		var u0 := float(k) / float(segs)
		var u1 := float(k + 1) / float(segs)
		st.set_uv(Vector2(u0, 0.0))
		st.add_vertex(inner_pts[k])
		st.set_uv(Vector2(u0, 1.0))
		st.add_vertex(outer_pts[k])
		st.set_uv(Vector2(u1, 1.0))
		st.add_vertex(outer_pts[k + 1])

		st.set_uv(Vector2(u0, 0.0))
		st.add_vertex(inner_pts[k])
		st.set_uv(Vector2(u1, 1.0))
		st.add_vertex(outer_pts[k + 1])
		st.set_uv(Vector2(u1, 0.0))
		st.add_vertex(inner_pts[k + 1])

	st.generate_normals()
	var mat := ShaderMaterial.new()
	mat.shader = WIND_SHADER
	mat.set_shader_parameter("deep_color", deep)
	mat.set_shader_parameter("primary_color", primary)
	mat.set_shader_parameter("core_color", core)
	mat.set_shader_parameter("bolt_color", Color(0.80, 0.95, 1.0))
	mat.set_shader_parameter("energy", energy)
	mat.set_shader_parameter("scroll_speed", 5.2)
	mat.set_shader_parameter("reveal", 0.0)
	mat.set_shader_parameter("fade", 1.0)
	mat.set_shader_parameter("opacity", opacity)
	mat.set_shader_parameter("lightning_strength", bolt_str)
	mat.set_shader_parameter("seed", randf() * 25.0)
	_materials.append(mat)
	FxKit.mesh_node(self, st.commit(), mat)


func _process(delta: float) -> void:
	_age += delta
	var t := _age / _duration
	for i in _materials.size():
		var ti := clampf((t - float(i) * 0.04) / SWEEP_SHARE, 0.0, 1.0)
		_materials[i].set_shader_parameter("reveal", ease(ti, 0.35))
		_materials[i].set_shader_parameter("fade", 1.0 - clampf((t - SWEEP_SHARE) / (1.0 - SWEEP_SHARE), 0.0, 1.0))
	if t >= 1.0:
		queue_free()
