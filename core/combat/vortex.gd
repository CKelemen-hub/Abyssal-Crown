class_name Vortex
extends Node3D
## A swirling zone on the floor that keeps pulling enemies toward its centre and
## shocking them. Create one with Vortex.spawn() (VortexEffect does this).
## With show_visuals off it draws nothing (the game shows its own effect).

var ctx: AbilityContext
var radius := 3.0
var duration := 2.0
var tick_interval := 0.25
var tick_damage := 6.0
var show_visuals := true

var _age := 0.0
var _tick_timer := 0.0
var _rings: Array[MeshInstance3D] = []
var _materials: Array[StandardMaterial3D] = []
var _light: OmniLight3D


static func spawn(p_ctx: AbilityContext, point: Vector3, p_radius: float, p_duration: float, p_tick: float, p_damage: float, p_show_visuals: bool = true) -> Vortex:
	var vortex := Vortex.new()
	vortex.ctx = p_ctx
	vortex.radius = p_radius
	vortex.duration = p_duration
	vortex.tick_interval = p_tick
	vortex.tick_damage = p_damage
	vortex.show_visuals = p_show_visuals
	p_ctx.effects_parent.add_child(vortex)
	vortex.global_position = point
	return vortex


func _ready() -> void:
	if show_visuals:
		_build_visuals()


func _build_visuals() -> void:
	# Three flat rings spinning at different speeds, plus a bright eye in the middle.
	for i in 3:
		var ring := MeshInstance3D.new()
		var torus := TorusMesh.new()
		var r := radius * (0.4 + i * 0.3)
		torus.inner_radius = r * 0.86
		torus.outer_radius = r
		torus.rings = 48
		ring.mesh = torus
		ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var mat := Glow.material(ctx.color, 1.8 - i * 0.3, 0.75)
		ring.material_override = mat
		ring.scale = Vector3(1.0, 0.08, 1.0)
		ring.position.y = 0.1 + i * 0.05
		add_child(ring)
		_rings.append(ring)
		_materials.append(mat)
	var eye := MeshInstance3D.new()
	var sphere := SphereMesh.new()
	sphere.radius = 0.45
	sphere.height = 0.9
	eye.mesh = sphere
	eye.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var eye_mat := Glow.material(ctx.color, 2.5, 0.8)
	eye.material_override = eye_mat
	eye.position.y = 0.6
	add_child(eye)
	_materials.append(eye_mat)

	_light = OmniLight3D.new()
	_light.light_color = ctx.color
	_light.omni_range = radius + 3.0
	_light.position.y = 1.2
	add_child(_light)
	scale = Vector3(0.3, 1.0, 0.3)
	create_tween().tween_property(self, "scale", Vector3.ONE, 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _physics_process(delta: float) -> void:
	_age += delta
	for i in _rings.size():
		_rings[i].rotation.y += delta * (6.0 - i * 1.5) * (1.0 if i % 2 == 0 else -1.0)
	if _light:
		_light.light_energy = randf_range(1.5, 3.5)

	_tick_timer -= delta
	if _tick_timer <= 0.0 and _age < duration:
		_tick_timer += tick_interval
		_tick()

	if _age >= duration:
		set_physics_process(false)
		if not show_visuals:
			queue_free()
			return
		var tween := create_tween().set_parallel(true)
		tween.tween_property(self, "scale", Vector3(1.3, 1.0, 1.3), 0.25)
		for mat in _materials:
			tween.tween_property(mat, "albedo_color:a", 0.0, 0.25)
		tween.chain().tween_callback(queue_free)


func _tick() -> void:
	var center := global_position + Vector3.UP * 0.9
	var targets := MeleeArc.query(get_world_3d(), center, Vector3.FORWARD, radius, 360.0, ctx.target_mask)
	var hits := 0
	for target in targets:
		var inward := global_position - target.global_position
		inward.y = 0.0
		var pull := inward.normalized() * Hits.slide_speed(maxf(inward.length() - 0.5, 0.0) * 0.5)
		if Hits.deal(target, ctx.make_damage(tick_damage, pull)):
			hits += 1
			if show_visuals:
				LightningArc.spawn(ctx.effects_parent, center, target.global_position + Vector3.UP * 1.0, ctx.color.lerp(Color(0.6, 0.8, 1.0), 0.5))
	ctx.report_hits(hits)
	if not show_visuals:
		return
	# Idle crackle so it reads as electric even with nothing inside.
	var angle := randf() * TAU
	var edge := global_position + Vector3(cos(angle), 0.0, sin(angle)) * radius * randf_range(0.5, 1.0)
	LightningArc.spawn(ctx.effects_parent, center, edge + Vector3.UP * 0.3, Color(0.5, 0.75, 1.0), 0.1, 0.05)
