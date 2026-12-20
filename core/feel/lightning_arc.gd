class_name LightningArc
extends Node3D
## A volumetric 3D jagged bolt of electricity between two points with a
## white-hot inner core, crossed 3D ribbons (readable from every camera angle),
## optional branching sub-forks, and an optional dynamic OmniLight3D flash.


static func spawn(
	parent: Node,
	from: Vector3,
	to: Vector3,
	color: Color,
	duration: float = 0.14,
	width: float = 0.08,
	jag: float = 0.35,
	branches: int = 1,
	with_light: bool = false
) -> void:
	if parent == null or from.distance_squared_to(to) < 0.0004:
		return
	var fx := LightningArc.new()
	parent.add_child(fx)

	var points := _build_points(from, to, jag)

	# Outer coloured volumetric X-ribbon.
	var outer_mesh := _build_crossed_ribbon(points, width)
	var outer_mat := Glow.material(color, 3.8)
	var outer_mi := MeshInstance3D.new()
	outer_mi.mesh = outer_mesh
	outer_mi.material_override = outer_mat
	outer_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	fx.add_child(outer_mi)

	# White-hot inner core X-ribbon.
	var core_color := color.lerp(Color.WHITE, 0.78)
	var core_mesh := _build_crossed_ribbon(points, width * 0.44)
	var core_mat := Glow.material(core_color, 6.0)
	var core_mi := MeshInstance3D.new()
	core_mi.mesh = core_mesh
	core_mi.material_override = core_mat
	core_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	fx.add_child(core_mi)

	# Optional branching offshoot forks splitting off mid-bolt.
	var branch_mats: Array[StandardMaterial3D] = []
	if branches > 0 and points.size() >= 4:
		var seg_len := from.distance_to(to)
		var along := (to - from).normalized()
		var side := along.cross(Vector3.UP)
		side = side.normalized() if side.length_squared() > 0.01 else Vector3.RIGHT
		for b_i in range(branches):
			var idx := randi_range(1, points.size() - 2)
			var start_p := points[idx]
			var fork_dir := (
				along * randf_range(0.35, 0.85)
				+ side * (1.0 if randf() > 0.5 else -1.0) * randf_range(0.45, 1.0)
				+ Vector3.UP * randf_range(-0.25, 0.45)
			).normalized()
			var fork_end := start_p + fork_dir * clampf(seg_len * randf_range(0.24, 0.45), 0.45, 2.4)
			fork_end.y = maxf(fork_end.y, 0.06)
			var fork_pts := _build_points(start_p, fork_end, jag * 0.55)
			var fork_mi := MeshInstance3D.new()
			fork_mi.mesh = _build_crossed_ribbon(fork_pts, width * 0.58)
			var fmat := Glow.material(color.lerp(Color.WHITE, 0.3), 3.4)
			fork_mi.material_override = fmat
			fork_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			fx.add_child(fork_mi)
			branch_mats.append(fmat)

	# Optional dynamic OmniLight3D illuminating the ground & nearby enemies.
	var light: OmniLight3D = null
	if with_light:
		light = OmniLight3D.new()
		light.light_color = color.lerp(Color.WHITE, 0.25)
		light.light_energy = 3.2
		light.omni_range = clampf(from.distance_to(to) * 1.4, 5.5, 11.0)
		light.omni_attenuation = 1.6
		fx.add_child(light)
		light.global_position = from.lerp(to, 0.5) + Vector3.UP * 0.45

	var tween := fx.create_tween()
	tween.set_parallel(true)
	tween.tween_property(outer_mat, "albedo_color:a", 0.0, duration).set_ease(Tween.EASE_IN)
	tween.tween_property(core_mat, "albedo_color:a", 0.0, duration * 0.85).set_ease(Tween.EASE_IN)
	for fmat in branch_mats:
		tween.tween_property(fmat, "albedo_color:a", 0.0, duration * 0.8).set_ease(Tween.EASE_IN)
	if light:
		tween.tween_property(light, "light_energy", 0.0, duration).set_ease(Tween.EASE_OUT)
	tween.chain().tween_callback(fx.queue_free)


static func _build_points(from: Vector3, to: Vector3, jag: float) -> Array[Vector3]:
	var length := from.distance_to(to)
	var segments := clampi(int(length / 0.38), 3, 18)
	var along := (to - from).normalized()
	var side := along.cross(Vector3.UP)
	side = side.normalized() if side.length_squared() > 0.01 else Vector3.RIGHT
	var up := side.cross(along).normalized()
	var points: Array[Vector3] = [from]
	for i in range(1, segments):
		var t := float(i) / float(segments)
		var env := sin(t * PI)
		var wobble := (
			side * randf_range(-jag, jag) * env
			+ up * randf_range(-jag * 0.55, jag * 0.7) * env
		)
		var p := from.lerp(to, t) + wobble
		p.y = maxf(p.y, 0.05)
		points.append(p)
	points.append(to)
	return points


static func _build_crossed_ribbon(points: Array[Vector3], width: float) -> ImmediateMesh:
	var mesh := ImmediateMesh.new()
	mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	var hw := width * 0.5
	for i in range(points.size() - 1):
		var a := points[i]
		var b := points[i + 1]
		var seg := b - a
		if seg.length_squared() < 0.00001:
			continue
		var along := seg.normalized()
		var side := along.cross(Vector3.UP)
		side = side.normalized() if side.length_squared() > 0.01 else Vector3.RIGHT
		var up := side.cross(along).normalized()
		# Ribbon 1 (horizontal — reads crisp from top-down camera)
		var w1 := side * hw
		mesh.surface_add_vertex(a - w1)
		mesh.surface_add_vertex(a + w1)
		mesh.surface_add_vertex(b + w1)
		mesh.surface_add_vertex(a - w1)
		mesh.surface_add_vertex(b + w1)
		mesh.surface_add_vertex(b - w1)
		# Ribbon 2 (vertical — reads volumetric from angled / zoomed-in camera)
		var w2 := up * hw
		mesh.surface_add_vertex(a - w2)
		mesh.surface_add_vertex(a + w2)
		mesh.surface_add_vertex(b + w2)
		mesh.surface_add_vertex(a - w2)
		mesh.surface_add_vertex(b + w2)
		mesh.surface_add_vertex(b - w2)
	mesh.surface_end()
	return mesh
