extends SceneTree
## Run after import with godot --headless --path . --script res://tools/comic_test.gd
var errors := 0


func _initialize() -> void:
	call_deferred("_test")


func _check(ok: bool, description: String) -> void:
	if not ok:
		push_error(description)
		errors += 1


func _press(event: InputEvent) -> void:
	event.pressed = true
	root.push_input(event)
	event.pressed = false
	root.push_input(event)


func _test() -> void:
	for mode in ["read", "skip", "pad_skip", "storm", "exit"]:
		root.get_node("GameState").select(&"storm" if mode == "storm" else &"shadow")
		var run := load("res://game/hollow_abyss.tscn").instantiate() as Node3D
		root.add_child(run)
		await physics_frame
		run.archive_started = true
		run.archive_cleared = true
		run.player.global_position = HollowAbyssMap.ARENA_CENTER
		await physics_frame
		await physics_frame
		var page := run.get_node_or_null("BossComic")
		_check(run.boss_started, "Arena trigger missing")
		if mode == "storm":
			_check(page == null, "Storm received Veyrath's page")
		else:
			_check(paused and page != null and run._boss_enemy == null, "Combat began before page")
			if page != null and mode == "read":
				var click := InputEventMouseButton.new()
				click.button_index = MOUSE_BUTTON_LEFT
				_press(click)
				var key := InputEventKey.new()
				key.keycode = KEY_ENTER
				_press(key)
				var pad := InputEventJoypadButton.new()
				pad.button_index = JOY_BUTTON_A
				_press(pad)
				_check(page.beat == 3 and paused, "Clash did not wait for player")
				_press(key)
			elif mode == "pad_skip":
				var cancel := InputEventJoypadButton.new()
				cancel.button_index = JOY_BUTTON_B
				_press(cancel)
			elif mode == "skip":
				var escape := InputEventKey.new()
				escape.keycode = KEY_ESCAPE
				_press(escape)
		if mode != "exit":
			_check(not paused and run._boss_enemy != null, "No combat after " + mode)
			var boss: Node = run._boss_enemy
			await physics_frame
			_check(run._boss_enemy == boss and not run.has_node("BossComic"), "Duplicate boss or page")
		run.queue_free()
		await process_frame
		await process_frame
		_check(not paused, "Pause leaked after " + mode)
		print("Checked ", mode)
	print("Comic failures ", errors)
	quit(int(errors > 0))
