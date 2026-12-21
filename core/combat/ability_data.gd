class_name AbilityData
extends Resource
## An ability described as data: what it costs, how it's timed, and the list of
## effects it triggers. A new ability is usually just a new file.

@export var display_name: String = "Ability"
@export_multiline var description: String = ""
## Optional picture for the ability slot. A coloured square is shown without one.
@export var icon: Texture2D

@export_group("Cost")
@export var mana_cost: float = 0.0
## Share of health it costs at 0% charge (0.05 = 5%). Never enough to kill you.
@export_range(0.0, 0.9) var health_cost_fraction: float = 0.0
## Share of max health it costs at 100% hold charge (0.15 = 15%). 0 = flat health_cost_fraction.
@export_range(0.0, 0.9) var health_cost_max_fraction: float = 0.0
## Minimum fraction of max health required to cast (0.10 = cannot cast below 10% HP).
@export_range(0.0, 0.9) var min_health_fraction_to_cast: float = 0.0
## When true, landing at least one hit refunds the HP spent plus hit_heal_bonus_min..max extra.
@export var refund_health_on_hit: bool = false
@export_range(0.0, 2.0) var hit_heal_bonus_min: float = 0.10
@export_range(0.0, 2.0) var hit_heal_bonus_max: float = 0.30
## Ultimate gauge it needs and spends (100 = a full gauge). Its own hits don't refill it.
@export var gauge_cost: float = 0.0
@export var cooldown: float = 1.0

@export_group("Ailments")
## Buildup every hit of this ability adds, e.g. {&"burn": 30.0, &"chill": 15.0}.
## Kinds: Ailments.CHILL, BLEED, BURN, CURSE. Enemies and bosses use it too.
@export var ailments: Dictionary = {}

@export_group("Timing")
## Charge time before it goes off.
@export var cast_time: float = 0.1
## Time after it goes off before you can act freely again.
@export var recovery: float = 0.15
## How fast you can drift while charging, compared with walking (0 = rooted).
@export_range(0.0, 1.0) var cast_move_factor: float = 0.3
## Lunge this far forward after charging. It goes off at the end, or on contact.
@export var lunge_distance: float = 0.0
@export var lunge_time: float = 0.15
## Distance pushed backward by recoil when the ability fires (0 = none). Scales with hold charge.
@export var recoil_distance: float = 0.0
## Extra recoil multiplier at full hold charge (0.65 = 1.65x recoil at 100% charge).
@export var recoil_charge_bonus: float = 0.65
## Real-time seconds of slow motion as it starts charging (0 = none). Ultimates open with one.
@export var opening_slow_motion: float = 0.0
## Game speed during that opening beat (0.1 = a tenth of normal speed).
@export_range(0.01, 1.0) var opening_time_scale: float = 0.1

@export_group("Charges")
## Spends all charges (e.g. Wind Charge) to power up.
@export var consumes_charges: bool = false
## Per charge spent: +25% size by default.
@export var size_per_charge: float = 0.25
## Per charge spent: +15% damage by default.
@export var damage_per_charge: float = 0.15

@export_group("Aim & Charge")
## 0 = None, 1 = Line/Beam indicator, 2 = AoE Rune Circle indicator.
@export_enum("None:0", "Line:1", "AoE:2") var indicator_type: int = 0
@export var indicator_length: float = 14.0
@export var indicator_width: float = 1.4
@export var indicator_radius: float = 4.0
@export var indicator_forward_offset: float = 0.0
## Hold-to-charge duration in seconds (0 = tap only, e.g. 2.0 for Susanoo Q & R).
@export var max_charge_time: float = 0.0
## Extra damage multiplier at full hold charge (+0.85 = 1.85x damage).
@export var charge_damage_bonus: float = 0.85
## Extra size multiplier at full hold charge (+0.65 = 1.65x width/radius).
@export var charge_size_bonus: float = 0.65

@export_group("Effects")
@export var effects: Array[AbilityEffect] = []

@export_group("Feel")
@export var color: Color = Color(0.6, 0.4, 1.0)
@export var hit_stop: float = 0.03
@export_range(0.0, 1.0) var shake: float = 0.1
## Visual only: a pose the body holds from the start of the charge until the ability
## has played out (e.g. drawing a weapon). Empty = none. The body decides what each id means.
@export var cast_pose: StringName = &""
## Optional fullscreen cut-in video (.ogv) played when this ability starts (used by ultimates).
@export var cutscene: VideoStream
