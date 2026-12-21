extends SceneTree
## Inspect the actual character scene, socket changes and all exported poses.
func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var path := args[0] if args.size() else OS.get_user_data_dir().path_join("shadow_survey")
	DirAccess.make_dir_recursive_absolute(path)
	var world := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("272937")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("c1c2e2")
	env.ambient_light_energy = .49
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.glow_enabled = true
	env.glow_intensity = .72
	world.environment = env
	root.add_child(world)
	for rot in [Vector3(-36,-32,0),Vector3(-27,142,0)]:
		var sun := DirectionalLight3D.new()
		sun.rotation_degrees = rot
		sun.light_color = Color("ffe8dc") if rot.y<0 else Color("baacff")
		sun.light_energy = 1.22 if rot.y<0 else 1.44
		root.add_child(sun)
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = 2.21
	root.add_child(cam)
	cam.make_current()
	var body := ChampionBody.create(load("res://game/champions/shadow/shadow.tres"))
	root.add_child(body)
	body.set_process(false)
	body.set_physics_process(false)
	var anim := body._anim
	var skel := body._find_skeleton(body._model_root)
	print("Bones ",skel.get_bone_count()," clips ",anim.get_animation_list()," blades ",body._dagger_nodes.size())
	if skel.get_bone_count()!=55 or body._dagger_nodes.size()!=2 or not body._katana_scabbard_blade:
		quit(1)
		return
	var poses := ["front","back","top","detail","idle","combat_idle","katana_idle","katana_draw","run","run_katana","attack","attack_daggers","combo_1","combo_2","combo_3","combo_4","dash","death"]
	var sheet := Image.create(1440, 2160, false, Image.FORMAT_RGB8)
	for i in poses.size():
		var pose: String = poses[i]
		var sword := pose.contains("katana")
		body.set_katana_drawn(sword)
		if body._katana.visible != sword or body._katana_scabbard_blade.visible == sword or body._dagger_nodes[0].visible == sword:
			push_error("Weapon swap failed")
			quit(1)
			return
		if i<4:
			anim.stop()
			skel.reset_bone_poses()
		else:
			if not anim.has_animation(pose):
				quit(1)
				return
			anim.play(pose)
			anim.seek(anim.current_animation_length*.43,true)
			anim.pause()
		if pose.begins_with("combo_") or pose=="attack_daggers":
			body._spark_daggers()
		var center := Vector3.UP * (1.37 if pose=="detail" else .97)
		cam.size = .92 if pose=="detail" else (2.18 if i<4 else 2.88)
		var offset := Vector3(0,.2,-6)
		if pose=="back":
			offset = Vector3(0,.3,6)
		if pose=="top":
			offset = Vector3(0,6,-2)
		if i>=4:
			offset = Vector3(-2,1.55,-6)
		cam.position = center+offset
		cam.look_at(center)
		for frame in 4:
			await RenderingServer.frame_post_draw
		var picture := root.get_texture().get_image()
		if picture.save_png(path.path_join(pose+".png")) != OK:
			quit(1)
			return
		picture.resize(480,360,Image.INTERPOLATE_LANCZOS)
		picture.convert(Image.FORMAT_RGB8)
		sheet.blit_rect(picture,Rect2i(0,0,480,360),Vector2i(i%3,i/3)*Vector2i(480,360))
	sheet.save_png(path.path_join("poses.png"))
	quit()
