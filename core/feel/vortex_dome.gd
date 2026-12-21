class_name VortexDome
extends Node3D
## Spiraling Tempest (RMB): a roaring turquoise-cyan swirling cyclone eye orbited by
## two high-quality 3D Storm Dragons (StormDragonEntity) trailing crackling lightning.
## Purely visual: pull and damage stay in gameplay.

const SHADER := preload("res://core/feel/shaders/wind_streak.gdshader")
const SWIRL_SHADER := preload("res://core/feel/shaders/floor_swirl.gdshader")
const WIND_ARC_SHADER := preload("res://core/feel/shaders/phantom_wind_arc.gdshader")
const VORTEX_FLIPBOOK_PATH := "res://assets/vfx/flipbooks/storm_vortex_4x4.png"
const GROW_TIME := 0.16
const FADE_TIME := 0.32

var _radius := 3.0
var _duration := 2.0
var _age := 0.0
var _color := Color.CYAN
var _core := Color.WHITE
var _lightning := Color(0.0, 0.0, 0.0, 0.0)
var _materials: Array[ShaderMaterial] = []
var _arc_mats: Array[ShaderMaterial] = []
var _shells: Array[Node3D] = []
var _dragons_root: Node3D
var _dragons: Array[StormDragonEntity] = []
var _wind_swirls: Array[Dictionary] = []
var _light: OmniLight3D
var _arc_timer := 0.0
var _burst_done := false


## center: floor point. radius: the vortex reach in metres. lightning: fork colour.
static func spawn(parent: Node, center: Vector3, radius: float, duration: float, color: Color, core: Color,
		lightning: Color = Color(0.0, 0.0, 0.0, 0.0)) -> VortexDome:
	var fx := VortexDome.new()
	fx._radius = radius
	fx._duration = maxf(duration, GROW_TIME + FADE_TIME)
	fx._color = color
	fx._core = core
	fx._lightning = lightning
	parent.add_child(fx)
	fx.global_position = center + Vector3.UP * FxKit.FLOOR_LIFT

	var storm_blue := Color(0.06, 0.36, 0.98)
	var deep_cobalt := Color(0.015, 0.08, 0.44)
	var elec_white := Color(0.84, 0.94, 1.0)

	# 1. Roaring central electric storm cyclone eye
	for i in 2:
		var shell := Node3D.new()
		fx.add_child(shell)
		var mat := FxKit.shader_material(SHADER, {
			"color": storm_blue if i == 0 else deep_cobalt.lerp(storm_blue, 0.6),
			"core_color": elec_white,
			"energy": 1.45 - i * 0.20,
			"core_energy": 2.2,
			"slant": 1.2 + i * 0.7,
			"rows": 5.0 + i * 2.0,
			"streak_length": 2.8,
			"scroll": 2.4 + i * 1.4,
			"fade_low": 0.04,
			"fade_high": 0.55,
			"fresnel": 0.35,
			"gaps": 0.34,
			"seed": randf() * 10.0,
		})
		var r := radius * (0.46 - i * 0.15)
		FxKit.mesh_node(shell, FxKit.dome(r, r * (0.65 + i * 0.22), 36, 10), mat)
		fx._materials.append(mat)
		fx._shells.append(shell)

	# 2. Stacked swirling electric storm-blue spiral wind ribbons forming the eye
	for i in 4:
		var ring_node := Node3D.new()
		ring_node.position = Vector3(0.0, 0.12 + float(i) * 0.18, 0.0)
		ring_node.rotation_degrees = Vector3(-90.0 + float(i % 2) * 6.0, float(i) * 90.0, 0.0)
		fx.add_child(ring_node)
		var r_in := radius * (0.16 + float(i) * 0.07)
		var r_out := r_in + radius * 0.22
		var rmesh := VoidVortex._build_spiral_ribbon(r_in, r_out, 0.0, TAU * 0.82, 0.30 + float(i) * 0.05, 0.06, 30, 0.16 * float(i), 0.0)
		var amat := ShaderMaterial.new()
		amat.shader = WIND_ARC_SHADER
		amat.set_shader_parameter("base_color", storm_blue)
		amat.set_shader_parameter("core_color", elec_white)
		amat.set_shader_parameter("emission_strength", 2.0 - float(i) * 0.12)
		amat.set_shader_parameter("scroll_speed", 6.2 + float(i) * 0.8)
		amat.set_shader_parameter("opacity", 0.86 - float(i) * 0.08)
		amat.set_shader_parameter("fade_alpha", 1.0)
		fx._arc_mats.append(amat)
		FxKit.mesh_node(ring_node, rmesh, amat)
		fx._wind_swirls.append({"node": ring_node, "speed": 6.4 - float(i) * 0.75})

	# 3. Floor swirl + optional flipbook + 3D running ground lightning
	var swirl := FxKit.shader_material(SWIRL_SHADER, {"color": storm_blue, "core_color": elec_white, "energy": 1.2, "arms": 7.0, "seed": randf()})
	FxKit.mesh_node(fx, FxKit.floor_quad(radius * 1.85), swirl)
	fx._materials.append(swirl)
	GroundLightning.spawn_disc(parent, center, radius * 0.92, fx._duration, Color(0.45, 0.72, 1.0), false)
	if ResourceLoader.exists(VORTEX_FLIPBOOK_PATH):
		FlipbookBurst.spawn_floor(parent, center, load(VORTEX_FLIPBOOK_PATH), radius * 1.75, fx._duration, storm_blue.lerp(elec_white, 0.25), 1.15, true)

	# 4. Twin Smaller, Tightly Coiled Electric Storm Dragons hugging the cyclone eye
	fx._dragons_root = Node3D.new()
	fx.add_child(fx._dragons_root)
	var dragon_scale := clampf(radius / 3.9, 0.62, 1.45)
	for i in 2:
		var dragon := StormDragonEntity.create_coiled(
			radius * 0.56,
			PI * 1.06,
			dragon_scale,
			1.0,
			deep_cobalt,
			storm_blue,
			elec_white,
			0.72 * clampf(dragon_scale, 0.75, 1.35),
			0.18
		)
		dragon.rotation.y = PI * float(i)
		fx._dragons_root.add_child(dragon)
		fx._dragons.append(dragon)

		# Sleek electric wake ribbon tightly trailing each dragon
		var wake_node := Node3D.new()
		wake_node.rotation_degrees = Vector3(-90.0, float(i) * 180.0, 0.0)
		wake_node.position = Vector3(0.0, 0.36, 0.0)
		fx._dragons_root.add_child(wake_node)
		var wmesh := VoidVortex._build_spiral_ribbon(
			radius * 0.46, radius * 0.72,
			-PI * 1.12, -0.06,
			0.30 * dragon_scale, 0.05,
			28, 0.25 * float(i), 0.0
		)
		var wmat := ShaderMaterial.new()
		wmat.shader = WIND_ARC_SHADER
		wmat.set_shader_parameter("base_color", storm_blue)
		wmat.set_shader_parameter("core_color", elec_white)
		wmat.set_shader_parameter("emission_strength", 2.2)
		wmat.set_shader_parameter("scroll_speed", 6.8)
		wmat.set_shader_parameter("opacity", 0.68)
		wmat.set_shader_parameter("fade_alpha", 1.0)
		fx._arc_mats.append(wmat)
		FxKit.mesh_node(wake_node, wmesh, wmat)

	fx._light = OmniLight3D.new()
	fx._light.light_color = storm_blue
	fx._light.light_energy = 2.4
	fx._light.omni_range = radius + 2.8
	fx._light.shadow_enabled = false
	fx._light.position.y = 1.25
	fx.add_child(fx._light)

	var s := FxKit.Burst.new()
	s.amount = 24
	s.lifetime = fx._duration
	s.explosiveness = 0.2
	s.color = FxKit.hdr(core, 2.2)
	s.end_color = Color(color.r, color.g, color.b, 0.0)
	s.size = 0.075
	s.shape = 1
	s.radius = radius * 0.88
	s.direction = Vector3.UP
	s.spread = 18.0
	s.speed_min = 0.5
	s.speed_max = 1.5
	s.orbit = 0.85
	s.radial_accel = -1.6
	s.gravity = Vector3.ZERO
	s.damping = 0.25
	FxKit.burst(parent, fx.global_position + Vector3.UP * 0.25, s)
	return fx


