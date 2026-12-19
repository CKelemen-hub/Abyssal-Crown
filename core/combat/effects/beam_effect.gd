class_name BeamEffect
extends AbilityEffect
## A straight beam fired in the aim direction. It pierces: every tick hurts everything
## along it. Walls cut it short. Afterwards the ground along it can stay electrified
## for a while, shocking anyone standing on it. Beam runs it.
## Powered up (size_scale) it gets wider, not longer.

@export var length: float = 14.0
@export var width: float = 1.2
@export var duration: float = 0.6
@export var tick_interval: float = 0.1
@export var tick_damage: float = 10.0
## Push along the beam on each tick.
@export var knockback: float = 1.0
## Metres in front of the caster where the beam starts.
@export var forward_offset: float = 0.6

@export_group("Ground")
## How long the ground along the beam stays electrified after the beam ends (0 = none).
@export var ground_duration: float = 3.0
@export var ground_tick_interval: float = 0.5
@export var ground_tick_damage: float = 3.0
## Game visual to show instead of the beam's placeholder tubes (gets origin, direction, length, width, duration, ground_duration).
@export var vfx_id: StringName = &""


func apply(ctx: AbilityContext) -> void:
	Beam.spawn(ctx, self)
