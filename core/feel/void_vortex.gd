class_name VoidVortex
extends Node3D
## Real-time Godot 4 Void Vortex VFX (Pipeline B of VX-P1).
## Recreates the cel-painted dark-fantasy anime black-hole vortex from
## `art/vfx/placeholder/void_vortex/void_vortex_v001.blend` using procedural
## tapered spiral ribbons, shadow ribbons, a Fresnel singularity core, orbiting
## shards, ground lightning tendrils, and a pulsing rim light.
## Fire-and-forget: call `VoidVortex.spawn(...)`.

const RIBBON_SHADER := preload("res://core/feel/shaders/void_vortex.gdshader")
const CORE_SHADER := preload("res://core/feel/shaders/void_core.gdshader")
const ACCRETION_SHADER := preload("res://core/feel/shaders/void_accretion.gdshader")

var _duration := 3.0
var _age := 0.0
var _base_scale := 1.0
var _layers: Array[Dictionary] = []
var _materials: Array[ShaderMaterial] = []
var _core: MeshInstance3D
var _core_mat: ShaderMaterial
var _halo_mat: StandardMaterial3D
var _light: OmniLight3D
var _light_base_energy := 2.6
var _particles: GPUParticles3D


## Spawns a real-time cel-painted Void Vortex at `center` (floor position).
static func spawn(
	parent: Node,
	center: Vector3,
	radius: float = 3.2,
	duration: float = 3.0,
	primary: Color = Color(0.56, 0.14, 1.0),
	highlight: Color = Color(0.94, 0.22, 0.92),
	core_ink: Color = Color(0.03, 0.01, 0.08)
) -> VoidVortex:
	var fx := VoidVortex.new()
	fx.name = "VoidVortex"
	fx._duration = maxf(duration, 0.6)
	fx._base_scale = maxf(radius / 3.0, 0.35)
	parent.add_child(fx)
	fx.global_position = Vector3(center.x, center.y + 1.15 * fx._base_scale, center.z)
	fx._build(primary, highlight, core_ink)

	# Ground lightning tendrils crackling on the arena floor beneath the singularity.
	GroundLightning.spawn_disc(
		parent,
		Vector3(center.x, center.y, center.z),
		radius * 1.15,
		minf(duration, 2.6),
		primary,
		true
	)
	return fx


