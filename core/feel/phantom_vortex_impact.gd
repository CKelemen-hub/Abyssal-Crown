class_name PhantomVortexImpact
extends Node3D
## Real-time Godot 4 Phantom Vortex Impact VFX (Susanoo + Wife coordinated ability).
##   1. `spawn_sphere()` — Dense, luminous cyan-blue 3D energy sphere with criss-crossing white
##                         wind filaments & tight translucent crescent wind arcs held between
##                         Susanoo's and his wife's palms.
##   2. `launch_burst()` — Directional blink-jump burst & wind trail.
##   3. `impact()`       — Heavy-impact volumetric anime Vortex Dome:
##                         - Explosive pop-in with overshoot shockwave rings & debris burst.
##                         - Uncharged: pure electric cyan-blue storm dome + black scorch base.
##                         - Full charge: ionized magenta-pink rim, swirling purple wind at the
##                           bottom fading into pitch-black ink spikes, plus crackling purple
##                           lightning arcing through the vortex.

const SPHERE_SHADER := preload("res://core/feel/shaders/phantom_sphere.gdshader")
const WIND_ARC_SHADER := preload("res://core/feel/shaders/phantom_wind_arc.gdshader")
const DOME_SHADER := preload("res://core/feel/shaders/phantom_dome.gdshader")

const WIND_CYAN := Color(0.18, 0.82, 1.0, 1.0)
const WIND_SILVER := Color(0.86, 0.96, 1.0, 1.0)
const WIND_WHITE := Color(1.0, 1.0, 1.0, 1.0)
const ION_MAGENTA := Color(0.96, 0.18, 0.82, 1.0)
const PURPLE_WIND := Color(0.56, 0.14, 0.96, 1.0)
const PURPLE_LIGHTNING := Color(0.76, 0.28, 1.0, 1.0)

enum Mode { SPHERE, IMPACT }

var _mode := Mode.IMPACT
var _anchor: Node3D
var _local_offset := Vector3.ZERO
var _age := 0.0
var _duration := 2.1
var _charge_time := 0.4
var _charge_ratio := 0.0
var _ion_mix := 0.0
var _base_scale := 1.0
var _layers: Array[Dictionary] = []
var _flash_layers: Array[Dictionary] = []
var _sphere_mat: ShaderMaterial
var _dome_mats: Array[ShaderMaterial] = []
var _arc_mats: Array[ShaderMaterial] = []
var _flash_mats: Array[StandardMaterial3D] = []
var _core_mat: StandardMaterial3D
var _scorch_mat: StandardMaterial3D
var _ink_mat: StandardMaterial3D
var _light: OmniLight3D


## Phase 1: Spawns the luminous 3D Wind Sphere anchored between Susanoo & his wife's palms.
static func spawn_sphere(
	parent: Node,
	anchor: Node3D,
	local_offset: Vector3,
	charge_time: float = 0.4
) -> PhantomVortexImpact:
	var fx := PhantomVortexImpact.new()
	fx.name = "PhantomWindSphere"
	fx._mode = Mode.SPHERE
	fx._anchor = anchor
	fx._local_offset = local_offset
	fx._charge_time = maxf(charge_time, 0.1)
	fx._duration = 4.0
	parent.add_child(fx)
	if anchor != null and is_instance_valid(anchor):
		fx.global_position = anchor.global_transform * local_offset
	fx._build_sphere()
	return fx


## Phase 2: Directional blink-jump displacement burst & wind streaks from `from` to `to`.
static func launch_burst(parent: Node, from: Vector3, to: Vector3) -> void:
	if parent == null:
		return
	BurstEffect.ring(parent, Vector3(from.x, 0.15, from.z), 2.4, WIND_CYAN, 0.28)
	BurstEffect.ball(parent, from + Vector3.UP * 1.1, 0.72, WIND_WHITE, 0.18)
	WindCyclone.trail(parent, from, to, 0.90, WIND_CYAN, WIND_SILVER, 0.20, 0.45, 1.15, WIND_WHITE)


