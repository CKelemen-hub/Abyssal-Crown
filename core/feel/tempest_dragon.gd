class_name TempestDragon
extends Node3D
## Effect 10 (Twin Dragon Ascension): swirling blossom-petal wind takeoff, then
## a blinding sky-to-ground lightning strike, a coiled solid-armored storm
## dragon rising out of a huge electrified vortex, and lingering storm winds.
## Purely visual: leap movement and vortex pull/damage stay in Leap and Vortex.

const SPIRIT_SHADER := preload("res://core/feel/shaders/spirit_body.gdshader")
const JADE_DRAGON_SHADER := preload("res://core/feel/shaders/tempest_dragon_jade.gdshader")
const SOLID_DRAGON_MODEL_PATH := "res://assets/models/vfx/tempest_dragon_solid.glb"
const DRAGON_MODEL_PATH := "res://assets/models/vfx/storm_dragon_coiled.glb"
const LIGHTNING_ARROW_MODEL_PATH := "res://assets/models/vfx/lightning_arrow.glb"
const DRAGON_SCALE_ALBEDO_PATH := "res://assets/vfx/textures/armored_dragon_scales/armored-dragon-scales_albedo.png"
const DRAGON_SCALE_AO_PATH := "res://assets/vfx/textures/armored_dragon_scales/armored-dragon-scales_ao.png"
const DRAGON_SCALE_NORMAL_PATH := "res://assets/vfx/textures/armored_dragon_scales/armored-dragon-scales_normal-ogl.png"
const DRAGON_SCALE_ROUGHNESS_PATH := "res://assets/vfx/textures/armored_dragon_scales/armored-dragon-scales_roughness.png"
const DRAGON_SCALE_METALLIC_PATH := "res://assets/vfx/textures/armored_dragon_scales/armored-dragon-scales_metallic.png"
const DRAGON_HARD_BLUE_MAT_PATH := "res://bk_assets/materials/deepcurrent-dragon-scale-hide/deepcurrent-dragon-scale-hide_4K.tres"
const DRAGON_DARK_BLUE_MAT_PATH := "res://bk_assets/materials/prismcrest-dragon-scales/prismcrest-dragon-scales_4K.tres"
const DRAGON_ALBEDO_PATH := "res://assets/vfx/textures/storm_dragon_albedo.png"
const DRAGON_NORMAL_PATH := "res://assets/vfx/textures/storm_dragon_normal.png"
const DRAGON_EMISSION_PATH := "res://assets/vfx/textures/storm_dragon_emission.png"
const STORM_FLIPBOOK_PATH := "res://assets/vfx/flipbooks/storm_lightning_4x4.png"
const VEFECTS_ZAP_PATH := "res://Vefects/Zap VFX/VFX/Zap/Particles/VFX_Zap_02_Blue.tscn"
const VEFECTS_WIND_PATH := "res://Vefects/Wind VFX/VFX/Particles/VFX_Wind_Flows_02_Fast.tscn"
const WIND_SHADER := preload("res://core/feel/shaders/wind_streak.gdshader")
const SWIRL_SHADER := preload("res://core/feel/shaders/floor_swirl.gdshader")
const CRACKS_SHADER := preload("res://core/feel/shaders/floor_cracks.gdshader")
const GROW_TIME := 0.22
const FADE_TIME := 0.55

var _radius := 6.0
var _duration := 4.0
var _age := 0.0
var _lightning := Color.WHITE
var _dragon_root: Node3D
var _dragon_live_mat: StandardMaterial3D
var _dragon_life := 2.4
var _spinners: Array[Node3D] = []
var _spin_speeds: Array[float] = []
var _materials: Array[ShaderMaterial] = []
var _light: OmniLight3D
var _arc_timer := 0.0
var _arrow_burst_step := 0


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
## swirling petal storm, electrified floor cracks, and lingering cyclone vortex.
static func dive(parent: Node, center: Vector3, radius: float, duration: float, color: Color, core: Color,
		lightning: Color, accent: Color = Color(0.23, 0.51, 0.96),
		petal_color: Color = Color(1.0, 0.72, 0.85)) -> TempestDragon:
	var fx := TempestDragon.new()
	fx._radius = maxf(radius, 2.0)
	fx._duration = maxf(duration, 1.2)
	fx._dragon_life = minf(fx._duration * 0.68, 2.6)
	fx._lightning = lightning if lightning.a > 0.0 else core
	parent.add_child(fx)
	fx.global_position = center + Vector3.UP * FxKit.FLOOR_LIFT
	fx._build(color, core, accent, petal_color)
	return fx


