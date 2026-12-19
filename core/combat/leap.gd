class_name Leap
extends Node
## Runs a LeapEffect: lifts the caster, holds it at the top, brings it back down to
## the height it started from, then runs the landing effect. Holds the caster
## (AbilityContext.hold_caster) while airborne.
## Visual calls sit in the _vfx_ functions (placeholders until the Stitch effects).

var ctx: AbilityContext
var data: LeapEffect

var _age := 0.0
var _base_y := 0.0
var _holding := false


static func spawn(p_ctx: AbilityContext, p_data: LeapEffect) -> Leap:
	var leap := Leap.new()
	leap.ctx = p_ctx
	leap.data = p_data
	p_ctx.effects_parent.add_child(leap)
	return leap


func _ready() -> void:
	_base_y = ctx.caster.global_position.y
	_set_holding(true)
	_vfx_takeoff()


func _exit_tree() -> void:
	_set_holding(false)


func _physics_process(delta: float) -> void:
	if not is_instance_valid(ctx.caster):
		_finish()
		return
	_age += delta
	var total := data.rise_time + data.hang_time + data.fall_time
	if _age < total:
		ctx.caster.global_position.y = _base_y + data.height * _height_at(_age)
		return
	ctx.caster.global_position.y = _base_y
	_land()
	_finish()


## 0 on the ground, 1 at the top: eases out going up, eases in coming down.
func _height_at(time: float) -> float:
	if time < data.rise_time:
		return sin(time / maxf(data.rise_time, 0.01) * PI * 0.5)
	time -= data.rise_time
	if time < data.hang_time:
		return 1.0
	time -= data.hang_time
	var t := clampf(time / maxf(data.fall_time, 0.01), 0.0, 1.0)
	return 1.0 - t * t


func _land() -> void:
	var point := ctx.caster.global_position + Vector3.UP * 1.0
	_vfx_landing(point)
	if data.landing_effect:
		data.landing_effect.apply(ctx.copy_at(point))


func _finish() -> void:
	set_physics_process(false)
	_set_holding(false)
	queue_free()


func _set_holding(on: bool) -> void:
	if on == _holding:
		return
	_holding = on
	ctx.hold_caster(on)
	if data.invulnerable:
		var health := Health.of(ctx.caster)
		if health:
			health.invulnerable = on


# --- Visuals (placeholders; the Stitch effects replace these) --------------------

func _vfx_takeoff() -> void:
	var feet := ctx.caster.global_position
	if ctx.show_vfx(data.vfx_id, {"stage": &"takeoff", "center": feet, "duration": data.rise_time + data.hang_time + data.fall_time}):
		return
	BurstEffect.ring(ctx.effects_parent, feet, 2.5, ctx.color, 0.3)
	BurstEffect.ball(ctx.effects_parent, feet + Vector3.UP * 0.8, 1.4, ctx.color, 0.25)


## Bolts from the sky onto the landing point, then a wide shockwave.
func _vfx_landing(point: Vector3) -> void:
	var floor_point := Vector3(point.x, ctx.caster.global_position.y, point.z)
	if ctx.show_vfx(data.vfx_id, {"stage": &"landing", "center": floor_point}):
		return
	for i in 5:
		var angle := TAU * i / 5.0
		var ground := floor_point + Vector3(cos(angle), 0.1, sin(angle)) * randf_range(0.5, 2.5)
		LightningArc.spawn(ctx.effects_parent, ground + Vector3(randf_range(-1.0, 1.0), 9.0, randf_range(-1.0, 1.0)), ground, ctx.color.lerp(Color.WHITE, 0.4), 0.2, 0.12, 0.6)
	BurstEffect.ring(ctx.effects_parent, floor_point, 6.0, ctx.color, 0.45)
	BurstEffect.ball(ctx.effects_parent, point, 2.2, ctx.color.lerp(Color.WHITE, 0.3), 0.3)
