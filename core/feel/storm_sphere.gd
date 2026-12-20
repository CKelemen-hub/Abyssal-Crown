class_name StormSphere
extends Node3D
## A tight spinning orb of wind and lightning that charges up in a hand, then
## slams down to a point and leaves a VortexDome. Keep the returned node and
## call slam(); if slam() never comes, the orb fades out by itself.
## StormSphere.spawn(parent, position, radius, colour, core, lightning)

const SHADER := preload("res://core/feel/shaders/wind_streak.gdshader")
const FORCE_FIELD_MODEL_PATH := "res://assets/models/vfx/force_field_animated.glb"
## An orb that is never slammed fades out after this long.
const MAX_LIFE := 3.0

var _radius := 0.35
var _charge_time := 0.35
var _anchor: Node3D
var _anchor_offset := Vector3.ZERO
var _color := Color.CYAN
var _core := Color.WHITE
var _lightning := Color(0.0, 0.0, 0.0, 0.0)
var _age := 0.0
var _materials: Array[ShaderMaterial] = []
var _shells: Array[Node3D] = []
var _field_shell: Node3D
var _core_material: StandardMaterial3D
var _arc_timer := 0.0
var _slamming := false
var _light: OmniLight3D


## position: where the orb forms (world). radius: full size in metres.
## anchor: optional node to follow while charging (a palm socket), with
## `position` taken as an offset from it in its local space.
static func spawn(parent: Node, position: Vector3, radius: float, color: Color, core: Color,
		lightning: Color = Color(0.0, 0.0, 0.0, 0.0), charge_time: float = 0.35, anchor: Node3D = null) -> StormSphere:
	var fx := StormSphere.new()
	fx._radius = radius
	fx._charge_time = maxf(charge_time, 0.05)
	fx._anchor = anchor
	fx._color = color
	fx._core = core
	fx._lightning = lightning
	parent.add_child(fx)
	if anchor:
		fx._anchor_offset = position
		fx.global_position = anchor.global_transform * position
	else:
		fx.global_position = position
	fx._build()
	return fx


func _build() -> void:
	var core_mesh := SphereMesh.new()
	core_mesh.radius = _radius * 0.28
	core_mesh.height = _radius * 0.56
	core_mesh.radial_segments = 16
	core_mesh.rings = 8
	_core_material = Glow.material(_core.lerp(_color, 0.2), 2.2)
	FxKit.mesh_node(self, core_mesh, _core_material)
	for i in 2:
		var shell := Node3D.new()
		add_child(shell)
		shell.rotation = Vector3(randf() * TAU, randf() * TAU, 0.0)
		var sphere := SphereMesh.new()
		sphere.radius = _radius * (0.75 + i * 0.25)
		sphere.height = sphere.radius * 2.0
		sphere.radial_segments = 24
		sphere.rings = 12
		var mat := FxKit.shader_material(SHADER, {
			"color": _color,
			"core_color": _core,
			"energy": 1.4 - i * 0.5,
			"core_energy": 2.4,
			"slant": 0.6,
			"rows": 6.0,
			"streak_length": 2.0,
			"scroll": 2.5 + i,
			"fade_low": 0.15,
			"fade_high": 0.15,
			"fresnel": 0.6,
			"gaps": 0.45,
			"seed": randf() * 10.0,
		})
		FxKit.mesh_node(shell, sphere, mat)
		_materials.append(mat)
		_shells.append(shell)
	if ResourceLoader.exists(FORCE_FIELD_MODEL_PATH):
		var ff_scene: PackedScene = load(FORCE_FIELD_MODEL_PATH)
		if ff_scene != null:
			var ff_inst := ff_scene.instantiate()
			if ff_inst is Node3D:
				var ff_node := ff_inst as Node3D
				var aabb := _merged_aabb(ff_node)
				var max_dim := maxf(aabb.size.x, maxf(aabb.size.y, aabb.size.z))
				if max_dim > 0.001:
					var norm := (_radius * 1.02 * 2.0) / max_dim
					ff_node.position = -aabb.get_center() * norm
					ff_node.scale = Vector3.ONE * norm
				var ff_mat := FxKit.shader_material(SHADER, {
					"color": _color,
					"core_color": _core,
					"energy": 0.95,
					"core_energy": 1.65,
					"slant": 0.4,
					"rows": 5.0,
					"streak_length": 2.2,
					"scroll": 2.2,
					"fade_low": 0.02,
					"fade_high": 0.02,
					"fresnel": 1.25,
					"gaps": 0.55,
					"fade": 1.0,
					"seed": randf() * 10.0,
				})
				_override_material_recursive(ff_node, ff_mat)
				_field_shell = Node3D.new()
				_field_shell.add_child(ff_node)
				add_child(_field_shell)
				_materials.append(ff_mat)
	_light = OmniLight3D.new()
	_light.light_color = _color
	_light.light_energy = 1.5
	_light.omni_range = 3.0
	_light.shadow_enabled = false
	add_child(_light)
	scale = Vector3.ONE * 0.2


