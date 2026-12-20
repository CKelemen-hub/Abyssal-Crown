class_name FrozenAlpsMap
extends Node3D
## Map 2: Frozen Alps — high-altitude glacial ruins leading to the Black-Ice Citadel.
## Four connected walkable rooms running west to east along Z = 0:
##   1 Glacial Entry   snow-drifted stone terrace, archway, braziers, ice spires
##   2 Icebridge Gorge winding frozen stone ridge over a glacial chasm, 2 enemy packs
##   3 Frost Gauntlet  octagonal walled runic arena with glowing True-Ice floor ring, 4 packs
##   4 Citadel Arena   round Black-Ice boss platform ringed by gothic arches, ice spires,
##                     gargoyles flanking the entrance, and a monumental Crystal Dragon
##                     perched on the north rim looking down over the boss fight
##
## Room API (matches HollowAbyssMap):
## - PLAYER_SPAWN, BOSS_SPAWN, REGION_PORTAL_SPOT, ROOM_CENTERS
## - make_environment()
## - ridge_pack_spots(), gauntlet_pack_spots()
## - in_gauntlet_trigger(pos), in_gauntlet_room(pos), in_boss_arena(pos)
## - set_gauntlet_sealed(sealed), set_boss_path_open(open), set_boss_sealed(sealed)
## - show_region_portal()

const SURFACE_SHADER := preload("res://game/levels/frozen_alps/frozen_alps_surface.gdshader")
const RUNE_SHADER := preload("res://core/feel/shaders/rune_circle.gdshader")
const FLAME_SHADER := preload("res://core/feel/shaders/flame_column.gdshader")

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
const MODEL_ARCHWAY := "res://assets/models/hollow_abyss/vine_archway.glb"

## Stitch Frozen Alps palette.
const TRUE_ICE_CYAN := Color("5DE6FF")
const FROST_GLOW := Color("00CBE6")
const GLACIAL_OBSIDIAN := Color("0B0E15")
const ALPINE_SLATE := Color("1C2B3D")
const FROST_WHITE := Color("DCEEFF")

# --- Layout (metres, centered on Z = 0) ---------------------------------------------

const ENTRY_CENTER := Vector3(-50.0, 0.0, 0.0)
const ICEBRIDGE_CENTER := Vector3(-24.0, 0.0, 0.0)
const GAUNTLET_CENTER := Vector3(0.0, 0.0, 0.0)
const CITADEL_CENTER := Vector3(32.0, 0.0, 0.0)

const ENTRY_X0 := -59.5
const ENTRY_X1 := -40.0
const ENTRY_HALF_Z := 8.0

const BRIDGE_X0 := -40.2
const BRIDGE_X1 := -11.4
const BRIDGE_WIDTH := 8.8
const BRIDGE_SWAY := 3.0

const GAUNTLET_INRADIUS := 11.0
const GAUNTLET_WALL := 1.2
const GAUNTLET_GAP := 6.2
const GAUNTLET_TRIGGER_RADIUS := 5.0

const ARENA_RADIUS := 15.2
const ARENA_WALK_RADIUS := 14.4
const ARENA_ENTRY_HALF_DEG := 14.0
const ARENA_TRIGGER_RADIUS := 11.5

const PLAYER_SPAWN := Vector3(-52.0, 0.0, 0.0)
const BOSS_SPAWN := Vector3(32.0, 0.0, 0.0)
const REGION_PORTAL_SPOT := Vector3(32.0, 0.0, -10.5)
const ROOM_CENTERS := {
	&"glacial_entry": Vector3(-50.0, 0.0, 0.0),
	&"icebridge": Vector3(-24.0, 0.0, 0.0),
	&"frost_gauntlet": Vector3(0.0, 0.0, 0.0),
	&"citadel_arena": Vector3(32.0, 0.0, 0.0),
}

var _mat_snow_floor: ShaderMaterial
var _mat_black_ice_floor: ShaderMaterial
var _mat_glacial_wall: ShaderMaterial
var _mat_glacial_cliff: ShaderMaterial
var _mat_ice_trim: ShaderMaterial
var _mat_rune_ring: ShaderMaterial
var _mat_crystal: StandardMaterial3D
var _mat_chasm: StandardMaterial3D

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
	sky_mat.sky_top_color = Color("08111E")
	sky_mat.sky_horizon_color = Color("1A3C54")
	sky_mat.ground_bottom_color = GLACIAL_OBSIDIAN
	sky_mat.ground_horizon_color = Color("12283A")
	sky_mat.sun_angle_max = 18.0
	sky.sky_material = sky_mat
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.32, 0.56, 0.72)
	env.ambient_light_energy = 0.52
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.glow_enabled = true
	env.glow_intensity = 0.62
	env.glow_bloom = 0.05
	env.glow_hdr_threshold = 1.45
	env.fog_enabled = true
	env.fog_light_color = Color(0.14, 0.30, 0.42)
	env.fog_light_energy = 0.65
	env.fog_density = 0.011
	env.fog_sky_affect = 0.45
	return env


# --- Room API ----------------------------------------------------------------------

