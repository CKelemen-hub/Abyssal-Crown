class_name LightningArc
extends Node3D
## Stylized anime 3D jagged lightning bolt using anime_lightning.gdshader:
## dark navy-indigo ink outline, saturated electric cobalt/violet body, and a
## razor-thin white core filament. Supports progressive forward crawling
## (grow_time), branching offshoot forks, and optional dynamic OmniLight3D.

const ANIME_SHADER := preload("res://core/feel/shaders/anime_lightning.gdshader")


static func spawn(
	parent: Node,
	from: Vector3,
	to: Vector3,
	color: Color,
	duration: float = 0.16,
	width: float = 0.11,
	jag: float = 0.35,
	branches: int = 1,
	with_light: bool = false,
	grow_time: float = 0.0
) -> void:
	if parent == null or from.distance_squared_to(to) < 0.0004:
		return
	var fx := LightningArc.new()
	parent.add_child(fx)

	var points := _build_points(from, to, jag)
	var mat := _make_anime_mat(color, grow_time <= 0.0)

	var main_mi := MeshInstance3D.new()
	main_mi.mesh = _build_crossed_ribbon(points, width)
	main_mi.material_override = mat
	main_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	fx.add_child(main_mi)

	# Branching thinner offshoot forks splitting off in different directions.
	var branch_mats: Array[ShaderMaterial] = []
	if branches > 0 and points.size() >= 4:
		var seg_len := from.distance_to(to)
		var along := (to - from).normalized()
		var side := along.cross(Vector3.UP)
		side = side.normalized() if side.length_squared() > 0.01 else Vector3.RIGHT
		for b_i in range(branches):
			var idx := randi_range(1, points.size() - 2)
			var start_p := points[idx]
			var fork_sign := 1.0 if (b_i % 2 == 0) else -1.0
			var fork_dir := (
				along * randf_range(0.35, 0.85)
				+ side * fork_sign * randf_range(0.55, 1.15)
				+ Vector3.UP * randf_range(-0.15, 0.25)
			).normalized()
			var fork_end := start_p + fork_dir * clampf(seg_len * randf_range(0.26, 0.52), 0.55, 2.8)
			fork_end.y = maxf(fork_end.y, 0.06)
			var fork_pts := _build_points(start_p, fork_end, jag * 0.65)
			var fmat := _make_anime_mat(color, grow_time <= 0.0)
			var fork_mi := MeshInstance3D.new()
			fork_mi.mesh = _build_crossed_ribbon(fork_pts, width * 0.66)
			fork_mi.material_override = fmat
			fork_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			fx.add_child(fork_mi)
			branch_mats.append(fmat)

	# Optional darker electric-indigo OmniLight3D illuminating the ground.
	var light: OmniLight3D = null
	if with_light:
		light = OmniLight3D.new()
		light.light_color = _deep_electric_tint(color)
		light.light_energy = 2.4
		light.omni_range = clampf(from.distance_to(to) * 1.35, 5.0, 10.0)
		light.omni_attenuation = 1.65
		fx.add_child(light)
		light.global_position = from.lerp(to, 0.5) + Vector3.UP * 0.45

	var tween := fx.create_tween()
	if grow_time > 0.0:
		# Crawl progressively outward from root to tip before fading.
		var g_dur := minf(grow_time, duration * 0.68)
		tween.set_parallel(true)
		tween.tween_property(mat, "shader_parameter/reveal", 1.0, g_dur).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
		for b_idx in range(branch_mats.size()):
			var bmat := branch_mats[b_idx]
			tween.tween_property(bmat, "shader_parameter/reveal", 1.0, g_dur * 0.65).set_delay(g_dur * (0.28 + 0.16 * float(b_idx))).set_ease(Tween.EASE_OUT)
		var hold := maxf(duration - g_dur, 0.08)
		var fade_t := tween.chain()
		fade_t.set_parallel(true)
		fade_t.tween_property(mat, "shader_parameter/fade", 0.0, hold).set_ease(Tween.EASE_IN)
		for bmat in branch_mats:
			fade_t.tween_property(bmat, "shader_parameter/fade", 0.0, hold).set_ease(Tween.EASE_IN)
		if light:
			fade_t.tween_property(light, "light_energy", 0.0, hold).set_ease(Tween.EASE_OUT)
	else:
		tween.set_parallel(true)
		tween.tween_property(mat, "shader_parameter/fade", 0.0, duration).set_ease(Tween.EASE_IN)
		for bmat in branch_mats:
			tween.tween_property(bmat, "shader_parameter/fade", 0.0, duration * 0.85).set_ease(Tween.EASE_IN)
		if light:
			tween.tween_property(light, "light_energy", 0.0, duration).set_ease(Tween.EASE_OUT)
	tween.chain().tween_callback(fx.queue_free)


