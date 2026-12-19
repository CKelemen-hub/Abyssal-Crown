class_name StatusEffects
extends Node
## Temporary states on a fighter: marks and buffs (attack speed, lifesteal).
## Add as a child node named "Status" of a Node3D body. Find it with StatusEffects.of(body).
## A mark shows a FloorSigil under the body, in the colours the marker passes to mark().

signal changed

## Default mark colours, for markers that don't pass their own.
const MARK_EDGE := Color(0.08, 0.72, 0.65)
const MARK_FILL := Color(0.05, 0.05, 0.08, 0.5)
const MARK_INNER := Color(0.88, 0.11, 0.28, 0.5)
const MARK_RADIUS := 1.25

var _mark_left := 0.0
var _buffs := {}
var _time := 0.0
var _mark_sigil: FloorSigil
var _aura: MeshInstance3D
var _aura_material: StandardMaterial3D


static func of(node: Object) -> StatusEffects:
	if node == null or not is_instance_valid(node) or not node is Node:
		return null
	return (node as Node).get_node_or_null("Status") as StatusEffects


func _physics_process(delta: float) -> void:
	_time += delta
	if _mark_left > 0.0:
		_mark_left = maxf(_mark_left - delta, 0.0)
		if _mark_left == 0.0:
			_dismiss_sigil()
			changed.emit()
	var expired := []
	for id in _buffs:
		_buffs[id]["time"] -= delta
		if _buffs[id]["time"] <= 0.0:
			expired.append(id)
	for id in expired:
		_buffs.erase(id)
	if not expired.is_empty():
		changed.emit()
	_update_visuals()


# --- Marks -------------------------------------------------------------------

## Marks for `duration` seconds (a longer mark already there is kept), and stamps
## the sigil again in the given colours.
func mark(duration: float, edge: Color = MARK_EDGE, fill: Color = MARK_FILL, inner: Color = MARK_INNER) -> void:
	var was_marked := is_marked()
	_mark_left = maxf(_mark_left, duration)
	_stamp_sigil(edge, fill, inner)
	if not was_marked:
		changed.emit()


func clear_mark() -> void:
	_mark_left = 0.0
	_dismiss_sigil()
	changed.emit()


func is_marked() -> bool:
	return _mark_left > 0.0


# --- Buffs -------------------------------------------------------------------

## Adds (or refreshes) a buff. Bonuses from different buffs add up.
func add_buff(id: StringName, duration: float, attack_speed_bonus: float, lifesteal_amount: float, color: Color) -> void:
	_buffs[id] = {"time": duration, "attack_speed": attack_speed_bonus, "lifesteal": lifesteal_amount, "color": color}
	changed.emit()


func attack_speed_multiplier() -> float:
	var total := 1.0
	for id in _buffs:
		total += _buffs[id]["attack_speed"]
	return total


func lifesteal() -> float:
	var total := 0.0
	for id in _buffs:
		total += _buffs[id]["lifesteal"]
	return total


## [name, seconds left] pairs, for the on-screen display.
func active_buffs() -> Array:
	var list := []
	for id in _buffs:
		list.append([String(id), _buffs[id]["time"]])
	return list


# --- Visuals: a sigil under marked targets, an aura ring while buffed ----------

func _stamp_sigil(edge: Color, fill: Color, inner: Color) -> void:
	var body := get_parent() as Node3D
	if body == null or not body.is_inside_tree():
		return
	_dismiss_sigil()
	_mark_sigil = FloorSigil.attach(body, MARK_RADIUS, edge, fill, _mark_left, inner)


func _dismiss_sigil() -> void:
	if is_instance_valid(_mark_sigil):
		_mark_sigil.dismiss()
	_mark_sigil = null


func _update_visuals() -> void:
	var body := get_parent() as Node3D
	if body == null:
		return
	var buffed := not _buffs.is_empty()
	if buffed and _aura == null:
		_aura = MeshInstance3D.new()
		var torus := TorusMesh.new()
		torus.inner_radius = 0.8
		torus.outer_radius = 0.95
		_aura.mesh = torus
		_aura.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_aura_material = Glow.material(Color.WHITE, 2.0, 0.8)
		_aura.material_override = _aura_material
		_aura.position.y = 0.08
		body.add_child(_aura)
	if _aura:
		_aura.visible = buffed
		if buffed:
			var color: Color = _buffs.values()[0]["color"]
			_aura_material.albedo_color = Color(color.r * 2.0, color.g * 2.0, color.b * 2.0, 0.8)
			var pulse := 1.0 + 0.08 * sin(_time * 8.0)
			_aura.scale = Vector3(pulse, 0.15, pulse)

