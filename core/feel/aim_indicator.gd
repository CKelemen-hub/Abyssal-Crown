class_name AimIndicator
extends Node3D
## Translucent cyan-blue comic-style ground aiming & charge-up indicator.
## Shows either a Line/Beam corridor (mode 0) or an AoE Arcane Rune Circle (mode 1)
## with NO outer range circle, growing smoothly as the player holds to charge up
## to 2 seconds. Purely visual (no collision, never interferes with gameplay).

const SHADER := preload("res://core/feel/shaders/aim_indicator.gdshader")
const FLOOR_Y := 0.055

var _mesh_node: MeshInstance3D
var _mat: ShaderMaterial
var _mode := -1


func _ready() -> void:
	_mesh_node = MeshInstance3D.new()
	_mesh_node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_mat = FxKit.shader_material(SHADER, {
		"mode": 0,
		"color": Color("5DE6FF"),
		"core_color": Color("E6FAFF"),
		"ink_color": Color("091738"),
		"charge": 0.0,
		"fade": 1.0,
		"aspect": 5.0,
	})
	_mesh_node.material_override = _mat
	add_child(_mesh_node)
	visible = false


func show_line(origin: Vector3, direction: Vector3, length: float, width: float, charge_ratio: float, tint: Color) -> void:
	visible = true
	if _mode != 0:
		_mode = 0
		_mesh_node.mesh = _build_line_quad()
		_mat.set_shader_parameter("mode", 0)
	var flat := Vector3(direction.x, 0.0, direction.z)
	if flat.length_squared() < 0.0001:
		flat = Vector3.FORWARD
	flat = flat.normalized()
	global_position = Vector3(origin.x, origin.y + FLOOR_Y, origin.z)
	rotation = Vector3(0.0, atan2(-flat.x, -flat.z), 0.0)
	_mesh_node.scale = Vector3(maxf(width, 0.4), 1.0, maxf(length, 1.0))
	_apply_tint(tint, charge_ratio)
	_mat.set_shader_parameter("aspect", maxf(length / maxf(width, 0.4), 1.0))


func show_aoe(center: Vector3, radius: float, charge_ratio: float, tint: Color) -> void:
	visible = true
	if _mode != 1:
		_mode = 1
		_mesh_node.mesh = _build_aoe_quad()
		_mat.set_shader_parameter("mode", 1)
	global_position = Vector3(center.x, center.y + FLOOR_Y, center.z)
	rotation = Vector3.ZERO
	var d := maxf(radius * 2.0, 1.0)
	_mesh_node.scale = Vector3(d, 1.0, d)
	_apply_tint(tint, charge_ratio)


func hide_indicator() -> void:
	visible = false


func _apply_tint(tint: Color, charge_ratio: float) -> void:
	var is_violet := tint.r > tint.g * 1.15
	var primary := Color("A855F7") if is_violet else Color("5DE6FF")
	var core := Color("F5E8FF") if is_violet else Color("E8FBFF")
	var ink := Color("1C0938") if is_violet else Color("071838")
	_mat.set_shader_parameter("color", primary)
	_mat.set_shader_parameter("core_color", core)
	_mat.set_shader_parameter("ink_color", ink)
	_mat.set_shader_parameter("charge", clampf(charge_ratio, 0.0, 1.0))
	_mat.set_shader_parameter("fade", 1.0)


## Unit quad on XZ plane: X = -0.5..+0.5 (UV.x 0..1), Z = 0..-1 (UV.y 0 muzzle -> 1 tip).
static func _build_line_quad() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_uv(Vector2(0.0, 0.0)); st.add_vertex(Vector3(-0.5, 0.0, 0.0))
	st.set_uv(Vector2(1.0, 0.0)); st.add_vertex(Vector3(0.5, 0.0, 0.0))
	st.set_uv(Vector2(1.0, 1.0)); st.add_vertex(Vector3(0.5, 0.0, -1.0))
	st.set_uv(Vector2(0.0, 0.0)); st.add_vertex(Vector3(-0.5, 0.0, 0.0))
	st.set_uv(Vector2(1.0, 1.0)); st.add_vertex(Vector3(0.5, 0.0, -1.0))
	st.set_uv(Vector2(0.0, 1.0)); st.add_vertex(Vector3(-0.5, 0.0, -1.0))
	return st.commit()


## Unit quad on XZ plane centered at origin: X = -0.5..+0.5, Z = -0.5..+0.5.
static func _build_aoe_quad() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_uv(Vector2(0.0, 0.0)); st.add_vertex(Vector3(-0.5, 0.0, -0.5))
	st.set_uv(Vector2(1.0, 0.0)); st.add_vertex(Vector3(0.5, 0.0, -0.5))
	st.set_uv(Vector2(1.0, 1.0)); st.add_vertex(Vector3(0.5, 0.0, 0.5))
	st.set_uv(Vector2(0.0, 0.0)); st.add_vertex(Vector3(-0.5, 0.0, -0.5))
	st.set_uv(Vector2(1.0, 1.0)); st.add_vertex(Vector3(0.5, 0.0, 0.5))
	st.set_uv(Vector2(0.0, 1.0)); st.add_vertex(Vector3(-0.5, 0.0, 0.5))
	return st.commit()
