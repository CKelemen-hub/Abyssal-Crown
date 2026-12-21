class_name BlossomProps
extends RefCounted
## Grey-box props for the blossom pond, built from simple shapes in code with the
## room's toon look. Each prop function returns a Node3D whose origin sits on the
## ground and whose +Z faces the way the room turns it, so a real model (task
## E-1) can replace any one of them without moving anything in the room.
## The add_* functions append small dressing (rocks, ferns, grass) to a shared
## LevelMeshKit.Builder, so dozens of them cost one draw call.

const PROP_SHADER := preload("res://game/levels/blossom_pond/prop_toon.gdshader")

const STONE := Color(0.34, 0.43, 0.42)
const STONE_DARK := Color(0.17, 0.23, 0.23)
const BARK := Color(0.36, 0.23, 0.28)
const BLOSSOM := Color(1.0, 0.62, 0.82)
const LEAF := Color(0.1, 0.23, 0.17)
const SILHOUETTE := Color(0.035, 0.045, 0.06)
const CLOUD := Color(0.4, 0.5, 0.54)
## Height of a lantern's glowing chamber above its base (for its light).
const LANTERN_FLAME_HEIGHT := 1.16

const BLOSSOM_TREE_GLB := "res://assets/environment/blossom_pond/models/blossom_tree.glb"
const ROCK_GLBS := [
	"res://assets/environment/blossom_pond/models/moon_rock_01.glb",
	"res://assets/environment/blossom_pond/models/moon_rock_06.glb",
]
static var _materials := {}
static var _scenes := {}


# --- Materials ---------------------------------------------------------------

## A toon material for props; colour comes from the mesh's vertex colours.
static func material(moss: float = 0.0, rim: Color = Color(0.45, 0.8, 0.8), rim_strength: float = 0.2, glow: Color = Color.BLACK, glow_energy: float = 0.0, shadow_band: float = 0.45, outline: bool = true) -> ShaderMaterial:
	var key := str([moss, rim, rim_strength, glow, glow_energy, shadow_band, outline])
	if _materials.has(key):
		return _materials[key]
	var mat := ShaderMaterial.new()
	mat.shader = PROP_SHADER
	mat.set_shader_parameter("moss_amount", moss)
	mat.set_shader_parameter("rim_color", rim)
	mat.set_shader_parameter("rim_strength", rim_strength)
	mat.set_shader_parameter("emission_color", glow)
	mat.set_shader_parameter("emission_energy", glow_energy)
	mat.set_shader_parameter("shadow_band", shadow_band)
	if outline:
		mat.next_pass = Toon.outline_material()
	_materials[key] = mat
	return mat


static func stone_material() -> ShaderMaterial:
	return material(0.42)


static func cliff_material() -> ShaderMaterial:
	return material(0.3, Color(0.4, 0.7, 0.7), 0.12)


static func leaf_material() -> ShaderMaterial:
	return material(0.0, Color(0.4, 0.8, 0.6), 0.15, Color.BLACK, 0.0, 0.5, false)


static func silhouette_material() -> ShaderMaterial:
	return material(0.0, Color(0.2, 0.35, 0.4), 0.15, Color.BLACK, 0.0, 0.6)


# --- Placement helpers -------------------------------------------------------

## Turns a prop so its +Z points away from the room centre at angle `deg`.
static func facing_out(deg: float) -> Basis:
	return Basis(Vector3.UP, PI - deg_to_rad(deg))


## Turns a prop so its +Z points towards the room centre from angle `deg`.
static func facing_in(deg: float) -> Basis:
	return Basis(Vector3.UP, -deg_to_rad(deg))


static func _at(x: float, y: float, z: float) -> Transform3D:
	return Transform3D(Basis.IDENTITY, Vector3(x, y, z))


