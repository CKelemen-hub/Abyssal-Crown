class_name DimensionSlash
extends Node3D
## Effect 5 (Void Severance): katana draw ring, jagged dimensional fracture
## tears left hanging in the air along each zig-zag hop, and an X-shaped floor
## fracture shatter with purple lightning and flying shards when the cuts burst.
## Purely visual: damage and chain-dash movement stay in ChainDash.

const FRACTURE_SHADER := preload("res://core/feel/shaders/fracture.gdshader")
const CRACKS_SHADER := preload("res://core/feel/shaders/floor_cracks.gdshader")
const RIBBON_SHADER := preload("res://core/feel/shaders/ink_ribbon.gdshader")
const NEBULA_TEX_PATH := "res://assets/vfx/textures/starry_nebula/starry_nebula_albedo.png"
const IMPACT_BURST_PATH := "res://Vefects/Easy Impact Frames/VFX/Extra/Particles/VFX_Extra_Eye_Candy_01.tscn"

static var _nebula_tex: Texture2D
static var _nebula_checked := false
static var _impact_burst_scene: PackedScene
static var _impact_burst_checked := false

var _materials: Array[ShaderMaterial] = []
var _age := 0.0
var _hold := 0.4
var _fade_time := 0.25
var _reveal_time := 0.06
var _flash_on_end := true
var _flashed := false
var _end_point := Vector3.ZERO
var _glow := Color.WHITE
var _lightning := Color.WHITE


static func _bind_nebula(mat: ShaderMaterial) -> void:
	if not _nebula_checked:
		_nebula_checked = true
		if ResourceLoader.exists(NEBULA_TEX_PATH):
			_nebula_tex = load(NEBULA_TEX_PATH) as Texture2D
	if _nebula_tex != null:
		mat.set_shader_parameter("nebula_tex", _nebula_tex)
		mat.set_shader_parameter("use_nebula", 1.0)


## Expanding dark-teal/violet draw ring at the caster's feet on katana draw.
static func draw(parent: Node, center: Vector3, edge: Color, glow: Color, ink: Color = Color(0.04, 0.05, 0.08, 0.9)) -> void:
	var fx := DimensionSlash.new()
	fx._hold = 0.22
	fx._fade_time = 0.16
	fx._reveal_time = 0.08
	fx._flash_on_end = false
	parent.add_child(fx)
	fx.global_position = center + Vector3.UP * (FxKit.FLOOR_LIFT + 0.04)
	var mat := FxKit.shader_material(RIBBON_SHADER, {
		"ink_color": ink,
		"edge_color": edge,
		"core_color": Color(glow.r, glow.g, glow.b, 0.45),
		"edge_energy": 3.4,
		"taper": 0.6,
		"reveal": 0.0,
		"noise_scale": 8.0,
		"seed": randf() * 10.0,
	})
	FxKit.mesh_node(fx, FxKit.arc_band(0.7, 1.85, 355.0, 48), mat)
	fx._materials.append(mat)
	FxKit.flash_light(parent, center + Vector3.UP * 1.1, glow, 3.0, 5.5, 0.28)
	BurstEffect.ring(parent, center, 2.0, edge, 0.24)
	for i in 2:
		var a := randf() * TAU
		var p0 := center + Vector3(cos(a) * 1.2, 0.3, sin(a) * 1.2)
		var p1 := center + Vector3(cos(a + 2.2) * 1.4, 1.35, sin(a + 2.2) * 1.4)
		LightningArc.spawn(parent, p0, p1, glow.lerp(Color.WHITE, 0.35), 0.18, 0.06, 0.24)


