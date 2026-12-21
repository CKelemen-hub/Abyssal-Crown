class_name FxKit
## Small shared helpers for the effect classes in core/feel: shader materials,
## one-shot GPU particle bursts, short-lived lights, mesh builders and timers.
## Nothing here knows about any game; colours and sizes always come in.

## Floor effects sit this far above the given floor point, so they draw above
## shallow water and floor decals without z-fighting.
const FLOOR_LIFT := 0.07

static var _soft_dot: GradientTexture2D
static var _shard_mesh: ArrayMesh


## Colour brighter than white (keeps alpha), so the screen glow picks it up.
static func hdr(color: Color, energy: float) -> Color:
	return Color(color.r * energy, color.g * energy, color.b * energy, color.a)


static func shader_material(shader: Shader, params: Dictionary = {}) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = shader
	for key: String in params:
		mat.set_shader_parameter(key, params[key])
	return mat


## A mesh node that never casts shadows, added to `parent`.
static func mesh_node(parent: Node, mesh: Mesh, material: Material) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = material
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	parent.add_child(node)
	return node


## Frees `node` after `seconds` of game time.
static func free_after(node: Node, seconds: float) -> void:
	var tween := node.create_tween()
	tween.tween_interval(seconds)
	tween.tween_callback(node.queue_free)


## A short light pulse with no shadows: rises fast, fades over `duration`.
static func flash_light(parent: Node, position: Vector3, color: Color, energy: float, light_range: float, duration: float) -> OmniLight3D:
	var light := OmniLight3D.new()
	light.light_color = color
	light.light_energy = energy
	light.omni_range = light_range
	light.shadow_enabled = false
	parent.add_child(light)
	light.global_position = position
	var tween := light.create_tween()
	tween.tween_property(light, "light_energy", 0.0, duration).set_ease(Tween.EASE_IN)
	tween.tween_callback(light.queue_free)
	return light


## Round soft dot, white with alpha, used by every particle burst.
static func soft_dot() -> GradientTexture2D:
	if _soft_dot == null:
		var gradient := Gradient.new()
		gradient.set_color(0, Color(1.0, 1.0, 1.0, 1.0))
		gradient.set_color(1, Color(1.0, 1.0, 1.0, 0.0))
		gradient.add_point(0.35, Color(1.0, 1.0, 1.0, 0.8))
		_soft_dot = GradientTexture2D.new()
		_soft_dot.gradient = gradient
		_soft_dot.fill = GradientTexture2D.FILL_RADIAL
		_soft_dot.fill_from = Vector2(0.5, 0.5)
		_soft_dot.fill_to = Vector2(1.0, 0.5)
		_soft_dot.width = 64
		_soft_dot.height = 64
	return _soft_dot


## A thin triangle, used for shatter shards.
static func shard_mesh() -> ArrayMesh:
	if _shard_mesh == null:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		st.set_uv(Vector2(0.5, 0.0))
		st.add_vertex(Vector3(0.0, 0.12, 0.0))
		st.set_uv(Vector2(0.0, 1.0))
		st.add_vertex(Vector3(-0.035, -0.08, 0.0))
		st.set_uv(Vector2(1.0, 1.0))
		st.add_vertex(Vector3(0.05, -0.05, 0.0))
		_shard_mesh = st.commit()
	return _shard_mesh


## Settings for FxKit.burst(). Only set what differs from the defaults.
class Burst:
	var amount := 16
	var lifetime := 0.5
	var color := Color.WHITE
	## Colour at the end of life (alpha 0 fades out).
	var end_color := Color(1.0, 1.0, 1.0, 0.0)
	var size := 0.08
	var size_end := 0.0
	var direction := Vector3.UP
	var spread := 180.0
	var speed_min := 2.0
	var speed_max := 5.0
	var gravity := Vector3(0.0, -4.0, 0.0)
	var damping := 2.0
	## 0 = sphere of `radius`; 1 = ring of `radius` around Y; 2 = box `box`.
	var shape := 0
	var radius := 0.2
	var box := Vector3(0.2, 0.2, 0.2)
	var orbit := 0.0
	var radial_accel := 0.0
	var tangential_accel := 0.0
	## Additive glow (sparks, embers) or normal blend (smoke, ink).
	var additive := true
	var mesh: Mesh
	## 1 = all at once, 0 = spread over the lifetime.
	var explosiveness := 1.0
	var spin := 0.0