func _process(delta: float) -> void:
	_age += delta
	_shells[0].rotation.y -= delta * 4.5
	_shells[1].rotation.y -= delta * 7.2
	for sw in _wind_swirls:
		var n: Node3D = sw["node"]
		n.rotation.y -= delta * float(sw["speed"])
	if _dragons_root:
		# Rotate head-first around the cyclone eye with subtle sinuous vertical breathing
		_dragons_root.rotation.y -= delta * 4.6
		_dragons_root.position.y = sin(_age * 5.2) * 0.09
	var grow := ease(clampf(_age / GROW_TIME, 0.0, 1.0), 0.3)
	var fade := 1.0 - clampf((_age - (_duration - FADE_TIME)) / FADE_TIME, 0.0, 1.0)
	scale = Vector3(lerpf(0.32, 1.0, grow), lerpf(0.22, 1.0, grow), lerpf(0.32, 1.0, grow))
	for mat in _materials:
		mat.set_shader_parameter("fade", fade * grow)
	for amat in _arc_mats:
		amat.set_shader_parameter("fade_alpha", fade * grow)
	for d in _dragons:
		d.set_fade(fade * grow)
	_light.light_energy = lerpf(_light.light_energy, 1.8 * fade, 0.2)
	if _lightning.a > 0.0 and fade > 0.25:
		_arc_timer -= delta
		if _arc_timer <= 0.0:
			_arc_timer = randf_range(0.055, 0.11)
			_fork()
	if not _burst_done and _age >= _duration - FADE_TIME:
		_burst_done = true
		BurstEffect.ring(get_parent(), global_position, _radius * 1.10, _core, 0.26)
		BurstEffect.ball(get_parent(), global_position + Vector3.UP * 0.6, _radius * 0.42, _color, 0.2)
		FxKit.flash_light(get_parent(), global_position + Vector3.UP * 1.0, _core, 3.2, _radius + 3.0, 0.25)
	if _age >= _duration:
		queue_free()


func _fork() -> void:
	var c := global_position
	var a := randf() * TAU
	var b := a + randf_range(0.9, 2.2)
	var r := _radius * randf_range(0.62, 0.98)
	var from := c + Vector3(cos(a) * r, randf_range(0.35, 0.95), sin(a) * r)
	var to := c + Vector3(cos(b) * r, randf_range(0.18, 0.78), sin(b) * r)
	LightningArc.spawn(get_parent(), from, to, _lightning, 0.11, 0.06, 0.26)
	_light.light_energy = 3.2
