class_name LevelMeshKit
extends RefCounted
## Mesh building blocks for rooms built in code: merge simple shapes into one
## mesh with a colour per part (one draw call), tubes along a path (trunks,
## roots, carvings), lumpy rocks, discs, and ground ledges with cliff faces.
## Knows nothing about any one room, so it can move to core/levels later.
##
## Angles are in degrees, clockwise seen from above: 0 = -Z (the far side of a
## room seen by the game camera), 90 = +X, 180 = +Z (the camera side).


## Direction on the ground for an angle in degrees (see above).
static func direction(deg: float) -> Vector3:
	var a := deg_to_rad(deg)
	return Vector3(sin(a), 0.0, -cos(a))


## A point `radius` metres from the origin at angle `deg`, at height `y`.
static func polar(deg: float, radius: float, y: float = 0.0) -> Vector3:
	return direction(deg) * radius + Vector3(0.0, y, 0.0)


## Smallest difference between two angles in degrees (0 to 180).
static func angle_gap(a: float, b: float) -> float:
	return absf(fposmod(a - b + 180.0, 360.0) - 180.0)


## Collects triangles from many parts, then makes one ArrayMesh. Faces are
## oriented from the normals given while building, and smooth_normals() can
## recompute normals afterwards (smooth normals keep the ink outline closed).
class Builder:
	var verts := PackedVector3Array()
	var normals := PackedVector3Array()
	var colors := PackedColorArray()
	var indices := PackedInt32Array()

	func is_empty() -> bool:
		return indices.is_empty()

	func add_vertex(pos: Vector3, normal: Vector3, color: Color) -> int:
		verts.append(pos)
		normals.append(normal)
		colors.append(color)
		return verts.size() - 1

	## Adds a triangle facing the way its vertex normals point.
	## (Godot treats clockwise triangles as front faces.)
	func add_triangle(i0: int, i1: int, i2: int) -> void:
		var a := verts[i0]
		var n := normals[i0] + normals[i1] + normals[i2]
		if (verts[i1] - a).cross(verts[i2] - a).dot(n) > 0.0:
			indices.append(i0)
			indices.append(i2)
			indices.append(i1)
		else:
			indices.append(i0)
			indices.append(i1)
			indices.append(i2)

	## Adds every surface of `mesh`, moved by `xform` and tinted `color`.
	func add_mesh(mesh: Mesh, xform: Transform3D, color: Color = Color.WHITE) -> void:
		var normal_basis := xform.basis.inverse().transposed()
		var mirrored := xform.basis.determinant() < 0.0
		for s in mesh.get_surface_count():
			var arrays := mesh.surface_get_arrays(s)
			var src_verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
			var src_normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
			var base := verts.size()
			for i in src_verts.size():
				add_vertex(xform * src_verts[i], (normal_basis * src_normals[i]).normalized(), color)
			var src_indices := PackedInt32Array()
			if arrays[Mesh.ARRAY_INDEX] == null:
				for i in src_verts.size():
					src_indices.append(i)
			else:
				src_indices = arrays[Mesh.ARRAY_INDEX]
			for t in range(0, src_indices.size(), 3):
				indices.append(base + src_indices[t])
				if mirrored:
					indices.append(base + src_indices[t + 2])
					indices.append(base + src_indices[t + 1])
				else:
					indices.append(base + src_indices[t + 1])
					indices.append(base + src_indices[t + 2])

	func add_box(size: Vector3, xform: Transform3D, color: Color) -> void:
		var box := BoxMesh.new()
		box.size = size
		add_mesh(box, xform, color)

	func add_cylinder(top_radius: float, bottom_radius: float, height: float, xform: Transform3D, color: Color, sides: int = 10) -> void:
		var cylinder := CylinderMesh.new()
		cylinder.top_radius = top_radius
		cylinder.bottom_radius = bottom_radius
		cylinder.height = height
		cylinder.radial_segments = sides
		cylinder.rings = 1
		add_mesh(cylinder, xform, color)

	## A sphere stretched by the transform's scale (blobs, caps, canopy puffs).
	func add_sphere(xform: Transform3D, color: Color, sides: int = 10, hemisphere: bool = false) -> void:
		var sphere := SphereMesh.new()
		sphere.radius = 0.5
		sphere.height = 0.5 if hemisphere else 1.0
		sphere.is_hemisphere = hemisphere
		sphere.radial_segments = sides
		sphere.rings = maxi(3, sides >> 1)
		add_mesh(sphere, xform, color)

	## A flat, upward-facing disc at `center`.
	func add_disc(center: Vector3, radius: float, color: Color, sides: int = 64) -> void:
		var mid := add_vertex(center, Vector3.UP, color)
		var first := verts.size()
		for s in sides:
			add_vertex(center + LevelMeshKit.direction(360.0 * s / sides) * radius, Vector3.UP, color)
		for s in sides:
			add_triangle(mid, first + s, first + (s + 1) % sides)

	## A tube through `points` with a radius per point, capped at the far end.
	## Rings follow the path without twisting (parallel transport).
	func add_tube(points: PackedVector3Array, radii: PackedFloat32Array, color: Color, sides: int = 8) -> void:
		var count := points.size()
		if count < 2:
			return
		var tangents := PackedVector3Array()
		for i in count:
			tangents.append((points[mini(i + 1, count - 1)] - points[maxi(i - 1, 0)]).normalized())
		var side := tangents[0].cross(Vector3.UP)
		if side.length() < 0.01:
			side = tangents[0].cross(Vector3.RIGHT)
		side = side.normalized()
		var base := verts.size()
		for i in count:
			var t := tangents[i]
			side = (side - t * side.dot(t)).normalized()
			var other := t.cross(side)
			for s in sides:
				var a := TAU * s / sides
				var dir := side * cos(a) + other * sin(a)
				add_vertex(points[i] + dir * radii[i], dir, color)
		for i in count - 1:
			for s in sides:
				var a := base + i * sides + s
				var b := base + i * sides + (s + 1) % sides
				var c := a + sides
				var d := b + sides
				add_triangle(a, b, c)
				add_triangle(b, d, c)
		var last := base + (count - 1) * sides
		var tip := add_vertex(points[count - 1] + tangents[count - 1] * radii[count - 1] * 0.6, tangents[count - 1], color)
		for s in sides:
			add_triangle(last + s, last + (s + 1) % sides, tip)

	## A lumpy, faceted rock: a low-poly sphere pushed in and out, with a flat
	## bottom, then scaled, turned and placed by `xform`.
	func add_rock(xform: Transform3D, color: Color, seed: int, lumps: float = 0.22, sides: int = 8) -> void:
		var sphere := SphereMesh.new()
		sphere.radius = 0.5
		sphere.height = 1.0
		sphere.radial_segments = sides
		sphere.rings = maxi(4, (sides >> 1) + 1)
		var arrays := sphere.surface_get_arrays(0)
		var src: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var src_indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
		var k := float(seed) * 1.731
		var base := verts.size()
		for v in src:
			var d := v.normalized() if v.length() > 0.0001 else Vector3.UP
			var bump := 1.0 + lumps * (sin(d.x * 3.1 + k) * 0.6 + sin(d.y * 4.3 + k * 1.3) * 0.5 + sin(d.z * 3.7 + k * 0.7) * 0.6 + sin((d.x + d.z) * 6.0 + k * 2.1) * 0.3)
			var p := d * 0.5 * bump
			p.y = maxf(p.y, -0.25)
			add_vertex(xform * p, xform.basis * d, color)
		for t in range(0, src_indices.size(), 3):
			indices.append(base + src_indices[t])
			indices.append(base + src_indices[t + 1])
			indices.append(base + src_indices[t + 2])
		smooth_normals(base)

	## Recomputes normals from the faces for vertices from `from_vertex` on,
	## averaging across vertices that share a position (closes seams).
	func smooth_normals(from_vertex: int = 0) -> void:
		var sums := {}
		for t in range(0, indices.size(), 3):
			var i0 := indices[t]
			if i0 < from_vertex:
				continue
			var i1 := indices[t + 1]
			var i2 := indices[t + 2]
			# Front faces wind clockwise, so this cross product points inward.
			var n := -(verts[i1] - verts[i0]).cross(verts[i2] - verts[i0])
			for i in [i0, i1, i2]:
				var key := LevelMeshKit._weld_key(verts[i])
				sums[key] = sums.get(key, Vector3.ZERO) + n
		for i in range(from_vertex, verts.size()):
			var n: Vector3 = sums.get(LevelMeshKit._weld_key(verts[i]), Vector3.ZERO)
			if n.length() > 0.000001:
				normals[i] = n.normalized()

	func commit() -> ArrayMesh:
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = verts
		arrays[Mesh.ARRAY_NORMAL] = normals
		arrays[Mesh.ARRAY_COLOR] = colors
		arrays[Mesh.ARRAY_INDEX] = indices
		var mesh := ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		return mesh


