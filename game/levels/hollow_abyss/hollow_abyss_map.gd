class_name HollowAbyssMap
extends Node3D
## The Hollow Abyss region map, built to the user's Stitch zone map (R-9:
## art/environment/hollow_abyss/reference/hollow_abyss_connected_zone_map_overview/).
## The four rooms run west to east, as the sheet draws them, so the game camera
## (looking north) sees the sheet's layout:
##   1 Start Room     ruined stone walls with arches, the start point, two chests
##   2 Corridor       one winding stone path, broken pillars, two enemy packs
##   3 Gauntlet Room  octagonal and walled; glowing rune doors in the north and
##                    south walls are the gauntlet triggers; four enemy packs
##   4 Boss Arena     round platform ringed by gothic arches, cyan flames on the
##                    rim, the boss in the middle
## Floors and walls follow the art and texture board: its palette, the cracked
## stone floor with roots, the glowing cyan runes and rim light against deep
## shadow. Props are stand-ins until the E-2 models exist (HollowAbyssProps).
##
## Room API (for the run, Systems and the screenshot tour):
## - PLAYER_SPAWN, BOSS_SPAWN, REGION_PORTAL_SPOT, ROOM_CENTERS
## - corridor_pack_spots(), gauntlet_pack_spots(): enemy pack centres
## - in_gauntlet_trigger(pos), in_gauntlet_room(pos), in_boss_arena(pos)
## - set_gauntlet_sealed(), set_boss_path_open(), set_boss_sealed(),
##   set_rune_doors_state(), show_region_portal()
## - prop_slots(): every prop slot. Each becomes a Marker3D named
##   prop_<id>_<nn> under the child node "Props".

const SURFACE_SHADER := preload("res://game/levels/hollow_abyss/abyss_surface.gdshader")
const RUNE_SHADER := preload("res://core/feel/shaders/rune_circle.gdshader")

const TEX_FLOOR := preload("res://assets/environment/hollow_abyss/textures/abyss_cracked_floor_albedo.png")
const TEX_WALL := preload("res://assets/environment/hollow_abyss/textures/abyss_wall_masonry_albedo.png")
const TEX_RUNES := preload("res://assets/environment/hollow_abyss/textures/abyss_rune_mask.png")

const TEX_DARK_ROCK_ALBEDO := preload("res://assets/environment/pbr/hollow_abyss/dark_rock_albedo.jpg")
const TEX_DARK_ROCK_NORMAL := preload("res://assets/environment/pbr/hollow_abyss/dark_rock_normal.png")
const TEX_DARK_ROCK_ROUGHNESS := preload("res://assets/environment/pbr/hollow_abyss/dark_rock_roughness.png")
const TEX_ROCK_WALL_NORMAL := preload("res://assets/environment/pbr/hollow_abyss/rock_wall_normal.png")
const TEX_ROCK_WALL_ROUGHNESS := preload("res://assets/environment/pbr/hollow_abyss/rock_wall_roughness.png")
const TEX_MOSS_ALBEDO := preload("res://assets/environment/pbr/blossom_pond/forest_moss/forest_moss_diffuse_4k.jpg")
const TEX_MOSS_NORMAL := preload("res://assets/environment/pbr/blossom_pond/forest_moss/forest_moss_normal_4k.jpg")

## Palette from the art and texture board.
const ABYSS_BLACK := Color("0f141a")
const DARK_TEAL := Color("154245")
const SLATE := Color("4e626b")
const ELECTRIC_CYAN := Color("2cfcf9")
const TOXIC_VIOLET := Color("b755f8")
## Kept for callers of the older map (enemy portal colours in the run).
const TEAL_FLAME := ELECTRIC_CYAN
const VIOLET_GLOW := TOXIC_VIOLET

# --- Layout (metres; Stitch gives no sizes, so these are placeholders) -----------

const ROW_Z := -44.0
const START_CENTER := Vector3(-51.0, 0.0, -44.0)
const GAUNTLET_CENTER := Vector3(0.0, 0.0, -44.0)
const ARENA_CENTER := Vector3(32.0, 0.0, -44.0)

const CORRIDOR_X0 := -39.1
const CORRIDOR_X1 := -11.6
const CORRIDOR_WIDTH := 9.0
## How far the path swings north, then south (the sheet's winding path).
const CORRIDOR_SWAY := 5.0

const GAUNTLET_INRADIUS := 11.0
const GAUNTLET_WALL := 1.2
const GAUNTLET_GAP := 6.0
const DOOR_GAP := 2.8
const TRIGGER_RADIUS := 3.0
const NORTH_TRIGGER := Vector3(0.0, 0.0, -52.5)
const SOUTH_TRIGGER := Vector3(0.0, 0.0, -35.5)

const ARENA_RADIUS := 15.2
const ARENA_WALK_RADIUS := 14.4
const ARENA_ENTRY_HALF_DEG := 14.0
const ARENA_TRIGGER_RADIUS := 11.5

const PLAYER_SPAWN := Vector3(-56.5, 0.0, -42.5)
const BOSS_SPAWN := ARENA_CENTER
const REGION_PORTAL_SPOT := Vector3(32.0, 0.0, -54.5)
const ROOM_CENTERS := {
	&"start_room": START_CENTER,
	&"corridor": Vector3(-25.4, 0.0, -44.0),
	&"gauntlet_room": GAUNTLET_CENTER,
	&"boss_arena": ARENA_CENTER,
}

enum RuneDoors { IDLE, ACTIVE, SPENT }

var _mat_floor: ShaderMaterial
var _mat_wall: ShaderMaterial
var _mat_cliff: ShaderMaterial
var _mat_trim: ShaderMaterial
var _mat_rune_door: ShaderMaterial
var _mat_rune_ring: ShaderMaterial
var _mat_void: StandardMaterial3D
var _door_circles: Array[ShaderMaterial] = []

var _props_root: Node3D
var _prop_counts := {}
var _gauntlet_gate: Array = []
var _boss_path_gate: Array = []
var _boss_gate: Array = []
var _region_portal: Node3D


static func make_environment() -> Environment:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = ABYSS_BLACK.darkened(0.25)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.22, 0.4, 0.42)
	env.ambient_light_energy = 0.42
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.ssao_enabled = true
	env.ssao_radius = 1.3
	env.ssao_intensity = 1.75
	env.ssao_power = 1.5
	env.glow_enabled = true
	env.glow_intensity = 0.85
	env.glow_bloom = 0.05
	env.glow_hdr_threshold = 0.9
	env.fog_enabled = true
	env.fog_light_color = Color(0.04, 0.1, 0.11)
	env.fog_density = 0.012
	env.volumetric_fog_enabled = true
	env.volumetric_fog_density = 0.015
	env.volumetric_fog_albedo = Color(0.10, 0.24, 0.28)
	env.volumetric_fog_emission = Color(0.015, 0.04, 0.05)
	env.volumetric_fog_length = 42.0
	return env


# --- Room API ------------------------------------------------------------------

