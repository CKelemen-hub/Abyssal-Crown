class_name HollowAbyssMap
extends Node3D
## Connected 4-zone Path of Exile x Hades dungeon map for the Hollow Abyss,
## built from all 4 R-7 Stitch concepts (art/environment/hollow_abyss/reference/):
##   Zone 1 (z = +12..-14): Sunken Obsidian Sanctum (mossy clearing, crimson-rune altar)
##   Zone 2 (z = -14..-46): Twin-Lane Root Corridor (two stone lanes, root chasms, center bridge, arches)
##   Zone 3 (z = -46..-76): Sunken Archive Courtyard (gothic bookshelves, teal abyss overlook, locked gauntlet)
##   Zone 4 (z = -76..-114): Spectral Cathedral Boss Arena (ruined cathedral arch, winged statues, Hollow Sovereign)

const SURFACE_SHADER := preload("res://game/levels/hollow_abyss/abyss_surface.gdshader")
const FLAME_SHADER := preload("res://core/feel/shaders/flame_column.gdshader")
const RUNE_SHADER := preload("res://core/feel/shaders/rune_circle.gdshader")

const TEX_FLAGSTONE := preload("res://assets/environment/hollow_abyss/textures/abyss_flagstone_albedo.png")
const TEX_MOSS := preload("res://assets/environment/hollow_abyss/textures/abyss_moss_ground_albedo.png")
const TEX_WALL := preload("res://assets/environment/hollow_abyss/textures/abyss_wall_masonry_albedo.png")
const TEX_BOOKSHELF := preload("res://assets/environment/hollow_abyss/textures/abyss_bookshelf_albedo.png")
const TEX_ROOT := preload("res://assets/environment/hollow_abyss/textures/abyss_root_bark_albedo.png")

const PLAYER_SPAWN := Vector3(0.0, 0.0, 7.5)
const ARCHIVE_TRIGGER_Z := -50.0
const BOSS_TRIGGER_Z := -80.0
const BOSS_SPAWN := Vector3(0.0, 0.0, -98.0)
const REGION_PORTAL_SPOT := Vector3(0.0, 0.0, -109.5)

const TEAL_FLAME := Color(0.18, 0.96, 0.88)
const VIOLET_GLOW := Color(0.58, 0.32, 0.98)
const RUNE_RED := Color(0.88, 0.14, 0.24)

var _mat_flagstone: ShaderMaterial
var _mat_moss: ShaderMaterial
var _mat_wall: ShaderMaterial
var _mat_bookshelf: ShaderMaterial
var _mat_root: ShaderMaterial

var _archive_gate_vis: Node3D
var _archive_gate_col: CollisionShape3D
var _boss_gate_vis: Node3D
var _boss_gate_col: CollisionShape3D
var _region_portal: Node3D


static func make_environment() -> Environment:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.02, 0.04, 0.048)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.24, 0.44, 0.43)
	env.ambient_light_energy = 0.56
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.glow_enabled = true
	env.glow_intensity = 0.85
	env.glow_bloom = 0.05
	env.glow_hdr_threshold = 0.9
	env.fog_enabled = true
	env.fog_light_color = Color(0.035, 0.085, 0.095)
	env.fog_density = 0.011
	return env


func _ready() -> void:
	_init_materials()
	_build_lights()
	_build_zone1_sanctum()
	_build_zone2_corridor()
	_build_zone3_archive()
	_build_zone4_cathedral()
	_build_gates()
	_build_spores()


func _init_materials() -> void:
	_mat_flagstone = _surface_mat(TEX_FLAGSTONE, 4.6, Color(1.05, 1.08, 1.08), 0.22)
	_mat_moss = _surface_mat(TEX_MOSS, 5.2, Color(1.0, 1.05, 1.0), 0.14)
	_mat_wall = _surface_mat(TEX_WALL, 4.0, Color(0.96, 1.02, 1.04), 0.28)
	_mat_bookshelf = _surface_mat(TEX_BOOKSHELF, 3.2, Color(1.0, 1.0, 1.0), 0.16, true)
	_mat_root = _surface_mat(TEX_ROOT, 2.4, Color(0.95, 0.92, 0.9), 0.14)


func _surface_mat(tex: Texture2D, tile: float, tint: Color, rim: float, use_uv: bool = false) -> ShaderMaterial:
	return FxKit.shader_material(SURFACE_SHADER, {
		"albedo_tex": tex,
		"tint": tint,
		"world_tile": tile,
		"use_uv": use_uv,
		"rim_color": TEAL_FLAME,
		"rim_strength": rim,
		"shadow_floor": 0.38,
	})


