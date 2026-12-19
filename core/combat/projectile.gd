class_name Projectile
extends Node3D
## A flying magic bolt. Hurts each target it touches once, bursts on walls and
## fizzles out at its maximum range. Create one with Projectile.spawn().

signal hit(target: Node3D)

var ctx: AbilityContext
var data: ProjectileEffect
var direction := Vector3.FORWARD

var _radius := 0.4
var _travelled := 0.0
var _hits := 0
var _hit_ids := {}
var _trail_timer := 0.0
var _trail_mesh: SphereMesh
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
	_travelled += step
	_trail_timer -= delta
	if _trail_timer <= 0.0:
		_trail_timer = 0.015
		_spawn_trail()
	if _travelled >= data.max_range:
		_burst(0.5)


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
