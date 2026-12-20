extends Camera3D
## Vefects demo - free camera (Unity Demo_FreeCam): W / A / S / D move (hold Shift to stay on the horizontal plane),
## right mouse drag rotates, middle mouse drag pans, the mouse wheel moves forward / back.
## Speeds are Unity's: move_speed per frame, rotation_speed degrees per mouse unit (0.1 per pixel, like Unity's
## "Mouse X" / "Mouse Y" axes), zoom_speed per wheel notch unit (0.1 per notch).

@export var move_speed := 1.0
@export var rotation_speed := 10.0
@export var zoom_speed := 10.0

var _mouse := Vector2.ZERO
var _scroll := 0.0


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		_mouse += event.relative
	elif event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP:
			_scroll += 0.1
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			_scroll -= 0.1


func _process(_delta: float) -> void:
	var move := Vector3.ZERO
	if Input.is_physical_key_pressed(KEY_W):
		move += Vector3.FORWARD * move_speed
	if Input.is_physical_key_pressed(KEY_S):
		move += Vector3.BACK * move_speed
	if Input.is_physical_key_pressed(KEY_A):
		move += Vector3.LEFT * move_speed
	if Input.is_physical_key_pressed(KEY_D):
		move += Vector3.RIGHT * move_speed
	var mouse_x := _mouse.x * 0.1
	var mouse_y := -_mouse.y * 0.1
	var scroll := _scroll
	_mouse = Vector2.ZERO
	_scroll = 0.0
	if Input.is_physical_key_pressed(KEY_SHIFT):
		# Flat move: keep the height.
		var y := global_position.y
		translate_object_local(move)
		global_position.y = y
		return
	if Input.is_mouse_button_pressed(MOUSE_BUTTON_MIDDLE):
		move += Vector3.UP * mouse_y * -move_speed
		move += Vector3.RIGHT * mouse_x * -move_speed
	if Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT):
		rotate_object_local(Vector3.RIGHT, deg_to_rad(mouse_y * rotation_speed))
		global_rotate(Vector3.UP, deg_to_rad(-mouse_x * rotation_speed))
	translate_object_local(move)
	translate_object_local(Vector3.FORWARD * scroll * zoom_speed)
