class_name EnemyArchetype
extends Resource
## Reusable enemy archetype data (core/enemies). Every archetype defines one
## basic attack and two skills. Tiers inherit from the tier below:
##   Tier 1 (Normal): basic_attack
##   Tier 2 (Epic):   basic_attack + skill_1
##   Tier 3 (Boss):   basic_attack + skill_1 + skill_2
## A map's final boss (BossData) combines all archetypes of that map.

const TIER_NORMAL := 1
const TIER_EPIC := 2
const TIER_BOSS := 3

@export var id: StringName = &""
@export var display_name: String = "Enemy"

@export_group("Stats")
@export var max_health: float = 50.0
@export var move_speed: float = 4.0
@export var aggro_range: float = 16.0
@export var preferred_range: float = 2.4
@export var attack_cooldown: float = 1.2

@export_group("Tier Scaling")
@export var tier2_health_mult: float = 1.8
@export var tier3_health_mult: float = 3.2
@export var tier2_scale: float = 1.18
@export var tier3_scale: float = 1.42

@export_group("Kit")
@export var basic_attack: AbilityData
@export var skill_1: AbilityData
@export var skill_2: AbilityData

@export_group("Look")
## Optional real 3D model (.glb / .tscn). Null uses the grey-box capsule stand-in.
@export var model_scene: PackedScene
@export var model_yaw_degrees: float = 180.0
@export var body_radius: float = 0.42
@export var body_height: float = 1.85
@export var body_color: Color = Color(0.24, 0.28, 0.32)
@export var rim_color: Color = Color(0.35, 0.85, 0.78)


## The abilities available at `tier` (1 = Normal, 2 = Epic, 3 = Mini-boss).
func abilities_for_tier(tier: int) -> Array[AbilityData]:
	var list: Array[AbilityData] = []
	if basic_attack:
		list.append(basic_attack)
	if tier >= TIER_EPIC and skill_1:
		list.append(skill_1)
	if tier >= TIER_BOSS and skill_2:
		list.append(skill_2)
	return list


func health_for_tier(tier: int) -> float:
	match tier:
		TIER_EPIC:
			return max_health * tier2_health_mult
		TIER_BOSS:
			return max_health * tier3_health_mult
		_:
			return max_health


func scale_for_tier(tier: int) -> float:
	match tier:
		TIER_EPIC:
			return tier2_scale
		TIER_BOSS:
			return tier3_scale
		_:
			return 1.0


static func tier_label(tier: int) -> String:
	match tier:
		TIER_EPIC:
			return "Epic"
		TIER_BOSS:
			return "Boss"
		_:
			return "Normal"
