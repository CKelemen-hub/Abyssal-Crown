class_name LeapEffect
extends AbilityEffect
## The caster leaps straight up and comes back down where it started, optionally
## unhurtable while airborne, then runs another effect where it lands (for example
## a vortex). Takes over the caster's movement while airborne. Leap runs it.

@export var height: float = 3.5
@export var rise_time: float = 0.3
## Time spent at the top before coming down.
@export var hang_time: float = 0.15
@export var fall_time: float = 0.15
## The caster can't be hurt from take-off until landing.
@export var invulnerable: bool = true
## Runs at the landing point, centred at chest height.
@export var landing_effect: AbilityEffect
## Game visual to show instead of the placeholder takeoff/landing (gets stage: takeoff/landing).
@export var vfx_id: StringName = &""


func apply(ctx: AbilityContext) -> void:
	if is_instance_valid(ctx.caster):
		Leap.spawn(ctx, self)
