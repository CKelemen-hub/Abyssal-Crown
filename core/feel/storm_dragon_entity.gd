class_name StormDragonEntity
extends Node3D
## High-quality, reusable 3D Eastern Storm Dragon VFX entity.
## Built cleanly so ANY ability (Spiraling Tempest, Dragon's Roar, Twin Dragon Ascension,
## boss skills, etc.) can instantiate, scale, recolor, and orbit/fly it along any curve.
##
## Features:
##   - Sculpted 3D Eastern dragon head (tapered snout, roaring open jaw, fierce brow,
##     twin swept-back branching horns, flaring cheek mane fins, whiskers & glowing eyes)
##   - Sinuous 44-segment tapered serpentine body curved along an arbitrary 3D arc
##   - Continuous jagged dorsal flame-fin ridge running along the spine
##   - Animated serpentine swimming ripple + flowing scale/lightning shader

const DRAGON_SHADER := preload("res://core/feel/shaders/storm_dragon_energy.gdshader")

var _mat: ShaderMaterial
var _eye_mat: StandardMaterial3D


## Builds a coiled/curving 3D Storm Dragon ready to be orbited or animated by any VFX.
## - `orbit_radius`: radius of the circular/spiral path the dragon curves along (metres).
## - `arc_span`: angular length of the dragon's body in radians (e.g. PI * 0.95).
## - `body_scale`: thickness & head scale multiplier (1.0 = ~0.35 m head; scale up for ultimates!).
## - `clockwise`: +1 or -1 direction of travel (head leads in the travel direction).
static func create_coiled(
	orbit_radius: float = 2.6,
	arc_span: float = PI * 0.95,
	body_scale: float = 1.0,
	clockwise: float = 1.0,
	deep_color: Color = Color(0.03, 0.24, 0.88),
	primary_color: Color = Color(0.08, 0.82, 1.0),
	core_color: Color = Color(0.92, 0.99, 1.0),
	head_height: float = 0.88,
	tail_height: float = 0.24
) -> StormDragonEntity:
	var dragon := StormDragonEntity.new()
	dragon.name = "StormDragon"
	dragon._mat = ShaderMaterial.new()
	dragon._mat.shader = DRAGON_SHADER
	dragon._mat.set_shader_parameter("deep_color", deep_color)
	dragon._mat.set_shader_parameter("primary_color", primary_color)
	dragon._mat.set_shader_parameter("core_color", core_color)
	dragon._mat.set_shader_parameter("energy", 1.28)
	dragon._mat.set_shader_parameter("swim_amp", 0.055 * body_scale)
	dragon._mat.set_shader_parameter("fade_alpha", 1.0)

	# 1. Compute smooth 3D serpentine spine curve from Head (t=0) to Tail (t=1)
	var segs := 44
	var spine: Array[Vector3] = []
	var tangents: Array[Vector3] = []
	var rights: Array[Vector3] = []
	var ups: Array[Vector3] = []
	for i in segs + 1:
		var t := float(i) / float(segs)
		# Head sits at angle 0, tail trails behind by -clockwise * arc_span
		var ang := -clockwise * t * arc_span
		# Subtle S-curve radial undulation + graceful vertical rise toward the head
		var r := orbit_radius * (1.0 + sin(t * PI * 2.5) * 0.075 - t * 0.08)
		var y := lerpf(head_height, tail_height, pow(t, 0.85)) + sin(t * PI * 2.0) * (0.14 * body_scale)
		spine.append(Vector3(cos(ang) * r, y, sin(ang) * r))

	for i in segs + 1:
		var prev := spine[maxi(i - 1, 0)]
		var next := spine[mini(i + 1, segs)]
		# Forward vector points FROM tail TOWARD head (i.e. prev - next)
		var fwd := (prev - next).normalized()
		var up := Vector3.UP
		var right := fwd.cross(up).normalized()
		if right.length_squared() < 0.001:
			right = Vector3.RIGHT
		up = right.cross(fwd).normalized()
		tangents.append(fwd)
		rights.append(right)
		ups.append(up)

	# 2. Serpentine tapered 3D body + continuous jagged dorsal ridge fin
	var body_mesh := _build_body_and_ridge(spine, rights, ups, body_scale)
	var body_mi := MeshInstance3D.new()
	body_mi.mesh = body_mesh
	body_mi.material_override = dragon._mat
	body_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	dragon.add_child(body_mi)

	# 3. Sculpted 3D Eastern Dragon Head anchored at spine[0] oriented along tangents[0]
	var head_root := Node3D.new()
	var basis := Basis(rights[0], ups[0], -tangents[0]).orthonormalized()
	head_root.transform = Transform3D(basis, spine[0])
	head_root.scale = Vector3.ONE * body_scale
	dragon.add_child(head_root)

	var head_mi := MeshInstance3D.new()
	head_mi.mesh = _build_dragon_head()
	head_mi.material_override = dragon._mat
	head_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	head_root.add_child(head_mi)

	# 4. Twin blazing white-cyan eyes under the brow ridge
	dragon._eye_mat = StandardMaterial3D.new()
	dragon._eye_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	dragon._eye_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	dragon._eye_mat.albedo_color = core_color * 3.2
	for side: float in [-1.0, 1.0]:
		var eye := MeshInstance3D.new()
		var esp := SphereMesh.new()
		esp.radius = 0.048
		esp.height = 0.065
		eye.mesh = esp
		eye.material_override = dragon._eye_mat
		eye.position = Vector3(side * 0.135, 0.095, -0.18)
		eye.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		head_root.add_child(eye)

	return dragon