## Centerline of the Icebridge Gorge, t = 0 at Glacial Entry, 1 at Frost Gauntlet.
static func ridge_point(t: float) -> Vector3:
	var x := lerpf(BRIDGE_X0, BRIDGE_X1, t)
	var z := -BRIDGE_SWAY * sin(TAU * t) * sin(PI * t)
	return Vector3(x, 0.0, z)


## Unit vector across the Icebridge Gorge at t, pointing north (-Z).
static func ridge_side(t: float) -> Vector3:
	var a := ridge_point(maxf(t - 0.01, 0.0))
	var b := ridge_point(minf(t + 0.01, 1.0))
	var tangent := (b - a).normalized()
	return Vector3(tangent.z, 0.0, -tangent.x)


## Two enemy pack centers along the Icebridge Gorge.
static func ridge_pack_spots() -> Array[Vector3]:
	return [
		ridge_point(0.34) + ridge_side(0.34) * 1.2,
		ridge_point(0.68) - ridge_side(0.68) * 1.2,
	]


## Four enemy pack spots in the octagonal Runic Frost Gauntlet.
static func gauntlet_pack_spots() -> Array[Vector3]:
	var c := GAUNTLET_CENTER
	return [
		c + Vector3(-5.2, 0.0, -5.2),
		c + Vector3(5.2, 0.0, -5.2),
		c + Vector3(-5.2, 0.0, 5.2),
		c + Vector3(5.2, 0.0, 5.2),
	]


## True when inside the central runic trigger circle of the Frost Gauntlet (radius 5.0 m).
static func in_gauntlet_trigger(pos: Vector3) -> bool:
	return _flat_distance(pos, GAUNTLET_CENTER) <= GAUNTLET_TRIGGER_RADIUS


static func in_gauntlet_room(pos: Vector3) -> bool:
	return _flat_distance(pos, GAUNTLET_CENTER) < GAUNTLET_INRADIUS - 0.5


## True once the player is within 11.5 m of BOSS_SPAWN inside the Citadel Arena.
static func in_boss_arena(pos: Vector3) -> bool:
	return _flat_distance(pos, BOSS_SPAWN) < ARENA_TRIGGER_RADIUS


static func _flat_distance(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


## Seals the Frost Gauntlet west entrance behind the player during waves.
func set_gauntlet_sealed(sealed: bool) -> void:
	_set_gate(_gauntlet_gate, sealed)
	if _gauntlet_ring_mat != null:
		_gauntlet_ring_mat.set_shader_parameter("fade", 1.0 if sealed else 0.72)


## Opens or seals the Frost Gauntlet east exit toward the Black-Ice Citadel.
func set_boss_path_open(open: bool) -> void:
	_set_gate(_boss_path_gate, not open)


## Seals the Black-Ice Citadel entrance behind the player during the boss encounter.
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
	_build_lights()
	_build_ground()
	_build_glacial_entry()
	_build_icebridge_gorge()
	_build_frost_gauntlet()
	_build_citadel_causeway()
	_build_citadel_arena()
	_build_gates()
	_place_hero_props()
	_build_blizzard_snow()


func _init_materials() -> void:
	_mat_snow_floor = _surface_mat(
		Color(0.58, 0.72, 0.86), Color(0.18, 0.34, 0.48),
		5.4, 4.0, 0.88, 0.22, 1.25
	)
	_mat_black_ice_floor = _surface_mat(
		Color(0.46, 0.64, 0.78), Color(0.08, 0.14, 0.22),
		6.0, 3.8, 0.22, 0.34, 1.35
	)
	_mat_glacial_wall = _surface_mat(
		Color(0.82, 0.92, 1.0), Color(0.18, 0.30, 0.42),
		4.5, 3.4, 0.65, 0.46, 1.35
	)
	_mat_glacial_cliff = _surface_mat(
		Color(0.75, 0.88, 0.98), Color(0.09, 0.14, 0.22),
		6.2, 4.8, 0.48, 0.34, 1.45
	)
	_mat_ice_trim = _surface_mat(
		Color(0.88, 0.96, 1.0), Color(0.26, 0.48, 0.64),
		3.5, 2.8, 0.55, 0.52, 1.15
	)
	_mat_rune_ring = _surface_mat(
		Color(0.55, 0.72, 0.86), Color(0.08, 0.14, 0.22),
		4.8, 3.6, 0.20, 0.22, 1.0
	)
	_mat_rune_ring.set_shader_parameter("rune_mask", TEX_RUNES)
	_mat_rune_ring.set_shader_parameter("rune_color", TRUE_ICE_CYAN)
	_mat_rune_ring.set_shader_parameter("rune_energy", 1.85)
	_mat_rune_ring.set_shader_parameter("rune_pulse", 0.55)

	_mat_crystal = StandardMaterial3D.new()
	_mat_crystal.albedo_color = Color(0.32, 0.82, 0.98, 0.88)
	_mat_crystal.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_mat_crystal.roughness = 0.12
	_mat_crystal.metallic = 0.18
	_mat_crystal.emission_enabled = true
	_mat_crystal.emission = FROST_GLOW
	_mat_crystal.emission_energy_multiplier = 1.45
	_mat_crystal.rim_enabled = true
	_mat_crystal.rim = 0.85
	_mat_crystal.rim_tint = 0.75

	_mat_chasm = StandardMaterial3D.new()
	_mat_chasm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_mat_chasm.albedo_color = GLACIAL_OBSIDIAN.darkened(0.2)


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
		"ice_albedo_tex": TEX_ICE_ALBEDO,
		"ice_normal_tex": TEX_ICE_NORMAL,
		"ice_roughness_tex": TEX_ICE_ROUGHNESS,
		"snow_tint": snow_tint,
		"ice_tint": ice_tint,
		"snow_tile": snow_tile,
		"ice_tile": ice_tile,
		"snow_amount": snow_amount,
		"normal_scale": normal_scale,
		"rim_color": TRUE_ICE_CYAN,
		"rim_color_b": FROST_GLOW,
		"rim_strength": rim_strength,
		"shadow_floor": 0.28,
		"shadow_tint": GLACIAL_OBSIDIAN,
	})


