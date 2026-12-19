class_name MeleeArc
extends RefCounted
## Finds every body inside a pie-slice in front of an attacker. Used for melee swings.
## Call it from _physics_process (the physics world is only safe to query there).


static func query(world: World3D, origin: Vector3, forward: Vector3, reach: float, arc_degrees: float, collision_mask: int) -> Array[Node3D]:
	var sphere := SphereShape3D.new()
	sphere.radius = reach
	var params := PhysicsShapeQueryParameters3D.new()
	params.shape = sphere
	params.transform = Transform3D(Basis.IDENTITY, origin)
	params.collision_mask = collision_mask
	params.collide_with_bodies = true
	params.collide_with_areas = false

	var hits: Array[Node3D] = []
	var flat_forward := Vector3(forward.x, 0.0, forward.z).normalized()
	var half_arc := deg_to_rad(arc_degrees) * 0.5
	for result in world.direct_space_state.intersect_shape(params, 32):
		var body := result["collider"] as Node3D
		if body == null or hits.has(body):
			continue
		var to_target := body.global_position - origin
		to_target.y = 0.0
		# Anything right on top of the attacker always counts.
		if to_target.length() < 0.5 or flat_forward.angle_to(to_target.normalized()) <= half_arc:
			hits.append(body)
	return hits