func _build(primary: Color, highlight: Color, core_ink: Color) -> void:
	# Tilt the vortex plane toward the top-down camera so its singularity & spiral arms read cleanly.
	var plane := Node3D.new()
	plane.name = "VortexPlane"
	plane.rotation_degrees = Vector3(-54.0, 0.0, 0.0)
	add_child(plane)

	# 1. Dark abyssal halo behind the core for contrast against bright or dark floors.
	var halo := MeshInstance3D.new()
	var halo_mesh := QuadMesh.new()
	halo_mesh.size = Vector2(5.4, 5.4)
	halo.mesh = halo_mesh
	halo.position = Vector3(0.0, 0.0, -0.35)
	halo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_halo_mat = StandardMaterial3D.new()
	_halo_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_halo_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_halo_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	_halo_mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	_halo_mat.albedo_color = Color(core_ink.r, core_ink.g, core_ink.b, 0.55)
	_halo_mat.albedo_texture = _make_radial_halo_texture()
	halo.material_override = _halo_mat
	plane.add_child(halo)

	# 2. True 3D Black Hole Singularity Core:
	#    (a) Opaque pitch-black 3D Event Horizon sphere with blazing photon edge
	#    (b) Sculpted 3D Equatorial Accretion Disk slicing across the front & back
	#    (c) Sculpted 3D Gravitational Lensing Arch warping light over the top & bottom
	#    (d) Deep 3D Gravity-Well Suction Funnel pulling energy into the singularity
	var bh_root := Node3D.new()
	bh_root.name = "BlackHole3D"
	# Tilt the black hole slightly asymmetrically so the 3D accretion disk slices dramatically
	# across the solid black sphere from the top-down camera angle.
	bh_root.rotation_degrees = Vector3(38.0, 18.0, -14.0)
	plane.add_child(bh_root)

	_core = MeshInstance3D.new()
	var sphere := SphereMesh.new()
	sphere.radius = 0.72
	sphere.height = 1.44
	sphere.radial_segments = 36
	sphere.rings = 20
	_core.mesh = sphere
	_core.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_core_mat = ShaderMaterial.new()
	_core_mat.shader = CORE_SHADER
	_core_mat.set_shader_parameter("core_color", Color(0.003, 0.001, 0.008, 1.0))
	_core_mat.set_shader_parameter("rim_color", primary.lerp(highlight, 0.4))
	_core_mat.set_shader_parameter("hot_rim_color", highlight.lerp(Color.WHITE, 0.75))
	_core.material_override = _core_mat
	bh_root.add_child(_core)

	var mat_accretion := _make_accretion_material(core_ink, primary, highlight, 3.8, 2.8, 1.5)
	var mat_lensing := _make_accretion_material(core_ink, primary, highlight, 3.2, -1.9, 1.1)

	# (b) 3D Equatorial Accretion Disk (thick sculpted disk wrapping the event horizon in XZ)
	var disk_layer := _add_layer(bh_root, "AccretionDisk", 0.0, Vector3(0.04, 0.0, 0.0))
	var eq_disk := _make_mesh_node(_build_accretion_disk(0.74, 2.25, 0.14, 48), mat_accretion)
	disk_layer.add_child(eq_disk)
	# Second thinner inner photon disk slightly offset for volumetric thickness
	var inner_disk := _make_mesh_node(_build_accretion_disk(0.73, 1.48, -0.06, 40), mat_accretion)
	inner_disk.rotation_degrees = Vector3(5.0, 0.0, -4.0)
	disk_layer.add_child(inner_disk)

	# (c) 3D Gravitational Lensing Arches (warped light bending OVER and UNDER the event horizon)
	var lens_top := _make_mesh_node(_build_lensing_shell(0.76, 1.52, 40, 1.0), mat_lensing)
	bh_root.add_child(lens_top)
	var lens_bot := _make_mesh_node(_build_lensing_shell(0.76, 1.38, 36, -1.0), mat_lensing)
	bh_root.add_child(lens_bot)

	# (d) 3D Gravity-Well Suction Funnel curving inward behind the sphere
	var funnel := _make_mesh_node(_build_gravity_funnel(0.68, 1.85, 0.85, 36), mat_lensing)
	funnel.rotation_degrees = Vector3(90.0, 0.0, 0.0)
	funnel.position = Vector3(0.0, 0.0, -0.18)
	plane.add_child(funnel)

	# Shared materials for bright inner energy, outer spiral ribbons, and dark shadow ribbons.
	var mat_inner := _make_ribbon_material(core_ink, primary, highlight, 3.0, 2.5, 0.07, 5.2, false)
	var mat_outer := _make_ribbon_material(core_ink, primary, highlight, 2.5, 1.7, 0.11, 3.6, false)
	var mat_shadow := _make_ribbon_material(core_ink, primary, highlight, 1.4, -1.2, 0.08, 3.0, true)
	var mat_wisp := _make_ribbon_material(core_ink, primary, highlight, 3.2, 3.1, 0.05, 6.0, false)

	# 3. Inner Energy Rings (5 fast-spinning tight rings hugging the event horizon).
	var inner_root := _add_layer(plane, "InnerRings", 2.65, Vector3(0.18, 0.12, 0.0))
	for i in 5:
		var a0 := TAU * float(i) / 5.0 + float(i) * 0.37
		var r_start := 0.78 + float(i % 3) * 0.14
		var r_end := r_start + 0.42 + float(i % 2) * 0.18
		var mesh := _build_spiral_ribbon(r_start, r_end, a0, a0 + TAU * 0.78, 0.20, 0.06, 26, float(i) * 0.19, (float(i) - 2.0) * 0.08)
		var mi := _make_mesh_node(mesh, mat_inner)
		mi.rotation_degrees = Vector3(float(i - 2) * 7.0, float(i - 2) * 5.0, 0.0)
		inner_root.add_child(mi)

	# 4. Dark Shadow Ribbons (3 counter-rotating ink ribbons for dramatic anime depth).
	var shadow_root := _add_layer(plane, "ShadowRibbons", -1.15, Vector3(-0.14, 0.16, 0.0))
	for i in 3:
		var a0 := TAU * float(i) / 3.0 + 0.5
		var mesh := _build_spiral_ribbon(0.95, 2.35, a0, a0 + TAU * 0.85, 0.38, 0.10, 32, 0.33 + float(i) * 0.27, (float(i) - 1.0) * 0.12)
		shadow_root.add_child(_make_mesh_node(mesh, mat_shadow))

	# 5. Outer Sweeping Spiral Arms (6 asymmetrical cel-painted brush ribbons).
	var outer_root := _add_layer(plane, "OuterRibbons", 1.35, Vector3(0.10, -0.14, 0.0))
	var arm_radii := [
		[1.05, 2.85, 0.88, 0.34],
		[1.15, 2.55, 0.72, 0.28],
		[0.98, 3.05, 0.95, 0.38],
		[1.25, 2.65, 0.68, 0.26],
		[1.10, 2.95, 0.82, 0.32],
		[1.30, 2.40, 0.62, 0.24],
	]
	for i in arm_radii.size():
		var cfg: Array = arm_radii[i]
		var a0 := TAU * float(i) / float(arm_radii.size()) + float(i % 2) * 0.35
		var mesh := _build_spiral_ribbon(cfg[0], cfg[1], a0, a0 + TAU * cfg[2], cfg[3], 0.12, 36, 0.11 + float(i) * 0.16, (float(i % 3) - 1.0) * 0.14)
		var mi := _make_mesh_node(mesh, mat_outer)
		mi.rotation_degrees = Vector3(float(i - 2) * 4.5, float((i % 3) - 1) * 5.0, 0.0)
		outer_root.add_child(mi)

	# 6. Thin Outer Energy Wisps (4 slender high-speed arcs).
	var wisp_root := _add_layer(plane, "EnergyWisps", 2.05, Vector3(-0.08, -0.10, 0.0))
	for i in 4:
		var a0 := TAU * float(i) / 4.0 + 0.25
		var mesh := _build_spiral_ribbon(1.65 + float(i % 2) * 0.35, 3.25, a0, a0 + TAU * 0.65, 0.09, 0.04, 28, 0.71 + float(i) * 0.17, 0.05)
		wisp_root.add_child(_make_mesh_node(mesh, mat_wisp))

	# 7. Orbiting Violet-Magenta Shards (GPUParticles3D, capped at 32).
	_particles = GPUParticles3D.new()
	_particles.name = "VoidShards"
	_particles.amount = 32
	_particles.lifetime = 1.4
	_particles.preprocess = 0.4
	_particles.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var pmat := ParticleProcessMaterial.new()
	pmat.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_RING
	pmat.emission_ring_axis = Vector3.FORWARD
	pmat.emission_ring_radius = 2.9
	pmat.emission_ring_inner_radius = 1.2
	pmat.emission_ring_height = 0.6
	pmat.gravity = Vector3.ZERO
	pmat.radial_accel_min = -3.8
	pmat.radial_accel_max = -1.6
	pmat.orbit_velocity_min = 0.55
	pmat.orbit_velocity_max = 1.15
	pmat.scale_min = 0.06
	pmat.scale_max = 0.18
	pmat.color = highlight.lerp(Color.WHITE, 0.35)
	_particles.process_material = pmat
	var shard := PrismMesh.new()
	shard.size = Vector3(0.45, 0.9, 0.25)
	var smat := StandardMaterial3D.new()
	smat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	smat.albedo_color = highlight.lerp(Color.WHITE, 0.45) * 2.4
	shard.material = smat
	_particles.draw_pass_1 = shard
	plane.add_child(_particles)

	# 8. Single shadowless pulsing OmniLight3D.
	_light = OmniLight3D.new()
	_light.light_color = primary.lerp(highlight, 0.45)
	_light.light_energy = _light_base_energy
	_light.omni_range = 7.5 * _base_scale
	_light.shadow_enabled = false
	add_child(_light)

	scale = Vector3.ONE * 0.05


