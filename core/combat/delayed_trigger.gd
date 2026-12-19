class_name DelayedTrigger
extends Node3D
## Marks a spot with a shrinking warning ring, then runs an effect there.
## Create one with DelayedTrigger.spawn() (DelayedEffect does this).
## With show_marker off it only waits (the game shows its own effect).

var ctx: AbilityContext
var delay := 0.6
var effect: AbilityEffect
var show_marker := true

var _age := 0.0
var _ring: MeshInstance3D
var _core_material: StandardMaterial3D


static func spawn(p_ctx: AbilityContext, p_delay: float, p_effect: AbilityEffect, p_show_marker: bool = true) -> DelayedTrigger:
	var trigger := DelayedTrigger.new()
	trigger.ctx = p_ctx
	trigger.delay = p_delay
	trigger.effect = p_effect
	trigger.show_marker = p_show_marker
	p_ctx.effects_parent.add_child(trigger)
	trigger.global_position = Vector3(p_ctx.center.x, 0.0, p_ctx.center.z)
	return trigger


func _ready() -> void:
	if show_marker:
		_build_marker()


func _build_marker() -> void:
	# A dark column left behind (the "remnant"), with a glowing heart.
	var column := MeshInstance3D.new()
	var capsule := CapsuleMesh.new()
	capsule.radius = 0.38
	capsule.height = 1.8
	column.mesh = capsule
	column.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var dark := StandardMaterial3D.new()
	dark.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	dark.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	dark.albedo_color = Color(0.02, 0.03, 0.05, 0.75)
	column.material_override = dark
	column.position.y = 0.9
	add_child(column)

	var core := MeshInstance3D.new()
	var sphere := SphereMesh.new()
	sphere.radius = 0.16
	sphere.height = 0.32
	core.mesh = sphere
	core.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_core_material = Glow.material(ctx.color, 3.0)
	core.material_override = _core_material
	core.position.y = 1.1
	add_child(core)

	_ring = MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = 0.9
	torus.outer_radius = 1.0
	_ring.mesh = torus
	_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_ring.material_override = Glow.material(ctx.color, 1.6, 0.8)
	_ring.position.y = 0.08
	add_child(_ring)

	var tween := create_tween().set_parallel(true)
	tween.tween_property(dark, "albedo_color:a", 0.25, delay)
	tween.tween_property(column, "scale", Vector3(1.15, 0.9, 1.15), delay)


func _physics_process(delta: float) -> void:
	_age += delta
	if show_marker:
		_update_marker()
	if _age >= delay:
		set_physics_process(false)
		effect.apply(ctx)
		queue_free()


func _update_marker() -> void:
	var t := clampf(_age / maxf(delay, 0.01), 0.0, 1.0)
	var size := lerpf(2.4, 0.3, t)
	_ring.scale = Vector3(size, 0.1, size)
	var pulse := 2.0 + 3.0 * t
	_core_material.albedo_color = Color(ctx.color.r * pulse, ctx.color.g * pulse, ctx.color.b * pulse, 1.0)
