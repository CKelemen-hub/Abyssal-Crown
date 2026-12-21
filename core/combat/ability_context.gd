class_name AbilityContext
extends RefCounted
## Everything an effect needs to know when an ability (or dash) goes off.

var caster: Node3D
## Chest-height point at the caster when it went off.
var center: Vector3
## Flat aim direction.
var direction: Vector3 = Vector3.FORWARD
var target_mask: int = PhysicsLayers.ENEMY
## Where effect nodes (bolts, vortexes, flashes) are added. Must be a Node3D.
var effects_parent: Node
var color: Color = Color.WHITE
## Bigger than 1 when powered up (e.g. by spending charges).
var size_scale: float = 1.0
var damage_scale: float = 1.0
## Hold-to-charge progress (0.0 on quick tap -> 1.0 at full hold charge).
var charge_ratio: float = 0.0
var bonus_vs_marked: float = 0.0
## False when this ability's hits shouldn't charge the ultimate gauge (the ultimate itself).
var fills_gauge: bool = true
## Ailment buildup each hit carries (from AbilityData.ailments).
var ailments: Dictionary = {}
## Called with the number of targets hit.
var on_hits: Callable
## Called with true when an effect takes over the caster's movement (a chain dash,
## a leap) and with false when it gives it back. See hold_caster().
var on_hold: Callable
## Optional game hook that draws effect visuals, called as vfx.call(id, data). Effects
## with a vfx id use it instead of their own placeholder look (see show_vfx()).
var vfx: Callable


func world() -> World3D:
	return (effects_parent as Node3D).get_world_3d()


func make_damage(amount: float, knockback: Vector3) -> DamageInfo:
	var source: Node = caster if is_instance_valid(caster) else null
	var info := DamageInfo.new(amount * damage_scale, knockback, source)
	info.bonus_vs_marked = bonus_vs_marked
	info.fills_gauge = fills_gauge
	info.ailments = ailments
	return info


func report_hits(count: int) -> void:
	if count > 0 and on_hits.is_valid():
		on_hits.call(count)


## Effects that move the caster themselves call this with true when they start and
## false when they end, so the owner stops steering in between.
func hold_caster(held: bool) -> void:
	if on_hold.is_valid():
		on_hold.call(held)


## Hands a visual to the game hook. Returns false if there is none (draw your own).
func show_vfx(id: StringName, data: Dictionary) -> bool:
	if id.is_empty() or not vfx.is_valid():
		return false
	vfx.call(id, data)
	return true


## `point` moved down to the caster's floor (y = the caster's feet, or 0 without one).
func floor_point(point: Vector3) -> Vector3:
	var y := caster.global_position.y if is_instance_valid(caster) else 0.0
	return Vector3(point.x, y, point.z)


## Same context, moved to another point (for effects that fire later, elsewhere).
func copy_at(point: Vector3) -> AbilityContext:
	var copy := AbilityContext.new()
	copy.caster = caster
	copy.center = point
	copy.direction = direction
	copy.target_mask = target_mask
	copy.effects_parent = effects_parent
	copy.color = color
	copy.size_scale = size_scale
	copy.damage_scale = damage_scale
	copy.charge_ratio = charge_ratio
	copy.bonus_vs_marked = bonus_vs_marked
	copy.fills_gauge = fills_gauge
	copy.ailments = ailments
	copy.on_hits = on_hits
	copy.on_hold = on_hold
	copy.vfx = vfx
	return copy