static func _weld_key(v: Vector3) -> Vector3i:
	return Vector3i(roundi(v.x * 500.0), roundi(v.y * 500.0), roundi(v.z * 500.0))


## A ground area with a rough cliff face below its outer edge.
## The ground runs from `inner` to `outer.call(deg)` metres around `center`;
## `height.call(deg, radius)` gives the ground height there. The cliff drops
## `drop` metres below the edge, leaning in and getting rougher as it goes down.
## Ground faces go into `ground`, cliff faces into `cliff` (different materials).
static func ledge(ground: Builder, cliff: Builder, center: Vector3, inner: float, outer: Callable, height: Callable, drop: float, seed: int = 0, step_deg: float = 3.0, rings: int = 6) -> void:
	var noise := FastNoiseLite.new()
	noise.seed = seed
	noise.frequency = 0.05
	var segments := int(round(360.0 / step_deg))

	var ground_base := ground.verts.size()
	for s in segments + 1:
		var deg := fposmod(s * step_deg, 360.0)
		var dir := direction(deg)
		var r_out: float = outer.call(deg)
		for k in rings + 1:
			var r := lerpf(inner, r_out, float(k) / rings)
			var p := center + dir * r
			p.y = height.call(deg, r)
			ground.add_vertex(p, Vector3.UP, Color.WHITE)
	for s in segments:
		for k in rings:
			var a := ground_base + s * (rings + 1) + k
			var c := a + rings + 1
			ground.add_triangle(a, a + 1, c)
			ground.add_triangle(a + 1, c + 1, c)
	ground.smooth_normals(ground_base)

	# Depth below the edge and how far in or out the face sits at that depth.
	var depths: Array[float] = [0.0, 0.45, 2.2, 6.0, 13.0, drop]
	var leans: Array[float] = [0.0, 0.3, -0.4, -1.1, -2.2, -3.5]
	var cliff_base := cliff.verts.size()
	for s in segments + 1:
		var deg := fposmod(s * step_deg, 360.0)
		var dir := direction(deg)
		var r_out: float = outer.call(deg)
		var top: float = height.call(deg, r_out)
		for k in depths.size():
			var rough := 0.0 if k == 0 else noise.get_noise_2d(s * 4.0, k * 37.0) * (0.6 + k * 0.25)
			var p := center + dir * (r_out + leans[k] + rough)
			p.y = top - depths[k] + (0.0 if k == 0 else noise.get_noise_2d(s * 7.0 + 99.0, k * 11.0) * 0.4)
			cliff.add_vertex(p, dir, Color.WHITE.darkened(minf(k * 0.12, 0.5)))
	var per := depths.size()
	for s in segments:
		for k in per - 1:
			var a := cliff_base + s * per + k
			var c := a + per
			cliff.add_triangle(a, a + 1, c)
			cliff.add_triangle(a + 1, c + 1, c)
	cliff.smooth_normals(cliff_base)