## Smoothly fades the entire dragon (body, head, mane, horns & eyes).
func set_fade(alpha: float) -> void:
	var a := clampf(alpha, 0.0, 1.0)
	if _mat:
		_mat.set_shader_parameter("fade_alpha", a)
	if _eye_mat:
		_eye_mat.albedo_color.a = a


## Adjusts emissive energy dynamically (e.g. brighter during impact burst).
func set_energy(val: float) -> void:
	if _mat:
		_mat.set_shader_parameter("energy", val)


static func _build_body_and_ridge(
	spine: Array[Vector3],
	rights: Array[Vector3],
	ups: Array[Vector3],
	s: float
) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	var rings := spine.size() - 1
	var sides := 14
	var ring_verts: Array[PackedVector3Array] = []

	for i in rings + 1:
		var t := float(i) / float(rings)
		# Muscular neck & chest profile tapering cleanly to a whip-like tail tip
		var profile: float
		if t < 0.14:
			profile = lerpf(0.15, 0.25, t / 0.14)
		else:
			profile = 0.25 * pow(1.0 - (t - 0.14) / 0.86, 0.72)
		var rx := maxf(profile * 0.92, 0.014) * s
		var ry := maxf(profile * 1.12, 0.014) * s
		var row := PackedVector3Array()
		for j in sides + 1:
			var a := TAU * float(j) / float(sides)
			var offset := rights[i] * (cos(a) * rx) + ups[i] * (sin(a) * ry)
			row.append(spine[i] + offset)
		ring_verts.append(row)

	# Connect tubular body quads
	for i in rings:
		var t0 := float(i) / float(rings)
		var t1 := float(i + 1) / float(rings)
		for j in sides:
			var u0 := float(j) / float(sides)
			var u1 := float(j + 1) / float(sides)
			var p00 := ring_verts[i][j]
			var p10 := ring_verts[i + 1][j]
			var p11 := ring_verts[i + 1][j + 1]
			var p01 := ring_verts[i][j + 1]
			_tri(st, p00, Vector2(t0, u0), p10, Vector2(t1, u0), p11, Vector2(t1, u1))
			_tri(st, p00, Vector2(t0, u0), p11, Vector2(t1, u1), p01, Vector2(t0, u1))

	# Continuous jagged dorsal flame-fin ridge along the dragon's spine
	for i in rings:
		var t0 := float(i) / float(rings)
		var t1 := float(i + 1) / float(rings)
		var tm := (t0 + t1) * 0.5
		var fin_scale := (1.0 - tm * 0.82) * s
		var fin_h := (0.20 + 0.14 * absf(sin(float(i) * 1.9))) * fin_scale
		var base0 := spine[i] + ups[i] * (0.14 * fin_scale)
		var base1 := spine[i + 1] + ups[i + 1] * (0.14 * fin_scale)
		var tip := (spine[i] + spine[i + 1]) * 0.5 + ups[i] * (0.14 * fin_scale + fin_h)
		# Slight swept-back tilt for anime flame-ridge look
		tip += (spine[i + 1] - spine[i]).normalized() * (0.10 * fin_scale)
		_tri(st, base0, Vector2(t0, 0.25), tip, Vector2(tm, 0.0), base1, Vector2(t1, 0.25))

		# Pair of flowing side energy-mane tendrils near the neck/shoulders (t < 0.35)
		if t0 < 0.34 and i % 2 == 0:
			var flare := (1.0 - t0 / 0.34) * s
			for side: float in [-1.0, 1.0]:
				var w0 := spine[i] + rights[i] * (side * 0.16 * flare)
				var w1 := spine[i + 1] + rights[i + 1] * (side * 0.14 * flare)
				var wtip := spine[i + 1] + rights[i + 1] * (side * (0.48 * flare)) + ups[i + 1] * (0.12 * flare)
				_tri(st, w0, Vector2(t0, 0.5), wtip, Vector2(t1, 0.0), w1, Vector2(t1, 0.5))

	st.generate_normals()
	return st.commit()


