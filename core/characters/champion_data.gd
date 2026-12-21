class_name ChampionData
extends Resource
## A playable character described as data: who they are, how they look on the
## select screen, their stats, and their whole kit. One file per champion.

## Never shown to players. Code and save files refer to the champion by this.
@export var id: StringName = &"champion"
@export var display_name: String = "Champion"
@export var title: String = ""
@export var role: String = ""
@export_multiline var description: String = ""

@export_group("Stats")
@export var max_health: float = 100.0
@export var move_speed: float = 7.5
@export var max_mana: float = 100.0
@export var mana_regen: float = 6.0
## Mana restored for every enemy a basic attack hits: melee fuels magic.
@export var mana_on_hit: float = 5.0

@export_group("Kit")
@export var weapon: WeaponData
@export var dash: DashData
## In slot order: 0 = special (RMB), 1 = cast (Q).
@export var abilities: Array[AbilityData] = []
## The ultimate (R). Kept apart from `abilities`: it is paid for with the ultimate
## gauge (its gauge_cost) rather than gated by a slot cooldown.
@export var ultimate: AbilityData
@export var passive_name: String = ""
@export_multiline var passive_description: String = ""
## Extra damage the champion's abilities deal to marked enemies (0.15 = +15%).
@export var bonus_vs_marked: float = 0.0
## Stacking charges such as Wind Charge (0 = this champion has none).
@export var max_charges: int = 0
@export var charge_name: String = ""

@export_group("Blood meter")
## Secondary combat meter below MP (e.g. Veyrath's Blood gauge for Epic/Boss trophy summons).
@export var has_blood_meter: bool = false
@export var blood_max: float = 100.0
@export var blood_per_hit: float = 8.0
@export var blood_per_kill: float = 20.0
@export var blood_summon_hold_time: float = 1.5
@export var blood_summon_lifetime: float = 18.0

@export_group("Ultimate gauge")
@export var ultimate_gauge_max: float = 100.0
## Damage dealt per point of gauge (3 = +1 for every 3 damage). The ultimate's own hits don't count.
@export var damage_per_gauge_point: float = 3.0
## Gauge gained each time the champion takes a hit.
@export var gauge_per_hit_taken: float = 5.0

@export_group("Look")
## Real 3D model scene (.glb or wrapper .tscn). When null, ChampionBody builds the placeholder.
@export var model_scene: PackedScene
## Y rotation (degrees) applied to `model_scene` so its front faces Godot's -Z forward.
@export var model_yaw_degrees: float = 180.0
## Which placeholder body to build until a real model exists.
@export var body_style: StringName = &"default"
@export var base_color: Color = Color(0.1, 0.1, 0.15)
@export var primary_color: Color = Color(0.3, 0.8, 0.8)
@export var secondary_color: Color = Color(0.5, 0.3, 0.9)
@export var accent_color: Color = Color(0.9, 0.2, 0.3)
## Colour of interface highlights (bars, slots, select card) for this champion.
@export var ui_accent: Color = Color(0.31, 0.86, 0.78)
## Text colour on top of ui_accent.
@export var ui_on_accent: Color = Color(0.0, 0.22, 0.19)
## Effect colours by name (StringName -> Color), read by the game's effect calls,
## for example &"edge" or &"lightning". Missing names fall back to the palette above.
@export var fx_colors: Dictionary = {}
@export var select_confirm_text: String = "Select"
## Painted card art for the select screen. A live placeholder model is shown without it.
@export var select_art: Texture2D
## Optional animated title screen video (.ogv) shown after choosing this champion.
## It loops; when title_intro_video is set, it starts after the intro.
@export var title_video: VideoStream
## Optional intro (.ogv) played once before title_video starts looping. Its last
## frame should match title_video's first frame. Any click or key skips it.
@export var title_intro_video: VideoStream
## Optional menu painted into title_video: one rect per action, in order
## play, change champion, quit, in 0..1 coordinates of the video frame. When set,
## the title screen puts invisible buttons over the painted words instead of
## drawing its own button row.
@export var title_menu_rects: Array[Rect2] = []
