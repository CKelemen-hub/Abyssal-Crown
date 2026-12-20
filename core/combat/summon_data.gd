class_name SummonData
extends Resource
## One kind of summoned ally (used by SummonEffect): how it moves, how it hits,
## and how it looks. A raised shade copies the fallen body's model and only takes
## its stats and colours from here; other summons use the look below too.

enum Shape { UPRIGHT, FOUR_LEGGED }

@export var display_name: String = "Summon"

@export_group("Stats")
## Summons can't be hit (no collision layer), but the enemy framework they run on
## needs a health pool.
@export var max_health: float = 60.0
@export var move_speed: float = 6.5
## Goes for the nearest living enemy within this many metres of itself.
@export var search_radius: float = 12.0
## With nothing to fight it stays within this distance of its summoner.
@export var follow_distance: float = 2.5

@export_group("Attack")
@export var attack_name: String = "Strike"
@export var attack_damage: float = 8.0
## Distance it closes to before attacking.
@export var attack_reach: float = 1.6
## Radius of the hit circle, centred `attack_reach` x 0.6 in front of it.
@export var attack_radius: float = 1.0
@export var attack_knockback: float = 2.0
@export var attack_windup: float = 0.25
@export var attack_recovery: float = 0.3
## Time between attacks.
@export var attack_cooldown: float = 0.9
## Small step forward on each attack, for weight.
@export var lunge_distance: float = 0.4

@export_group("Look")
## Model for summons that don't copy a fallen body. Null builds a grey-box `shape`.
@export var model_scene: PackedScene
@export var model_yaw_degrees: float = 180.0
@export var shape: Shape = Shape.UPRIGHT
## Grey-box size: standing height (shoulder height when four-legged) and radius.
@export var body_height: float = 1.8
@export var body_radius: float = 0.4
## The silhouette, its rim light and the glowing eyes.
@export var ink_color: Color = Color(0.03, 0.035, 0.06)
@export var rim_color: Color = Color(0.31, 0.86, 0.78)
@export var eye_color: Color = Color(0.31, 0.86, 0.78)
## Colour of its hit flash.
@export var attack_color: Color = Color(0.31, 0.86, 0.78)


## Its basic attack as an ability: a small hit circle in front of it.
func make_attack() -> AbilityData:
	var hit := AreaEffect.new()
	hit.damage = attack_damage
	hit.radius = attack_radius
	hit.knockback = attack_knockback
	hit.forward_offset = attack_reach * 0.6
	hit.ring_visual = false
	hit.flash_size = 0.45
	var ability := AbilityData.new()
	ability.display_name = attack_name
	ability.cooldown = 0.0
	ability.cast_time = attack_windup
	ability.recovery = attack_recovery
	ability.color = attack_color
	ability.effects = [hit]
	return ability


## The look for summons that don't copy a fallen body.
func make_look() -> BodyLook:
	var look := BodyLook.new()
	look.model_scene = model_scene
	look.model_yaw_degrees = model_yaw_degrees
	look.height = body_height
	look.radius = body_radius
	look.quadruped = shape == Shape.FOUR_LEGGED
	return look