func _build(color: Color, core: Color, accent: Color, petal_color: Color) -> void:
	var parent := get_parent()
	var ground := global_position

	# 1. Blinding sky-to-ground lightning strike + radial shockwave.
	LightningArc.spawn(parent, ground + Vector3(0.0, 12.0, 0.0), ground, Color.WHITE, 0.26, 0.38, 0.65)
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
	var zap_scale := clampf(_radius / 5.5, 0.75, 1.35)
	_spawn_vefects(self, VEFECTS_ZAP_PATH, Vector3.ZERO, Vector3.ONE * zap_scale)

	# 2. 3D running ground lightning + swirling wind floor disc (replaces flat floor crack decal).
	GroundLightning.spawn_disc(parent, ground, _radius * 0.95, _duration, _lightning, false)

	var swirl := FxKit.shader_material(SWIRL_SHADER, {
		"color": Color("10A8A0"),
		"core_color": Color("9EFFFA"),
		"energy": 1.10,
		"arms": 7.0,
		"seed": randf(),
	})
	var swirl_node := FxKit.mesh_node(self, FxKit.floor_quad(_radius * 2.2), swirl)
	swirl_node.position.y = 0.02
	_materials.append(swirl)

	# 3. Layered spinning jade-turquoise wind funnels (Image 2 cyclone beneath the dragon).
	for i in 2:
		var spinner := Node3D.new()
		add_child(spinner)
		var wmat := FxKit.shader_material(WIND_SHADER, {
			"color": Color("0E8F90") if i == 0 else Color("18BDB8"),
			"core_color": Color("A4FFF6"),
			"energy": 0.95 - i * 0.12,
			"core_energy": 1.65,
			"slant": 1.1 + i * 0.6,
			"rows": 4.0 + i,
			"streak_length": 2.4,
			"scroll": 1.3 + i * 0.8,
			"fade_low": 0.08,
			"fade_high": 0.42,
			"fresnel": 0.4,
			"gaps": 0.48,
			"seed": randf() * 10.0,
		})
		var r_bot := _radius * (0.72 - i * 0.28)
		var r_top := _radius * (1.02 - i * 0.3)
		FxKit.mesh_node(spinner, FxKit.funnel(r_bot, r_top, 3.6 + i * 1.4, 36, 8, 2.0), wmat)
		_materials.append(wmat)
		_spinners.append(spinner)
		_spin_speeds.append(-3.2 - i * 2.6)
	var wind_xz := maxf(_radius * 0.014, 0.04)
	_spawn_vefects(self, VEFECTS_WIND_PATH, Vector3(0.0, 0.2, 0.0), Vector3(wind_xz, 0.14, wind_xz))

	# 4. Solid, live 3D armored Storm Dragon (real 4K PBR scales + blazing electric lightning veins).
	_dragon_root = Node3D.new()
	add_child(_dragon_root)
	_dragon_live_mat = StandardMaterial3D.new()
	_dragon_live_mat.albedo_color = Color(0.16, 0.26, 0.48, 1.0)
	_dragon_live_mat.metallic = 0.65
	_dragon_live_mat.roughness = 0.34
	_dragon_live_mat.uv1_scale = Vector3(3.5, 2.0, 1.0)
	_dragon_live_mat.cull_mode = BaseMaterial3D.CULL_BACK
	_dragon_live_mat.emission_enabled = true
	_dragon_live_mat.emission = Color(0.24, 0.56, 1.0)
	_dragon_live_mat.emission_energy_multiplier = 3.2
	if ResourceLoader.exists(DRAGON_SCALE_ALBEDO_PATH) and ResourceLoader.exists(DRAGON_SCALE_NORMAL_PATH):
		_dragon_live_mat.albedo_texture = load(DRAGON_SCALE_ALBEDO_PATH)
		_dragon_live_mat.normal_enabled = true
		_dragon_live_mat.normal_texture = load(DRAGON_SCALE_NORMAL_PATH)
		_dragon_live_mat.normal_scale = 1.4
		if ResourceLoader.exists(DRAGON_SCALE_ROUGHNESS_PATH):
			_dragon_live_mat.roughness_texture = load(DRAGON_SCALE_ROUGHNESS_PATH)
		if ResourceLoader.exists(DRAGON_SCALE_METALLIC_PATH):
			_dragon_live_mat.metallic_texture = load(DRAGON_SCALE_METALLIC_PATH)
		if ResourceLoader.exists(DRAGON_EMISSION_PATH):
			_dragon_live_mat.emission_texture = load(DRAGON_EMISSION_PATH)
	elif ResourceLoader.exists(DRAGON_ALBEDO_PATH) and ResourceLoader.exists(DRAGON_NORMAL_PATH):
		_dragon_live_mat.albedo_texture = load(DRAGON_ALBEDO_PATH)
		_dragon_live_mat.normal_enabled = true
		_dragon_live_mat.normal_texture = load(DRAGON_NORMAL_PATH)
		if ResourceLoader.exists(DRAGON_EMISSION_PATH):
			_dragon_live_mat.emission_texture = load(DRAGON_EMISSION_PATH)
	if ResourceLoader.exists(STORM_FLIPBOOK_PATH):
		var fb_tex: Texture2D = load(STORM_FLIPBOOK_PATH)
		FlipbookBurst.spawn_floor(parent, ground, fb_tex, _radius * 2.15, minf(_duration * 0.75, 2.2), Color(0.14, 0.44, 1.0), 1.25, false)
	if ResourceLoader.exists(SOLID_DRAGON_MODEL_PATH):
		var sd_scene: PackedScene = load(SOLID_DRAGON_MODEL_PATH)
		if sd_scene != null:
			var sd_inst := sd_scene.instantiate()
			if sd_inst is Node3D:
				var sd_node := sd_inst as Node3D
				var s := clampf(_radius / 4.15, 0.80, 1.55)
				sd_node.scale = Vector3.ONE * s
				_style_solid_dragon(sd_node)
				_dragon_root.add_child(sd_node)
	elif ResourceLoader.exists(DRAGON_MODEL_PATH):
		var dscene: PackedScene = load(DRAGON_MODEL_PATH)
		if dscene != null:
			var dinst := dscene.instantiate()
			if dinst is Node3D:
				var dnode := dinst as Node3D
				var s := clampf(_radius / 3.9, 0.80, 1.65)
				dnode.scale = Vector3.ONE * s
				_apply_material_recursive(dnode, _dragon_live_mat)
				_dragon_root.add_child(dnode)
	if _dragon_root.get_child_count() == 0:
		FxKit.mesh_node(_dragon_root, _dragon_mesh(_radius * 0.56, 4.4), _dragon_live_mat)

	# Outer kicked-up warm sandy dust clouds & dark rock pebbles around the vortex rim (Image 2).
	var dust := FxKit.Burst.new()
	dust.amount = 32
	dust.lifetime = minf(_duration * 0.72, 2.0)
	dust.explosiveness = 0.45
	dust.additive = false
	dust.color = Color(0.56, 0.48, 0.36, 0.62)
	dust.end_color = Color(0.48, 0.42, 0.34, 0.0)
	dust.size = 0.75
	dust.size_end = 1.65
	dust.shape = 1
	dust.radius = _radius * 0.92
	dust.direction = Vector3.UP
	dust.spread = 45.0
	dust.speed_min = 0.8
	dust.speed_max = 2.4
	dust.gravity = Vector3(0.0, -1.5, 0.0)
	dust.damping = 1.6
	FxKit.burst(parent, ground + Vector3.UP * 0.2, dust)

	var pebbles := FxKit.Burst.new()
	pebbles.amount = 18
	pebbles.lifetime = 0.95
	pebbles.explosiveness = 0.7
	pebbles.additive = false
	pebbles.color = Color(0.14, 0.14, 0.16, 0.95)
	pebbles.end_color = Color(0.14, 0.14, 0.16, 0.0)
	pebbles.size = 0.14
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
	_petal_burst(parent, ground, _radius * 0.85, petal_color, 34, _duration)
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
	_light.light_energy = 6.5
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
		_dragon_root.rotation.y += delta * 2.6
		_dragon_root.position.y = lerpf(-0.6, 1.35, ease(dt, 0.5))
		var dfade := clampf(_age / 0.18, 0.0, 1.0) * (1.0 - clampf((_age - (_dragon_life - 0.45)) / 0.45, 0.0, 1.0))
		_dragon_root.scale = Vector3.ONE * lerpf(0.25, 1.0, dfade)
		if _dragon_live_mat:
			_dragon_live_mat.emission_energy_multiplier = 3.2 * dfade
		if _age >= _dragon_life:
			_dragon_root.visible = false

	_light.light_energy = lerpf(_light.light_energy, 2.2 * fade, 0.14)
	if fade > 0.25:
		_arc_timer -= delta
		if _arc_timer <= 0.0:
			_arc_timer = randf_range(0.08, 0.16)
			_vortex_fork()

	if _age >= _duration:
		queue_free()