func _process(delta: float) -> void:
	_age += delta
	if _age >= _duration:
		queue_free()
		return

	# Snappy 0.18 s scale-in, sustained swirl, 0.30 s collapse into the void.
	var fade_in := clampf(_age / 0.18, 0.0, 1.0)
	var fade_out := clampf((_duration - _age) / 0.30, 0.0, 1.0)
	var env := minf(fade_in, fade_out)
	var eased := 1.0 - pow(1.0 - env, 3.0)
	scale = Vector3.ONE * (_base_scale * lerpf(0.08, 1.0, eased))

	# Spin each layer at its own angular velocity with subtle organic wobble.
	for layer in _layers:
		var node: Node3D = layer["node"]
		var speed: float = layer["speed"]
		var wobble: Vector3 = layer["wobble"]
		node.rotation.z += speed * delta
		node.rotation.x = sin(_age * 2.1 + speed) * wobble.x
		node.rotation.y = cos(_age * 1.7 - speed) * wobble.y

	# Pulse the core sphere and light.
	var pulse := 1.0 + sin(_age * 6.5) * 0.045
	if _core:
		_core.scale = Vector3.ONE * pulse
	if _halo_mat:
		_halo_mat.albedo_color.a = 0.55 * fade_out
	for mat in _materials:
		mat.set_shader_parameter("fade_alpha", fade_out)
	if _light:
		_light.light_energy = _light_base_energy * env * (0.9 + 0.18 * sin(_age * 9.0))
	if _particles and fade_out < 0.25:
		_particles.emitting = false