func _build_lights() -> void:
	var moon := DirectionalLight3D.new()
	moon.name = "GlacialMoonLight"
	moon.light_color = Color(0.70, 0.88, 1.0)
	moon.light_energy = 0.92
	moon.shadow_enabled = true
	moon.rotation_degrees = Vector3(-48.0, 142.0, 0.0)
	add_child(moon)

	var fill_spots: Array[Vector3] = [
		ENTRY_CENTER + Vector3(0.0, 5.5, 0.0),
		ridge_point(0.32) + Vector3(0.0, 5.0, 0.0),
		ridge_point(0.70) + Vector3(0.0, 5.0, 0.0),
		GAUNTLET_CENTER + Vector3(0.0, 6.0, 0.0),
		CITADEL_CENTER + Vector3(0.0, 7.0, 0.0),
	]
	for spot in fill_spots:
		var fill := OmniLight3D.new()
		fill.light_color = TRUE_ICE_CYAN.lerp(FROST_WHITE, 0.35)
		fill.light_energy = 1.25
		fill.omni_range = 16.0
		fill.shadow_enabled = false
		fill.position = spot
		add_child(fill)


## Continuous flat WORLD floor collider beneath all 4 rooms + deep glacial chasm backdrop.
func _build_ground() -> void:
	_block(Vector3(-6.0, -0.5, 0.0), Vector3(124.0, 1.0, 44.0), 0.0, null, true)
	var chasm := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(220.0, 140.0)
	chasm.mesh = pm
	chasm.position = Vector3(-6.0, -8.5, 0.0)
	chasm.material_override = _mat_chasm
	add_child(chasm)


# --- 1 Glacial Entry ---------------------------------------------------------------

func _build_glacial_entry() -> void:
	var cx := (ENTRY_X0 + ENTRY_X1) * 0.5
	var w := ENTRY_X1 - ENTRY_X0
	var d := ENTRY_HALF_Z * 2.0
	_platform_rect(Vector3(cx, 0.0, 0.0), Vector2(w, d), _mat_snow_floor)

	# West, North, and East-flank glacial stone walls.
	_glacial_wall(Vector3(ENTRY_X0, 0.0, -ENTRY_HALF_Z), Vector3(ENTRY_X0, 0.0, ENTRY_HALF_Z), 4.6, 1)
	_glacial_wall(Vector3(ENTRY_X0, 0.0, -ENTRY_HALF_Z), Vector3(ENTRY_X1, 0.0, -ENTRY_HALF_Z), 5.0, 2)
	_glacial_wall(Vector3(ENTRY_X1, 0.0, -ENTRY_HALF_Z), Vector3(ENTRY_X1, 0.0, -3.5), 4.2, 3)
	_glacial_wall(Vector3(ENTRY_X1, 0.0, 3.5), Vector3(ENTRY_X1, 0.0, ENTRY_HALF_Z), 2.4, 4)

	# Low snow-capped south parapet (keeps camera unobstructed) + solid WORLD perimeter colliders.
	_block(Vector3(cx, 0.35, ENTRY_HALF_Z - 0.35), Vector3(w, 0.7, 0.7), 0.0, _mat_ice_trim, false)
	_block(Vector3(ENTRY_X0 - 0.4, 2.5, 0.0), Vector3(1.2, 5.0, d + 1.0), 0.0, null, true)
	_block(Vector3(cx, 2.5, -ENTRY_HALF_Z - 0.4), Vector3(w + 1.0, 5.0, 1.2), 0.0, null, true)
	_block(Vector3(cx, 2.5, ENTRY_HALF_Z + 0.4), Vector3(w + 1.0, 5.0, 1.2), 0.0, null, true)
	_block(Vector3(ENTRY_X1 + 0.2, 2.5, -5.8), Vector3(1.2, 5.0, 4.8), 0.0, null, true)
	_block(Vector3(ENTRY_X1 + 0.2, 2.5, 5.8), Vector3(1.2, 5.0, 4.8), 0.0, null, true)

	# Dramatic glacial spires around the entry rim.
	_ice_spire_cluster(Vector3(-58.2, 0.0, -6.8), 1.35, 11)
	_ice_spire_cluster(Vector3(-42.5, 0.0, -7.2), 1.15, 12)
	_ice_spire_cluster(Vector3(-56.8, 0.0, 7.2), 0.85, 13)