## The corridor's centre line, t = 0 at the Start Room, 1 at the Gauntlet Room.
static func corridor_point(t: float) -> Vector3:
	var x := lerpf(CORRIDOR_X0, CORRIDOR_X1, t)
	var z := ROW_Z - CORRIDOR_SWAY * sin(TAU * t) * sin(PI * t)
	return Vector3(x, 0.0, z)


## Unit vector across the corridor at t, pointing to its north side.
static func corridor_side(t: float) -> Vector3:
	var a := corridor_point(maxf(t - 0.01, 0.0))
	var b := corridor_point(minf(t + 0.01, 1.0))
	var tangent := (b - a).normalized()
	return Vector3(tangent.z, 0.0, -tangent.x)


## The Corridor's two pack centres: the first north of the path, the second south.
static func corridor_pack_spots() -> Array[Vector3]:
	return [
		corridor_point(0.36) + corridor_side(0.36) * 1.4,
		corridor_point(0.66) - corridor_side(0.66) * 1.4,
	]


## The Gauntlet Room's four pack spots (north-west, north-east, south-west, south-east).
static func gauntlet_pack_spots() -> Array[Vector3]:
	var c := GAUNTLET_CENTER
	return [c + Vector3(-5.0, 0.0, -5.0), c + Vector3(5.0, 0.0, -5.0), c + Vector3(-5.0, 0.0, 5.0), c + Vector3(5.0, 0.0, 5.0)]


## True on the floor rune in front of either rune door (the gauntlet triggers).
static func in_gauntlet_trigger(pos: Vector3) -> bool:
	return _flat_distance(pos, NORTH_TRIGGER) <= TRIGGER_RADIUS or _flat_distance(pos, SOUTH_TRIGGER) <= TRIGGER_RADIUS


static func in_gauntlet_room(pos: Vector3) -> bool:
	return _flat_distance(pos, GAUNTLET_CENTER) < GAUNTLET_INRADIUS - 0.5


## True once the player is well inside the arena (the entry seal is behind them).
static func in_boss_arena(pos: Vector3) -> bool:
	return _flat_distance(pos, ARENA_CENTER) < ARENA_TRIGGER_RADIUS


