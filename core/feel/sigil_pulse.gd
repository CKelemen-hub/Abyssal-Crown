class_name SigilPulse
extends Node3D
## A magic circle that grows across the floor from a centre point: rings,
## runes and blade strokes, swirling blades around its rim, rising embers, and
## optional tethers that latch onto chosen targets.
## SigilPulse.spawn(parent, center, radius, main, hot)

const CIRCLE_SHADER := preload("res://core/feel/shaders/rune_circle.gdshader")
const RIBBON_SHADER := preload("res://core/feel/shaders/ink_ribbon.gdshader")
const BLOOD_SPLAT_PATH := "res://Vefects/Free Blood VFX/VFX/Particles/Once/VFX_Splat_01_Floor_Rot_Once.tscn"
const EXTENT := 1.25
const GROW_TIME := 0.3
const FADE_TIME := 0.35
const BLADES := 6

static var _blood_splat_scene: PackedScene
static var _blood_splat_checked := false

var _duration := 0.9
var _age := 0.0
var _circle: ShaderMaterial
var _blade_root: Node3D
var _blades: Array[ShaderMaterial] = []


## center: floor point. radius: the circle's radius in metres (the ring's reach).
## main: the circle's colour. hot: the bright core of its lines and the outer rings.
## targets: nodes that get a tether from the centre (empty = none).
## fill: dark wash inside the circle (alpha = opacity).
static func spawn(parent: Node, center: Vector3, radius: float, main: Color, hot: Color,
		targets: Array = [], duration: float = 0.9, fill: Color = Color(0.18, 0.0, 0.02, 0.45)) -> SigilPulse:
	var fx := SigilPulse.new()
	fx._duration = maxf(duration, GROW_TIME + FADE_TIME)
	parent.add_child(fx)
	fx.global_position = center + Vector3.UP * FxKit.FLOOR_LIFT
	fx._circle = FxKit.shader_material(CIRCLE_SHADER, {
		"main_color": main,
		"hot_color": hot,
		"fill_color": fill,
		"extent": EXTENT,
		"expand": 0.0,
		"seed": randf() * 10.0,
	})
	FxKit.mesh_node(fx, FxKit.floor_quad(radius * 2.0 * EXTENT), fx._circle)
	fx._build_blades(radius, main, hot, fill)
	fx._embers(radius, main, hot)
	_spawn_blood_splat(fx, radius)
	# Crimson shock ring + dark blood-mist burst on activation (shadow_rmb.mp4).
	BurstEffect.ring(parent, center, radius * 0.95, main.lerp(hot, 0.2), 0.32)
	var mist := FxKit.Burst.new()
	mist.amount = 18
	mist.lifetime = fx._duration * 0.75
	mist.explosiveness = 0.65
	mist.additive = false
	mist.color = Color(main.r * 0.35, main.g * 0.06, main.b * 0.1, 0.72)
	mist.end_color = Color(main.r * 0.2, 0.0, 0.04, 0.0)
	mist.size = 0.65
	mist.size_end = 1.35
	mist.shape = 1
	mist.radius = radius * 0.75
	mist.direction = Vector3.UP
	mist.spread = 35.0
	mist.speed_min = 0.5
	mist.speed_max = 1.6
	mist.radial_accel = -2.2
	mist.gravity = Vector3.ZERO
	mist.damping = 1.2
	FxKit.burst(parent, center + Vector3.UP * 0.25, mist)
	FxKit.flash_light(parent, center + Vector3.UP * 1.0, main, 2.5, radius + 2.0, fx._duration * 0.7)
	for target in targets:
		if target is Node3D and is_instance_valid(target):
			TetherBeam.spawn(parent, center + Vector3.UP * 0.5, target, main, hot, fx._duration * 0.6)
	return fx


static func _spawn_blood_splat(fx: Node3D, radius: float) -> void:
	if not _blood_splat_checked:
		_blood_splat_checked = true
		if ResourceLoader.exists(BLOOD_SPLAT_PATH):
			_blood_splat_scene = load(BLOOD_SPLAT_PATH) as PackedScene
	if _blood_splat_scene == null:
		return
	var splat := _blood_splat_scene.instantiate() as Node3D
	if splat == null:
		return
	splat.name = "VefectsBloodSplat"
	splat.scale = Vector3.ONE * maxf(radius * 0.45, 0.25)
	fx.add_child(splat)


func _build_blades(radius: float, main: Color, hot: Color, fill: Color) -> void:
	_blade_root = Node3D.new()
	add_child(_blade_root)
	_blade_root.position.y = 0.05
	for i in BLADES:
		var mat := FxKit.shader_material(RIBBON_SHADER, {
			"ink_color": Color(fill.r, fill.g, fill.b, 0.9),
			"edge_color": main.lerp(hot, 0.25),
			"edge_energy": 2.9,
			"core_color": Color(main.r, main.g, main.b, 0.28),
			"taper": 1.0,
			"edge_width": 0.28,
			"reveal": 0.0,
			"noise_scale": 6.0,
			"seed": randf() * 10.0,
		})
		var r := radius * randf_range(0.85, 1.0)
		var blade := FxKit.mesh_node(_blade_root, FxKit.arc_band(r * 0.55, r, randf_range(70.0, 110.0), 24), mat)
		blade.rotation.y = TAU * i / BLADES + randf_range(-0.3, 0.3)
		_blades.append(mat)


func _embers(radius: float, main: Color, hot: Color) -> void:
	var s := FxKit.Burst.new()
	s.amount = 34
	s.lifetime = _duration
	s.explosiveness = 0.55
	s.color = FxKit.hdr(main.lerp(Color(1.0, 0.45, 0.12), 0.35), 3.2)
	s.end_color = Color(main.r, main.g, main.b, 0.0)
	s.size = 0.09
	s.shape = 1
	s.radius = radius * 0.88
	s.direction = Vector3.UP
	s.spread = 35.0
	s.speed_min = 1.0
	s.speed_max = 3.0
	s.orbit = 0.65
	s.gravity = Vector3(0.0, 0.5, 0.0)
	s.damping = 1.0
	FxKit.burst(get_parent(), global_position, s)


func _process(delta: float) -> void:
	_age += delta
	var grow := clampf(_age / GROW_TIME, 0.0, 1.0)
	var fade := 1.0 - clampf((_age - (_duration - FADE_TIME)) / FADE_TIME, 0.0, 1.0)
	_circle.set_shader_parameter("expand", ease(grow, 0.35))
	_circle.set_shader_parameter("fade", fade)
	_circle.set_shader_parameter("spin", _age * 0.5)
	# The blades swing round the rim as the circle opens, then burn away.
	_blade_root.rotation.y = -ease(clampf(_age / (GROW_TIME * 1.6), 0.0, 1.0), 0.4) * 2.2
	_blade_root.scale = Vector3.ONE * lerpf(0.3, 1.0, ease(grow, 0.35))
	for i in _blades.size():
		var t := clampf((_age - i * 0.03) / (GROW_TIME * 1.2), 0.0, 1.0)
		_blades[i].set_shader_parameter("reveal", ease(t, 0.4))
		_blades[i].set_shader_parameter("dissolve", clampf((_age - GROW_TIME * 1.2) / (_duration * 0.5), 0.0, 1.0))
	if _age >= _duration:
		queue_free()
