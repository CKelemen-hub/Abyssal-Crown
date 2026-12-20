class_name Projectile
extends Node3D
## A flying magic bolt. Hurts each target it touches once, bursts on walls and
## fizzles out at its maximum range. Create one with Projectile.spawn().

signal hit(target: Node3D)

const ARROW_MODEL_PATH := "res://assets/models/vfx/lightning_arrow.glb"
const WAKE_MODEL_PATH := "res://assets/models/vfx/fiery_reentry_trail_animated.glb"
const FAST_WAKE_SPEED := 20.0

static var _arrow_scene_checked := false
static var _arrow_scene: PackedScene
static var _wake_scene_checked := false
static var _wake_scene: PackedScene

var ctx: AbilityContext
var data: ProjectileEffect
var direction := Vector3.FORWARD

var _radius := 0.4
var _travelled := 0.0
var _hits := 0
var _hit_ids := {}
var _trail_timer := 0.0
var _trail_mesh: SphereMesh
var _wake_visual: Node3D
var _query_shape := SphereShape3D.new()
var _done := false


static func spawn(p_ctx: AbilityContext, p_data: ProjectileEffect, origin: Vector3, dir: Vector3) -> Projectile:
	var bolt := Projectile.new()
	bolt.ctx = p_ctx
	bolt.data = p_data
	bolt.direction = dir.normalized()
	p_ctx.effects_parent.add_child(bolt)
	bolt.global_position = origin
	bolt.look_at(origin + bolt.direction, Vector3.UP)
	return bolt


func _ready() -> void:
	_radius = data.radius * ctx.size_scale
	if not _build_arrow_visual():
		_build_fallback_core()
	if data.speed >= FAST_WAKE_SPEED:
		_build_fast_wake()

	var light := OmniLight3D.new()
	light.light_color = ctx.color
	light.light_energy = 2.0
	light.omni_range = 4.0
	add_child(light)

	_trail_mesh = SphereMesh.new()
	_trail_mesh.radius = _radius * 0.45
	_trail_mesh.height = _radius * 0.9


func _physics_process(delta: float) -> void:
	if _done:
		return
	var step := data.speed * delta
	var from := global_position
	var to := from + direction * step
	var space := get_world_3d().direct_space_state

	# Targets along this frame's path: one sphere big enough to cover the whole step.
	_query_shape.radius = _radius + step * 0.5
	var params := PhysicsShapeQueryParameters3D.new()
	params.shape = _query_shape
	params.transform = Transform3D(Basis.IDENTITY, from.lerp(to, 0.5))
	params.collision_mask = ctx.target_mask
	for result in space.intersect_shape(params, 16):
		var target := result["collider"] as Node3D
		if target == null or _hit_ids.has(target.get_instance_id()):
			continue
		_hit_ids[target.get_instance_id()] = true
		if Hits.deal(target, ctx.make_damage(data.damage, direction * data.knockback)):
			_hits += 1
			ctx.report_hits(1)
			hit.emit(target)
			if not data.pierce:
				_burst(0.9)
				return

	# Walls stop it (also when fired from right up against one).
	var ray := PhysicsRayQueryParameters3D.create(from, to, PhysicsLayers.WORLD)
	ray.hit_from_inside = true
	var wall := space.intersect_ray(ray)
	if not wall.is_empty():
		global_position = wall["position"]
		_burst(0.9)
		return

	global_position = to
	if _wake_visual != null:
		_wake_visual.rotate_y(delta * 5.0)
	_travelled += step
	_trail_timer -= delta
	if _trail_timer <= 0.0:
		_trail_timer = 0.015
		_spawn_trail()
	if _travelled >= data.max_range:
		_burst(0.5)


func _build_arrow_visual() -> bool:
	var scene := _load_arrow_scene()
	if scene == null:
		return false
	var inst := scene.instantiate()
	if not (inst is Node3D):
		if inst != null:
			inst.queue_free()
		return false
	var arrow := inst as Node3D
	var aabb := _compute_mesh_aabb(arrow)
	var max_axis := maxf(aabb.size.x, maxf(aabb.size.y, aabb.size.z))
	if max_axis <= 0.0001:
		arrow.queue_free()
		return false
	var target_len := _radius * 2.8
	var s := target_len / max_axis
	arrow.scale = Vector3.ONE * s
	arrow.position = -aabb.get_center() * s
	var mat := Glow.material(ctx.color, 2.0, 0.88)
	_apply_vfx_material(arrow, mat)

	# Model head points along +Z and tail trails along -Z; flip 180 deg so head leads -Z.
	var pivot := Node3D.new()
	pivot.rotation.y = PI
	pivot.add_child(arrow)
	add_child(pivot)
	return true


