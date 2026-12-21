extends Node
## Run with --fixed-fps 60. Record the actual selection cards and R action.
func _ready() -> void:
	var path := OS.get_cmdline_user_args()[0]
	DirAccess.make_dir_recursive_absolute(path)
	var select: CharacterSelect = load("res://game/character_select.tscn").instantiate()
	add_child(select)
	for i in 35:
		await get_tree().process_frame
	select.select_card(1)
	for i in 45:
		await get_tree().process_frame
	await capture(path, "select")
	select.queue_free()
	await get_tree().process_frame
	GameState.select(&"storm")
	var room := load("res://game/main.tscn").instantiate() as Node3D
	add_child(room)
	for i in 30:
		await get_tree().process_frame
	var player: Player = room.player
	player._aim_with_mouse = false
	player.ultimate_gauge.gain(100)
	player.facing = Vector3.FORWARD
	Input.action_press("ultimate")
	await get_tree().physics_frame
	await get_tree().physics_frame
	Input.action_release("ultimate")
	var coil: TempestDragon
	for i in 200:
		await get_tree().process_frame
		for node in room.find_children("*", "Node3D", true, false):
			if node is TempestDragon:
				coil = node
				break
		if coil:
			break
	if not coil:
		push_error("R did not create an ascension vortex")
		get_tree().quit(1)
		return
	for frame in 300:
		await get_tree().process_frame
		if frame in [32, 61, 94, 142]:
			await capture(path, "arena_%s" % frame)
		if not is_instance_valid(coil):
			print("R completed after ", frame, " frames")
			get_tree().quit(0 if frame > 195 else 1)
			return
	get_tree().quit(1)


func capture(path: String, label: String) -> void:
	await RenderingServer.frame_post_draw
	if get_viewport().get_texture().get_image().save_png(path.path_join(label + ".png")) != OK:
		get_tree().quit(1)