# --- 2 Icebridge Gorge -------------------------------------------------------------

func _build_icebridge_gorge() -> void:
	var segs := 18
	for i in segs:
		var t0 := float(i) / segs
		var t1 := float(i + 1) / segs
		var p0 := ridge_point(t0)
		var p1 := ridge_point(t1)
		var mid := (p0 + p1) * 0.5
		var delta := p1 - p0
		var seg_len := delta.length() + 0.45
		var yaw := rad_to_deg(atan2(-delta.z, delta.x))
		var side := ridge_side((t0 + t1) * 0.5)

		# Walkable snow-dusted icebridge deck + glacial under-cliff.
		_block(mid + Vector3(0.0, -0.3 + 0.006, 0.0), Vector3(seg_len, 0.6, BRIDGE_WIDTH), yaw, _mat_snow_floor, false)
		_block(mid + Vector3(0.0, -3.4, 0.0), Vector3(seg_len, 5.6, BRIDGE_WIDTH - 1.4), yaw, _mat_glacial_cliff, false)

		# Low ice-stone curbs and invisible chasm edge WORLD collision on both sides.
		var half_w := BRIDGE_WIDTH * 0.5
		_block(mid + side * (half_w - 0.25) + Vector3(0.0, 0.32, 0.0), Vector3(seg_len, 0.64, 0.55), yaw, _mat_ice_trim, false)
		_block(mid - side * (half_w - 0.25) + Vector3(0.0, 0.24, 0.0), Vector3(seg_len, 0.48, 0.5), yaw, _mat_ice_trim, false)
		_block(mid + side * (half_w + 0.35) + Vector3(0.0, 2.5, 0.0), Vector3(seg_len + 0.2, 5.0, 0.9), yaw, null, true)
		_block(mid - side * (half_w + 0.35) + Vector3(0.0, 2.5, 0.0), Vector3(seg_len + 0.2, 5.0, 0.9), yaw, null, true)

	# Overhanging glacial spires along the north gorge edge.
	for t_val: float in [0.18, 0.46, 0.78]:
		var p := ridge_point(t_val) + ridge_side(t_val) * (BRIDGE_WIDTH * 0.5 + 1.2)
		_ice_spire_cluster(p + Vector3(0.0, -0.4, 0.0), 1.2, int(t_val * 100.0))


# --- 3 Runic Frost Gauntlet --------------------------------------------------------

func _build_frost_gauntlet() -> void:
	var c := GAUNTLET_CENTER
	var circumradius := (GAUNTLET_INRADIUS + GAUNTLET_WALL) / cos(PI / 8.0)

	# Octagonal snow & black-ice floor disc + cliff skirt.
	var floor_mi := MeshInstance3D.new()
	var fm := CylinderMesh.new()
	fm.top_radius = circumradius
	fm.bottom_radius = circumradius
	fm.height = 0.6
	fm.radial_segments = 8
	fm.rings = 1
	floor_mi.mesh = fm
	floor_mi.position = c + Vector3(0.0, -0.3 + 0.008, 0.0)
	floor_mi.rotation.y = PI / 8.0
	floor_mi.material_override = _mat_snow_floor
	add_child(floor_mi)

	var skirt := MeshInstance3D.new()
	var sm := CylinderMesh.new()
	sm.top_radius = circumradius - 0.3
	sm.bottom_radius = circumradius - 2.6
	sm.height = 7.0
	sm.radial_segments = 8
	sm.rings = 1
	skirt.mesh = sm
	skirt.position = c + Vector3(0.0, -4.1, 0.0)
	skirt.rotation.y = PI / 8.0
	skirt.material_override = _mat_glacial_cliff
	add_child(skirt)

	# Glowing True-Ice rune ring on the Gauntlet floor + central trigger rune circle.
	_mesh(_ring_mesh(c + Vector3(0.0, 0.016, 0.0), 6.2, 7.4, 48, 4.0), _mat_rune_ring)
	_gauntlet_ring_mat = FxKit.shader_material(RUNE_SHADER, {
		"main_color": TRUE_ICE_CYAN,
		"hot_color": FROST_WHITE,
		"fill_color": Color(0.0, 0.42, 0.58, 0.36),
		"extent": 1.15,
		"expand": 1.0,
		"fade": 0.72,
		"seed": 7.7,
	})
	var trigger_disc := FxKit.mesh_node(self, FxKit.floor_quad(GAUNTLET_TRIGGER_RADIUS * 2.0), _gauntlet_ring_mat)
	trigger_disc.position = c + Vector3(0.0, FxKit.FLOOR_LIFT + 0.01, 0.0)

	# 8 octagonal walls; west (270°) and east (90°) have 6.2 m gates.
	var r_wall := GAUNTLET_INRADIUS + GAUNTLET_WALL * 0.5
	var side_len := 2.0 * r_wall * tan(PI / 8.0)
	for i in 8:
		var deg := float(i) * 45.0
		var outward := LevelMeshKit.direction(deg)
		var tangent := Vector3(outward.z, 0.0, -outward.x)
		var mid := c + outward * r_wall
		var is_south := deg > 110.0 and deg < 250.0
		var wall_h := 1.1 if is_south else 4.4

		if i == 2 or i == 6:
			# East (90°) and West (270°) gate walls with centered opening.
			var stub := (side_len - GAUNTLET_GAP) * 0.5
			for s: float in [-1.0, 1.0]:
				var stub_center := mid + tangent * s * (GAUNTLET_GAP * 0.5 + stub * 0.5)
				var yaw := rad_to_deg(atan2(-tangent.z, tangent.x))
				_block(stub_center + Vector3(0.0, wall_h * 0.5, 0.0), Vector3(stub + 0.25, wall_h, GAUNTLET_WALL), yaw, _mat_glacial_wall, false)
				_block(stub_center + Vector3(0.0, 2.5, 0.0), Vector3(stub + 0.25, 5.0, GAUNTLET_WALL + 0.2), yaw, null, true)
		else:
			var yaw := rad_to_deg(atan2(-tangent.z, tangent.x))
			_block(mid + Vector3(0.0, wall_h * 0.5, 0.0), Vector3(side_len + 0.4, wall_h, GAUNTLET_WALL), yaw, _mat_glacial_wall, false)
			_block(mid + Vector3(0.0, wall_h + 0.14, 0.0), Vector3(side_len + 0.5, 0.28, GAUNTLET_WALL + 0.24), yaw, _mat_ice_trim, false)
			_block(mid + Vector3(0.0, 2.5, 0.0), Vector3(side_len + 0.5, 5.0, GAUNTLET_WALL + 0.2), yaw, null, true)

	# Crystal spires anchoring the north-west and north-east corners of the Gauntlet.
	_ice_spire_cluster(c + LevelMeshKit.direction(315.0) * (GAUNTLET_INRADIUS + 1.5), 1.35, 31)
	_ice_spire_cluster(c + LevelMeshKit.direction(45.0) * (GAUNTLET_INRADIUS + 1.5), 1.35, 32)
	_ice_spire_cluster(c + LevelMeshKit.direction(0.0) * (GAUNTLET_INRADIUS + 1.8), 1.5, 33)


