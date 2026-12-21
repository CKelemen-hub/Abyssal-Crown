class_name TempestDragon
extends Node3D
## Effect 10 (Twin Dragon Ascension): swirling blossom-petal wind takeoff, then
## a sky-to-ground lightning strike, a coiled storm
## dragon rising out of a huge electrified vortex, and lingering storm winds.
## Purely visual: leap movement and vortex pull/damage stay in Leap and Vortex.

const COIL := preload("res://assets/models/vfx/dragon040.glb")
const CURRENT := preload("res://core/feel/dragon_current.gdshader")
const LIGHTNING_ARROW_MODEL_PATH := "res://assets/models/vfx/lightning_arrow.glb"
const WIND_SHADER := preload("res://core/feel/shaders/wind_streak.gdshader")
const GROW_TIME := 0.22
const FADE_TIME := 0.55

var _radius := 6.0
var _duration := 4.0
var _age := 0.0
var _lightning := Color.WHITE
var _dragon_root: Node3D
var _current: ShaderMaterial
var _dragon_life := 2.4
var _spinners: Array[Node3D] = []
var _spin_speeds: Array[float] = []
var _materials: Array[ShaderMaterial] = []
var _light: OmniLight3D
var _arc_timer := 0.0



## Takeoff wind vortex + swirling blossom petals when the caster leaps upward.
static func takeoff(parent: Node, center: Vector3, radius: float, color: Color, core: Color,
		lightning: Color, duration: float = 0.65, petal_color: Color = Color(1.0, 0.72, 0.85)) -> void:
	WindCyclone.spawn(parent, center, radius, 3.2, color, core, duration)
	BurstEffect.ring(parent, center, radius * 1.4, core, 0.3)
	FxKit.flash_light(parent, center + Vector3.UP * 1.2, core, 3.2, radius + 3.0, 0.35)
	_petal_burst(parent, center, radius * 1.1, petal_color, 22, 1.2)
	for i in 3:
		var a := TAU * i / 3.0 + randf()
		var p := center + Vector3(cos(a) * radius * 0.7, 0.2, sin(a) * radius * 0.7)
		LightningArc.spawn(parent, p, p + Vector3(0.0, 3.2, 0.0), lightning, 0.16, 0.07, 0.28)
		_spawn_lightning_arrow(parent, p, p + Vector3(cos(a) * 0.9, 4.2, sin(a) * 0.9), lightning, 0.75, 0.28)


## Landing impact: sky-to-ground lightning flash, coiled rising storm dragon,
## swept mane, arcing lightning and a low cyclone.
static func dive(parent: Node, center: Vector3, radius: float, duration: float, color: Color, core: Color,
		lightning: Color, accent: Color = Color(0.23, 0.51, 0.96),
		petal_color: Color = Color(1.0, 0.72, 0.85)) -> TempestDragon:
	var fx := TempestDragon.new()
	fx._radius = maxf(radius, 2.0)
	fx._duration = maxf(duration, 1.2)
	fx._dragon_life = fx._duration
	fx._lightning = lightning if lightning.a > 0.0 else core
	parent.add_child(fx)
	fx.global_position = center + Vector3.UP * FxKit.FLOOR_LIFT
	fx._build(color, core, accent, petal_color)
	return fx


