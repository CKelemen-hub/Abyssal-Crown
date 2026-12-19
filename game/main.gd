extends Node3D
## Grey-box training room. Everything is built in code, so it can change without
## touching the editor. Real art replaces these boxes later.
## Plays as the champion picked on the select screen (GameState.champion).

const SELECT_SCENE := "res://game/character_select.tscn"
const QUEST_GOAL := 5
const ROOM_HALF := Vector2(13.0, 10.0)

var player: Player
var camera: FollowCamera
var hud: Hud
var _broken_count := 0


func _ready() -> void:
	_build_environment()
	_build_room()
	_spawn_player(GameState.champion)
	_spawn_dummies()
	hud = Hud.new()
	add_child(hud)
	hud.bind_player(player)
	_update_quest()
	hud.show_message("System", "%s enters the Training Gate.\nBreak %d training dummies." % [player.champion.display_name, QUEST_GOAL], 5.0)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		Engine.time_scale = 1.0
		get_tree().change_scene_to_file(SELECT_SCENE)


# --- Mood: dark dungeon, cold light, glow on anything bright -----------------

func _build_environment() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.01, 0.01, 0.03)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.3, 0.32, 0.55)
	env.ambient_light_energy = 0.5
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.glow_enabled = true
	env.glow_intensity = 0.9
	env.glow_bloom = 0.05
	env.glow_hdr_threshold = 0.9
	env.ssao_enabled = true
	var world_env := WorldEnvironment.new()
	world_env.environment = env
	add_child(world_env)

	var moon := DirectionalLight3D.new()
	moon.rotation_degrees = Vector3(-55.0, 25.0, 0.0)
	moon.light_color = Color(0.6, 0.65, 1.0)
	moon.light_energy = 0.45
	moon.shadow_enabled = true
	add_child(moon)


# --- The room ----------------------------------------------------------------

func _build_room() -> void:
	var grout := Color(0.04, 0.04, 0.06)
	var wall := Color(0.16, 0.16, 0.2)
	var crystal := Color(0.55, 0.35, 1.0)

	# Floor: a dark base with stone tiles on top, so movement is easy to read.
	_add_box(Vector3(ROOM_HALF.x * 2.0, 0.5, ROOM_HALF.y * 2.0), Vector3(0.0, -0.25, 0.0), grout)
	var tile_materials: Array[StandardMaterial3D] = []
	for shade in [0.13, 0.15, 0.17, 0.19]:
		tile_materials.append(_make_material(Color(shade, shade, shade + 0.03)))
	var tile_mesh := BoxMesh.new()
	tile_mesh.size = Vector3(1.9, 0.05, 1.9)
	for x in range(int(ROOM_HALF.x)):
		for z in range(int(ROOM_HALF.y)):
			var tile := MeshInstance3D.new()
			tile.mesh = tile_mesh
			tile.material_override = tile_materials[randi() % tile_materials.size()]
			tile.position = Vector3(-ROOM_HALF.x + 1.0 + x * 2.0, 0.0, -ROOM_HALF.y + 1.0 + z * 2.0)
			add_child(tile)

	# Walls. The one nearest the camera stays low so it never hides the hero.
	var height := 3.0
	var width := ROOM_HALF.x * 2.0 + 2.0
	_add_box(Vector3(width, height, 1.0), Vector3(0.0, height / 2.0, -ROOM_HALF.y - 0.5), wall)
	_add_box(Vector3(width, 0.6, 1.0), Vector3(0.0, 0.3, ROOM_HALF.y + 0.5), wall)
	_add_box(Vector3(1.0, height, ROOM_HALF.y * 2.0), Vector3(-ROOM_HALF.x - 0.5, height / 2.0, 0.0), wall)
	_add_box(Vector3(1.0, height, ROOM_HALF.y * 2.0), Vector3(ROOM_HALF.x + 0.5, height / 2.0, 0.0), wall)

	# Corner pillars topped with glowing crystals.
	for corner in [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]:
		var spot := Vector3(corner.x * (ROOM_HALF.x - 2.5), 0.0, corner.y * (ROOM_HALF.y - 2.5))
		_add_box(Vector3(1.2, 2.4, 1.2), spot + Vector3(0.0, 1.2, 0.0), wall)
		_add_box(Vector3(0.5, 0.5, 0.5), spot + Vector3(0.0, 2.75, 0.0), Color.BLACK, false, crystal, 4.0)
		_add_light(spot + Vector3(0.0, 3.2, 0.0), crystal)

	# Rune circle in the middle of the floor.
	for radius in [2.6, 3.4]:
		var ring := MeshInstance3D.new()
		var torus := TorusMesh.new()
		torus.inner_radius = radius - 0.06
		torus.outer_radius = radius
		ring.mesh = torus
		ring.scale = Vector3(1.0, 0.05, 1.0)
		ring.position.y = 0.03
		ring.material_override = _make_material(Color.BLACK, Color(0.3, 0.6, 1.0), 2.0)
		add_child(ring)

	# The exit gate on the far wall (not working yet: future rooms go through it).
	var gate_z := -ROOM_HALF.y + 0.3
	_add_box(Vector3(0.6, 3.6, 0.6), Vector3(-1.8, 1.8, gate_z), wall)
	_add_box(Vector3(0.6, 3.6, 0.6), Vector3(1.8, 1.8, gate_z), wall)
	_add_box(Vector3(4.2, 0.6, 0.6), Vector3(0.0, 3.6, gate_z), wall)
	_add_box(Vector3(3.0, 3.3, 0.1), Vector3(0.0, 1.65, gate_z), Color.BLACK, false, Color(0.35, 0.3, 1.0), 2.5)
	_add_light(Vector3(0.0, 1.8, gate_z + 1.5), Color(0.4, 0.4, 1.0), 3.0, 7.0)


