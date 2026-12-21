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
	var attacker_stats := StatSheet.of(info.source)
	if not info.is_ailment_tick:
		if attacker_stats:
			info.amount *= attacker_stats.multiplier(Stat.DAMAGE)
		# Bleeding targets take more from every hit (1.0x, 1.2x, 1.4x, 1.8x, 2.0x).
		var victim_status := StatusEffects.of(target)
		if victim_status:
			info.amount *= victim_status.damage_taken_multiplier()
	# Bodies clear their collision layer as they die, so remember it first.
	var layer := (target as CollisionObject3D).collision_layer if target is CollisionObject3D else 0
	if not health.take_damage(info):
		return false
	if health.is_dead:
		FallenLog.note(target, layer)
	else:
		_apply_buildup(target, info, attacker_stats)
	var steal := 0.0
	var attacker_status := StatusEffects.of(info.source)
	if attacker_status:
		steal += attacker_status.lifesteal()
	if attacker_stats:
		steal += attacker_stats.value(Stat.LIFESTEAL, 0.0)
	if steal > 0.0 and not info.is_ailment_tick:
		var attacker_health := Health.of(info.source)
		if attacker_health:
			attacker_health.heal(info.amount * steal)
	_tell_attacker(target, info)
	return true


## Adds the ailment buildup a hit carries to a target that survived it.
static func _apply_buildup(target: Node, info: DamageInfo, attacker_stats: StatSheet) -> void:
	if info.ailments.is_empty() or info.is_ailment_tick:
		return
	var target_status := StatusEffects.of(target)
	if target_status == null:
		return
	var power := attacker_stats.multiplier(Stat.BUILDUP_POWER) if attacker_stats else 1.0
	for kind in info.ailments:
		target_status.add_buildup(kind, float(info.ailments[kind]) * power)


## Knockback speed that slides a body about `distance` metres before it stops.
static func slide_speed(distance: float) -> float:
	return sqrt(2.0 * KNOCKBACK_DECEL * maxf(distance, 0.0))


static func _tell_attacker(target: Node, info: DamageInfo) -> void:
	var source := info.source
	if source and is_instance_valid(source) and source.has_signal(&"damage_dealt"):
		source.emit_signal(&"damage_dealt", target, info)