func _build_lights() -> void:
	var moon := DirectionalLight3D.new()
	moon.light_color = Color(0.58, 0.86, 0.88)
	moon.light_energy = 0.9
	moon.shadow_enabled = true
	moon.rotation_degrees = Vector3(-52.0, 145.0, 0.0)
	add_child(moon)


# --- Zone 1: Sunken Obsidian Sanctum (z = +12 to -14) --------------------------

func _build_zone1_sanctum() -> void:
	# Mossy outer clearing + flagstone combat path leading north.
	_floor_box(Vector3(0.0, 0.0, -1.0), Vector3(24.0, 0.8, 26.0), _mat_moss)
	_visual_box(Vector3(0.0, 0.02, -1.0), Vector3(13.5, 0.04, 24.5), _mat_flagstone)

	# Perimeter walls (open north gateway at x = -6..+6, z = -14).
	_wall_box(Vector3(0.0, 1.2, 12.2), Vector3(24.0, 3.0, 1.6), _mat_wall)
	_wall_box(Vector3(-12.2, 1.2, -1.0), Vector3(1.6, 3.0, 26.0), _mat_wall)
	_wall_box(Vector3(12.2, 1.2, -1.0), Vector3(1.6, 3.0, 26.0), _mat_wall)
	_wall_box(Vector3(-9.5, 1.5, -14.0), Vector3(6.5, 3.4, 1.6), _mat_wall)
	_wall_box(Vector3(9.5, 1.5, -14.0), Vector3(6.5, 3.4, 1.6), _mat_wall)

	# Raised crimson-rune altar dais on the right (matching stitch_sanctum.jpg).
	var dais := Node3D.new()
	dais.position = Vector3(8.2, 0.0, -4.5)
	dais.rotation.y = -PI * 0.16
	add_child(dais)
	var base := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(5.2, 0.65, 5.2)
	base.mesh = bm
	base.position.y = 0.32
	base.material_override = _mat_flagstone
	dais.add_child(base)
	var rmat := FxKit.shader_material(RUNE_SHADER, {
		"main_color": RUNE_RED,
		"hot_color": Color(1.0, 0.65, 0.68),
		"fill_color": Color(0.16, 0.02, 0.04, 0.38),
		"extent": 1.15,
		"expand": 1.0,
		"fade": 0.92,
		"seed": 3.7,
	})
	var rnode := FxKit.mesh_node(dais, FxKit.floor_quad(4.1), rmat)
	rnode.position.y = 0.68

	_brazier(Vector3(-6.2, 0.0, 4.5), 1.0)
	_brazier(Vector3(6.2, 0.0, 4.5), 2.0)
	_brazier(Vector3(5.8, 0.0, -8.5), 3.0)
	_brazier(Vector3(-6.2, 0.0, -12.5), 4.0)
	_brazier(Vector3(6.2, 0.0, -12.5), 5.0)

	_root_cluster(Vector3(-10.2, 0.0, 5.5))
	_root_cluster(Vector3(-10.2, 0.0, -7.5))
	_root_cluster(Vector3(10.0, 0.0, 6.0))


# --- Zone 2: Twin-Lane Root Corridor (z = -14 to -46) --------------------------

func _build_zone2_corridor() -> void:
	# Left stone lane (x = -9..-2.4) and right stone lane (x = +2.4..+9), plus central bridge at z = -30.
	_floor_box(Vector3(-5.8, 0.0, -30.0), Vector3(6.8, 0.8, 32.0), _mat_flagstone)
	_floor_box(Vector3(5.8, 0.0, -30.0), Vector3(6.8, 0.8, 32.0), _mat_flagstone)
	_floor_box(Vector3(0.0, 0.0, -16.5), Vector3(5.6, 0.8, 5.0), _mat_flagstone)
	_floor_box(Vector3(0.0, 0.0, -30.0), Vector3(5.6, 0.8, 5.5), _mat_flagstone)
	_floor_box(Vector3(0.0, 0.0, -43.5), Vector3(5.6, 0.8, 5.0), _mat_flagstone)

	# Two sunken root-choked chasm pits between the lanes (collider keeps player on the stone!).
	for pit_z in [-23.2, -36.8]:
		_wall_box(Vector3(0.0, 0.6, pit_z), Vector3(4.5, 2.2, 8.2), null)
		# Pit curb stones + dark chasm floor + gnarled roots inside the pit.
		_visual_box(Vector3(0.0, -2.2, pit_z), Vector3(5.0, 0.4, 8.6), _mat_moss)
		_root_cluster(Vector3(0.0, -1.6, pit_z - 1.5))
		_root_cluster(Vector3(0.4, -1.6, pit_z + 1.5))
		_abyss_glow_strip(Vector3(0.0, -1.8, pit_z), Vector2(3.8, 7.2))

	# Outer gothic corridor walls + arched colonnade pillars.
	_wall_box(Vector3(-10.0, 2.0, -30.0), Vector3(1.6, 4.6, 32.0), _mat_wall)
	_wall_box(Vector3(10.0, 2.0, -30.0), Vector3(1.6, 4.6, 32.0), _mat_wall)
	for z in [-18.0, -24.0, -30.0, -36.0, -42.0]:
		_pillar(Vector3(-9.0, 0.0, z), 4.8)
		_pillar(Vector3(9.0, 0.0, z), 4.8)
	_brazier(Vector3(-8.4, 0.0, -23.0), 6.0)
	_brazier(Vector3(8.4, 0.0, -23.0), 7.0)
	_brazier(Vector3(-8.4, 0.0, -37.0), 8.0)
	_brazier(Vector3(8.4, 0.0, -37.0), 9.0)


