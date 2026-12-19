class_name DelayedEffect
extends AbilityEffect
## Marks the spot, waits, then runs another effect there (e.g. a shadow remnant
## left behind by a dash that explodes a moment later).

@export var delay: float = 0.6
@export var effect: AbilityEffect
## Show the waiting marker (dark column and shrinking ring). Off when the game draws its own.
@export var show_marker: bool = true


func apply(ctx: AbilityContext) -> void:
	if effect:
		DelayedTrigger.spawn(ctx, delay, effect, show_marker)
