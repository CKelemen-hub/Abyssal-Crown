class_name AfterimageDecoy
extends Node3D
## A dark afterimage left where a character stood: a copy of every visible
## MeshInstance3D under `source` (placeholder shapes or a skinned model in its
## current pose), with a glowing rim and glowing eyes, wrapped in a swirl of
## mist. After `lifetime` it implodes into a flash. Works with any body.
## AfterimageDecoy.spawn(parent, source, colours)

const SHADER := preload("res://core/feel/shaders/shade_dissolve.gdshader")
const RIBBON_SHADER := preload("res://core/feel/shaders/ink_ribbon.gdshader")
const CIRCLE_SHADER := preload("res://core/feel/shaders/rune_circle.gdshader")
## How long the collapse takes, ending exactly at `lifetime`.
const COLLAPSE_TIME := 0.12

## Colours and options for spawn(). Only set what differs from the defaults.
class Style:
	var body := Color(0.043, 0.055, 0.082)
	var rim := Color(0.62, 0.32, 1.0)
	var eyes := Color(0.31, 0.86, 0.78)
	## Mist: dark smoke colour and the glowing wisps in it.
	var mist := Color(0.03, 0.13, 0.14, 0.8)
	var wisps := Color(0.31, 0.86, 0.78)
	## Arcs crackling around the mist ring (alpha 0 = none).
	var lightning := Color(0.0, 0.0, 0.0, 0.0)
	## 0 = copy the pose as it is; above 0 squashes and leans the copy forward
	## (for bodies that have no crouch pose of their own).
	var crouch := 0.2
	## Eye positions in the source's local space. Empty = guessed from its size.
	var eye_points := PackedVector3Array()
	var ring_radius := 1.1

var _style: Style
var _lifetime := 0.6
var _age := 0.0
var _material: ShaderMaterial
var _pose: Node3D
var _ring: Node3D
var _ring_materials: Array[ShaderMaterial] = []
var _eye_material: StandardMaterial3D
var _arc_timer := 0.0
var _chest := Vector3.ZERO
var _flashed := false


## parent: where the effect lives (the room). source: the character node whose
## meshes are copied (its transform is the decoy's). lifetime: seconds until it
## implodes (match the gameplay blast).
static func spawn(parent: Node, source: Node3D, style: Style = null, lifetime: float = 0.6) -> AfterimageDecoy:
	var fx := AfterimageDecoy.new()
	fx._style = style if style != null else Style.new()
	fx._lifetime = maxf(lifetime, COLLAPSE_TIME)
	parent.add_child(fx)
	fx.global_transform = Transform3D(source.global_transform.basis.orthonormalized(), source.global_position)
	fx._build(source)
	return fx


func _build(source: Node3D) -> void:
	var s := _style
	_pose = Node3D.new()
	add_child(_pose)
	_pose.basis = Basis(Vector3.RIGHT, -s.crouch * 0.55) * Basis.from_scale(Vector3(1.0 + s.crouch * 0.15, 1.0 - s.crouch * 0.75, 1.0 + s.crouch * 0.15))
	_material = FxKit.shader_material(SHADER, {
		"body_color": s.body,
		"rim_color": s.rim,
		"burn_color": s.wisps,
	})
	var to_local := source.global_transform.affine_inverse()
	var bounds := AABB()
	var first := true
	for mi in _collect_meshes(source):
		var mesh: Mesh = mi.mesh
		var skin_ref := mi.get_skin_reference()
		if mi.skin != null and skin_ref != null and skin_ref.get_skeleton().is_valid():
			var baked := mi.bake_mesh_from_current_skeleton_pose()
			if baked != null:
				mesh = baked
		var copy := FxKit.mesh_node(_pose, mesh, _material)
		copy.transform = to_local * mi.global_transform
		var box := copy.transform * mesh.get_aabb()
		bounds = box if first else bounds.merge(box)
		first = false
	if first:
		bounds = AABB(Vector3(-0.3, 0.0, -0.3), Vector3(0.6, 1.8, 0.6))
	_chest = _pose.transform * (bounds.get_center() + Vector3.UP * bounds.size.y * 0.1)
	_add_eyes(bounds)
	_add_chest_star()
	_add_mist()


func _add_chest_star() -> void:
	var halo := QuadMesh.new()
	halo.size = Vector2(0.55, 0.55)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	mat.albedo_texture = FxKit.soft_dot()
	mat.albedo_color = FxKit.hdr(_style.rim, 2.8)
	mat.disable_fog = true
	var star := FxKit.mesh_node(_pose, halo, mat)
	star.position = _chest + Vector3(0.0, 0.04, -0.22)


