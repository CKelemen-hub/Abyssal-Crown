class_name Health
extends Node
## Hit points for anything that can be hurt: heroes, enemies, breakable props.
## Add it as a child node named "Health". Damage goes through Hits.deal().

signal damaged(info: DamageInfo)
signal healed(amount: float)
signal died(info: DamageInfo)
## Any change at all (damage, healing, paying health as a cost, revive).
signal changed(current: float, max_value: float)

@export var max_health: float = 100.0

var current: float = 0.0
var invulnerable: bool = false
var is_dead: bool = false


func _ready() -> void:
	current = max_health


## Applies a hit. Returns true if it did damage (false while invulnerable or dead).
func take_damage(info: DamageInfo) -> bool:
	if invulnerable or is_dead or info.amount <= 0.0:
		return false
	current = maxf(current - info.amount, 0.0)
	damaged.emit(info)
	changed.emit(current, max_health)
	if current <= 0.0:
		is_dead = true
		died.emit(info)
	return true


## Health per second. Set from the fighter's Stats. Cursed fighters get none.
var regen_per_second: float = 0.0


func _physics_process(delta: float) -> void:
	if regen_per_second > 0.0 and current < max_health:
		heal(regen_per_second * delta)


## Every kind of healing goes through here, so a curse blocks them all.
func heal(amount: float) -> void:
	if is_dead or amount <= 0.0:
		return
	var status := StatusEffects.of(get_parent())
	if status:
		amount *= status.heal_multiplier()
		if amount <= 0.0:
			return
	current = minf(current + amount, max_health)
	healed.emit(amount)
	changed.emit(current, max_health)


## Pays health as a cost (blood magic). Never takes the last point, so it can't kill.
func spend(amount: float) -> void:
	if is_dead or amount <= 0.0:
		return
	current = maxf(current - amount, minf(current, 1.0))
	changed.emit(current, max_health)


## Raises or lowers max health (items, skill nodes). A higher max also fills the
## new space; a lower max trims current health down to fit.
func adjust_max(delta: float) -> void:
	if is_zero_approx(delta):
		return
	max_health = maxf(max_health + delta, 1.0)
	if not is_dead:
		current = clampf(current + maxf(delta, 0.0), 0.0, max_health)
		if current <= 0.0:
			current = 1.0
	changed.emit(current, max_health)


func revive() -> void:
	is_dead = false
	current = max_health
	changed.emit(current, max_health)


static func of(node: Object) -> Health:
	if node == null or not is_instance_valid(node) or not node is Node:
		return null
	return (node as Node).get_node_or_null("Health") as Health
