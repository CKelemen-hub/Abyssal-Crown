class_name VortexEffect
extends AbilityEffect
## Leaves a swirling zone that keeps pulling enemies to its centre and hurting them.

@export var radius: float = 3.0
@export var duration: float = 2.0
@export var tick_interval: float = 0.25
@export var tick_damage: float = 6.0
## Metres in front of the caster where the vortex appears.
@export var forward_offset: float = 1.0


func apply(ctx: AbilityContext) -> void:
	var point := ctx.center + ctx.direction * forward_offset
	Vortex.spawn(ctx, Vector3(point.x, 0.0, point.z), radius * ctx.size_scale, duration, tick_interval, tick_damage)