## Sculpted 3D Eastern Dragon Head in local space (-Z = forward snout, +Y = up, +X = right).
static func _build_dragon_head() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	# 1. Upper skull & fierce tapered snout (from back of skull z=+0.18 to nose tip z=-0.62)
	var skull_rings := [
		{"z": 0.18, "rx": 0.20, "ry": 0.18, "y": 0.02},
		{"z": 0.00, "rx": 0.22, "ry": 0.20, "y": 0.05},
		{"z": -0.20, "rx": 0.17, "ry": 0.15, "y": 0.06},
		{"z": -0.44, "rx": 0.11, "ry": 0.095, "y": 0.04},
		{"z": -0.62, "rx": 0.055, "ry": 0.055, "y": 0.07},
	]
	_add_loft(st, skull_rings, 10, 0.02)

	# 2. Roaring open lower jaw (angled downward for ferocious silhouette)
	var jaw_rings := [
		{"z": 0.05, "rx": 0.16, "ry": 0.07, "y": -0.08},
		{"z": -0.18, "rx": 0.13, "ry": 0.06, "y": -0.14},
		{"z": -0.42, "rx": 0.08, "ry": 0.045, "y": -0.18},
		{"z": -0.54, "rx": 0.035, "ry": 0.025, "y": -0.16},
	]
	_add_loft(st, jaw_rings, 8, 0.04)

	# 3. Twin swept-back branching Eastern dragon horns/antlers
	for side: float in [-1.0, 1.0]:
		var horn_pts: Array[Vector3] = [
			Vector3(side * 0.12, 0.18, -0.02),
			Vector3(side * 0.22, 0.28, 0.22),
			Vector3(side * 0.30, 0.36, 0.54),
			Vector3(side * 0.36, 0.42, 0.86),
		]
		var horn_r := [0.052, 0.042, 0.026, 0.008]
		_add_tube(st, horn_pts, horn_r, 6, 0.05)

		# Secondary antler tine branching upward
		var tine_pts: Array[Vector3] = [
			Vector3(side * 0.22, 0.28, 0.22),
			Vector3(side * 0.28, 0.44, 0.32),
			Vector3(side * 0.32, 0.56, 0.46),
		]
		_add_tube(st, tine_pts, [0.028, 0.018, 0.006], 5, 0.05)

		# Flowing Eastern dragon whisker streaming back from the snout
		var whisk_pts: Array[Vector3] = [
			Vector3(side * 0.09, 0.02, -0.48),
			Vector3(side * 0.28, -0.02, -0.25),
			Vector3(side * 0.42, 0.04, 0.15),
			Vector3(side * 0.48, 0.08, 0.58),
		]
		_add_tube(st, whisk_pts, [0.018, 0.014, 0.010, 0.004], 5, 0.08)

		# Flaring flame-like cheek mane fins behind the jaw
		for k in 3:
			var fk := float(k)
			var base_a := Vector3(side * 0.16, 0.08 - fk * 0.07, 0.02 + fk * 0.06)
			var base_b := Vector3(side * 0.15, 0.01 - fk * 0.07, 0.16 + fk * 0.06)
			var tip := Vector3(side * (0.44 + fk * 0.06), 0.14 - fk * 0.09, 0.46 + fk * 0.12)
			_tri(st, base_a, Vector2(0.06, 0.2), tip, Vector2(0.18, 0.0), base_b, Vector2(0.10, 0.3))

	# 4. Fierce fangs inside the roaring mouth
	for side: float in [-1.0, 1.0]:
		var f_base0 := Vector3(side * 0.08, 0.0, -0.44)
		var f_base1 := Vector3(side * 0.06, 0.0, -0.38)
		var f_tip := Vector3(side * 0.075, -0.10, -0.42)
		_tri(st, f_base0, Vector2(0.01, 0.0), f_tip, Vector2(0.01, 0.0), f_base1, Vector2(0.01, 0.0))

	st.generate_normals()
	return st.commit()


static func _add_loft(st: SurfaceTool, profiles: Array, sides: int, u_base: float) -> void:
	var rows: Array[PackedVector3Array] = []
	for p in profiles:
		var row := PackedVector3Array()
		for j in sides + 1:
			var a := TAU * float(j) / float(sides)
			row.append(Vector3(cos(a) * float(p["rx"]), float(p["y"]) + sin(a) * float(p["ry"]), float(p["z"])))
		rows.append(row)
	for i in rows.size() - 1:
		var t0 := u_base + float(i) * 0.03
		var t1 := u_base + float(i + 1) * 0.03
		for j in sides:
			var v0 := float(j) / float(sides)
			var v1 := float(j + 1) / float(sides)
			_tri(st, rows[i][j], Vector2(t0, v0), rows[i + 1][j], Vector2(t1, v0), rows[i + 1][j + 1], Vector2(t1, v1))
			_tri(st, rows[i][j], Vector2(t0, v0), rows[i + 1][j + 1], Vector2(t1, v1), rows[i][j + 1], Vector2(t0, v1))
	# Cap nose tip cleanly
	var last_p: Dictionary = profiles[profiles.size() - 1]
	var cap_center := Vector3(0.0, float(last_p["y"]), float(last_p["z"]) - 0.04)
	var last_row := rows[rows.size() - 1]
	for j in sides:
		_tri(st, last_row[j], Vector2(u_base, 0.0), cap_center, Vector2(0.0, 0.0), last_row[j + 1], Vector2(u_base, 0.0))


static func _add_tube(st: SurfaceTool, pts: Array[Vector3], radii: Array, sides: int, u_base: float) -> void:
	var rows: Array[PackedVector3Array] = []
	for i in pts.size():
		var prev := pts[maxi(i - 1, 0)]
		var next := pts[mini(i + 1, pts.size() - 1)]
		var fwd := (next - prev).normalized()
		var up := Vector3.UP if absf(fwd.dot(Vector3.UP)) < 0.92 else Vector3.RIGHT
		var right := fwd.cross(up).normalized()
		up = right.cross(fwd).normalized()
		var r := float(radii[i])
		var row := PackedVector3Array()
		for j in sides + 1:
			var a := TAU * float(j) / float(sides)
			row.append(pts[i] + right * (cos(a) * r) + up * (sin(a) * r))
		rows.append(row)
	for i in rows.size() - 1:
		var t0 := u_base + float(i) * 0.04
		var t1 := u_base + float(i + 1) * 0.04
		for j in sides:
			var v0 := float(j) / float(sides)
			var v1 := float(j + 1) / float(sides)
			_tri(st, rows[i][j], Vector2(t0, v0), rows[i + 1][j], Vector2(t1, v0), rows[i + 1][j + 1], Vector2(t1, v1))
			_tri(st, rows[i][j], Vector2(t0, v0), rows[i + 1][j + 1], Vector2(t1, v1), rows[i][j + 1], Vector2(t0, v1))


static func _tri(st: SurfaceTool, a: Vector3, uva: Vector2, b: Vector3, uvb: Vector2, c: Vector3, uvc: Vector2) -> void:
	st.set_uv(uva)
	st.add_vertex(a)
	st.set_uv(uvb)
	st.add_vertex(b)
	st.set_uv(uvc)
	st.add_vertex(c)
