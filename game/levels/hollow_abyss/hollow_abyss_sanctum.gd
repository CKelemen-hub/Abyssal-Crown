class_name HollowAbyssSanctum
extends Node3D
## Sunken Obsidian Sanctum (first Hollow Abyss combat room, from Stitch R-7
## art/environment/hollow_abyss/reference/stitch_sanctum.jpg): a mossy dark-stone
## clearing ringed by dead roots, cracked stone pillars, glowing teal-flame
## braziers, and a raised crimson-rune altar dais at the back right.
##
## Room API:
## - PLAYER_SPAWN, ENEMY_SPOTS, BOSS_SPAWN, ARENA_RADIUS
## - make_environment(): dark teal-stone dungeon mood for WorldEnvironment.

const ARENA_RADIUS := 12.0
const PLAYER_SPAWN := Vector3(-2.5, 0.0, 6.5)
const BOSS_SPAWN := Vector3(2.2, 0.0, -4.5)
const ENEMY_SPOTS: Array[Vector3] = [
	Vector3(-5.0, 0.0, -3.5),
	Vector3(4.8, 0.0, -3.2),
	Vector3(0.0, 0.0, -6.2),
	Vector3(-5.8, 0.0, 1.2),
	Vector3(5.6, 0.0, 1.5),
]

const STONE_DARK := Color(0.11, 0.14, 0.15)
const STONE_MID := Color(0.17, 0.22, 0.22)
const MOSS_DARK := Color(0.12, 0.21, 0.17)
const ROOT_BROWN := Color(0.14, 0.12, 0.1)
const TEAL_FLAME := Color(0.18, 0.96, 0.88)
const RUNE_RED := Color(0.86, 0.14, 0.24)

const FLAME_SHADER := preload("res://core/feel/shaders/flame_column.gdshader")
const RUNE_SHADER := preload("res://core/feel/shaders/rune_circle.gdshader")


static func make_environment() -> Environment:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.025, 0.045, 0.05)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.22, 0.42, 0.4)
	env.ambient_light_energy = 0.52
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.glow_enabled = true
	env.glow_intensity = 0.85
	env.glow_bloom = 0.05
	env.glow_hdr_threshold = 0.9
	env.fog_enabled = true
	env.fog_light_color = Color(0.04, 0.09, 0.1)
	env.fog_density = 0.014
	return env


func _ready() -> void:
	_build_floor()
	_build_rim()
	_build_altar()
	_build_braziers_and_pillars()
	_build_roots()
	_build_lights()
	_build_spores()
	_add_marker("PlayerSpawn", PLAYER_SPAWN)
	_add_marker("BossSpawn", BOSS_SPAWN)


func _build_floor() -> void:
	# Walkable flat arena floor at y = 0.
	var body := StaticBody3D.new()
	body.name = "Floor"
	body.collision_layer = PhysicsLayers.WORLD
	body.collision_mask = 0
	var col := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(36.0, 1.0, 36.0)
	col.shape = box
	col.position.y = -0.5
	body.add_child(col)
	add_child(body)

	var disc := CylinderMesh.new()
	disc.top_radius = ARENA_RADIUS + 3.5
	disc.bottom_radius = ARENA_RADIUS + 4.5
	disc.height = 0.6
	disc.radial_segments = 40
	var floor_mesh := MeshInstance3D.new()
	floor_mesh.mesh = disc
	floor_mesh.position.y = -0.3
	floor_mesh.material_override = Toon.material(MOSS_DARK, TEAL_FLAME, 0.12)
	add_child(floor_mesh)

	# Carved mossy stone paving slabs scattered across the clearing.
	var stone_mat := Toon.material(STONE_MID, TEAL_FLAME, 0.2)
	var slabs := [
		[Vector3(0.0, 0.01, 0.0), Vector3(4.5, 0.04, 4.2), 0.2],
		[Vector3(-3.8, 0.01, 2.5), Vector3(3.2, 0.04, 2.8), -0.35],
		[Vector3(4.2, 0.01, 2.2), Vector3(3.6, 0.04, 2.6), 0.5],
		[Vector3(-3.5, 0.01, -3.5), Vector3(3.4, 0.04, 3.0), 0.15],
		[Vector3(2.8, 0.01, -4.0), Vector3(4.0, 0.04, 3.2), -0.25],
	]
	for s in slabs:
		var m := BoxMesh.new()
		m.size = s[1]
		var mi := MeshInstance3D.new()
		mi.mesh = m
		mi.position = s[0]
		mi.rotation.y = s[2]
		mi.material_override = stone_mat
		add_child(mi)


