extends Node
## Registers the game's controls in code, so nothing has to be set up by hand in
## Project Settings > Input Map. Covers keyboard, mouse and gamepad.
## Reusable: copy to another project and edit the list in _enter_tree().

const DEADZONE := 0.25


func _enter_tree() -> void:
	_bind("move_left", [KEY_A, KEY_LEFT], [], [], [[JOY_AXIS_LEFT_X, -1.0]])
	_bind("move_right", [KEY_D, KEY_RIGHT], [], [], [[JOY_AXIS_LEFT_X, 1.0]])
	_bind("move_up", [KEY_W, KEY_UP], [], [], [[JOY_AXIS_LEFT_Y, -1.0]])
	_bind("move_down", [KEY_S, KEY_DOWN], [], [], [[JOY_AXIS_LEFT_Y, 1.0]])
	_bind("attack", [KEY_J], [MOUSE_BUTTON_LEFT], [JOY_BUTTON_X])
	_bind("dash", [KEY_SPACE, KEY_SHIFT], [], [JOY_BUTTON_A])
	_bind("spell_1", [KEY_K], [MOUSE_BUTTON_RIGHT], [JOY_BUTTON_RIGHT_SHOULDER])
	_bind("spell_2", [KEY_Q], [], [JOY_BUTTON_Y])
	_bind("spell_3", [KEY_E], [], [JOY_BUTTON_B])
	_bind("spell_4", [KEY_C], [], [JOY_BUTTON_DPAD_UP])
	# Gamepad: LB alone. The LB+RB chord would clash with RB (the special) firing first.
	_bind("ultimate", [KEY_R], [], [JOY_BUTTON_LEFT_SHOULDER])


func _bind(action: StringName, keys: Array = [], mouse_buttons: Array = [], joy_buttons: Array = [], joy_axes: Array = []) -> void:
	if InputMap.has_action(action):
		return
	InputMap.add_action(action, DEADZONE)
	for key in keys:
		var key_event := InputEventKey.new()
		key_event.physical_keycode = key
		InputMap.action_add_event(action, key_event)
	for button in mouse_buttons:
		var mouse_event := InputEventMouseButton.new()
		mouse_event.button_index = button
		InputMap.action_add_event(action, mouse_event)
	for button in joy_buttons:
		var pad_event := InputEventJoypadButton.new()
		pad_event.button_index = button
		InputMap.action_add_event(action, pad_event)
	for axis in joy_axes:
		var stick_event := InputEventJoypadMotion.new()
		stick_event.axis = axis[0]
		stick_event.axis_value = axis[1]
		InputMap.action_add_event(action, stick_event)
