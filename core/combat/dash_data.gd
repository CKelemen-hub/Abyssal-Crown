class_name DashData
extends Resource
## A dash described as data: distance, timing, and an optional effect left at the
## starting point (a shadow remnant that explodes, an updraft that knocks back).

@export var display_name: String = "Dash"
@export_multiline var description: String = ""
@export var distance: float = 5.0
@export var time: float = 0.16
@export var cooldown: float = 0.3
## Colour of the afterimages and of the start effect.
@export var color: Color = Color(0.45, 0.3, 1.0)
## Runs where the dash started.
@export var start_effect: AbilityEffect
## Charges (like Wind Charge) gained per dash.
@export var charge_gain: int = 0
## Which start effect the game shows (e.g. &"afterimage_decoy"). Empty = none.
@export var vfx: StringName = &""
## Glowing copies of the body left along the dash.
@export var afterimages: bool = true
