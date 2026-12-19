class_name Hits
## The one place damage is dealt, so shared rules apply to every attack:
## bonus damage against marked targets, and lifesteal for the attacker.
## Attackers that declare a `damage_dealt(target: Node, info: DamageInfo)` signal
## are told about every hit they land (used to fill an ultimate gauge).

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
	if not health.take_damage(info):
		return false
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
