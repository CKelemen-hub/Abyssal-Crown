class_name Hits
## The one place damage is dealt, so shared rules apply to every attack:
## bonus damage against marked targets, and lifesteal for the attacker.
## Attackers that declare a `damage_dealt(target: Node, info: DamageInfo)` signal
## are told about every hit they land (used to fill an ultimate gauge).
## Killing blows are noted in FallenLog (where and what fell, for summons).

## How quickly knocked-back bodies slow down (metres per second, per second).
const KNOCKBACK_DECEL := 30.0


static func deal(target: Node, info: DamageInfo) -> bool:
	var health := Health.of(target)
	if health == null:
		return false
	if info.bonus_vs_marked > 0.0:
		var target_status := StatusEffects.of(target)
		if target_status and target_status.is_marked():
			info.amount *= 1.0 + info.bonus_vs_marked
	# Bodies clear their collision layer as they die, so remember it first.
	var layer := (target as CollisionObject3D).collision_layer if target is CollisionObject3D else 0
	if not health.take_damage(info):
		return false
	if health.is_dead:
		FallenLog.note(target, layer)
	var attacker_status := StatusEffects.of(info.source)
	if attacker_status and attacker_status.lifesteal() > 0.0:
		var attacker_health := Health.of(info.source)
		if attacker_health:
			attacker_health.heal(info.amount * attacker_status.lifesteal())
	_tell_attacker(target, info)
	return true


## Knockback speed that slides a body about `distance` metres before it stops.
static func slide_speed(distance: float) -> float:
	return sqrt(2.0 * KNOCKBACK_DECEL * maxf(distance, 0.0))


static func _tell_attacker(target: Node, info: DamageInfo) -> void:
	var source := info.source
	if source and is_instance_valid(source) and source.has_signal(&"damage_dealt"):
		source.emit_signal(&"damage_dealt", target, info)
