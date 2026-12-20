extends Node3D
## Captures Hollow Abyss tour screenshots (Q-4):
## - Game-camera + wider perspective shots for all 4 rooms (HollowAbyssMap.ROOM_CENTERS)
## - Orthographic top-down overview of size 116 centred on (-8, 0, -44)

func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	var out_dir := args[0] if args.size() > 0 else "C:/Users/Raiki/.gemini/antigravity/brain/337f3cfc-c925-4017-ac33-765507ff8cbe/scratch/abyss_tour"
	DirAccess.make_dir_recursive_absolute(out_dir)

	var env := WorldEnvironment.new()
	env.environment = HollowAbyssMap.make_environment()
	add_child(env)
	var map := HollowAbyssMap.new()
	add_child(map)
	map.show_region_portal()

	var cam := Camera3D.new()
	cam.fov = 40.0
	add_child(cam)
	cam.make_current()

	var rooms: Array = [
		["01_start_room", HollowAbyssMap.ROOM_CENTERS[&"start_room"]],
		["02_corridor", HollowAbyssMap.ROOM_CENTERS[&"corridor"]],
		["03_gauntlet_room", HollowAbyssMap.ROOM_CENTERS[&"gauntlet_room"]],
		["04_boss_arena", HollowAbyssMap.ROOM_CENTERS[&"boss_arena"]],
	]

	for r in rooms:
		var tag: String = r[0]
		var center: Vector3 = r[1]
		# Standard game camera shot
		cam.projection = Camera3D.PROJECTION_PERSPECTIVE
		cam.fov = 40.0
		cam.global_position = center + Vector3(0.0, 15.0, 11.0)
		cam.look_at(center + Vector3.UP, Vector3.UP)
		await get_tree().create_timer(0.16).timeout
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(out_dir.path_join(tag + ".png"))

		# Wider shot to show full room architecture and E-2 props
		cam.global_position = center + Vector3(0.0, 24.0, 19.0)
		cam.look_at(center + Vector3.UP * 0.5, Vector3.UP)
		await get_tree().create_timer(0.12).timeout
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(out_dir.path_join(tag + "_wide.png"))

	# Orthographic overview of size 116 centred on (-8, 0, -44)
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = 116.0
	cam.global_position = Vector3(-8.0, 70.0, -44.0)
	cam.look_at(Vector3(-8.0, 0.0, -44.0), Vector3.FORWARD)
	await get_tree().create_timer(0.16).timeout
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(out_dir.path_join("00_overview.png"))

	print("HOLLOW ABYSS TOUR: DONE -> ", out_dir)
	get_tree().quit(0)