func _build_rim() -> void:
	# Invisible octagonal boundary wall keeping fighters inside ARENA_RADIUS.
	var wall := StaticBody3D.new()
	wall.name = "RimWall"
	wall.collision_layer = PhysicsLayers.WORLD
	wall.collision_mask = 0
	var sides := 16
	var chord := 2.0 * ARENA_RADIUS * sin(PI / sides) + 0.5
	for i in sides:
		var a := TAU * i / sides
		var cs := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = Vector3(chord, 6.0, 1.0)
		cs.shape = box
		cs.position = Vector3(cos(a) * (ARENA_RADIUS + 0.5), 2.5, sin(a) * (ARENA_RADIUS + 0.5))
		cs.rotation.y = -a + PI * 0.5
		wall.add_child(cs)
	add_child(wall)

	# Visual carved rim stones around the clearing.
	var rim_mat := Toon.material(STONE_DARK, TEAL_FLAME, 0.22)
	for i in 24:
		var a := TAU * i / 24.0
		var r := ARENA_RADIUS + randf_range(0.6, 1.8)
		var b := BoxMesh.new()
		b.size = Vector3(randf_range(1.6, 3.0), randf_range(0.7, 1.9), randf_range(1.2, 2.2))
		var mi := MeshInstance3D.new()
		mi.mesh = b
		mi.position = Vector3(cos(a) * r, b.size.y * 0.35, sin(a) * r)
		mi.rotation.y = -a + randf_range(-0.3, 0.3)
		mi.material_override = rim_mat
		add_child(mi)


func _build_altar() -> void:
	# Raised stone dais with glowing crimson rune circle at back-right (from stitch_sanctum.jpg).
	var dais := Node3D.new()
	dais.name = "AltarDais"
	dais.position = Vector3(7.6, 0.0, -7.2)
	dais.rotation.y = -PI * 0.25
	add_child(dais)

	var mat := Toon.material(STONE_MID, TEAL_FLAME, 0.28)
	var base := BoxMesh.new()
	base.size = Vector3(5.6, 0.65, 4.6)
	var bnode := MeshInstance3D.new()
	bnode.mesh = base
	bnode.position.y = 0.32
	bnode.material_override = mat
	dais.add_child(bnode)

	var rmat := FxKit.shader_material(RUNE_SHADER, {
		"main_color": RUNE_RED,
		"hot_color": Color(1.0, 0.65, 0.68),
		"fill_color": Color(0.14, 0.02, 0.04, 0.35),
		"extent": 1.15,
		"expand": 1.0,
		"fade": 0.9,
		"seed": 3.7,
	})
	var rnode := FxKit.mesh_node(dais, FxKit.floor_quad(4.0), rmat)
	rnode.position.y = 0.68