func _vortex_fork() -> void:
	var c := global_position
	var a := randf() * TAU
	var b := a + randf_range(0.9, 2.2)
	var r := _radius * randf_range(0.4, 0.95)
	var from := c + Vector3(cos(a) * r * 0.45, randf_range(1.6, 3.6), sin(a) * r * 0.45)
	var to := c + Vector3(cos(b) * r, randf_range(0.15, 0.8), sin(b) * r)
	LightningArc.spawn(get_parent(), from, to, _lightning, 0.12, 0.065, 0.35)
	_arrow_burst_step += 1
	if _arrow_burst_step % 2 == 0:
		var out_dir := Vector3(cos(a), randf_range(-0.15, 0.45), sin(a)).normalized()
		var bolt_from := c + Vector3(cos(a) * _radius * 0.22, randf_range(0.8, 2.8), sin(a) * _radius * 0.22)
		var bolt_to := bolt_from + out_dir * (_radius * randf_range(0.65, 1.05))
		_spawn_lightning_arrow(get_parent(), bolt_from, bolt_to, _lightning, clampf(_radius * 0.15, 0.7, 1.25), randf_range(0.2, 0.32))
	_light.light_energy = 4.2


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


static func _apply_material_recursive(node: Node, mat: Material) -> void:
	if node is MeshInstance3D:
		var mi := node as MeshInstance3D
		mi.material_override = mat
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for child in node.get_children():
		_apply_material_recursive(child, mat)


