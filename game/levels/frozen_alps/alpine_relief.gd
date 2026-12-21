extends RefCounted
## Build one outline from the actual room floors. Only exposed edges get
## buttresses and ice, so a bend in the trail never grows a wall across it.
var outline := PackedVector2Array()
var rng := RandomNumberGenerator.new()
var rock := LevelMeshKit.Builder.new()
var ice := LevelMeshKit.Builder.new()
var stone := LevelMeshKit.Builder.new()


func _init() -> void:
	rng.seed = 84017


func floor_piece(center: Vector3, half: Vector2, yaw: float, round_floor := false) -> void:
	var poly := PackedVector2Array()
	var count := 48 if round_floor else 4
	for i in count:
		var p := Vector2.from_angle(TAU * i / count)
		if not round_floor:
			p = Vector2(1 if i in [0,3] else -1, 1 if i < 2 else -1)
		poly.append(Vector2(center.x, center.z) + (p * half).rotated(-yaw))
	if outline.is_empty():
		outline = poly
	else:
		var merged := Geometry2D.merge_polygons(outline, poly)
		assert(merged.size() == 1, "Disconnected Alps floor at " + str(center))
		outline = merged[0]


func _face(b: LevelMeshKit.Builder, a: Vector3, c: Vector3, d: Vector3, tint: Color) -> void:
	var n := (d - a).cross(c - a).normalized()
	var k := b.add_vertex(a, n, tint)
	b.add_vertex(c, n, tint)
	b.add_vertex(d, n, tint)
	b.add_triangle(k, k + 1, k + 2)


# Split strata have a common lean and uneven shoulders. The broad upper
# facets catch the snow layer while the steeper fracture faces stay bare.
func crag(p: Vector3, radius: float, height: float, peak := false) -> void:
	var turn := rng.randf() * TAU
	var lean := Vector3(-0.36, 0, 0.14) * radius
	var tint := Color.WHITE * rng.randf_range(0.54, 1.12)
	var prev := PackedVector3Array()
	var sides := 7
	var cap := rng.randf_range(0.12, 0.29) if peak else rng.randf_range(0.52, 0.91)
	for tier in 4:
		var ring := PackedVector3Array()
		var y: float = [0.0, 0.42, 0.83, 0.96][tier]
		var r: float = [1.18, 1.0, cap + 0.16, cap][tier]
		for i in sides:
			var a := turn + i * TAU / sides + rng.randf_range(-0.12, 0.12)
			var v := Vector3(cos(a), 0, sin(a) * 0.86) * radius * r * rng.randf_range(0.8, 1.19)
			v.y = y * height + rng.randf_range(-0.11, 0.11) * minf(height, radius)
			ring.append(p + v + lean * y)
		if tier > 0:
			for i in sides:
				var j := (i + 1) % sides
				_face(rock, prev[i], prev[j], ring[j], tint)
				_face(rock, prev[i], ring[j], ring[i], tint)
		prev = ring
	for i in sides:
		_face(rock, p + lean + Vector3.UP * height, prev[i], prev[(i + 1) % sides], tint)


func cliffs(start: Vector3, end: Vector3) -> void:
	for i in outline.size():
		var a := outline[i - 1]
		var delta := outline[i] - a
		var outward := Vector2(delta.y, -delta.x).normalized()
		var normal := Vector3(outward.x, 0, outward.y)
		var count := ceili(delta.length() / 1.05)
		for j in count:
			var v := a + delta * j / count
			var p := Vector3(v.x, 0, v.y)
			if Geometry3D.get_closest_point_to_segment(p, start, end).distance_to(p) < 2.68:
				continue
			var bridge := p.x > -33.5 and p.x < -13.0 and absf(p.z + 0.2 * p.x + 6.0) < 4.1
			if not bridge:
				var cave := p.z > 9 and p.x > 0
				var high := p.x < -46 and p.z < -2 and normal.x < -0.4
				var h := rng.randf_range(2.5, 5.2) if high else rng.randf_range(0.3, 0.86)
				var pos := p + normal * rng.randf_range(0.48, 0.86)
				if cave:
					h *= 0.52
				crag(pos + Vector3.DOWN * 13, rng.randf_range(1.28, 2.15), 13 + h)
				crag(pos + normal * 1.25 + Vector3.DOWN * 15, rng.randf_range(1.0, 2.2), rng.randf_range(8, 14))
				for k in 3:
					var r := rng.randf_range(0.09, 0.59)
					var q := p - normal * rng.randf_range(0.05, 1.25)
					q.x += rng.randf_range(-0.48, 0.48)
					crag(q - Vector3.UP * r * 0.54, r, r * rng.randf_range(0.8, 1.65))
			if rng.randf() < 0.52:
				for k in 5:
					var h := rng.randf_range(0.28, 2.45)
					var q := p + normal * (0.06 if bridge else 1.04)
					q += normal.cross(Vector3.UP) * (k - 2) * 0.16
					q.y = (-0.55 if bridge else -0.12) - h * 0.5
					ice.add_cylinder(0.12, 0.007, h, Transform3D(Basis.IDENTITY, q), Color.WHITE, 5)


func paving(center: Vector3, span: Vector2, columns: int, rows: int, yaw := 0.0) -> void:
	var basis := Basis(Vector3.UP, yaw)
	var cell := span / Vector2(columns, rows)
	for row in rows:
		var shift := 0.5 if row % 2 else 0.0
		for col in columns + row % 2:
			var x0 := maxf(0, col - shift)
			var x1 := minf(columns, col + 1 - shift)
			var p := center + basis * Vector3(((x0+x1)*0.5 - columns*0.5)*cell.x, rng.randf_range(-0.004, 0.004), (row+0.5-rows*0.5)*cell.y)
			var tint := Color.WHITE * rng.randf_range(0.56, 1.15)
			var w := (x1-x0)*cell.x*0.5 - 0.012
			var d := cell.y*0.5 - 0.012
			var cut := rng.randf_range(0.04, 0.14)
			var corners := [Vector2(w,-d+cut),Vector2(w,d-cut),Vector2(w-cut,d),Vector2(-w+cut,d),Vector2(-w,d-cut),Vector2(-w,-d+cut),Vector2(-w+cut,-d),Vector2(w-cut,-d)]
			for k in 8:
				var a: Vector2 = corners[k-1]
				var b: Vector2 = corners[k]
				var u := basis * Vector3(a.x,0,a.y)
				var v := basis * Vector3(b.x,0,b.y)
				var low := p - Vector3.UP * 0.054
				_face(stone, p, p + u*0.94, p + v*0.94, tint)
				_face(stone, low + u, low + v, p + v*0.94, tint)
				_face(stone, low + u, p + v*0.94, p + u*0.94, tint)