static func _node(prop_name: String, builders: Array) -> Node3D:
	var root := Node3D.new()
	root.name = prop_name
	for entry in builders:
		var builder: LevelMeshKit.Builder = entry[0]
		if builder.is_empty():
			continue
		var mesh := MeshInstance3D.new()
		mesh.mesh = builder.commit()
		mesh.material_override = entry[1]
		root.add_child(mesh)
	return root


# --- Landmarks ---------------------------------------------------------------

## A square stone lantern: plinth, post, a chamber with a glowing core, a wide
## roof with a knob. About 1.8 m tall.
static func lantern(glow: Color) -> Node3D:
	var b := LevelMeshKit.Builder.new()
	var s := STONE
	b.add_box(Vector3(0.66, 0.16, 0.66), _at(0, 0.08, 0), s.darkened(0.15))
	b.add_box(Vector3(0.48, 0.12, 0.48), _at(0, 0.22, 0), s)
	b.add_cylinder(0.11, 0.14, 0.62, _at(0, 0.59, 0), s, 8)
	b.add_box(Vector3(0.62, 0.1, 0.62), _at(0, 0.93, 0), s)
	for corner in [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]:
		b.add_box(Vector3(0.08, 0.36, 0.08), _at(corner.x * 0.2, LANTERN_FLAME_HEIGHT, corner.y * 0.2), s)
	b.add_box(Vector3(0.54, 0.06, 0.54), _at(0, 1.37, 0), s)
	b.add_box(Vector3(0.9, 0.06, 0.9), _at(0, 1.43, 0), s.darkened(0.08))
	b.add_cylinder(0.05, 0.58, 0.32, Transform3D(Basis(Vector3.UP, PI / 4.0), Vector3(0, 1.62, 0)), s.darkened(0.05), 4)
	b.add_sphere(Transform3D(Basis.from_scale(Vector3.ONE * 0.14), Vector3(0, 1.82, 0)), s, 8)
	var root := _node("Lantern", [[b, stone_material()]])

	var core := MeshInstance3D.new()
	core.name = "Flame"
	var box := BoxMesh.new()
	box.size = Vector3(0.3, 0.3, 0.3)
	core.mesh = box
	core.position.y = LANTERN_FLAME_HEIGHT
	core.material_override = Glow.material(glow, 3.0)
	core.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(core)
	return root


## A tall carved pillar with a serpent coiling up the shaft, weathered and mossy.
static func pillar(height: float = 4.4, seed: int = 0) -> Node3D:
	var b := LevelMeshKit.Builder.new()
	var s := STONE.darkened(0.06)
	b.add_box(Vector3(1.3, 0.36, 1.3), _at(0, 0.18, 0), s.darkened(0.18))
	b.add_box(Vector3(1.08, 0.24, 1.08), _at(0, 0.48, 0), s.darkened(0.1))
	var shaft := height - 1.15
	b.add_cylinder(0.44, 0.5, shaft, _at(0, 0.6 + shaft / 2.0, 0), s, 12)
	var band := TorusMesh.new()
	band.inner_radius = 0.44
	band.outer_radius = 0.58
	band.rings = 16
	band.ring_segments = 6
	b.add_mesh(band, _at(0, 0.82, 0), s.darkened(0.12))
	b.add_mesh(band, _at(0, 0.6 + shaft - 0.15, 0), s.darkened(0.12))

	# The serpent: a tube winding up the shaft, thickest in the middle.
	var points := PackedVector3Array()
	var radii := PackedFloat32Array()
	var turns := 2.25
	var steps := 44
	var phase := float(seed) * 1.3
	for i in steps + 1:
		var t := float(i) / steps
		var a := t * turns * TAU + phase
		var y := 1.0 + t * (shaft - 0.85)
		var r := lerpf(0.5, 0.44, (y - 0.6) / shaft) + 0.05
		points.append(Vector3(cos(a) * r, y, sin(a) * r))
		radii.append(lerpf(0.06, 0.12, sin(t * PI)))
	b.add_tube(points, radii, s.lightened(0.05), 6)
	var head_a := turns * TAU + phase
	b.add_sphere(Transform3D(Basis.from_scale(Vector3(0.24, 0.17, 0.3)), Vector3(cos(head_a) * 0.55, shaft + 0.2, sin(head_a) * 0.55)), s.lightened(0.05), 8)

	# Capital, a little askew: old and weathered.
	var top := 0.6 + shaft
	b.add_cylinder(0.6, 0.5, 0.28, Transform3D(Basis(Vector3.RIGHT, 0.05), Vector3(0, top + 0.14, 0)), s.darkened(0.04), 12)
	b.add_box(Vector3(0.95, 0.22, 0.95), Transform3D(Basis(Vector3.UP, 0.3) * Basis(Vector3.BACK, -0.07), Vector3(0.03, top + 0.38, 0)), s.darkened(0.1))
	return _node("Pillar", [[b, material(0.62)]])


## The blossom tree: loads the real 3D blossom_tree.glb when present (about 8.2 m tall),
## falling back to the procedural tree otherwise.
static func blossom_tree() -> Node3D:
	if ResourceLoader.exists(BLOSSOM_TREE_GLB):
		var scene: PackedScene = _scenes.get(BLOSSOM_TREE_GLB)
		if scene == null:
			scene = load(BLOSSOM_TREE_GLB)
			_scenes[BLOSSOM_TREE_GLB] = scene
		if scene != null:
			var inst := scene.instantiate()
			if inst is Node3D:
				var root := Node3D.new()
				root.name = "BlossomTree"
				# The GLB contains two complete trees at the same position.
				var detailed := inst.find_child("island_tree_02_LOD0", true, false) as MeshInstance3D
				var gameplay := inst.find_child("island_tree_02_LOD1", true, false) as MeshInstance3D
				if detailed and gameplay and gameplay.mesh:
					detailed.hide()
					gameplay.lod_bias = 0.68
				root.add_child(inst)
				return root
	var bark := LevelMeshKit.Builder.new()
	var limbs: Array = [
		# Trunk.
		[[Vector3(0, -0.3, 0), Vector3(0.15, 0.8, 0.15), Vector3(0.9, 1.9, 0.45), Vector3(1.25, 2.9, 0.6), Vector3(0.85, 3.8, 0.75), Vector3(0.7, 4.6, 0.8)],
			[0.62, 0.5, 0.42, 0.38, 0.33, 0.27]],
		# Long branch to the left.
		[[Vector3(0.8, 3.7, 0.75), Vector3(-0.4, 4.25, 1.2), Vector3(-2.4, 4.55, 1.7), Vector3(-4.3, 4.95, 2.1), Vector3(-5.8, 5.3, 2.4)],
			[0.27, 0.22, 0.17, 0.12, 0.06]],
		# Branch to the right.
		[[Vector3(0.95, 4.2, 0.8), Vector3(1.8, 4.75, 1.1), Vector3(3.0, 5.3, 1.5), Vector3(4.3, 5.75, 1.8)],
			[0.22, 0.18, 0.13, 0.07]],
		# Top.
		[[Vector3(0.7, 4.5, 0.8), Vector3(0.45, 5.4, 0.6), Vector3(0.3, 6.3, 0.5), Vector3(0.5, 7.0, 0.7)],
			[0.24, 0.18, 0.13, 0.07]],
		# Low branch to the left.
		[[Vector3(1.0, 2.1, 0.5), Vector3(-0.4, 2.8, 1.3), Vector3(-1.9, 3.35, 2.0), Vector3(-3.1, 3.85, 2.6)],
			[0.2, 0.15, 0.1, 0.05]],
		# Back.
		[[Vector3(0.9, 4.0, 0.7), Vector3(1.6, 4.9, -0.2), Vector3(2.0, 5.8, -0.9)],
			[0.18, 0.12, 0.06]],
		# Upper left.
		[[Vector3(0.5, 5.2, 0.6), Vector3(-0.4, 5.9, 0.9), Vector3(-1.2, 6.3, 1.0)],
			[0.15, 0.1, 0.05]],
		# Roots: over the rim into the water, and back into the ledge.
		[[Vector3(0.2, 0.6, 0.1), Vector3(-0.5, 0.35, 0.8), Vector3(-1.0, 0.27, 1.5), Vector3(-1.4, -0.15, 2.2), Vector3(-1.6, -0.4, 2.6)],
			[0.3, 0.2, 0.13, 0.08, 0.04]],
		[[Vector3(0.1, 0.5, 0.2), Vector3(0.4, 0.25, 1.0), Vector3(0.6, 0.27, 1.7), Vector3(0.75, -0.2, 2.35)],
			[0.26, 0.15, 0.1, 0.04]],
		[[Vector3(0.4, 0.5, 0.0), Vector3(1.2, 0.1, 0.3), Vector3(2.0, -0.05, 0.9), Vector3(2.6, -0.15, 1.1)],
			[0.28, 0.17, 0.1, 0.04]],
		[[Vector3(0.0, 0.5, -0.2), Vector3(-0.9, 0.1, -0.7), Vector3(-1.7, -0.08, -1.0)],
			[0.28, 0.15, 0.05]],
		[[Vector3(0.3, 0.5, -0.1), Vector3(0.9, 0.1, -0.9), Vector3(1.3, -0.12, -1.7)],
			[0.26, 0.14, 0.05]],
	]
	for limb in limbs:
		var smooth := _spline(PackedVector3Array(limb[0]), PackedFloat32Array(limb[1]), 4)
		bark.add_tube(smooth[0], smooth[1], BARK, 9)

	# Canopy pads: clusters of squashed puffs, lighter on top, darker beneath.
	var canopy := LevelMeshKit.Builder.new()
	var pads := [
		[Vector3(-5.4, 5.55, 2.4), Vector3(1.9, 0.6, 1.5)],
		[Vector3(-2.7, 5.15, 1.8), Vector3(1.6, 0.55, 1.3)],
		[Vector3(-3.0, 4.1, 2.7), Vector3(1.3, 0.45, 1.1)],
		[Vector3(4.0, 6.0, 1.8), Vector3(1.8, 0.6, 1.5)],
		[Vector3(0.4, 7.25, 0.6), Vector3(2.0, 0.75, 1.7)],
		[Vector3(1.9, 6.35, 1.4), Vector3(1.4, 0.55, 1.2)],
		[Vector3(2.0, 6.1, -0.8), Vector3(1.5, 0.55, 1.3)],
		[Vector3(-1.1, 6.5, 1.0), Vector3(1.5, 0.55, 1.3)],
	]
	var rng := RandomNumberGenerator.new()
	rng.seed = 404
	for pad in pads:
		var center: Vector3 = pad[0]
		var size: Vector3 = pad[1]
		var puffs := rng.randi_range(6, 9)
		for i in puffs:
			var offset := Vector3(rng.randf_range(-0.7, 0.7) * size.x, rng.randf_range(-0.3, 0.4) * size.y, rng.randf_range(-0.7, 0.7) * size.z)
			var radius := rng.randf_range(0.55, 0.85) * minf(size.x, size.z)
			var lift := clampf(offset.y / size.y + 0.5, 0.0, 1.0)
			var color := BLOSSOM.darkened(0.25 * (1.0 - lift)).lightened(0.08 * lift)
			canopy.add_sphere(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(radius * 2.0, radius * 1.15, radius * 2.0)), center + offset), color, 12)
	var blossom := material(0.0, Color(1.0, 0.85, 0.92), 0.35, Color(1.0, 0.42, 0.72), 0.32, 0.62)
	var root := _node("BlossomTree", [[bark, material(0.15, Color(0.9, 0.6, 0.75), 0.25)], [canopy, blossom]])
	return root


