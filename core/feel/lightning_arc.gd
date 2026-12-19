class_name LightningArc
extends MeshInstance3D
## A jagged bolt of electricity between two points that flickers out quickly.
## Rebuilt with fresh zig-zags every call, so no two arcs look the same.


static func spawn(parent: Node, from: Vector3, to: Vector3, color: Color, duration: float = 0.12, width: float = 0.07, jag: float = 0.35) -> void:
	var fx := LightningArc.new()
	fx.mesh = _build(from, to, width, jag)
	fx.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mat := Glow.material(color, 3.0)
	fx.material_override = mat
	parent.add_child(fx)
	var tween := fx.create_tween()
	tween.tween_property(mat, "albedo_color:a", 0.0, duration).set_ease(Tween.EASE_IN)
	tween.tween_callback(fx.queue_free)


static func _build(from: Vector3, to: Vector3, width: float, jag: float) -> ImmediateMesh:
	var length := from.distance_to(to)
	var segments := clampi(int(length / 0.35), 3, 16)
	var along := (to - from).normalized()
	# Sideways (flat, so it reads from the top-down camera) and a little up/down.
	var side := along.cross(Vector3.UP).normalized()
	if side.length() < 0.1:
		side = Vector3.RIGHT
	var points: Array[Vector3] = [from]
	for i in range(1, segments):
		var t := float(i) / segments
		var wobble := side * randf_range(-jag, jag) + Vector3.UP * randf_range(-jag, jag) * 0.4
		points.append(from.lerp(to, t) + wobble)
	points.append(to)

	var mesh := ImmediateMesh.new()
	mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in points.size() - 1:
		var a := points[i]
		var b := points[i + 1]
		var w := side * width * 0.5
		mesh.surface_add_vertex(a - w)
		mesh.surface_add_vertex(a + w)
		mesh.surface_add_vertex(b + w)
		mesh.surface_add_vertex(a - w)
		mesh.surface_add_vertex(b + w)
		mesh.surface_add_vertex(b - w)
	mesh.surface_end()
	return mesh