func _build(color: Color, core: Color, accent: Color, petal_color: Color) -> void:
	var parent := get_parent()
	var ground := global_position

	# 1. Blinding sky-to-ground lightning strike + radial shockwave.
	LightningArc.spawn(parent, ground + Vector3(0.0, 12.0, 0.0), ground, Color.WHITE, 0.20, 0.23, 0.65)
	for i in 6:
		var a := TAU * i / 6.0 + randf_range(-0.2, 0.2)
		var g := ground + Vector3(cos(a), 0.0, sin(a)) * randf_range(_radius * 0.22, _radius * 0.65)
		LightningArc.spawn(parent, g + Vector3(randf_range(-1.2, 1.2), 10.5, randf_range(-1.2, 1.2)), g, _lightning, 0.22, 0.12, 0.55)
		var radial_dir := Vector3(cos(a), randf_range(0.18, 0.42), sin(a)).normalized()
		var burst_from := ground + Vector3(0.0, 0.85, 0.0) + radial_dir * 0.4
		var burst_to := burst_from + radial_dir * (_radius * randf_range(0.85, 1.25))
		_spawn_lightning_arrow(parent, burst_from, burst_to, _lightning, clampf(_radius * 0.19, 0.85, 1.55), randf_range(0.26, 0.42))
	for i in 3:
		var a := TAU * i / 3.0 + randf_range(-0.25, 0.25)
		var impact_pt := ground + Vector3(cos(a), 0.0, sin(a)) * (_radius * 0.28)
		var sky_pt := impact_pt + Vector3(randf_range(-0.8, 0.8), 9.5, randf_range(-0.8, 0.8))
		_spawn_lightning_arrow(parent, sky_pt, impact_pt + Vector3.UP * 0.3, core.lerp(_lightning, 0.45), 1.35, 0.24)
	BurstEffect.ring(parent, ground, _radius * 0.95, color, 0.35)
	BurstEffect.ring(parent, ground + Vector3.UP * 0.06, _radius * 1.25, accent.lerp(core, 0.5), 0.48)
	BurstEffect.ball(parent, ground + Vector3.UP * 1.2, 1.1, core, 0.22)
	# Keep the floor readable through a single broken funnel.
	# Two layers share one funnel profile.
	for i in 2:
		var spinner := Node3D.new()
		add_child(spinner)
		var wmat := FxKit.shader_material(WIND_SHADER, {
			"color": Color("0E8F90") if i == 0 else Color("18BDB8"),
			"core_color": Color("A4FFF6"),
			"energy": 1.16 - i * 0.22,
			"core_energy": 1.65,
			"slant": 1.1 + i * 0.6,
			"rows": 4.0 + i,
			"streak_length": 2.4,
			"scroll": 1.3 + i * 0.8,
			"fade_low": 0.08,
			"fade_high": 0.76,
			"fresnel": 0.4,
			"gaps": 0.39,
			"seed": randf() * 10.0,
		})
		var r_bot := _radius * (0.43 - i * 0.16)
		var r_top := _radius * (0.66 - i * 0.18)
		FxKit.mesh_node(spinner, FxKit.funnel(r_bot, r_top, 3.1 + i * 0.6, 36, 8, 2.0), wmat)
		_materials.append(wmat)
		_spinners.append(spinner)
		_spin_speeds.append(-3.2 - i * 2.6)
	_dragon_root = Node3D.new()
	add_child(_dragon_root)
	var coil := COIL.instantiate() as Node3D
	coil.scale = Vector3.ONE * _radius / 5.2
	_dragon_root.add_child(coil)
	_current = ShaderMaterial.new()
	_current.shader = CURRENT
	_style_coil(coil)

	# Outer kicked-up warm sandy dust clouds & dark rock pebbles around the vortex rim (Image 2).
	var dust := FxKit.Burst.new()
	dust.amount = 54
	dust.lifetime = minf(_duration * 0.72, 2.0)
	dust.explosiveness = 0.45
	dust.additive = false
	dust.color = Color(0.29, 0.24, 0.21, 0.37)
	dust.end_color = Color(0.24, 0.22, 0.19, 0.0)
	dust.size = 0.75
	dust.size_end = 1.65
	dust.shape = 1
	dust.radius = _radius * 0.65
	dust.direction = Vector3.UP
	dust.spread = 45.0
	dust.speed_min = 0.8
	dust.speed_max = 2.4
	dust.gravity = Vector3(0.0, -1.5, 0.0)
	dust.damping = 1.6
	FxKit.burst(parent, ground + Vector3.UP * 0.2, dust)

	var pebbles := FxKit.Burst.new()
	pebbles.amount = 41
	pebbles.lifetime = 0.95
	pebbles.explosiveness = 0.7
	pebbles.additive = false
	pebbles.color = Color(0.14, 0.14, 0.16, 0.95)
	pebbles.end_color = Color(0.14, 0.14, 0.16, 0.0)
	pebbles.size = 0.22
	pebbles.mesh = FxKit.shard_mesh()
	pebbles.shape = 1
	pebbles.radius = _radius * 0.85
	pebbles.direction = Vector3.UP
	pebbles.spread = 55.0
	pebbles.speed_min = 2.5
	pebbles.speed_max = 6.0
	pebbles.gravity = Vector3(0.0, -9.5, 0.0)
	pebbles.spin = 14.0
	FxKit.burst(parent, ground + Vector3.UP * 0.15, pebbles)

	# 5. Swirling cyan embers + pink blossom petals (from storm_r.mp4).
	_petal_burst(parent, ground, _radius * 0.61, petal_color, 21, _duration)
	var embers := FxKit.Burst.new()
	embers.amount = 28
	embers.lifetime = _duration
	embers.explosiveness = 0.2
	embers.color = FxKit.hdr(core, 2.4)
	embers.end_color = Color(color.r, color.g, color.b, 0.0)
	embers.size = 0.09
	embers.shape = 1
	embers.radius = _radius * 0.78
	embers.direction = Vector3.UP
	embers.spread = 20.0
	embers.speed_min = 0.8
	embers.speed_max = 2.4
	embers.orbit = 0.75
	embers.radial_accel = -1.2
	embers.gravity = Vector3.ZERO
	embers.damping = 0.25
	FxKit.burst(parent, ground + Vector3.UP * 0.25, embers)

	_light = OmniLight3D.new()
	_light.light_color = core
	_light.light_energy = 1.8
	_light.omni_range = _radius + 5.0
	_light.shadow_enabled = false
	_light.position.y = 2.4
	add_child(_light)


