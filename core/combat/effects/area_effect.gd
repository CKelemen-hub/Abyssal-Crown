class_name AreaEffect
extends AbilityEffect
## Hits everything in a circle at once: shockwaves, blood rings, updrafts.

@export var radius: float = 3.0
@export var damage: float = 10.0
## Outward push. Negative values pull toward the centre.
@export var knockback: float = 4.0
## Marked enemies are pulled to the centre instead of pushed away.
@export var pull_marked: bool = false
## Metres in front of the caster where the circle is centred (0 = on the caster).
@export var forward_offset: float = 0.0
@export var ring_visual: bool = true
## Size of the flash at the centre (0 = none).
@export var flash_size: float = 1.2
## Game visual to show instead of the ring and flash (gets center, radius, pulled).
@export var vfx_id: StringName = &""


func apply(ctx: AbilityContext) -> void:
	var size := radius * ctx.size_scale
	var center := ctx.center + ctx.direction * forward_offset
	var targets := MeleeArc.query(ctx.world(), center, Vector3.FORWARD, size, 360.0, ctx.target_mask)
	var hits := 0
	var pulled: Array[Node3D] = []
	for target in targets:
		var away := target.global_position - center
		away.y = 0.0
		var push := away.normalized() * knockback
		if pull_marked:
			var status := StatusEffects.of(target)
			if status and status.is_marked():
				push = -away.normalized() * Hits.slide_speed(away.length() - 1.2)
				pulled.append(target)
		if Hits.deal(target, ctx.make_damage(damage, push)):
			hits += 1
	if ctx.show_vfx(vfx_id, {"center": ctx.floor_point(center), "radius": size, "pulled": pulled}):
		pass
	elif ring_visual:
		BurstEffect.ring(ctx.effects_parent, center, size, ctx.color, 0.4)
	if flash_size > 0.0 and vfx_id.is_empty():
		BurstEffect.ball(ctx.effects_parent, center, flash_size * ctx.size_scale, ctx.color, 0.25)
	ctx.report_hits(hits)
