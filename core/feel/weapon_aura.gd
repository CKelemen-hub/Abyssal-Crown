class_name WeaponAura
extends Node3D
## Reusable infused weapon aura (from stitch_katana_infused.jpg & shadow_dagger_vfx.mp4):
## dark rising shadow-corrosion smoke wisps, crimson/violet embers, a soft blade light,
## and crackling lightning arcs jumping along the blade length when infused.
## Attach as a child of any weapon root whose blade runs along local +Y (or custom `axis`).

var blade_start := Vector3(0.0, 0.18, 0.0)
var blade_end := Vector3(0.0, 1.02, 0.05)
var lightning_color := Color(1.0, 0.16, 0.28)
var smoke_color := Color(0.08, 0.02, 0.04, 0.78)
var infused := false:
	set(value):
		infused = value
		_sync_state()

var _smoke: GPUParticles3D
var _embers: GPUParticles3D
var _light: OmniLight3D
var _arc_timer := 0.0


static func attach(weapon: Node3D, p_blade_start: Vector3 = Vector3(0.0, 0.18, 0.0),
		p_blade_end: Vector3 = Vector3(0.0, 1.02, 0.05),
		p_lightning: Color = Color(1.0, 0.16, 0.28),
		p_smoke: Color = Color(0.08, 0.02, 0.04, 0.78),
		start_infused: bool = false) -> WeaponAura:
	var fx := WeaponAura.new()
	fx.blade_start = p_blade_start
	fx.blade_end = p_blade_end
	fx.lightning_color = p_lightning
	fx.smoke_color = p_smoke
	weapon.add_child(fx)
	fx.infused = start_infused
	return fx


func _ready() -> void:
	var mid := blade_start.lerp(blade_end, 0.5)
	var half_len := blade_start.distance_to(blade_end) * 0.45

	# Dark rising shadow-corrosion smoke drifting off the blade.
	_smoke = _make_particles(18, 0.55, false, smoke_color, Color(smoke_color.r, smoke_color.g, smoke_color.b, 0.0),
		0.18, 0.42, mid, Vector3(0.04, half_len, 0.04), 0.35, 1.1)
	add_child(_smoke)

	# Glowing crimson/violet embers drifting along the blade.
	_embers = _make_particles(16, 0.45, true, FxKit.hdr(lightning_color, 3.0), Color(lightning_color.r, lightning_color.g, lightning_color.b, 0.0),
		0.055, 0.02, mid, Vector3(0.05, half_len, 0.05), 0.5, 1.5)
	add_child(_embers)

	_light = OmniLight3D.new()
	_light.light_color = lightning_color
	_light.light_energy = 0.6
	_light.omni_range = 2.2
	_light.shadow_enabled = false
	_light.position = mid
	add_child(_light)
	_sync_state()


func _sync_state() -> void:
	if _smoke:
		_smoke.emitting = infused
	if _embers:
		_embers.emitting = true
		_embers.amount_ratio = 1.0 if infused else 0.35
	if _light:
		_light.light_energy = 2.4 if infused else 0.55
		_light.omni_range = 3.2 if infused else 1.8


func _process(delta: float) -> void:
	if not infused:
		return
	_arc_timer -= delta
	if _arc_timer <= 0.0:
		_arc_timer = randf_range(0.05, 0.11)
		_spawn_blade_arc()


func _spawn_blade_arc() -> void:
	var host := get_tree().current_scene
	if host == null:
		return
	var t0 := randf_range(0.0, 0.55)
	var t1 := clampf(t0 + randf_range(0.28, 0.55), 0.0, 1.0)
	var a := to_global(blade_start.lerp(blade_end, t0))
	var b := to_global(blade_start.lerp(blade_end, t1))
	var jitter := Vector3(randf_range(-0.08, 0.08), randf_range(-0.08, 0.08), randf_range(-0.08, 0.08))
	LightningArc.spawn(host, a + jitter, b - jitter, lightning_color.lerp(Color.WHITE, 0.35), 0.11, 0.032, 0.12)


func _make_particles(amount: int, lifetime: float, additive: bool, start_col: Color, end_col: Color,
		size_start: float, size_end: float, offset: Vector3, box: Vector3,
		speed_min: float, speed_max: float) -> GPUParticles3D:
	var p := GPUParticles3D.new()
	p.amount = amount
	p.lifetime = lifetime
	p.preprocess = 0.0
	p.position = offset
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = box
	pm.direction = Vector3.UP
	pm.spread = 35.0
	pm.initial_velocity_min = speed_min
	pm.initial_velocity_max = speed_max
	pm.gravity = Vector3(0.0, 0.6, 0.0)
	pm.damping_min = 1.0
	pm.damping_max = 2.0
	var grad := Gradient.new()
	grad.set_color(0, start_col)
	grad.set_color(1, end_col)
	var gtex := GradientTexture1D.new()
	gtex.gradient = grad
	pm.color_ramp = gtex
	if absf(size_end - size_start) > 0.001:
		var curve := Curve.new()
		curve.add_point(Vector2(0.0, 1.0))
		curve.add_point(Vector2(1.0, size_end / maxf(size_start, 0.001)))
		var ctex := CurveTexture.new()
		ctex.curve = curve
		pm.scale_curve = ctex
	p.process_material = pm

	var q := QuadMesh.new()
	q.size = Vector2.ONE * size_start
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD if additive else BaseMaterial3D.BLEND_MODE_MIX
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	mat.vertex_color_use_as_albedo = true
	mat.albedo_texture = FxKit.soft_dot()
	mat.disable_fog = true
	q.material = mat
	p.draw_pass_1 = q
	return p
