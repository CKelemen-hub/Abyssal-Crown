class_name HollowAbyssRoster
extends RefCounted
## Builds the Hollow Abyss enemy archetypes and final boss (grey-box stand-ins
## using the core/enemies framework, following docs/game-design.md).
## 3 archetypes (juggernaut, revenant, wraith) x 3 tiers (T1 Normal, T2 Epic,
## T3 Mini-boss) + 1 final boss (The Hollow Sovereign) inheriting all 3.

const ABYSS_STONE := Color(0.18, 0.22, 0.25)
const ABYSS_TEAL := Color(0.22, 0.92, 0.78)
const ABYSS_VIOLET := Color(0.58, 0.32, 0.95)
const ABYSS_MIASMA := Color(0.18, 0.85, 0.58)
const JUGGERNAUT_GLB := "res://assets/characters/abyss_juggernaut/juggernaut.glb"
const REVENANT_GLB := "res://assets/characters/abyss_revenant/revenant.glb"
const WRAITH_GLB := "res://assets/characters/abyss_wraith/wraith.glb"
const SOVEREIGN_GLB := "res://assets/characters/sovereign/sovereign.glb"


static func _load_model(path: String) -> PackedScene:
	return load(path) as PackedScene if ResourceLoader.exists(path) else null


static func make_juggernaut() -> EnemyArchetype:
	var a := EnemyArchetype.new()
	a.id = &"abyss_juggernaut"
	a.display_name = "Abyss Juggernaut"
	a.max_health = 90.0
	a.move_speed = 3.2
	a.preferred_range = 2.6
	a.attack_cooldown = 1.4
	a.body_radius = 0.55
	a.body_height = 2.1
	a.body_color = ABYSS_STONE
	a.rim_color = ABYSS_TEAL
	a.model_scene = _load_model(JUGGERNAUT_GLB)
	a.basic_attack = _area_ability("Heavy Slam", 12.0, 2.4, 0.5, 0.4, 1.4, ABYSS_TEAL)
	a.skill_1 = _area_ability("Abyssal Quake", 18.0, 3.6, 0.65, 0.5, 4.5, ABYSS_MIASMA)
	a.skill_1.ailments = {Ailments.BURN: 25.0}
	a.skill_2 = _vortex_ability("Gravity Crush", 3.8, 2.2, 5.0, 0.7, 0.5, 7.5, ABYSS_VIOLET)
	return a


static func make_revenant() -> EnemyArchetype:
	var a := EnemyArchetype.new()
	a.id = &"abyss_revenant"
	a.display_name = "Abyss Revenant"
	a.max_health = 65.0
	a.move_speed = 4.6
	a.preferred_range = 2.3
	a.attack_cooldown = 1.1
	a.body_radius = 0.42
	a.body_height = 1.85
	a.body_color = Color(0.14, 0.18, 0.24)
	a.rim_color = ABYSS_VIOLET
	a.model_scene = _load_model(REVENANT_GLB)
	a.basic_attack = _area_ability("Spectral Slash", 10.0, 2.2, 0.35, 0.3, 1.1, ABYSS_TEAL)
	a.basic_attack.ailments = {Ailments.BLEED: 12.0}
	a.skill_1 = _bolt_ability("Rift Wave", 14.0, 18.0, 10.0, 0.45, 0.35, 4.0, ABYSS_VIOLET)
	a.skill_2 = _area_ability("Soul Cleave", 20.0, 3.2, 0.55, 0.4, 6.5, ABYSS_MIASMA)
	a.skill_2.ailments = {Ailments.BLEED: 25.0}
	return a


static func make_wraith() -> EnemyArchetype:
	var a := EnemyArchetype.new()
	a.id = &"abyss_wraith"
	a.display_name = "Abyss Wraith"
	a.max_health = 45.0
	a.move_speed = 4.2
	a.preferred_range = 7.5
	a.attack_cooldown = 1.3
	a.body_radius = 0.38
	a.body_height = 1.75
	a.body_color = Color(0.12, 0.16, 0.22)
	a.rim_color = ABYSS_MIASMA
	a.model_scene = _load_model(WRAITH_GLB)
	a.basic_attack = _bolt_ability("Miasma Bolt", 9.0, 16.0, 13.0, 0.4, 0.35, 1.3, ABYSS_MIASMA)
	a.basic_attack.ailments = {Ailments.CURSE: 14.0}
	a.skill_1 = _bolt_ability("Soul Lance", 15.0, 22.0, 15.0, 0.55, 0.4, 4.5, ABYSS_TEAL)
	a.skill_1.ailments = {Ailments.CURSE: 22.0}
	a.skill_2 = _vortex_ability("Miasma Pool", 3.0, 2.5, 4.0, 0.6, 0.4, 7.0, ABYSS_MIASMA)
	a.skill_2.ailments = {Ailments.CURSE: 30.0}
	return a


## The Hollow Sovereign: final boss inheriting all 3 Hollow Abyss archetypes
## (3 basic attacks + 6 skills = 9 moves).
static func make_hollow_sovereign() -> BossData:
	var b := BossData.new()
	b.id = &"hollow_sovereign"
	b.display_name = "The Hollow Sovereign"
	b.title = "Ruler of the Hollow Abyss"
	b.max_health = 450.0
	b.move_speed = 4.5
	b.preferred_range = 3.4
	b.attack_cooldown = 0.95
	b.body_color = Color(0.12, 0.16, 0.2)
	b.rim_color = ABYSS_MIASMA
	b.model_scene = _load_model(SOVEREIGN_GLB)
	b.archetypes = [make_juggernaut(), make_revenant(), make_wraith()]
	# Carries an Ultimate Cleanse: it shakes off freezes and piled-up ailments.
	b.ultimate_cleanse = true
	return b


static func _area_ability(ab_name: String, dmg: float, radius: float, cast_t: float, rec: float, cd: float, col: Color) -> AbilityData:
	var fx := AreaEffect.new()
	fx.damage = dmg
	fx.radius = radius
	fx.knockback = 4.0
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
	fx.radius = 0.4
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