## Shadow-smoke & violet lightning dash trail connecting `from` to `to`, plus a
## glowing purple rune ring at the landing point (from shadow_space.mp4).
static func trail(parent: Node, from: Vector3, to: Vector3, edge: Color, glow: Color, duration: float = 0.5) -> void:
	var holder := Node3D.new()
	parent.add_child(holder)
	var a := from + Vector3.UP * 0.75
	var b := to + Vector3.UP * 0.75
	var span := b - a
	var length := maxf(span.length(), 0.2)
	var side := span.normalized().cross(Vector3.UP).normalized()
	if side.length() < 0.1:
		side = Vector3.RIGHT
	var pts := PackedVector3Array()
	var sides := PackedVector3Array()
	var segs := 18
	for i in segs + 1:
		var t := float(i) / segs
		var wave := sin(t * PI * 2.5) * 0.22
		pts.append(a.lerp(b, t) + side * wave)
		sides.append(side)
	var rmat := FxKit.shader_material(RIBBON_SHADER, {
		"ink_color": Color(0.03, 0.05, 0.09, 0.88),
		"edge_color": edge,
		"core_color": Color(glow.r, glow.g, glow.b, 0.35),
		"edge_energy": 2.6,
		"taper": 1.0,
		"reveal": 1.0,
		"dissolve": 0.0,
		"seed": randf() * 10.0,
	})
	FxKit.mesh_node(holder, FxKit.ribbon(pts, sides, 0.65), rmat)
	# Landing purple rune ring.
	var cmat := FxKit.shader_material(CIRCLE_SHADER, {
		"main_color": glow,
		"hot_color": glow.lerp(Color.WHITE, 0.55),
		"fill_color": Color(0.05, 0.02, 0.12, 0.22),
		"extent": 1.2,
		"expand": 1.0,
		"fade": 1.0,
		"seed": randf() * 10.0,
	})
	var ring := FxKit.mesh_node(holder, FxKit.floor_quad(2.3), cmat)
	ring.global_position = to + Vector3.UP * FxKit.FLOOR_LIFT
	LightningArc.spawn(parent, a, b, glow.lerp(Color.WHITE, 0.3), 0.18, 0.07, 0.3)
	var tw := holder.create_tween().set_parallel(true)
	tw.tween_method(func(v: float) -> void: rmat.set_shader_parameter("dissolve", v), 0.0, 1.0, duration)
	tw.tween_method(func(v: float) -> void: cmat.set_shader_parameter("fade", v), 1.0, 0.0, duration)
	tw.chain().tween_callback(holder.queue_free)


static func _collect_meshes(node: Node) -> Array[MeshInstance3D]:
	var found: Array[MeshInstance3D] = []
	if node is MeshInstance3D:
		var mi := node as MeshInstance3D
		if mi.mesh != null and mi.is_visible_in_tree():
			found.append(mi)
	for child in node.get_children():
		found.append_array(_collect_meshes(child))
	return found


func _add_eyes(bounds: AABB) -> void:
	var points := _style.eye_points
	if points.is_empty():
		# Guess: near the top of the body, on its front (-Z) side.
		var y := bounds.position.y + bounds.size.y * 0.92
		var z := bounds.position.z + bounds.size.z * 0.3
		var gap := clampf(bounds.size.x * 0.06, 0.05, 0.1)
		points = PackedVector3Array([Vector3(-gap, y, z), Vector3(gap, y, z)])
	var eye := SphereMesh.new()
	eye.radius = 0.055
	eye.height = 0.075
	eye.radial_segments = 8
	eye.rings = 4
	_eye_material = Glow.material(_style.eyes, 4.0)
	var halo := QuadMesh.new()
	halo.size = Vector2(0.45, 0.45)
	var halo_mat := StandardMaterial3D.new()
	halo_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	halo_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	halo_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	halo_mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	halo_mat.albedo_texture = FxKit.soft_dot()
	halo_mat.albedo_color = FxKit.hdr(_style.eyes, 2.4)
	halo_mat.disable_fog = true
	for p in points:
		var e := FxKit.mesh_node(_pose, eye, _eye_material)
		e.position = p
		var h := FxKit.mesh_node(_pose, halo, halo_mat)
		h.position = p + Vector3(0.0, 0.0, -0.05)