## Phase 3: Heavy-impact volumetric anime Vortex Dome with swirling bottom purple wind,
## pitch-black base crater spikes, and crackling purple lightning.
static func impact(
	parent: Node,
	center: Vector3,
	radius: float = 4.6,
	duration: float = 2.1,
	charge_level: float = 0.0
) -> PhantomVortexImpact:
	var fx := PhantomVortexImpact.new()
	fx.name = "PhantomVortexImpact"
	fx._mode = Mode.IMPACT
	fx._duration = maxf(duration, 0.75)
	fx._charge_ratio = clampf(charge_level, 0.0, 1.0)
	fx._ion_mix = smoothstep(0.55, 0.96, fx._charge_ratio)
	fx._base_scale = maxf(radius / 4.2, 0.55)
	parent.add_child(fx)
	fx.global_position = Vector3(center.x, center.y, center.z)
	fx._build_impact(radius)

	# Heavy impact slam: blinding core flash + crackling cyan & purple ground lightning (no flat outline ring)
	BurstEffect.ball(parent, Vector3(center.x, center.y + 0.75 * fx._base_scale, center.z), 2.15 * fx._base_scale, WIND_WHITE, 0.20)
	GroundLightning.spawn_disc(parent, Vector3(center.x, center.y, center.z), radius * 1.04, minf(duration, 1.85), WIND_CYAN, false)
	GroundLightning.spawn_disc(parent, Vector3(center.x, center.y + 0.18, center.z), radius * 0.86, minf(duration, 1.75), PURPLE_LIGHTNING, false)
	return fx


## Updates live charge progress (0.0 -> 1.0) while Susanoo & his wife build the sphere.
func set_charge_ratio(ratio: float) -> void:
	_charge_ratio = clampf(ratio, 0.0, 1.0)


## Releases the held Wind Sphere when Susanoo slams it into the ground.
func release_into_impact() -> void:
	queue_free()


func _build_sphere() -> void:
	# 1. Focused white-cyan inner core sphere
	var inner := MeshInstance3D.new()
	var isp := SphereMesh.new()
	isp.radius = 0.18
	isp.height = 0.36
	isp.radial_segments = 32
	isp.rings = 18
	inner.mesh = isp
	inner.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_core_mat = StandardMaterial3D.new()
	_core_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_core_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_core_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	_core_mat.albedo_color = Color(0.76, 0.96, 1.0, 0.82)
	_core_mat.emission_enabled = true
	_core_mat.emission = Color(0.55, 0.92, 1.0)
	_core_mat.emission_energy_multiplier = 1.75
	inner.material_override = _core_mat
	add_child(inner)

	# 2. High-res dense azure-cyan sphere with turbulent criss-crossing white filaments
	var outer := MeshInstance3D.new()
	var osp := SphereMesh.new()
	osp.radius = 0.45
	osp.height = 0.90
	osp.radial_segments = 48
	osp.rings = 28
	outer.mesh = osp
	outer.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_sphere_mat = ShaderMaterial.new()
	_sphere_mat.shader = SPHERE_SHADER
	_sphere_mat.set_shader_parameter("charge_level", 0.0)
	_sphere_mat.set_shader_parameter("fade_alpha", 1.0)
	outer.material_override = _sphere_mat
	add_child(outer)
	_layers.append({"node": outer, "axis": Vector3(0.35, 1.0, 0.25).normalized(), "speed": 4.4})

	# 3. 5 tight translucent pale-blue/white crescent wind arcs hugging the sphere
	for i in 5:
		var layer := Node3D.new()
		layer.rotation_degrees = Vector3(float(i) * 42.0 - 65.0, float(i) * 58.0, float(i) * 28.0)
		add_child(layer)
		var r_in := 0.49 + float(i % 3) * 0.06
		var r_out := r_in + 0.22
		var mesh := VoidVortex._build_spiral_ribbon(r_in, r_out, 0.0, TAU * 0.62, 0.16, 0.03, 28, 0.15 * float(i), 0.0)
		var amat := _make_wind_arc_mat(Color(0.66, 0.90, 1.0, 1.0), WIND_WHITE, 1.85, 5.2, 0.65)
		layer.add_child(_make_mesh(mesh, amat))
		_layers.append({
			"node": layer,
			"axis": Vector3(0.15, 0.25, 1.0).normalized(),
			"speed": (6.2 + float(i) * 1.4) * (1.0 if i % 2 == 0 else -1.0),
		})

	# 4. Inward-spiraling icy-white wind sparks around the joined palms
	var parts := GPUParticles3D.new()
	parts.amount = 22
	parts.lifetime = 0.48
	parts.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var pmat := ParticleProcessMaterial.new()
	pmat.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	pmat.emission_sphere_radius = 0.95
	pmat.gravity = Vector3.ZERO
	pmat.radial_accel_min = -5.5
	pmat.radial_accel_max = -2.8
	pmat.orbit_velocity_min = 1.4
	pmat.orbit_velocity_max = 2.6
	pmat.scale_min = 0.025
	pmat.scale_max = 0.065
	pmat.color = WIND_SILVER
	parts.process_material = pmat
	var dot := SphereMesh.new()
	dot.radius = 0.35
	dot.height = 0.7
	var dmat := StandardMaterial3D.new()
	dmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	dmat.albedo_color = WIND_WHITE * 3.0
	dot.material = dmat
	parts.draw_pass_1 = dot
	add_child(parts)

	_light = OmniLight3D.new()
	_light.light_color = WIND_CYAN
	_light.light_energy = 2.8
	_light.omni_range = 4.6
	_light.shadow_enabled = false
	add_child(_light)
	scale = Vector3.ONE * 0.45


