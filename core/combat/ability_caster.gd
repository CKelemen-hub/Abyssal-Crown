class_name AbilityCaster
extends Node
## Uses AbilityData abilities for whoever owns it, hero or enemy: cooldowns,
## costs (mana, health, charges) and running the effects. Must be a child of a Node3D.

## Emitted when an ability's effects hit something.
signal hits_landed(ability: AbilityData, count: int)

var abilities: Array[AbilityData] = []
## Optional pools. Leave null to ignore that kind of cost.
var mana: Mana
var health: Health
var charges: Mana
var target_mask: int = PhysicsLayers.ENEMY
## Extra damage all of the owner's abilities deal to marked targets (0.15 = +15%).
var bonus_vs_marked: float = 0.0

var _cooldowns := {}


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


## Why the ability can't be paid for right now ("" if it can).
func missing_cost(slot: int) -> String:
	if not _has(slot):
		return "No ability"
	var ability := abilities[slot]
	if mana and ability.mana_cost > 0.0 and not mana.can_spend(ability.mana_cost):
		return "Not enough mana"
	if health and ability.health_cost_fraction > 0.0 and health.current <= 1.0:
		return "Not enough health"
	return ""


## Uses the ability in `slot` from `center` toward `direction`. Effect nodes are added
## to `effects_parent`. Returns false (and does nothing) if on cooldown or unaffordable.
func release(slot: int, center: Vector3, direction: Vector3, effects_parent: Node) -> bool:
	if not is_ready(slot) or not can_afford(slot):
		return false
	var ability := abilities[slot]
	if mana and ability.mana_cost > 0.0:
		mana.spend(ability.mana_cost)
	if health and ability.health_cost_fraction > 0.0:
		health.spend(health.current * ability.health_cost_fraction)
	var stacks := 0
	if charges and ability.consumes_charges:
		stacks = int(charges.current)
		charges.spend(float(stacks))
	_cooldowns[slot] = ability.cooldown

	var ctx := make_context(center, direction, effects_parent, ability.color)
	ctx.size_scale = 1.0 + stacks * ability.size_per_charge
	ctx.damage_scale = 1.0 + stacks * ability.damage_per_charge
	ctx.on_hits = _on_hits.bind(ability)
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
	return ctx


func _has(slot: int) -> bool:
	return slot >= 0 and slot < abilities.size()


func _on_hits(count: int, ability: AbilityData) -> void:
	hits_landed.emit(ability, count)