## Applies Image 2's Painterly Anime Jade-Teal Storm Dragon shader per anatomical part:
##   - Body / Head / Forelimbs: opaque jade-turquoise with crisp 4K painted scales & dark teal-blue underside
##   - Wind_Mane: luminous silky seafoam-mint/white flowing energy feathers
##   - Horns_Crest / Claws: glowing electric royal-blue & indigo antlers/talons
##   - Teeth / Mouth / Eyes: crisp white fangs, dark throat, blazing cyan-white eyes
func _style_solid_dragon(root: Node) -> void:
	var scale_ao: Texture2D = load(DRAGON_SCALE_AO_PATH) if ResourceLoader.exists(DRAGON_SCALE_AO_PATH) else null
	var scale_norm: Texture2D = load(DRAGON_SCALE_NORMAL_PATH) if ResourceLoader.exists(DRAGON_SCALE_NORMAL_PATH) else null

	var m_body := _make_jade_mat(Color("06304A"), Color("14A8A2"), Color("64F2E4"), Color("28A8FF"), scale_ao, scale_norm, 1.0, 0.85, 0.88, 0.78)
	var m_mane := _make_jade_mat(Color("0B5868"), Color("4AEAD8"), Color("C4FFFA"), Color("48C4FF"), null, null, 0.0, 1.0, 1.05, 0.65)
	var m_horns := _make_jade_mat(Color("121D6B"), Color("2852EC"), Color("6E92FF"), Color("4AB0FF"), null, null, 0.0, 1.0, 1.12, 0.95)
	var m_mouth := _make_jade_mat(Color("041422"), Color("062030"), Color("0B3042"), Color("12445C"), null, null, 0.0, 1.0, 0.85, 0.0)
	var m_teeth := _make_jade_mat(Color("88D8E0"), Color("D8FFFC"), Color("FFFFFF"), Color("A4FFFF"), null, null, 0.0, 1.0, 1.35, 0.4)
	var m_eyes := _make_jade_mat(Color("78FAFF"), Color("C8FFFF"), Color("FFFFFF"), Color("FFFFFF"), null, null, 0.0, 1.0, 2.2, 0.8)
	_apply_solid_dragon_recursive(root, m_body, m_body, m_horns, m_mane, m_mouth, m_teeth, m_eyes)


