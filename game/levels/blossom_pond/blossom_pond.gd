class_name BlossomPond
extends Node3D
## The blossom pond, the starter room: a round, shallow pond on a cliff-top
## ledge at night in the rain, ringed by carved stone, stone lanterns and two
## carved pillars, with a blossom tree on the far rim. Combat happens in the
## pond: its floor is flat, open and walkable, and the low rim (with an
## invisible wall on top) keeps everyone in. Everything is built in code; each
## prop comes from BlossomProps, so real models can replace them one at a time.
##
## Room API (main.gd and Systems use these):
## - PLAYER_SPAWN, DUMMY_SPOTS: where the hero and the training dummies start.
## - POND_RADIUS: everything closer to the centre is open floor at y = 0.
## - ENTRY_POINT, ENTRY_DIRECTION: foot of the mossy steps at the front left,
##   where the hero arrives, and the way into the room from there.
## - EXIT_POINT, EXIT_DIRECTION: start of the paved path out at the back right.
##   Sealed for now: `exit_seal` is the glowing veil and the rim wall blocks the
##   gap. To open it, hide the veil and remove the "ExitBlock" collision shape
##   of the "RimWall" body (a ramp up to the path is still to be added).
## - Marker3D children "PlayerSpawn", "Entry" and "Exit" mark the same spots.
## - make_environment(): the room's mood, for the scene's WorldEnvironment.
## - add_wader(body): rings spread on the water around that body as it moves.
##
## Angles below are degrees seen from above, clockwise: 0 is the far side
## (-Z, away from the game camera), 90 the right (+X), 180 the camera side (+Z).

const POND_RADIUS := 11.6
const RIM_OUTER := 12.5
const RIM_TOP := 0.45
const LEDGE_Y := 0.3
const WATER_Y := 0.04

const PLAYER_SPAWN := Vector3(0.0, 0.0, 6.0)
const DUMMY_SPOTS: Array[Vector3] = [Vector3(-5.0, 0.0, 0.0), Vector3(5.0, 0.0, 0.0), Vector3(0.0, 0.0, -2.0), Vector3(-1.2, 0.0, -6.0), Vector3(1.2, 0.0, -6.0)]

const ENTRY_ANGLE := 218.0
const ENTRY_POINT := Vector3(-6.77, 0.0, 8.67)
const ENTRY_DIRECTION := Vector3(0.616, 0.0, -0.788)
const EXIT_ANGLE := 42.0
const EXIT_POINT := Vector3(7.36, 0.0, -8.17)
const EXIT_DIRECTION := Vector3(0.669, 0.0, -0.743)

const CYAN := Color(0.3, 0.95, 0.95)
const VIOLET := Color(0.92, 0.42, 1.0)
const BLOSSOM_GLOW := Color(1.0, 0.45, 0.75)

## Lanterns: angle, distance from the centre, 0 = cyan or 1 = violet glow.
const LANTERNS: Array[Vector3] = [
	Vector3(318.0, 13.3, 0), Vector3(272.0, 13.4, 1), Vector3(240.0, 13.6, 1),
	Vector3(16.0, 13.3, 1), Vector3(58.0, 13.4, 0), Vector3(112.0, 13.3, 0),
]
## Pillars and the tree: angle, distance.
const PILLARS: Array[Vector2] = [Vector2(300.0, 14.9), Vector2(74.0, 14.7)]
const TREE_SPOT := Vector2(352.0, 13.7)
const RUNE_SPOT := Vector2(137.0, 15.2)
## Mushroom clusters: angle, distance, how many.
const MUSHROOMS: Array[Vector3] = [Vector3(150.0, 13.2, 10), Vector3(305.0, 13.7, 5), Vector3(27.0, 14.7, 6), Vector3(96.0, 13.3, 4)]

const BED_SHADER := preload("res://game/levels/blossom_pond/pond_bed.gdshader")
const WATER_SHADER := preload("res://game/levels/blossom_pond/pond_water.gdshader")
const GROUND_SHADER := preload("res://game/levels/blossom_pond/ledge_ground.gdshader")
const RUNE_SHADER := preload("res://game/levels/blossom_pond/rune_circle.gdshader")
const MOSS_ALBEDO_PATH := "res://assets/environment/pbr/blossom_pond/forest_moss/forest_moss_diffuse_4k.jpg"
const MOSS_NORMAL_PATH := "res://assets/environment/pbr/blossom_pond/forest_moss/forest_moss_normal_4k.jpg"
const MOSS_ROUGHNESS_PATH := "res://assets/environment/pbr/blossom_pond/forest_moss/forest_moss_roughness_4k.jpg"
const DRY_GRASS_ALBEDO_PATH := "res://assets/environment/pbr/blossom_pond/dry_grass/dry_grass_diffuse_4k.jpg"
const DRY_GRASS_NORMAL_PATH := "res://assets/environment/pbr/blossom_pond/dry_grass/dry_grass_normal_4k.jpg"
const DRY_GRASS_ROUGHNESS_PATH := "res://assets/environment/pbr/blossom_pond/dry_grass/dry_grass_roughness_4k.jpg"
const RIM_BLOCKS := 45
const RIPPLE_SLOTS := 16