## A dimensional tear hanging in the air from `from` to `to` (floor points),
## lifted to chest height. Holds taut for `hold_time`, then flashes and fades.
static func cut(parent: Node, from: Vector3, to: Vector3, edge: Color, glow: Color,
		hold_time: float = 0.45, accent: Color = Color(0.88, 0.11, 0.28),
		slit: Color = Color(0.02, 0.03, 0.045, 1.0)) -> DimensionSlash:
	var fx := DimensionSlash.new()
	fx._hold = maxf(hold_time, 0.12)
	fx._fade_time = 0.22
	fx._reveal_time = 0.055
	fx._flash_on_end = true
	fx._glow = glow
	fx._lightning = glow
	parent.add_child(fx)

	var a := from + Vector3.UP * 1.08
	var b := to + Vector3.UP * 1.08
	fx._end_point = a.lerp(b, 0.5)
	var span := b - a
	var raw_len := maxf(span.length(), 0.4)
	var dir := span / raw_len
	# Extend visual tear tips so katana slashes span ~3.8-4.8 m with long razor needle ends.
	var target_len := clampf(raw_len * 1.48, 3.8, 4.8) if raw_len < 4.4 else raw_len + 0.7
	var half_ext := (target_len - raw_len) * 0.5
	a -= dir * half_ext
	b += dir * half_ext
	var length := target_len
	var flat_side := dir.cross(Vector3.UP).normalized()
	if flat_side.length() < 0.1:
		flat_side = Vector3.RIGHT
	# Tilt the blade ribbon toward the top-down camera so the starry nebula interior reads crisply.
	var ribbon_side := (flat_side * 0.84 + Vector3.UP * 0.54).normalized()
	var points := PackedVector3Array()
	var sides := PackedVector3Array()
	var segs := clampi(int(length * 3.0), 10, 24)
	for i in segs + 1:
		var t := float(i) / segs
		var jag := 0.0 if (i == 0 or i == segs) else randf_range(-0.18, 0.18)
		points.append(a.lerp(b, t) + flat_side * jag)
		sides.append(ribbon_side)

	var main_w := 2.05
	var mat := FxKit.shader_material(FRACTURE_SHADER, {
		"slit_color": slit,
		"lip_color": edge.lerp(Color.WHITE, 0.65),
		"glow_color": glow,
		"violet_accent": Color(0.718, 0.333, 0.973, 1.0),
		"cyan_accent": Color(0.173, 0.988, 0.976, 1.0),
		"energy": 3.2,
		"slit": 0.46,
		"lip": 0.16,
		"aspect": clampf(length / main_w, 1.5, 8.0),
		"reveal": 0.0,
		"fade": 1.0,
		"flash": 0.0,
	})
	_bind_nebula(mat)
	FxKit.mesh_node(fx, FxKit.ribbon(points, sides, main_w), mat)
	fx._materials.append(mat)

	# Secondary crimson-teal accent streak slightly offset for anime slash depth.
	var accent_w := 0.64
	var accent_mat := FxKit.shader_material(FRACTURE_SHADER, {
		"slit_color": Color(slit.r, slit.g, slit.b, 0.55),
		"lip_color": accent.lerp(Color.WHITE, 0.4),
		"glow_color": edge,
		"violet_accent": Color(0.718, 0.333, 0.973, 1.0),
		"cyan_accent": Color(0.173, 0.988, 0.976, 1.0),
		"energy": 2.4,
		"slit": 0.22,
		"lip": 0.16,
		"aspect": clampf(length / accent_w, 2.0, 10.0),
		"reveal": 0.0,
		"fade": 0.72,
		"flash": 0.0,
	})
	_bind_nebula(accent_mat)
	var offset_pts := PackedVector3Array()
	for p in points:
		offset_pts.append(p + flat_side * 0.28 + Vector3.UP * 0.10)
	FxKit.mesh_node(fx, FxKit.ribbon(offset_pts, sides, accent_w), accent_mat)
	fx._materials.append(accent_mat)

	# Crackling purple lightning skimming the cut.
	LightningArc.spawn(parent, a, b, glow.lerp(Color.WHITE, 0.35), minf(hold_time, 0.22), 0.065, 0.22)
	return fx