static func _make_jade_mat(
	underside: Color,
	mid_t: Color,
	mint: Color,
	rim: Color,
	ao_tex: Texture2D,
	norm_tex: Texture2D,
	use_sc: float,
	tile: float,
	bright: float,
	rim_str: float
) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = JADE_DRAGON_SHADER
	mat.set_shader_parameter("underside_color", underside)
	mat.set_shader_parameter("mid_teal", mid_t)
	mat.set_shader_parameter("bright_mint", mint)
	mat.set_shader_parameter("rim_blue", rim)
	mat.set_shader_parameter("use_scales", use_sc)
	mat.set_shader_parameter("scale_tiling", tile)
	mat.set_shader_parameter("brightness", bright)
	mat.set_shader_parameter("rim_strength", rim_str)
	mat.set_shader_parameter("fade_alpha", 1.0)
	if ao_tex != null:
		mat.set_shader_parameter("scale_ao_tex", ao_tex)
	if norm_tex != null:
		mat.set_shader_parameter("scale_normal_tex", norm_tex)
	return mat


static func _apply_solid_dragon_recursive(
	node: Node,
	m_core: Material,
	m_scale: Material,
	m_horns: Material,
	m_mane: Material,
	m_mouth: Material,
	m_teeth: Material,
	m_eyes: Material
) -> void:
	if node is MeshInstance3D:
		var mi := node as MeshInstance3D
		var n := String(mi.name).to_lower()
		if n.contains("eye_socket") or n.contains("horn") or n.contains("claw"):
			mi.material_override = m_horns
		elif n.contains("eye"):
			mi.material_override = m_eyes
		elif n.contains("teeth"):
			mi.material_override = m_teeth
		elif n.contains("mouth"):
			mi.material_override = m_mouth
		elif n.contains("mane"):
			mi.material_override = m_mane
		elif n.contains("scale") or n.contains("spine"):
			mi.material_override = m_scale
		else:
			mi.material_override = m_core
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	for child in node.get_children():
		_apply_solid_dragon_recursive(child, m_core, m_scale, m_horns, m_mane, m_mouth, m_teeth, m_eyes)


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


static func _petal_burst(parent: Node, center: Vector3, radius: float, color: Color, amount: int, lifetime: float) -> void:
	var p := FxKit.Burst.new()
	p.amount = amount
	p.lifetime = lifetime
	p.explosiveness = 0.25
	p.additive = false
	p.color = Color(color.r, color.g, color.b, 0.92)
	p.end_color = Color(color.r, color.g, color.b, 0.0)
	p.size = 0.15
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


