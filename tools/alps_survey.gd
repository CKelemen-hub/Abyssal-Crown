extends SceneTree
## Run with --script res://tools/alps_survey.gd -- <output directory>.
var _failed := false


func _initialize() -> void:
	_survey.call_deferred()


func _survey() -> void:
	var args := OS.get_cmdline_user_args()
	var output := args[0] if args.size() else OS.get_user_data_dir().path_join("alps_survey")
	DirAccess.make_dir_recursive_absolute(output)
	var world := WorldEnvironment.new()
	world.environment = FrozenAlpsMap.make_environment()
	root.add_child(world)
	var level := FrozenAlpsMap.new()
	root.add_child(level)
	_check_ice(level)
	await physics_frame
	await physics_frame
	if not _blocked(Vector2(8,-7.5), Vector2(22,-7.5)):
		push_error("Boss path should start closed")
		quit(1)
		return
	level.set_boss_path_open(true)
	await physics_frame
	await physics_frame
	for route in [
		[Vector2(-52,12), Vector2(-44,7.2), Vector2(-39,2), Vector2(-35,1), Vector2(-12.5,-3.5), Vector2(0,-4), Vector2(9,-7.5), Vector2(22,-7.5), Vector2(34,-10)],
		[Vector2(-39,2), Vector2(-45.5,-5), Vector2(-49,-11.5), Vector2(-47,-17.5), Vector2(-43,-20)],
		[Vector2(0,-4), Vector2(8.2,5.2), Vector2(16.8,13.5), Vector2(13,21)],
		[Vector2(16.8,13.5), Vector2(41.5,24)]
	]:
		for i in range(1,route.size()):
			if _blocked(route[i-1], route[i]):
				push_error("Blocked Alps route %s to %s" % [route[i-1],route[i]])
				_failed = true
	var cross_span := (level._kit.span_end-level._kit.span_start).normalized()
	var bank := Vector2(cross_span.z,-cross_span.x)
	var middle := (level._kit.span_start+level._kit.span_end)*.5
	for signum: float in [-1,1]:
		var point := Vector2(middle.x,middle.z)
		if not _blocked(point,point+bank*signum*3):
			push_error("Open bridge railing")
			_failed = true
	if not _blocked(Vector2(-46,13), Vector2(-39,13)):
		push_error("Open rim at outpost")
		_failed = true
	level.set_boss_path_open(false)
	if not _failed:
		print("Alps route, gate and outpost rim checks passed")
	if DisplayServer.get_name() == "headless":
		quit(int(_failed))
		return
	var camera := Camera3D.new()
	root.add_child(camera)
	camera.fov = 40
	camera.make_current()
	if "--bench" in args:
		camera.position = FrozenAlpsMap.ENTRY_CENTER + Vector3(0, 15, 10)
		camera.look_at(FrozenAlpsMap.ENTRY_CENTER)
		for i in 40:
			await RenderingServer.frame_post_draw
		var start := Time.get_ticks_usec()
		for i in 120:
			await RenderingServer.frame_post_draw
		print("Outpost ", root.size, " ms/frame: ", (Time.get_ticks_usec() - start) / 120000.0)
	var hero := ChampionBody.create(load("res://game/champions/shadow/shadow.tres"))
	root.add_child(hero)
	hero.set_process(false)
	hero._anim.play("run")
	hero._anim.seek(.12,true)
	hero._anim.pause()
	hero.rotation.y = -1.02
	var views := FrozenAlpsMap.ROOM_CENTERS.duplicate()
	views[&"edge"] = Vector3(-44, 0, 12)
	views[&"suspension"] = Vector3(27.5,0,18)
	views[&"tunnel"] = Vector3(12,0,9)
	views[&"fork"] = Vector3(-39,0,2)
	views[&"overview"] = Vector3(-7, 0, 1)
	var contact := Image.create(1440, 1080, false, Image.FORMAT_RGB8)
	var index := 0
	for label in views:
		var target: Vector3 = views[label]
		hero.visible = label != &"overview"
		hero.position = target
		var zoom := 1.0
		if label == &"overview":
			camera.projection = Camera3D.PROJECTION_ORTHOGONAL
			camera.size = 74
			zoom = 5.0
		elif label not in [&"edge", &"suspension", &"ice_crystal_cavern"]:
			zoom = 1.36
		camera.position = target + Vector3(0, 15, 10) * zoom
		camera.look_at(target)
		for frame in 6:
			await RenderingServer.frame_post_draw
		var picture := root.get_texture().get_image()
		if picture.save_png(output.path_join(str(label) + ".png")) != OK:
			quit(1)
			return
		picture.resize(480,270,Image.INTERPOLATE_LANCZOS)
		picture.convert(Image.FORMAT_RGB8)
		contact.blit_rect(picture, Rect2i(0,0,480,270),Vector2i(index%3,index/3)*Vector2i(480,270))
		index += 1
	contact.save_png(output.path_join("survey.png"))
	quit(int(_failed))


func _blocked(a: Vector2, b: Vector2) -> bool:
	var sweep := PhysicsShapeQueryParameters3D.new()
	var sphere := SphereShape3D.new()
	sphere.radius = 0.42
	sweep.shape = sphere
	sweep.transform = Transform3D(Basis.IDENTITY, Vector3(a.x, 0.9, a.y))
	sweep.motion = Vector3(b.x - a.x, 0, b.y - a.y)
	sweep.collision_mask = PhysicsLayers.WORLD
	return root.world_3d.direct_space_state.cast_motion(sweep)[0] < 1.0


func _check_ice(level: FrozenAlpsMap) -> void:
	var imported := 0
	var spires := 0
	var icicles := 0
	for part: MeshInstance3D in level.find_children("*", "MeshInstance3D", true, false):
		if not part.mesh:
			continue
		for i in part.mesh.get_surface_count():
			var source := part.mesh.surface_get_material(i)
			if source and source.resource_name.begins_with("blue_ice"):
				imported += 1
			elif part.name.begins_with("IceSpire_"):
				spires += 1
			elif part.name == "CliffAndCaveIcicles":
				icicles += 1
			else:
				continue
			if part.get_active_material(i) != level._kit.ice:
				push_error("Unshared ice at %s surface %d" % [part.get_path(), i])
				_failed = true
	print("Alpine ice surfaces: %d imported, %d spires, %d icicle batches" % [imported, spires, icicles])
	if imported == 0 or spires == 0 or icicles == 0:
		push_error("Missing alpine ice geometry")
		_failed = true
