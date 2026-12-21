class_name FrozenAlpsRoster
extends RefCounted
## Builds the Frozen Alps enemy archetypes and final boss from the Stitch R-3
## Frozen Alps sheets (art/reference/stitch/stitch_shadow_storm_dungeon_crawler_frozen_alps_enemies.png
## and stitch_shadow_storm_dungeon_crawler_matriarch_ability_vfx_concepts.png).
## 3 archetypes (Rimeclad Berserker, Frostfang Archer, Glacial Relic-Caller) x
## 3 tiers (T1 Normal, T2 Epic, T3 Mini-boss) + 1 final boss (Black-Ice Matriarch)
## inheriting all 3.

const GLACIAL_OBSIDIAN := Color("0b0e15")
const TRUE_ICE_CYAN := Color("5de6ff")
const FROST_GLOW := Color("00cbe6")
const ICE_SLATE := Color(0.14, 0.20, 0.28)

const BERSERKER_GLB := "res://assets/characters/alps_berserker/berserker.glb"
const ARCHER_GLB := "res://assets/characters/alps_archer/archer.glb"
const RELIC_CALLER_GLB := "res://assets/characters/alps_relic_caller/relic_caller.glb"
const FROST_GIANT_GLB := "res://assets/models/creatures/frost_giant.glb"
const MATRIARCH_GLB := "res://assets/characters/alps_matriarch/matriarch.glb"


static func _load_model(path: String) -> PackedScene:
	return load(path) as PackedScene if ResourceLoader.exists(path) else null


static func make_berserker() -> EnemyArchetype:
	var a := EnemyArchetype.new()
	a.id = &"alps_berserker"
	a.display_name = "Rimeclad Berserker"
	a.max_health = 100.0
	a.move_speed = 3.4
	a.preferred_range = 2.7
	a.attack_cooldown = 1.35
	a.body_radius = 0.55
	a.body_height = 2.15
	a.body_color = ICE_SLATE
	a.rim_color = TRUE_ICE_CYAN
	a.model_scene = _load_model(BERSERKER_GLB)
	a.basic_attack = _area_ability("Runic Greatsword Cleave", 13.0, 2.5, 0.48, 0.38, 1.35, TRUE_ICE_CYAN)
	a.skill_1 = _area_ability("Frost Whirlwind", 18.0, 3.2, 0.55, 0.45, 4.5, FROST_GLOW)
	a.skill_1.ailments = {Ailments.CHILL: 25.0}
	a.skill_2 = _area_ability("Seismic Frost Slam", 24.0, 3.8, 0.70, 0.50, 7.0, TRUE_ICE_CYAN)
	a.skill_2.ailments = {Ailments.CHILL: 35.0}
	return a


static func make_archer() -> EnemyArchetype:
	var a := EnemyArchetype.new()
	a.id = &"alps_archer"
	a.display_name = "Frostfang Archer"
	a.max_health = 60.0
	a.move_speed = 4.8
	a.preferred_range = 8.0
	a.attack_cooldown = 1.25
	a.body_radius = 0.40
	a.body_height = 1.85
	a.body_color = Color(0.12, 0.17, 0.24)
	a.rim_color = TRUE_ICE_CYAN
	a.model_scene = _load_model(ARCHER_GLB)
	a.basic_attack = _bolt_ability("True-Ice Arrow", 10.0, 20.0, 14.0, 0.35, 0.30, 1.25, TRUE_ICE_CYAN)
	a.basic_attack.ailments = {Ailments.CHILL: 12.0}
	a.skill_1 = _bolt_ability("Prism Ricochet Shot", 15.0, 22.0, 15.0, 0.50, 0.35, 4.2, FROST_GLOW)
	a.skill_1.ailments = {Ailments.CHILL: 20.0}
	a.skill_2 = _vortex_ability("Frost-Tether Vault", 2.6, 2.5, 4.0, 0.45, 0.35, 6.8, TRUE_ICE_CYAN)
	return a


static func make_relic_caller() -> EnemyArchetype:
	var a := EnemyArchetype.new()
	a.id = &"alps_relic_caller"
	a.display_name = "Glacial Relic-Caller"
	a.max_health = 55.0
	a.move_speed = 4.0
	a.preferred_range = 7.5
	a.attack_cooldown = 1.3
	a.body_radius = 0.40
	a.body_height = 1.92
	a.body_color = GLACIAL_OBSIDIAN
	a.rim_color = FROST_GLOW
	a.model_scene = _load_model(RELIC_CALLER_GLB)
	a.basic_attack = _bolt_ability("Frost-Orb Bolt", 9.0, 16.0, 13.5, 0.40, 0.35, 1.3, TRUE_ICE_CYAN)
	a.basic_attack.ailments = {Ailments.CHILL: 12.0}
	a.skill_1 = _bolt_ability("Censer Frost Beam", 16.0, 24.0, 16.0, 0.55, 0.40, 4.8, FROST_GLOW)
	a.skill_1.ailments = {Ailments.CHILL: 25.0}
	a.skill_2 = _vortex_ability("Runic Frost Ward", 3.2, 2.8, 4.5, 0.60, 0.40, 7.2, TRUE_ICE_CYAN)
	a.skill_2.ailments = {Ailments.CHILL: 20.0}
	return a