func _build_impact(radius: float) -> void:
	var dome_r := radius * 0.78

	# 0. Pitch-black scorch crater floor disc at the very bottom
	_scorch_mat = StandardMaterial3D.new()
	_scorch_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_scorch_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_scorch_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	_scorch_mat.albedo_color = Color(0.01, 0.008, 0.02, 0.94)
	var scorch_mi := _make_mesh(_build_flat_ring(0.0, dome_r * 1.02, 48), _scorch_mat)
	scorch_mi.position = Vector3(0.0, 0.025, 0.0)
	add_child(scorch_mi)

	# 1. Focused white-cyan inner core dome
	var inner_dome := MeshInstance3D.new()
	var isp := SphereMesh.new()
	isp.radius = dome_r * 0.44
	isp.height = dome_r * 0.78
	isp.radial_segments = 36
	isp.rings = 20
	inner_dome.mesh = isp
	inner_dome.position = Vector3(0.0, dome_r * 0.08, 0.0)
	inner_dome.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_core_mat = StandardMaterial3D.new()
	_core_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_core_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_core_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	_core_mat.cull_mode = BaseMaterial3D.CULL_BACK
	_core_mat.albedo_color = Color(0.78, 0.96, 1.0, 0.78)
	_core_mat.emission_enabled = true
	_core_mat.emission = Color(0.68, 0.95, 1.0)
	_core_mat.emission_energy_multiplier = 2.15
	inner_dome.material_override = _core_mat
	add_child(inner_dome)

	# 2a. Counter-rotating inner turbulent plasma shell (3D parallax depth)
	var mid_dome := MeshInstance3D.new()
	var msp := SphereMesh.new()
	msp.radius = dome_r * 0.88
	msp.height = dome_r * 1.52
	msp.radial_segments = 48
	msp.rings = 28
	mid_dome.mesh = msp
	mid_dome.position = Vector3(0.0, dome_r * 0.12, 0.0)
	mid_dome.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mid_mat := ShaderMaterial.new()
	mid_mat.shader = DOME_SHADER
	mid_mat.set_shader_parameter("impact_flash", 1.0)
	mid_mat.set_shader_parameter("charge_level", _charge_ratio)
	mid_mat.set_shader_parameter("fade_alpha", 1.0)
	mid_mat.set_shader_parameter("layer_opacity", 0.78)
	mid_dome.material_override = mid_mat
	_dome_mats.append(mid_mat)
	add_child(mid_dome)
	_layers.append({"node": mid_dome, "axis": Vector3.UP, "speed": -2.6})

	# 2b. High-res 64x36 Main 3D Anime Vortex Impact Dome
	var main_dome := MeshInstance3D.new()
	var dsp := SphereMesh.new()
	dsp.radius = dome_r
	dsp.height = dome_r * 1.72
	dsp.radial_segments = 64
	dsp.rings = 36
	main_dome.mesh = dsp
	main_dome.position = Vector3(0.0, dome_r * 0.14, 0.0)
	main_dome.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var outer_mat := ShaderMaterial.new()
	outer_mat.shader = DOME_SHADER
	outer_mat.set_shader_parameter("impact_flash", 1.0)
	outer_mat.set_shader_parameter("charge_level", _charge_ratio)
	outer_mat.set_shader_parameter("fade_alpha", 1.0)
	outer_mat.set_shader_parameter("layer_opacity", 0.96)
	main_dome.material_override = outer_mat
	_dome_mats.append(outer_mat)
	add_child(main_dome)
	_layers.append({"node": main_dome, "axis": Vector3.UP, "speed": 1.8})

	# 3. Swirling purple wind ribbons hugging the lower base (replaces the flat circle outline!)
	var low_wind_base := WIND_CYAN.lerp(PURPLE_WIND, 0.45 + 0.55 * _ion_mix)
	var low_wind_core := WIND_SILVER.lerp(PURPLE_LIGHTNING, 0.50 + 0.50 * _ion_mix)
	for i in 4:
		var wind_layer := Node3D.new()
		wind_layer.position = Vector3(0.0, 0.14 + float(i) * 0.14, 0.0)
		wind_layer.rotation_degrees = Vector3(-86.0 + float(i % 2) * 8.0, float(i) * 90.0, 0.0)
		add_child(wind_layer)
		var wmesh := VoidVortex._build_spiral_ribbon(
			dome_r * (0.86 + float(i) * 0.04), dome_r * (1.16 + float(i) * 0.06),
			0.0, TAU * 0.68,
			0.42 + float(i) * 0.08, 0.08,
			32, 0.18 * float(i), 0.0
		)
		var wmat := _make_wind_arc_mat(low_wind_base, low_wind_core, 1.9, 5.4, 0.72)
		wind_layer.add_child(_make_mesh(wmesh, wmat))
		_layers.append({"node": wind_layer, "axis": Vector3.UP, "speed": (4.8 - float(i) * 0.5) * (1.0 if i % 2 == 0 else -0.85)})

	# 4. Outer translucent vapor/wind cloud arcs framing the upper dome
	for i in 3:
		var cloud_layer := Node3D.new()
		cloud_layer.position = Vector3(0.0, dome_r * 0.24, 0.0)
		cloud_layer.rotation_degrees = Vector3(float(i) * 28.0 - 24.0, float(i) * 120.0, 14.0)
		add_child(cloud_layer)
		var cmesh := VoidVortex._build_spiral_ribbon(
			dome_r * 0.94, dome_r * 1.18,
			0.0, TAU * 0.56,
			dome_r * 0.28, 0.10,
			32, 0.12 * float(i), 0.0
		)
		var cmat := _make_wind_arc_mat(Color(0.84, 0.90, 0.96, 1.0), Color(0.96, 0.98, 1.0, 1.0), 1.25, 2.2, 0.36)
		cloud_layer.add_child(_make_mesh(cmesh, cmat))
		_layers.append({"node": cloud_layer, "axis": Vector3.UP, "speed": (1.5 + float(i) * 0.4) * (1.0 if i % 2 == 0 else -1.0)})

	# 5. Impact-Frame Crisp Orbital Energy Rings (whip fast during the slam flash)
	for i in 4:
		var ring_holder := Node3D.new()
		ring_holder.position = Vector3(0.0, dome_r * 0.34, 0.0)
		ring_holder.rotation_degrees = Vector3(18.0 + float(i) * 32.0, float(i) * 48.0, float(i) * 24.0 - 30.0)
		add_child(ring_holder)
		var tor := TorusMesh.new()
		var r_ring := dome_r * (0.96 + float(i) * 0.04)
		tor.inner_radius = maxf(r_ring - 0.045, 0.1)
		tor.outer_radius = r_ring
		tor.rings = 48
		tor.ring_segments = 6
		var rmat := StandardMaterial3D.new()
		rmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		rmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		rmat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		rmat.cull_mode = BaseMaterial3D.CULL_DISABLED
		rmat.albedo_color = Color(1.0, 0.99, 1.0, 0.95)
		rmat.emission_enabled = true
		rmat.emission = WIND_WHITE if i < 2 else WIND_CYAN.lerp(PURPLE_LIGHTNING, 0.45 + 0.55 * _ion_mix)
		rmat.emission_energy_multiplier = 4.6
		_flash_mats.append(rmat)
		var rmi := MeshInstance3D.new()
		rmi.mesh = tor
		rmi.material_override = rmat
		rmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		ring_holder.add_child(rmi)
		_flash_layers.append({"node": ring_holder, "axis": Vector3(0.2, 1.0, 0.3).normalized(), "speed": (11.0 + float(i) * 2.8) * (1.0 if i % 2 == 0 else -1.0)})

	# 6. Pure Pitch-Black Organic Jagged Anime Ink Crater Spikes at the very bottom
	_ink_mat = StandardMaterial3D.new()
	_ink_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_ink_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_ink_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	_ink_mat.albedo_color = Color(0.01, 0.008, 0.018, 0.98)
	var spikes_mi := _make_mesh(_build_ink_crater_ring(dome_r * 0.94, dome_r * 1.28, 72), _ink_mat)
	spikes_mi.position = Vector3(0.0, 0.045, 0.0)
	add_child(spikes_mi)

	# 7. High-velocity outward-ejecting glowing energy shards & purple/cyan sparks (capped at 36)
	var debris := GPUParticles3D.new()
	debris.amount = 36
	debris.lifetime = 0.72
	debris.one_shot = true
	debris.explosiveness = 0.92
	debris.position = Vector3(0.0, 0.45, 0.0)
	debris.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var pmat := ParticleProcessMaterial.new()
	pmat.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_RING
	pmat.emission_ring_axis = Vector3.UP
	pmat.emission_ring_radius = dome_r * 0.85
	pmat.emission_ring_inner_radius = dome_r * 0.30
	pmat.direction = Vector3(0.0, 0.65, 0.0)
	pmat.spread = 86.0
	pmat.initial_velocity_min = 7.5
	pmat.initial_velocity_max = 15.5
	pmat.gravity = Vector3(0.0, -9.5, 0.0)
	pmat.scale_min = 0.07
	pmat.scale_max = 0.19
	pmat.color = WIND_WHITE
	debris.process_material = pmat
	var shard := PrismMesh.new()
	shard.size = Vector3(0.24, 1.05, 0.18)
	var smat := StandardMaterial3D.new()
	smat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	smat.albedo_color = WIND_CYAN.lerp(PURPLE_LIGHTNING, 0.40 + 0.50 * _ion_mix) * 3.2
	shard.material = smat
	debris.draw_pass_1 = shard
	add_child(debris)

	_light = OmniLight3D.new()
	_light.light_color = WIND_CYAN.lerp(PURPLE_LIGHTNING, 0.25 + 0.35 * _ion_mix)
	_light.light_energy = 5.6
	_light.omni_range = radius * 2.6
	_light.shadow_enabled = false
	_light.position = Vector3(0.0, dome_r * 0.45, 0.0)
	add_child(_light)
	scale = Vector3(0.16, 0.10, 0.16)


