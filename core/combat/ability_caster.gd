class_name AbilityCaster
extends Node
## Uses AbilityData abilities for whoever owns it, hero or enemy: cooldowns,
## costs (mana, health, charges, ultimate gauge) and running the effects.
## Must be a child of a Node3D.

## Emitted when an ability's effects hit something.
signal hits_landed(ability: AbilityData, count: int)
## An effect took over the owner's movement (true) or gave it back (false), for
## example a chain dash or a leap. The owner should stop steering while held.
signal hold_changed(held: bool)

var abilities: Array[AbilityData] = []
## Optional pools. Leave null to ignore that kind of cost.
var mana: Mana
var health: Health
var charges: Mana
## Ultimate gauge. Abilities with a gauge_cost can't be used without it.
var gauge: Mana
## Optional stats: item and skill cost reductions (Stat.MANA_COST, Stat.HEALTH_COST).
var stats: StatSheet
var target_mask: int = PhysicsLayers.ENEMY
## Extra damage all of the owner's abilities deal to marked targets (0.15 = +15%).
var bonus_vs_marked: float = 0.0
## Draws effect visuals for effects that name one (see AbilityContext.vfx).
var vfx_handler: Callable

var _cooldowns := {}
var _holds := 0


func _physics_process(delta: float) -> void:
	for slot in _cooldowns.keys():
		_cooldowns[slot] = maxf(_cooldowns[slot] - delta, 0.0)


func cooldown_left(slot: int) -> float:
	return _cooldowns.get(slot, 0.0)


## 1 just after using it, 0 when ready again.
func cooldown_ratio(slot: int) -> float:
	if not _has(slot) or abilities[slot].cooldown <= 0.0:
		return 0.0
	return clampf(cooldown_left(slot) / abilities[slot].cooldown, 0.0, 1.0)


func is_ready(slot: int) -> bool:
	return _has(slot) and cooldown_left(slot) <= 0.0


func can_afford(slot: int) -> bool:
	return _has(slot) and missing_cost(slot).is_empty()


## True while an effect is moving the owner (see hold_changed).
func is_held() -> bool:
	return _holds > 0


## Why the ability can't be paid for right now ("" if it can).
func missing_cost(slot: int) -> String:
	if not _has(slot):
		return "No ability"
	var ability := abilities[slot]
	if mana and ability.mana_cost > 0.0 and not mana.can_spend(mana_cost_of(ability)):
		return "Not enough mana"
	if health and ability.min_health_fraction_to_cast > 0.0 and health.current < health.max_health * ability.min_health_fraction_to_cast:
		return "Health below %d%%" % roundi(ability.min_health_fraction_to_cast * 100.0)
	if health and (ability.health_cost_fraction > 0.0 or ability.health_cost_max_fraction > 0.0) and health.current <= 1.0:
		return "Not enough health"
	if ability.gauge_cost > 0.0 and (gauge == null or not gauge.can_spend(ability.gauge_cost)):
		return "Ultimate not ready"
	return ""


## Why the ability can't go off right now from `center` toward `direction` ("" if it
## can): first its cost, then anything its effects need, such as a target in range.
## Call from physics processing.
func blocked_reason(slot: int, center: Vector3, direction: Vector3, effects_parent: Node) -> String:
	var missing := missing_cost(slot)
	if not missing.is_empty():
		return missing
	return _effects_check(abilities[slot], make_context(center, direction, effects_parent, abilities[slot].color))