# --- Zone 3: Sunken Archive Courtyard (z = -46 to -76) -------------------------

func _build_zone3_archive() -> void:
	# Wide flagstone archive terrace (x = -11..+10) overlooking teal-flame abyss on the right.
	_floor_box(Vector3(-0.5, 0.0, -61.0), Vector3(21.0, 0.8, 30.0), _mat_flagstone)

	# Left library wall lined with gothic bookshelves (from stitch_archive.jpg).
	_wall_box(Vector3(-11.8, 2.4, -61.0), Vector3(1.6, 5.4, 30.0), _mat_wall)
	for z in [-52.0, -58.0, -64.0, -70.0]:
		_visual_box(Vector3(-10.7, 2.2, z), Vector3(0.8, 4.2, 4.6), _mat_bookshelf)
		_pillar(Vector3(-10.4, 0.0, z - 2.6), 5.0)

	# Right balustrade overlooking a deep glowing teal-flame abyssal chasm.
	_wall_box(Vector3(10.6, 0.9, -61.0), Vector3(1.0, 2.2, 30.0), _mat_wall)
	_abyss_glow_strip(Vector3(16.0, -2.5, -61.0), Vector2(10.0, 28.0))
	for z in [-51.0, -61.0, -71.0]:
		_pillar(Vector3(10.6, 0.0, z), 2.4)
		_abyss_flame_plume(Vector3(14.5, -2.0, z), 2.2, 6.0, z * 0.3)

	# Narrow archway walls into Zone 4 (gap x = -5.5..+5.5 at z = -76).
	_wall_box(Vector3(-9.0, 2.0, -76.0), Vector3(6.8, 4.4, 1.6), _mat_wall)
	_wall_box(Vector3(8.6, 2.0, -76.0), Vector3(5.8, 4.4, 1.6), _mat_wall)

	_brazier(Vector3(-8.8, 0.0, -51.0), 10.0)
	_brazier(Vector3(8.5, 0.0, -51.0), 11.0)
	_brazier(Vector3(-8.8, 0.0, -71.0), 12.0)
	_brazier(Vector3(8.5, 0.0, -71.0), 13.0)


# --- Zone 4: Spectral Cathedral Boss Arena (z = -76 to -114) -------------------

