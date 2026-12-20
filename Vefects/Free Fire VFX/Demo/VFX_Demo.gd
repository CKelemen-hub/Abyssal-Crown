extends Node3D
## Vefects Free Fire VFX - demo: browse every effect of the pack.
## Left / Right (or A / D): previous / next effect.  Space (or R): replay.
## Right mouse drag: orbit.  Mouse wheel: zoom.

const EFFECTS: PackedStringArray = [
	"res://Vefects/Free Fire VFX/Particles/VFX_Fire_01_Big.tscn",
	"res://Vefects/Free Fire VFX/Particles/VFX_Fire_01_Big_Simple.tscn",
	"res://Vefects/Free Fire VFX/Particles/VFX_Fire_01_Big_Smoke.tscn",
	"res://Vefects/Free Fire VFX/Particles/VFX_Fire_01_Medium.tscn",
	"res://Vefects/Free Fire VFX/Particles/VFX_Fire_01_Medium_Simple.tscn",
	"res://Vefects/Free Fire VFX/Particles/VFX_Fire_01_Medium_Smoke.tscn",
	"res://Vefects/Free Fire VFX/Particles/VFX_Fire_01_Small.tscn",
	"res://Vefects/Free Fire VFX/Particles/VFX_Fire_01_Small_Simple.tscn",
	"res://Vefects/Free Fire VFX/Particles/VFX_Fire_01_Small_Smoke.tscn",
	"res://Vefects/Free Fire VFX/Particles/VFX_Fire_Floor_01.tscn",
	"res://Vefects/Free Fire VFX/Particles/VFX_Fire_Floor_01_Simple.tscn",
	"res://Vefects/Free Fire VFX/Particles/VFX_Fire_Floor_01_Smoke.tscn",
	"res://Vefects/Free Fire VFX/Particles/VFX_Fire_Floor_02.tscn",
	"res://Vefects/Free Fire VFX/Particles/VFX_Fire_Floor_02_Simple.tscn",
	"res://Vefects/Free Fire VFX/Particles/VFX_Fire_Floor_02_Smoke.tscn",
]

var _index := 0
var _current: Node
var _yaw := 0.0
var _pitch := -0.124
var _distance := 12.1
var _target := Vector3(0.0, 1.5, 0.0)

@onready var _camera: Camera3D = $"Environment/_ Post/Camera"
@onready var _label: Label = $UI/Info


func _ready() -> void:
	# Orbit around the point the template camera looks at, 1 m above the floor.
	var fwd := -_camera.global_basis.z
	_target = _camera.global_position + fwd * ((_camera.global_position.y - 1.0) / maxf(-fwd.y, 0.05))
	var off := _camera.global_position - _target
	_distance = off.length()
	_yaw = atan2(off.x, off.z)
	_pitch = -asin(off.y / _distance)
	_show(0)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_RIGHT, KEY_D:
				_show(_index + 1)
			KEY_LEFT, KEY_A:
				_show(_index - 1)
			KEY_SPACE, KEY_R:
				_show(_index)
	elif event is InputEventMouseMotion and (event.button_mask & MOUSE_BUTTON_MASK_RIGHT):
		_yaw -= event.relative.x * 0.005
		_pitch = clampf(_pitch - event.relative.y * 0.005, -1.4, 0.6)
	elif event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP:
			_distance = maxf(_distance * 0.9, 2.0)
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			_distance = minf(_distance * 1.1, 80.0)


func _process(_delta: float) -> void:
	var offset := Basis(Vector3.UP, _yaw) * Basis(Vector3.RIGHT, _pitch) * Vector3(0.0, 0.0, _distance)
	_camera.global_position = _target + offset
	_camera.look_at(_target, Vector3.UP)

func _show(index: int) -> void:
	_index = wrapi(index, 0, EFFECTS.size())
	if _current:
		_current.queue_free()
	_current = (load(EFFECTS[_index]) as PackedScene).instantiate()
	add_child(_current)
	if _current is Node3D:
		(_current as Node3D).position = Vector3.ZERO
	_label.text = "%d / %d   %s\n\nLeft / Right: change effect    Space: replay    Right drag: orbit    Wheel: zoom" % [
		_index + 1, EFFECTS.size(), EFFECTS[_index].get_file().get_basename()]