var exit_seal: Node3D

var _water: ShaderMaterial
var _rain: GPUParticles3D
var _clock := 0.0
var _ripples := PackedVector4Array()
var _next_ripple := 0
var _waders: Array = []
var _wader_last: Array[Vector3] = []
var _wader_wait: Array[float] = []
## Spots the scattered dressing keeps clear of: [position, radius].
var _keep_clear: Array = []


func _ready() -> void:
	_ripples.resize(RIPPLE_SLOTS)
	_ripples.fill(Vector4(0.0, 0.0, -100.0, 0.0))
	_build_floor()
	_build_rim()
	_build_ledge()
	_build_entry()
	_build_exit()
	_build_landmarks()
	_build_dressing()
	_build_lights()
	_build_weather()
	_add_marker("PlayerSpawn", PLAYER_SPAWN)
	_add_marker("Entry", ENTRY_POINT)
	_add_marker("Exit", EXIT_POINT)


func _process(delta: float) -> void:
	_clock += delta
	_water.set_shader_parameter("clock", _clock)
	_update_waders(delta)
	var camera := get_viewport().get_camera_3d()
	if camera and _rain:
		# The rain only needs to cover what the camera sees.
		_rain.global_position = Vector3(camera.global_position.x, 9.0, camera.global_position.z - 13.0)


## Rings spread on the water around `body` whenever it moves (and gently while
## it stands still), as long as it is in the pond.
func add_wader(body: Node3D) -> void:
	_waders.append(body)
	_wader_last.append(body.global_position if body.is_inside_tree() else body.position)
	_wader_wait.append(randf_range(0.2, 1.5))


## The room's mood: dark teal night, mist that thickens down the cliffs, glow
## on anything bright (the effects rely on the same glow settings as before).
static func make_environment() -> Environment:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.06, 0.12, 0.13)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.36, 0.55, 0.6)
	env.ambient_light_energy = 0.55
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.glow_enabled = true
	env.glow_intensity = 0.9
	env.glow_bloom = 0.05
	env.glow_hdr_threshold = 0.9
	env.ssao_enabled = true
	env.ssil_enabled = true
	env.fog_enabled = true
	env.fog_light_color = Color(0.1, 0.19, 0.21)
	env.fog_density = 0.004
	env.fog_height = -0.8
	env.fog_height_density = 0.28
	env.volumetric_fog_enabled = true
	env.volumetric_fog_density = 0.008
	env.volumetric_fog_albedo = Color(0.62, 0.8, 0.84)
	env.volumetric_fog_anisotropy = 0.3
	env.volumetric_fog_length = 48.0
	env.volumetric_fog_ambient_inject = 0.4
	return env


# --- Pond --------------------------------------------------------------------