func _add_box(size: Vector3, pos: Vector3, color: Color, solid: bool = true, glow: Color = Color.BLACK, glow_energy: float = 0.0) -> Node3D:
	var mesh_instance := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = size
	mesh_instance.mesh = box
	mesh_instance.material_override = _make_material(color, glow, glow_energy)
	if not solid:
		mesh_instance.position = pos
		add_child(mesh_instance)
		return mesh_instance
	var body := StaticBody3D.new()
	body.collision_layer = PhysicsLayers.WORLD
	body.collision_mask = 0
	var shape := CollisionShape3D.new()
	var box_shape := BoxShape3D.new()
	box_shape.size = size
	shape.shape = box_shape
	body.add_child(shape)
	body.add_child(mesh_instance)
	body.position = pos
	add_child(body)
	return body


func _add_light(pos: Vector3, color: Color, energy: float = 2.5, light_range: float = 8.0) -> void:
	var light := OmniLight3D.new()
	light.light_color = color
	light.light_energy = energy
	light.omni_range = light_range
	light.position = pos
	add_child(light)


func _make_material(color: Color, glow: Color = Color.BLACK, glow_energy: float = 0.0) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = 0.9
	if glow_energy > 0.0:
		mat.emission_enabled = true
		mat.emission = glow
		mat.emission_energy_multiplier = glow_energy
	return mat


# --- Characters --------------------------------------------------------------

func _spawn_player(champion: ChampionData) -> void:
	player = Player.new()
	player.name = "Player"
	player.champion = champion
	player.position = Vector3(0.0, 0.0, 6.0)
	add_child(player)

	camera = FollowCamera.new()
	camera.name = "Camera"
	camera.target = player
	add_child(camera)
	camera.make_current()
	player.camera = camera


func _spawn_dummies() -> void:
	var spots := [Vector3(-5, 0, 0), Vector3(5, 0, 0), Vector3(0, 0, -2), Vector3(-1.2, 0, -6), Vector3(1.2, 0, -6)]
	for spot in spots:
		var dummy := TrainingDummy.new()
		dummy.position = spot
		add_child(dummy)
		dummy.broken.connect(_on_dummy_broken)


func _on_dummy_broken() -> void:
	_broken_count += 1
	_update_quest()
	if _broken_count == QUEST_GOAL:
		hud.show_message("System", "Quest complete!\nLevel up!   Lv. 1  >  Lv. 2", 5.0)


func _update_quest() -> void:
	if _broken_count >= QUEST_GOAL:
		hud.set_quest("Quest complete")
	else:
		hud.set_quest("Quest   Break training dummies   %d / %d" % [_broken_count, QUEST_GOAL])
