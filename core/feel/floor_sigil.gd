class_name FloorSigil
extends Node3D
## A jagged sigil stamped on the floor under a target. It follows the target
## along the floor, pulses while it lasts and fades at the end. Fire and forget,
## or keep the returned node and call dismiss() when the mark ends early.
## FloorSigil.attach(target, radius, edge, fill)

const SHADER := preload("res://core/feel/shaders/mark_sigil.gdshader")
const STAMP_TIME := 0.15
const FADE_TIME := 0.3

var _target: Node3D
var _material: ShaderMaterial
var _age := 0.0
var _duration := 6.0
var _floor_y := 0.0
var _pulse_period := 1.1
var _ending := false
var _end_age := 0.0


## target: the node to sit under (its feet). radius: in metres.
## edge: the glowing outline. fill: the dark see-through inside (alpha = opacity).
## inner: optional second colour inside the outline (alpha = how much).
static func attach(target: Node3D, radius: float, edge: Color, fill: Color, duration: float = 6.0,
		inner: Color = Color(0.0, 0.0, 0.0, 0.0), spikes: int = 7, pulse_period: float = 1.1) -> FloorSigil:
	var fx := FloorSigil.new()
	fx._target = target
	fx._duration = duration
	fx._pulse_period = maxf(pulse_period, 0.1)
	fx._material = FxKit.shader_material(SHADER, {
		"edge_color": edge,
		"fill_color": fill,
		"inner_color": inner,
		"spikes": float(spikes),
		"seed": randf() * 10.0,
		"fade": 0.0,
	})
	fx.top_level = true
	target.add_child(fx)
	fx._floor_y = target.global_position.y
	fx.global_position = Vector3(target.global_position.x, fx._floor_y + FxKit.FLOOR_LIFT, target.global_position.z)
	var quad := FxKit.mesh_node(fx, FxKit.floor_quad(radius * 2.0), fx._material)
	quad.sorting_offset = -1.0
	return fx


## Fades the sigil out now (for example when the mark is consumed).
func dismiss() -> void:
	if not _ending:
		_ending = true
		_end_age = _age


func _process(delta: float) -> void:
	_age += delta
	if is_instance_valid(_target):
		var p := _target.global_position
		global_position = Vector3(p.x, _floor_y + FxKit.FLOOR_LIFT, p.z)
	if not _ending and _age >= _duration - FADE_TIME:
		dismiss()
	var stamp := clampf(_age / STAMP_TIME, 0.0, 1.0)
	var fade := stamp
	if _ending:
		fade *= 1.0 - clampf((_age - _end_age) / FADE_TIME, 0.0, 1.0)
	# Lands slightly too big, then snaps to size.
	var s := lerpf(1.5, 1.0, ease(stamp, 0.3))
	scale = Vector3(s, 1.0, s)
	rotation.y += delta * 0.4
	var pulse := 0.5 + 0.5 * sin(_age * TAU / _pulse_period)
	_material.set_shader_parameter("pulse", maxf(pulse, 1.0 - stamp))
	_material.set_shader_parameter("fade", fade)
	if _ending and _age - _end_age >= FADE_TIME:
		queue_free()