func _process(delta: float) -> void:
	_age += delta
	for i in _spinners.size():
		_spinners[i].rotation.y += _spin_speeds[i] * delta

	var grow := ease(clampf(_age / GROW_TIME, 0.0, 1.0), 0.35)
	var fade := 1.0 - clampf((_age - (_duration - FADE_TIME)) / FADE_TIME, 0.0, 1.0)
	scale = Vector3(lerpf(0.35, 1.0, grow), lerpf(0.4, 1.0, grow), lerpf(0.35, 1.0, grow))
	for mat in _materials:
		mat.set_shader_parameter("fade", fade * grow)

	# Live 3D armored dragon coils upward head-first then surges skyward out of the storm.
	if _dragon_root and _dragon_root.visible:
		var dt := clampf(_age / _dragon_life, 0.0, 1.0)
		_current.set_shader_parameter("phase", _age)
		_dragon_root.rotation.y = -1.05 + dt * 4.8
		_dragon_root.position.y = lerpf(-0.58, 0.84, smoothstep(0.0, 0.7, dt))
		var strength := smoothstep(0.0, 0.12, dt) * (1.0 - smoothstep(0.86, 1.0, dt))
		_dragon_root.scale = Vector3.ONE * maxf(0.001, strength)
		if _age >= _dragon_life:
			_dragon_root.visible = false

	_light.light_energy = lerpf(_light.light_energy, 0.54 * fade, 0.14)
	if fade > 0.25:
		_arc_timer -= delta
		if _arc_timer <= 0.0:
			_arc_timer = randf_range(0.09, 0.15)
			_vortex_fork()

	if _age >= _duration:
		queue_free()


func _vortex_fork() -> void:
	# Crackle follows the winding body and breaks down toward the ground.
	var angle := randf_range(-PI, PI)
	var r := _radius * 0.69
	var point := _dragon_root.global_position + Vector3(cos(angle)*r, 2.7, sin(angle)*r)
	for i in 3:
		angle += 0.52
		var height := 2.65 - i * 0.46 + randf_range(-0.31, 0.31)
		var tip := _dragon_root.global_position + Vector3(cos(angle)*r, height, sin(angle)*r)
		LightningArc.spawn(get_parent(), point, tip, Color("72afff"), 0.28, 0.092, 0.24)
		point = tip
	_light.light_energy = 1.1