static func make_frost_giant() -> EnemyArchetype:
	var a := EnemyArchetype.new()
	a.id = &"alps_frost_giant"
	a.display_name = "Glacial Colossus"
	a.max_health = 180.0
	a.move_speed = 2.6
	a.preferred_range = 3.4
	a.attack_cooldown = 1.65
	a.body_radius = 0.85
	a.body_height = 3.4
	a.body_color = ICE_SLATE
	a.rim_color = TRUE_ICE_CYAN
	a.model_scene = _load_model(FROST_GIANT_GLB)
	a.basic_attack = _area_ability("Glacial Smash", 22.0, 3.4, 0.65, 0.50, 1.65, TRUE_ICE_CYAN)
	a.basic_attack.ailments = {Ailments.CHILL: 20.0}
	a.skill_1 = _area_ability("Permafrost Quake", 30.0, 4.6, 0.85, 0.60, 5.5, FROST_GLOW)
	a.skill_1.ailments = {Ailments.CHILL: 40.0}
	a.skill_2 = _vortex_ability("Blizzard Vortex", 4.0, 3.2, 6.0, 0.70, 0.50, 8.0, TRUE_ICE_CYAN)
	a.skill_2.ailments = {Ailments.CHILL: 15.0}
	return a


## Black-Ice Matriarch: Frozen Alps final boss inheriting all 3 archetypes
## (3 basic attacks + 6 skills = 9 moves).
static func make_black_ice_matriarch() -> BossData:
	var b := BossData.new()
	b.id = &"black_ice_matriarch"
	b.display_name = "Black-Ice Matriarch"
	b.title = "Sovereign of the Frozen Alps"
	b.max_health = 520.0
	b.move_speed = 4.6
	b.preferred_range = 3.6
	b.attack_cooldown = 0.92
	b.body_radius = 0.62
	b.body_height = 2.45
	b.body_color = GLACIAL_OBSIDIAN
	b.rim_color = TRUE_ICE_CYAN
	b.model_scene = _load_model(MATRIARCH_GLB)
	b.archetypes = [make_berserker(), make_archer(), make_relic_caller()]
	# Carries an Ultimate Cleanse: it breaks out of freezes and piled-up ailments.
	b.ultimate_cleanse = true
	return b


static func _area_ability(ab_name: String, dmg: float, radius: float, cast_t: float, rec: float, cd: float, col: Color) -> AbilityData:
	var fx := AreaEffect.new()
	fx.damage = dmg
	fx.radius = radius
	fx.knockback = 4.2
	fx.forward_offset = radius * 0.45
	var ab := AbilityData.new()
	ab.display_name = ab_name
	ab.cast_time = cast_t
	ab.recovery = rec
	ab.cooldown = cd
	ab.color = col
	ab.effects = [fx]
	return ab


static func _bolt_ability(ab_name: String, dmg: float, speed: float, max_range: float, cast_t: float, rec: float, cd: float, col: Color) -> AbilityData:
	var fx := ProjectileEffect.new()
	fx.damage = dmg
	fx.speed = speed
	fx.max_range = max_range
	fx.radius = 0.42
	fx.knockback = 2.5
	var ab := AbilityData.new()
	ab.display_name = ab_name
	ab.cast_time = cast_t
	ab.recovery = rec
	ab.cooldown = cd
	ab.color = col
	ab.effects = [fx]
	return ab


static func _vortex_ability(ab_name: String, radius: float, duration: float, tick_dmg: float, cast_t: float, rec: float, cd: float, col: Color) -> AbilityData:
	var fx := VortexEffect.new()
	fx.radius = radius
	fx.duration = duration
	fx.tick_interval = 0.35
	fx.tick_damage = tick_dmg
	fx.forward_offset = 1.6
	var ab := AbilityData.new()
	ab.display_name = ab_name
	ab.cast_time = cast_t
	ab.recovery = rec
	ab.cooldown = cd
	ab.color = col
	ab.effects = [fx]
	return ab
