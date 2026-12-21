class_name SpiritBeam
extends Node3D
## Effect 9 (Dragon's Roar Beam): a blinding energy beam with a roaring spirit
## dragon-head muzzle projection, twin-helix wind spirals coiling along its
## length, electric arcs, and a lingering strip of crackling electrified floor
## cracks after the beam ends. Purely visual: damage stays in Beam.
## SpiritBeam.spawn(parent, origin, direction, length, width, duration, ground_duration, color, core, lightning)

const BEAM_SHADER := preload("res://core/feel/shaders/energy_beam.gdshader")
const WIND_SHADER := preload("res://core/feel/shaders/wind_streak.gdshader")
const CRACKS_SHADER := preload("res://core/feel/shaders/floor_cracks.gdshader")
const SPIRIT_SHADER := preload("res://core/feel/shaders/spirit_body.gdshader")
const HEAD_MODEL_PATH := "res://assets/models/vfx/storm_dragon_head.glb"
const LIGHTNING_ARROW_MODEL_PATH := "res://assets/models/vfx/lightning_arrow.glb"
const DRAGON_SCALE_ALBEDO_PATH := "res://assets/vfx/textures/armored_dragon_scales/armored-dragon-scales_albedo.png"
const DRAGON_SCALE_NORMAL_PATH := "res://assets/vfx/textures/armored_dragon_scales/armored-dragon-scales_normal-ogl.png"
const DRAGON_SCALE_ROUGHNESS_PATH := "res://assets/vfx/textures/armored_dragon_scales/armored-dragon-scales_roughness.png"
const DRAGON_SCALE_METALLIC_PATH := "res://assets/vfx/textures/armored_dragon_scales/armored-dragon-scales_metallic.png"
const DRAGON_ALBEDO_PATH := "res://assets/vfx/textures/storm_dragon_albedo.png"
const DRAGON_NORMAL_PATH := "res://assets/vfx/textures/storm_dragon_normal.png"
const DRAGON_EMISSION_PATH := "res://assets/vfx/textures/storm_dragon_emission.png"
const VEFECTS_ZAP_PATH := "res://Vefects/Zap VFX/VFX/Zap/Particles/VFX_Zap_02_Blue.tscn"
const VEFECTS_WIND_PATH := "res://Vefects/Wind VFX/VFX/Particles/VFX_Wind_Flows_02_Fast.tscn"
const VEFECTS_FIRE_NOISE_PATH := "res://Vefects/Free Fire VFX/Textures/T_VFX_Noise_03.tga"
const VEFECTS_FIRE_DISTORT_PATH := "res://Vefects/Free Fire VFX/Textures/T_VFX_Noise_07.tga"
const VEFECTS_ELECTRIC_TEX_PATH := "res://Vefects/Zap VFX/VFX/Zap/Textures/T_VFX_Zap_Lightning_01_H.tga"
const SHOOT_TIME := 0.08
const BEAM_FADE := 0.16
const GROUND_FADE := 0.45
const BEAM_HEIGHT := 1.0

var _length := 14.0
var _width := 1.2
var _duration := 0.6
var _ground_duration := 3.0
var _age := 0.0
var _color := Color.CYAN
var _core := Color.WHITE
var _lightning := Color.WHITE
var _beam_root: Node3D
var _beam_mats: Array[ShaderMaterial] = []
var _helix_root: Node3D
var _helix_mats: Array[ShaderMaterial] = []
var _dragon_mat: ShaderMaterial
var _dragon_head: Node3D
var _ground_mat: ShaderMaterial
var _light: OmniLight3D
var _arc_timer := 0.0
var _beam_ended := false
var _anchor: Node3D
var _direction := Vector3.FORWARD
var _forward_offset := 0.6


## origin: floor point at the muzzle. direction: horizontal aim vector.
## length and width: beam dimensions in metres.
static func spawn(parent: Node, origin: Vector3, direction: Vector3, length: float, width: float,
		duration: float, ground_duration: float, color: Color, core: Color,
		lightning: Color = Color(0.0, 0.0, 0.0, 0.0), accent: Color = Color(0.23, 0.51, 0.96),
		anchor: Node3D = null, forward_offset: float = 0.6) -> SpiritBeam:
	var fx := SpiritBeam.new()
	fx._length = maxf(length, 1.0)
	fx._width = maxf(width, 0.4)
	fx._duration = maxf(duration, 0.15)
	fx._ground_duration = maxf(ground_duration, 0.0)
	fx._color = color
	fx._core = core
	fx._lightning = lightning if lightning.a > 0.0 else core
	fx._anchor = anchor
	fx._direction = FxKit.flat(direction)
	fx._forward_offset = forward_offset
	parent.add_child(fx)
	fx.global_position = origin
	fx.rotation.y = FxKit.yaw(direction)
	fx._build(accent)
	return fx


func _build(accent: Color) -> void:
	_beam_root = Node3D.new()
	_beam_root.position.y = BEAM_HEIGHT
	add_child(_beam_root)

	# Inner crisp white-cyan core + vibrant turquoise mid sheath + deep electric-blue outer aura.
	# Stylized blue-fire + crackling electricity beam tubes (core + roaring flame + outer electric plasma).
	var fire_noise := VfxPrewarm.get_texture(VEFECTS_FIRE_NOISE_PATH)
	var fire_distort := VfxPrewarm.get_texture(VEFECTS_FIRE_DISTORT_PATH)
	var elec_tex := VfxPrewarm.get_texture(VEFECTS_ELECTRIC_TEX_PATH)
	var deep_indigo := Color("071036")
	var electric_blue := Color("1D4ED8").lerp(_color, 0.42)
	for layer in [
		[0.19, 2.35, 7.5, _core, electric_blue, 0.14, 1.8],
		[0.40, 1.75, 5.4, electric_blue.lerp(_core, 0.45), accent, 0.28, 2.6],
		[0.62, 1.30, 3.8, accent, deep_indigo, 0.42, 3.2],
	]:
		var params := {
			"dark_edge_color": deep_indigo,
			"core_color": layer[3],
			"edge_color": layer[4],
			"energy": layer[1],
			"scroll": layer[2],
			"erosion": layer[5],
			"electric_strength": layer[6],
			"reach": 0.0,
			"fade": 1.0,
		}
		if fire_noise != null:
			params["fire_noise_tex"] = fire_noise
		if fire_distort != null:
			params["distortion_tex"] = fire_distort
		if elec_tex != null:
			params["electric_tex"] = elec_tex
		var mat := FxKit.shader_material(BEAM_SHADER, params)
		var tube := _beam_tube(_width * layer[0], _length, 24)
		FxKit.mesh_node(_beam_root, tube, mat)
		_beam_mats.append(mat)

	# Twin-helix wind spirals coiling tightly around the beam.
	_helix_root = Node3D.new()
	_beam_root.add_child(_helix_root)
	var turns := maxf(_length / 3.0, 2.0)
	for strand in 2:
		var points := PackedVector3Array()
		var sides := PackedVector3Array()
		var steps := 48
		for k in steps + 1:
			var t := float(k) / steps
			var a := t * TAU * turns + PI * strand
			var r := _width * lerpf(0.45, 0.72, t)
			points.append(Vector3(cos(a) * r, sin(a) * r, -t * _length))
		for k in steps + 1:
			var tangent := points[mini(k + 1, steps)] - points[maxi(k - 1, 0)]
			var radial := Vector3(points[k].x, points[k].y, 0.0).normalized()
			sides.append(radial.cross(tangent).normalized())
		var hmat := FxKit.shader_material(WIND_SHADER, {
			"color": _color,
			"core_color": _core,
			"energy": 1.25,
			"core_energy": 1.55,
			"rows": 2.0,
			"streak_length": 2.6,
			"scroll": 7.0,
			"gaps": 0.25,
			"taper": 0.6,
			"reveal": 0.0,
			"fade": 1.0,
			"seed": randf() * 10.0,
		})
		FxKit.mesh_node(_helix_root, FxKit.ribbon(points, sides, _width * 0.26), hmat)
		_helix_mats.append(hmat)

	# Stylized translucent dragon-head projection roaring at the muzzle.
	_build_dragon_muzzle(accent)

	# Vefects AAA particles: electric burst at the dragon-head muzzle + subtle wind gust ring around beam origin.
	var zap_scale := clampf(_width * 0.24, 0.22, 0.45)
	_spawn_vefects(_dragon_head, VEFECTS_ZAP_PATH, Vector3(0.0, 0.0, -0.35), Vector3.ONE * zap_scale)
	var wind_xz := clampf(_width * 0.032, 0.03, 0.07)
	var wind_y := clampf(_width * 0.04, 0.035, 0.08)
	_spawn_vefects(_beam_root, VEFECTS_WIND_PATH, Vector3(0.0, -0.35, -0.4), Vector3(wind_xz, wind_y, wind_xz))

	# 3D running ground lightning along the beam path (replaces flat floor crack decal).
	if _ground_duration > 0.0:
		GroundLightning.spawn_strip(
			get_parent(),
			global_position,
			-global_transform.basis.z,
			_length,
			_width * 1.45,
			_duration + _ground_duration,
			_lightning,
			false
		)

	_light = OmniLight3D.new()
	_light.light_color = _lightning.lerp(Color.WHITE, 0.2)
	_light.light_energy = 5.4
	_light.omni_range = _length * 0.65 + 4.5
	_light.shadow_enabled = false
	_light.position = Vector3(0.0, BEAM_HEIGHT + 0.6, -_length * 0.45)
	add_child(_light)

	# Muzzle flash + initial volley of 3D lightning_arrow.glb bolts + rising cyan embers.
	BurstEffect.ball(get_parent(), global_transform * Vector3(0.0, BEAM_HEIGHT, -0.3), _width * 1.1, _core, 0.22)
	for i in 3:
		var ang := TAU * i / 3.0 + randf_range(-0.3, 0.3)
		var radial := Vector3(cos(ang) * _width * 0.28, sin(ang) * _width * 0.22, 0.0)
		var bolt_from := global_transform * (Vector3(0.0, BEAM_HEIGHT, -0.5) + radial)
		var bolt_to := global_transform * (Vector3(0.0, BEAM_HEIGHT, -_length) + radial * 1.25)
		_spawn_lightning_arrow(get_parent(), bolt_from, bolt_to, _lightning, clampf(_width * 0.72, 0.7, 1.55), randf_range(0.18, 0.28))
	var embers := FxKit.Burst.new()
	embers.amount = 26
	embers.lifetime = _duration + minf(_ground_duration, 1.4)
	embers.explosiveness = 0.25
	embers.color = FxKit.hdr(_core, 2.8)
	embers.end_color = Color(_color.r, _color.g, _color.b, 0.0)
	embers.size = 0.08
	embers.shape = 2
	embers.box = Vector3(_width * 0.65, 0.35, _length * 0.48)
	embers.direction = Vector3.UP
	embers.spread = 28.0
	embers.speed_min = 0.8
	embers.speed_max = 2.6
	embers.gravity = Vector3(0.0, 0.6, 0.0)
	embers.damping = 0.8
	FxKit.burst(get_parent(), global_transform * Vector3(0.0, 0.25, -_length * 0.5), embers, global_transform.basis)


func _build_dragon_muzzle(accent: Color) -> void:
	_dragon_head = Node3D.new()
	_dragon_head.position = Vector3(0.0, 0.0, -0.55)
	_beam_root.add_child(_dragon_head)
	_dragon_mat = FxKit.shader_material(SPIRIT_SHADER, {
		"body_color": Color(0.03, 0.18, 0.78),
		"edge_color": Color(0.80, 0.92, 1.0),
		"accent_color": Color(0.28, 0.24, 1.0),
		"energy": 1.65,
		"scales": 28.0,
		"fade": 1.0,
	})
	if ResourceLoader.exists(DRAGON_SCALE_ALBEDO_PATH) and ResourceLoader.exists(DRAGON_SCALE_NORMAL_PATH):
		_dragon_mat.set_shader_parameter("albedo_tex", load(DRAGON_SCALE_ALBEDO_PATH))
		_dragon_mat.set_shader_parameter("normal_tex", load(DRAGON_SCALE_NORMAL_PATH))
		if ResourceLoader.exists(DRAGON_SCALE_ROUGHNESS_PATH):
			_dragon_mat.set_shader_parameter("roughness_tex", load(DRAGON_SCALE_ROUGHNESS_PATH))
		if ResourceLoader.exists(DRAGON_SCALE_METALLIC_PATH):
			_dragon_mat.set_shader_parameter("metallic_tex", load(DRAGON_SCALE_METALLIC_PATH))
		if ResourceLoader.exists(DRAGON_EMISSION_PATH):
			_dragon_mat.set_shader_parameter("emission_tex", load(DRAGON_EMISSION_PATH))
		_dragon_mat.set_shader_parameter("use_textures", 1.0)
		_dragon_mat.set_shader_parameter("use_pbr_scales", 1.0)
		_dragon_mat.set_shader_parameter("scale_uv", Vector2(2.0, 2.0))
	elif ResourceLoader.exists(DRAGON_ALBEDO_PATH) and ResourceLoader.exists(DRAGON_NORMAL_PATH) and ResourceLoader.exists(DRAGON_EMISSION_PATH):
		_dragon_mat.set_shader_parameter("albedo_tex", load(DRAGON_ALBEDO_PATH))
		_dragon_mat.set_shader_parameter("normal_tex", load(DRAGON_NORMAL_PATH))
		_dragon_mat.set_shader_parameter("emission_tex", load(DRAGON_EMISSION_PATH))
		_dragon_mat.set_shader_parameter("use_textures", 1.0)
	var s := clampf(_width * 0.85, 0.75, 1.9)
	if ResourceLoader.exists(HEAD_MODEL_PATH):
		var hscene: PackedScene = load(HEAD_MODEL_PATH)
		if hscene != null:
			var hinst := hscene.instantiate()
			if hinst is Node3D:
				var hnode := hinst as Node3D
				hnode.scale = Vector3.ONE * (s * 1.15)
				_apply_mat(hnode, _dragon_mat)
				_dragon_head.add_child(hnode)
				return
	# Procedural fallback if GLB is unavailable.
	var upper := PrismMesh.new()
	upper.size = Vector3(0.95 * s, 0.55 * s, 1.35 * s)
	var u_node := FxKit.mesh_node(_dragon_head, upper, _dragon_mat)
	u_node.position = Vector3(0.0, 0.28 * s, -0.35 * s)
	u_node.rotation_degrees = Vector3(78.0, 0.0, 0.0)
	# Lower jaw angled downward.
	var lower := PrismMesh.new()
	lower.size = Vector3(0.75 * s, 0.38 * s, 1.1 * s)
	var l_node := FxKit.mesh_node(_dragon_head, lower, _dragon_mat)
	l_node.position = Vector3(0.0, -0.26 * s, -0.3 * s)
	l_node.rotation_degrees = Vector3(-108.0, 0.0, 0.0)
	# Swept-back horns (left and right).
	for side in [-1.0, 1.0]:
		var horn := CylinderMesh.new()
		horn.top_radius = 0.02 * s
		horn.bottom_radius = 0.11 * s
		horn.height = 1.15 * s
		horn.radial_segments = 8
		var h_node := FxKit.mesh_node(_dragon_head, horn, _dragon_mat)
		h_node.position = Vector3(side * 0.46 * s, 0.42 * s, 0.25 * s)
		h_node.rotation_degrees = Vector3(58.0, 0.0, -side * 28.0)


static func _apply_mat(node: Node, mat: Material) -> void:
	if node is MeshInstance3D:
		var mi := node as MeshInstance3D
		mi.material_override = mat
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for child in node.get_children():
		_apply_mat(child, mat)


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


func _process(delta: float) -> void:
	_age += delta
	var shoot := ease(clampf(_age / SHOOT_TIME, 0.0, 1.0), 0.35)
	if not _beam_ended:
		if _anchor != null and is_instance_valid(_anchor):
			var cur_muzzle := Vector3(_anchor.global_position.x, _anchor.global_position.y, _anchor.global_position.z) + _direction * _forward_offset
			_beam_root.position = to_local(cur_muzzle) + Vector3.UP * BEAM_HEIGHT
			if _light:
				_light.position = _beam_root.position + Vector3(0.0, 0.4, -_length * 0.15)
		_helix_root.rotation.z += delta * 11.0
		var pulse := 1.0 + 0.08 * sin(_age * 65.0)
		_beam_root.scale = Vector3(pulse, pulse, 1.0)
		var beam_fade := 1.0 - clampf((_age - _duration) / BEAM_FADE, 0.0, 1.0)
		for mat in _beam_mats:
			mat.set_shader_parameter("reach", shoot)
			mat.set_shader_parameter("fade", beam_fade)
		for mat in _helix_mats:
			mat.set_shader_parameter("reveal", shoot)
			mat.set_shader_parameter("fade", beam_fade)
		if _dragon_mat:
			_dragon_mat.set_shader_parameter("fade", beam_fade)
			var jaw_open := lerpf(0.7, 1.15, shoot)
			_dragon_head.scale = Vector3(jaw_open, jaw_open, jaw_open)
		if _ground_mat:
			_ground_mat.set_shader_parameter("reveal", shoot)
		_arc_timer -= delta
		if _arc_timer <= 0.0 and _age < _duration:
			_arc_timer = 0.075
			_beam_bolt()
		if _age >= _duration + BEAM_FADE:
			_beam_ended = true
			_beam_root.visible = false
			BurstEffect.ball(get_parent(), global_transform * Vector3(0.0, BEAM_HEIGHT, -_length), _width * 1.2, _color, 0.22)

	var total := _duration + _ground_duration
	if _ground_mat:
		var gfade := 1.0 - clampf((_age - (total - GROUND_FADE)) / GROUND_FADE, 0.0, 1.0)
		_ground_mat.set_shader_parameter("fade", gfade)
		if _beam_ended and gfade > 0.2:
			_arc_timer -= delta
			if _arc_timer <= 0.0:
				_arc_timer = randf_range(0.14, 0.26)
				_ground_spark()

	if _light:
		if not _beam_ended:
			_light.light_energy = 5.2 + 1.4 * sin(_age * 52.0)
		else:
			var gfade := 1.0 - clampf((_age - (total - GROUND_FADE)) / GROUND_FADE, 0.0, 1.0)
			_light.light_energy = 1.6 * gfade

	if _age >= total + 0.05:
		queue_free()


func _beam_bolt() -> void:
	var a := global_transform * Vector3(randf_range(-0.3, 0.3) * _width, BEAM_HEIGHT + randf_range(-0.25, 0.25), -0.3)
	var b := global_transform * Vector3(randf_range(-0.35, 0.35) * _width, BEAM_HEIGHT + randf_range(-0.25, 0.25), -_length)
	LightningArc.spawn(get_parent(), a, b, _lightning, 0.14, 0.10, _width * 0.48, 2, true)
	var bolt_from := global_transform * Vector3(randf_range(-0.32, 0.32) * _width, BEAM_HEIGHT + randf_range(-0.22, 0.22), -0.6)
	var bolt_to := global_transform * Vector3(randf_range(-0.4, 0.4) * _width, BEAM_HEIGHT + randf_range(-0.28, 0.28), -_length)
	_spawn_lightning_arrow(get_parent(), bolt_from, bolt_to, _lightning, clampf(_width * 0.72, 0.75, 1.55), randf_range(0.18, 0.26))


static func _spawn_lightning_arrow(parent: Node, from_pos: Vector3, to_pos: Vector3,
		bolt_color: Color, bolt_scale: float, duration: float) -> void:
	if parent == null:
		return
	var scene := VfxPrewarm.get_scene(LIGHTNING_ARROW_MODEL_PATH)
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
	holder.scale = Vector3(bolt_scale, bolt_scale, bolt_scale * 1.45)
	var dir := to_pos - from_pos
	if dir.length_squared() > 0.0001:
		var dn := dir.normalized()
		var up := Vector3.FORWARD if absf(dn.dot(Vector3.UP)) > 0.98 else Vector3.UP
		holder.look_at(to_pos, up)
	var life := maxf(duration, 0.08)
	var tween := holder.create_tween()
	tween.set_parallel(true)
	tween.tween_property(holder, "global_position", to_pos, life).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	tween.tween_property(holder, "scale", Vector3(bolt_scale * 0.25, bolt_scale * 0.25, bolt_scale * 1.65), life).set_ease(Tween.EASE_IN)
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


func _ground_spark() -> void:
	var p := Vector3(randf_range(-0.45, 0.45) * _width, 0.14, -randf() * _length)
	var q := p + Vector3(randf_range(-0.4, 0.4) * _width, randf_range(0.0, 0.25), randf_range(-1.2, 1.2))
	LightningArc.spawn(get_parent(), global_transform * p, global_transform * q, _lightning, 0.12, 0.05, 0.18)


## Tube lying along -Z (from z = 0 to z = -length), UV.y 0..1 along length.
static func _beam_tube(radius: float, length: float, sides: int) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rows := 8
	for row in rows:
		var v0 := float(row) / rows
		var v1 := float(row + 1) / rows
		for side in sides:
			var u0 := float(side) / sides
			var u1 := float(side + 1) / sides
			var a0 := u0 * TAU
			var a1 := u1 * TAU
			var p00 := Vector3(cos(a0) * radius, sin(a0) * radius, -v0 * length)
			var p10 := Vector3(cos(a1) * radius, sin(a1) * radius, -v0 * length)
			var p11 := Vector3(cos(a1) * radius, sin(a1) * radius, -v1 * length)
			var p01 := Vector3(cos(a0) * radius, sin(a0) * radius, -v1 * length)
			st.set_uv(Vector2(u0, v0)); st.add_vertex(p00)
			st.set_uv(Vector2(u1, v0)); st.add_vertex(p10)
			st.set_uv(Vector2(u1, v1)); st.add_vertex(p11)
			st.set_uv(Vector2(u0, v0)); st.add_vertex(p00)
			st.set_uv(Vector2(u1, v1)); st.add_vertex(p11)
			st.set_uv(Vector2(u0, v1)); st.add_vertex(p01)
	st.generate_normals()
	return st.commit()


## Floor quad lying along -Z (z = 0 to z = -length), UV.x 0..1 along length, UV.y 0..1 across.
static func _floor_strip(width: float, length: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var hw := width * 0.5
	var a := Vector3(-hw, 0.0, 0.0)
	var b := Vector3(-hw, 0.0, -length)
	var c := Vector3(hw, 0.0, -length)
	var d := Vector3(hw, 0.0, 0.0)
	st.set_uv(Vector2(0.0, 0.0)); st.add_vertex(a)
	st.set_uv(Vector2(1.0, 0.0)); st.add_vertex(b)
	st.set_uv(Vector2(1.0, 1.0)); st.add_vertex(c)
	st.set_uv(Vector2(0.0, 0.0)); st.add_vertex(a)
	st.set_uv(Vector2(1.0, 1.0)); st.add_vertex(c)
	st.set_uv(Vector2(0.0, 1.0)); st.add_vertex(d)
	st.generate_normals()
	return st.commit()