func _build_floor() -> void:
	# One flat slab under everything: the walkable floor, top at y = 0.
	var body := StaticBody3D.new()
	body.name = "Floor"
	body.collision_layer = PhysicsLayers.WORLD
	body.collision_mask = 0
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(60.0, 1.0, 60.0)
	shape.shape = box
	shape.position.y = -0.5
	body.add_child(shape)
	add_child(body)

	var bed := LevelMeshKit.Builder.new()
	bed.add_disc(Vector3.ZERO, RIM_OUTER - 0.3, Color.WHITE, 96)
	var bed_mat := _shader_material(BED_SHADER)
	if ResourceLoader.exists("res://assets/environment/pbr/blossom_pond/stone_albedo.jpg"):
		bed_mat.set_shader_parameter("stone_albedo", load("res://assets/environment/pbr/blossom_pond/stone_albedo.jpg"))
		bed_mat.set_shader_parameter("stone_normal", load("res://assets/environment/pbr/blossom_pond/stone_normal.png"))
		bed_mat.set_shader_parameter("use_pbr", 1.0)
	_add_mesh(bed.commit(), bed_mat, "PondBed")

	var water := LevelMeshKit.Builder.new()
	water.add_disc(Vector3(0.0, WATER_Y, 0.0), RIM_OUTER - 0.4, Color.WHITE, 96)
	_water = _shader_material(WATER_SHADER)
	_water.set_shader_parameter("pond_radius", POND_RADIUS)
	_water.set_shader_parameter("ripples", _ripples)
	var sheet := _add_mesh(water.commit(), _water, "Water")
	sheet.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _build_rim() -> void:
	# Carved blocks around the pond, with gaps for the steps and the path out.
	var stones := LevelMeshKit.Builder.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = 21
	var step := 360.0 / RIM_BLOCKS
	var mid := (POND_RADIUS + RIM_OUTER) * 0.5
	var depth := RIM_OUTER - POND_RADIUS
	for i in RIM_BLOCKS:
		var deg := ENTRY_ANGLE + (i + 0.5) * step
		if LevelMeshKit.angle_gap(deg, ENTRY_ANGLE) < step or LevelMeshKit.angle_gap(deg, EXIT_ANGLE) < step:
			continue
		var top := RIM_TOP + rng.randf_range(-0.05, 0.04)
		var size := Vector3(TAU * mid / RIM_BLOCKS - 0.05, top + 0.15, depth + rng.randf_range(-0.04, 0.08))
		var basis := Basis(Vector3.UP, -deg_to_rad(deg)) * Basis(Vector3.RIGHT, rng.randf_range(-0.04, 0.04)) * Basis(Vector3.BACK, rng.randf_range(-0.025, 0.025))
		var pos := LevelMeshKit.polar(deg, mid + rng.randf_range(-0.03, 0.03), (top - 0.15) * 0.5)
		stones.add_box(size, Transform3D(basis, pos), BlossomProps.STONE.darkened(rng.randf_range(0.0, 0.22)))
	# Taller end posts frame the two gaps.
	for gap in [ENTRY_ANGLE, EXIT_ANGLE]:
		for side in [-1.0, 1.0]:
			var deg: float = gap + side * step * 1.08
			var h := 0.85 if gap == EXIT_ANGLE else 0.7
			stones.add_box(Vector3(0.6, h + 0.15, depth + 0.1), Transform3D(Basis(Vector3.UP, -deg_to_rad(deg)), LevelMeshKit.polar(deg, mid, (h - 0.15) * 0.5)), BlossomProps.STONE.darkened(0.08))
			stones.add_box(Vector3(0.7, 0.1, depth + 0.2), Transform3D(Basis(Vector3.UP, -deg_to_rad(deg)), LevelMeshKit.polar(deg, mid, h + 0.05)), BlossomProps.STONE.darkened(0.15))
	_add_mesh(stones.commit(), BlossomProps.stone_material(), "RimStones")

	# The invisible wall on the rim: a closed ring, so nobody leaves the pond.
	var wall := StaticBody3D.new()
	wall.name = "RimWall"
	wall.collision_layer = PhysicsLayers.WORLD
	wall.collision_mask = 0
	var segments := 48
	var wall_r := POND_RADIUS + 0.45
	for i in segments:
		var deg := (i + 0.5) * 360.0 / segments
		var shape := CollisionShape3D.new()
		shape.name = "ExitBlock" if LevelMeshKit.angle_gap(deg, EXIT_ANGLE) < 360.0 / segments * 0.5 else "Wall%d" % i
		var box := BoxShape3D.new()
		box.size = Vector3(TAU * wall_r / segments + 0.3, 3.0, 0.9)
		shape.shape = box
		shape.transform = Transform3D(Basis(Vector3.UP, -deg_to_rad(deg)), LevelMeshKit.polar(deg, wall_r, 1.0))
		wall.add_child(shape)
	add_child(wall)


# --- Ledge, cliffs, entry and exit -------------------------------------------

