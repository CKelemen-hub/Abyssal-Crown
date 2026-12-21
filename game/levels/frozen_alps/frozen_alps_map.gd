class_name FrozenAlpsMap
extends Node3D
## Map 2: Frozen Alps — 6-zone branching dark-fantasy alpine mountain pass & caverns:
##   1 Clifftop Outpost & Waypoint  flagstone plaza, Waypoint rune + cyan cube, Nordic timber
##                                  cabin, alpine pines, gothic archway with warm amber braziers
##   2 Branching Cliffside Cave     NW snowy cliff path past a cyan lantern to a ruin arch,
##                                  warm torch brazier & dark cliffside cave mouth
##   3 Stone Chasm Bridge           gothic stone viaduct spanning the misty abyss with 4 warm
##                                  corner braziers, hanging iron chains & Guardian Warrior Statue
##   4 Ruined Courtyard / Gauntlet  snow-drifted ruined courtyard with gothic colonnade arches,
##                                  central Frost Gauntlet rune circle, forking East & SE
##   5 Ice Crystal Cavern &         SE warm-lit cave tunnel opening into the glowing Ice Crystal
##     Pillar Arena                 Cavern and the cyan-flame Pillar Arena
##   6 Portal Boss Arena            wide stone steps ascending to the circular gothic arena with
##                                  swirling violet-cyan portal floor, cyan braziers & mountain peaks
##
## Room API (matches HollowAbyssMap):
## - PLAYER_SPAWN, BOSS_SPAWN, REGION_PORTAL_SPOT, ROOM_CENTERS
## - make_environment()
## - ridge_point(t), ridge_side(t), ridge_pack_spots(), gauntlet_pack_spots()
## - in_gauntlet_trigger(pos), in_gauntlet_room(pos), in_boss_arena(pos)
## - set_gauntlet_sealed(sealed), set_boss_path_open(open), set_boss_sealed(sealed)
## - show_region_portal()

const SURFACE_SHADER := preload("res://game/levels/frozen_alps/frozen_alps_surface.gdshader")
const PORTAL_ARENA_SHADER := preload("res://core/feel/shaders/portal_arena.gdshader")
const RUNE_SHADER := preload("res://core/feel/shaders/rune_circle.gdshader")
const FLAME_SHADER := preload("res://core/feel/shaders/brazier_flame.gdshader")

const TEX_SNOW_ALBEDO := preload("res://assets/environment/pbr/frozen_alps/snow_albedo.jpg")
const TEX_SNOW_NORMAL := preload("res://assets/environment/pbr/frozen_alps/snow_normal.png")
const TEX_SNOW_ROUGHNESS := preload("res://assets/environment/pbr/frozen_alps/snow_roughness.png")

const TEX_ICE_ALBEDO := preload("res://assets/environment/pbr/frozen_alps/ice_albedo.jpg")
const TEX_ICE_NORMAL := preload("res://assets/environment/pbr/frozen_alps/ice_normal.png")
const TEX_ICE_ROUGHNESS := preload("res://assets/environment/pbr/frozen_alps/ice_roughness.png")

const TEX_RUNES := preload("res://assets/environment/hollow_abyss/textures/abyss_rune_mask.png")

const MODEL_CRYSTAL_DRAGON := "res://assets/models/creatures/crystal_dragon.glb"
const MODEL_STONE_GARGOYLE := "res://assets/models/creatures/stone_gargoyle.glb"
const MODEL_BRAZIER := "res://assets/models/hollow_abyss/brazier.glb"
const MODEL_PILLAR := "res://assets/models/hollow_abyss/stone_pillar.glb"
const MODEL_PILLAR_BROKEN := "res://assets/models/hollow_abyss/stone_pillar_broken.glb"

## Concept Map palette: cool slate stone & silver snow contrasted by warm amber fire & cold cyan magic.
const TRUE_ICE_CYAN := Color("42E8FF")
const FROST_GLOW := Color("12B8E8")
const WARM_FIRE_CORE := Color("ffac38")
const WARM_FIRE_AMBER := Color("ff650e")
const PORTAL_VIOLET := Color("6E4AFF")
const ALPINE_SLATE := Color("2C3744")
const FROST_WHITE := Color("DCE6F0")

# --- 6-Zone Layout Coordinates (metres, Y = 0 walkable plane) ----------------------

const ENTRY_CENTER := Vector3(-52.0, 0.0, 12.0)
const FORK_CENTER := Vector3(-39.0, 0.0, 2.0)
const CAVE_CENTER := Vector3(-43.0, 0.0, -20.0)
const BRIDGE_START := Vector3(-35.0, 0.0, 1.0)
const BRIDGE_END := Vector3(-12.5, 0.0, -3.5)
const BRIDGE_WIDTH := 7.6
const GAUNTLET_CENTER := Vector3(0.0, 0.0, -4.0)
const CRYSTAL_CAVERN_CENTER := Vector3(13.0, 0.0, 21.0)
const PILLAR_ARENA_CENTER := Vector3(41.5, 0.0, 24.0)
const CITADEL_CENTER := Vector3(34.0, 0.0, -10.0)

const GAUNTLET_HALF_X := 11.5
const GAUNTLET_HALF_Z := 9.5
const GAUNTLET_TRIGGER_RADIUS := 4.8

const ARENA_RADIUS := 14.8
const ARENA_WALK_RADIUS := 14.0
const ARENA_ENTRY_HALF_DEG := 15.0
const ARENA_TRIGGER_RADIUS := 11.8

const PLAYER_SPAWN := Vector3(-52.0, 0.0, 12.0)
const BOSS_SPAWN := Vector3(34.0, 0.0, -10.0)
const REGION_PORTAL_SPOT := Vector3(34.0, 0.0, -19.5)
const ROOM_CENTERS := {
	&"glacial_entry": Vector3(-52.0, 0.0, 12.0),
	&"cliffside_cave": Vector3(-43.0, 0.0, -20.0),
	&"icebridge": Vector3(-23.8, 0.0, -1.2),
	&"frost_gauntlet": Vector3(0.0, 0.0, -4.0),
	&"ice_crystal_cavern": Vector3(13.0, 0.0, 21.0),
	&"pillar_arena": PILLAR_ARENA_CENTER,
	&"citadel_arena": Vector3(34.0, 0.0, -10.0),
}

var _mat_snow_floor: ShaderMaterial
var _mat_flagstone: ShaderMaterial
var _mat_gothic_stone: ShaderMaterial
var _mat_cliff_rock: ShaderMaterial
var _mat_cavern_rock: ShaderMaterial
var _mat_rune_ring: ShaderMaterial
var _mat_portal_floor: ShaderMaterial
var _mat_crystal: ShaderMaterial
var _mat_timber: StandardMaterial3D
var _mat_iron: StandardMaterial3D
var _mat_chasm: ShaderMaterial

var _kit := preload("res://game/levels/frozen_alps/alpine_kit.gd").new()
var _relief := preload("res://game/levels/frozen_alps/alpine_relief.gd").new()
var _props_root: Node3D
var _gauntlet_gate: Array = []
var _boss_path_gate: Array = []
var _boss_gate: Array = []
var _gauntlet_ring_mat: ShaderMaterial
var _region_portal: Node3D


static func make_environment() -> Environment:
	var env := Environment.new()
	var sky := Sky.new()
	var sky_mat := ProceduralSkyMaterial.new()
	# Cool misty desaturated alpine sky matching the concept art
	sky_mat.sky_top_color = Color("1A2430")
	sky_mat.sky_horizon_color = Color("364554")
	sky_mat.ground_bottom_color = Color("121922")
	sky_mat.ground_horizon_color = Color("263340")
	sky_mat.sun_angle_max = 16.0
	sky.sky_material = sky_mat
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.62, 0.71, 0.82)
	env.ambient_light_energy = 0.82
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_exposure = 0.74
	env.ssao_enabled = true
	env.ssao_radius = 1.6
	env.ssao_intensity = 1.9
	env.ssao_power = 1.65
	env.glow_enabled = true
	env.glow_intensity = 0.46
	env.glow_bloom = 0.01
	env.glow_hdr_threshold = 1.08
	env.fog_enabled = true
	env.fog_light_color = Color(0.22, 0.29, 0.36)
	env.fog_light_energy = 0.65
	env.fog_density = 0.001
	env.fog_sky_affect = 0.55
	env.volumetric_fog_enabled = false
	return env


# --- Room API ----------------------------------------------------------------------

## Centerline of the Stone Chasm Bridge, t = 0 at Fork Plaza, 1 at Ruined Courtyard.
static func ridge_point(t: float) -> Vector3:
	return BRIDGE_START.lerp(BRIDGE_END, clampf(t, 0.0, 1.0))


## Unit vector across the Stone Chasm Bridge at t, pointing north (-Z).
static func ridge_side(_t: float) -> Vector3:
	var tangent := (BRIDGE_END - BRIDGE_START).normalized()
	return Vector3(tangent.z, 0.0, -tangent.x)


## Two enemy pack centers along the Stone Chasm Bridge.
static func ridge_pack_spots() -> Array[Vector3]:
	return [
		ridge_point(0.32),
		ridge_point(0.72),
	]


## Four enemy pack spots in the Ruined Courtyard / Frost Gauntlet.
static func gauntlet_pack_spots() -> Array[Vector3]:
	var c := GAUNTLET_CENTER
	return [
		c + Vector3(-5.5, 0.0, -4.5),
		c + Vector3(5.5, 0.0, -4.5),
		c + Vector3(-5.5, 0.0, 4.5),
		c + Vector3(5.5, 0.0, 4.5),
	]


