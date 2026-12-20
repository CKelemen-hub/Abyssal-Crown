class_name SummonEffect
extends AbilityEffect
## Raises allies that fight for the caster for a while. First from enemies that fell
## nearby a moment ago (FallenLog): each rises where it fell, copying its look. If
## none fell, the fallback summons appear beside the caster instead. Allies are
## SummonedAlly nodes added to the effects parent.
##
## Visuals with a `vfx_id` go through the game hook (AbilityContext.vfx) with data
## {stage: &"slam", center} once at the caster's feet, then {stage: &"spawn", center,
## radius, duration} at every ally as it rises and again as it leaves.

## Most allies one cast raises.
@export var count: int = 2
## Seconds the allies fight before they fade.
@export var lifetime: float = 10.0
## Enemies that fell within this many seconds can be raised...
@export var raise_window: float = 8.0
## ...if they fell within this many metres of the caster.
@export var raise_radius: float = 10.0
## Stats for allies raised from the fallen (their look comes from the fallen body).
@export var raised: SummonData
## Summoned when no fallen enemy is near.
@export var fallback: SummonData
## Also top up with fallback summons when fewer than `count` fell (off: only when none fell).
@export var fill_missing: bool = false
## Fallback summons appear this far to either side of the caster...
@export var fallback_spacing: float = 1.4
## ...and this far in front.
@export var fallback_forward: float = 0.8
@export var portal_radius: float = 1.0
@export var portal_duration: float = 1.6
## Game visual for the slam, the rising and the leaving (see above).
@export var vfx_id: StringName = &""


func apply(ctx: AbilityContext) -> void:
	var feet := ctx.floor_point(ctx.center)
	if not ctx.show_vfx(vfx_id, {"stage": &"slam", "center": feet}):
		BurstEffect.ring(ctx.effects_parent, feet + Vector3.UP * 0.1, 2.0, ctx.color, 0.35)
	var summoned := 0
	if raised:
		for entry in FallenLog.recent(ctx.effects_parent, feet, raise_radius, raise_window, ctx.target_mask):
			if summoned >= count:
				break
			FallenLog.forget(entry)
			_summon(ctx, raised, entry.look, entry.position)
			summoned += 1
	if fallback and (summoned == 0 or fill_missing):
		var missing := count - summoned
		var right := ctx.direction.cross(Vector3.UP).normalized()
		for i in missing:
			var side := (float(i) - (missing - 1) * 0.5) * 2.0 if missing > 1 else 0.0
			var spot := feet + ctx.direction * fallback_forward + right * side * fallback_spacing
			_summon(ctx, fallback, fallback.make_look(), _clear_spot(ctx, feet, spot))


func _summon(ctx: AbilityContext, data: SummonData, look: BodyLook, spot: Vector3) -> void:
	if not ctx.show_vfx(vfx_id, {"stage": &"spawn", "center": spot, "radius": portal_radius, "duration": portal_duration}):
		BurstEffect.ring(ctx.effects_parent, spot + Vector3.UP * 0.1, portal_radius, data.rim_color, 0.5)
	var ally := SummonedAlly.create(data, look, ctx.caster, ctx.target_mask, lifetime)
	ally.bonus_vs_marked = ctx.bonus_vs_marked
	ally.vfx = ctx.vfx
	ally.vfx_id = vfx_id
	ally.portal_radius = portal_radius
	ally.facing = ctx.direction
	var parent := ctx.effects_parent as Node3D
	ally.position = parent.to_local(spot) if parent else spot
	ctx.effects_parent.add_child(ally)


## `spot`, pulled back toward `from` if a wall is in the way.
func _clear_spot(ctx: AbilityContext, from: Vector3, spot: Vector3) -> Vector3:
	var lift := Vector3.UP * 0.6
	var query := PhysicsRayQueryParameters3D.create(from + lift, spot + lift, PhysicsLayers.WORLD)
	var hit := ctx.world().direct_space_state.intersect_ray(query)
	if hit.is_empty():
		return spot
	var back := (from - spot)
	back.y = 0.0
	return (hit["position"] as Vector3) - lift + back.normalized() * 0.5
