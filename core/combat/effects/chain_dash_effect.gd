class_name ChainDashEffect
extends AbilityEffect
## Dashes the caster from enemy to enemy, slicing each one on the way through, then
## hits every cut again a moment later. Chooses marked enemies while any are in
## range, otherwise the nearest. Takes over the caster's movement while it runs and
## refuses to start with no target in range. ChainDash runs it.

@export var max_targets: int = 6
## Enemies further away than this (metres) are ignored.
@export var search_radius: float = 10.0
## Only marked enemies are chosen while any are in range.
@export var prefer_marked: bool = true
@export var slice_damage: float = 25.0
@export var slice_knockback: float = 0.0
## Seconds per dash from one enemy to the next.
@export var hop_time: float = 0.08
## How far past each enemy the caster ends up (it passes through them).
@export var pass_distance: float = 1.0
## Pause after the last slice before the cuts burst (e.g. sheathing the blade).
@export var burst_delay: float = 0.35
@export var burst_damage: float = 20.0
@export var burst_knockback: float = 3.0
## The caster can't be hurt while it runs.
@export var invulnerable: bool = false
## Game visual to show instead of the placeholder lines (gets stage: draw/hop/slice/burst).
@export var vfx_id: StringName = &""


func check(ctx: AbilityContext) -> String:
	return "No target in range" if ChainDash.pick_targets(ctx, self).is_empty() else ""


func apply(ctx: AbilityContext) -> void:
	var targets := ChainDash.pick_targets(ctx, self)
	if not targets.is_empty() and is_instance_valid(ctx.caster):
		ChainDash.spawn(ctx, self, targets)