# --- Citadel Causeway --------------------------------------------------------------

func _build_citadel_causeway() -> void:
	var x0 := GAUNTLET_CENTER.x + GAUNTLET_INRADIUS + GAUNTLET_WALL - 0.3
	var x1 := CITADEL_CENTER.x - ARENA_RADIUS + 0.8
	var mid := (x0 + x1) * 0.5
	var length := x1 - x0
	_block(Vector3(mid, -0.3 + 0.01, 0.0), Vector3(length, 0.6, 6.6), 0.0, _mat_black_ice_floor, false)
	_block(Vector3(mid, -2.1, 0.0), Vector3(length, 3.0, 5.6), 0.0, _mat_glacial_cliff, false)
	for s: float in [-1.0, 1.0]:
		_block(Vector3(mid, 0.26, s * 3.35), Vector3(length, 0.52, 0.45), 0.0, _mat_ice_trim, false)
		var x_end := CITADEL_CENTER.x - (ARENA_WALK_RADIUS + 0.35) * cos(deg_to_rad(ARENA_ENTRY_HALF_DEG)) + 0.3
		_block(Vector3((x0 + x_end) * 0.5, 2.5, s * 3.7), Vector3(x_end - x0, 5.0, 0.8), 0.0, null, true)


# --- 4 Black-Ice Citadel Boss Arena ------------------------------------------------