func _build_ledge() -> void:
	var ground := LevelMeshKit.Builder.new()
	var cliff := LevelMeshKit.Builder.new()
	LevelMeshKit.ledge(ground, cliff, Vector3.ZERO, RIM_OUTER - 0.25, _ledge_outer, _ledge_height, 34.0, 5)
	var ground_material := _shader_material(GROUND_SHADER)
	ground_material.set_shader_parameter("path_start", Vector2(LevelMeshKit.polar(EXIT_ANGLE, 12.4).x, LevelMeshKit.polar(EXIT_ANGLE, 12.4).z))
	ground_material.set_shader_parameter("path_dir", Vector2(EXIT_DIRECTION.x, EXIT_DIRECTION.z))
	ground_material.set_shader_parameter("path_length", _ledge_outer(EXIT_ANGLE) - 12.4)
	var has_ground_pbr := false
	if ResourceLoader.exists(DRY_GRASS_ALBEDO_PATH) and ResourceLoader.exists(DRY_GRASS_NORMAL_PATH) and ResourceLoader.exists(DRY_GRASS_ROUGHNESS_PATH):
		ground_material.set_shader_parameter("grass_albedo", load(DRY_GRASS_ALBEDO_PATH))
		ground_material.set_shader_parameter("grass_normal", load(DRY_GRASS_NORMAL_PATH))
		ground_material.set_shader_parameter("grass_roughness", load(DRY_GRASS_ROUGHNESS_PATH))
		has_ground_pbr = true
	elif ResourceLoader.exists("res://assets/environment/pbr/blossom_pond/grass_albedo.jpg"):
		ground_material.set_shader_parameter("grass_albedo", load("res://assets/environment/pbr/blossom_pond/grass_albedo.jpg"))
		ground_material.set_shader_parameter("grass_normal", load("res://assets/environment/pbr/blossom_pond/grass_normal.png"))
		ground_material.set_shader_parameter("grass_roughness", load("res://assets/environment/pbr/blossom_pond/grass_roughness.png"))
		has_ground_pbr = true
	if ResourceLoader.exists(MOSS_ALBEDO_PATH) and ResourceLoader.exists(MOSS_NORMAL_PATH) and ResourceLoader.exists(MOSS_ROUGHNESS_PATH):
		ground_material.set_shader_parameter("moss_albedo", load(MOSS_ALBEDO_PATH))
		ground_material.set_shader_parameter("moss_normal", load(MOSS_NORMAL_PATH))
		ground_material.set_shader_parameter("moss_roughness", load(MOSS_ROUGHNESS_PATH))
		ground_material.set_shader_parameter("use_moss_pbr", 1.0)
		has_ground_pbr = true
	if ResourceLoader.exists("res://assets/environment/pbr/blossom_pond/stone_albedo.jpg"):
		ground_material.set_shader_parameter("stone_albedo", load("res://assets/environment/pbr/blossom_pond/stone_albedo.jpg"))
		ground_material.set_shader_parameter("stone_normal", load("res://assets/environment/pbr/blossom_pond/stone_normal.png"))
		ground_material.set_shader_parameter("stone_roughness", load("res://assets/environment/pbr/blossom_pond/stone_roughness.png"))
		has_ground_pbr = true
	if has_ground_pbr:
		ground_material.set_shader_parameter("use_pbr", 1.0)
	_add_mesh(ground.commit(), ground_material, "LedgeGround")
	_add_mesh(cliff.commit(), BlossomProps.cliff_material(), "Cliffs")


## How far the ledge reaches at each angle: wide on the left, a terrace for the
## path out at the back right, close to the drop on the right.
func _ledge_outer(deg: float) -> float:
	var r := 16.6
	r += 1.8 * _bump(deg, 295.0, 45.0)
	r += 4.6 * _bump(deg, EXIT_ANGLE, 16.0)
	r += 1.3 * _bump(deg, 0.0, 30.0)
	r += 2.0 * _bump(deg, ENTRY_ANGLE, 16.0)
	r -= 0.5 * _bump(deg, 115.0, 30.0)
	var a := deg_to_rad(deg)
	return r + sin(a * 7.0) * 0.35 + sin(a * 13.0 + 1.0) * 0.2


## Ground height: level next to the rim, sloping down behind the entry steps
## (the hero came up from below), with gentle bumps further out.
func _ledge_height(deg: float, r: float) -> float:
	var y := LEDGE_Y
	var at_steps := 1.0 - smoothstep(10.0, 22.0, LevelMeshKit.angle_gap(deg, ENTRY_ANGLE))
	y -= at_steps * (0.03 + 0.5 * clampf(r - 12.6, 0.0, 3.4))
	var t := clampf((r - 13.6) / 3.0, 0.0, 1.0) * (1.0 - at_steps)
	var a := deg_to_rad(deg)
	y += (sin(a * 9.0 + r * 1.3) + sin(r * 2.1 - a * 5.0)) * 0.05 * t
	return y


func _bump(deg: float, center: float, width: float) -> float:
	var d := LevelMeshKit.angle_gap(deg, center) / width
	return exp(-d * d)


func _ground_at(deg: float, r: float) -> Vector3:
	return LevelMeshKit.polar(deg, r, _ledge_height(deg, r))


func _build_entry() -> void:
	var steps := BlossomProps.steps(6, 2.6, 0.6, 0.3)
	steps.transform = Transform3D(BlossomProps.facing_out(ENTRY_ANGLE), LevelMeshKit.polar(ENTRY_ANGLE, 12.0, LEDGE_Y + 0.02))
	add_child(steps)
	_keep_clear.append([LevelMeshKit.polar(ENTRY_ANGLE, 13.8), 2.4])
	_keep_clear.append([LevelMeshKit.polar(ENTRY_ANGLE, 16.0), 2.2])