func _process(delta: float) -> void:
	_age += delta
	if _age >= _duration:
		queue_free()
		return

	if _mode == Mode.SPHERE:
		if _anchor != null and is_instance_valid(_anchor):
			global_position = _anchor.global_transform * _local_offset
		var grow := clampf(_age / _charge_time, 0.0, 1.0)
		var pulse := 1.0 + sin(_age * (15.0 + _charge_ratio * 10.0)) * 0.06
		scale = Vector3.ONE * (lerpf(0.55, 1.42, clampf(grow * 0.50 + _charge_ratio * 0.70, 0.0, 1.0)) * pulse)
		if _sphere_mat:
			_sphere_mat.set_shader_parameter("charge_level", _charge_ratio)
		for layer in _layers:
			var n: Node3D = layer["node"]
			n.rotate(layer["axis"], float(layer["speed"]) * (1.0 + _charge_ratio * 0.9) * delta)
		if _light:
			_light.light_energy = lerpf(1.8, 4.4, _charge_ratio) * pulse
		return

	# IMPACT mode: explosive 0.08 s slam pop with 1.14 overshoot bounce -> snappier 0.42 s dissolve
	var pop := clampf(_age / 0.08, 0.0, 1.0)
	var ease_pop := 1.0 - pow(1.0 - pop, 4.0)
	var overshoot := 1.0 + sin(clampf((_age - 0.04) / 0.18, 0.0, 1.0) * PI) * 0.14
	var flash := clampf(1.0 - (_age / 0.36), 0.0, 1.0)
	var fade_out := clampf((_duration - _age) / 0.42, 0.0, 1.0)

	var s_xz := lerpf(0.22, 1.02, ease_pop) * overshoot * (1.0 + sin(_age * 16.0) * 0.025 * fade_out)
	var s_y := lerpf(0.14, 1.00, ease_pop) * (1.0 + flash * 0.12)
	scale = Vector3(s_xz, s_y, s_xz)

	for dm in _dome_mats:
		dm.set_shader_parameter("impact_flash", flash * flash)
		dm.set_shader_parameter("charge_level", _charge_ratio)
		dm.set_shader_parameter("fade_alpha", fade_out)

	if _core_mat:
		var core_a := (0.50 + flash * 0.36) * fade_out
		_core_mat.albedo_color = Color(0.80, 0.96, 1.0, core_a)
		_core_mat.emission_energy_multiplier = (1.65 + flash * 2.2) * fade_out

	for mat in _arc_mats:
		mat.set_shader_parameter("fade_alpha", fade_out)

	var ring_fade := clampf(1.0 - (_age / 0.42), 0.0, 1.0)
	for rmat in _flash_mats:
		rmat.albedo_color.a = ring_fade * 0.95
		rmat.emission_energy_multiplier = 4.6 * ring_fade

	if _scorch_mat:
		_scorch_mat.albedo_color.a = 0.94 * fade_out
	if _ink_mat:
		_ink_mat.albedo_color.a = 0.98 * fade_out

	for layer in _layers:
		var n: Node3D = layer["node"]
		n.rotate(layer["axis"], float(layer["speed"]) * delta)
	for fl in _flash_layers:
		var fn: Node3D = fl["node"]
		fn.visible = ring_fade > 0.01
		if fn.visible:
			fn.rotate(fl["axis"], float(fl["speed"]) * delta)

	if _light:
		_light.light_energy = (3.6 + flash * 4.4) * fade_out