func _style_coil(node: Node) -> void:
	if node is MeshInstance3D:
		node.material_override = _current
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for child in node.get_children():
		_style_coil(child)


static func _spawn_lightning_arrow(parent: Node, from_pos: Vector3, to_pos: Vector3,
		bolt_color: Color, bolt_scale: float, duration: float) -> void:
	if parent == null or not ResourceLoader.exists(LIGHTNING_ARROW_MODEL_PATH):
		return
	var scene: PackedScene = load(LIGHTNING_ARROW_MODEL_PATH)
	if scene == null:
		return
	var inst := scene.instantiate()
	if not (inst is Node3D):
		inst.queue_free()
		return
	var arrow := inst as Node3D
	_style_lightning_arrow(arrow, bolt_color, 3.0)
	arrow.rotation = Vector3(0.0, PI, randf() * TAU)
	var holder := Node3D.new()
	holder.add_child(arrow)
	parent.add_child(holder)
	holder.global_position = from_pos
	holder.scale = Vector3(bolt_scale, bolt_scale, bolt_scale * 1.15)
	var dir := to_pos - from_pos
	if dir.length_squared() > 0.0001:
		var dn := dir.normalized()
		var up := Vector3.FORWARD if absf(dn.dot(Vector3.UP)) > 0.98 else Vector3.UP
		holder.look_at(to_pos, up)
	var life := maxf(duration, 0.08)
	var tween := holder.create_tween()
	tween.set_parallel(true)
	tween.tween_property(holder, "global_position", to_pos, life).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	tween.tween_property(holder, "scale", Vector3(bolt_scale * 0.25, bolt_scale * 0.25, bolt_scale * 1.35), life).set_ease(Tween.EASE_IN)
	tween.chain().tween_callback(holder.queue_free)


static func _style_lightning_arrow(node: Node, bolt_color: Color, energy: float = 3.0) -> void:
	if node is MeshInstance3D:
		var mi := node as MeshInstance3D
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
		if mi.mesh != null:
			for s in mi.mesh.get_surface_count():
				var src := mi.get_active_material(s)
				if src == null:
					src = mi.mesh.surface_get_material(s)
				var mat := StandardMaterial3D.new()
				mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
				mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
				mat.cull_mode = BaseMaterial3D.CULL_DISABLED
				mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
				mat.albedo_color = bolt_color
				mat.emission_enabled = true
				mat.emission = bolt_color
				mat.emission_energy_multiplier = energy
				if src is StandardMaterial3D:
					var std := src as StandardMaterial3D
					if std.albedo_texture != null:
						mat.albedo_texture = std.albedo_texture
						mat.emission_texture = std.albedo_texture
				mi.set_surface_override_material(s, mat)
	for child in node.get_children():
		_style_lightning_arrow(child, bolt_color, energy)


static func _petal_burst(parent: Node, center: Vector3, radius: float, color: Color, amount: int, lifetime: float) -> void:
	var p := FxKit.Burst.new()
	p.amount = amount
	p.lifetime = lifetime
	p.explosiveness = 0.25
	p.additive = false
	p.color = Color(color.r, color.g, color.b, 0.92)
	p.end_color = Color(color.r, color.g, color.b, 0.0)
	p.size = 0.23
	p.size_end = 0.08
	p.mesh = FxKit.shard_mesh()
	p.shape = 1
	p.radius = radius
	p.direction = Vector3.UP
	p.spread = 35.0
	p.speed_min = 0.7
	p.speed_max = 2.4
	p.orbit = 0.95
	p.gravity = Vector3(0.0, -0.4, 0.0)
	p.damping = 0.4
	p.spin = 12.0
	FxKit.burst(parent, center + Vector3.UP * 0.35, p)