## Coiled eastern-dragon tube mesh (tail at bottom, roaring head crest at top).
static func _dragon_mesh(coil_radius: float, height: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var segs := 56
	var sides := 10
	var turns := 1.45
	var spine: Array[Vector3] = []
	var radii: Array[float] = []
	for i in segs + 1:
		var t := float(i) / segs
		var a := t * TAU * turns
		var r := coil_radius * lerpf(1.05, 0.42, t)
		var y := t * height + sin(t * PI * 3.0) * 0.18
		spine.append(Vector3(cos(a) * r, y, sin(a) * r))
		# Slender tail, thick torso, flared dragon head near t = 0.92, tapered snout tip.
		var thickness := 0.46 * sin(clampf(t, 0.0, 1.0) * PI)
		if t > 0.82:
			thickness = lerpf(0.32, 0.56, sin((t - 0.82) / 0.18 * PI))
		radii.append(maxf(thickness, 0.05))

	for i in segs:
		var t0 := float(i) / segs
		var t1 := float(i + 1) / segs
		var fwd0 := (spine[mini(i + 1, segs)] - spine[maxi(i - 1, 0)]).normalized()
		var fwd1 := (spine[mini(i + 2, segs)] - spine[i]).normalized()
		var right0 := fwd0.cross(Vector3.UP).normalized()
		if right0.length() < 0.1:
			right0 = Vector3.RIGHT
		var up0 := right0.cross(fwd0).normalized()
		var right1 := fwd1.cross(Vector3.UP).normalized()
		if right1.length() < 0.1:
			right1 = Vector3.RIGHT
		var up1 := right1.cross(fwd1).normalized()
		for s in sides:
			var u0 := float(s) / sides
			var u1 := float(s + 1) / sides
			var ang0 := u0 * TAU
			var ang1 := u1 * TAU
			var p00 := spine[i] + (right0 * cos(ang0) + up0 * sin(ang0)) * radii[i]
			var p10 := spine[i] + (right0 * cos(ang1) + up0 * sin(ang1)) * radii[i]
			var p11 := spine[i + 1] + (right1 * cos(ang1) + up1 * sin(ang1)) * radii[i + 1]
			var p01 := spine[i + 1] + (right1 * cos(ang0) + up1 * sin(ang0)) * radii[i + 1]
			st.set_uv(Vector2(t0, u0)); st.add_vertex(p00)
			st.set_uv(Vector2(t0, u1)); st.add_vertex(p10)
			st.set_uv(Vector2(t1, u1)); st.add_vertex(p11)
			st.set_uv(Vector2(t0, u0)); st.add_vertex(p00)
			st.set_uv(Vector2(t1, u1)); st.add_vertex(p11)
			st.set_uv(Vector2(t1, u0)); st.add_vertex(p01)
		# Dorsal spine fin ribbon (UV.y > 1.0 triggers glowing fin mode in spirit_body.gdshader).
		if i > 6 and i < segs - 2:
			var f0 := spine[i] + up0 * radii[i]
			var f1 := spine[i + 1] + up1 * radii[i + 1]
			var fin_h := 0.34 if i > segs - 10 else 0.22
			var g0 := f0 + up0 * fin_h
			var g1 := f1 + up1 * fin_h
			st.set_uv(Vector2(t0, 1.1)); st.add_vertex(f0)
			st.set_uv(Vector2(t1, 1.1)); st.add_vertex(f1)
			st.set_uv(Vector2(t1, 1.6)); st.add_vertex(g1)
			st.set_uv(Vector2(t0, 1.1)); st.add_vertex(f0)
			st.set_uv(Vector2(t1, 1.6)); st.add_vertex(g1)
			st.set_uv(Vector2(t0, 1.6)); st.add_vertex(g0)

	st.generate_normals()
	return st.commit()