## Real 3D Moon Rock prop (moon_rock_01/06.glb) scaled to `size` and rotated by `seed_val`.
## Returns null if the GLB isn't imported yet so caller falls back to procedural rocks.
static func rock_model(variant: int, size: Vector3, seed_val: int) -> Node3D:
	var path: String = ROCK_GLBS[variant % ROCK_GLBS.size()]
	if not ResourceLoader.exists(path):
		return null
	var scene: PackedScene = _scenes.get(path)
	if scene == null:
		scene = load(path)
		_scenes[path] = scene
	if scene == null:
		return null
	var inst := scene.instantiate()
	if not (inst is Node3D):
		return null
	var node := inst as Node3D
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_val
	node.rotation = Vector3(rng.randf_range(-0.12, 0.12), rng.randf() * TAU, rng.randf_range(-0.12, 0.12))
	node.scale = Vector3(size.x * 0.85, size.y * 0.9, size.z * 0.85)
	return node


## Dark, gnarled tree or bush seen as a near-black silhouette at the room's edges.
static func dark_tree(height: float, seed: int) -> Node3D:
	var b := LevelMeshKit.Builder.new()
	var leaves := LevelMeshKit.Builder.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	var lean := Vector3(rng.randf_range(-0.35, 0.35), 1.0, rng.randf_range(-0.35, 0.35)).normalized()
	_gnarled(b, leaves, Vector3(0, -0.4, 0), lean, height, height * 0.06, 3, rng)
	return _node("DarkTree", [[b, silhouette_material()], [leaves, silhouette_material()]])