static func in_gauntlet_trigger(pos: Vector3) -> bool:
	return _flat_distance(pos, GAUNTLET_CENTER) <= GAUNTLET_TRIGGER_RADIUS


static func in_gauntlet_room(pos: Vector3) -> bool:
	return absf(pos.x - GAUNTLET_CENTER.x) < GAUNTLET_HALF_X - 0.5 and absf(pos.z - GAUNTLET_CENTER.z) < GAUNTLET_HALF_Z - 0.5


static func in_boss_arena(pos: Vector3) -> bool:
	return _flat_distance(pos, BOSS_SPAWN) < ARENA_TRIGGER_RADIUS


static func _flat_distance(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


func set_gauntlet_sealed(sealed: bool) -> void:
	_set_gate(_gauntlet_gate, sealed)
	if _gauntlet_ring_mat != null:
		_gauntlet_ring_mat.set_shader_parameter("fade", 0.65 if sealed else 0.12)


func set_boss_path_open(open: bool) -> void:
	_set_gate(_boss_path_gate, not open)


func set_boss_sealed(sealed: bool) -> void:
	_set_gate(_boss_gate, sealed)


func show_region_portal() -> void:
	if _region_portal != null:
		_region_portal.visible = true


# --- Build -------------------------------------------------------------------------

func _ready() -> void:
	_init_materials()
	_props_root = Node3D.new()
	_props_root.name = "Props"
	add_child(_props_root)
	_kit.name = "AlpineKit"
	add_child(_kit)
	_kit.setup(_mat_cliff_rock, _mat_gothic_stone, _mat_cavern_rock)
	_kit.outdoors()
	_kit.dress_outpost()
	_build_lights()
	_build_ground_and_mountains()
	_build_zone1_clifftop_outpost()
	_build_zone2_cliffside_cave()
	_build_zone3_chasm_bridge()
	_build_zone4_ruined_courtyard()
	_build_zone5_underground_caverns()
	_build_zone6_portal_boss_arena()
	# Seal gaps between the old independent rim walls, including the fork.
	var rim := _relief.outline
	for i in rim.size():
		var a := rim[i - 1]
		var b := rim[i]
		var mid := (a + b) * 0.5
		_block(Vector3(mid.x, 2.5, mid.y), Vector3(a.distance_to(b) + 0.16, 5, 0.32), -rad_to_deg((b-a).angle()), null, true)
	_relief.cliffs(_kit.span_start, _kit.span_end)
	_mesh(_relief.rock.commit(), _mat_cliff_rock)
	_mesh(_relief.stone.commit(), _mat_flagstone)
	_mesh(_relief.ice.commit(), _kit.ice).name = "CliffAndCaveIcicles"
	_relief = null
	_build_gates()
	_build_blizzard_snow()


func _init_materials() -> void:
	# Cool silver-grey snow resting on charcoal-slate stone (never blinding white, never neon blue)
	_mat_snow_floor = _surface_mat(
		Color(0.54, 0.62, 0.70), Color(0.18, 0.23, 0.29),
		5.5, 4.2, 0.82, 0.14, 1.15
	)
	_mat_flagstone = _surface_mat(
		Color(0.46, 0.54, 0.62), Color(0.19, 0.24, 0.30),
		5.2, 3.6, 0.26, 0.16, 1.35
	)
	_mat_gothic_stone = _surface_mat(
		Color(0.52, 0.60, 0.68), Color(0.22, 0.27, 0.34),
		4.8, 3.4, 0.44, 0.20, 1.35
	)
	_mat_cliff_rock = _surface_mat(
		Color(0.50, 0.58, 0.66), Color(0.15, 0.19, 0.25),
		6.8, 5.2, 0.52, 0.16, 1.50
	)
	_mat_cavern_rock = _surface_mat(
		Color(0.30, 0.40, 0.50), Color(0.09, 0.13, 0.19),
		5.0, 4.0, 0.20, 0.24, 1.45
	)
	_mat_rune_ring = _surface_mat(
		Color(0.34, 0.44, 0.54), Color(0.14, 0.19, 0.25),
		4.8, 3.6, 0.16, 0.20, 1.0
	)
	_mat_rune_ring.set_shader_parameter("rune_mask", TEX_RUNES)
	_mat_rune_ring.set_shader_parameter("rune_color", TRUE_ICE_CYAN)
	_mat_rune_ring.set_shader_parameter("rune_energy", 0.35)
	_mat_rune_ring.set_shader_parameter("rune_pulse", 0.50)

	_mat_portal_floor = ShaderMaterial.new()
	_mat_portal_floor.shader = PORTAL_ARENA_SHADER
	_mat_portal_floor.set_shader_parameter("hot_core", Color("397b9f"))
	_mat_portal_floor.set_shader_parameter("inner_cyan", Color("297faf"))
	_mat_portal_floor.set_shader_parameter("mid_purple", Color("5026a5"))

	_mat_crystal = ShaderMaterial.new()
	_mat_crystal.shader = preload("res://game/levels/frozen_alps/glacier.gdshader")

	_mat_timber = StandardMaterial3D.new()
	_mat_timber.albedo_color = Color(0.20, 0.15, 0.12)
	_mat_timber.roughness = 0.86

	_mat_iron = StandardMaterial3D.new()
	_mat_iron.albedo_color = Color(0.13, 0.15, 0.19)
	_mat_iron.metallic = 0.78
	_mat_iron.roughness = 0.42

	_mat_chasm = ShaderMaterial.new()
	_mat_chasm.render_priority = -12
	_mat_chasm.shader = preload("res://game/levels/frozen_alps/valley.gdshader")
	for mat in [_mat_cliff_rock, _mat_gothic_stone, _mat_flagstone, _mat_cavern_rock]:
		mat.set_shader_parameter("ice_albedo_tex", preload("res://assets/environment/pbr/hollow_abyss/dark_rock_albedo.jpg"))
		mat.set_shader_parameter("ice_normal_tex", preload("res://assets/environment/pbr/hollow_abyss/dark_rock_normal.png"))
		mat.set_shader_parameter("ice_roughness_tex", preload("res://assets/environment/pbr/hollow_abyss/dark_rock_roughness.png"))
	_mat_flagstone.set_shader_parameter("paving", true)
	_mat_cavern_rock.set_shader_parameter("underground", true)
	_mat_snow_floor.set_shader_parameter("footpath", true)


func _surface_mat(
	snow_tint: Color,
	ice_tint: Color,
	snow_tile: float,
	ice_tile: float,
	snow_amount: float,
	rim_strength: float,
	normal_scale: float
) -> ShaderMaterial:
	return FxKit.shader_material(SURFACE_SHADER, {
		"snow_albedo_tex": TEX_SNOW_ALBEDO,
		"snow_normal_tex": TEX_SNOW_NORMAL,
		"snow_roughness_tex": TEX_SNOW_ROUGHNESS,
		"snow_height_tex": preload("res://assets/environment/pbr/frozen_alps/snow_height.jpg"),
		"ice_albedo_tex": TEX_ICE_ALBEDO,
		"ice_normal_tex": TEX_ICE_NORMAL,
		"ice_roughness_tex": TEX_ICE_ROUGHNESS,
		"snow_tint": snow_tint,
		"ice_tint": ice_tint,
		"snow_tile": snow_tile,
		"ice_tile": ice_tile,
		"snow_amount": snow_amount,
		"normal_scale": normal_scale,
		"rim_color": Color(0.45, 0.64, 0.78),
		"rim_color_b": Color(0.18, 0.32, 0.44),
		"rim_strength": rim_strength,
	})


func _build_lights() -> void:
	# Soft overcast alpine moonlight — crisp slate shadows, never blowing out snow
	var moon := DirectionalLight3D.new()
	moon.name = "AlpineMoonLight"
	moon.light_color = Color(0.97, 0.98, 1.0)
	moon.light_energy = 1.18
	moon.shadow_enabled = true
	moon.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
	moon.shadow_blur = 2.6
	moon.shadow_bias = 0.04
	moon.shadow_normal_bias = 1.2
	moon.rotation_degrees = Vector3(-48.0, 138.0, 0.0)
	add_child(moon)

	# Rake the terrace from the moonward side. The narrow footprint keeps
	# plant contact shadows local to the outpost.
	var skylight := SpotLight3D.new()
	skylight.name = "OutpostSkylight"
	skylight.position = ENTRY_CENTER + Vector3(3.5, 8.0, -3.0)
	skylight.basis = Basis.looking_at(ENTRY_CENTER - skylight.position, Vector3.UP)
	skylight.light_color = Color(0.79, 0.88, 1.0)
	skylight.light_energy = 1.3
	skylight.spot_range = 15.0
	skylight.spot_angle = 51.0
	skylight.spot_attenuation = 0.6
	skylight.light_specular = 0.25
	skylight.shadow_enabled = true
	skylight.shadow_bias = 0.02
	skylight.shadow_normal_bias = 0.55
	skylight.shadow_blur = 1.3
	add_child(skylight)

	# Subtle atmospheric fills over major zones so snow & stonework stay readable
	var cool_fills: Array[Vector3] = [
		CAVE_CENTER + Vector3(0.0, 6.0, 0.0),
		ridge_point(0.5) + Vector3(0.0, 6.5, 0.0),
		GAUNTLET_CENTER + Vector3(0.0, 7.0, 0.0),
	]
	for spot in cool_fills:
		var fill := OmniLight3D.new()
		fill.light_color = Color(0.42, 0.56, 0.72)
		fill.light_energy = 0.36
		fill.omni_range = 18.0
		fill.shadow_enabled = false
		fill.position = spot
		add_child(fill)


func _build_ground_and_mountains() -> void:
	# Continuous flat WORLD floor collider covering all 6 zones & branches seamlessly
	_block(Vector3(-8.0, -0.5, 0.0), Vector3(136.0, 1.0, 80.0), 0.0, null, true)

	# Misty abyss plane far beneath the cliffs & bridge
	var chasm := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(280.0, 220.0)
	chasm.mesh = pm
	chasm.position = Vector3(-6.0, -12.0, 0.0)
	chasm.material_override = _mat_chasm
	chasm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(chasm)
	# Two wind-sheared banks soften the intersections of the valley floor
	# and distant ridges without misting over the combat surface.
	for i in 2:
		var bank := _mesh(pm, _mat_chasm.duplicate())
		bank.position = Vector3(-6,-8.0+i*4.0,0)
		bank.material_override.render_priority = -11 + i
		bank.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		bank.material_override.set_shader_parameter("layer", float(i+1))

	# Dramatic snow-capped jagged alpine mountain peaks framing the horizon (NW, N, NE, E)
	var peaks := [
		[Vector3(-72.0, -4.0, -18.0), 22.0, 34.0, 18.0, 1],
		[Vector3(-62.0, -4.0, -44.0), 24.0, 38.0, 20.0, 2],
		[Vector3(-28.0, -5.0, -36.0), 22.0, 30.0, 18.0, 3],
		[Vector3(-4.0, -5.0, -38.0), 26.0, 34.0, 20.0, 4],
		[Vector3(24.0, -5.0, -50.0), 24.0, 36.0, 20.0, 5],
		[Vector3(68.0, -5.0, -38.0), 24.0, 32.0, 22.0, 6],
		[Vector3(71.0, -5.0, -6.0), 22.0, 28.0, 20.0, 7],
		[Vector3(-72.0, -4.0, 8.0), 18.0, 26.0, 18.0, 8],
	]
	for i in 52:
		var x := -86.0 + (i % 26) * 6.0
		var z := -25.0 if i < 26 else 14.0
		_relief.crag(Vector3(x, -19, z + sin(i * 13.2) * 7), 5.8, 12 + sin(i * 25.7) * 4, true)
	for pk in peaks:
		_mountain_peak(pk[0], pk[1], pk[2], pk[3], pk[4])


# --- Zone 1: Clifftop Outpost & Waypoint Start -------------------------------------

func _build_zone1_clifftop_outpost() -> void:
	var c := ENTRY_CENTER
	# Snowy cliff terrace base + carved flagstone central courtyard
	_platform_rect(c, Vector2(18.0, 16.0), _mat_snow_floor)
	_block(c + Vector3(0.0, 0.015, 0.4), Vector3(11.4, 0.012, 10.6), 0.0, _mat_flagstone, false)
	_relief.paving(c + Vector3(0, 0.065, 0.4), Vector2(11.4,10.6), 9, 11)

	# Inset coping and a sculpted medallion set the waypoint into the floor.
	var seal := c + Vector3(0, 0.073, 0.4)
	for radius: float in [1.99,2.15,2.48]:
		_mesh(_ring_mesh(seal, radius-0.078, radius, 72, 6), _mat_iron)
	for side: float in [-1.0,1.0]:
		for i in 12:
			var x := (i-5.5) * 0.95
			var z := (i-5.5) * 0.88
			var tint := Color.WHITE * (0.66 if i % 3 else 1.08)
			_relief.stone.add_box(Vector3(0.93,0.092,0.38),Transform3D(Basis.IDENTITY,c + Vector3(x,0.032,0.4+side*5.45)),tint)
			_relief.stone.add_box(Vector3(0.38,0.092,0.86),Transform3D(Basis.IDENTITY,c + Vector3(side*5.85,0.032,0.4+z)),tint)

	# Connector deck NE from Outpost archway to Fork Plaza
	var arch_pos := Vector3(-44.0, 0.0, 7.2)
	var conn_mid := (arch_pos + FORK_CENTER) * 0.5
	var conn_delta := FORK_CENTER - arch_pos
	var conn_yaw := rad_to_deg(atan2(-conn_delta.z, conn_delta.x))
	_block(conn_mid + Vector3(0.0, -0.3 + 0.005, 0.0), Vector3(conn_delta.length() + 4.5, 0.6, 8.2), conn_yaw, _mat_snow_floor, false, true)
	_block(conn_mid + Vector3(0.0, -4.2, 0.0), Vector3(conn_delta.length() + 3.0, 7.2, 6.8), conn_yaw, _mat_cliff_rock, false)

	# Fork Plaza (hub connecting Outpost, Cliffside Cave, and Chasm Bridge)
	_platform_cylinder(FORK_CENTER, 6.2, _mat_snow_floor)

	# Waypoint Rune Circle on the flagstone plaza
	var wp_ring := FxKit.shader_material(RUNE_SHADER, {
		"main_color": TRUE_ICE_CYAN,
		"hot_color": FROST_WHITE,
		"fill_color": Color(0.04, 0.24, 0.36, 0.26),
		"extent": 1.12,
		"expand": 1.0,
		"fade": 0.14,
		"seed": 3.1,
	})
	var wp_disc := FxKit.mesh_node(self, FxKit.floor_quad(4.6), wp_ring)
	wp_disc.position = c + Vector3(0.0, 0.083, 0.4)

	# Glowing Cyan Waypoint Cube on stone pedestal (south edge of plaza)
	_build_waypoint_cube(c + Vector3(0.0, 0.0, 6.4))

	# Hanging Cyan Lantern Post on SW corner of plaza & at the Fork
	_build_cyan_lantern_post(c + Vector3(-6.8, 0.0, 4.8), 15.0)
	_build_cyan_lantern_post(FORK_CENTER + Vector3(-2.6, 0.0, -3.2), -25.0)

	# Nordic Timber Snow-Roofed Cabin on the west side of the plaza
	_build_nordic_cabin(c + Vector3(-7.6, 0.0, -2.4), 16.0)

	# Snow-dusted Alpine Pine Trees framing the cabin & western cliffs
	var pines := [
		[Vector3(-62.5, 0.0, 16.5), 1.35],
		[Vector3(-64.0, 0.0, 10.5), 1.55],
		[Vector3(-62.0, 0.0, 4.2), 1.25],
		[Vector3(-56.5, 0.0, 1.5), 1.15],
		[Vector3(-54.0, 0.0, -5.5), 1.45],
		[Vector3(-60.5, 0.0, 20.0), 1.10],
	]
	for pn in pines:
		_kit.fir(pn[0], pn[1]*.84)
	for pos in [Vector3(-54,0,-10), Vector3(-53,0,-15), Vector3(-51,0,-18), Vector3(-59,0,2), Vector3(-61,0,18), Vector3(-10,0,-14)]:
		_kit.fir(pos, 1.0)

	# Gothic Stone Exit Archway flanked by 2 WARM AMBER-GOLD Fire Braziers
	_kit.gate(arch_pos,-43.0,4.15,5.55)
	_place_warm_brazier(arch_pos + Vector3(-2.65, 0.0, -1.50), 1)
	_place_warm_brazier(arch_pos + Vector3(1.33, 0.0, 2.56), 2)

	# Glacial shrine on the SE corner of the outpost
	_ice_spire_cluster(c + Vector3(7.4, 0.0, 5.8), 0.75, 101)
	var shrine_light := OmniLight3D.new()
	shrine_light.light_color = TRUE_ICE_CYAN
	shrine_light.light_energy = 0.52
	shrine_light.omni_range = 6.5
	shrine_light.position = c + Vector3(7.2, 1.4, 5.6)
	add_child(shrine_light)


# --- Zone 2: Branching Cliffside Cave (NW optional branch) -------------------------

func _build_zone2_cliffside_cave() -> void:
	# Curved walkable snow ridge from Fork Plaza NW to the Cliffside Cave terrace
	var pts: Array[Vector3] = [
		FORK_CENTER + Vector3(-1.0, 0.0, -2.5),
		Vector3(-45.5, 0.0, -5.0),
		Vector3(-49.0, 0.0, -11.5),
		Vector3(-47.0, 0.0, -17.5),
		CAVE_CENTER,
	]
	var path_w := 6.8
	for i in pts.size() - 1:
		var a := pts[i]
		var b := pts[i + 1]
		var mid := (a + b) * 0.5
		var d := b - a
		var yaw := rad_to_deg(atan2(-d.z, d.x))
		_block(mid + Vector3(0.0, -0.3 + 0.004, 0.0), Vector3(d.length() + 1.8, 0.6, path_w), yaw, _mat_snow_floor, false, true)
		_block(mid + Vector3(0.0, -4.0, 0.0), Vector3(d.length() + 1.2, 6.8, path_w - 1.2), yaw, _mat_cliff_rock, false)

	# Cliffside Cave Terrace
	_platform_cylinder(CAVE_CENTER, 7.6, _mat_snow_floor)

	# Crumbling Gothic Stone Ruin Arch on the east rim of the cave terrace
	_glacial_arch(CAVE_CENTER + Vector3(5.6, 0.0, 1.4), 72.0, 3.8, 5.0)

	# Recessed dark Cliffside Cave Mouth built into the NW mountain face + WARM AMBER TORCH
	var cave_mouth := CAVE_CENTER + Vector3(-2.8, 0.0, -5.2)
	_block(cave_mouth + Vector3(0, 2, -0.8), Vector3(8, 4, 1), 0, null, true)
	var recess := StandardMaterial3D.new()
	recess.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	recess.albedo_color = Color("0e1621")
	_block(cave_mouth + Vector3(0, 1.8, 0.25), Vector3(4.8, 3.8, 0.3), 0, recess, false)
	for signum: float in [-1.0, 1.0]:
		for i in 5:
			var anchor := cave_mouth + Vector3(signum * (3.2 + i*0.66), -3, 0.24 - i*0.58)
			_relief.crag(anchor, 1.85 + i*0.25, 8 + sin(i*2.45) + i*0.56)
	_relief.crag(cave_mouth + Vector3(0, 3.2, -1.45), 2.88, 3.95, true)
	for i in 19:
		var h := 0.4 + 0.32 * sin(i*2.78)
		_relief.ice.add_cylinder(0.117, 0.01, h, Transform3D(Basis.IDENTITY, cave_mouth + Vector3((i-9)*0.19,3.25-h*0.5,0.64)), Color.WHITE, 5)
	_place_warm_brazier(cave_mouth + Vector3(2.15, 0.0, 3.15), 3)

	# Hanging iron chain strung from the Cave Cliff across the chasm to the Guardian Statue
	_build_iron_chain(CAVE_CENTER + Vector3(5.8, 0.6, 4.5), ridge_point(0.48) + Vector3(0.0, 2.0, -3.8), 2.4)


# --- Zone 3: Stone Chasm Bridge with Guardian Statue -------------------------------

func _build_zone3_chasm_bridge() -> void:
	var delta := BRIDGE_END - BRIDGE_START
	var length := delta.length()
	var mid := (BRIDGE_START + BRIDGE_END) * 0.5
	var yaw := rad_to_deg(atan2(-delta.z, delta.x))
	var side := ridge_side(0.5)
	var half_w := BRIDGE_WIDTH * 0.5

	# Carved gothic flagstone bridge deck + heavy masonry arch understructure
	_block(mid + Vector3(0.0, -0.32 + 0.01, 0.0), Vector3(length + 2.2, 0.64, BRIDGE_WIDTH), yaw, _mat_flagstone, false, true)
	_block(mid + Vector3(0.0, -1.5, 0.0), Vector3(length + 0.6, 1.9, BRIDGE_WIDTH - 0.8), yaw, _mat_gothic_stone, false)

	_relief.paving(mid + Vector3.UP * 0.055, Vector2(length + 1.9, 6.34), 17, 7, deg_to_rad(yaw))
	for signum in [-1.0, 1.0]:
		var rail := mid + side * float(signum) * (half_w - 0.35)
		for i in 16:
			var pos := rail + delta * ((i + 0.5) / 16.0 - 0.5)
			pos.y = 0.95 if signum > 0 else 0.75
			_relief.stone.add_box(Vector3(length / 16 - 0.045, 0.22, 0.88), Transform3D(Basis(Vector3.UP, deg_to_rad(yaw)), pos), Color.WHITE)
	# Tall gothic stone bridge piers descending into the misty abyss
	for t_val: float in [0.22, 0.50, 0.78]:
		var p := ridge_point(t_val)
		_block(p + Vector3(0.0, -9.5, 0.0), Vector3(2.4, 17.5, BRIDGE_WIDTH - 0.6), yaw, _mat_gothic_stone, false)
		for h: float in [-1.85,-2.3,-3.3,-7.6]:
			_block(p + Vector3.UP * h,Vector3(2.94,0.28,BRIDGE_WIDTH + 0.38),yaw,_mat_gothic_stone,false)

	# Low notched stone parapets + invisible chasm edge WORLD colliders
	_block(mid + side * (half_w - 0.35) + Vector3(0.0, 0.45, 0.0), Vector3(length + 1.0, 0.9, 0.7), yaw, _mat_gothic_stone, false)
	_block(mid - side * (half_w - 0.35) + Vector3(0.0, 0.35, 0.0), Vector3(length + 1.0, 0.7, 0.65), yaw, _mat_gothic_stone, false)
	_block(mid + side * (half_w + 0.35) + Vector3(0.0, 2.5, 0.0), Vector3(length + 0.8, 5.0, 0.9), yaw, null, true)
	_block(mid - side * (half_w + 0.35) + Vector3(0.0, 2.5, 0.0), Vector3(length + 0.8, 5.0, 0.9), yaw, null, true)

	# 4 WARM AMBER-GOLD Fire Braziers at the 4 corners of the Chasm Bridge!
	_place_warm_brazier(ridge_point(0.06) + side * (half_w - 0.55), 4)
	_place_warm_brazier(ridge_point(0.06) - side * (half_w - 0.55), 5)
	_place_warm_brazier(ridge_point(0.94) + side * (half_w - 0.55), 6)
	_place_warm_brazier(ridge_point(0.94) - side * (half_w - 0.55), 7)

	# Monumental Guardian Warrior Statue on the north parapet mid-bridge
	var statue_pos := ridge_point(0.48) + side * (half_w + 0.35)
	_build_guardian_statue(statue_pos, yaw)
	var statue_rim := OmniLight3D.new()
	statue_rim.light_color = Color(0.72, 0.84, 0.98)
	statue_rim.light_energy = 1.8
	statue_rim.omni_range = 9.0
	statue_rim.position = statue_pos + Vector3(0.0, 4.2, 2.2)
	add_child(statue_rim)

	# Hanging catenary iron chains slung across the chasm beneath the bridge
	_build_iron_chain(
		ridge_point(0.22) - side * (half_w - 0.02) + Vector3(0.0, -1.8, 0.0),
		ridge_point(0.50) - side * (half_w - 0.02) + Vector3(0.0, -1.4, 0.0),
		2.0
	)
	_build_iron_chain(
		ridge_point(0.50) - side * (half_w - 0.02) + Vector3(0.0, -1.4, 0.0),
		ridge_point(0.78) - side * (half_w - 0.02) + Vector3(0.0, -1.8, 0.0),
		3.0
	)


# --- Zone 4: Ruined Courtyard / Frost Gauntlet -------------------------------------

func _build_zone4_ruined_courtyard() -> void:
	var c := GAUNTLET_CENTER
	var w := GAUNTLET_HALF_X * 2.0
	var d := GAUNTLET_HALF_Z * 2.0
	_platform_rect(c, Vector2(w, d), _mat_snow_floor)

	# Carved center rune circle (Gauntlet trigger + 2-wave arena)
	_mesh(_ring_mesh(c + Vector3(0.0, 0.018, 0.0), 5.2, 6.3, 48, 4.0), _mat_rune_ring)
	_gauntlet_ring_mat = FxKit.shader_material(RUNE_SHADER, {
		"main_color": TRUE_ICE_CYAN,
		"hot_color": FROST_WHITE,
		"fill_color": Color(0.06, 0.30, 0.44, 0.30),
		"extent": 1.15,
		"expand": 1.0,
		"fade": 0.12,
		"seed": 7.7,
	})
	var trigger_disc := FxKit.mesh_node(self, FxKit.floor_quad(GAUNTLET_TRIGGER_RADIUS * 2.0), _gauntlet_ring_mat)
	trigger_disc.position = c + Vector3(0.0, FxKit.FLOOR_LIFT + 0.01, 0.0)

	# Gothic Colonnade Arcade along the north-west wall (matching concept art)
	for i in 4:
		var ax := c.x - 9.2 + float(i) * 3.2
		_glacial_arch(Vector3(ax, 0.0, c.z - GAUNTLET_HALF_Z + 0.6), 0.0, 2.8, 5.2)
	# Ruined snow-roofed gothic gatehouse on the north-east
	_block(c + Vector3(5.6, 2.7, -GAUNTLET_HALF_Z + 0.6), Vector3(8.2, 5.4, 2.2), 0.0, _mat_gothic_stone, true)
	_block(c + Vector3(5.6, 5.65, -GAUNTLET_HALF_Z + 0.6), Vector3(8.8, 0.65, 2.8), 0.0, _mat_snow_floor, false)

	for i in 4:
		var x := 1.8 + 2.52 * i
		_block(Vector3(x, 2.7,-11.7),Vector3(0.78,5.4,0.94),0,_mat_gothic_stone,false)
		for y: float in [0.38, 3.6, 5.1]:
			_block(Vector3(x,y,-11.7),Vector3(1.04,0.36,1.18),0,_mat_gothic_stone,false)
	for i in 3:
		_glacial_arch(Vector3(3.06 + i*2.52, 0, -11.52),0,2.42,4.26)
	_block(Vector3(-4.7,5.34,-12.86),Vector3(13.1,0.5,1.55),0,_mat_gothic_stone,false)
	for i in 9:
		_block(Vector3(-10.6+i*1.46,5.67,-12.86),Vector3(1.44,0.24,1.7),0,_mat_snow_floor,false)

	# Broken weathered boulders & ruin pillars framing the courtyard
	_place_glb(MODEL_PILLAR_BROKEN, c + Vector3(-9.5, 0.0, 6.2), 20.0, 1.0, "CourtyardPillarSW", true, 0.55)
	_place_glb(MODEL_PILLAR_BROKEN, c + Vector3(9.5, 0.0, -6.4), -35.0, 1.0, "CourtyardPillarNE", true, 0.55)
	_ice_spire_cluster(c + Vector3(11.6, 0.0, -7.8), 1.05, 41)

	# Invisible perimeter WORLD colliders (leaving West Bridge, East Boss Stairs, and SE Cavern Tunnel open)
	# North wall
	_block(Vector3(c.x, 2.5, c.z - GAUNTLET_HALF_Z - 0.4), Vector3(w + 1.5, 5.0, 1.2), 0.0, null, true)
	# West wall (split around Bridge at z = -3.5)
	_block(Vector3(c.x - GAUNTLET_HALF_X - 0.4, 2.5, c.z - 6.8), Vector3(1.2, 5.0, 5.6), 0.0, null, true)
	_block(Vector3(c.x - GAUNTLET_HALF_X - 0.4, 2.5, c.z + 5.6), Vector3(1.2, 5.0, 7.6), 0.0, null, true)
	# South wall (open on SE x = 5..11 for Cavern Tunnel)
	_block(Vector3(c.x - 3.6, 2.5, c.z + GAUNTLET_HALF_Z + 0.4), Vector3(16.2, 5.0, 1.2), 0.0, null, true)
	# East wall (open around z = -8..-1 for Boss Steps)
	_block(Vector3(c.x + GAUNTLET_HALF_X + 0.4, 2.5, c.z + 5.0), Vector3(1.2, 5.0, 8.8), 0.0, null, true)


# --- Zone 5: Ice Crystal Cavern & Pillar Arena (SE underground branch) -------------

func _build_zone5_underground_caverns() -> void:
	# Walkable SE cave tunnel from Ruined Courtyard (8.5, 5.5) into the Cavern Hub (16.5, 13.5)
	var tunnel_a := Vector3(8.2, 0.0, 5.2)
	var tunnel_b := Vector3(16.8, 0.0, 13.5)
	var t_mid := (tunnel_a + tunnel_b) * 0.5
	var t_d := tunnel_b - tunnel_a
	var t_yaw := rad_to_deg(atan2(-t_d.z, t_d.x))
	var t_side := Vector3(t_d.z, 0.0, -t_d.x).normalized()

	_block(t_mid + Vector3(0.0, -0.3 + 0.006, 0.0), Vector3(t_d.length() + 3.0, 0.6, 6.2), t_yaw, _mat_flagstone, false, true)
	_block(t_mid + Vector3(0.0, -3.6, 0.0), Vector3(t_d.length() + 2.0, 6.0, 5.4), t_yaw, _mat_cavern_rock, false)
	_block(t_mid + t_side * 3.5 + Vector3(0.0, 2.5, 0.0), Vector3(t_d.length() + 0.6, 5.0, 0.9), t_yaw, null, true)
	_block(t_mid - t_side * 3.5 + Vector3(0.0, 2.5, 0.0), Vector3(t_d.length() + 0.6, 5.0, 0.9), t_yaw, null, true)

	# Warm-lit stone cave tunnel entrance arch (signature warm amber glow in the concept map!)
	_glacial_arch(tunnel_a + Vector3(1.0, 0.0, 1.0), -45.0, 4.4, 4.8)
	_place_warm_brazier(tunnel_a + Vector3(-1.4, 0.0, 2.2), 8)
	var tunnel_glow := OmniLight3D.new()
	tunnel_glow.light_color = WARM_FIRE_AMBER
	tunnel_glow.light_energy = 3.2
	tunnel_glow.omni_range = 10.0
	tunnel_glow.position = tunnel_a + Vector3(1.4, 2.2, 1.4)
	add_child(tunnel_glow)

	# Cavern Hub linking Ice Crystal Cavern (SW) and Pillar Arena (E)
	_platform_cylinder(tunnel_b, 5.6, _mat_cavern_rock)

	# --- 5A: Ice Crystal Cavern (SW) ---
	var cc := CRYSTAL_CAVERN_CENTER
	_platform_rect(cc, Vector2(14.5, 12.5), _mat_cavern_rock)
	# Connector from Cavern Hub to Ice Crystal Cavern
	var c_mid := (tunnel_b + cc) * 0.5
	var c_d := cc - tunnel_b
	var c_yaw := rad_to_deg(atan2(-c_d.z, c_d.x))
	_block(c_mid + Vector3(0.0, -0.3 + 0.008, 0.0), Vector3(c_d.length() + 2.5, 0.6, 5.6), c_yaw, _mat_cavern_rock, false, true)

	_place_warm_brazier(cc + Vector3(4.6, 0.0, -4.6), 9)
	# Cavern perimeter colliders
	_block(cc + Vector3(-7.6, 2.5, 0.0), Vector3(1.2, 5.0, 13.5), 0.0, null, true)
	_block(cc + Vector3(0.0, 2.5, 6.6), Vector3(15.5, 5.0, 1.2), 0.0, null, true)
	_block(cc + Vector3(7.6, 2.5, 1.8), Vector3(1.2, 5.0, 9.6), 0.0, null, true)
	_block(cc + Vector3(-3.0, 2.5, -6.6), Vector3(9.5, 5.0, 1.2), 0.0, null, true)

	# --- 5B: Pillar Arena (East underground chamber) ---
	var pa := PILLAR_ARENA_CENTER
	# Passage connecting Cavern Hub to Pillar Arena
	var p_mid := (tunnel_b + pa) * 0.5
	var p_d := pa - tunnel_b
	var p_yaw := rad_to_deg(atan2(-p_d.z, p_d.x))
	# Extend the boundary only. The visible deck is the Blender span.
	_relief.floor_piece(p_mid, Vector2(p_d.length()*.5, 1.67),deg_to_rad(p_yaw))
	_kit.caves(tunnel_b, cc, pa)
	_platform_cylinder(pa, 9.2, _mat_cavern_rock)
	# 6 tall dark gothic flame pillars crowned with blazing cyan fire ringing the Pillar Arena
	for i in 6:
		var deg := 24.0 + float(i) * 60.0
		var pos := pa + LevelMeshKit.direction(deg) * 7.2
		var pillar := _place_glb(MODEL_PILLAR, pos, deg, 1.05, "PillarArenaCol_%d" % i, true, 0.65)
		if pillar:
			var top := 0.0
			for part: MeshInstance3D in pillar.find_children("*", "MeshInstance3D"):
				var bounds: AABB = (global_transform.affine_inverse() * part.global_transform) * part.get_aabb()
				top = maxf(top, bounds.end.y)
			_place_cyan_flame_only(pos + Vector3.UP * (top + 0.65), 20 + i)


# --- Zone 6: Portal Boss Arena (NE climax) -----------------------------------------

func _build_zone6_portal_boss_arena() -> void:
	var c := CITADEL_CENTER

	# Wide stepped stone causeway connecting Ruined Courtyard East to Portal Boss Arena
	var x0 := GAUNTLET_CENTER.x + GAUNTLET_HALF_X - 0.4
	var x1 := c.x - ARENA_RADIUS + 1.0
	var mid_x := (x0 + x1) * 0.5
	var len_x := x1 - x0
	var cause_z := -7.5
	_block(Vector3(mid_x, -0.3 + 0.01, cause_z), Vector3(len_x + 2.0, 0.6, 6.8), 0.0, _mat_flagstone, false, true)
	_block(Vector3(mid_x, -3.4, cause_z), Vector3(len_x + 1.0, 5.8, 5.8), 0.0, _mat_cliff_rock, false)
	# Decorative wide stone step strips across the causeway
	for s in 5:
		var sx := lerpf(x0 + 1.0, x1 - 0.6, float(s) / 4.0)
		_block(Vector3(sx, 0.02, cause_z), Vector3(0.65, 0.05, 6.4), 0.0, _mat_gothic_stone, false)
	for side_s: float in [-1.0, 1.0]:
		_block(Vector3(mid_x, 0.34, cause_z + side_s * 3.45), Vector3(len_x + 1.0, 0.68, 0.55), 0.0, _mat_gothic_stone, false)
		_block(Vector3(mid_x, 2.5, cause_z + side_s * 3.85), Vector3(len_x + 1.4, 5.0, 0.9), 0.0, null, true)

	# Circular gothic stone Boss Arena disc + rugged snowy cliff pedestal
	_platform_cylinder(c, ARENA_RADIUS, _mat_flagstone)

	# CENTERPIECE: Swirling Violet-Indigo & Electric-Cyan Portal Floor!
	var portal_quad := MeshInstance3D.new()
	portal_quad.name = "BossPortalFloor"
	var pq := PlaneMesh.new()
	pq.size = Vector2(21.6, 21.6)
	portal_quad.mesh = pq
	portal_quad.position = c + Vector3(0.0, 0.028, 0.0)
	portal_quad.material_override = _mat_portal_floor
	portal_quad.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(portal_quad)

	# Carved stone curb lip framing the swirling portal floor
	_mesh(_ring_mesh(c + Vector3(0.0, 0.036, 0.0), 10.6, 11.4, 64, 8.0), _mat_rune_ring)

	# Violet-cyan portal uplight illuminating the Boss & surrounding gothic arches
	var portal_light := OmniLight3D.new()
	portal_light.name = "PortalCoreLight"
	portal_light.light_color = Color(0.36, 0.62, 1.0)
	portal_light.light_energy = 4.0
	portal_light.omni_range = 18.0
	portal_light.position = c + Vector3(0.0, 3.6, 0.0)
	add_child(portal_light)

	# Outer rim stone curbs broken at the west entrance
	for k in 40:
		var a := k * 9.0 + 4.5
		if LevelMeshKit.angle_gap(a, 270.0) < ARENA_ENTRY_HALF_DEG + 4.0:
			continue
		var h := 0.36 + 0.14 * float(k % 3)
		_block(
			c + LevelMeshKit.direction(a) * (ARENA_RADIUS - 0.45) + Vector3(0.0, h * 0.5, 0.0),
			Vector3(2.1, h, 0.72), -a, _mat_gothic_stone, false
		)

	# Gothic Stone Arches framing the Portal Boss Arena
	for arch in [[34.0, 4.4, 6.6], [326.0, 4.4, 6.6], [88.0, 4.8, 7.0], [142.0, 3.8, 4.2], [218.0, 3.8, 4.2]]:
		_glacial_arch(c + LevelMeshKit.direction(arch[0]) * (ARENA_RADIUS - 0.5), arch[0], arch[1], arch[2])

	# 6 Blazing Cyan Flame Braziers ringing the Boss Arena
	var b_idx := 30
	for deg: float in [16.0, 62.0, 118.0, 174.0, 234.0, 308.0]:
		var bpos := c + LevelMeshKit.direction(deg) * 13.0
		_place_cyan_brazier(bpos, b_idx)
		b_idx += 1

	# Fractured ice slabs ringing the arena rim
	for spire_deg: float in [48.0, 102.0, 156.0, 246.0, 294.0, 344.0]:
		var sc := 1.45 if (spire_deg < 70.0 or spire_deg > 290.0) else 1.05
		_ice_spire_cluster(c + LevelMeshKit.direction(spire_deg) * (ARENA_RADIUS + 0.7), sc, int(spire_deg))

	# Stone Gargoyles flanking the Boss Arena entrance
	_place_glb(MODEL_STONE_GARGOYLE, Vector3(19.2, 0.0, -11.4), -55.0, 1.15, "CitadelGargoyleNorth", true, 0.85)
	_place_glb(MODEL_STONE_GARGOYLE, Vector3(19.2, 0.0, -3.6), -125.0, 1.15, "CitadelGargoyleSouth", true, 0.85)

	# Perched Crystal Dragon on the north crag overlooking the Portal Boss Arena
	var perch_pos := c + Vector3(0.0, 0.0, -(ARENA_RADIUS + 1.0))
	for i in 11:
		_relief.crag(perch_pos + LevelMeshKit.direction(i * 32.0) * 3.5 + Vector3.DOWN * 9, 2.25, 12.9 + sin(i * 1.7))
	_block(perch_pos + Vector3(0.0, 1.8, -0.5), Vector3(7.4, 4.2, 5.0), 0.0, _mat_cliff_rock, false)
	_block(perch_pos + Vector3(0.0, 3.65, -0.2), Vector3(6.2, 0.7, 4.2), 0.0, _mat_snow_floor, false)
	var dragon := _place_glb(MODEL_CRYSTAL_DRAGON, perch_pos + Vector3(0.0, 4.0, -0.1), 0.0, 1.55, "CrystalDragonPerch")
	if dragon != null:
		dragon.rotation_degrees.x = 8.0
	var dragon_light := OmniLight3D.new()
	dragon_light.light_color = TRUE_ICE_CYAN
	dragon_light.light_energy = 3.8
	dragon_light.omni_range = 14.0
	dragon_light.position = perch_pos + Vector3(0.0, 7.0, 2.2)
	add_child(dragon_light)

	# Invisible perimeter WORLD ring wall, open across the west entrance
	var from := 270.0 + ARENA_ENTRY_HALF_DEG + 3.0
	var span := 360.0 - (ARENA_ENTRY_HALF_DEG + 3.0) * 2.0
	var segs := 37
	var r := ARENA_WALK_RADIUS + 0.35
	for k in segs:
		var a0 := from + span * k / segs
		var a1 := from + span * (k + 1) / segs
		var p0 := c + LevelMeshKit.direction(a0) * r
		var p1 := c + LevelMeshKit.direction(a1) * r
		var d := p1 - p0
		_block(
			(p0 + p1) * 0.5 + Vector3(0.0, 2.5, 0.0),
			Vector3(d.length() + 0.3, 5.0, 0.75),
			rad_to_deg(atan2(-d.z, d.x)), null, true
		)


# --- Gates & Region Portal ---------------------------------------------------------

func _build_gates() -> void:
	var west_x := GAUNTLET_CENTER.x - GAUNTLET_HALF_X
	var east_x := GAUNTLET_CENTER.x + GAUNTLET_HALF_X
	_gauntlet_gate = _make_energy_gate(Vector3(west_x, 0.0, -3.5), 7.4, FROST_GLOW)
	_boss_path_gate = _make_energy_gate(Vector3(east_x, 0.0, -7.5), 7.0, TRUE_ICE_CYAN)
	var entry_x := CITADEL_CENTER.x - (ARENA_WALK_RADIUS + 0.2) * cos(deg_to_rad(ARENA_ENTRY_HALF_DEG))
	_boss_gate = _make_energy_gate(Vector3(entry_x, 0.0, -7.5), 7.8, PORTAL_VIOLET)
	set_gauntlet_sealed(false)
	set_boss_path_open(false)
	set_boss_sealed(false)

	_region_portal = Node3D.new()
	_region_portal.name = "RegionPortal"
	_region_portal.position = REGION_PORTAL_SPOT
	_region_portal.visible = false
	add_child(_region_portal)
	var pmat := FxKit.shader_material(RUNE_SHADER, {
		"main_color": TRUE_ICE_CYAN,
		"hot_color": FROST_WHITE,
		"fill_color": Color(0.06, 0.28, 0.50, 0.58),
		"extent": 1.2,
		"expand": 1.0,
		"fade": 1.0,
		"seed": 19.3,
	})
	var disc := FxKit.mesh_node(_region_portal, FxKit.floor_quad(4.8), pmat)
	disc.position.y = FxKit.FLOOR_LIFT
	var pl := OmniLight3D.new()
	pl.light_color = TRUE_ICE_CYAN
	pl.light_energy = 4.2
	pl.omni_range = 10.0
	pl.position.y = 1.8
	_region_portal.add_child(pl)


func _make_energy_gate(pos: Vector3, width: float, col: Color) -> Array:
	var vis := Node3D.new()
	vis.position = pos
	add_child(vis)
	var lattice := LevelMeshKit.Builder.new()
	for i in 15:
		var z := (i / 14.0 - 0.5) * width
		var h := 2.4 + 0.45 * cos(i * PI)
		lattice.add_box(Vector3(0.16,h,0.16), Transform3D(Basis.IDENTITY, Vector3(0,h*0.5,z)), Color.WHITE)
		lattice.add_cylinder(0.01,0.21,0.57,Transform3D(Basis.IDENTITY,Vector3(0,h+0.27,z)),Color.WHITE,4)
	for y: float in [0.4,1.9]:
		lattice.add_box(Vector3(0.24,0.2,width), Transform3D(Basis.IDENTITY,Vector3(0,y,0)),Color.WHITE)
	var grille := MeshInstance3D.new()
	grille.mesh = lattice.commit()
	grille.material_override = _mat_iron
	vis.add_child(grille)
	var seal := MeshInstance3D.new()
	var gem := BoxMesh.new()
	gem.size = Vector3(0.38,0.84,0.84)
	seal.mesh = gem
	seal.rotation.x = PI / 4
	seal.position.y = 1.3
	seal.material_override = Glow.material(col, 0.76, 1.0)
	vis.add_child(seal)

	var body := StaticBody3D.new()
	body.collision_layer = PhysicsLayers.WORLD
	body.collision_mask = 0
	body.position = pos
	var cs := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(0.85, 5.0, width)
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


# --- Custom Concept-Art Landmarks --------------------------------------------------

func _build_nordic_cabin(pos: Vector3, yaw_deg: float) -> void:
	var root := Node3D.new()
	root.name = "OutpostNordicCabin"
	root.position = pos
	root.rotation_degrees.y = yaw_deg
	_props_root.add_child(root)

	# Exposed beams, plank gable and a recessed leaded window.
	var frame := LevelMeshKit.Builder.new()
	var brown := Color("563c30")
	for i in 15:
		var x := (i - 7) * 0.31
		var height := 4.94 - absf(x) * 0.86
		frame.add_box(Vector3(0.29, height, 0.16), Transform3D(Basis.IDENTITY, Vector3(x, height * 0.5, 3.13)), brown.lightened(0.02 * (i % 4)))
	for signum: float in [-1.0, 1.0]:
		for i in 6:
			var tr := Transform3D(Basis.IDENTITY, Vector3(2.31 * signum, 1.65, 3.05 - 1.22 * i))
			frame.add_box(Vector3(0.24, 3.45, 0.24), tr, brown.darkened(0.36))
		for z: float in [3.52, 2.2, 0.0, -2.2, -3.52]:
			frame.add_box(Vector3(4.55, 0.31, 0.21), Transform3D(Basis(Vector3.BACK, -signum * 0.73), Vector3(signum * 1.45, 4.02, z)), brown)
		frame.add_box(Vector3(0.26,0.25,7.55),Transform3D(Basis.IDENTITY,Vector3(signum * 2.84,2.74,0)),brown)
	for y: float in [0.25, 1.6, 3.15]:
		frame.add_box(Vector3(4.88,0.16,0.24),Transform3D(Basis.IDENTITY,Vector3(0,y,3.21)),brown.darkened(0.4))
	for x: float in [-0.78,-0.26,0.26,0.78]:
		frame.add_box(Vector3(0.12,1.5,0.24), Transform3D(Basis.IDENTITY,Vector3(x,1.6,3.21)),brown)
	var timber := StandardMaterial3D.new()
	timber.vertex_color_use_as_albedo = true
	timber.vertex_color_is_srgb = true
	var beams := MeshInstance3D.new()
	beams.mesh = frame.commit()
	beams.material_override = timber
	root.add_child(beams)
	var window := MeshInstance3D.new()
	var glass := BoxMesh.new()
	glass.size = Vector3(1.58,1.34,0.06)
	window.mesh = glass
	window.position = Vector3(0,1.6,3.25)
	window.material_override = Glow.material(Color("ff7b22"), 1.15, 1.0)
	root.add_child(window)
	_block(pos + Vector3.UP * 1.55, Vector3(4.6,3.1,6.2), yaw_deg, null, true)
	# Light spilled from the window picks out nearby snow and timber.
	var glow := OmniLight3D.new()
	glow.light_color = Color("ff9c45")
	glow.light_energy = 2.3
	glow.omni_range = 4.8
	glow.position = Vector3(0,1.65,3.88)
	root.add_child(glow)
	# Timber walls
	var body_mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(4.6, 3.2, 6.2)
	body_mi.mesh = bm
	body_mi.position = Vector3(0.0, 1.6, 0.0)
	body_mi.material_override = _mat_timber
	root.add_child(body_mi)

	# Steep snow-drifted pitched gable roof (two angled slabs)
	for s: float in [-1.0, 1.0]:
		var roof := MeshInstance3D.new()
		var rm := BoxMesh.new()
		rm.size = Vector3(3.8, 0.42, 7.0)
		roof.mesh = rm
		roof.position = Vector3(s * 1.45, 3.9, 0.0)
		roof.rotation_degrees.z = -s * 42.0
		roof.material_override = _mat_snow_floor
		root.add_child(roof)

	# Recessed warm glowing cottage doorway facing east toward the plaza
	var door := MeshInstance3D.new()
	var dm := BoxMesh.new()
	dm.size = Vector3(0.25, 2.2, 1.5)
	door.mesh = dm
	door.position = Vector3(2.3, 1.1, 0.0)
	door.material_override = Glow.material(WARM_FIRE_AMBER, 1.5, 1.0)
	root.add_child(door)

	var cabin_light := OmniLight3D.new()
	cabin_light.light_color = WARM_FIRE_AMBER
	cabin_light.light_energy = 1.6
	cabin_light.omni_range = 7.0
	cabin_light.position = Vector3(3.1, 1.8, 0.0)
	root.add_child(cabin_light)


func _build_waypoint_cube(pos: Vector3) -> void:
	var root := Node3D.new()
	root.name = "WaypointCube"
	root.position = pos
	_props_root.add_child(root)

	var plinth := MeshInstance3D.new()
	var pm := BoxMesh.new()
	pm.size = Vector3(1.5, 0.55, 1.5)
	plinth.mesh = pm
	plinth.position = Vector3(0.0, 0.28, 0.0)
	plinth.material_override = _mat_gothic_stone
	root.add_child(plinth)

	var cube := MeshInstance3D.new()
	var cm := BoxMesh.new()
	cm.size = Vector3(0.85, 0.85, 0.85)
	cube.mesh = cm
	cube.position = Vector3(0.0, 1.25, 0.0)
	cube.rotation_degrees = Vector3(24.0, 45.0, 18.0)
	cube.material_override = _mat_crystal
	var edging := LevelMeshKit.Builder.new()
	for axis in 3:
		for i: float in [-0.43, 0.43]:
			for j: float in [-0.43, 0.43]:
				var center := Vector3.ZERO
				var size := Vector3.ONE * 0.065
				center[(axis+1)%3] = i
				center[(axis+2)%3] = j
				size[axis] = 0.91
				edging.add_box(size, Transform3D(Basis.IDENTITY, center), Color.WHITE)
	var cage := MeshInstance3D.new()
	cage.mesh = edging.commit()
	cage.material_override = _mat_iron
	cube.add_child(cage)
	root.add_child(cube)

	var light := OmniLight3D.new()
	light.light_color = TRUE_ICE_CYAN
	light.light_energy = 0.95
	light.omni_range = 8.5
	light.position = Vector3(0.0, 1.6, 0.0)
	root.add_child(light)


func _build_cyan_lantern_post(pos: Vector3, yaw_deg: float) -> void:
	var root := Node3D.new()
	root.position = pos
	root.rotation_degrees.y = yaw_deg
	_props_root.add_child(root)

	var post := MeshInstance3D.new()
	var pm := BoxMesh.new()
	pm.size = Vector3(0.22, 3.4, 0.22)
	post.mesh = pm
	post.position = Vector3(0.0, 1.7, 0.0)
	post.material_override = _mat_iron
	root.add_child(post)

	var arm := MeshInstance3D.new()
	var am := BoxMesh.new()
	am.size = Vector3(1.1, 0.16, 0.16)
	arm.mesh = am
	arm.position = Vector3(0.45, 3.25, 0.0)
	arm.material_override = _mat_iron
	root.add_child(arm)

	for y: float in [2.39,3.11]:
		var trim := MeshInstance3D.new()
		var cap := CylinderMesh.new()
		cap.top_radius = 0.12 if y > 3 else 0.36
		cap.bottom_radius = 0.36 if y > 3 else 0.12
		cap.height = 0.23
		cap.radial_segments = 6
		trim.mesh = cap
		trim.material_override = _mat_iron
		trim.position = Vector3(0.88,y,0)
		root.add_child(trim)
	for side: float in [-1.0,1.0]:
		var mullion := MeshInstance3D.new()
		var bar := BoxMesh.new()
		bar.size = Vector3(0.054,0.64,0.49)
		mullion.position = Vector3(0.88+side*0.215,2.75,0)
		mullion.mesh = bar
		mullion.material_override = _mat_iron
		root.add_child(mullion)
	var lamp := MeshInstance3D.new()
	var lm := BoxMesh.new()
	lm.size = Vector3(0.42, 0.62, 0.42)
	lamp.mesh = lm
	lamp.position = Vector3(0.88, 2.75, 0.0)
	lamp.material_override = Glow.material(TRUE_ICE_CYAN, 0.78, 0.95)
	root.add_child(lamp)

	var light := OmniLight3D.new()
	light.light_color = TRUE_ICE_CYAN
	light.light_energy = 0.85
	light.omni_range = 8.5
	light.position = Vector3(0.88, 2.6, 0.0)
	root.add_child(light)


func _build_guardian_statue(pos: Vector3, yaw_deg: float) -> void:
	for i in 4:
		var width := 2.76 - i * 0.21
		_block(pos + Vector3.UP * (0.17 + i * 0.34), Vector3(width, 0.34, width), yaw_deg, _mat_gothic_stone, false)
	var figure := _place_glb("res://assets/characters/alps_berserker/berserker.glb", pos + Vector3.UP * 1.36, yaw_deg, 2.48, "BridgeGuardian")
	if figure:
		for mesh: MeshInstance3D in figure.find_children("*", "MeshInstance3D"):
			mesh.material_override = _mat_gothic_stone
		for anim: AnimationPlayer in figure.find_children("*", "AnimationPlayer"):
			anim.stop()


func _build_iron_chain(a: Vector3, b: Vector3, sag: float) -> void:
	var links := LevelMeshKit.Builder.new()
	var count := ceili(a.distance_to(b) / 0.32)
	var ring := TorusMesh.new()
	ring.inner_radius = 0.074
	ring.outer_radius = 0.14
	ring.rings = 10
	ring.ring_segments = 5
	for i in count:
		var t := (i + 0.5) / count
		var pos := a.lerp(b, t) - Vector3.UP * sin(t * PI) * sag
		var axis := (b - a - Vector3.UP * cos(t * PI) * sag * PI).normalized()
		var rotation := Basis.looking_at(axis, Vector3.UP) * Basis(Vector3.BACK, 0.3 + (i % 2) * PI / 2)
		links.add_mesh(ring, Transform3D(rotation.scaled_local(Vector3(1,1,1.85)), pos))
	_mesh(links.commit(), _mat_iron)


func _mountain_peak(pos: Vector3, width: float, height: float, depth: float, seed_val: int) -> void:
	var local := RandomNumberGenerator.new()
	local.seed = seed_val
	for i in 15:
		var shift := Vector3(local.randf_range(-width, width), 0, local.randf_range(-depth, depth)) * 0.57
		var h := height * local.randf_range(0.48, 1.0)
		_relief.crag(pos + shift - Vector3.UP * 10, width * local.randf_range(0.18, 0.43), h + 10, true)


# --- Braziers & GLB Props ----------------------------------------------------------

func _place_glb(
	path: String,
	pos: Vector3,
	yaw_deg: float,
	uniform_scale: float,
	node_name: String,
	add_collider: bool = false,
	collider_radius: float = 0.6
) -> Node3D:
	if not ResourceLoader.exists(path):
		return null
	var packed := load(path) as PackedScene
	if packed == null:
		return null
	var inst := packed.instantiate() as Node3D
	if inst == null:
		return null
	if path == MODEL_BRAZIER or path == MODEL_PILLAR or path == MODEL_PILLAR_BROKEN:
		for part: MeshInstance3D in inst.find_children("*", "MeshInstance3D"):
			part.material_override = _mat_gothic_stone
	inst.name = node_name
	inst.position = pos
	inst.rotation_degrees.y = yaw_deg
	inst.scale = Vector3.ONE * uniform_scale
	_props_root.add_child(inst)
	if add_collider:
		var body := StaticBody3D.new()
		body.collision_layer = PhysicsLayers.WORLD
		body.collision_mask = 0
		body.position = pos
		var cs := CollisionShape3D.new()
		var cyl := CylinderShape3D.new()
		cyl.radius = collider_radius
		cyl.height = 3.2
		cs.shape = cyl
		cs.position.y = 1.6
		body.add_child(cs)
		_props_root.add_child(body)
	return inst


func _place_warm_brazier(pos: Vector3, idx: int) -> void:
	_place_glb(MODEL_BRAZIER, pos, float(idx) * 37.0, 1.0, "WarmBrazier_%02d" % idx, true, 0.5)

	var flame_mat := FxKit.shader_material(FLAME_SHADER, {
		"outer_color": WARM_FIRE_AMBER,
		"core_color": WARM_FIRE_CORE,
		"energy": 2.8,
		"seed": float(idx) * 2.3 + 0.5,
	})
	var flame := MeshInstance3D.new()
	var fm := QuadMesh.new()
	fm.size = Vector2(1.4, 2.35)
	flame.mesh = fm
	flame.position = pos + Vector3(0.0, 2.02, 0.0)
	flame.material_override = flame_mat
	flame.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_props_root.add_child(flame)

	var light := OmniLight3D.new()
	light.light_color = WARM_FIRE_AMBER
	light.light_energy = 4.5
	light.omni_range = 6.8
	light.shadow_enabled = false
	light.position = pos + Vector3(0.0, 2.0, 0.0)
	_props_root.add_child(light)


func _place_cyan_brazier(pos: Vector3, idx: int) -> void:
	_place_glb(MODEL_BRAZIER, pos, float(idx) * 37.0, 1.0, "CyanBrazier_%02d" % idx, true, 0.5)
	_place_cyan_flame_only(pos + Vector3(0.0, 1.94, 0.0), idx)


func _place_cyan_flame_only(pos: Vector3, idx: int) -> void:
	var flame_mat := FxKit.shader_material(FLAME_SHADER, {
		"outer_color": FROST_GLOW,
		"core_color": FROST_WHITE,
		"energy": 2.6,
		"seed": float(idx) * 1.9 + 0.7,
	})
	var flame := MeshInstance3D.new()
	var fm := QuadMesh.new()
	fm.size = Vector2(1.35, 2.45)
	flame.mesh = fm
	flame.position = pos + Vector3(0.0, 0.14, 0.0)
	flame.material_override = flame_mat
	flame.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_props_root.add_child(flame)

	var light := OmniLight3D.new()
	light.light_color = TRUE_ICE_CYAN
	light.light_energy = 1.3 if idx >= 20 else 3.25
	light.omni_range = 9.5
	light.shadow_enabled = false
	light.position = pos + Vector3(0.0, 0.5, 0.0)
	_props_root.add_child(light)


# --- Falling Alpine Snow Particles -------------------------------------------------

func _build_blizzard_snow() -> void:
	var snow := GPUParticles3D.new()
	snow.name = "AlpineSnowfall"
	snow.amount = 950
	snow.lifetime = 6.0
	snow.preprocess = 3.0
	snow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	snow.visibility_aabb = AABB(Vector3(-80.0, -16.0, -40.0), Vector3(160.0, 32.0, 80.0))

	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = Vector3(68.0, 1.5, 34.0)
	pm.direction = Vector3(-0.35, -1.0, 0.18).normalized()
	pm.spread = 16.0
	pm.initial_velocity_min = 2.6
	pm.initial_velocity_max = 5.0
	pm.gravity = Vector3(-0.8, -1.2, 0.3)
	pm.scale_min = 0.6
	pm.scale_max = 1.35

	var ramp := Gradient.new()
	ramp.set_color(0, Color(FROST_WHITE.r, FROST_WHITE.g, FROST_WHITE.b, 0.0))
	ramp.add_point(0.20, Color(FROST_WHITE.r, FROST_WHITE.g, FROST_WHITE.b, 0.72))
	ramp.add_point(0.80, Color(0.76, 0.85, 0.94, 0.55))
	ramp.set_color(1, Color(0.76, 0.85, 0.94, 0.0))
	var grad_tex := GradientTexture1D.new()
	grad_tex.gradient = ramp
	pm.color_ramp = grad_tex
	snow.process_material = pm

	var quad := QuadMesh.new()
	quad.size = Vector2(0.13, 0.13)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	mat.vertex_color_use_as_albedo = true
	mat.albedo_texture = FxKit.soft_dot()
	mat.disable_fog = true
	snow.material_override = mat
	snow.draw_pass_1 = quad
	snow.position = Vector3(-6.0, 14.5, 0.0)
	add_child(snow)


# --- Architectural Helpers ---------------------------------------------------------

func _block(center: Vector3, size: Vector3, yaw_deg: float, mat: Material, collide: bool, is_floor := false) -> void:
	if is_floor:
		_relief.floor_piece(center, Vector2(size.x, size.z) * 0.5, deg_to_rad(yaw_deg))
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


func _platform_rect(center: Vector3, size: Vector2, floor_mat: Material) -> void:
	_block(Vector3(center.x, -0.3, center.z), Vector3(size.x, 0.6, size.y), 0.0, floor_mat, false, true)
	_block(Vector3(center.x, -4.6, center.z), Vector3(size.x - 1.2, 8.0, size.y - 1.2), 0.0, _mat_cliff_rock, false)


func _platform_cylinder(center: Vector3, radius: float, floor_mat: Material) -> void:
	_relief.floor_piece(center, Vector2.ONE * radius, 0, true)
	var disc := MeshInstance3D.new()
	var dm := CylinderMesh.new()
	dm.top_radius = radius
	dm.bottom_radius = radius
	dm.height = 0.6
	dm.radial_segments = 36
	dm.rings = 1
	disc.mesh = dm
	disc.position = center + Vector3(0.0, -0.3, 0.0)
	disc.material_override = floor_mat
	add_child(disc)

	var skirt := MeshInstance3D.new()
	var sm := CylinderMesh.new()
	sm.top_radius = radius - 0.35
	sm.bottom_radius = maxf(radius - 3.2, 1.5)
	sm.height = 8.4
	sm.radial_segments = 24
	sm.rings = 1
	skirt.mesh = sm
	skirt.position = center + Vector3(0.0, -4.8, 0.0)
	skirt.material_override = _mat_cliff_rock
	add_child(skirt)


func _glacial_arch(pos: Vector3, deg: float, width: float, height: float) -> void:
	_kit.gate(pos, -deg, width, height)


func _ice_spire_cluster(pos: Vector3, cluster_scale: float, seed_val: int) -> void:
	var b := LevelMeshKit.Builder.new()
	# Build the entire outcrop in one surface without advancing the map RNG.
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_val
	var strike := rng.randf_range(0.0, TAU)
	_ice_slab(b, Vector3.ZERO, strike, 0.9, rng.randf_range(3.9, 4.7), rng)
	var count := rng.randi_range(5, 8)
	for i in count:
		var angle := strike + TAU * (i + rng.randf_range(-0.22, 0.22)) / count
		var offset := Vector3(cos(angle), 0, sin(angle)) * rng.randf_range(0.62, 1.05)
		var height := rng.randf_range(1.9, 3.2) if i % 3 == 0 else rng.randf_range(0.55, 1.65)
		_ice_slab(b, offset, strike + rng.randf_range(-0.65, 0.65), rng.randf_range(0.38, 0.66), height, rng)
	var node := MeshInstance3D.new()
	node.name = "IceSpire_%d" % seed_val
	node.mesh = b.commit()
	node.material_override = _kit.ice
	node.scale = Vector3.ONE * cluster_scale
	node.position = pos
	add_child(node)


func _ice_slab(b: LevelMeshKit.Builder, base: Vector3, strike: float, width: float, height: float, rng: RandomNumberGenerator) -> void:
	# Parallel fractures give the slabs a common grain. Each breaks at a
	# different angle, with a ragged shoulder just below the exposed lip.
	var axis := Basis(Vector3.UP, strike)
	var lean := base * rng.randf_range(0.12, 0.32) + axis.x * rng.randf_range(-0.18, 0.18)
	var rise := (Vector3.UP + lean) * height
	var slope := rng.randf_range(-0.23, 0.23)
	var depth := width * rng.randf_range(0.48, 0.77)
	var sides := rng.randi_range(5, 7)
	var foot := PackedVector3Array()
	var shoulder := PackedVector3Array()
	var lip := PackedVector3Array()
	for i in sides:
		var angle := TAU * (i + rng.randf_range(-0.15, 0.15)) / sides
		var edge := axis * Vector3(width * cos(angle), 0, depth * sin(angle))
		var cut := 0.9 + slope * cos(angle) + rng.randf_range(-0.055, 0.055)
		foot.append(base + edge * rng.randf_range(1.0, 1.2) + Vector3.DOWN * 0.32)
		shoulder.append(base + rise * (cut - rng.randf_range(0.16, 0.36)) + edge * rng.randf_range(0.67, 0.95))
		lip.append(base + rise * cut + edge * rng.randf_range(0.38, 0.63))
	for i in sides:
		var j := (i + 1) % sides
		_ice_face(b, foot[i], shoulder[i], foot[j])
		_ice_face(b, shoulder[i], shoulder[j], foot[j])
		_ice_face(b, shoulder[i], lip[i], shoulder[j])
		_ice_face(b, lip[i], lip[j], shoulder[j])
		_ice_face(b, base + rise * 0.91, lip[j], lip[i])
		_ice_face(b, base + Vector3.DOWN * 0.32, foot[i], foot[j])


func _ice_face(b: LevelMeshKit.Builder, a: Vector3, middle: Vector3, c: Vector3) -> void:
	var normal := (middle - a).cross(c - a).normalized()
	var first := b.add_vertex(a, normal, Color.WHITE)
	b.add_vertex(middle, normal, Color.WHITE)
	b.add_vertex(c, normal, Color.WHITE)
	b.add_triangle(first, first + 1, first + 2)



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
		for v in [
			[p00, Vector2(u0, 1.0)], [p10, Vector2(u1, 1.0)], [p01, Vector2(u0, 0.0)],
			[p10, Vector2(u1, 1.0)], [p11, Vector2(u1, 0.0)], [p01, Vector2(u0, 0.0)]
		]:
			st.set_normal(Vector3.UP)
			st.set_uv(v[1])
			st.add_vertex(v[0])
	return st.commit()