func _build_citadel_arena() -> void:
	var c := CITADEL_CENTER

	# Black-Ice circular arena floor + jagged cliff pedestal.
	var disc := MeshInstance3D.new()
	var dm := CylinderMesh.new()
	dm.top_radius = ARENA_RADIUS
	dm.bottom_radius = ARENA_RADIUS
	dm.height = 0.6
	dm.radial_segments = 48
	dm.rings = 1
	disc.mesh = dm
	disc.position = c + Vector3(0.0, -0.3, 0.0)
	disc.material_override = _mat_black_ice_floor
	add_child(disc)

	var skirt := MeshInstance3D.new()
	var sm := CylinderMesh.new()
	sm.top_radius = ARENA_RADIUS - 0.3
	sm.bottom_radius = ARENA_RADIUS - 2.8
	sm.height = 7.5
	sm.radial_segments = 32
	sm.rings = 1
	skirt.mesh = sm
	skirt.position = c + Vector3(0.0, -4.35, 0.0)
	skirt.material_override = _mat_glacial_cliff
	add_child(skirt)

	# Rim curb stones broken at the west entrance.
	for k in 40:
		var a := k * 9.0 + 4.5
		if LevelMeshKit.angle_gap(a, 270.0) < ARENA_ENTRY_HALF_DEG + 2.0:
			continue
		var h := 0.32 + 0.14 * float(k % 3)
		_block(
			c + LevelMeshKit.direction(a) * (ARENA_RADIUS - 0.45) + Vector3(0.0, h * 0.5, 0.0),
			Vector3(2.1, h, 0.72), -a, _mat_ice_trim, false
		)

	# Glowing True-Ice rune rings on the Citadel floor + raised Black-Ice Boss Dais.
	_mesh(_ring_mesh(c + Vector3(0.0, 0.016, 0.0), 6.2, 7.5, 64, 5.0), _mat_rune_ring)
	_mesh(_ring_mesh(c + Vector3(0.0, 0.015, 0.0), 11.4, 12.1, 64, 8.0), _mat_rune_ring)

	var dais := MeshInstance3D.new()
	var dd := CylinderMesh.new()
	dd.top_radius = 2.9
	dd.bottom_radius = 3.2
	dd.height = 0.14
	dd.radial_segments = 32
	dais.mesh = dd
	dais.position = c + Vector3(0.0, 0.04, 0.0)
	dais.material_override = _mat_black_ice_floor
	add_child(dais)

	# Glacial Gothic arches framing the arena (tallest on the north/flanks, lower south).
	for arch in [[35.0, 4.4, 6.4], [325.0, 4.4, 6.4], [90.0, 4.8, 6.8], [140.0, 3.6, 4.0], [220.0, 3.6, 4.0]]:
		_glacial_arch(c + LevelMeshKit.direction(arch[0]) * (ARENA_RADIUS - 0.45), arch[0], arch[1], arch[2])

	# Towering ice crystal spires ringing the outer rim.
	for spire_deg: float in [20.0, 62.0, 115.0, 245.0, 298.0, 340.0]:
		var scale_s := 1.55 if (spire_deg < 70.0 or spire_deg > 290.0) else 1.05
		_ice_spire_cluster(c + LevelMeshKit.direction(spire_deg) * (ARENA_RADIUS + 0.6), scale_s, int(spire_deg))

	# Monumental black-ice cliff crag on the north rim supporting the perched Crystal Dragon.
	var perch_pos := c + Vector3(0.0, 0.0, -(ARENA_RADIUS + 0.8))
	_block(perch_pos + Vector3(0.0, 1.8, -0.5), Vector3(7.4, 4.2, 5.0), 0.0, _mat_glacial_cliff, false)
	_block(perch_pos + Vector3(0.0, 3.65, -0.2), Vector3(6.2, 0.7, 4.2), 0.0, _mat_black_ice_floor, false)
	_ice_spire_cluster(perch_pos + Vector3(-3.8, 1.4, -0.6), 1.8, 91)
	_ice_spire_cluster(perch_pos + Vector3(3.8, 1.4, -0.6), 1.8, 92)

	# Invisible perimeter WORLD ring wall, open across the west entrance.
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
		_block(
			(p0 + p1) * 0.5 + Vector3(0.0, 2.5, 0.0),
			Vector3(d.length() + 0.3, 5.0, 0.75),
			rad_to_deg(atan2(-d.z, d.x)), null, true
		)


# --- Gates & Region Portal ---------------------------------------------------------

func _build_gates() -> void:
	var west_x := GAUNTLET_CENTER.x - (GAUNTLET_INRADIUS + GAUNTLET_WALL * 0.5)
	var east_x := GAUNTLET_CENTER.x + (GAUNTLET_INRADIUS + GAUNTLET_WALL * 0.5)
	_gauntlet_gate = _make_energy_gate(Vector3(west_x, 0.0, 0.0), GAUNTLET_GAP + 0.4, FROST_GLOW)
	_boss_path_gate = _make_energy_gate(Vector3(east_x, 0.0, 0.0), GAUNTLET_GAP + 0.4, TRUE_ICE_CYAN)
	var entry_x := CITADEL_CENTER.x - (ARENA_WALK_RADIUS + 0.35) * cos(deg_to_rad(ARENA_ENTRY_HALF_DEG))
	_boss_gate = _make_energy_gate(Vector3(entry_x, 0.0, 0.0), 7.6, TRUE_ICE_CYAN)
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
		"fill_color": Color(0.0, 0.32, 0.48, 0.58),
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
	var vis := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(0.28, 3.8, width)
	vis.mesh = bm
	vis.position = pos + Vector3(0.0, 1.9, 0.0)
	vis.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	vis.material_override = Glow.material(col, 2.4, 0.40)
	add_child(vis)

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


# --- 3D Props, Braziers, Gargoyles & Perched Crystal Dragon ------------------------

