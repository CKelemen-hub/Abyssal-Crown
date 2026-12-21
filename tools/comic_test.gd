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
				_check(page.beat == -1, "Expected fade before arrival")
				await create_timer(0.9, true).timeout
				for i in 4:
					_check(page.beat == i and paused and run._boss_enemy == null, "Wrong beat %d" % i)
					await create_timer(1.5, true).timeout
					_check(page.beat == i and paused, "Short beat %d" % i)
					if i < 3:
						await create_timer(0.5, true).timeout
				await create_timer(0.4, true).timeout
				_check(paused and run._boss_enemy == null, "Combat during exit fade")
			elif mode == "pad_skip":
				await create_timer(1.0, true).timeout
				var cancel := InputEventJoypadButton.new()
				cancel.button_index = JOY_BUTTON_B
				_press(cancel)
			elif mode == "skip":
				var escape := InputEventKey.new()
				escape.keycode = KEY_ESCAPE
				_press(escape)
		if mode != "exit":
			if mode != "storm":
				await create_timer(0.8, true).timeout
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