func _build_fallback_core() -> void:
	# Glowing core, stretched along the direction of travel.
	var core := MeshInstance3D.new()
	var core_mesh := SphereMesh.new()
	core_mesh.radius = _radius * 0.6
	core_mesh.height = _radius * 1.2
	core.mesh = core_mesh
	core.scale = Vector3(1.0, 1.0, 1.8)
	core.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	core.material_override = Glow.material(ctx.color, 2.5)
	add_child(core)


func _build_fast_wake() -> void:
	var scene := _load_wake_scene()
	if scene == null:
		return
	var inst := scene.instantiate()
	if not (inst is Node3D):
		if inst != null:
			inst.queue_free()
		return
	var wake := inst as Node3D
	var aabb := _compute_mesh_aabb(wake)
	var max_axis := maxf(aabb.size.x, maxf(aabb.size.y, aabb.size.z))
	if max_axis <= 0.0001:
		wake.queue_free()
		return
	var target_len := _radius * 3.0
	var s := target_len / max_axis
	var lateral := s * 0.48
	wake.scale = Vector3(lateral, s, lateral)
	var center := aabb.get_center()
	wake.position = Vector3(-center.x * lateral, -center.y * s, -center.z * lateral)
	var mat := Glow.material(ctx.color, 1.4, 0.55)
	_apply_vfx_material(wake, mat)

	# Wake mesh nose is along +Y and plume trails along -Y; pitch -90 deg so plume trails +Z.
	var pivot := Node3D.new()
	pivot.position = Vector3(0.0, 0.0, _radius * 0.9)
	pivot.rotation.x = -PI * 0.5
	pivot.add_child(wake)
	add_child(pivot)
	_wake_visual = wake


static func _load_arrow_scene() -> PackedScene:
	if not _arrow_scene_checked:
		_arrow_scene_checked = true
		if ResourceLoader.exists(ARROW_MODEL_PATH):
			_arrow_scene = load(ARROW_MODEL_PATH) as PackedScene
	return _arrow_scene


static func _load_wake_scene() -> PackedScene:
	if not _wake_scene_checked:
		_wake_scene_checked = true
		if ResourceLoader.exists(WAKE_MODEL_PATH):
			_wake_scene = load(WAKE_MODEL_PATH) as PackedScene
	return _wake_scene


static func _compute_mesh_aabb(root: Node3D) -> AABB:
	var has_bounds := false
	var combined := AABB()
	var stack: Array[Array] = [[root, Transform3D.IDENTITY]]
	while not stack.is_empty():
		var item: Array = stack.pop_back()
		var node: Node = item[0]
		var xform: Transform3D = item[1]
		if node is MeshInstance3D:
			var mi := node as MeshInstance3D
			if mi.mesh != null:
				var local_aabb := xform * mi.mesh.get_aabb()
				if not has_bounds:
					combined = local_aabb
					has_bounds = true
				else:
					combined = combined.merge(local_aabb)
		for child in node.get_children():
			if child is Node3D:
				stack.push_back([child, xform * (child as Node3D).transform])
	return combined


static func _apply_vfx_material(root: Node, mat: Material) -> void:
	if root is MeshInstance3D:
		var mi := root as MeshInstance3D
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.material_override = mat
	for child in root.get_children():
		_apply_vfx_material(child, mat)


func _burst(size: float) -> void:
	_done = true
	BurstEffect.ball(get_parent(), global_position, size * ctx.size_scale, ctx.color, 0.2)
	queue_free()


func _spawn_trail() -> void:
	var ghost := MeshInstance3D.new()
	ghost.mesh = _trail_mesh
	ghost.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mat := Glow.material(ctx.color, 1.5, 0.6)
	ghost.material_override = mat
	get_parent().add_child(ghost)
	ghost.global_position = global_position
	var tween := ghost.create_tween().set_parallel(true)
	tween.tween_property(mat, "albedo_color:a", 0.0, 0.2)
	tween.tween_property(ghost, "scale", Vector3(0.3, 0.3, 0.3), 0.2)
	tween.chain().tween_callback(ghost.queue_free)
