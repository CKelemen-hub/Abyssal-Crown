class_name Mana
extends Node
## A spendable energy pool that refills over time: mana, stamina, or stacks like
## Wind Charge (set regen to 0 and start_full to false).

signal changed(current: float, max_value: float)

@export var max_mana: float = 100.0
@export var regen_per_second: float = 6.0
@export var start_full: bool = true

var current: float = 0.0


func _ready() -> void:
	current = max_mana if start_full else 0.0
	changed.emit(current, max_mana)


func _physics_process(delta: float) -> void:
	if current < max_mana and regen_per_second > 0.0:
		current = minf(current + regen_per_second * delta, max_mana)
		changed.emit(current, max_mana)


func can_spend(amount: float) -> bool:
	return current >= amount


## Takes the amount if there is enough. Returns false (and takes nothing) otherwise.
func spend(amount: float) -> bool:
	if current < amount:
		return false
	current -= amount
	changed.emit(current, max_mana)
	return true


func gain(amount: float) -> void:
	if amount <= 0.0:
		return
	current = minf(current + amount, max_mana)
	changed.emit(current, max_mana)


## Raises or lowers the maximum (items, skill nodes). A higher max also fills the new space.
func adjust_max(delta: float) -> void:
	if is_zero_approx(delta):
		return
	max_mana = maxf(max_mana + delta, 0.0)
	current = clampf(current + maxf(delta, 0.0), 0.0, max_mana)
	changed.emit(current, max_mana)
