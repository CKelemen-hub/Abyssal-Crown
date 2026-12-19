class_name FollowCamera
extends Camera3D
## Top-down action camera: fixed angle, smooth follow and screen shake.
## Set `target` before adding it to the scene. Call add_shake() on big hits.

@export var target: Node3D
@export var offset: Vector3 = Vector3(0.0, 15.0, 10.0)
@export var follow_speed: float = 7.0
## Keep false for top-down action so vertical leaps (e.g. Twin Dragon Ascension) keep the arena steady.
@export var follow_y: bool = false
@export var shake_strength: float = 0.6
@export var shake_decay: float = 2.0

var _focus := Vector3.ZERO
var _base_y := 0.0
var _trauma := 0.0


func _ready() -> void:
	fov = 40.0
	if target:
		_focus = target.global_position
		_base_y = _focus.y
	_place()


func add_shake(amount: float) -> void:
	_trauma = clampf(_trauma + amount, 0.0, 1.0)


func _process(delta: float) -> void:
	if target:
		var goal := target.global_position
		if not follow_y:
			goal.y = _base_y
		_focus = _focus.lerp(goal, 1.0 - exp(-follow_speed * delta))
	_trauma = maxf(_trauma - shake_decay * delta, 0.0)
	var power := _trauma * _trauma * shake_strength
	h_offset = randf_range(-1.0, 1.0) * power
	v_offset = randf_range(-1.0, 1.0) * power
	_place()


func _place() -> void:
	global_position = _focus + offset
	look_at(_focus + Vector3.UP, Vector3.UP)
