class_name BossData
extends Resource
## Reusable final boss data (core/enemies). Combines every basic attack and
## every skill from a map's enemy archetypes (e.g. 3 archetypes = 3 basics + 6
## skills), plus optional boss-only signature abilities.

@export var id: StringName = &""
@export var display_name: String = "Boss"
@export var title: String = ""

@export_group("Stats")
@export var max_health: float = 420.0
@export var move_speed: float = 4.6
@export var aggro_range: float = 22.0
@export var preferred_range: float = 3.2
@export var attack_cooldown: float = 1.0

@export_group("Kit")
@export var archetypes: Array[EnemyArchetype] = []
@export var extra_abilities: Array[AbilityData] = []

@export_group("Ailments")
## Takes this share of ailment buildup (0.5 = half). Freezes also last that much shorter.
@export_range(0.0, 1.0) var ailment_buildup_scale: float = 0.5
## Carries an Ultimate Cleanse: wipes every ailment off itself, even a freeze, when
## ailments pile up (severity, see Ailments.severity()) or it is frozen.
@export var ultimate_cleanse: bool = false
@export var cleanse_severity: float = 1.5
@export var cleanse_cooldown: float = 20.0

@export_group("Look")
## Optional real 3D boss model (.glb / .tscn). Null uses the grey-box capsule stand-in.
@export var model_scene: PackedScene
@export var model_yaw_degrees: float = 180.0
@export var body_radius: float = 0.62
@export var body_height: float = 2.6
@export var body_color: Color = Color(0.16, 0.22, 0.26)
@export var rim_color: Color = Color(0.25, 0.95, 0.72)


## Every basic attack and skill from all listed archetypes, plus extra_abilities.
func all_abilities() -> Array[AbilityData]:
	var list: Array[AbilityData] = []
	for arch in archetypes:
		if arch == null:
			continue
		for ab in arch.abilities_for_tier(EnemyArchetype.TIER_BOSS):
			if not list.has(ab):
				list.append(ab)
	for ab in extra_abilities:
		if ab and not list.has(ab):
			list.append(ab)
	return list