func _build_zone4_cathedral() -> void:
	# Wide cracked cathedral courtyard (28m wide x 36m deep) for The Hollow Sovereign!
	_floor_box(Vector3(0.0, 0.0, -95.0), Vector3(28.0, 0.8, 38.0), _mat_flagstone)

	# Side walls + ruined gothic cathedral archway at the north chasm rim (z = -114).
	_wall_box(Vector3(-14.5, 1.8, -95.0), Vector3(1.6, 4.0, 38.0), _mat_wall)
	_wall_box(Vector3(14.5, 1.8, -95.0), Vector3(1.6, 4.0, 38.0), _mat_wall)
	_wall_box(Vector3(0.0, 1.5, -114.5), Vector3(29.0, 3.4, 1.6), _mat_wall)

	# Towering ruined gothic cathedral arch & glowing teal abyssal rift behind it (stitch_cathedral.jpg).
	_pillar(Vector3(-4.2, 0.0, -113.2), 8.2)
	_pillar(Vector3(4.2, 0.0, -113.2), 8.2)
	_visual_box(Vector3(0.0, 8.0, -113.2), Vector3(10.0, 1.3, 1.4), _mat_wall)
	_pillar(Vector3(-9.5, 0.0, -112.5), 6.2)
	_pillar(Vector3(9.5, 0.0, -112.5), 6.2)

	# Roaring teal-flame abyssal rift billowing behind the archway.
	_abyss_glow_strip(Vector3(0.0, -1.2, -116.5), Vector2(22.0, 8.0))
	for x in [-7.5, -3.5, 0.0, 3.5, 7.5]:
		_abyss_flame_plume(Vector3(x, -1.0, -115.2), 2.4, 7.5, x + 20.0)

	# Carved boss floor sigil in the center of the cathedral courtyard.
	var sigil := FxKit.shader_material(RUNE_SHADER, {
		"main_color": TEAL_FLAME,
		"hot_color": Color(0.85, 1.0, 0.98),
		"fill_color": Color(0.02, 0.1, 0.12, 0.25),
		"extent": 1.15,
		"expand": 1.0,
		"fade": 0.72,
		"seed": 9.1,
	})
	var snode := FxKit.mesh_node(self, FxKit.floor_quad(11.0), sigil)
	snode.position = Vector3(0.0, FxKit.FLOOR_LIFT, -96.0)

	for spot in [Vector3(-11.0, 0.0, -84.0), Vector3(11.0, 0.0, -84.0), Vector3(-11.0, 0.0, -106.0), Vector3(11.0, 0.0, -106.0)]:
		_brazier(spot, spot.x + spot.z)


# --- Gates & Region Portal -----------------------------------------------------

func _build_gates() -> void:
	# Archive gauntlet north seal (z = -75.2).
	var ag := _make_energy_gate(Vector3(0.0, 0.0, -75.2), 11.0, VIOLET_GLOW)
	_archive_gate_vis = ag[0]
	_archive_gate_col = ag[1]
	set_archive_sealed(false)

	# Boss arena rear seal (z = -76.8) so player is locked in with The Hollow Sovereign.
	var bg := _make_energy_gate(Vector3(0.0, 0.0, -76.8), 11.0, TEAL_FLAME)
	_boss_gate_vis = bg[0]
	_boss_gate_col = bg[1]
	set_boss_sealed(false)

	# Frozen Alps Region Portal (ignites at z = -109.5 when The Hollow Sovereign falls!).
	_region_portal = Node3D.new()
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


func set_archive_sealed(sealed: bool) -> void:
	if _archive_gate_vis:
		_archive_gate_vis.visible = sealed
	if _archive_gate_col:
		_archive_gate_col.set_deferred("disabled", not sealed)


func set_boss_sealed(sealed: bool) -> void:
	if _boss_gate_vis:
		_boss_gate_vis.visible = sealed
	if _boss_gate_col:
		_boss_gate_col.set_deferred("disabled", not sealed)


func show_region_portal() -> void:
	if _region_portal:
		_region_portal.visible = true


func _make_energy_gate(pos: Vector3, width: float, col: Color) -> Array:
	var vis := Node3D.new()
	vis.position = pos
	add_child(vis)
	var wall := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(width, 3.6, 0.25)
	wall.mesh = bm
	wall.position.y = 1.8
	wall.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	wall.material_override = Glow.material(col, 2.2, 0.38)
	vis.add_child(wall)

	var body := StaticBody3D.new()
	body.collision_layer = PhysicsLayers.WORLD
	body.collision_mask = 0
	body.position = pos
	var cs := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(width, 5.0, 0.8)
	cs.shape = box
	cs.position.y = 2.5
	body.add_child(cs)
	add_child(body)
	return [vis, cs]


# --- Building blocks -----------------------------------------------------------

func _floor_box(pos: Vector3, size: Vector3, mat: Material) -> void:
	var body := StaticBody3D.new()
	body.collision_layer = PhysicsLayers.WORLD
	body.collision_mask = 0
	var cs := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	cs.shape = box
	cs.position = pos - Vector3(0.0, size.y * 0.5, 0.0)
	body.add_child(cs)
	add_child(body)
	_visual_box(pos - Vector3(0.0, size.y * 0.5, 0.0), size, mat)


func _wall_box(pos: Vector3, size: Vector3, mat: Material) -> void:
	var body := StaticBody3D.new()
	body.collision_layer = PhysicsLayers.WORLD
	body.collision_mask = 0
	var cs := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	cs.shape = box
	cs.position = pos
	body.add_child(cs)
	add_child(body)
	if mat != null:
		_visual_box(pos, size, mat)


func _visual_box(pos: Vector3, size: Vector3, mat: Material) -> void:
	var mi := MeshInstance3D.new()
	var m := BoxMesh.new()
	m.size = size
	mi.mesh = m
	mi.position = pos
	mi.material_override = mat
	add_child(mi)