func _place_hero_props() -> void:
	# Entry archway and flanking pillars.
	_place_glb(MODEL_ARCHWAY, Vector3(ENTRY_X1 + 0.1, 0.0, 0.0), 90.0, 1.15, "EntryArchway")
	_place_glb(MODEL_PILLAR, Vector3(-56.5, 0.0, -5.8), 0.0, 1.0, "EntryPillarNW", true, 0.6)
	_place_glb(MODEL_PILLAR, Vector3(-56.5, 0.0, 5.8), 0.0, 1.0, "EntryPillarSW", true, 0.6)
	_place_glb(MODEL_PILLAR_BROKEN, Vector3(-43.5, 0.0, -6.2), 25.0, 1.0, "EntryPillarNE", true, 0.6)

	# Broken pillars along the Icebridge Gorge.
	for p_cfg in [[0.22, 3.6, 15.0], [0.50, -3.6, -20.0], [0.80, 3.6, 40.0]]:
		var t_val: float = p_cfg[0]
		var side_off: float = p_cfg[1]
		var yaw_val: float = p_cfg[2]
		var pos: Vector3 = ridge_point(t_val) + ridge_side(t_val) * side_off
		_place_glb(MODEL_PILLAR_BROKEN, pos, yaw_val, 0.95, "BridgePillar", true, 0.55)

	# Glowing True-Ice Cyan braziers across Entry, Icebridge, Gauntlet, and Citadel rim.
	var brazier_idx := 0
	var entry_braziers: Array[Vector3] = [
		Vector3(-46.5, 0.0, -5.8), Vector3(-46.5, 0.0, 5.8),
		ridge_point(0.28) + ridge_side(0.28) * 3.3,
		ridge_point(0.64) - ridge_side(0.64) * 3.3,
		GAUNTLET_CENTER + Vector3(-8.4, 0.0, -7.8),
		GAUNTLET_CENTER + Vector3(8.4, 0.0, -7.8),
		GAUNTLET_CENTER + Vector3(-8.4, 0.0, 7.8),
		GAUNTLET_CENTER + Vector3(8.4, 0.0, 7.8),
	]
	for bpos in entry_braziers:
		_place_cyan_brazier(bpos, brazier_idx)
		brazier_idx += 1

	for deg: float in [22.0, 68.0, 112.0, 158.0, 202.0, 248.0, 292.0, 338.0]:
		var bpos := CITADEL_CENTER + LevelMeshKit.direction(deg) * 13.3
		_place_cyan_brazier(bpos, brazier_idx)
		brazier_idx += 1

	# Stone Gargoyles flanking the Black-Ice Citadel entrance.
	_place_glb(
		MODEL_STONE_GARGOYLE,
		Vector3(16.6, 0.0, -4.1),
		-55.0,
		1.15,
		"CitadelGargoyleNorth",
		true,
		0.85
	)
	_place_glb(
		MODEL_STONE_GARGOYLE,
		Vector3(16.6, 0.0, 4.1),
		-125.0,
		1.15,
		"CitadelGargoyleSouth",
		true,
		0.85
	)

	# Monumental Crystal Dragon perched on the north rim of the Black-Ice Citadel Boss Arena
	# at scale 1.6x, looking down south over the boss fight!
	var dragon_pos := CITADEL_CENTER + Vector3(0.0, 4.0, -(ARENA_RADIUS + 0.9))
	var dragon := _place_glb(MODEL_CRYSTAL_DRAGON, dragon_pos, 0.0, 1.6, "CrystalDragonPerch")
	if dragon != null:
		dragon.rotation_degrees.x = 8.0
	var dragon_light := OmniLight3D.new()
	dragon_light.name = "CrystalDragonRimLight"
	dragon_light.light_color = TRUE_ICE_CYAN
	dragon_light.light_energy = 4.6
	dragon_light.omni_range = 14.0
	dragon_light.shadow_enabled = false
	dragon_light.position = dragon_pos + Vector3(0.0, 3.2, 2.2)
	_props_root.add_child(dragon_light)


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


func _place_cyan_brazier(pos: Vector3, idx: int) -> void:
	_place_glb(MODEL_BRAZIER, pos, float(idx) * 37.0, 1.0, "FrostBrazier_%02d" % idx, true, 0.5)

	var flame_mat := FxKit.shader_material(FLAME_SHADER, {
		"outer_color": FROST_GLOW,
		"core_color": FROST_WHITE,
		"seed": float(idx) * 1.9 + 0.7,
	})
	var flame := MeshInstance3D.new()
	var fm := QuadMesh.new()
	fm.size = Vector2(0.75, 1.25)
	flame.mesh = fm
	flame.position = pos + Vector3(0.0, 1.48, 0.0)
	flame.material_override = flame_mat
	flame.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_props_root.add_child(flame)

	var light := OmniLight3D.new()
	light.light_color = TRUE_ICE_CYAN
	light.light_energy = 2.4
	light.omni_range = 8.5
	light.shadow_enabled = false
	light.position = pos + Vector3(0.0, 1.9, 0.0)
	_props_root.add_child(light)


# --- Blizzard Snow Particles -------------------------------------------------------