## Uses the ability in `slot` from `center` toward `direction`. Effect nodes are added
## to `effects_parent`. Returns false (and does nothing) if on cooldown, unaffordable,
## or an effect can't go off (blocked_reason() says why).
func release(slot: int, center: Vector3, direction: Vector3, effects_parent: Node, charge_ratio: float = 0.0) -> bool:
	if not is_ready(slot) or not can_afford(slot):
		return false
	var ability := abilities[slot]
	var ctx := make_context(center, direction, effects_parent, ability.color)
	if not _effects_check(ability, ctx).is_empty():
		return false
	var cr := clampf(charge_ratio, 0.0, 1.0)
	var paid := _pay(slot, ability, cr)
	var stacks: int = paid["stacks"]
	var hp_spent: float = paid["hp_spent"]
	ctx.charge_ratio = cr
	ctx.size_scale = (1.0 + stacks * ability.size_per_charge) * (1.0 + cr * ability.charge_size_bonus)
	ctx.damage_scale = (1.0 + stacks * ability.damage_per_charge) * (1.0 + cr * ability.charge_damage_bonus)
	ctx.fills_gauge = ability.gauge_cost <= 0.0
	ctx.ailments = ability.ailments
	var refund_box := [0.0]
	if ability.refund_health_on_hit and hp_spent > 0.0:
		var bonus := lerpf(ability.hit_heal_bonus_min, ability.hit_heal_bonus_max, cr)
		refund_box[0] = hp_spent * (1.0 + bonus)
	ctx.on_hits = _on_hits.bind(ability, refund_box)
	for effect in ability.effects:
		if effect:
			effect.apply(ctx)
	return true


## A context for effects that don't come from an ability slot (e.g. a dash's effect).
func make_context(center: Vector3, direction: Vector3, effects_parent: Node, color: Color) -> AbilityContext:
	var ctx := AbilityContext.new()
	ctx.caster = get_parent() as Node3D
	ctx.center = center
	ctx.direction = Vector3(direction.x, 0.0, direction.z).normalized()
	ctx.target_mask = target_mask
	ctx.effects_parent = effects_parent
	ctx.color = color
	ctx.bonus_vs_marked = bonus_vs_marked
	ctx.on_hold = _on_hold
	ctx.vfx = vfx_handler
	return ctx


## Mana an ability really costs after the owner's cost stats.
func mana_cost_of(ability: AbilityData) -> float:
	return ability.mana_cost * (stats.multiplier(Stat.MANA_COST) if stats else 1.0)


func _health_cost_mult() -> float:
	return stats.multiplier(Stat.HEALTH_COST) if stats else 1.0


func _has(slot: int) -> bool:
	return slot >= 0 and slot < abilities.size()


## Takes every cost and starts the cooldown. Returns {"stacks": int, "hp_spent": float}.
func _pay(slot: int, ability: AbilityData, charge_ratio: float = 0.0) -> Dictionary:
	if mana and ability.mana_cost > 0.0:
		mana.spend(mana_cost_of(ability))
	var hp_spent := 0.0
	if health and (ability.health_cost_fraction > 0.0 or ability.health_cost_max_fraction > 0.0):
		var cost_frac := ability.health_cost_fraction
		if ability.health_cost_max_fraction > ability.health_cost_fraction:
			cost_frac = lerpf(ability.health_cost_fraction, ability.health_cost_max_fraction, charge_ratio) * _health_cost_mult()
			hp_spent = minf(health.max_health * cost_frac, maxf(health.current - 1.0, 0.0))
		else:
			cost_frac *= _health_cost_mult()
			hp_spent = minf(health.current * cost_frac, maxf(health.current - 1.0, 0.0))
		if hp_spent > 0.0:
			health.spend(hp_spent)
	if gauge and ability.gauge_cost > 0.0:
		gauge.spend(ability.gauge_cost)
	var stacks := 0
	if charges and ability.consumes_charges:
		stacks = int(charges.current)
		charges.spend(float(stacks))
	_cooldowns[slot] = ability.cooldown
	return {"stacks": stacks, "hp_spent": hp_spent}


func _effects_check(ability: AbilityData, ctx: AbilityContext) -> String:
	for effect in ability.effects:
		if effect:
			var reason := effect.check(ctx)
			if not reason.is_empty():
				return reason
	return ""


func _on_hits(count: int, ability: AbilityData, refund_box: Array = [0.0]) -> void:
	if count > 0 and health != null and refund_box.size() > 0 and float(refund_box[0]) > 0.0:
		health.heal(float(refund_box[0]))
		refund_box[0] = 0.0
	hits_landed.emit(ability, count)


func _on_hold(held: bool) -> void:
	var was_held := _holds > 0
	_holds = maxi(_holds + (1 if held else -1), 0)
	if (_holds > 0) != was_held:
		hold_changed.emit(_holds > 0)