func _build_exit() -> void:
	# A threshold slab across the rim gap, then the paved path (painted on the
	# ground) out to the cliff edge, sealed by a glowing veil for now.
	var slab := LevelMeshKit.Builder.new()
	var step := 360.0 / RIM_BLOCKS
	var mid := (POND_RADIUS + RIM_OUTER) * 0.5
	slab.add_box(Vector3(TAU * mid * step * 2.0 / 360.0, LEDGE_Y + 0.17, RIM_OUTER - POND_RADIUS - 0.1), Transform3D(Basis(Vector3.UP, -deg_to_rad(EXIT_ANGLE)), LevelMeshKit.polar(EXIT_ANGLE, mid, (LEDGE_Y + 0.02 - 0.15) * 0.5)), BlossomProps.STONE.darkened(0.1))
	_add_mesh(slab.commit(), BlossomProps.stone_material(), "ExitThreshold")

	exit_seal = BlossomProps.seal(3.0, 1.9, VIOLET)
	exit_seal.transform = Transform3D(BlossomProps.facing_out(EXIT_ANGLE), LevelMeshKit.polar(EXIT_ANGLE, mid, LEDGE_Y))
	add_child(exit_seal)
	for r in [14.5, 17.0, 19.5]:
		_keep_clear.append([LevelMeshKit.polar(EXIT_ANGLE, r), 1.8])


# --- Landmarks ---------------------------------------------------------------

func _build_landmarks() -> void:
	var tree := BlossomProps.blossom_tree()
	tree.transform = Transform3D(BlossomProps.facing_in(TREE_SPOT.x), _ground_at(TREE_SPOT.x, TREE_SPOT.y))
	add_child(tree)
	_keep_clear.append([tree.position, 2.4])

	for i in PILLARS.size():
		var spot := PILLARS[i]
		var pillar := BlossomProps.pillar(4.4, i)
		pillar.transform = Transform3D(Basis(Vector3.UP, i * 0.7), _ground_at(spot.x, spot.y))
		add_child(pillar)
		_keep_clear.append([pillar.position, 1.4])

	for entry in LANTERNS:
		var glow := CYAN if entry.z < 0.5 else VIOLET
		var lantern := BlossomProps.lantern(glow)
		lantern.transform = Transform3D(BlossomProps.facing_in(entry.x), _ground_at(entry.x, entry.y))
		add_child(lantern)
		_add_light(lantern.position + Vector3(0.0, BlossomProps.LANTERN_FLAME_HEIGHT, 0.0), glow, 2.6, 7.5)
		_keep_clear.append([lantern.position, 0.9])

	var rune := MeshInstance3D.new()
	rune.name = "RuneCircle"
	var quad := PlaneMesh.new()
	quad.size = Vector2(3.6, 3.6)
	rune.mesh = quad
	rune.material_override = _shader_material(RUNE_SHADER)
	rune.position = _ground_at(RUNE_SPOT.x, RUNE_SPOT.y) + Vector3(0.0, 0.03, 0.0)
	rune.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(rune)
	_keep_clear.append([rune.position, 2.0])

	for i in MUSHROOMS.size():
		var spot := MUSHROOMS[i]
		var cluster := BlossomProps.mushrooms(int(spot.z), 900 + i, CYAN)
		cluster.transform = Transform3D(Basis(Vector3.UP, i * 1.9), _ground_at(spot.x, spot.y))
		add_child(cluster)
		_keep_clear.append([cluster.position, 0.8])


# --- Dressing ----------------------------------------------------------------