func _make_wind_arc_mat(base_col: Color, core_col: Color, emission: float, scroll: float, opacity: float) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = WIND_ARC_SHADER
	mat.set_shader_parameter("base_color", base_col)
	mat.set_shader_parameter("core_color", core_col)
	mat.set_shader_parameter("emission_strength", emission)
	mat.set_shader_parameter("scroll_speed", scroll)
	mat.set_shader_parameter("opacity", opacity)
	mat.set_shader_parameter("fade_alpha", 1.0)
	_arc_mats.append(mat)
	return mat


## Procedural organic jagged black anime ink-spike crater ring hugging the dome base.
static func _build_ink_crater_ring(inner_r: float, outer_r: float, teeth: int) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var step := TAU / float(teeth)
	var base_outer := inner_r + (outer_r - inner_r) * 0.36
	for i in teeth:
		var a0 := float(i) * step
		var a1 := a0 + step
		var b_in0 := Vector3(cos(a0) * (inner_r * 0.92), 0.0, sin(a0) * (inner_r * 0.92))
		var b_in1 := Vector3(cos(a1) * (inner_r * 0.92), 0.0, sin(a1) * (inner_r * 0.92))
		var b_out0 := Vector3(cos(a0) * base_outer, 0.01, sin(a0) * base_outer)
		var b_out1 := Vector3(cos(a1) * base_outer, 0.01, sin(a1) * base_outer)
		st.add_vertex(b_in0)
		st.add_vertex(b_out0)
		st.add_vertex(b_out1)
		st.add_vertex(b_in0)
		st.add_vertex(b_out1)
		st.add_vertex(b_in1)

		var n1 := absf(sin(float(i) * 4.3 + 0.7))
		var n2 := absf(cos(float(i) * 9.7 - 0.3))
		var a_tip := a0 + step * (0.28 + 0.44 * n2)
		var r_tip := base_outer + (outer_r - base_outer) * (0.28 + 1.20 * n1 * n1)
		var h_up := 0.18 + 0.56 * n1 * n2 + 0.20 * absf(sin(float(i) * 13.1))

		st.add_vertex(b_out0)
		st.add_vertex(Vector3(cos(a_tip) * r_tip, 0.02, sin(a_tip) * r_tip))
		st.add_vertex(b_out1)

		st.add_vertex(b_in0)
		st.add_vertex(Vector3(cos(a_tip) * (inner_r * 1.02), h_up, sin(a_tip) * (inner_r * 1.02)))
		st.add_vertex(b_in1)

	st.generate_normals()
	return st.commit()


static func _build_flat_ring(inner_r: float, outer_r: float, segs: int) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in segs:
		var a0 := TAU * float(i) / float(segs)
		var a1 := TAU * float(i + 1) / float(segs)
		var i0 := Vector3(cos(a0) * inner_r, 0.0, sin(a0) * inner_r)
		var o0 := Vector3(cos(a0) * outer_r, 0.0, sin(a0) * outer_r)
		var i1 := Vector3(cos(a1) * inner_r, 0.0, sin(a1) * inner_r)
		var o1 := Vector3(cos(a1) * outer_r, 0.0, sin(a1) * outer_r)
		st.add_vertex(i0)
		st.add_vertex(o0)
		st.add_vertex(o1)
		st.add_vertex(i0)
		st.add_vertex(o1)
		st.add_vertex(i1)
	st.generate_normals()
	return st.commit()


func _make_mesh(mesh: ArrayMesh, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi
