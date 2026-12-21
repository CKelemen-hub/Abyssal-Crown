class_name CrimsonSlash
extends Node3D
## Real-time Godot 4 Crimson Dimensional Slashes VFX (Pipeline B of VX-P2 /
## DarkFantasy_VFX_Agent_Specification.md Effect B).
## Unleashes a directional 3-slash crimson-and-black anime energy barrage with
## tapered sweeping crescent arcs, ink-black shadow trails, spiraling secondary
## ribbons, white/pink-hot leading streaks, outward-ejecting shards, a lingering
## crimson dimensional tear rift, and crackling floor lightning.
## Fire-and-forget: call `CrimsonSlash.spawn(...)`.

const SLASH_SHADER := preload("res://core/feel/shaders/crimson_slash.gdshader")

var _waves: Array[Dictionary] = []
var _age := 0.0
var _total_duration := 1.45
var _light: OmniLight3D
var _light_base_energy := 3.4
var _anchor: Node3D
var _flat_dir := Vector3.FORWARD
var _length := 9.5


## Spawns a directional 3-slash Crimson Dimensional Slashes barrage shooting out
## directly from the caster's swinging twin daggers (`anchor`, optional).
static func spawn(
	parent: Node,
	origin: Vector3,
	direction: Vector3,
	length: float = 9.5,
	width: float = 3.2,
	duration: float = 0.78,
	ground_duration: float = 2.0,
	crimson: Color = Color(0.92, 0.06, 0.16),
	hot: Color = Color(1.0, 0.88, 0.92),
	ink: Color = Color(0.035, 0.005, 0.015),
	anchor: Node3D = null
) -> CrimsonSlash:
	var fx := CrimsonSlash.new()
	fx.name = "CrimsonSlash"
	var flat_dir := Vector3(direction.x, 0.0, direction.z)
	if flat_dir.length_squared() < 0.0001:
		flat_dir = Vector3.FORWARD
	flat_dir = flat_dir.normalized()

	fx._flat_dir = flat_dir
	fx._length = length
	fx._anchor = anchor
	fx._total_duration = maxf(duration, 0.78) + 0.72
	parent.add_child(fx)
	fx.global_position = Vector3(origin.x, origin.y, origin.z)
	fx.rotation.y = atan2(-flat_dir.x, -flat_dir.z)
	fx._build_barrage(length, width, crimson, hot, ink)

	# Lingering crimson-black dimensional tears along the slash corridor (100% crimson & black, no purple).
	if ground_duration > 0.1:
		var p1 := Vector3(origin.x, 0.0, origin.z) + flat_dir * (length * 0.40)
		var p2 := Vector3(origin.x, 0.0, origin.z) + flat_dir * (length * 0.74)
		DimensionalRift.spawn(
			parent, p1, flat_dir, clampf(length * 0.52, 3.0, 6.0), minf(ground_duration, 2.2),
			crimson, hot, Color(0.03, 0.002, 0.008, 0.98), 1.05, 0
		)
		DimensionalRift.spawn(
			parent, p2, flat_dir.rotated(Vector3.UP, 0.28), clampf(length * 0.45, 2.6, 5.2), minf(ground_duration, 2.0),
			crimson, hot, Color(0.03, 0.002, 0.008, 0.98), 1.35, 1
		)
	BurstEffect.ring(parent, Vector3(origin.x, 0.12, origin.z) + flat_dir * 0.6, width * 0.65, crimson, 0.42)
	return fx


func _build_barrage(length: float, width: float, crimson: Color, hot: Color, ink: Color) -> void:
	# 3 staggered directional sweeping slashes shooting directly off the twin daggers (20% slower):
	#   Wave 0 (0.00 s): right dagger left->right diagonal slash
	#   Wave 1 (0.18 s): left dagger right->left counter-slash
	#   Wave 2 (0.36 s): twin-dagger cross cleave surging full reach
	var wave_configs := [
		{"delay": 0.00, "life": 0.65, "z_start": 0.05, "z_end": length * 0.74, "span": width * 1.45, "tilt": Vector3(12.0, 0.0, -24.0), "flip": 1.0, "thick": 1.45, "hand_x": 0.34},
		{"delay": 0.18, "life": 0.65, "z_start": 0.05, "z_end": length * 0.88, "span": width * 1.55, "tilt": Vector3(-8.0, 0.0, 26.0), "flip": -1.0, "thick": 1.60, "hand_x": -0.34},
		{"delay": 0.36, "life": 0.81, "z_start": 0.05, "z_end": length * 1.05, "span": width * 1.85, "tilt": Vector3(6.0, 0.0, -6.0), "flip": 1.0, "thick": 1.90, "hand_x": 0.0},
	]

	for idx in wave_configs.size():
		var cfg: Dictionary = wave_configs[idx]
		var root := Node3D.new()
		root.name = "SlashWave_%d" % idx
		root.position = Vector3(float(cfg["hand_x"]), 1.08 + float(idx) * 0.04, -float(cfg["z_start"]))
		root.rotation_degrees = cfg["tilt"]
		root.visible = false
		add_child(root)

		var mats: Array[ShaderMaterial] = []
		var span: float = cfg["span"]
		var flip: float = cfg["flip"]
		var thick: float = cfg["thick"]

		# 1. Ink-black shadow trail ribbon (20% slower scroll)
		var mat_shadow := _make_mat(ink, crimson, hot, 1.8, 3.6, true, false)
		mats.append(mat_shadow)
		var shadow_mesh := _build_crescent_arc(span * 1.08, thick * 0.92, flip, -0.32, 0.18, 28, 0.17 + float(idx) * 0.23)
		root.add_child(_make_mesh(shadow_mesh, mat_shadow))

		# 2. Main sweeping crimson energy slash (20% slower scroll)
		var mat_main := _make_mat(ink, crimson, hot, 3.9, 5.0, false, false)
		mats.append(mat_main)
		var main_mesh := _build_crescent_arc(span, thick * 0.72, flip, 0.0, 0.22, 32, 0.41 + float(idx) * 0.19)
		root.add_child(_make_mesh(main_mesh, mat_main))

		# 3. Secondary spiraling ribbons weaving above and below the main arc
		var mat_sec := _make_mat(ink, crimson, hot, 3.2, 6.0, false, false)
		mats.append(mat_sec)
		var sec1 := _build_crescent_arc(span * 1.14, thick * 0.28, flip, -0.18, 0.42, 26, 0.63 + float(idx) * 0.13)
		var sec1_node := _make_mesh(sec1, mat_sec)
		sec1_node.position = Vector3(0.0, 0.24, 0.15)
		root.add_child(sec1_node)
		var sec2 := _build_crescent_arc(span * 0.94, thick * 0.24, -flip, -0.25, 0.36, 24, 0.82 + float(idx) * 0.17)
		var sec2_node := _make_mesh(sec2, mat_sec)
		sec2_node.position = Vector3(0.0, -0.20, 0.22)
		root.add_child(sec2_node)

		# 4. Blazing white/pink-hot leading streak
		var mat_hot := _make_mat(ink, crimson, hot, 4.6, 7.0, false, true)
		mats.append(mat_hot)
		var hot_mesh := _build_crescent_arc(span * 1.02, thick * 0.18, flip, 0.14, 0.10, 28, 0.09 + float(idx) * 0.31)
		root.add_child(_make_mesh(hot_mesh, mat_hot))

		_waves.append({
			"node": root,
			"mats": mats,
			"delay": float(cfg["delay"]),
			"life": float(cfg["life"]),
			"z_start": float(cfg["z_start"]),
			"z_end": float(cfg["z_end"]),
			"hand_x": float(cfg["hand_x"]),
			"launched": false,
			"origin_local": Vector3(float(cfg["hand_x"]), 1.08 + float(idx) * 0.04, -float(cfg["z_start"])),
		})

	# 5. Outward-ejecting crimson & white-hot energy fragments (GPUParticles3D, capped at 36)
	var parts := GPUParticles3D.new()
	parts.name = "CrimsonFragments"
	parts.amount = 36
	parts.lifetime = 0.65
	parts.one_shot = true
	parts.explosiveness = 0.72
	parts.position = Vector3(0.0, 1.1, -length * 0.35)
	parts.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var pmat := ParticleProcessMaterial.new()
	pmat.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pmat.emission_box_extents = Vector3(width * 0.55, 0.45, length * 0.35)
	pmat.direction = Vector3(0.0, 0.15, -1.0)
	pmat.spread = 48.0
	pmat.initial_velocity_min = 4.5
	pmat.initial_velocity_max = 11.0
	pmat.gravity = Vector3(0.0, -2.5, 0.0)
	pmat.scale_min = 0.08
	pmat.scale_max = 0.22
	pmat.color = crimson.lerp(hot, 0.35)
	parts.process_material = pmat
	var shard := PrismMesh.new()
	shard.size = Vector3(0.32, 0.95, 0.18)
	var smat := StandardMaterial3D.new()
	smat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	smat.albedo_color = crimson.lerp(hot, 0.45) * 3.0
	shard.material = smat
	parts.draw_pass_1 = shard
	add_child(parts)

	# 6. Single short-lived shadowless crimson OmniLight3D
	_light = OmniLight3D.new()
	_light.light_color = crimson.lerp(hot, 0.25)
	_light.light_energy = _light_base_energy
	_light.omni_range = maxf(length * 0.85, 6.5)
	_light.shadow_enabled = false
	_light.position = Vector3(0.0, 1.5, -length * 0.35)
	add_child(_light)


func _process(delta: float) -> void:
	_age += delta
	if _age >= _total_duration:
		queue_free()
		return

	for w in _waves:
		var delay: float = w["delay"]
		var life: float = w["life"]
		var node: Node3D = w["node"]
		var t := (_age - delay) / life
		if t < 0.0 or t > 1.0:
			node.visible = false
			continue
		node.visible = true

		# On the first frame this wave launches, snap its start origin directly onto Veyrath's live dagger blade!
		if not bool(w["launched"]):
			w["launched"] = true
			if _anchor != null and is_instance_valid(_anchor):
				var dagger_world := _anchor.global_position + Vector3(0.0, 1.08, 0.0)
				if _anchor.has_method("get_dagger_world_position"):
					var hx: float = w["hand_x"]
					if hx > 0.05:
						dagger_world = _anchor.call("get_dagger_world_position", true)
					elif hx < -0.05:
						dagger_world = _anchor.call("get_dagger_world_position", false)
					else:
						var r_pos: Vector3 = _anchor.call("get_dagger_world_position", true)
						var l_pos: Vector3 = _anchor.call("get_dagger_world_position", false)
						dagger_world = (r_pos + l_pos) * 0.5
				w["origin_local"] = to_local(dagger_world)

		# Surge outward directly from the dagger tip along -Z (mesh leading edge is centered at z = 0).
		var ease_out := 1.0 - pow(1.0 - clampf(t, 0.0, 1.0), 2.6)
		var o: Vector3 = w["origin_local"]
		node.position = Vector3(
			lerpf(o.x, 0.0, clampf(t * 2.2, 0.0, 1.0)),
			o.y,
			o.z - lerpf(0.0, float(w["z_end"]), ease_out)
		)
		var grow := lerpf(0.28, 1.12, clampf(ease_out * 1.45, 0.0, 1.0))
		node.scale = Vector3(grow, grow, lerpf(0.32, 1.0, ease_out))

		# Sweep reveal head & tail (20% slower so every crescent reads clearly off the daggers)
		var head := clampf(t * 1.95, 0.0, 1.35)
		var tail := clampf((t - 0.24) * 1.35, 0.0, 1.35)
		var fade := 1.0 - smoothstep(0.70, 1.0, t)

		for mat in w["mats"]:
			var sm := mat as ShaderMaterial
			sm.set_shader_parameter("sweep_head", head)
			sm.set_shader_parameter("sweep_tail", tail)
			sm.set_shader_parameter("fade_alpha", fade)

	if _light:
		var env := 1.0 - clampf(_age / _total_duration, 0.0, 1.0)
		_light.light_energy = _light_base_energy * env * (0.85 + 0.2 * sin(_age * 24.0))


func _make_mat(
	ink: Color,
	crimson: Color,
	hot: Color,
	emission: float,
	scroll: float,
	is_shadow: bool,
	is_hot: bool
) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = SLASH_SHADER
	mat.set_shader_parameter("ink_color", ink)
	mat.set_shader_parameter("deep_color", ink.lerp(crimson, 0.42))
	mat.set_shader_parameter("crimson_color", crimson)
	mat.set_shader_parameter("pink_color", crimson.lerp(hot, 0.45))
	mat.set_shader_parameter("hot_color", hot)
	mat.set_shader_parameter("emission_strength", emission)
	mat.set_shader_parameter("scroll_speed", scroll)
	mat.set_shader_parameter("shadow_mode", 1.0 if is_shadow else 0.0)
	mat.set_shader_parameter("hot_streak_mode", 1.0 if is_hot else 0.0)
	mat.set_shader_parameter("fade_alpha", 1.0)
	return mat


func _make_mesh(mesh: ArrayMesh, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi


## Builds an asymmetrical sweeping anime crescent slash ribbon surging forward along -Z.
## NOT a circular ring: opens into a razor-tapered forward-bowed crescent with pointed horns.
static func _build_crescent_arc(
	span_width: float,
	blade_depth: float,
	flip_x: float,
	z_offset: float,
	y_wave_amp: float,
	segments: int,
	seed: float
) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	var verts := PackedVector3Array()
	var uvs := PackedVector2Array()
	var cols := PackedColorArray()
	var norms := PackedVector3Array()

	# Asymmetrical sweep from -72 deg to +82 deg (never a closed 360 circle)
	var a_start := deg_to_rad(-72.0) * flip_x
	var a_end := deg_to_rad(82.0) * flip_x
	var radius := span_width * 0.62

	for i in segments + 1:
		var u := float(i) / float(segments)
		var ang := lerpf(a_start, a_end, u)
		# Forward-bowed crescent whose leading belly sits at z = 0 (right on the dagger tip!),
		# with swept-back pointed horns curving slightly behind/beside the hands.
		var sx := sin(ang) * radius * 1.10
		var sz := (1.0 - cos(ang)) * radius * 0.48 + z_offset
		var sy := sin(u * PI * 1.35 + seed * 6.0) * y_wave_amp

		var center := Vector3(sx, sy, sz)
		var out_dir := Vector3(sin(ang) * 0.7, 0.0, -cos(ang)).normalized()

		# Sharp anime crescent taper: thin needle horns, thick sweeping belly around u = 0.55
		var env := pow(sin(u * PI), 0.72) * (0.85 + 0.15 * sin(u * PI * 3.0 + seed * 8.0))
		var depth := blade_depth * maxf(env, 0.03)

		var p_back := center - out_dir * (depth * 0.65)
		var p_mid := center + Vector3(0.0, 0.06 * env, 0.0)
		var p_front := center + out_dir * (depth * 0.55)

		verts.append(p_back)
		verts.append(p_mid)
		verts.append(p_front)

		uvs.append(Vector2(u, 0.0))
		uvs.append(Vector2(u, 0.55))
		uvs.append(Vector2(u, 1.0))

		var c := Color(env, fposmod(seed, 1.0), 0.0, 1.0)
		cols.append(c)
		cols.append(c)
		cols.append(c)

		norms.append(Vector3.UP)
		norms.append(Vector3.UP)
		norms.append(Vector3.UP)

	for i in segments:
		var a := i * 3
		var b := (i + 1) * 3
		_add_tri(st, verts, uvs, cols, norms, a, b, b + 1)
		_add_tri(st, verts, uvs, cols, norms, a, b + 1, a + 1)
		_add_tri(st, verts, uvs, cols, norms, a + 1, b + 1, b + 2)
		_add_tri(st, verts, uvs, cols, norms, a + 1, b + 2, a + 2)

	return st.commit()


static func _add_tri(
	st: SurfaceTool,
	verts: PackedVector3Array,
	uvs: PackedVector2Array,
	cols: PackedColorArray,
	norms: PackedVector3Array,
	i0: int,
	i1: int,
	i2: int
) -> void:
	for idx in [i0, i1, i2]:
		st.set_normal(norms[idx])
		st.set_uv(uvs[idx])
		st.set_color(cols[idx])
		st.add_vertex(verts[idx])