func _build_dressing() -> void:
	var rocks := LevelMeshKit.Builder.new()
	var plants := LevelMeshKit.Builder.new()
	var roots := LevelMeshKit.Builder.new()

	# Big rocks: outcrops on the left and behind the tree, boulders on the edges.
	# [angle, distance, size]
	var boulders := [
		[284.0, 17.6, Vector3(3.6, 2.6, 2.6)], [268.0, 17.9, Vector3(2.4, 1.6, 2.0)], [322.0, 17.6, Vector3(2.8, 2.0, 2.4)],
		[338.0, 17.2, Vector3(1.6, 1.1, 1.4)], [8.0, 17.9, Vector3(2.6, 1.7, 2.0)], [22.0, 16.8, Vector3(1.2, 0.8, 1.0)],
		[98.0, 15.8, Vector3(2.0, 1.2, 1.8)], [128.0, 15.6, Vector3(1.4, 0.9, 1.3)], [178.0, 12.95, Vector3(1.1, 0.75, 0.9)],
		[192.0, 15.4, Vector3(1.6, 0.9, 1.3)], [252.0, 16.2, Vector3(1.8, 1.1, 1.5)], [62.0, 19.6, Vector3(2.2, 1.3, 1.8)],
		[30.0, 19.8, Vector3(1.5, 0.9, 1.2)], [160.0, 15.9, Vector3(1.0, 0.6, 0.9)], [228.0, 17.2, Vector3(1.3, 0.8, 1.1)],
		[206.0, 16.6, Vector3(1.2, 0.7, 1.0)], [290.0, 13.6, Vector3(0.8, 0.5, 0.7)], [65.0, 13.5, Vector3(0.7, 0.45, 0.6)],
	]
	for i in boulders.size():
		var b: Array = boulders[i]
		var pos := _ground_at(b[0], b[1])
		var rock := BlossomProps.rock_model(i, b[2], 31 + i * 7)
		if rock != null:
			rock.position = pos - Vector3(0.0, 0.12, 0.0)
			add_child(rock)
		else:
			BlossomProps.add_rock(rocks, pos, b[2], 31 + i * 7)

	# Roots snaking from the tree and the pillars across the ground.
	var tree_base := _ground_at(TREE_SPOT.x, TREE_SPOT.y)
	BlossomProps.add_root(roots, tree_base + Vector3(-0.5, 0.1, -0.3), _ground_at(338.0, 16.4), 0.2, 3)
	BlossomProps.add_root(roots, tree_base + Vector3(0.6, 0.1, -0.4), _ground_at(8.0, 16.6), 0.18, 5)
	BlossomProps.add_root(roots, tree_base + Vector3(0.7, 0.1, 0.1), _ground_at(12.0, 13.2), 0.14, 8)
	for spot in PILLARS:
		var base := _ground_at(spot.x, spot.y)
		BlossomProps.add_root(roots, base + Vector3(0.4, 0.2, 0.3), _ground_at(spot.x + 7.0, spot.y - 1.4), 0.12, int(spot.x))
		BlossomProps.add_root(roots, base + Vector3(-0.4, 0.2, -0.2), _ground_at(spot.x - 6.0, spot.y + 1.6), 0.1, int(spot.x) + 1)

	# Ferns hugging the lanterns, and a scatter of grass, ferns and stones.
	for entry in LANTERNS:
		BlossomProps.add_fern(plants, _ground_at(entry.x + 3.5, entry.y + 0.5), 1.1, int(entry.x))
		BlossomProps.add_grass(plants, _ground_at(entry.x - 2.8, entry.y + 0.3), 1.0, int(entry.x) + 3)
	var rng := RandomNumberGenerator.new()
	rng.seed = 1234
	var placed := 0
	var tries := 0
	while placed < 90 and tries < 600:
		tries += 1
		var deg := rng.randf() * 360.0
		var r := rng.randf_range(12.9, _ledge_outer(deg) - 0.5)
		var spot := _ground_at(deg, r)
		if not _is_clear(spot):
			continue
		placed += 1
		var roll := rng.randf()
		if roll < 0.45:
			BlossomProps.add_grass(plants, spot, rng.randf_range(0.8, 1.4), placed)
		elif roll < 0.72:
			BlossomProps.add_fern(plants, spot, rng.randf_range(0.7, 1.2), placed)
		else:
			var s := rng.randf_range(0.25, 0.7)
			BlossomProps.add_rock(rocks, spot, Vector3(s * 1.2, s * 0.7, s), 500 + placed)
	_add_mesh(rocks.commit(), BlossomProps.material(0.5), "Rocks")
	_add_mesh(plants.commit(), BlossomProps.leaf_material(), "Plants")
	_add_mesh(roots.commit(), BlossomProps.material(0.2, Color(0.6, 0.5, 0.6), 0.15), "Roots")

	# Dark trees framing the edges, low gnarled branches near the camera side.
	# [angle, distance, height]
	var trees := [
		[262.0, 18.3, 6.0], [283.0, 19.4, 7.5], [244.0, 18.0, 4.2], [330.0, 19.2, 5.0],
		[94.0, 16.9, 5.0], [120.0, 16.6, 4.2], [200.0, 16.4, 2.0], [158.0, 16.0, 1.8], [143.0, 16.9, 2.6],
	]
	for i in trees.size():
		var t: Array = trees[i]
		var dark := BlossomProps.dark_tree(t[2], 60 + i * 13)
		dark.position = _ground_at(t[0], t[1])
		add_child(dark)

	# Cloud banks in the drop beyond the cliffs, spilling over the end of the path.
	# [angle, distance, height, size]
	var clouds := [
		[40.0, 23.2, -1.2, Vector3(6.0, 1.8, 3.5)], [54.0, 21.0, -2.0, Vector3(4.5, 1.6, 3.0)],
		[76.0, 19.4, -2.6, Vector3(5.0, 1.6, 3.0)], [102.0, 18.6, -3.0, Vector3(5.0, 1.6, 3.0)],
		[128.0, 18.4, -3.4, Vector3(4.5, 1.5, 3.0)], [18.0, 20.6, -2.6, Vector3(5.0, 1.6, 3.0)],
		[348.0, 20.4, -3.2, Vector3(5.5, 1.7, 3.2)], [318.0, 21.0, -3.6, Vector3(5.0, 1.6, 3.0)],
		[285.0, 21.2, -4.0, Vector3(5.0, 1.6, 3.0)],
	]
	for i in clouds.size():
		var c: Array = clouds[i]
		var bank := BlossomProps.cloud(c[3], 700 + i)
		bank.transform = Transform3D(BlossomProps.facing_in(c[0]), LevelMeshKit.polar(c[0], c[1], c[2]))
		add_child(bank)