func _add_layer(parent: Node3D, layer_name: String, speed: float, wobble: Vector3) -> Node3D:
	var n := Node3D.new()
	n.name = layer_name
	parent.add_child(n)
	_layers.append({"node": n, "speed": speed, "wobble": wobble})
	return n


func _make_accretion_material(
	ink: Color,
	primary: Color,
	highlight: Color,
	emission: float,
	spin: float,
	inward: float
) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = ACCRETION_SHADER
	mat.set_shader_parameter("ink_color", ink)
	mat.set_shader_parameter("deep_color", ink.lerp(primary, 0.45))
	mat.set_shader_parameter("primary_color", primary)
	mat.set_shader_parameter("highlight_color", highlight)
	mat.set_shader_parameter("hot_color", highlight.lerp(Color.WHITE, 0.82))
	mat.set_shader_parameter("emission_strength", emission)
	mat.set_shader_parameter("spin_speed", spin)
	mat.set_shader_parameter("inward_speed", inward)
	mat.set_shader_parameter("fade_alpha", 1.0)
	_materials.append(mat)
	return mat


## Builds a 3D curved Equatorial Accretion Disk in the XZ plane around the black hole.
## UV.x = angle (0..1), UV.y = radial distance (0 = inner photon edge, 1 = outer rim).
static func _build_accretion_disk(r_inner: float, r_outer: float, warp_y: float, segments: int) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rings := 6
	var verts := PackedVector3Array()
	var uvs := PackedVector2Array()
	var norms := PackedVector3Array()

	for j in rings + 1:
		var v := float(j) / float(rings)
		var r := lerpf(r_inner, r_outer, pow(v, 1.15))
		var y_curve := sin(v * PI) * warp_y
		for i in segments + 1:
			var u := float(i) / float(segments)
			var ang := u * TAU
			var ripple := sin(ang * 3.0 + v * 5.0) * 0.04 * sin(v * PI)
			verts.append(Vector3(cos(ang) * r, y_curve + ripple, sin(ang) * r))
			uvs.append(Vector2(u, v))
			norms.append(Vector3.UP)

	var stride := segments + 1
	for j in rings:
		for i in segments:
			var a := j * stride + i
			var b := (j + 1) * stride + i
			_add_tri_simple(st, verts, uvs, norms, a, b, b + 1)
			_add_tri_simple(st, verts, uvs, norms, a, b + 1, a + 1)
	return st.commit()


