class_name SlashEffect
extends MeshInstance3D
## A quick glowing arc that shows the area a melee swing covered.


static func spawn(parent: Node, origin: Vector3, facing: Vector3, reach: float, arc_degrees: float, color: Color) -> void:
	var fx := SlashEffect.new()
	fx.mesh = _build_arc(reach * 0.3, reach, arc_degrees)
	fx.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.vertex_color_use_as_albedo = true
	# Values above 1 are brighter than white, which makes the glow effect pick them up.
	mat.albedo_color = Color(color.r * 2.0, color.g * 2.0, color.b * 2.0, 1.0)
	fx.material_override = mat
	parent.add_child(fx)
	fx.global_position = origin
	fx.rotation.y = atan2(-facing.x, -facing.z)
	var tween := fx.create_tween()
	tween.tween_property(mat, "albedo_color:a", 0.0, 0.2)
	tween.parallel().tween_property(fx, "scale", Vector3(1.1, 1.0, 1.1), 0.2)
	tween.tween_callback(fx.queue_free)


static func _build_arc(inner: float, outer: float, arc_degrees: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var segments := 20
	var half := deg_to_rad(arc_degrees) * 0.5
	var inner_color := Color(1.0, 1.0, 1.0, 0.0)
	var outer_color := Color(1.0, 1.0, 1.0, 0.9)
	for i in segments:
		var a0 := lerpf(-half, half, float(i) / segments)
		var a1 := lerpf(-half, half, float(i + 1) / segments)
		var d0 := Vector3(-sin(a0), 0.0, -cos(a0))
		var d1 := Vector3(-sin(a1), 0.0, -cos(a1))
		_tri(st, d0 * inner, inner_color, d0 * outer, outer_color, d1 * outer, outer_color)
		_tri(st, d0 * inner, inner_color, d1 * outer, outer_color, d1 * inner, inner_color)
	return st.commit()


static func _tri(st: SurfaceTool, a: Vector3, ca: Color, b: Vector3, cb: Color, c: Vector3, cc: Color) -> void:
	st.set_color(ca)
	st.add_vertex(a)
	st.set_color(cb)
	st.add_vertex(b)
	st.set_color(cc)
	st.add_vertex(c)