func _is_clear(spot: Vector3) -> bool:
	for entry in _keep_clear:
		var at: Vector3 = entry[0]
		if Vector2(spot.x - at.x, spot.z - at.z).length() < entry[1]:
			return false
	return true


# --- Light and weather -------------------------------------------------------

func _build_lights() -> void:
	# Cool moonlight from behind the tree: rim-lights everyone from the back.
	var moon := DirectionalLight3D.new()
	moon.name = "Moon"
	moon.rotation_degrees = Vector3(-50.0, 165.0, 0.0)
	moon.light_color = Color(0.62, 0.72, 0.98)
	moon.light_energy = 0.55
	# No moon glare on the glossy water: it washed out the middle of the pond.
	moon.light_specular = 0.0
	moon.shadow_enabled = true
	moon.directional_shadow_max_distance = 45.0
	add_child(moon)

	# Pink glow under the canopy, falling on the far side of the pond.
	var tree := _ground_at(TREE_SPOT.x, TREE_SPOT.y)
	_add_light(tree + Vector3(0.0, 4.2, 2.0), BLOSSOM_GLOW, 0.9, 9.0)
	# Faint cyan from the mushrooms near the front.
	_add_light(_ground_at(MUSHROOMS[0].x, MUSHROOMS[0].y) + Vector3(0.0, 0.6, 0.0), CYAN, 1.0, 3.5)


func _build_weather() -> void:
	# Rain: thin streaks around whatever the camera sees.
	_rain = GPUParticles3D.new()
	_rain.name = "Rain"
	_rain.amount = 700
	_rain.lifetime = 0.65
	_rain.preprocess = 1.0
	_rain.local_coords = false
	_rain.visibility_aabb = AABB(Vector3(-20.0, -14.0, -14.0), Vector3(40.0, 26.0, 28.0))
	var rain_motion := ParticleProcessMaterial.new()
	rain_motion.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	rain_motion.emission_box_extents = Vector3(18.0, 1.0, 12.0)
	rain_motion.direction = Vector3(0.06, -1.0, 0.04)
	rain_motion.spread = 2.0
	rain_motion.initial_velocity_min = 17.0
	rain_motion.initial_velocity_max = 20.0
	rain_motion.gravity = Vector3(0.0, -6.0, 0.0)
	_rain.process_material = rain_motion
	var streak := QuadMesh.new()
	streak.size = Vector2(0.025, 0.7)
	streak.material = _sprite_material(Color(0.6, 0.8, 0.9, 0.16), _gradient_texture(false), true)
	_rain.draw_pass_1 = streak
	_rain.position = Vector3(0.0, 9.0, -7.0)
	add_child(_rain)

	# Petals: a steady fall from the canopy, and a lighter one over the pond.
	var tree := _ground_at(TREE_SPOT.x, TREE_SPOT.y)
	_add_petals("PetalsTree", tree + Vector3(-0.5, 5.4, 2.4), Vector3(6.0, 1.2, 2.2), 110, 8.0)
	_add_petals("PetalsPond", Vector3(0.0, 6.0, 0.0), Vector3(11.0, 1.0, 10.0), 40, 9.0)

	# Low mist along the cliff edges and over the drop.
	var mists := [
		[42.0, 21.0, Vector3(9.0, 3.0, 6.0)], [95.0, 18.0, Vector3(10.0, 3.0, 5.0)], [350.0, 19.0, Vector3(12.0, 3.0, 5.0)],
		[285.0, 19.5, Vector3(10.0, 3.0, 5.0)], [180.0, 17.5, Vector3(12.0, 2.5, 4.0)], [235.0, 18.0, Vector3(8.0, 2.5, 4.0)],
	]
	for m in mists:
		var fog := FogVolume.new()
		fog.shape = RenderingServer.FOG_VOLUME_SHAPE_ELLIPSOID
		fog.size = m[2]
		var fog_material := FogMaterial.new()
		fog_material.density = 0.35
		fog_material.albedo = Color(0.55, 0.7, 0.74)
		fog_material.edge_fade = 0.6
		fog.material = fog_material
		fog.transform = Transform3D(BlossomProps.facing_in(m[0]), LevelMeshKit.polar(m[0], m[1], -0.4))
		add_child(fog)


