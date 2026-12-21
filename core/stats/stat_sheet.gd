class_name StatSheet
extends Node
## The stat changes on one fighter, grouped by where they came from ("item:ring_x",
## "skill:fast_hands", "potion:haste"). Add as a child node named "Stats".
## Ask for a final number with value(stat, base). Removing a source takes all its
## changes away, so unequipping an item or refunding a skill node is one call.
## Skill trees: call add_source("skill:<id>", modifiers); tune the numbers in data later.

signal changed

## source id -> Array[StatModifier]
var _sources := {}
## source id -> seconds left (timed sources, like potions)
var _timers := {}


static func of(node: Object) -> StatSheet:
	if node == null or not is_instance_valid(node) or not node is Node:
		return null
	return (node as Node).get_node_or_null("Stats") as StatSheet


func _physics_process(delta: float) -> void:
	if _timers.is_empty():
		return
	var expired := []
	for id in _timers:
		_timers[id] -= delta
		if _timers[id] <= 0.0:
			expired.append(id)
	for id in expired:
		remove_source(id)


## Sets (replaces) every modifier from `source`. `duration` > 0 makes it temporary.
func add_source(source: StringName, modifiers: Array, duration: float = 0.0) -> void:
	_sources[source] = modifiers.duplicate()
	if duration > 0.0:
		_timers[source] = duration
	else:
		_timers.erase(source)
	changed.emit()


func remove_source(source: StringName) -> void:
	var had := _sources.erase(source)
	_timers.erase(source)
	if had:
		changed.emit()


func has_source(source: StringName) -> bool:
	return _sources.has(source)


func time_left(source: StringName) -> float:
	return float(_timers.get(source, 0.0))


## Source ids, for listing active effects.
func sources() -> Array:
	return _sources.keys()


## Final value: (base + flat) * (1 + percent). Resistances are capped.
func value(stat: StringName, base: float = 0.0) -> float:
	var flat := 0.0
	var pct := 0.0
	for source in _sources:
		for m in _sources[source]:
			var mod := m as StatModifier
			if mod == null or mod.stat != stat:
				continue
			if mod.op == StatModifier.Op.ADD:
				flat += mod.value
			else:
				pct += mod.value
	var result := (base + flat) * maxf(1.0 + pct, 0.0)
	if String(stat).ends_with("_resist"):
		result = clampf(result, 0.0, Stat.MAX_RESIST)
	return result


## Same as value(), for a stat that is a multiplier (base 1.0).
func multiplier(stat: StringName) -> float:
	return value(stat, 1.0)
