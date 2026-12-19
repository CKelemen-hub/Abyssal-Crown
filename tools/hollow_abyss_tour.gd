extends Node3D
## Captures 4 gameplay-camera PNGs of the connected Hollow Abyss map (Sanctum,
## Twin-Lane Corridor, Sunken Archive, Spectral Cathedral) for visual inspection.

func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	var out_dir := args[0] if args.size() > 0 else "C:/Users/Raiki/.gemini/antigravity/brain/a588a778-6a8b-4ca3-95bb-ab28236a623b/scratch/abyss_shots"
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

	var views := [
		["01_sanctum", Vector3(0.0, 0.0, -1.0)],
		["02_corridor", Vector3(0.0, 0.0, -30.0)],
		["03_archive", Vector3(0.0, 0.0, -61.0)],
		["04_cathedral", Vector3(0.0, 0.0, -98.0)],
	]
	for v in views:
		cam.global_position = v[1] + Vector3(0.0, 15.0, 11.0)
		cam.look_at(v[1] + Vector3.UP, Vector3.UP)
		await get_tree().create_timer(0.18).timeout
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(out_dir.path_join(v[0] + ".png"))
	print("HOLLOW ABYSS TOUR: DONE")
	get_tree().quit(0)