func _build_braziers_and_pillars() -> void:
	var stone_mat := Toon.material(STONE_MID, TEAL_FLAME, 0.3)
	var brazier_spots: Array[Vector3] = [
		Vector3(5.2, 0.0, -9.2),
		Vector3(9.4, 0.0, -4.8),
		Vector3(-7.8, 0.0, -7.6),
		Vector3(-9.5, 0.0, 3.2),
		Vector3(9.2, 0.0, 4.4),
		Vector3(0.0, 0.0, -11.4),
	]
	for i in brazier_spots.size():
		var pos := brazier_spots[i]
		# Stone pedestal.
		var ped := CylinderMesh.new()
		ped.top_radius = 0.48
		ped.bottom_radius = 0.62
		ped.height = 1.15
		ped.radial_segments = 8
		var pnode := MeshInstance3D.new()
		pnode.mesh = ped
		pnode.position = pos + Vector3.UP * 0.57
		pnode.material_override = stone_mat
		add_child(pnode)

		# Glowing teal flame column.
		var fmat := FxKit.shader_material(FLAME_SHADER, {
			"ink_color": Color(0.02, 0.14, 0.15, 0.85),
			"edge_color": TEAL_FLAME,
			"edge_energy": 2.4,
			"core_color": Color(0.4, 1.0, 0.96, 0.55),
			"rise_speed": 1.8,
			"noise_scale": 3.5,
			"dissolve": 0.0,
			"seed": float(i) * 2.3,
		})
		var flame := FxKit.mesh_node(self, FxKit.funnel(0.42, 0.12, 1.45, 16, 4, 0.5), fmat)
		flame.position = pos + Vector3.UP * 1.12

		var light := OmniLight3D.new()
		light.light_color = TEAL_FLAME
		light.light_energy = 2.6
		light.omni_range = 9.0
		light.shadow_enabled = false
		light.position = pos + Vector3.UP * 2.0
		add_child(light)

	# Tall ruined stone pillars flanking the far rim.
	for spot in [Vector3(-5.6, 0.0, -10.8), Vector3(3.6, 0.0, -10.6), Vector3(11.2, 0.0, -2.5), Vector3(-11.4, 0.0, -2.2)]:
		var cyl := CylinderMesh.new()
		cyl.top_radius = 0.52
		cyl.bottom_radius = 0.68
		cyl.height = randf_range(3.6, 5.4)
		cyl.radial_segments = 10
		var col := MeshInstance3D.new()
		col.mesh = cyl
		col.position = spot + Vector3.UP * (cyl.height * 0.5)
		col.material_override = stone_mat
		add_child(col)


func _build_roots() -> void:
	# Tangled dead root clusters around the rim.
	var rmat := Toon.material(ROOT_BROWN, TEAL_FLAME, 0.12)
	for i in 10:
		var a := TAU * i / 10.0 + 0.3
		var pos := Vector3(cos(a) * (ARENA_RADIUS + 1.4), 0.2, sin(a) * (ARENA_RADIUS + 1.4))
		for k in 3:
			var cyl := CylinderMesh.new()
			cyl.top_radius = 0.08
			cyl.bottom_radius = 0.24
			cyl.height = randf_range(2.2, 3.8)
			cyl.radial_segments = 6
			var m := MeshInstance3D.new()
			m.mesh = cyl
			m.position = pos + Vector3(randf_range(-0.6, 0.6), 0.4, randf_range(-0.6, 0.6))
			m.rotation_degrees = Vector3(randf_range(-55.0, 55.0), randf_range(0.0, 360.0), randf_range(-45.0, 45.0))
			m.material_override = rmat
			add_child(m)


func _build_lights() -> void:
	var moon := DirectionalLight3D.new()
	moon.light_color = Color(0.55, 0.82, 0.84)
	moon.light_energy = 0.85
	moon.shadow_enabled = true
	moon.rotation_degrees = Vector3(-52.0, 145.0, 0.0)
	add_child(moon)


func _build_spores() -> void:
	# Drifting glowing teal abyssal mist motes.
	var p := GPUParticles3D.new()
	p.amount = 48
	p.lifetime = 4.5
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.visibility_aabb = AABB(Vector3(-16.0, -1.0, -16.0), Vector3(32.0, 10.0, 32.0))
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = Vector3(ARENA_RADIUS, 0.4, ARENA_RADIUS)
	pm.direction = Vector3.UP
	pm.spread = 22.0
	pm.initial_velocity_min = 0.35
	pm.initial_velocity_max = 0.9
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
	quad.size = Vector2(0.11, 0.11)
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
	add_child(p)


func _add_marker(marker_name: String, pos: Vector3) -> void:
	var m := Marker3D.new()
	m.name = marker_name
	m.position = pos
	add_child(m)