func _pillar(pos: Vector3, height: float) -> void:
	var cyl := CylinderMesh.new()
	cyl.top_radius = 0.52
	cyl.bottom_radius = 0.65
	cyl.height = height
	cyl.radial_segments = 10
	var mi := MeshInstance3D.new()
	mi.mesh = cyl
	mi.position = pos + Vector3.UP * (height * 0.5)
	mi.material_override = _mat_wall
	add_child(mi)


func _brazier(pos: Vector3, seed_val: float) -> void:
	var ped := CylinderMesh.new()
	ped.top_radius = 0.45
	ped.bottom_radius = 0.6
	ped.height = 1.15
	ped.radial_segments = 8
	var pnode := MeshInstance3D.new()
	pnode.mesh = ped
	pnode.position = pos + Vector3.UP * 0.57
	pnode.material_override = _mat_wall
	add_child(pnode)

	var fmat := FxKit.shader_material(FLAME_SHADER, {
		"ink_color": Color(0.02, 0.14, 0.15, 0.85),
		"edge_color": TEAL_FLAME,
		"edge_energy": 2.4,
		"core_color": Color(0.45, 1.0, 0.96, 0.55),
		"rise_speed": 1.8,
		"noise_scale": 3.4,
		"dissolve": 0.0,
		"seed": seed_val,
	})
	var flame := FxKit.mesh_node(self, FxKit.funnel(0.4, 0.1, 1.4, 14, 4, 0.5), fmat)
	flame.position = pos + Vector3.UP * 1.12

	var light := OmniLight3D.new()
	light.light_color = TEAL_FLAME
	light.light_energy = 2.8
	light.omni_range = 10.5
	light.shadow_enabled = false
	light.position = pos + Vector3.UP * 2.1
	add_child(light)


func _abyss_glow_strip(pos: Vector3, size: Vector2) -> void:
	var plane := PlaneMesh.new()
	plane.size = size
	var mi := MeshInstance3D.new()
	mi.mesh = plane
	mi.position = pos
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.material_override = Glow.material(Color(0.05, 0.36, 0.38), 0.7, 0.65)
	add_child(mi)


func _abyss_flame_plume(pos: Vector3, radius: float, height: float, seed_val: float) -> void:
	var fmat := FxKit.shader_material(FLAME_SHADER, {
		"ink_color": Color(0.02, 0.18, 0.2, 0.65),
		"edge_color": TEAL_FLAME,
		"edge_energy": 2.0,
		"core_color": Color(0.35, 1.0, 0.94, 0.45),
		"rise_speed": 1.1,
		"noise_scale": 2.4,
		"dissolve": 0.0,
		"seed": seed_val,
	})
	var plume := FxKit.mesh_node(self, FxKit.funnel(radius, radius * 0.45, height, 14, 5, 0.6), fmat)
	plume.position = pos


func _root_cluster(pos: Vector3) -> void:
	for k in 4:
		var cyl := CylinderMesh.new()
		cyl.top_radius = 0.08
		cyl.bottom_radius = 0.26
		cyl.height = randf_range(2.2, 3.8)
		cyl.radial_segments = 6
		var m := MeshInstance3D.new()
		m.mesh = cyl
		m.position = pos + Vector3(randf_range(-0.7, 0.7), 0.5, randf_range(-0.7, 0.7))
		m.rotation_degrees = Vector3(randf_range(-62.0, 62.0), randf_range(0.0, 360.0), randf_range(-52.0, 52.0))
		m.material_override = _mat_root
		add_child(m)


func _build_spores() -> void:
	var p := GPUParticles3D.new()
	p.amount = 80
	p.lifetime = 5.0
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.visibility_aabb = AABB(Vector3(-20.0, -2.0, -120.0), Vector3(40.0, 14.0, 136.0))
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = Vector3(14.0, 0.6, 62.0)
	pm.direction = Vector3.UP
	pm.spread = 22.0
	pm.initial_velocity_min = 0.35
	pm.initial_velocity_max = 0.95
	pm.gravity = Vector3.ZERO
	var ramp := Gradient.new()
	ramp.set_color(0, Color(TEAL_FLAME.r, TEAL_FLAME.g, TEAL_FLAME.b, 0.0))
	ramp.add_point(0.25, FxKit.hdr(TEAL_FLAME, 2.2))
	ramp.set_color(1, Color(TEAL_FLAME.r, TEAL_FLAME.g, TEAL_FLAME.b, 0.0))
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
	p.position = Vector3(0.0, 0.4, -52.0)
	add_child(p)