func _add_mist() -> void:
	var s := _style
	var parent := get_parent()
	# Black mist with glowing wisps, swirling around the feet.
	var smoke := FxKit.Burst.new()
	smoke.amount = 24
	smoke.lifetime = _lifetime + 0.2
	smoke.additive = false
	smoke.color = s.mist
	smoke.end_color = Color(s.mist.r, s.mist.g, s.mist.b, 0.0)
	smoke.size = 0.9
	smoke.size_end = 1.4
	smoke.shape = 1
	smoke.radius = s.ring_radius * 0.8
	smoke.direction = Vector3.UP
	smoke.spread = 30.0
	smoke.speed_min = 0.3
	smoke.speed_max = 0.9
	smoke.gravity = Vector3.ZERO
	smoke.orbit = 0.6
	smoke.damping = 0.5
	FxKit.burst(parent, global_position + Vector3.UP * 0.3, smoke)
	var wisps := FxKit.Burst.new()
	wisps.amount = 14
	wisps.lifetime = _lifetime
	wisps.color = FxKit.hdr(s.wisps, 2.0)
	wisps.end_color = Color(s.wisps.r, s.wisps.g, s.wisps.b, 0.0)
	wisps.size = 0.09
	wisps.shape = 2
	wisps.box = Vector3(0.35, 0.9, 0.35)
	wisps.direction = Vector3.UP
	wisps.spread = 40.0
	wisps.speed_min = 0.6
	wisps.speed_max = 1.6
	wisps.gravity = Vector3.ZERO
	FxKit.burst(parent, global_position + Vector3.UP * 0.9, wisps)

	# Two dark ribbons circling the feet.
	_ring = Node3D.new()
	add_child(_ring)
	_ring.position.y = 0.15
	for i in 2:
		var mat := FxKit.shader_material(RIBBON_SHADER, {
			"ink_color": Color(s.mist.r, s.mist.g, s.mist.b, 0.8),
			"edge_color": s.wisps if i == 0 else s.rim,
			"edge_energy": 2.2,
			"taper": 1.0,
			"edge_width": 0.2,
			"seed": randf() * 10.0,
		})
		var r := s.ring_radius * (1.0 - i * 0.18)
		var band := FxKit.mesh_node(_ring, FxKit.arc_band(r * 0.45, r, 250.0, 40), mat)
		band.rotation.y = PI * i
		_ring_materials.append(mat)


func _process(delta: float) -> void:
	_age += delta
	var collapse_start := _lifetime - COLLAPSE_TIME
	_ring.rotation.y -= delta * 5.0
	# Rim shimmer while standing, then the collapse into the chest.
	var standing := clampf(_age / collapse_start, 0.0, 1.0) if collapse_start > 0.0 else 1.0
	var c := clampf((_age - collapse_start) / COLLAPSE_TIME, 0.0, 1.0)
	_material.set_shader_parameter("dissolve", standing * 0.12 + c * 0.9)
	_material.set_shader_parameter("pull", ease(c, 2.0))
	_material.set_shader_parameter("pull_center", global_transform * _chest)
	for mat in _ring_materials:
		mat.set_shader_parameter("dissolve", maxf(standing * 0.3, c))
	_eye_material.albedo_color.a = 1.0 - c

	if _style.lightning.a > 0.0 and c < 1.0:
		_arc_timer -= delta
		if _arc_timer <= 0.0:
			_arc_timer = 0.05
			_ring_arc()

	if c >= 1.0 and not _flashed:
		_flashed = true
		_implode_flash()
	if _age >= _lifetime + 0.05:
		queue_free()


func _ring_arc() -> void:
	var r := _style.ring_radius * randf_range(0.8, 1.05)
	var a := randf() * TAU
	var b := a + randf_range(0.7, 1.4) * (1.0 if randf() < 0.5 else -1.0)
	var from := global_position + Vector3(cos(a) * r, randf_range(0.1, 0.4), sin(a) * r)
	var to := global_position + Vector3(cos(b) * r, randf_range(0.1, 0.6), sin(b) * r)
	LightningArc.spawn(get_parent(), from, to, _style.lightning, 0.12, 0.06, 0.25)


func _implode_flash() -> void:
	var center := global_transform * _chest
	var parent := get_parent()
	var s := FxKit.Burst.new()
	s.amount = 16
	s.lifetime = 0.25
	s.color = FxKit.hdr(_style.wisps, 3.0)
	s.end_color = Color(_style.wisps.r, _style.wisps.g, _style.wisps.b, 0.0)
	s.size = 0.1
	s.shape = 1
	s.radius = 1.2
	s.speed_min = 0.0
	s.speed_max = 0.2
	s.radial_accel = -40.0
	s.gravity = Vector3.ZERO
	s.damping = 0.0
	FxKit.burst(parent, Vector3(center.x, global_position.y + 0.5, center.z), s)
	var puff := FxKit.Burst.new()
	puff.amount = 14
	puff.lifetime = 0.45
	puff.additive = false
	puff.color = Color(0.06, 0.05, 0.08, 0.9)
	puff.end_color = Color(0.06, 0.05, 0.08, 0.0)
	puff.size = 0.85
	puff.size_end = 1.5
	puff.speed_min = 0.8
	puff.speed_max = 2.6
	puff.gravity = Vector3(0.0, 0.6, 0.0)
	FxKit.burst(parent, Vector3(center.x, global_position.y + 0.4, center.z), puff)
	var embers := FxKit.Burst.new()
	embers.amount = 12
	embers.lifetime = 0.5
	embers.color = FxKit.hdr(Color(1.0, 0.45, 0.15), 3.0)
	embers.end_color = Color(0.8, 0.2, 0.05, 0.0)
	embers.size = 0.08
	embers.speed_min = 1.5
	embers.speed_max = 4.5
	embers.gravity = Vector3(0.0, -3.5, 0.0)
	FxKit.burst(parent, Vector3(center.x, global_position.y + 0.4, center.z), embers)
	BurstEffect.ball(parent, center, 0.6, _style.wisps, 0.15)
	FxKit.flash_light(parent, center, _style.rim, 2.5, 4.0, 0.25)