## Drops the orb onto `point` (a floor point) over `travel_time`, then leaves
## a VortexDome of `dome_radius` for `dome_duration` seconds.
func slam(point: Vector3, travel_time: float = 0.12, dome_radius: float = 3.0, dome_duration: float = 2.0) -> void:
	if _slamming:
		return
	_slamming = true
	_anchor = null
	var start := global_position
	var end := point + Vector3.UP * _radius * 0.5
	var mover := func(t: float) -> void: global_position = start.lerp(end, t) + Vector3.UP * sin(t * PI) * 0.6
	var tween := create_tween()
	tween.tween_method(mover, 0.0, 1.0, maxf(travel_time, 0.01)).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	tween.tween_callback(_impact.bind(point, dome_radius, dome_duration))


func _impact(point: Vector3, dome_radius: float, dome_duration: float) -> void:
	var parent := get_parent()
	VortexDome.spawn(parent, point, dome_radius, dome_duration, _color, _core, _lightning)
	BurstEffect.ring(parent, point, dome_radius, _color, 0.3)
	FxKit.flash_light(parent, point + Vector3.UP, _color, 4.0, dome_radius + 3.0, 0.3)
	var s := FxKit.Burst.new()
	s.amount = 20
	s.lifetime = 0.4
	s.color = FxKit.hdr(_core, 3.0)
	s.end_color = Color(_color.r, _color.g, _color.b, 0.0)
	s.size = 0.07
	s.radius = 0.3
	s.direction = Vector3.UP
	s.spread = 80.0
	s.speed_min = 3.0
	s.speed_max = 7.0
	s.damping = 4.0
	FxKit.burst(parent, point + Vector3.UP * 0.3, s)
	queue_free()


func _process(delta: float) -> void:
	_age += delta
	if _anchor != null and is_instance_valid(_anchor):
		global_position = _anchor.global_transform * _anchor_offset
	_shells[0].rotate_object_local(Vector3.UP, delta * 9.0)
	_shells[1].rotate_object_local(Vector3(0.3, 1.0, 0.2).normalized(), -delta * 13.0)
	if _field_shell:
		_field_shell.rotate_object_local(Vector3(0.25, 1.0, -0.35).normalized(), delta * 5.5)
	var charge := ease(clampf(_age / _charge_time, 0.0, 1.0), 0.5)
	var wobble := 1.0 + sin(_age * 40.0) * 0.04
	if not _slamming:
		scale = Vector3.ONE * lerpf(0.2, 1.0, charge) * wobble
	var fade := 1.0 - clampf((_age - (MAX_LIFE - 0.3)) / 0.3, 0.0, 1.0)
	for mat in _materials:
		mat.set_shader_parameter("fade", fade)
	_core_material.albedo_color.a = fade
	_light.light_energy = 1.5 + charge
	if _lightning.a > 0.0:
		_arc_timer -= delta
		if _arc_timer <= 0.0:
			_arc_timer = 0.03
			var r := _radius * scale.x * 1.05
			var a := Vector3(randf_range(-1, 1), randf_range(-1, 1), randf_range(-1, 1)).normalized()
			var b := (a + Vector3(randf_range(-1, 1), randf_range(-1, 1), randf_range(-1, 1)).normalized() * 1.2).normalized()
			LightningArc.spawn(get_parent(), global_position + a * r, global_position + b * r, _lightning, 0.08, 0.035, r * 0.35)
	if _age >= MAX_LIFE:
		queue_free()


static func _merged_aabb(root: Node3D) -> AABB:
	var result := AABB()
	var has_bounds := false
	var stack: Array = [[root, Transform3D.IDENTITY]]
	while not stack.is_empty():
		var item: Array = stack.pop_back()
		var node: Node = item[0]
		var xform: Transform3D = item[1]
		if node is MeshInstance3D:
			var mi := node as MeshInstance3D
			if mi.mesh != null:
				var box: AABB = xform * mi.mesh.get_aabb()
				if not has_bounds:
					result = box
					has_bounds = true
				else:
					result = result.merge(box)
		for child in node.get_children():
			var child_xform := xform
			if child is Node3D:
				child_xform = xform * (child as Node3D).transform
			stack.append([child, child_xform])
	return result


static func _override_material_recursive(node: Node, mat: Material) -> void:
	if node is MeshInstance3D:
		var mi := node as MeshInstance3D
		mi.material_override = mat
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	for child in node.get_children():
		_override_material_recursive(child, mat)