## Dramatic X-shaped dimensional fracture + purple lightning burst + flying
## shatter shards at a sliced target (floor point) when the cuts detonate.
static func shatter(parent: Node, center: Vector3, edge: Color, glow: Color,
		accent: Color = Color(0.88, 0.11, 0.28)) -> DimensionSlash:
	var fx := DimensionSlash.new()
	fx._hold = 0.2
	fx._fade_time = 0.42
	fx._reveal_time = 0.04
	fx._flash_on_end = false
	parent.add_child(fx)
	fx.global_position = center + Vector3.UP * (FxKit.FLOOR_LIFT + 0.03)

	# X-shaped floor fracture + aerial chest-height crimson-teal X-slash (~5.8 m floor, ~4.7 m aerial).
	for angle in [PI * 0.25, -PI * 0.25]:
		var dir := Vector3(cos(angle), 0.0, sin(angle))
		var side := Vector3(-sin(angle), 0.0, cos(angle))
		var pts := PackedVector3Array([-dir * 2.9, Vector3.ZERO, dir * 2.9])
		var sides := PackedVector3Array([side, side, side])
		var floor_w := 2.15
		var fmat := FxKit.shader_material(FRACTURE_SHADER, {
			"slit_color": Color(0.02, 0.012, 0.055, 1.0),
			"lip_color": edge.lerp(Color.WHITE, 0.7),
			"glow_color": glow,
			"violet_accent": Color(0.718, 0.333, 0.973, 1.0),
			"cyan_accent": Color(0.173, 0.988, 0.976, 1.0),
			"energy": 2.8,
			"slit": 0.46,
			"lip": 0.16,
			"aspect": 5.8 / floor_w,
			"reveal": 0.0,
			"fade": 1.0,
			"flash": 0.7,
		})
		_bind_nebula(fmat)
		FxKit.mesh_node(fx, FxKit.ribbon(pts, sides, floor_w), fmat)
		fx._materials.append(fmat)

		var air_pts := PackedVector3Array([-dir * 2.35 + Vector3.UP * 0.98, Vector3.UP * 1.08, dir * 2.35 + Vector3.UP * 0.98])
		var air_side := (side * 0.72 + Vector3.UP * 0.69).normalized()
		var air_sides := PackedVector3Array([air_side, air_side, air_side])
		var air_w := 1.15
		var amat := FxKit.shader_material(FRACTURE_SHADER, {
			"slit_color": Color(0.02, 0.012, 0.055, 0.9),
			"lip_color": accent.lerp(Color.WHITE, 0.45),
			"glow_color": edge,
			"violet_accent": Color(0.718, 0.333, 0.973, 1.0),
			"cyan_accent": Color(0.173, 0.988, 0.976, 1.0),
			"energy": 2.5,
			"slit": 0.34,
			"lip": 0.16,
			"aspect": 4.7 / air_w,
			"reveal": 0.0,
			"fade": 0.9,
			"flash": 0.8,
		})
		_bind_nebula(amat)
		FxKit.mesh_node(fx, FxKit.ribbon(air_pts, air_sides, air_w), amat)
		fx._materials.append(amat)

	# Radial electrified floor cracks disc beneath the X.
	var cmat := FxKit.shader_material(CRACKS_SHADER, {
		"color": glow,
		"hot_color": edge.lerp(Color.WHITE, 0.6),
		"energy": 3.0,
		"shape": 1.0,
		"cells": Vector2(5.0, 5.0),
		"width": 0.075,
		"flicker": 1.0,
		"reveal": 1.0,
		"fade": 1.0,
		"seed": randf() * 10.0,
	})
	FxKit.mesh_node(fx, FxKit.floor_quad(6.4), cmat)
	fx._materials.append(cmat)

	# Purple lightning arcs bursting out from the X.
	var chest := center + Vector3.UP * 1.0
	for i in 4:
		var a := TAU * i / 4.0 + randf_range(-0.3, 0.3)
		var out := center + Vector3(cos(a) * 2.0, randf_range(0.15, 1.4), sin(a) * 2.0)
		LightningArc.spawn(parent, chest, out, glow.lerp(Color.WHITE, 0.35), 0.2, 0.07, 0.28)

	# Triangle shatter shards bursting outward.
	var shards := FxKit.Burst.new()
	shards.amount = 18
	shards.lifetime = 0.48
	shards.color = FxKit.hdr(edge, 3.0)
	shards.end_color = Color(glow.r, glow.g, glow.b, 0.0)
	shards.size = 0.16
	shards.mesh = FxKit.shard_mesh()
	shards.speed_min = 4.0
	shards.speed_max = 9.0
	shards.gravity = Vector3(0.0, -7.0, 0.0)
	shards.damping = 3.0
	shards.spin = 18.0
	FxKit.burst(parent, chest, shards)

	# Crimson-violet spark flash.
	var sparks := FxKit.Burst.new()
	sparks.amount = 16
	sparks.lifetime = 0.35
	sparks.color = FxKit.hdr(accent.lerp(Color.WHITE, 0.3), 3.4)
	sparks.end_color = Color(glow.r, glow.g, glow.b, 0.0)
	sparks.size = 0.09
	sparks.speed_min = 3.0
	sparks.speed_max = 8.0
	sparks.damping = 4.5
	FxKit.burst(parent, chest, sparks)

	BurstEffect.ball(parent, chest, 0.42, edge.lerp(Color.WHITE, 0.2), 0.15)
	FxKit.flash_light(parent, chest, glow, 3.0, 6.0, 0.32)
	_spawn_impact_burst(fx)
	return fx


static func _spawn_impact_burst(fx: Node3D) -> void:
	if not _impact_burst_checked:
		_impact_burst_checked = true
		if ResourceLoader.exists(IMPACT_BURST_PATH):
			_impact_burst_scene = load(IMPACT_BURST_PATH) as PackedScene
	if _impact_burst_scene == null:
		return
	var burst := _impact_burst_scene.instantiate() as Node3D
	if burst == null:
		return
	burst.name = "VefectsImpactBurst"
	burst.position = Vector3.UP * 0.65
	burst.scale = Vector3.ONE * 0.45
	fx.add_child(burst)


func _process(delta: float) -> void:
	_age += delta
	var rev := ease(clampf(_age / _reveal_time, 0.0, 1.0), 0.4)
	var fade := 1.0 - clampf((_age - _hold) / _fade_time, 0.0, 1.0)
	var flash := 0.0
	if _flash_on_end and _age >= _hold:
		flash = 2.4 * fade
		if not _flashed:
			_flashed = true
			FxKit.flash_light(get_parent(), _end_point, _glow, 3.0, 5.0, 0.2)
	for mat in _materials:
		if mat.shader == FRACTURE_SHADER:
			mat.set_shader_parameter("reveal", rev)
			mat.set_shader_parameter("fade", fade)
			mat.set_shader_parameter("flash", flash)
		elif mat.shader == CRACKS_SHADER:
			mat.set_shader_parameter("fade", fade)
		else:
			mat.set_shader_parameter("reveal", rev)
			mat.set_shader_parameter("dissolve", 1.0 - fade)
	if _age >= _hold + _fade_time:
		queue_free()
