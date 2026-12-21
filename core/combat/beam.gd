class_name Beam
extends Node3D
## Runs a BeamEffect: a straight piercing beam that hurts everything along it on
## every tick, then a strip of electrified ground that keeps shocking whoever stands
## on it. Fixed where it was fired. Sits on the floor under the beam's start, with its
## forward (-Z) along the beam. Create one with Beam.spawn() (BeamEffect does this).
## Visual calls sit in the _vfx_ functions (placeholders until the Stitch effects).

var ctx: AbilityContext
var data: BeamEffect

var _length := 0.0
var _width := 0.0
var _age := 0.0
var _beam_ticks := 0
var _ground_age := -1.0
var _ground_ticks := 0
var _box := BoxShape3D.new()
var _beam_parts: Array[MeshInstance3D] = []
var _beam_materials: Array[StandardMaterial3D] = []
var _ground_material: StandardMaterial3D
var _light: OmniLight3D
var _own_look := true

## Beam height above the floor.
const BEAM_HEIGHT := 1.0


static func spawn(p_ctx: AbilityContext, p_data: BeamEffect) -> Beam:
	var beam := Beam.new()
	beam.ctx = p_ctx
	beam.data = p_data
	p_ctx.effects_parent.add_child(beam)
	var start := p_ctx.center + p_ctx.direction * p_data.forward_offset
	beam.global_position = Vector3(start.x, start.y - BEAM_HEIGHT, start.z)
	beam.look_at(beam.global_position + p_ctx.direction, Vector3.UP)
	beam._begin()
	return beam


func _begin() -> void:
	_width = data.width * ctx.size_scale
	_length = _length_to_wall()
	_own_look = not ctx.show_vfx(data.vfx_id, {
		"origin": global_position,
		"direction": -global_transform.basis.z,
		"length": _length,
		"width": _width,
		"duration": data.duration,
		"ground_duration": data.ground_duration,
		"caster": ctx.caster,
		"forward_offset": data.forward_offset,
	})
	_vfx_beam_start()
	_beam_ticks = 1
	_hurt_beam()


func _physics_process(delta: float) -> void:
	_age += delta
	if _ground_age < 0.0:
		_process_beam(delta)
	else:
		_process_ground(delta)


func _process_beam(_delta: float) -> void:
	if ctx != null and ctx.caster != null and is_instance_valid(ctx.caster):
		var cpos := ctx.caster.global_position
		var start := cpos + ctx.direction * data.forward_offset
		global_position = Vector3(start.x, cpos.y, start.z)
	var due := mini(int(_age / maxf(data.tick_interval, 0.01)) + 1, _beam_tick_count())
	while _beam_ticks < due:
		_beam_ticks += 1
		_hurt_beam()
	_vfx_beam_update()
	if _age >= data.duration:
		_end_beam()


func _process_ground(delta: float) -> void:
	_ground_age += delta
	var interval := maxf(data.ground_tick_interval, 0.01)
	var due := mini(int(_ground_age / interval), roundi(data.ground_duration / interval))
	while _ground_ticks < due:
		_ground_ticks += 1
		_hurt_ground()
	if _ground_age >= data.ground_duration:
		set_physics_process(false)
		_vfx_fade_out()


func _beam_tick_count() -> int:
	return maxi(roundi(data.duration / maxf(data.tick_interval, 0.01)), 1)


func _length_to_wall() -> float:
	var from := global_position + Vector3.UP * BEAM_HEIGHT
	var to := from - global_transform.basis.z * data.length
	var ray := PhysicsRayQueryParameters3D.create(from, to, PhysicsLayers.WORLD)
	ray.hit_from_inside = true
	var wall := get_world_3d().direct_space_state.intersect_ray(ray)
	if wall.is_empty():
		return data.length
	return maxf(from.distance_to(wall["position"]), 0.5)


func _hurt_beam() -> void:
	var hits := 0
	for target in _bodies_in_strip(2.0):
		if Hits.deal(target, ctx.make_damage(data.tick_damage, ctx.direction * data.knockback)):
			hits += 1
	ctx.report_hits(hits)
	_vfx_beam_tick()


func _hurt_ground() -> void:
	var hits := 0
	for target in _bodies_in_strip(1.0):
		if Hits.deal(target, ctx.make_damage(data.ground_tick_damage, Vector3.ZERO)):
			hits += 1
	ctx.report_hits(hits)
	_vfx_ground_tick()


func _end_beam() -> void:
	_vfx_beam_end()
	if data.ground_duration > 0.0:
		_ground_age = 0.0
		_vfx_ground_start()
	else:
		set_physics_process(false)
		_vfx_fade_out()


