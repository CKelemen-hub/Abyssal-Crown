extends SceneTree
## Pass a directory and optional "fx" to survey the duo and a full vortex.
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
	var body := ChampionBody.create(load("res://game/champions/storm/storm.tres"))
	root.add_child(body)
	if not body._anim or not body.spirit or not body.spirit._visual.get_child_count():
		quit(1)
		return
	print("Storm animations ",body._anim.get_animation_list())
	body.set_process(false)
	body.spirit.set_process(false)
	body.spirit.position = Vector3(-1.04,1.13,.14)
	body.spirit._light.light_energy = .08
	body._aura.light_energy = .05
	cam.size = 2.23
	cam.position = Vector3(-.5,1.19,-6)
	cam.look_at(Vector3(-.5,1,0))
	for pose in ["duo","idle","attack","run","attack_combo","attack_kick","dash"]:
		if pose=="duo":
			rest(body._anim,body._model_root)
			rest(ChampionBody._find_animation_player(body.spirit._visual),body.spirit._visual)
		else:
			if not body._anim.has_animation(pose):
				quit(1)
				return
			body._anim.play(pose)
			body._anim.seek(body._anim.current_animation_length*.43,true)
			body._anim.pause()
		await shot(path,pose)
	if args.size()<2:
		quit()
		return
	body.position=Vector3(4.8,0,-2)
	body.rotation.y = PI
	body.spirit.rotation.y = PI
	body._anim.play("combat_idle" if body._anim.has_animation("combat_idle") else "idle")
	body.spirit.position=Vector3(5.9,1.3,-2.4)
	var tile := MeshInstance3D.new()
	tile.mesh = PlaneMesh.new()
	tile.scale = Vector3.ONE*30
	var slate := StandardMaterial3D.new()
	slate.albedo_color = Color("505263")
	slate.albedo_texture = load("res://assets/environment/hollow_abyss/textures/abyss_cracked_floor_albedo.png")
	slate.uv1_scale = Vector3.ONE*9
	tile.material_override=slate
	root.add_child(tile)
	cam.size=12.7
	cam.position=Vector3(0,14,13)
	cam.look_at(Vector3(0,1.6,0))
	var dragon := TempestDragon.dive(root,Vector3.ZERO,6,4,Color.CYAN,Color.WHITE,Color("619cff"))
	dragon.set_process(false)
	for frame in 242:
		if not is_instance_valid(dragon):
			break
		dragon._process(1./60.)
		if frame in [30,72,128,182]:
			await shot(path,"storm_"+str(frame))
		else:
			await process_frame
	await process_frame
	if is_instance_valid(dragon):
		quit(1)
	else:
		quit()


func rest(anim: AnimationPlayer,node: Node) -> void:
	anim.stop()
	ChampionBody._find_skeleton(node).reset_bone_poses()


func shot(path: String,pose: String) -> void:
	for frame in 4:
		await RenderingServer.frame_post_draw
	if root.get_texture().get_image().save_png(path.path_join(pose+".png"))!=OK:
		quit(1)