## Builds a 3D Gravitational Lensing Arch (warped dome curving over the top or bottom
## of the event horizon sphere, like relativistic light bending in Gargantua).
static func _build_lensing_shell(r_inner: float, r_outer: float, segments: int, sign_y: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rings := 5
	var verts := PackedVector3Array()
	var uvs := PackedVector2Array()
	var norms := PackedVector3Array()

	for j in rings + 1:
		var v := float(j) / float(rings)
		var r := lerpf(r_inner, r_outer, v)
		# Curve up/down over the back of the event horizon so it wraps the sphere in 3D.
		var z_bow := -sin(v * PI * 0.85) * 0.34
		for i in segments + 1:
			var u := float(i) / float(segments)
			var ang := lerpf(0.0, PI, u)
			var x := cos(ang) * r
			var y := sign_y * sin(ang) * r * (0.92 + 0.14 * v)
			var z := z_bow * sin(ang)
			verts.append(Vector3(x, y, z))
			uvs.append(Vector2(u, v))
			norms.append(Vector3(0.0, 0.0, 1.0))

	var stride := segments + 1
	for j in rings:
		for i in segments:
			var a := j * stride + i
			var b := (j + 1) * stride + i
			_add_tri_simple(st, verts, uvs, norms, a, b, b + 1)
			_add_tri_simple(st, verts, uvs, norms, a, b + 1, a + 1)
	return st.commit()


## Builds a 3D parabolic Gravity-Well Suction Funnel pulling spacetime inward into the core.
static func _build_gravity_funnel(r_inner: float, r_outer: float, depth: float, segments: int) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rings := 6
	var verts := PackedVector3Array()
	var uvs := PackedVector2Array()
	var norms := PackedVector3Array()

	for j in rings + 1:
		var v := float(j) / float(rings)
		var r := lerpf(r_inner, r_outer, v)
		var y := -depth * pow(1.0 - v, 1.8)
		for i in segments + 1:
			var u := float(i) / float(segments)
			var ang := u * TAU
			verts.append(Vector3(cos(ang) * r, y, sin(ang) * r))
			uvs.append(Vector2(u, v))
			norms.append(Vector3.UP)

	var stride := segments + 1
	for j in rings:
		for i in segments:
			var a := j * stride + i
			var b := (j + 1) * stride + i
			_add_tri_simple(st, verts, uvs, norms, a, b, b + 1)
			_add_tri_simple(st, verts, uvs, norms, a, b + 1, a + 1)
	return st.commit()


static func _add_tri_simple(
	st: SurfaceTool,
	verts: PackedVector3Array,
	uvs: PackedVector2Array,
	norms: PackedVector3Array,
	i0: int,
	i1: int,
	i2: int
) -> void:
	for idx in [i0, i1, i2]:
		st.set_normal(norms[idx])
		st.set_uv(uvs[idx])
		st.add_vertex(verts[idx])


func _make_ribbon_material(
	ink: Color,
	primary: Color,
	highlight: Color,
	emission: float,
	scroll: float,
	flutter: float,
	freq: float,
	is_shadow: bool
) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = RIBBON_SHADER
	mat.set_shader_parameter("ink_color", ink)
	mat.set_shader_parameter("deep_color", ink.lerp(primary, 0.45))
	mat.set_shader_parameter("primary_color", primary)
	mat.set_shader_parameter("highlight_color", highlight)
	mat.set_shader_parameter("hot_color", highlight.lerp(Color.WHITE, 0.72))
	mat.set_shader_parameter("emission_strength", emission)
	mat.set_shader_parameter("scroll_speed", scroll)
	mat.set_shader_parameter("flutter_amp", flutter)
	mat.set_shader_parameter("flutter_freq", freq)
	mat.set_shader_parameter("shadow_mode", 1.0 if is_shadow else 0.0)
	mat.set_shader_parameter("fade_alpha", 1.0)
	_materials.append(mat)
	return mat


func _make_mesh_node(mesh: ArrayMesh, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi


## Builds a tapered, slightly cupped spiral ribbon ArrayMesh in the XY plane.
## UV.x = u (0..1 along length), UV.y = v (0..1 across width),
## COLOR.r = taper envelope, COLOR.g = seed.
static func _build_spiral_ribbon(
	r_start: float,
	r_end: float,
	angle_start: float,
	angle_end: float,
	max_width: float,
	cup_depth: float,
	segments: int,
	seed: float,
	z_offset: float
) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	var verts := PackedVector3Array()
	var uvs := PackedVector2Array()
	var cols := PackedColorArray()
	var norms := PackedVector3Array()

	for i in segments + 1:
		var u := float(i) / float(segments)
		var ang := lerpf(angle_start, angle_end, u)
		# Organic radial undulation so ribbons never look like perfect circles.
		var r := lerpf(r_start, r_end, pow(u, 0.85))
		r += sin(u * TAU * 1.5 + seed * 9.0) * 0.14 * sin(u * PI)
		var z_wave := z_offset + sin(u * TAU + seed * 5.0) * 0.16

		var center := Vector3(cos(ang) * r, sin(ang) * r, z_wave)
		var radial := Vector3(cos(ang), sin(ang), 0.0)
		var tangent := Vector3(-sin(ang), cos(ang), 0.0)
		var normal := Vector3(0.0, 0.0, 1.0)

		# Taper profile: sharp pointed tail, swells around u = 0.38, tapers to a brush tip.
		var env := pow(sin(u * PI), 0.75) * (0.78 + 0.22 * sin(u * TAU * 2.0 + seed * 7.0))
		var half_w := max_width * 0.5 * maxf(env, 0.04)

		# 3 vertices across the width (left edge, cupped center, right edge)
		var tilt := sin(u * PI + seed * 3.0) * 0.35
		var across_dir := (radial * cos(tilt) + normal * sin(tilt)).normalized()
		var cup_normal := tangent.cross(across_dir).normalized()

		var p0 := center - across_dir * half_w
		var p1 := center + cup_normal * (cup_depth * env)
		var p2 := center + across_dir * half_w

		verts.append(p0)
		verts.append(p1)
		verts.append(p2)

		uvs.append(Vector2(u, 0.0))
		uvs.append(Vector2(u, 0.5))
		uvs.append(Vector2(u, 1.0))

		var c := Color(env, fposmod(seed, 1.0), 0.0, 1.0)
		cols.append(c)
		cols.append(c)
		cols.append(c)

		norms.append(cup_normal)
		norms.append(cup_normal)
		norms.append(cup_normal)

	for i in segments:
		var a := i * 3
		var b := (i + 1) * 3
		# Left strip quad (p0 -> p1)
		_add_tri(st, verts, uvs, cols, norms, a, b, b + 1)
		_add_tri(st, verts, uvs, cols, norms, a, b + 1, a + 1)
		# Right strip quad (p1 -> p2)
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


static func _make_radial_halo_texture() -> GradientTexture2D:
	var grad := Gradient.new()
	grad.offsets = PackedFloat32Array([0.0, 0.42, 0.78, 1.0])
	grad.colors = PackedColorArray([
		Color(0.03, 0.01, 0.08, 0.95),
		Color(0.18, 0.04, 0.42, 0.55),
		Color(0.38, 0.08, 0.72, 0.16),
		Color(0.0, 0.0, 0.0, 0.0),
	])
	var tex := GradientTexture2D.new()
	tex.gradient = grad
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(0.5, 0.0)
	tex.width = 128
	tex.height = 128
	return tex