static func _flat_distance(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


## Closes the Gauntlet Room's corridor entrance (behind the player) while the waves run.
func set_gauntlet_sealed(sealed: bool) -> void:
	_set_gate(_gauntlet_gate, sealed)


## The Gauntlet Room's east exit to the Boss Arena; closed until the gauntlet is won.
func set_boss_path_open(open: bool) -> void:
	_set_gate(_boss_path_gate, not open)


## Closes the Boss Arena's entrance behind the player during the boss fight.
func set_boss_sealed(sealed: bool) -> void:
	_set_gate(_boss_gate, sealed)


## Rune doors pulse while waiting, burn bright during the waves, dim once spent.
func set_rune_doors_state(state: RuneDoors) -> void:
	var energy: float = [1.8, 3.6, 0.45][state]
	var pulse: float = [1.0, 0.0, 0.0][state]
	_mat_rune_door.set_shader_parameter("rune_energy", energy)
	_mat_rune_door.set_shader_parameter("rune_pulse", pulse)
	for m in _door_circles:
		m.set_shader_parameter("fade", [0.7, 1.0, 0.18][state])


func show_region_portal() -> void:
	if _region_portal:
		_region_portal.visible = true


func _ready() -> void:
	_init_materials()
	_props_root = Node3D.new()
	_props_root.name = "Props"
	add_child(_props_root)
	_build_lights()
	_build_ground()
	_build_start_room()
	_build_corridor()
	_build_gauntlet_room()
	_build_bridge()
	_build_boss_arena()
	_build_gates()
	_place_props()
	_build_motes()


func _init_materials() -> void:
	_mat_floor = _surface_mat(
		TEX_FLOOR, 4.6, Color(0.64, 0.7, 0.73), 0.12,
		TEX_DARK_ROCK_NORMAL, TEX_DARK_ROCK_ROUGHNESS, 1.15, 1.6,
		0.38, 0.35
	)
	_mat_wall = _surface_mat(
		TEX_WALL, 3.4, Color(0.82, 0.92, 0.98), 0.4,
		TEX_ROCK_WALL_NORMAL, TEX_ROCK_WALL_ROUGHNESS, 1.3, 1.25,
		0.32, 0.38
	)
	_mat_cliff = _surface_mat(
		TEX_DARK_ROCK_ALBEDO, 5.5, Color(0.42, 0.52, 0.56), 0.22,
		TEX_DARK_ROCK_NORMAL, TEX_DARK_ROCK_ROUGHNESS, 1.45, 1.0,
		0.0, 0.35
	)
	_mat_trim = _surface_mat(
		TEX_WALL, 2.2, Color(0.62, 0.72, 0.76), 0.28,
		TEX_ROCK_WALL_NORMAL, TEX_ROCK_WALL_ROUGHNESS, 1.15, 1.3,
		0.26, 0.42
	)
	_mat_rune_door = _surface_mat(
		TEX_WALL, 2.0, Color(0.42, 0.5, 0.55), 0.2,
		TEX_ROCK_WALL_NORMAL, TEX_ROCK_WALL_ROUGHNESS, 1.1, 1.2,
		0.0, 0.35
	)
	_mat_rune_door.set_shader_parameter("rune_mask", TEX_RUNES)
	_mat_rune_door.set_shader_parameter("rune_uv_scale", Vector2(0.125, 1.0))
	_mat_rune_door.set_shader_parameter("rune_uv_offset", Vector2(0.125, 0.0))
	_mat_rune_ring = _surface_mat(
		TEX_FLOOR, 4.6, Color(0.5, 0.56, 0.58), 0.1,
		TEX_DARK_ROCK_NORMAL, TEX_DARK_ROCK_ROUGHNESS, 1.0, 1.6,
		0.0, 0.35
	)
	_mat_rune_ring.set_shader_parameter("rune_mask", TEX_RUNES)
	_mat_rune_ring.set_shader_parameter("rune_energy", 1.1)
	_mat_rune_ring.set_shader_parameter("rune_pulse", 0.6)
	_mat_void = StandardMaterial3D.new()
	_mat_void.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_mat_void.albedo_color = ABYSS_BLACK.darkened(0.4)


func _surface_mat(
	tex: Texture2D,
	tile: float,
	tint: Color,
	rim: float,
	normal_tex: Texture2D = null,
	roughness_tex: Texture2D = null,
	normal_scale: float = 1.0,
	pbr_uv_scale: float = 1.0,
	moss_strength: float = 0.0,
	moss_uv_scale: float = 0.35
) -> ShaderMaterial:
	var params := {
		"albedo_tex": tex,
		"tint": tint,
		"world_tile": tile,
		"rim_color": ELECTRIC_CYAN,
		"rim_color_b": TOXIC_VIOLET,
		"rim_strength": rim,
		"shadow_floor": 0.32,
		"normal_scale": normal_scale,
		"pbr_uv_scale": pbr_uv_scale,
		"moss_strength": moss_strength,
		"moss_uv_scale": moss_uv_scale,
		"moss_tint": Color(0.14, 0.44, 0.42),
	}
	if normal_tex != null:
		params["normal_tex"] = normal_tex
	if roughness_tex != null:
		params["roughness_tex"] = roughness_tex
	if moss_strength > 0.0:
		params["moss_albedo_tex"] = TEX_MOSS_ALBEDO
		params["moss_normal_tex"] = TEX_MOSS_NORMAL
	return FxKit.shader_material(SURFACE_SHADER, params)


func _build_lights() -> void:
	var moon := DirectionalLight3D.new()
	moon.light_color = Color(0.55, 0.8, 0.84)
	moon.light_energy = 0.75
	moon.shadow_enabled = true
	moon.rotation_degrees = Vector3(-52.0, 145.0, 0.0)
	add_child(moon)
	# Soft fill over the Corridor and the Gauntlet Room, which have few flames.
	for spot in [corridor_point(0.3), corridor_point(0.72), GAUNTLET_CENTER]:
		var fill := OmniLight3D.new()
		fill.light_color = Color(0.3, 0.75, 0.78)
		fill.light_energy = 1.1
		fill.omni_range = 13.0
		fill.shadow_enabled = false
		fill.position = spot + Vector3(0.0, 5.0, 0.0)
		add_child(fill)


## A single collision floor under the map. The ruins and vapour are visual only.
func _build_ground() -> void:
	_block(Vector3(-8.0, -0.5, ROW_Z), Vector3(118.0, 1.0, 40.0), 0.0, null, true)
	var plane := PlaneMesh.new()
	plane.size = Vector2(240.0, 140.0)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color("15424a")
	var haze := _mesh(plane, mat)
	haze.position = Vector3(-8.0, -14.0, ROW_Z)
	haze.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for i in 2:
		var mist := ShaderMaterial.new()
		mist.shader = preload("res://game/levels/hollow_abyss/abyss_vapor.gdshader")
		mist.set_shader_parameter("stratum", float(i))
		mist.render_priority = -11 + i
		var bank := _mesh(plane, mist)
		bank.position = Vector3(-8.0, -9.2 + i * 5.4, ROW_Z)
		bank.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_build_drowned_archive()


## R-9 archive and cathedral silhouettes, with broken galleries behind the
## walkable ruins. Keep everything on the camera side below the path.
func _build_drowned_archive() -> void:
	var b := LevelMeshKit.Builder.new()
	# Each origin marks the spring line of the first arch.
	_gallery(b, Vector3(-71, -3, -64), 0.08, 4)
	_gallery(b, Vector3(-40, -5.8, -59), -0.08, 3)
	_gallery(b, Vector3(-16, -2.1, -64), 0.2, 5)
	_gallery(b, Vector3(21, -4, -68), -0.14, 4)
	_gallery(b, Vector3(52, -3.8, -65), -1.42, 6)
	_gallery(b, Vector3(-71, -6, -56), -1.64, 4)
	_gallery(b, Vector3(-62, -7.4, -25), -0.12, 5)
	_gallery(b, Vector3(-19, -6.4, -30), -0.06, 4)
	_gallery(b, Vector3(16, -7.5, -23), 0.04, 5)

	# Lower, broken piers emerge between the galleries and the playable ledge.
	for pos: Vector3 in [
		Vector3(-66, -2, -47), Vector3(-60, -4, -31), Vector3(-36, -3, -57),
		Vector3(-25, -4, -55), Vector3(-19, -1, -52), Vector3(-31, -5, -39),
		Vector3(-8, -2, -58), Vector3(12, -3, -54), Vector3(21, -5, -60),
		Vector3(35, -3, -63), Vector3(47, -2, -56), Vector3(51, -5, -44),
		Vector3(49, -3, -35), Vector3(12, -4, -35), Vector3(38, -5, -25),
	]:
		_pier(b, pos, Basis(Vector3.UP, pos.x * 0.6))

	# Bake soft edge light and depth into one unshadowed mesh.
	for i in b.verts.size():
		var n := b.normals[i]
		var tint := b.colors[i] * (0.74 + 0.36 * n.y - 0.2 * n.x)
		b.colors[i] = tint.lerp(Color("1b6466"), smoothstep(2.0, 13.0, -b.verts[i].y))
	var stone := StandardMaterial3D.new()
	stone.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	stone.vertex_color_use_as_albedo = true
	stone.vertex_color_is_srgb = true
	var ruins := _mesh(b.commit(), stone)
	ruins.name = "DrownedArchive"
	ruins.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _pier(b: LevelMeshKit.Builder, top: Vector3, axis: Basis) -> void:
	var height := top.y + 15.0
	b.add_box(Vector3(1.48, height, 1.48),
		Transform3D(axis, top - Vector3.UP * height * 0.5), Color("132330"))
	b.add_box(Vector3(1.84, 0.4, 1.84), Transform3D(axis, top), Color("294249"))
	b.add_box(Vector3(1.68, 0.16, 1.68),
		Transform3D(axis, top - Vector3.UP * 0.57), Color("1e363b"))
	# Split roots hanging over the stone lip.
	for s: float in [-1.0, 1.0]:
		var path := PackedVector3Array()
		for j in 8:
			var t := j / 7.0
			var curl := sin(t * 6.0 + top.x + s)
			path.append(top + axis * Vector3(s * (0.35 + t * 1.7) + curl * 0.45,
				0.21 - t * t * 5.0, 0.28 + t * 2.4 + 0.27 * curl))
		b.add_tube(path, PackedFloat32Array([0.25, 0.21, 0.2, 0.16, 0.13, 0.1, 0.06, 0.01]), ABYSS_BLACK, 5)


func _gallery(b: LevelMeshKit.Builder, origin: Vector3, yaw: float, bays: int) -> void:
	var axis := Basis(Vector3.UP, yaw)
	for i in bays + 1:
		var pos := origin + axis.x * (i * 6.0)
		_pier(b, pos, axis)
		if i % 3 == 0:
			b.add_cylinder(0.05, 0.78, 2.5, Transform3D(axis, pos + Vector3.UP * 1.38), Color("12252a"), 4)
		if i == bays:
			break
		for s: float in [-1.0, 1.0]:
			var last := pos + axis.x * (3.0 + s * 3.0)
			# The final span of each gallery has collapsed into the chasm.
			var pieces := 1 if i == bays - 1 else 5
			for step in range(1, pieces + 1):
				var t := step * 0.2
				var point := pos + axis * Vector3(3.0 + s * 3.0 * (1.0 - t * t), 4.2 * t, 0)
				var delta := point - last
				var angle := atan2(-delta.dot(axis.x), delta.y)
				b.add_box(Vector3(0.72, delta.length() + 0.24, 1.02),
					Transform3D(axis * Basis(Vector3.BACK, angle), (point + last) * 0.5), Color("193239"))
				last = point


# --- 1 Start Room ----------------------------------------------------------------
# Interior x -61.8..-39.6, z -54..-33.4. Tall ruined walls north and west with
# arches (vine archway slots), an open cliff edge south, the Corridor east.

func _build_start_room() -> void:
	_platform_rect(Vector3(-51.0, 0.0, -44.2), Vector2(24.0, 22.4), 11)
	# North wall with two arches (x -55 and -47), west wall with one (z -44).
	_ruined_wall(Vector3(-63.0, 0.0, -54.6), Vector3(-56.5, 0.0, -54.6), 3.6, 1)
	_ruined_wall(Vector3(-53.5, 0.0, -54.6), Vector3(-48.5, 0.0, -54.6), 3.6, 2)
	_ruined_wall(Vector3(-45.5, 0.0, -54.6), Vector3(-39.0, 0.0, -54.6), 3.6, 3)
	_block(Vector3(-51.0, 2.0, -54.6), Vector3(24.0, 4.0, 1.2), 0.0, null, true)
	_ruined_wall(Vector3(-62.4, 0.0, -55.2), Vector3(-62.4, 0.0, -45.5), 3.6, 4)
	_ruined_wall(Vector3(-62.4, 0.0, -42.5), Vector3(-62.4, 0.0, -33.2), 3.2, 5)
	_block(Vector3(-62.4, 2.0, -44.2), Vector3(1.2, 4.0, 22.4), 0.0, null, true)
	for dark in [[Vector3(-55.0, 1.4, -55.15), Vector3(1.9, 2.8, 0.1), 0.0], [Vector3(-47.0, 1.4, -55.15), Vector3(1.9, 2.8, 0.1), 0.0], [Vector3(-62.95, 1.4, -44.0), Vector3(0.1, 2.8, 1.9), 0.0]]:
		_block(dark[0], dark[1], dark[2], _mat_void, false)
	# Low broken wall stubs along the south cliff edge (low, so they never hide anyone).
	for stub in [[-61.0, -58.2], [-55.4, -53.6], [-49.0, -46.4], [-43.0, -41.6]]:
		_ruined_wall(Vector3(stub[0], 0.0, -33.6), Vector3(stub[1], 0.0, -33.6), 0.9, int(stub[0]))
	_block(Vector3(-51.0, 2.0, -33.2), Vector3(24.0, 4.0, 0.7), 0.0, null, true)
	# East side: tall corner north of the Corridor mouth, low stub south of it.
	_ruined_wall(Vector3(-39.6, 0.0, -55.2), Vector3(-39.6, 0.0, -48.9), 3.4, 6)
	_block(Vector3(-39.6, 2.0, -52.05), Vector3(1.0, 4.0, 6.3), 0.0, null, true)
	_ruined_wall(Vector3(-39.6, 0.0, -39.1), Vector3(-39.6, 0.0, -33.4), 1.0, 7)
	_block(Vector3(-39.6, 2.0, -36.25), Vector3(1.0, 4.0, 5.7), 0.0, null, true)


# --- 2 Corridor --------------------------------------------------------------------
# One winding stone path over the abyss, edged by invisible walls.

func _build_corridor() -> void:
	var top := LevelMeshKit.Builder.new()
	var cliff := LevelMeshKit.Builder.new()
	var samples := 48
	var prev_l := -1
	var prev_r := -1
	var prev_cl := -1
	var prev_cr := -1
	for i in samples + 1:
		var t := float(i) / samples
		var p := corridor_point(t) + Vector3(0.0, 0.012, 0.0)
		var side := corridor_side(t)
		var fade := clampf(minf(t, 1.0 - t) * 12.0, 0.0, 1.0)
		var hl := CORRIDOR_WIDTH * 0.5 + (0.55 + 0.3 * sin(t * 37.0) + 0.18 * sin(t * 91.0)) * fade + 0.15
		var hr := CORRIDOR_WIDTH * 0.5 + (0.55 + 0.3 * sin(t * 29.0 + 1.3) + 0.18 * sin(t * 77.0)) * fade + 0.15
		var lp := p + side * hl
		var rp := p - side * hr
		var li := top.add_vertex(lp, Vector3.UP, Color.WHITE)
		var ri := top.add_vertex(rp, Vector3.UP, Color.WHITE)
		# Cliff faces drop from both edges, leaning in as they go down.
		var cl_top := cliff.add_vertex(lp, side, Color.WHITE)
		cliff.add_vertex(lp - side * 1.6 + Vector3(0.0, -7.0, 0.0), side, Color.WHITE.darkened(0.5))
		var cr_top := cliff.add_vertex(rp, -side, Color.WHITE)
		cliff.add_vertex(rp + side * 1.6 + Vector3(0.0, -7.0, 0.0), -side, Color.WHITE.darkened(0.5))
		if i > 0:
			top.add_triangle(prev_l, prev_r, li)
			top.add_triangle(prev_r, ri, li)
			cliff.add_triangle(prev_cl, prev_cl + 1, cl_top)
			cliff.add_triangle(prev_cl + 1, cl_top + 1, cl_top)
			cliff.add_triangle(prev_cr, prev_cr + 1, cr_top)
			cliff.add_triangle(prev_cr + 1, cr_top + 1, cr_top)
		prev_l = li
		prev_r = ri
		prev_cl = cl_top
		prev_cr = cr_top
	_mesh(top.commit(), _mat_floor)
	_mesh(cliff.commit(), _mat_cliff)

	# Invisible edges along both sides of the walkable path.
	var steps := 24
	for side_sign: float in [1.0, -1.0]:
		for i in steps:
			var t0 := float(i) / steps
			var t1 := float(i + 1) / steps
			var a := corridor_point(t0) + corridor_side(t0) * side_sign * (CORRIDOR_WIDTH * 0.5 + 0.35)
			var b := corridor_point(t1) + corridor_side(t1) * side_sign * (CORRIDOR_WIDTH * 0.5 + 0.35)
			var d := b - a
			_block((a + b) * 0.5 + Vector3(0.0, 2.0, 0.0), Vector3(d.length() + 0.3, 4.0, 0.7), rad_to_deg(atan2(-d.z, d.x)), null, true)


# --- 3 Gauntlet Room ---------------------------------------------------------------
# A regular octagon, flat sides facing the compass points. Corridor entrance in
# the west side, exit to the Boss Arena in the east side, rune doors north and
# south. The south walls are lower than the north ones so they never hide the
# player from the camera.

func _build_gauntlet_room() -> void:
	var c := GAUNTLET_CENTER
	var r_in := GAUNTLET_INRADIUS
	var corner_r := (r_in + GAUNTLET_WALL) / cos(PI / 8.0)
	var slab := MeshInstance3D.new()
	var oct := CylinderMesh.new()
	oct.top_radius = corner_r
	oct.bottom_radius = corner_r
	oct.height = 0.6
	oct.radial_segments = 8
	oct.rings = 1
	slab.mesh = oct
	slab.position = c + Vector3(0.0, -0.3, 0.0)
	slab.rotation.y = PI / 8.0
	slab.material_override = _mat_floor
	add_child(slab)
	var plinth := MeshInstance3D.new()
	var pm := CylinderMesh.new()
	pm.top_radius = corner_r - 0.2
	pm.bottom_radius = corner_r - 1.8
	pm.height = 7.0
	pm.radial_segments = 8
	pm.rings = 1
	plinth.mesh = pm
	plinth.position = c + Vector3(0.0, -4.1, 0.0)
	plinth.rotation.y = PI / 8.0
	plinth.material_override = _mat_cliff
	add_child(plinth)

	# The inner octagon outline on the floor, as on the zone map.
	var inner := 5.2
	var inner_side := 2.0 * inner * tan(PI / 8.0)
	for k in 8:
		var a := k * 45.0
		_block(c + LevelMeshKit.direction(a) * inner + Vector3(0.0, 0.015, 0.0), Vector3(inner_side + 0.32, 0.03, 0.32), -a, _mat_trim, false)

	for k in 8:
		var a := k * 45.0
		var height := 4.0
		if k == 2 or k == 6:
			height = 3.2
		elif k >= 3 and k <= 5:
			height = 2.2
		var gap := 0.0
		if k == 2 or k == 6:
			gap = GAUNTLET_GAP
		elif k == 0 or k == 4:
			gap = DOOR_GAP
		_octagon_side(c, a, height, gap, k == 0 or k == 4)

	# Rune doors: a glowing rune panel on each door and a floor rune in front of it.
	_rune_door_glow(c + LevelMeshKit.direction(0.0) * (r_in + GAUNTLET_WALL * 0.5), 0.0, NORTH_TRIGGER)
	_rune_door_glow(c + LevelMeshKit.direction(180.0) * (r_in + GAUNTLET_WALL * 0.5), 180.0, SOUTH_TRIGGER)
	set_rune_doors_state(RuneDoors.IDLE)


## One side of the octagon at compass angle `deg`, with a centred gap (an
## opening, or the door's spot when `door` is true: the door gap still blocks).
func _octagon_side(c: Vector3, deg: float, height: float, gap: float, door: bool) -> void:
	var r_mid := GAUNTLET_INRADIUS + GAUNTLET_WALL * 0.5
	var length := 2.0 * r_mid * tan(PI / 8.0) + 0.5
	var mid := c + LevelMeshKit.direction(deg) * r_mid
	var along := LevelMeshKit.direction(deg + 90.0)
	if gap <= 0.0:
		_wall_segment(mid - along * length * 0.5, mid + along * length * 0.5, height, int(deg))
		_block(mid + Vector3(0.0, 2.5, 0.0), Vector3(length, 5.0, GAUNTLET_WALL), -deg, null, true)
		return
	var seg := (length - gap) * 0.5
	for s: float in [-1.0, 1.0]:
		var a := mid + along * s * (gap * 0.5)
		var b := mid + along * s * (gap * 0.5 + seg)
		_wall_segment(a, b, height, int(deg) + int(s))
		_block((a + b) * 0.5 + Vector3(0.0, 2.5, 0.0), Vector3(seg, 5.0, GAUNTLET_WALL), -deg, null, true)
	if door:
		_block(mid + Vector3(0.0, 2.5, 0.0), Vector3(gap + 0.2, 5.0, GAUNTLET_WALL), -deg, null, true)


func _rune_door_glow(door_pos: Vector3, yaw: float, trigger: Vector3) -> void:
	var holder := Node3D.new()
	holder.name = "RuneDoor_%s" % ("north" if yaw == 0.0 else "south")
	holder.position = door_pos
	holder.rotation_degrees.y = yaw
	add_child(holder)
	var panel := MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = Vector2(1.3, 1.9)
	panel.mesh = quad
	panel.position = Vector3(0.0, 1.45, 0.2)
	panel.material_override = _mat_rune_door
	panel.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	holder.add_child(panel)
	if yaw == 180.0:
		# The south door faces into the room, away from the camera: its rune also
		# shows on the outer side, as the zone map draws it.
		var outer := panel.duplicate() as MeshInstance3D
		outer.position = Vector3(0.0, 1.45, -0.45)
		outer.rotation_degrees.y = 180.0
		holder.add_child(outer)
	var light := OmniLight3D.new()
	light.light_color = ELECTRIC_CYAN
	light.light_energy = 1.2
	light.omni_range = 6.5
	light.shadow_enabled = false
	light.position = Vector3(0.0, 1.8, 1.2)
	holder.add_child(light)
	var circle := FxKit.shader_material(RUNE_SHADER, {
		"main_color": ELECTRIC_CYAN,
		"main_energy": 1.6,
		"hot_color": Color(0.75, 1.0, 1.0),
		"hot_energy": 1.4,
		"fill_color": Color(DARK_TEAL.r, DARK_TEAL.g, DARK_TEAL.b, 0.35),
		"extent": 1.15,
		"blades": 0.0,
		"outer_rings": 0.6,
		"rune_count": 12.0,
		"fade": 0.7,
		"seed": 4.2 + yaw,
	})
	_door_circles.append(circle)
	var node := FxKit.mesh_node(self, FxKit.floor_quad(TRIGGER_RADIUS * 0.8 * 2.0 * 1.15), circle)
	node.position = trigger + Vector3(0.0, FxKit.FLOOR_LIFT, 0.0)


# --- Bridge between the Gauntlet Room and the Boss Arena ---------------------------

func _build_bridge() -> void:
	var x0 := GAUNTLET_CENTER.x + GAUNTLET_INRADIUS + GAUNTLET_WALL - 0.3
	var x1 := ARENA_CENTER.x - ARENA_RADIUS + 0.8
	var mid := (x0 + x1) * 0.5
	var length := x1 - x0
	_block(Vector3(mid, -0.3 + 0.008, ROW_Z), Vector3(length, 0.6, 6.4), 0.0, _mat_floor, false)
	_block(Vector3(mid, -1.9, ROW_Z), Vector3(length, 2.6, 5.4), 0.0, _mat_cliff, false)
	for s: float in [-1.0, 1.0]:
		_block(Vector3(mid, 0.22, ROW_Z + s * 3.3), Vector3(length, 0.45, 0.4), 0.0, _mat_trim, false)
		var x_end := ARENA_CENTER.x - (ARENA_WALK_RADIUS + 0.35) * cos(deg_to_rad(ARENA_ENTRY_HALF_DEG)) + 0.3
		_block(Vector3((x0 + x_end) * 0.5, 2.0, ROW_Z + s * 3.6), Vector3(x_end - x0, 4.0, 0.7), 0.0, null, true)


# --- 4 Boss Arena --------------------------------------------------------------------
# A round platform. Gothic arches ring it (the tallest north, low ones on the
# south side for the camera), cyan braziers between them, a rune ring and the
# boss in the middle. The entrance faces west, towards the Gauntlet Room.

func _build_boss_arena() -> void:
	var c := ARENA_CENTER
	var disc := MeshInstance3D.new()
	var dm := CylinderMesh.new()
	dm.top_radius = ARENA_RADIUS
	dm.bottom_radius = ARENA_RADIUS
	dm.height = 0.6
	dm.radial_segments = 48
	dm.rings = 1
	disc.mesh = dm
	disc.position = c + Vector3(0.0, -0.3, 0.0)
	disc.material_override = _mat_floor
	add_child(disc)
	var skirt := MeshInstance3D.new()
	var sm := CylinderMesh.new()
	sm.top_radius = ARENA_RADIUS - 0.3
	sm.bottom_radius = ARENA_RADIUS - 2.4
	sm.height = 7.0
	sm.radial_segments = 32
	sm.rings = 1
	skirt.mesh = sm
	skirt.position = c + Vector3(0.0, -4.1, 0.0)
	skirt.material_override = _mat_cliff
	add_child(skirt)

	# Rim curb stones, broken where the entrance is.
	for k in 40:
		var a := k * 9.0 + 4.5
		if LevelMeshKit.angle_gap(a, 270.0) < ARENA_ENTRY_HALF_DEG + 2.0:
			continue
		var h := 0.28 + 0.12 * float(k % 3)
		_block(c + LevelMeshKit.direction(a) * (ARENA_RADIUS - 0.45) + Vector3(0.0, h * 0.5, 0.0), Vector3(2.1, h, 0.7), -a, _mat_trim, false)

	# Inner rune ring and the boss node's dais.
	_mesh(_ring_mesh(c + Vector3(0.0, 0.014, 0.0), 6.2, 7.3, 64, 5.0), _mat_rune_ring)
	var dais := MeshInstance3D.new()
	var dd := CylinderMesh.new()
	dd.top_radius = 2.8
	dd.bottom_radius = 3.0
	dd.height = 0.1
	dd.radial_segments = 32
	dais.mesh = dd
	dais.position = c + Vector3(0.0, 0.02, 0.0)
	dais.material_override = _mat_floor
	add_child(dais)

	# Gothic arches: [compass angle, width, height].
	for arch in [[0.0, 5.2, 7.5], [45.0, 4.0, 6.0], [315.0, 4.0, 6.0], [135.0, 3.6, 4.2], [225.0, 3.6, 4.2]]:
		_gothic_arch(c + LevelMeshKit.direction(arch[0]) * (ARENA_RADIUS - 0.5), arch[0], arch[1], arch[2])

	# Invisible ring wall, open across the entrance.
	var from := 270.0 + ARENA_ENTRY_HALF_DEG
	var span := 360.0 - ARENA_ENTRY_HALF_DEG * 2.0
	var segs := 37
	var r := ARENA_WALK_RADIUS + 0.35
	for k in segs:
		var a0 := from + span * k / segs
		var a1 := from + span * (k + 1) / segs
		var p0 := c + LevelMeshKit.direction(a0) * r
		var p1 := c + LevelMeshKit.direction(a1) * r
		var d := p1 - p0
		_block((p0 + p1) * 0.5 + Vector3(0.0, 2.5, 0.0), Vector3(d.length() + 0.3, 5.0, 0.7), rad_to_deg(atan2(-d.z, d.x)), null, true)


## A pointed gothic arch standing on the rim at compass angle `deg`, facing the centre.
func _gothic_arch(pos: Vector3, deg: float, width: float, height: float) -> void:
	var b := LevelMeshKit.Builder.new()
	var stone := SLATE.lightened(0.1)
	var spring := height * 0.6
	for s: float in [-1.0, 1.0]:
		var x: float = s * width * 0.5
		b.add_box(Vector3(0.8, spring, 0.9), Transform3D(Basis.IDENTITY, Vector3(x, spring * 0.5, 0.0)), stone)
		b.add_box(Vector3(1.0, 0.35, 1.05), Transform3D(Basis.IDENTITY, Vector3(x, 0.175, 0.0)), stone.darkened(0.15))
		b.add_cylinder(0.0, 0.32, height * 0.32, Transform3D(Basis(Vector3.UP, PI / 4.0), Vector3(x, spring + height * 0.16 + 0.35, 0.0)), stone.lightened(0.05), 4)
		var dx := width * 0.5
		var dy := height - spring
		var leg := sqrt(dx * dx + dy * dy)
		var tilt := atan2(dy, dx) * -s
		var centre := Vector3(s * dx * 0.5, spring + dy * 0.5, 0.0)
		b.add_box(Vector3(leg + 0.5, 0.55, 0.8), Transform3D(Basis(Vector3.BACK, tilt), centre), stone.lightened(0.04))
	var node := MeshInstance3D.new()
	node.name = "GothicArch_%d" % int(deg)
	node.mesh = b.commit()
	node.material_override = _mat_wall
	node.position = pos
	node.rotation.y = deg_to_rad(-deg)
	add_child(node)


# --- Gates and the region portal ----------------------------------------------------

func _build_gates() -> void:
	var west_x := GAUNTLET_CENTER.x - (GAUNTLET_INRADIUS + GAUNTLET_WALL * 0.5)
	var east_x := GAUNTLET_CENTER.x + (GAUNTLET_INRADIUS + GAUNTLET_WALL * 0.5)
	_gauntlet_gate = _make_energy_gate(Vector3(west_x, 0.0, ROW_Z), GAUNTLET_GAP + 0.4, TOXIC_VIOLET)
	_boss_path_gate = _make_energy_gate(Vector3(east_x, 0.0, ROW_Z), GAUNTLET_GAP + 0.4, TOXIC_VIOLET)
	var entry_x := ARENA_CENTER.x - (ARENA_WALK_RADIUS + 0.35) * cos(deg_to_rad(ARENA_ENTRY_HALF_DEG))
	_boss_gate = _make_energy_gate(Vector3(entry_x, 0.0, ROW_Z), 7.6, ELECTRIC_CYAN)
	set_gauntlet_sealed(false)
	set_boss_path_open(false)
	set_boss_sealed(false)

	_region_portal = Node3D.new()
	_region_portal.name = "RegionPortal"
	_region_portal.position = REGION_PORTAL_SPOT
	_region_portal.visible = false
	add_child(_region_portal)
	var pmat := FxKit.shader_material(RUNE_SHADER, {
		"main_color": Color(0.42, 0.88, 1.0),
		"hot_color": Color.WHITE,
		"fill_color": Color(0.05, 0.22, 0.35, 0.55),
		"extent": 1.2,
		"expand": 1.0,
		"fade": 1.0,
		"seed": 12.4,
	})
	var disc := FxKit.mesh_node(_region_portal, FxKit.floor_quad(4.8), pmat)
	disc.position.y = FxKit.FLOOR_LIFT
	var pl := OmniLight3D.new()
	pl.light_color = Color(0.45, 0.9, 1.0)
	pl.light_energy = 4.0
	pl.omni_range = 10.0
	pl.position.y = 1.8
	_region_portal.add_child(pl)


## A glowing seal across a north-south opening. Returns [visual, collision].
func _make_energy_gate(pos: Vector3, width: float, col: Color) -> Array:
	var vis := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(0.25, 3.6, width)
	vis.mesh = bm
	vis.position = pos + Vector3(0.0, 1.8, 0.0)
	vis.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	vis.material_override = Glow.material(col, 2.2, 0.38)
	add_child(vis)
	var body := StaticBody3D.new()
	body.collision_layer = PhysicsLayers.WORLD
	body.collision_mask = 0
	body.position = pos
	var cs := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(0.8, 5.0, width)
	cs.shape = box
	cs.position.y = 2.5
	body.add_child(cs)
	add_child(body)
	return [vis, cs]


func _set_gate(gate: Array, closed: bool) -> void:
	if gate.is_empty():
		return
	(gate[0] as Node3D).visible = closed
	(gate[1] as CollisionShape3D).set_deferred("disabled", not closed)


# --- Props --------------------------------------------------------------------------

## Every prop slot: id, position, yaw (degrees; 0 = front faces +Z, the camera
## side; 90 = east; 180 = north), optional variant and height. Spots the zone map
## shows: the Start Room's arches, chests and rubble, the Corridor's broken
## pillars, the Gauntlet Room's rune doors, the Boss Arena's cyan braziers. The
## rest are placed where they suit the room (the zone map doesn't show them).
static func prop_slots() -> Array[Dictionary]:
	var s: Array[Dictionary] = []
	# 1 Start Room.
	s.append(_slot(&"vine_archway", Vector3(-55.0, 0.0, -54.6), 0.0))
	s.append(_slot(&"vine_archway", Vector3(-47.0, 0.0, -54.6), 0.0))
	s.append(_slot(&"vine_archway", Vector3(-62.4, 0.0, -44.0), 90.0))
	s.append(_slot(&"crate", Vector3(-46.0, 0.0, -50.6), 0.0))
	s.append(_slot(&"crate", Vector3(-50.0, 0.0, -37.4), 0.0))
	s.append(_slot(&"barrel", Vector3(-43.6, 0.0, -51.9), 0.0))
	s.append(_slot(&"barrel", Vector3(-42.6, 0.0, -50.8), 40.0))
	s.append(_slot(&"rubble", Vector3(-51.0, 0.0, -52.4), 20.0))
	s.append(_slot(&"rubble", Vector3(-41.4, 0.0, -35.2), -30.0))
	s.append(_slot(&"soul_lantern", Vector3(-60.6, 0.0, -52.8), 45.0))
	s.append(_slot(&"soul_lantern", Vector3(-40.8, 0.0, -53.2), -45.0))
	s.append(_slot(&"soul_lantern", Vector3(-60.6, 0.0, -35.4), 135.0))
	s.append(_slot(&"waystone", Vector3(-58.0, 0.0, -48.8), 30.0))
	s.append(_slot(&"rune_moss", Vector3(-61.0, 0.0, -50.2), 0.0))
	s.append(_slot(&"rune_moss", Vector3(-45.0, 0.0, -34.4), 60.0))
	s.append(_slot(&"shadow_bush", Vector3(-61.0, 0.0, -39.0), 0.0))
	# 2 Corridor: broken pillars where the zone map draws them, trees on the far side.
	s.append(_corridor_slot(&"stone_pillar", 0.30, 4.0, 0.0, &"broken", 3.2))
	s.append(_corridor_slot(&"stone_pillar", 0.70, 4.0, 15.0, &"broken", 3.6))
	s.append(_corridor_slot(&"stone_pillar", 0.33, -4.0, -10.0, &"broken", 1.6))
	s.append(_corridor_slot(&"rubble", 0.27, -3.6, 40.0))
	s.append(_corridor_slot(&"rubble", 0.75, 3.4, -20.0))
	s.append(_corridor_slot(&"abyssal_tree", 0.12, 4.1, 10.0))
	s.append(_corridor_slot(&"abyssal_tree", 0.50, 4.2, -25.0))
	s.append(_corridor_slot(&"abyssal_tree", 0.90, 4.1, 30.0))
	s.append(_corridor_slot(&"shadow_bush", 0.18, -3.8, 0.0))
	s.append(_corridor_slot(&"shadow_bush", 0.58, -3.9, 50.0))
	s.append(_corridor_slot(&"rune_moss", 0.06, -3.9, 0.0))
	s.append(_corridor_slot(&"rune_moss", 0.42, 3.8, 0.0))
	s.append(_corridor_slot(&"rune_moss", 0.85, -3.9, 0.0))
	# 3 Gauntlet Room: rune doors, corner pillars (broken on the low south side),
	# archive furniture along the inner walls, clear of the four pack spots.
	var g := GAUNTLET_CENTER
	var wall_r := GAUNTLET_INRADIUS + GAUNTLET_WALL * 0.5
	s.append(_slot(&"iron_door", g + LevelMeshKit.direction(0.0) * wall_r, 0.0))
	s.append(_slot(&"iron_door", g + LevelMeshKit.direction(180.0) * wall_r, 180.0))
	for k in 8:
		var a := 22.5 + k * 45.0
		var south := a > 90.0 and a < 270.0
		s.append(_slot(&"stone_pillar", g + LevelMeshKit.direction(a) * (wall_r / cos(PI / 8.0)), -a, &"broken" if south else &"", 2.6 if south else 0.0))
	s.append(_ring_slot(&"bookshelf", g, 315.0, GAUNTLET_INRADIUS - 0.35))
	s.append(_ring_slot(&"bookshelf", g, 45.0, GAUNTLET_INRADIUS - 0.35))
	s.append(_ring_slot(&"lectern", g, 323.0, 9.2))
	s.append(_ring_slot(&"barrel", g, 32.0, 10.0))
	s.append(_ring_slot(&"barrel", g, 214.0, 10.0))
	s.append(_ring_slot(&"crate", g, 232.0, 9.9))
	s.append(_ring_slot(&"soul_lantern", g, 223.0, 10.3))
	s.append(_ring_slot(&"soul_lantern", g, 137.0, 10.3))
	s.append(_ring_slot(&"rune_moss", g, 150.0, 9.9))
	# 4 Boss Arena: eight cyan braziers around the rim, dragon statues at the entrance.
	for a in [22.0, 65.0, 115.0, 155.0, 205.0, 245.0, 295.0, 338.0]:
		s.append(_ring_slot(&"brazier", ARENA_CENTER, a, 13.4))
	s.append(_ring_slot(&"dragon_statue", ARENA_CENTER, 252.0, 14.6))
	s.append(_ring_slot(&"dragon_statue", ARENA_CENTER, 288.0, 14.6))
	return s


static func _slot(id: StringName, pos: Vector3, yaw: float, variant: StringName = &"", height: float = 0.0) -> Dictionary:
	return {"id": id, "position": pos, "yaw": yaw, "variant": variant, "height": height}


## A slot `offset` metres across the corridor at t (positive = north side).
static func _corridor_slot(id: StringName, t: float, offset: float, yaw: float, variant: StringName = &"", height: float = 0.0) -> Dictionary:
	return _slot(id, corridor_point(t) + corridor_side(t) * offset, yaw, variant, height)


## A slot at compass angle `deg`, `radius` from `centre`, facing the centre.
static func _ring_slot(id: StringName, centre: Vector3, deg: float, radius: float) -> Dictionary:
	return _slot(id, centre + LevelMeshKit.direction(deg) * radius, -deg)


func _place_props() -> void:
	var n := 0
	for slot_data in prop_slots():
		var id: StringName = slot_data["id"]
		_prop_counts[id] = int(_prop_counts.get(id, 0)) + 1
		var slot := Marker3D.new()
		slot.name = "prop_%s_%02d" % [id, _prop_counts[id]]
		slot.position = slot_data["position"]
		slot.rotation_degrees.y = slot_data["yaw"]
		slot.set_meta(&"prop_id", id)
		slot.set_meta(&"variant", slot_data["variant"])
		_props_root.add_child(slot)
		slot.add_child(HollowAbyssProps.instance(id, slot_data["variant"], slot_data["height"]))
		HollowAbyssProps.add_blocker(slot, id, slot_data["height"])
		HollowAbyssProps.attach_fx(slot, id, float(n) * 1.7)
		n += 1


# --- Building blocks ---------------------------------------------------------------

## A box at `center`, turned `yaw_deg` around Y. Visible if `mat` is set, solid
## (WORLD layer) if `collide`.
func _block(center: Vector3, size: Vector3, yaw_deg: float, mat: Material, collide: bool) -> void:
	if collide:
		var body := StaticBody3D.new()
		body.collision_layer = PhysicsLayers.WORLD
		body.collision_mask = 0
		body.position = center
		body.rotation_degrees.y = yaw_deg
		var cs := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = size
		cs.shape = box
		body.add_child(cs)
		add_child(body)
	if mat != null:
		var mi := MeshInstance3D.new()
		var m := BoxMesh.new()
		m.size = size
		mi.mesh = m
		mi.position = center
		mi.rotation_degrees.y = yaw_deg
		mi.material_override = mat
		add_child(mi)


func _mesh(mesh: Mesh, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	add_child(mi)
	return mi


## A rectangular floor slab (top at y = 0) over a cliff, with rocks along the
## south edge so it doesn't read as a perfect box.
func _platform_rect(center: Vector3, size: Vector2, seed_val: int) -> void:
	_block(Vector3(center.x, -0.3, center.z), Vector3(size.x, 0.6, size.y), 0.0, _mat_floor, false)
	_block(Vector3(center.x, -4.1, center.z), Vector3(size.x - 1.2, 7.0, size.y - 1.2), 0.0, _mat_cliff, false)
	var rocks := LevelMeshKit.Builder.new()
	var count := int(size.x / 1.6)
	for i in count:
		var x := center.x - size.x * 0.5 + (i + 0.5) * size.x / count
		var w := 1.4 + 0.5 * sin(i * 2.3 + seed_val)
		rocks.add_rock(Transform3D(Basis.from_scale(Vector3(w, 0.9, 1.1)), Vector3(x, -0.35, center.z + size.y * 0.5 - 0.2)), HollowAbyssProps.RUBBLE_STONE, i + seed_val)
	_mesh(rocks.commit(), HollowAbyssProps.body_material())


## A visible wall from `a` to `b` built in chunks of uneven height, so it reads
## as a ruin. No collision (callers add one simple box for the whole run).
func _ruined_wall(a: Vector3, b: Vector3, height: float, seed_val: int) -> void:
	var d := b - a
	var length := d.length()
	var count := maxi(1, int(round(length / 1.8)))
	var yaw := rad_to_deg(atan2(-d.z, d.x))
	for i in count:
		var t := (i + 0.5) / count
		var jag := 0.5 + 0.5 * sin(float(i) * 2.7 + float(seed_val) * 1.3)
		var h := height * (0.72 + 0.28 * jag)
		_block(a + d * t + Vector3(0.0, h * 0.5, 0.0), Vector3(length / count + 0.02, h, 1.2), yaw, _mat_wall, false)


## A straight wall for the Gauntlet Room (even height, a coping course on top).
func _wall_segment(a: Vector3, b: Vector3, height: float, _seed_val: int) -> void:
	var d := b - a
	var yaw := rad_to_deg(atan2(-d.z, d.x))
	_block((a + b) * 0.5 + Vector3(0.0, height * 0.5, 0.0), Vector3(d.length(), height, GAUNTLET_WALL), yaw, _mat_wall, false)
	_block((a + b) * 0.5 + Vector3(0.0, height + 0.12, 0.0), Vector3(d.length() + 0.1, 0.24, GAUNTLET_WALL + 0.2), yaw, _mat_trim, false)


## A flat ring between two radii with UVs running around it (u, 0..u_repeat)
## and across it (v), so the rune strip follows the ring.
func _ring_mesh(center: Vector3, r0: float, r1: float, sides: int, u_repeat: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in sides:
		var a0 := TAU * i / sides
		var a1 := TAU * (i + 1) / sides
		var u0 := u_repeat * i / sides
		var u1 := u_repeat * (i + 1) / sides
		var p00 := center + Vector3(sin(a0) * r0, 0.0, cos(a0) * r0)
		var p01 := center + Vector3(sin(a0) * r1, 0.0, cos(a0) * r1)
		var p10 := center + Vector3(sin(a1) * r0, 0.0, cos(a1) * r0)
		var p11 := center + Vector3(sin(a1) * r1, 0.0, cos(a1) * r1)
		for v in [[p00, Vector2(u0, 1.0)], [p10, Vector2(u1, 1.0)], [p01, Vector2(u0, 0.0)], [p10, Vector2(u1, 1.0)], [p11, Vector2(u1, 0.0)], [p01, Vector2(u0, 0.0)]]:
			st.set_normal(Vector3.UP)
			st.set_uv(v[1])
			st.add_vertex(v[0])
	return st.commit()


func _build_motes() -> void:
	var p := GPUParticles3D.new()
	p.amount = 110
	p.lifetime = 5.0
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.visibility_aabb = AABB(Vector3(-62.0, -2.0, -14.0), Vector3(124.0, 14.0, 28.0))
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = Vector3(56.0, 0.6, 9.0)
	pm.direction = Vector3.UP
	pm.spread = 22.0
	pm.initial_velocity_min = 0.35
	pm.initial_velocity_max = 0.95
	pm.gravity = Vector3.ZERO
	var ramp := Gradient.new()
	ramp.set_color(0, Color(ELECTRIC_CYAN.r, ELECTRIC_CYAN.g, ELECTRIC_CYAN.b, 0.0))
	ramp.add_point(0.25, FxKit.hdr(ELECTRIC_CYAN, 2.0))
	ramp.set_color(1, Color(ELECTRIC_CYAN.r, ELECTRIC_CYAN.g, ELECTRIC_CYAN.b, 0.0))
	var tex := GradientTexture1D.new()
	tex.gradient = ramp
	pm.color_ramp = tex
	p.process_material = pm
	var quad := QuadMesh.new()
	quad.size = Vector2(0.12, 0.12)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	mat.vertex_color_use_as_albedo = true
	mat.albedo_texture = FxKit.soft_dot()
	mat.disable_fog = true
	p.material_override = mat
	p.draw_pass_1 = quad
	p.position = Vector3(-8.0, 0.4, ROW_Z)
	add_child(p)
