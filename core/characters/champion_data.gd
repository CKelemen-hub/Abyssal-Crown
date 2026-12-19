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
## In slot order: 0 = special (RMB), 1 = cast (Q). The ultimate (R) comes later.
@export var abilities: Array[AbilityData] = []
@export var passive_name: String = ""
@export_multiline var passive_description: String = ""
## Extra damage the champion's abilities deal to marked enemies (0.15 = +15%).
@export var bonus_vs_marked: float = 0.0
## Stacking charges such as Wind Charge (0 = this champion has none).
@export var max_charges: int = 0
@export var charge_name: String = ""

@export_group("Look")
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
@export var select_confirm_text: String = "Select"
## Painted card art for the select screen. A live placeholder model is shown without it.
@export var select_art: Texture2D
