class_name DelayedEffect
extends AbilityEffect
## Marks the spot, waits, then runs another effect there (e.g. a shadow remnant
## left behind by a dash that explodes a moment later).

@export var delay: float = 0.6
@export var effect: AbilityEffect


func apply(ctx: AbilityContext) -> void:
	if effect:
		DelayedTrigger.spawn(ctx, delay, effect)
