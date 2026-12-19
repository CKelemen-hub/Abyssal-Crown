class_name ProjectileEffect
extends AbilityEffect
## Fires one or more magic bolts in the aim direction.

@export var damage: float = 14.0
@export var knockback: float = 2.5
## Bolt size in metres.
@export var radius: float = 0.4
@export var speed: float = 24.0
@export var max_range: float = 15.0
## Passes through enemies instead of stopping at the first one.
@export var pierce: bool = true
@export var count: int = 1
## Fan width when firing several bolts at once.
@export var spread_degrees: float = 0.0


func apply(ctx: AbilityContext) -> void:
	var total := maxi(count, 1)
	for i in total:
		var angle := 0.0
		if total > 1:
			angle = deg_to_rad(lerpf(-spread_degrees * 0.5, spread_degrees * 0.5, float(i) / (total - 1)))
		var dir := ctx.direction.rotated(Vector3.UP, angle)
		Projectile.spawn(ctx, self, ctx.center + dir * 0.6, dir)
