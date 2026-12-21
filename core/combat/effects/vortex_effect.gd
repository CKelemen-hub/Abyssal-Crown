class_name VortexEffect
extends AbilityEffect
## Leaves a swirling zone that keeps pulling enemies to its centre and hurting them.

@export var radius: float = 3.0
@export var duration: float = 2.0
@export var tick_interval: float = 0.25
@export var tick_damage: float = 6.0
## Metres in front of the caster where the vortex appears.
@export var forward_offset: float = 1.0
## Game visual to show instead of the vortex's own rings (gets center, radius, duration).
@export var vfx_id: StringName = &""


func apply(ctx: AbilityContext) -> void:
	var point := ctx.center + ctx.direction * forward_offset
	var floor := Vector3(point.x, 0.0, point.z)
	var size := radius * ctx.size_scale
	var own_look := not ctx.show_vfx(vfx_id, {"center": floor, "radius": size, "duration": duration, "size_scale": ctx.size_scale, "charge_ratio": ctx.charge_ratio})
	Vortex.spawn(ctx, floor, size, duration, tick_interval, tick_damage, own_look)