func _add_petals(petal_name: String, center: Vector3, extents: Vector3, amount: int, lifetime: float) -> void:
	var petals := GPUParticles3D.new()
	petals.name = petal_name
	petals.amount = amount
	petals.lifetime = lifetime
	petals.preprocess = lifetime
	petals.randomness = 0.5
	petals.visibility_aabb = AABB(Vector3(-16.0, -8.0, -16.0), Vector3(32.0, 12.0, 32.0))
	var motion := ParticleProcessMaterial.new()
	motion.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	motion.emission_box_extents = extents
	motion.direction = Vector3(0.3, -0.2, 1.0)
	motion.spread = 40.0
	motion.initial_velocity_min = 0.1
	motion.initial_velocity_max = 0.4
	motion.gravity = Vector3(0.12, -0.2, 0.22)
	motion.angle_min = 0.0
	motion.angle_max = 360.0
	motion.angular_velocity_min = -120.0
	motion.angular_velocity_max = 120.0
	motion.scale_min = 0.7
	motion.scale_max = 1.3
	motion.turbulence_enabled = true
	motion.turbulence_noise_strength = 1.2
	motion.turbulence_noise_scale = 3.0
	motion.turbulence_influence_min = 0.04
	motion.turbulence_influence_max = 0.12
	petals.process_material = motion
	var petal := QuadMesh.new()
	petal.size = Vector2(0.14, 0.085)
	petal.material = _sprite_material(Color(1.0, 0.64, 0.84, 0.95), _gradient_texture(true), false)
	petals.draw_pass_1 = petal
	petals.position = center
	add_child(petals)


# --- Helpers -----------------------------------------------------------------

func _update_waders(delta: float) -> void:
	for i in _waders.size():
		var body = _waders[i]
		if not is_instance_valid(body) or not body.is_inside_tree():
			continue
		var pos: Vector3 = body.global_position
		var flat := Vector2(pos.x, pos.z)
		if flat.length() > POND_RADIUS - 0.2:
			continue
		var moved := Vector2(pos.x - _wader_last[i].x, pos.z - _wader_last[i].z).length()
		_wader_wait[i] -= delta
		if moved > 0.8:
			_add_ripple(flat, 1.0)
		elif _wader_wait[i] <= 0.0:
			_add_ripple(flat, 0.45)
		else:
			continue
		_wader_last[i] = pos
		_wader_wait[i] = randf_range(1.6, 2.4)


func _add_ripple(at: Vector2, strength: float) -> void:
	_ripples[_next_ripple] = Vector4(at.x, at.y, _clock, strength)
	_next_ripple = (_next_ripple + 1) % RIPPLE_SLOTS
	_water.set_shader_parameter("ripples", _ripples)


func _add_light(pos: Vector3, color: Color, energy: float, light_range: float) -> OmniLight3D:
	var light := OmniLight3D.new()
	light.light_color = color
	light.light_energy = energy
	light.omni_range = light_range
	light.position = pos
	add_child(light)
	return light


func _add_mesh(mesh: Mesh, material: Material, mesh_name: String) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.name = mesh_name
	node.mesh = mesh
	node.material_override = material
	add_child(node)
	return node


func _add_marker(marker_name: String, pos: Vector3) -> void:
	var marker := Marker3D.new()
	marker.name = marker_name
	marker.position = pos
	add_child(marker)


func _shader_material(shader: Shader) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = shader
	return mat


## Unshaded camera-facing sprite for particles (rain streaks, petals).
func _sprite_material(color: Color, texture: Texture2D, additive: bool) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	if additive:
		mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	mat.albedo_color = color
	mat.albedo_texture = texture
	return mat


## A soft round dot (petals) or a streak that fades at both ends (rain).
func _gradient_texture(dot: bool) -> GradientTexture2D:
	var tex := GradientTexture2D.new()
	tex.width = 32
	tex.height = 32
	var gradient := Gradient.new()
	if dot:
		tex.fill = GradientTexture2D.FILL_RADIAL
		tex.fill_from = Vector2(0.5, 0.5)
		tex.fill_to = Vector2(1.0, 0.5)
		gradient.offsets = PackedFloat32Array([0.0, 0.7, 1.0])
		gradient.colors = PackedColorArray([Color(1, 1, 1, 1), Color(1, 1, 1, 1), Color(1, 1, 1, 0)])
	else:
		tex.fill_from = Vector2(0.5, 0.0)
		tex.fill_to = Vector2(0.5, 1.0)
		gradient.offsets = PackedFloat32Array([0.0, 0.5, 1.0])
		gradient.colors = PackedColorArray([Color(1, 1, 1, 0), Color(1, 1, 1, 1), Color(1, 1, 1, 0)])
	tex.gradient = gradient
	return tex