static func _make_anime_mat(color: Color, start_revealed: bool) -> ShaderMaterial:
	var is_violet := color.r > color.g * 1.15
	var ink := Color("0D061F") if is_violet else Color("060B24")
	var body := Color("6D28D9") if is_violet else Color("2552EB")
	var core := Color("F3E8FF") if is_violet else Color("E4EEFF")
	return FxKit.shader_material(ANIME_SHADER, {
		"ink_color": ink,
		"bolt_color": body,
		"core_color": core,
		"core_energy": 3.4,
		"body_energy": 2.35,
		"reveal": 1.0 if start_revealed else 0.02,
		"fade": 1.0,
		"seed": randf() * 25.0,
	})


static func _deep_electric_tint(color: Color) -> Color:
	var is_violet := color.r > color.g * 1.15
	return Color("7C3AED") if is_violet else Color("2B5BFF")


static func _build_points(from: Vector3, to: Vector3, jag: float) -> Array[Vector3]:
	var length := from.distance_to(to)
	var segments := clampi(int(length / 0.26), 8, 28)
	var along := (to - from).normalized()
	var side := along.cross(Vector3.UP)
	side = side.normalized() if side.length_squared() > 0.01 else Vector3.RIGHT
	var up := side.cross(along).normalized()
	var points: Array[Vector3] = [from]
	var zig_sign := 1.0 if randf() > 0.5 else -1.0
	var drift := 0.0
	for i in range(1, segments):
		var t := float(i) / float(segments)
		var env := sin(t * PI)
		# Organic meandering curve + crisp fine anime lightning kinks.
		drift = clampf(drift + randf_range(-0.28, 0.28), -0.85, 0.85)
		var kink := zig_sign * randf_range(jag * 0.22, jag * 0.65)
		var wobble := (
			side * (drift * jag * 0.85 + kink) * env
			+ up * randf_range(-jag * 0.18, jag * 0.28) * env
		)
		var p := from.lerp(to, t) + wobble
		p.y = maxf(p.y, 0.06)
		points.append(p)
		if randf() < 0.72:
			zig_sign = -zig_sign
	points.append(to)
	return points


static func _build_crossed_ribbon(points: Array[Vector3], width: float) -> ImmediateMesh:
	var mesh := ImmediateMesh.new()
	mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	var hw := width * 0.5
	var count := points.size()
	for i in range(count - 1):
		var a := points[i]
		var b := points[i + 1]
		var seg := b - a
		if seg.length_squared() < 0.00001:
			continue
		var u0 := float(i) / float(count - 1)
		var u1 := float(i + 1) / float(count - 1)
		var along := seg.normalized()
		var side := along.cross(Vector3.UP)
		side = side.normalized() if side.length_squared() > 0.01 else Vector3.RIGHT
		var up := side.cross(along).normalized()

		# Ribbon 1 (horizontal — crisp top-down anime silhouette)
		var w1 := side * hw
		mesh.surface_set_uv(Vector2(u0, 0.0)); mesh.surface_add_vertex(a - w1)
		mesh.surface_set_uv(Vector2(u0, 1.0)); mesh.surface_add_vertex(a + w1)
		mesh.surface_set_uv(Vector2(u1, 1.0)); mesh.surface_add_vertex(b + w1)
		mesh.surface_set_uv(Vector2(u0, 0.0)); mesh.surface_add_vertex(a - w1)
		mesh.surface_set_uv(Vector2(u1, 1.0)); mesh.surface_add_vertex(b + w1)
		mesh.surface_set_uv(Vector2(u1, 0.0)); mesh.surface_add_vertex(b - w1)

		# Ribbon 2 (vertical — volumetric read when zoomed in)
		var w2 := up * hw * 0.85
		mesh.surface_set_uv(Vector2(u0, 0.0)); mesh.surface_add_vertex(a - w2)
		mesh.surface_set_uv(Vector2(u0, 1.0)); mesh.surface_add_vertex(a + w2)
		mesh.surface_set_uv(Vector2(u1, 1.0)); mesh.surface_add_vertex(b + w2)
		mesh.surface_set_uv(Vector2(u0, 0.0)); mesh.surface_add_vertex(a - w2)
		mesh.surface_set_uv(Vector2(u1, 1.0)); mesh.surface_add_vertex(b + w2)
		mesh.surface_set_uv(Vector2(u1, 0.0)); mesh.surface_add_vertex(b - w2)
	mesh.surface_end()
	return mesh