static func _gnarled(b: LevelMeshKit.Builder, leaves: LevelMeshKit.Builder, start: Vector3, dir: Vector3, length: float, radius: float, depth: int, rng: RandomNumberGenerator) -> void:
	var points := PackedVector3Array([start])
	var radii := PackedFloat32Array([radius])
	var pos := start
	var heading := dir
	var segments := 5
	for i in segments:
		heading = (heading + Vector3(rng.randf_range(-0.5, 0.5), rng.randf_range(-0.15, 0.3), rng.randf_range(-0.5, 0.5))).normalized()
		pos += heading * length / segments
		points.append(pos)
		radii.append(radius * (1.0 - float(i + 1) / (segments + 1)) + 0.015)
	var smooth := _spline(points, radii, 3)
	b.add_tube(smooth[0], smooth[1], SILHOUETTE, 6)
	if depth <= 0:
		if rng.randf() < 0.7:
			var s := length * rng.randf_range(0.5, 0.9)
			leaves.add_sphere(Transform3D(Basis.from_scale(Vector3(s, s * 0.5, s)), pos), Color(0.04, 0.08, 0.08), 8)
		return
	var children := rng.randi_range(2, 3)
	for c in children:
		var at := rng.randi_range(2, segments)
		var side := Vector3(rng.randf_range(-1, 1), rng.randf_range(0.1, 0.8), rng.randf_range(-1, 1)).normalized()
		_gnarled(b, leaves, points[at], (heading + side * 1.2).normalized(), length * rng.randf_range(0.45, 0.65), radii[at] * 0.7, depth - 1, rng)