func _build_blizzard_snow() -> void:
	var snow := GPUParticles3D.new()
	snow.name = "BlizzardSnow"
	snow.amount = 900
	snow.lifetime = 5.5
	snow.preprocess = 3.0
	snow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	snow.visibility_aabb = AABB(Vector3(-72.0, -16.0, -28.0), Vector3(144.0, 32.0, 56.0))

	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = Vector3(64.0, 1.5, 22.0)
	pm.direction = Vector3(-0.48, -1.0, 0.22).normalized()
	pm.spread = 18.0
	pm.initial_velocity_min = 3.2
	pm.initial_velocity_max = 6.0
	pm.gravity = Vector3(-1.2, -1.6, 0.4)
	pm.scale_min = 0.65
	pm.scale_max = 1.45

	var ramp := Gradient.new()
	ramp.set_color(0, Color(FROST_WHITE.r, FROST_WHITE.g, FROST_WHITE.b, 0.0))
	ramp.add_point(0.18, Color(FROST_WHITE.r, FROST_WHITE.g, FROST_WHITE.b, 0.85))
	ramp.add_point(0.80, Color(TRUE_ICE_CYAN.r, TRUE_ICE_CYAN.g, TRUE_ICE_CYAN.b, 0.72))
	ramp.set_color(1, Color(TRUE_ICE_CYAN.r, TRUE_ICE_CYAN.g, TRUE_ICE_CYAN.b, 0.0))
	var grad_tex := GradientTexture1D.new()
	grad_tex.gradient = ramp
	pm.color_ramp = grad_tex
	snow.process_material = pm

	var quad := QuadMesh.new()
	quad.size = Vector2(0.14, 0.14)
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


func _platform_rect(center: Vector3, size: Vector2, floor_mat: Material) -> void:
	_block(Vector3(center.x, -0.3, center.z), Vector3(size.x, 0.6, size.y), 0.0, floor_mat, false)
	_block(Vector3(center.x, -4.1, center.z), Vector3(size.x - 1.2, 7.0, size.y - 1.2), 0.0, _mat_glacial_cliff, false)


func _glacial_wall(a: Vector3, b: Vector3, height: float, seed_val: int) -> void:
	var d := b - a
	var length := d.length()
	var count := maxi(1, int(round(length / 2.0)))
	var yaw := rad_to_deg(atan2(-d.z, d.x))
	for i in count:
		var t := (i + 0.5) / count
		var jag := 0.5 + 0.5 * sin(float(i) * 2.5 + float(seed_val) * 1.7)
		var h := height * (0.76 + 0.24 * jag)
		_block(a + d * t + Vector3(0.0, h * 0.5, 0.0), Vector3(length / count + 0.04, h, 1.25), yaw, _mat_glacial_wall, false)


func _glacial_arch(pos: Vector3, deg: float, width: float, height: float) -> void:
	var b := LevelMeshKit.Builder.new()
	var stone := ALPINE_SLATE.lightened(0.18)
	var spring := height * 0.62
	for s: float in [-1.0, 1.0]:
		var x: float = s * width * 0.5
		b.add_box(Vector3(0.85, spring, 0.95), Transform3D(Basis.IDENTITY, Vector3(x, spring * 0.5, 0.0)), stone)
		b.add_box(Vector3(1.1, 0.38, 1.1), Transform3D(Basis.IDENTITY, Vector3(x, 0.19, 0.0)), stone.darkened(0.15))
		b.add_cylinder(
			0.0, 0.34, height * 0.34,
			Transform3D(Basis(Vector3.UP, PI / 4.0), Vector3(x, spring + height * 0.17 + 0.35, 0.0)),
			stone.lightened(0.08), 4
		)
		var dx := width * 0.5
		var dy := height - spring
		var leg := sqrt(dx * dx + dy * dy)
		var tilt := atan2(dy, dx) * -s
		var centre := Vector3(s * dx * 0.5, spring + dy * 0.5, 0.0)
		b.add_box(Vector3(leg + 0.5, 0.58, 0.85), Transform3D(Basis(Vector3.BACK, tilt), centre), stone.lightened(0.06))
	var node := MeshInstance3D.new()
	node.name = "GlacialArch_%d" % int(deg)
	node.mesh = b.commit()
	node.material_override = _mat_glacial_wall
	node.position = pos
	node.rotation.y = deg_to_rad(-deg)
	add_child(node)


## Jagged translucent True-Ice crystal spire cluster.
func _ice_spire_cluster(pos: Vector3, cluster_scale: float, seed_val: int) -> void:
	var b := LevelMeshKit.Builder.new()
	var specs := [
		[Vector3(0.0, 0.0, 0.0), 0.72, 4.4, Vector3(0.04, 0.0, -0.05)],
		[Vector3(-0.75, 0.0, 0.35), 0.48, 2.9, Vector3(0.16, 0.0, 0.22)],
		[Vector3(0.72, 0.0, -0.28), 0.44, 2.6, Vector3(-0.14, 0.0, -0.20)],
	]
	for i in specs.size():
		var sp: Array = specs[i]
		var offset: Vector3 = sp[0] * cluster_scale
		var rad: float = float(sp[1]) * cluster_scale
		var h: float = float(sp[2]) * cluster_scale * (0.9 + 0.2 * sin(float(seed_val + i) * 2.1))
		var tilt: Vector3 = sp[3]
		var basis := Basis.from_euler(tilt + Vector3(0.0, float(seed_val) * 0.7 + float(i) * 1.1, 0.0))
		b.add_cylinder(0.0, rad, h, Transform3D(basis, offset + Vector3(0.0, h * 0.48, 0.0)), TRUE_ICE_CYAN, 5)
	var node := MeshInstance3D.new()
	node.name = "IceSpire_%d" % seed_val
	node.mesh = b.commit()
	node.material_override = _mat_crystal
	node.position = pos
	add_child(node)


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