## Everything inside the strip along the beam, from the floor up to `height`.
func _bodies_in_strip(height: float) -> Array[Node3D]:
	_box.size = Vector3(_width, height, _length)
	var params := PhysicsShapeQueryParameters3D.new()
	params.shape = _box
	params.transform = global_transform * Transform3D(Basis.IDENTITY, Vector3(0.0, height * 0.5, -_length * 0.5))
	params.collision_mask = ctx.target_mask
	params.collide_with_areas = false
	var bodies: Array[Node3D] = []
	for result in get_world_3d().direct_space_state.intersect_shape(params, 32):
		var body := result["collider"] as Node3D
		if body and not bodies.has(body):
			bodies.append(body)
	return bodies


func _beam_end_point() -> Vector3:
	return global_position + Vector3.UP * BEAM_HEIGHT - global_transform.basis.z * _length


# --- Visuals (placeholders; the Stitch effects replace these) --------------------

## A bright core inside a softer shell, lying along the beam, plus a light.
func _vfx_beam_start() -> void:
	if not _own_look:
		return
	for layer in [[0.22, 1.8, 0.9], [0.45, 1.0, 0.3]]:
		var tube := CylinderMesh.new()
		tube.top_radius = _width * layer[0]
		tube.bottom_radius = _width * layer[0]
		tube.height = _length
		tube.radial_segments = 16
		var part := MeshInstance3D.new()
		part.mesh = tube
		part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var mat := Glow.material(ctx.color, layer[1], layer[2])
		part.material_override = mat
		part.rotation.x = -PI * 0.5
		part.position = Vector3(0.0, BEAM_HEIGHT, -_length * 0.5)
		add_child(part)
		_beam_parts.append(part)
		_beam_materials.append(mat)
	_light = OmniLight3D.new()
	_light.light_color = ctx.color
	_light.light_energy = 3.0
	_light.omni_range = _length * 0.5 + 2.0
	_light.position = Vector3(0.0, BEAM_HEIGHT + 0.5, -_length * 0.5)
	add_child(_light)
	BurstEffect.ball(ctx.effects_parent, global_position + Vector3.UP * BEAM_HEIGHT, _width * 1.2, ctx.color, 0.2)


func _vfx_beam_update() -> void:
	if not _own_look:
		return
	var pulse := 1.0 + 0.12 * sin(_age * 70.0)
	for part in _beam_parts:
		part.scale = Vector3(pulse, 1.0, pulse)


## Two jagged arcs twisting along the beam on every tick.
func _vfx_beam_tick() -> void:
	if not _own_look:
		return
	var from := global_position + Vector3.UP * BEAM_HEIGHT
	var to := _beam_end_point()
	for i in 2:
		LightningArc.spawn(ctx.effects_parent, from, to, ctx.color.lerp(Color.WHITE, 0.5), 0.1, 0.07, _width * 0.45)


func _vfx_beam_end() -> void:
	if not _own_look:
		return
	BurstEffect.ball(ctx.effects_parent, _beam_end_point(), _width * 1.4, ctx.color, 0.25)
	var tween := create_tween().set_parallel(true)
	for mat in _beam_materials:
		tween.tween_property(mat, "albedo_color:a", 0.0, 0.15)
	tween.tween_property(_light, "light_energy", 0.6, 0.15)
	tween.chain().tween_callback(_free_beam_parts)


func _free_beam_parts() -> void:
	for part in _beam_parts:
		part.queue_free()
	_beam_parts.clear()


func _vfx_ground_start() -> void:
	if not _own_look:
		return
	var strip := BoxMesh.new()
	strip.size = Vector3(_width, 0.02, _length)
	var ground := MeshInstance3D.new()
	ground.mesh = strip
	ground.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_ground_material = Glow.material(ctx.color, 1.0, 0.22)
	ground.material_override = _ground_material
	ground.position = Vector3(0.0, 0.05, -_length * 0.5)
	add_child(ground)


func _vfx_ground_tick() -> void:
	if not _own_look:
		return
	for i in 2:
		var a := Vector3(randf_range(-0.5, 0.5) * _width, 0.1, -randf() * _length)
		var b := a + Vector3(randf_range(-0.5, 0.5) * _width, 0.0, randf_range(-1.5, 1.5))
		LightningArc.spawn(ctx.effects_parent, global_transform * a, global_transform * b, ctx.color.lerp(Color.WHITE, 0.3), 0.12, 0.05, 0.15)


func _vfx_fade_out() -> void:
	if not _own_look:
		queue_free()
		return
	var tween := create_tween().set_parallel(true)
	if _ground_material:
		tween.tween_property(_ground_material, "albedo_color:a", 0.0, 0.3)
	if _light:
		tween.tween_property(_light, "light_energy", 0.0, 0.3)
	tween.chain().tween_callback(queue_free)