## One-shot GPU particle burst that frees itself. Returns the node so a caller
## can move it (for example to follow a target) while it plays.
static func burst(parent: Node, position: Vector3, s: Burst, basis: Basis = Basis.IDENTITY) -> GPUParticles3D:
	var p := GPUParticles3D.new()
	p.amount = s.amount
	# Preserve small bursts and avoid changing a running GPU simulation.
	if s.amount > 12 and parent.is_inside_tree():
		var density := float(parent.get_viewport().get_meta(&"burst_density", 1.0))
		p.amount = clampi(roundi(s.amount * density), 12, s.amount)
	p.lifetime = s.lifetime
	p.one_shot = true
	p.explosiveness = s.explosiveness
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.visibility_aabb = AABB(Vector3(-8.0, -4.0, -8.0), Vector3(16.0, 16.0, 16.0))

	var pm := ParticleProcessMaterial.new()
	pm.direction = s.direction
	pm.spread = s.spread
	pm.initial_velocity_min = s.speed_min
	pm.initial_velocity_max = s.speed_max
	pm.gravity = s.gravity
	pm.damping_min = s.damping
	pm.damping_max = s.damping * 1.3
	pm.orbit_velocity_min = s.orbit
	pm.orbit_velocity_max = s.orbit * 1.4
	pm.radial_accel_min = s.radial_accel
	pm.radial_accel_max = s.radial_accel
	pm.tangential_accel_min = s.tangential_accel
	pm.tangential_accel_max = s.tangential_accel * 1.3
	pm.angle_min = 0.0
	pm.angle_max = 360.0
	pm.angular_velocity_min = -s.spin
	pm.angular_velocity_max = s.spin
	pm.scale_min = 0.7
	pm.scale_max = 1.3
	match s.shape:
		1:
			pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_RING
			pm.emission_ring_axis = Vector3.UP
			pm.emission_ring_radius = s.radius
			pm.emission_ring_inner_radius = s.radius * 0.8
			pm.emission_ring_height = 0.05
		2:
			pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
			pm.emission_box_extents = s.box
		_:
			pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
			pm.emission_sphere_radius = s.radius
	var ramp := Gradient.new()
	ramp.set_color(0, s.color)
	ramp.set_color(1, s.end_color)
	var ramp_tex := GradientTexture1D.new()
	ramp_tex.gradient = ramp
	pm.color_ramp = ramp_tex
	var curve := Curve.new()
	curve.add_point(Vector2(0.0, 1.0))
	curve.add_point(Vector2(1.0, s.size_end / maxf(s.size, 0.001)))
	var curve_tex := CurveTexture.new()
	curve_tex.curve = curve
	pm.scale_curve = curve_tex
	p.process_material = pm

	var mesh: Mesh = s.mesh
	if mesh == null:
		var quad := QuadMesh.new()
		quad.size = Vector2(s.size, s.size)
		mesh = quad
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD if s.additive else BaseMaterial3D.BLEND_MODE_MIX
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	mat.vertex_color_use_as_albedo = true
	mat.disable_fog = true
	if s.mesh == null:
		mat.albedo_texture = soft_dot()
	p.material_override = mat
	p.draw_pass_1 = mesh

	parent.add_child(p)
	p.global_transform = Transform3D(basis, position)
	p.emitting = true
	free_after(p, s.lifetime + 0.2)
	return p


# --- Mesh builders -----------------------------------------------------------------

## Flat arc band on the XZ plane around the origin, opening toward -Z.
## UV.x runs along the arc (0 at one tip, 1 at the other), UV.y across it
## (0 = inner edge, 1 = outer edge).
static func arc_band(inner: float, outer: float, arc_degrees: float, segments: int = 28) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var half := deg_to_rad(arc_degrees) * 0.5
	for i in segments:
		var t0 := float(i) / segments
		var t1 := float(i + 1) / segments
		var a0 := lerpf(-half, half, t0)
		var a1 := lerpf(-half, half, t1)
		var d0 := Vector3(-sin(a0), 0.0, -cos(a0))
		var d1 := Vector3(-sin(a1), 0.0, -cos(a1))
		_quad(st, d0 * inner, Vector2(t0, 0.0), d0 * outer, Vector2(t0, 1.0), d1 * outer, Vector2(t1, 1.0), d1 * inner, Vector2(t1, 0.0))
	st.generate_normals()
	return st.commit()