## A cluster of glowing mushrooms, about a metre across.
static func mushrooms(count: int, seed: int, glow: Color) -> Node3D:
	var stems := LevelMeshKit.Builder.new()
	var caps := LevelMeshKit.Builder.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	for i in count:
		var base := Vector3(rng.randf_range(-0.5, 0.5), -0.02, rng.randf_range(-0.4, 0.4))
		var h := rng.randf_range(0.12, 0.45)
		var lean := Basis(Vector3(rng.randf_range(-1, 1), 0, rng.randf_range(-1, 1)).normalized(), rng.randf_range(0.0, 0.3))
		var thick := rng.randf_range(0.022, 0.04)
		stems.add_cylinder(thick * 0.8, thick, h, Transform3D(lean, base + lean * Vector3(0, h / 2.0, 0)), Color(0.62, 0.8, 0.76), 6)
		var cap := rng.randf_range(0.07, 0.16) * (0.6 + h * 1.6)
		caps.add_sphere(Transform3D(lean.scaled(Vector3(cap * 2.0, cap * 1.0, cap * 2.0)), base + lean * Vector3(0, h, 0)), Color.WHITE, 10)
	var cap_material := material(0.0, Color(0.8, 1.0, 1.0), 0.4, glow, 2.2, 0.7)
	var stem_material := material(0.0, glow, 0.3, glow, 0.25, 0.6)
	return _node("Mushrooms", [[stems, stem_material], [caps, cap_material]])


## Mossy stone steps going down and away from the rim: the top step is at the
## origin and they run along +Z, `rise` lower for every `depth` metres.
static func steps(count: int, width: float, depth: float, rise: float) -> Node3D:
	var b := LevelMeshKit.Builder.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = 77
	var bottom := -count * rise - 1.2
	for k in count:
		var top := -k * rise
		var z := (k + 0.5) * depth
		# Each step is two or three worn slabs side by side.
		var slabs := 2 if k % 2 == 0 else 3
		var slab_w := width / slabs
		for s in slabs:
			var x := -width / 2.0 + (s + 0.5) * slab_w
			var jitter := rng.randf_range(-0.03, 0.02)
			var h := top + jitter - bottom
			var basis := Basis(Vector3.UP, rng.randf_range(-0.03, 0.03))
			b.add_box(Vector3(slab_w - 0.04, h, depth - 0.03), Transform3D(basis, Vector3(x, bottom + h / 2.0, z)), STONE.darkened(rng.randf_range(0.0, 0.2)))
		# Low cheek walls on both sides.
		for side in [-1.0, 1.0]:
			var ch := top + 0.32 - bottom
			b.add_box(Vector3(0.42, ch, depth + 0.02), _at(side * (width / 2.0 + 0.21), bottom + ch / 2.0, z), STONE.darkened(0.12 + rng.randf_range(0.0, 0.1)))
	return _node("Steps", [[b, stone_material()]])


## A soft, glowing veil that seals a doorway: `width` by `height`, facing +Z.
static func seal(width: float, height: float, color: Color) -> Node3D:
	var veil := MeshInstance3D.new()
	veil.name = "Seal"
	var quad := QuadMesh.new()
	quad.size = Vector2(width, height)
	veil.mesh = quad
	veil.position.y = height / 2.0
	var mat := Glow.material(color, 1.4, 0.55)
	var fade := GradientTexture2D.new()
	fade.fill_from = Vector2(0.5, 1.0)
	fade.fill_to = Vector2(0.5, 0.0)
	var gradient := Gradient.new()
	gradient.set_color(0, Color(1, 1, 1, 1))
	gradient.set_color(1, Color(1, 1, 1, 0))
	fade.gradient = gradient
	mat.albedo_texture = fade
	veil.material_override = mat
	veil.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var root := Node3D.new()
	root.name = "ExitSeal"
	root.add_child(veil)
	return root


## A cloud bank of inked puffs, for the drop beyond the cliffs.
static func cloud(size: Vector3, seed: int) -> Node3D:
	var b := LevelMeshKit.Builder.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	var puffs := rng.randi_range(9, 14)
	for i in puffs:
		var offset := Vector3(rng.randf_range(-0.5, 0.5) * size.x, rng.randf_range(-0.25, 0.3) * size.y, rng.randf_range(-0.5, 0.5) * size.z)
		var radius := rng.randf_range(0.35, 0.6) * minf(size.x, size.z)
		var lift := clampf(offset.y / size.y + 0.5, 0.0, 1.0)
		b.add_sphere(Transform3D(Basis.from_scale(Vector3(radius * 2.0, radius * 1.3, radius * 2.0)), offset), CLOUD.darkened(0.3 * (1.0 - lift)), 12)
	return _node("Cloud", [[b, material(0.0, Color(0.75, 0.9, 0.95), 0.45, Color(0.3, 0.42, 0.46), 0.45, 0.65)]])


