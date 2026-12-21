class_name TrophyEntry
extends RefCounted
## Record of a slain T2 Epic monster or Boss whose life force was absorbed.
## Stored in the player's Trophy Roster and equippable as a Blood Summon.

var id: StringName = &""
var display_name: String = "Trophy"
var tier: int = EnemyArchetype.TIER_EPIC
var is_final_boss: bool = false
var archetype: EnemyArchetype
var boss: BossData
var body_look: BodyLook
var max_health: float = 120.0
var move_speed: float = 5.5
var attack_damage: float = 18.0
var attack_reach: float = 2.4


## Builds a TrophyEntry from a slain Enemy if it is T2 Epic or a Boss (returns null for T1 Normal or SummonedAlly).
static func from_enemy(enemy: Enemy) -> TrophyEntry:
	if enemy == null or enemy is SummonedAlly:
		return null
	if enemy.boss == null and enemy.tier < EnemyArchetype.TIER_EPIC:
		return null

	var entry := TrophyEntry.new()
	entry.body_look = enemy.body_look if enemy.body_look != null else BodyLook.from_body(enemy)
	if enemy.boss != null:
		entry.is_final_boss = true
		entry.tier = EnemyArchetype.TIER_BOSS
		entry.boss = enemy.boss
		entry.id = enemy.boss.id if not enemy.boss.id.is_empty() else StringName(enemy.display_name.to_snake_case())
		entry.display_name = enemy.boss.display_name
		entry.max_health = enemy.boss.max_health * 0.75
		entry.move_speed = maxf(enemy.boss.move_speed, 5.8)
		entry.attack_damage = 28.0
		entry.attack_reach = maxf(enemy.boss.preferred_range, 2.8)
	else:
		entry.is_final_boss = false
		entry.tier = enemy.tier
		entry.archetype = enemy.archetype
		var base_id := str(enemy.archetype.id) if (enemy.archetype and not enemy.archetype.id.is_empty()) else enemy.display_name.to_snake_case()
		var suffix := "boss" if enemy.tier >= EnemyArchetype.TIER_BOSS else "epic"
		entry.id = StringName("%s_%s" % [base_id, suffix])
		entry.display_name = enemy.display_name
		if enemy.archetype != null:
			entry.max_health = enemy.archetype.health_for_tier(enemy.tier)
			entry.move_speed = maxf(enemy.archetype.move_speed * 1.25, 5.5)
			entry.attack_reach = maxf(enemy.archetype.preferred_range, 2.2)
		entry.attack_damage = 22.0 if enemy.tier >= EnemyArchetype.TIER_BOSS else 15.0
	return entry


func tier_badge() -> String:
	if is_final_boss:
		return "FINAL BOSS"
	if tier >= EnemyArchetype.TIER_BOSS:
		return "T3 BOSS"
	return "T2 EPIC"


## Builds a SummonData tailored to this trophy so SummonedAlly spawns its real
## 3D model, scale, and stats dressed as a crimson-shadow blood summon.
func make_summon_data() -> SummonData:
	var sd := SummonData.new()
	sd.display_name = display_name
	sd.max_health = max_health
	sd.move_speed = move_speed
	sd.search_radius = 16.0
	sd.follow_distance = 3.0
	sd.attack_name = "%s Strike" % display_name
	sd.attack_damage = attack_damage
	sd.attack_reach = attack_reach
	sd.attack_radius = 1.8 if (is_final_boss or tier >= EnemyArchetype.TIER_BOSS) else 1.35
	sd.attack_knockback = 4.5 if (is_final_boss or tier >= EnemyArchetype.TIER_BOSS) else 3.0
	sd.attack_windup = 0.28
	sd.attack_recovery = 0.30
	sd.attack_cooldown = 0.85
	sd.lunge_distance = 0.65
	if body_look != null:
		sd.model_scene = body_look.model_scene
		sd.body_height = body_look.scaled_height()
		sd.body_radius = body_look.scaled_radius()
	# Dark shadow silhouette edged in crimson-violet blood aura
	sd.ink_color = Color(0.035, 0.015, 0.055, 1.0)
	sd.rim_color = Color(0.92, 0.16, 0.36, 1.0) if (is_final_boss or tier >= EnemyArchetype.TIER_BOSS) else Color(0.68, 0.22, 0.96, 1.0)
	sd.eye_color = Color(1.0, 0.28, 0.42, 1.0)
	sd.attack_color = Color(0.92, 0.16, 0.36, 1.0)
	return sd