## Flat square on the XZ plane, `size` wide, UV 0..1. Faces up.
static func floor_quad(size: float) -> PlaneMesh:
	var plane := PlaneMesh.new()
	plane.size = Vector2(size, size)
	return plane


## Open tube around Y (a cylinder or a funnel), from y = 0 to `height`.
## UV.x goes around (0..1), UV.y goes up (0 at the bottom, 1 at the top).
static func funnel(bottom_radius: float, top_radius: float, height: float, sides: int = 32, rows: int = 8, twist: float = 0.0) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for row in rows:
		var v0 := float(row) / rows
		var v1 := float(row + 1) / rows
		for side in sides:
			var u0 := float(side) / sides
			var u1 := float(side + 1) / sides
			var p00 := _ring_point(u0, v0, bottom_radius, top_radius, height, twist)
			var p10 := _ring_point(u1, v0, bottom_radius, top_radius, height, twist)
			var p11 := _ring_point(u1, v1, bottom_radius, top_radius, height, twist)
			var p01 := _ring_point(u0, v1, bottom_radius, top_radius, height, twist)
			_quad(st, p00, Vector2(u0, v0), p10, Vector2(u1, v0), p11, Vector2(u1, v1), p01, Vector2(u0, v1))
	st.generate_normals()
	return st.commit()


static func _ring_point(u: float, v: float, r0: float, r1: float, h: float, twist: float) -> Vector3:
	var a := u * TAU + v * twist
	var r := lerpf(r0, r1, v)
	return Vector3(cos(a) * r, v * h, sin(a) * r)


## Dome (upper half of a squashed sphere) around Y. UV.x around, UV.y from the
## rim (0) to the top (1).
static func dome(radius: float, height: float, sides: int = 32, rows: int = 8) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for row in rows:
		var v0 := float(row) / rows
		var v1 := float(row + 1) / rows
		for side in sides:
			var u0 := float(side) / sides
			var u1 := float(side + 1) / sides
			_quad(st, _dome_point(u0, v0, radius, height), Vector2(u0, v0), _dome_point(u1, v0, radius, height), Vector2(u1, v0),
				_dome_point(u1, v1, radius, height), Vector2(u1, v1), _dome_point(u0, v1, radius, height), Vector2(u0, v1))
	st.generate_normals()
	return st.commit()


static func _dome_point(u: float, v: float, radius: float, height: float) -> Vector3:
	var a := u * TAU
	var e := v * PI * 0.5
	return Vector3(cos(a) * cos(e) * radius, sin(e) * height, sin(a) * cos(e) * radius)


## Two vertices per point along `points`, `width` apart across `side`, as one
## ribbon. UV.x along (0..1), UV.y across (0..1).
static func ribbon(points: PackedVector3Array, sides: PackedVector3Array, width: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := points.size()
	for i in n - 1:
		var t0 := float(i) / (n - 1)
		var t1 := float(i + 1) / (n - 1)
		var w0 := sides[i] * width * 0.5
		var w1 := sides[i + 1] * width * 0.5
		_quad(st, points[i] - w0, Vector2(t0, 0.0), points[i + 1] - w1, Vector2(t1, 0.0), points[i + 1] + w1, Vector2(t1, 1.0), points[i] + w0, Vector2(t0, 1.0))
	st.generate_normals()
	return st.commit()


static func _quad(st: SurfaceTool, a: Vector3, ua: Vector2, b: Vector3, ub: Vector2, c: Vector3, uc: Vector2, d: Vector3, ud: Vector2) -> void:
	st.set_uv(ua)
	st.add_vertex(a)
	st.set_uv(ub)
	st.add_vertex(b)
	st.set_uv(uc)
	st.add_vertex(c)
	st.set_uv(ua)
	st.add_vertex(a)
	st.set_uv(uc)
	st.add_vertex(c)
	st.set_uv(ud)
	st.add_vertex(d)


## Horizontal unit vector for a facing (falls back to -Z).
static func flat(direction: Vector3) -> Vector3:
	var d := Vector3(direction.x, 0.0, direction.z)
	return d.normalized() if d.length() > 0.001 else Vector3.FORWARD


## Yaw that turns -Z toward `direction`.
static func yaw(direction: Vector3) -> float:
	var d := flat(direction)
	return atan2(-d.x, -d.z)