# --- Dressing (added to a shared builder) -------------------------------------

static func add_rock(b: LevelMeshKit.Builder, at: Vector3, size: Vector3, seed: int, color: Color = STONE_DARK) -> void:
	var basis := Basis(Vector3.UP, float(seed) * 2.39) * Basis(Vector3.RIGHT, sin(seed * 1.7) * 0.12)
	b.add_rock(Transform3D(basis.scaled(size), at + Vector3(0, size.y * 0.22, 0)), color.lightened(fmod(seed * 0.37, 0.12)), seed)


static func add_fern(b: LevelMeshKit.Builder, at: Vector3, scale: float, seed: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	var fronds := rng.randi_range(6, 9)
	for i in fronds:
		var yaw := TAU * i / fronds + rng.randf_range(-0.3, 0.3)
		var tilt := rng.randf_range(0.7, 1.15)
		var length := rng.randf_range(0.45, 0.75) * scale
		var turn := Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, tilt)
		var leaf := Transform3D(turn, at) * Transform3D(Basis.from_scale(Vector3(0.13 * scale, length, 0.03)), Vector3(0, length * 0.5, 0))
		b.add_sphere(leaf, LEAF.lightened(rng.randf_range(0.0, 0.15)), 6)


static func add_grass(b: LevelMeshKit.Builder, at: Vector3, scale: float, seed: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	var blades := rng.randi_range(6, 10)
	for i in blades:
		var h := rng.randf_range(0.22, 0.5) * scale
		var turn := Basis(Vector3.UP, rng.randf() * TAU) * Basis(Vector3.RIGHT, rng.randf_range(0.1, 0.55))
		var spot := at + Vector3(rng.randf_range(-0.14, 0.14), -0.02, rng.randf_range(-0.14, 0.14))
		b.add_cylinder(0.0, 0.03, h, Transform3D(turn, spot) * _at(0, h * 0.5, 0), LEAF.lightened(rng.randf_range(0.05, 0.25)), 4)


## A root snaking along the ground from `from` to `to`.
static func add_root(b: LevelMeshKit.Builder, from: Vector3, to: Vector3, radius: float, seed: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	var points := PackedVector3Array()
	var radii := PackedFloat32Array()
	var side := (to - from).cross(Vector3.UP).normalized()
	for i in 5:
		var t := i / 4.0
		var p := from.lerp(to, t) + side * sin(t * PI * 2.0 + seed) * 0.3 + Vector3(0, sin(t * PI) * 0.12 + rng.randf_range(-0.03, 0.03), 0)
		points.append(p)
		radii.append(lerpf(radius, radius * 0.25, t))
	var smooth := _spline(points, radii, 3)
	b.add_tube(smooth[0], smooth[1], BARK.darkened(0.35), 6)


# --- Curves --------------------------------------------------------------------

## Smooths a path through the points (Catmull-Rom), with radii in between.
static func _spline(points: PackedVector3Array, radii: PackedFloat32Array, steps: int) -> Array:
	var out_points := PackedVector3Array()
	var out_radii := PackedFloat32Array()
	var n := points.size()
	for i in n - 1:
		var p0 := points[maxi(i - 1, 0)]
		var p1 := points[i]
		var p2 := points[i + 1]
		var p3 := points[mini(i + 2, n - 1)]
		for s in steps:
			var t := float(s) / steps
			out_points.append(p1.cubic_interpolate(p2, p0, p3, t))
			out_radii.append(lerpf(radii[i], radii[i + 1], t))
	out_points.append(points[n - 1])
	out_radii.append(radii[n - 1])
	return [out_points, out_radii]
