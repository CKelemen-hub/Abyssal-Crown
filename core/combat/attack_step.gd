class_name AttackStep
extends Resource
## One hit of a melee combo. Times are in seconds, distances in metres.

## How the body moves for this hit (visual only).
enum Motion { SWING, SPIN, THRUST }

@export var damage: float = 10.0
## How far the hit reaches.
@export var reach: float = 2.2
## How wide the hit is, in degrees (360 = all around).
@export_range(10.0, 360.0) var arc_degrees: float = 120.0
## Time from pressing attack until the hit lands.
@export var windup: float = 0.06
## Time after the hit before you can act freely again.
@export var recovery: float = 0.22
## How far you step forward during the hit.
@export var lunge: float = 0.6
@export var knockback: float = 4.0
## Freeze-frame length when the hit connects.
@export var hit_stop: float = 0.05
## Camera shake when the hit connects (0 to 1).
@export_range(0.0, 1.0) var shake: float = 0.25

@export_group("Effects")
## Marks every enemy this hit lands on, for this many seconds (0 = no mark).
@export var mark_duration: float = 0.0
## Charges (like Wind Charge) gained when this hit lands.
@export var charge_gain: int = 0

@export_group("Visual")
@export var motion: Motion = Motion.SWING
## Where the weapon starts and ends, in degrees around the hero (for SWING).
@export var swing_from: float = -70.0
@export var swing_to: float = 70.0
## Which swing effect the game shows for this hit (e.g. &"ink_slash"). Empty = the plain slash.
@export var vfx: StringName = &""
## Sweep the swing effect the other way.
@export var vfx_mirror: bool = false
