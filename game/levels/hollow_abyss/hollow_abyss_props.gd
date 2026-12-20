class_name HollowAbyssProps
extends RefCounted
## The 15 Hollow Abyss props from the Stitch R-9 props sheets
## (art/environment/hollow_abyss/reference/hollow_abyss_*_props_sheet/).
## Until the Blender Artist's models exist (task E-2) each prop is a grey-box
## stand-in built from simple shapes, sized and coloured like its sheet.
##
## Swapping in models: instance() loads `assets/models/hollow_abyss/<id>.glb`
## when it exists (or `<id>_<variant>.glb` for a variant such as a broken
## pillar) and only builds the stand-in when it doesn't. Models must match the
## stand-ins: metres, origin at the centre of the base on the ground, front
## facing Blender's -Y (arrives as +Z in Godot), real size at scale 1.
## Collision, lights and flames belong to the slot (add_blocker, attach_fx), so
## they stay the same when a model replaces a stand-in.

const MODEL_DIR := "res://assets/models/hollow_abyss/"
const PROP_SHADER := preload("res://game/levels/hollow_abyss/abyss_prop.gdshader")
const FLAME_SHADER := preload("res://core/feel/shaders/flame_column.gdshader")
const CANDLE_FLAME_PATH := "res://Vefects/Candle VFX/Flames/Particles/VFX_Candle_Flame_01.tscn"

const IDS: Array[StringName] = [
	&"barrel", &"bookshelf", &"lectern", &"crate", &"soul_lantern",
	&"abyssal_tree", &"shadow_bush", &"rune_moss", &"vine_archway", &"waystone",
	&"stone_pillar", &"iron_door", &"brazier", &"dragon_statue", &"rubble",
]

## Placeholder heights in metres (Stitch gives no sizes; the champion is 1.8 m).
const HEIGHTS := {
	&"barrel": 0.9, &"bookshelf": 2.4, &"lectern": 1.2, &"crate": 0.86,
	&"soul_lantern": 2.0, &"abyssal_tree": 5.0, &"shadow_bush": 1.0,
	&"rune_moss": 0.5, &"vine_archway": 3.6, &"waystone": 2.65,
	&"stone_pillar": 4.5, &"iron_door": 3.6, &"brazier": 1.05,
	&"dragon_statue": 2.6, &"rubble": 0.8,
}

## What blocks movement, per prop: [radius, height] for a cylinder or a box
## size. Props missing here (foliage, archway and door in a wall line) don't.
const BLOCKERS := {
	&"barrel": [0.36, 1.0], &"lectern": [0.4, 1.2], &"soul_lantern": [0.25, 2.0],
	&"abyssal_tree": [0.5, 3.0], &"waystone": [0.5, 2.6], &"brazier": [0.5, 1.1],
	&"rubble": [0.75, 0.8],
	&"bookshelf": Vector3(1.7, 2.4, 0.55), &"crate": Vector3(1.1, 0.9, 0.72),
	&"stone_pillar": Vector3(1.1, 4.5, 1.1), &"dragon_statue": Vector3(1.5, 2.6, 1.3),
}

## Palette from the art and texture board.
const ABYSS_BLACK := Color("0f141a")
const DARK_TEAL := Color("154245")
const SLATE := Color("4e626b")
const CYAN := Color("2cfcf9")
const VIOLET := Color("b755f8")
## Stand-in colours sampled from the props sheets, lifted a little for the dark rooms.
const BARREL_WOOD := Color("4a3f52")
const IRON := Color("2c2d33")
const SHELF_WOOD := Color("4f4840")
const LECTERN_STONE := Color("2e3742")
const CRATE_WOOD := Color("4c4a4e")
const BARK := Color("2b2f30")
const THORN := Color("26222c")
const MOSS := Color("406349")
const ARCH_STONE := Color("4a5649")
const WAYSTONE := Color("59645a")
const PILLAR_STONE := Color("4a5656")
const DOOR_WOOD := Color("3e3731")
const DOOR_FRAME := Color("4a5848")
const BRAZIER_IRON := Color("2e363c")
const STATUE_STONE := Color("4a5352")
const RUBBLE_STONE := Color("3e4648")
const VINE := Color("1e2a24")

static var _body_mat: ShaderMaterial
static var _glow_mat: StandardMaterial3D
static var _candle_flame_scene: PackedScene
static var _candle_flame_checked := false


## Path of the model for `id` (and `variant`, if that model exists).
static func model_path(id: StringName, variant: StringName = &"") -> String:
	if variant != &"":
		var v := MODEL_DIR + "%s_%s.glb" % [id, variant]
		if ResourceLoader.exists(v):
			return v
	return MODEL_DIR + "%s.glb" % id


static func has_model(id: StringName, variant: StringName = &"") -> bool:
	return ResourceLoader.exists(model_path(id, variant))


## The model if it has been exported, else the stand-in. `height` overrides
## the stand-in's height where a prop supports it (broken pillars).
static func instance(id: StringName, variant: StringName = &"", height: float = 0.0) -> Node3D:
	if has_model(id, variant):
		var scene: PackedScene = load(model_path(id, variant))
		var model := scene.instantiate() as Node3D
		model.name = "Model"
		return model
	return stand_in(id, variant, height)


static func stand_in(id: StringName, variant: StringName = &"", height: float = 0.0) -> Node3D:
	var b := LevelMeshKit.Builder.new()
	var g := LevelMeshKit.Builder.new()
	match id:
		&"barrel": _barrel(b, g)
		&"bookshelf": _bookshelf(b, g)
		&"lectern": _lectern(b, g)
		&"crate": _crate(b)
		&"soul_lantern": _soul_lantern(b, g)
		&"abyssal_tree": _abyssal_tree(b, g)
		&"shadow_bush": _shadow_bush(b, g)
		&"rune_moss": _rune_moss(b, g)
		&"vine_archway": _vine_archway(b)
		&"waystone": _waystone(b, g)
		&"stone_pillar": _stone_pillar(b, g, height if height > 0.0 else 4.5, variant == &"broken")
		&"iron_door": _iron_door(b)
		&"brazier": _brazier(b)
		&"dragon_statue": _dragon_statue(b, g)
		&"rubble": _rubble(b, g)
		_:
			push_warning("HollowAbyssProps: unknown prop id %s" % id)
	var root := Node3D.new()
	root.name = "StandIn"
	if not b.is_empty():
		var mesh := MeshInstance3D.new()
		mesh.mesh = b.commit()
		mesh.material_override = body_material()
		root.add_child(mesh)
	if not g.is_empty():
		var glow := MeshInstance3D.new()
		glow.mesh = g.commit()
		glow.material_override = glow_material()
		glow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(glow)
	return root


## Adds the prop's collision to its slot (WORLD layer).
static func add_blocker(slot: Node3D, id: StringName, height: float = 0.0) -> void:
	if not BLOCKERS.has(id):
		return
	var spec: Variant = BLOCKERS[id]
	var body := StaticBody3D.new()
	body.name = "Blocker"
	body.collision_layer = PhysicsLayers.WORLD
	body.collision_mask = 0
	var cs := CollisionShape3D.new()
	if spec is Vector3:
		var box := BoxShape3D.new()
		box.size = spec
		if height > 0.0:
			box.size.y = height
		cs.shape = box
		cs.position.y = box.size.y * 0.5
	else:
		var cyl := CylinderShape3D.new()
		cyl.radius = spec[0]
		cyl.height = spec[1]
		cs.shape = cyl
		cs.position.y = cyl.height * 0.5
	body.add_child(cs)
	slot.add_child(body)


## Lights and flames that belong to the slot, not the model.
static func attach_fx(slot: Node3D, id: StringName, seed_val: float = 0.0) -> void:
	match id:
		&"brazier":
			var fmat := FxKit.shader_material(FLAME_SHADER, {
				"ink_color": Color(0.02, 0.14, 0.15, 0.85),
				"edge_color": CYAN,
				"edge_energy": 2.6,
				"core_color": Color(0.55, 1.0, 1.0, 0.6),
				"rise_speed": 1.8,
				"noise_scale": 3.4,
				"dissolve": 0.0,
				"seed": seed_val,
			})
			var flame := FxKit.mesh_node(slot, FxKit.funnel(0.42, 0.1, 1.5, 14, 4, 0.5), fmat)
			flame.name = "Flame"
			flame.position.y = 0.98
			_add_light(slot, CYAN, 1.7, 8.5, 2.1)
		&"soul_lantern":
			_add_light(slot, CYAN, 1.5, 7.0, 1.95)
			_attach_candle_flames(slot)


static func _attach_candle_flames(slot: Node3D) -> void:
	if not _candle_flame_checked:
		_candle_flame_checked = true
		if ResourceLoader.exists(CANDLE_FLAME_PATH):
			_candle_flame_scene = load(CANDLE_FLAME_PATH) as PackedScene
	if _candle_flame_scene == null:
		return
	var tips: Array[Array] = [
		[Vector3(0.0, 1.93, 0.0), 2.1],
		[Vector3(-0.34, 1.85, 0.0), 1.65],
		[Vector3(0.34, 1.85, 0.0), 1.65],
	]
	for i in tips.size():
		var flame := _candle_flame_scene.instantiate() as Node3D
		if flame == null:
			continue
		flame.name = "CandleFlame_%d" % i
		flame.position = tips[i][0]
		flame.scale = Vector3.ONE * float(tips[i][1])
		slot.add_child(flame)


static func _add_light(slot: Node3D, color: Color, energy: float, light_range: float, height: float) -> void:
	var light := OmniLight3D.new()
	light.name = "Light"
	light.light_color = color
	light.light_energy = energy
	light.omni_range = light_range
	light.shadow_enabled = false
	light.position.y = height
	slot.add_child(light)


# --- Materials ---------------------------------------------------------------

static func body_material() -> ShaderMaterial:
	if _body_mat == null:
		_body_mat = ShaderMaterial.new()
		_body_mat.shader = PROP_SHADER
		_body_mat.next_pass = Toon.outline_material()
	return _body_mat


## Unshaded and brighter than white, so the screen glow picks it up; the
## colour comes from each part's vertex colour.
static func glow_material() -> StandardMaterial3D:
	if _glow_mat == null:
		_glow_mat = StandardMaterial3D.new()
		_glow_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_glow_mat.vertex_color_use_as_albedo = true
		_glow_mat.vertex_color_is_srgb = true
		_glow_mat.albedo_color = Color(2.6, 2.6, 2.6, 1.0)
	return _glow_mat


# --- Helpers -------------------------------------------------------------------

static func _t(x: float, y: float, z: float) -> Transform3D:
	return Transform3D(Basis.IDENTITY, Vector3(x, y, z))


## Placed, turned (degrees) and scaled in its own axes.
static func _trs(pos: Vector3, rot_deg: Vector3, scl: Vector3 = Vector3.ONE) -> Transform3D:
	return Transform3D(Basis.from_euler(rot_deg * (PI / 180.0)) * Basis.from_scale(scl), pos)


static func _tube(b: LevelMeshKit.Builder, pts: Array, r0: float, r1: float, color: Color, sides: int = 6) -> void:
	var points := PackedVector3Array()
	var radii := PackedFloat32Array()
	for i in pts.size():
		points.append(pts[i])
		radii.append(lerpf(r0, r1, float(i) / maxf(pts.size() - 1, 1)))
	b.add_tube(points, radii, color, sides)


static func _dot(g: LevelMeshKit.Builder, pos: Vector3, size: float, color: Color) -> void:
	g.add_sphere(Transform3D(Basis.from_scale(Vector3.ONE * size), pos), color, 6)


# --- Dungeon interior sheet ----------------------------------------------------

## Iron-banded barrel with a violet rune on the front. 0.9 m.
static func _barrel(b: LevelMeshKit.Builder, g: LevelMeshKit.Builder) -> void:
	b.add_cylinder(0.34, 0.29, 0.45, _t(0, 0.225, 0), BARREL_WOOD, 14)
	b.add_cylinder(0.29, 0.34, 0.45, _t(0, 0.675, 0), BARREL_WOOD.lightened(0.05), 14)
	for band in [[0.31, 0.09], [0.355, 0.45], [0.31, 0.81]]:
		b.add_cylinder(band[0], band[0], 0.06, _t(0, band[1], 0), IRON, 14)
	b.add_cylinder(0.27, 0.27, 0.03, _t(0, 0.9, 0), BARREL_WOOD.darkened(0.25), 14)
	g.add_box(Vector3(0.12, 0.16, 0.02), _t(0, 0.6, 0.335), VIOLET)


## Archive bookshelf: frame, four shelves of books, a cyan candle and glowing orbs. 2.4 m.
static func _bookshelf(b: LevelMeshKit.Builder, g: LevelMeshKit.Builder) -> void:
	var wood := SHELF_WOOD
	b.add_box(Vector3(1.6, 2.4, 0.06), _t(0, 1.2, -0.22), wood.darkened(0.35))
	for side in [-1.0, 1.0]:
		b.add_box(Vector3(0.12, 2.4, 0.52), _t(side * 0.76, 1.2, 0), wood)
	b.add_box(Vector3(1.8, 0.14, 0.58), _t(0, 2.43, 0), wood.lightened(0.05))
	b.add_box(Vector3(1.72, 0.12, 0.56), _t(0, 0.06, 0), wood)
	var book_cols: Array[Color] = [DARK_TEAL.lightened(0.15), SLATE, Color("3b2f45"), Color("2f3a2e"), SLATE.darkened(0.3)]
	var shelf_y: Array[float] = [0.12, 0.68, 1.24, 1.8]
	for row in shelf_y.size():
		var y := shelf_y[row]
		if row > 0:
			b.add_box(Vector3(1.5, 0.05, 0.46), _t(0, y - 0.025, 0), wood)
		var x := -0.66
		var k := row * 3
		while x < 0.62:
			var w := 0.06 + float((k * 7) % 4) * 0.02
			var h := 0.32 + float((k * 5) % 3) * 0.06
			if row == 2 and x > 0.1:
				break
			b.add_box(Vector3(w, h, 0.3), _t(x + w * 0.5, y + h * 0.5, 0.02), book_cols[k % book_cols.size()])
			x += w + 0.015
			k += 1
	for orb in [Vector3(0.28, 1.32, 0.04), Vector3(0.42, 1.32, 0.06), Vector3(0.35, 1.43, 0.05)]:
		_dot(g, orb, 0.11, CYAN)
	b.add_cylinder(0.035, 0.035, 0.14, _t(0.3, 1.87, 0.05), Color("8a9a9a"), 6)
	_dot(g, Vector3(0.3, 2.0, 0.05), 0.07, CYAN)


## Arcane stone lectern with a glowing open book. 1.2 m.
static func _lectern(b: LevelMeshKit.Builder, g: LevelMeshKit.Builder) -> void:
	b.add_box(Vector3(0.76, 0.12, 0.62), _t(0, 0.06, 0), LECTERN_STONE)
	b.add_box(Vector3(0.6, 0.08, 0.5), _t(0, 0.16, 0), LECTERN_STONE.lightened(0.06))
	b.add_cylinder(0.15, 0.24, 0.82, _trs(Vector3(0, 0.6, 0), Vector3(0, 45, 0)), LECTERN_STONE, 4)
	b.add_box(Vector3(0.74, 0.09, 0.54), _trs(Vector3(0, 1.08, 0), Vector3(22, 0, 0)), LECTERN_STONE.lightened(0.04))
	g.add_box(Vector3(0.6, 0.035, 0.4), _trs(Vector3(0, 1.14, 0.0), Vector3(22, 0, 0)), CYAN.lerp(Color.WHITE, 0.35))


## Rune-sealed supply crate (the start room's two chests): banded lid and a lock. 0.86 m.
static func _crate(b: LevelMeshKit.Builder) -> void:
	b.add_box(Vector3(1.0, 0.52, 0.64), _t(0, 0.26, 0), CRATE_WOOD)
	b.add_box(Vector3(1.06, 0.28, 0.7), _t(0, 0.66, 0), CRATE_WOOD.lightened(0.06))
	for side in [-1.0, 1.0]:
		b.add_box(Vector3(0.1, 0.82, 0.73), _t(side * 0.33, 0.41, 0), IRON)
	b.add_box(Vector3(1.08, 0.06, 0.72), _t(0, 0.53, 0), IRON)
	b.add_box(Vector3(0.18, 0.22, 0.06), _t(0, 0.52, 0.37), IRON.darkened(0.3))


## Iron soul-lantern stand: splayed feet, a pole, three candle cups with cyan flames. 2.0 m.
static func _soul_lantern(b: LevelMeshKit.Builder, g: LevelMeshKit.Builder) -> void:
	for k in 4:
		b.add_box(Vector3(0.06, 0.06, 0.5), _trs(Vector3(0, 0.05, 0), Vector3(0, 45 + k * 90, 0)) * _t(0, 0, 0.22), IRON)
	b.add_cylinder(0.035, 0.055, 1.62, _t(0, 0.86, 0), IRON, 6)
	b.add_box(Vector3(0.72, 0.045, 0.045), _t(0, 1.56, 0), IRON)
	for x in [-0.34, 0.34]:
		b.add_cylinder(0.035, 0.035, 0.12, _t(x, 1.62, 0), IRON, 6)
		b.add_cylinder(0.07, 0.04, 0.07, _t(x, 1.7, 0), IRON, 8)
		g.add_sphere(Transform3D(Basis.from_scale(Vector3(0.09, 0.2, 0.09)), Vector3(x, 1.84, 0)), CYAN, 6)
	b.add_cylinder(0.075, 0.045, 0.08, _t(0, 1.73, 0), IRON, 8)
	g.add_sphere(Transform3D(Basis.from_scale(Vector3(0.11, 0.26, 0.11)), Vector3(0, 1.9, 0)), CYAN, 6)


# --- Foliage and exterior sheet -------------------------------------------------

## Twisted abyssal tree: dark bark, cyan veins, spreading roots. 5 m.
static func _abyssal_tree(b: LevelMeshKit.Builder, g: LevelMeshKit.Builder) -> void:
	var trunk := [Vector3(0, 0, 0), Vector3(0.15, 1.0, 0.05), Vector3(-0.1, 2.0, -0.05), Vector3(0.2, 3.0, 0.0), Vector3(0.05, 3.9, -0.1)]
	_tube(b, trunk, 0.42, 0.14, BARK, 8)
	var branches := [
		[Vector3(0.1, 2.6, 0), Vector3(0.9, 3.4, 0.2), Vector3(1.6, 4.4, 0.1), Vector3(1.9, 5.0, 0.3)],
		[Vector3(0.0, 2.9, 0), Vector3(-0.8, 3.7, -0.2), Vector3(-1.5, 4.5, 0.1), Vector3(-1.7, 4.9, 0.2)],
		[Vector3(0.1, 3.4, 0), Vector3(0.4, 4.2, -0.7), Vector3(0.7, 4.9, -1.1)],
		[Vector3(0.05, 3.6, 0), Vector3(-0.3, 4.4, 0.6), Vector3(-0.2, 5.0, 1.0)],
	]
	for br in branches:
		_tube(b, br, 0.13, 0.03, BARK, 5)
	for k in 6:
		var dir := LevelMeshKit.direction(k * 60.0 + 15.0)
		_tube(b, [Vector3(0, 0.35, 0), dir * 0.7 + Vector3(0, 0.12, 0), dir * 1.5 + Vector3(0, 0.0, 0), dir * 1.9 + Vector3(0, -0.05, 0)], 0.2, 0.04, BARK.darkened(0.2), 5)
	var vein := [Vector3(0.02, 0.2, 0.4), Vector3(0.17, 1.0, 0.33), Vector3(-0.08, 2.0, 0.26), Vector3(0.2, 2.9, 0.18)]
	_tube(g, vein, 0.05, 0.02, CYAN, 5)
	_tube(g, [Vector3(0.12, 2.7, 0.1), Vector3(0.9, 3.45, 0.3), Vector3(1.5, 4.3, 0.2)], 0.03, 0.012, CYAN, 4)


## Thorny shadow bush: tangled black thorn stems with violet leaves. 1.0 m.
static func _shadow_bush(b: LevelMeshKit.Builder, g: LevelMeshKit.Builder) -> void:
	for k in 9:
		var dir := LevelMeshKit.direction(k * 40.0)
		var lean := 0.35 + float(k % 3) * 0.12
		var pts := [Vector3(0, 0, 0), dir * lean * 0.6 + Vector3(0, 0.45, 0), dir * lean + Vector3(0, 0.85, 0), dir * (lean + 0.25) + Vector3(0, 1.0 - float(k % 2) * 0.15, 0)]
		_tube(b, pts, 0.05, 0.012, THORN, 5)
		_dot(g, pts[2] + dir * 0.05, 0.07, VIOLET)
		_dot(g, pts[1] - dir * 0.08 + Vector3(0, 0.1, 0), 0.05, VIOLET)
	b.add_sphere(Transform3D(Basis.from_scale(Vector3(1.0, 0.5, 1.0)), Vector3(0, 0.15, 0)), THORN.darkened(0.2), 8, true)


## Glowing rune-moss shrub: low moss mounds dotted with cyan glow. 0.5 m.
static func _rune_moss(b: LevelMeshKit.Builder, g: LevelMeshKit.Builder) -> void:
	var mounds := [[Vector3(0, 0, 0), Vector3(0.9, 0.9, 0.8)], [Vector3(0.4, 0, 0.2), Vector3(0.6, 0.6, 0.6)], [Vector3(-0.38, 0, -0.1), Vector3(0.55, 0.55, 0.6)], [Vector3(0.1, 0, -0.35), Vector3(0.5, 0.45, 0.45)]]
	for m in mounds:
		b.add_sphere(Transform3D(Basis.from_scale(m[1]), m[0]), MOSS, 8, true)
	var dots := [Vector3(0.1, 0.42, 0.15), Vector3(-0.25, 0.3, 0.2), Vector3(0.45, 0.28, 0.3), Vector3(0.3, 0.38, -0.1), Vector3(-0.4, 0.22, -0.2), Vector3(0.0, 0.3, -0.35), Vector3(0.55, 0.12, 0.0), Vector3(-0.15, 0.4, -0.05)]
	for d in dots:
		_dot(g, d, 0.07, CYAN)


## Shattered vine archway: stacked stone posts, a round arch and creeping vines.
## 3.6 m tall, 3.0 m wide, opening about 1.8 m.
static func _vine_archway(b: LevelMeshKit.Builder) -> void:
	for side in [-1.0, 1.0]:
		for k in 4:
			var jog := 0.04 * float((k + int(side + 1.0)) % 3) - 0.04
			b.add_box(Vector3(0.6 - 0.04 * (k % 2), 0.64, 0.7), _t(side * 1.2 + jog, 0.32 + k * 0.66, 0), ARCH_STONE.darkened(0.05 * (k % 2)))
	for k in 7:
		var a := deg_to_rad(180.0 - k * 30.0)
		var p := Vector3(cos(a) * 1.2, 2.66 + sin(a) * 0.9, 0)
		b.add_box(Vector3(0.62, 0.48, 0.72), _trs(p, Vector3(0, 0, rad_to_deg(a) - 90.0)), ARCH_STONE.lightened(0.04 * (k % 2)))
	b.add_box(Vector3(0.55, 0.45, 0.6), _trs(Vector3(-0.7, 0.22, 0.75), Vector3(8, 25, 14)), ARCH_STONE.darkened(0.1))
	_tube(b, [Vector3(-1.5, 0.0, 0.3), Vector3(-0.95, 0.8, 0.4), Vector3(-1.45, 1.6, 0.4), Vector3(-0.95, 2.4, 0.4), Vector3(-0.6, 3.2, 0.4), Vector3(0.2, 3.6, 0.4)], 0.07, 0.03, VINE, 5)
	_tube(b, [Vector3(1.5, 0.0, 0.3), Vector3(1.0, 0.9, 0.4), Vector3(1.45, 1.9, 0.4), Vector3(1.05, 2.8, 0.4)], 0.07, 0.03, VINE, 5)
	for m in [Vector3(-0.6, 3.45, 0), Vector3(0.5, 3.5, 0.1), Vector3(-1.2, 2.95, 0.1)]:
		b.add_sphere(Transform3D(Basis.from_scale(Vector3(0.5, 0.22, 0.5)), m), MOSS.darkened(0.2), 6, true)


## Runic waystone obelisk: plinth, tapering stone, cyan runes on the front, vines. 2.65 m.
static func _waystone(b: LevelMeshKit.Builder, g: LevelMeshKit.Builder) -> void:
	b.add_box(Vector3(1.0, 0.25, 1.0), _t(0, 0.125, 0), WAYSTONE.darkened(0.2))
	b.add_cylinder(0.33, 0.5, 2.0, _trs(Vector3(0, 1.25, 0), Vector3(0, 45, 0)), WAYSTONE, 4)
	b.add_cylinder(0.0, 0.33, 0.4, _trs(Vector3(0, 2.45, 0), Vector3(0, 45, 0)), WAYSTONE.lightened(0.05), 4)
	for x in [-0.1, 0.1]:
		g.add_box(Vector3(0.06, 1.1, 0.02), _trs(Vector3(x, 1.2, 0.31), Vector3(-3.7, 0, 0)), CYAN)
	for y in [0.85, 1.25, 1.6]:
		g.add_box(Vector3(0.2, 0.04, 0.02), _trs(Vector3(0, y, 0.305 - (y - 0.85) * 0.06), Vector3(-3.7, 0, 0)), CYAN)
	_tube(b, [Vector3(-0.55, 0.05, 0.3), Vector3(-0.3, 0.4, 0.42), Vector3(0.3, 0.6, 0.42), Vector3(0.45, 0.9, -0.1), Vector3(-0.2, 1.1, -0.4)], 0.05, 0.025, VINE, 5)


# --- Props turnaround sheet -----------------------------------------------------

## Abyssal stone pillar: base with cyan runes, square shaft, capital, vines.
## 4.5 m; the "broken" variant ends in a jagged top at `height`.
static func _stone_pillar(b: LevelMeshKit.Builder, g: LevelMeshKit.Builder, height: float, broken: bool) -> void:
	b.add_box(Vector3(1.1, 0.55, 1.1), _t(0, 0.275, 0), PILLAR_STONE.darkened(0.1))
	g.add_box(Vector3(0.5, 0.2, 0.02), _t(0, 0.3, 0.56), CYAN)
	var shaft_top := height - (0.45 if not broken else 0.0)
	var shaft_h := maxf(shaft_top - 0.55, 0.3)
	b.add_box(Vector3(0.8, shaft_h, 0.8), _t(0, 0.55 + shaft_h * 0.5, 0), PILLAR_STONE)
	if broken:
		b.add_box(Vector3(0.5, 0.4, 0.45), _trs(Vector3(0.12, shaft_top + 0.08, -0.1), Vector3(12, 20, -18)), PILLAR_STONE.lightened(0.05))
		b.add_box(Vector3(0.35, 0.3, 0.4), _trs(Vector3(-0.2, shaft_top - 0.02, 0.15), Vector3(-10, 0, 22)), PILLAR_STONE)
	else:
		b.add_box(Vector3(1.04, 0.45, 1.04), _t(0, height - 0.225, 0), PILLAR_STONE.lightened(0.06))
	var vine := []
	var turns := shaft_h / 1.2
	for k in 9:
		var t := float(k) / 8.0
		var a := t * turns * TAU
		vine.append(Vector3(sin(a) * 0.47, 0.5 + t * shaft_h * 0.9, cos(a) * 0.47))
	_tube(b, vine, 0.06, 0.03, VINE, 5)


## Jagged iron-bound door in a stone arch frame. 3.6 m tall, 2.8 m wide.
static func _iron_door(b: LevelMeshKit.Builder) -> void:
	for side in [-1.0, 1.0]:
		b.add_box(Vector3(0.5, 2.7, 0.7), _t(side * 1.15, 1.35, 0), DOOR_FRAME)
	for k in 7:
		var a := deg_to_rad(180.0 - k * 30.0)
		var p := Vector3(cos(a) * 1.15, 2.7 + sin(a) * 0.65, 0)
		b.add_box(Vector3(0.55, 0.42, 0.72), _trs(p, Vector3(0, 0, rad_to_deg(a) - 90.0)), DOOR_FRAME.lightened(0.04 * (k % 2)))
	b.add_box(Vector3(1.82, 2.72, 0.16), _t(0, 1.36, 0.02), DOOR_WOOD)
	b.add_box(Vector3(1.4, 0.36, 0.16), _t(0, 2.88, 0.02), DOOR_WOOD)
	b.add_box(Vector3(0.8, 0.2, 0.16), _t(0, 3.1, 0.02), DOOR_WOOD)
	for y in [0.45, 1.4, 2.35]:
		b.add_box(Vector3(1.76, 0.12, 0.05), _t(0, y, 0.12), IRON)
	b.add_box(Vector3(0.14, 0.14, 0.06), _t(0.55, 1.3, 0.14), IRON.lightened(0.2))


## Glowing cyan brazier: iron bowl on a banded stand. 1.05 m; the flame is attach_fx.
static func _brazier(b: LevelMeshKit.Builder) -> void:
	b.add_cylinder(0.44, 0.52, 0.14, _t(0, 0.07, 0), BRAZIER_IRON, 8)
	b.add_cylinder(0.3, 0.36, 0.5, _t(0, 0.39, 0), BRAZIER_IRON.darkened(0.15), 8)
	b.add_cylinder(0.5, 0.36, 0.36, _t(0, 0.82, 0), BRAZIER_IRON, 8)
	b.add_cylinder(0.54, 0.54, 0.07, _t(0, 1.0, 0), BRAZIER_IRON.lightened(0.1), 8)
	for k in 4:
		b.add_box(Vector3(0.09, 0.8, 0.09), _trs(Vector3(0, 0.62, 0), Vector3(0, 45 + k * 90, 0)) * _t(0, 0, 0.43), IRON)


## Horned dragon statue crouched on a plinth, folded wings. 2.6 m.
static func _dragon_statue(b: LevelMeshKit.Builder, g: LevelMeshKit.Builder) -> void:
	var s := STATUE_STONE
	b.add_box(Vector3(1.4, 0.8, 1.2), _t(0, 0.4, 0), s.darkened(0.15))
	b.add_box(Vector3(1.5, 0.1, 1.3), _t(0, 0.85, 0), s.darkened(0.05))
	g.add_box(Vector3(0.36, 0.14, 0.02), _t(0, 0.45, 0.61), CYAN)
	b.add_sphere(_trs(Vector3(0, 1.35, -0.08), Vector3(-15, 0, 0), Vector3(0.72, 0.85, 0.78)), s, 10)
	for side in [-1.0, 1.0]:
		b.add_sphere(_trs(Vector3(side * 0.34, 1.12, -0.2), Vector3.ZERO, Vector3(0.36, 0.5, 0.6)), s.darkened(0.05), 8)
		b.add_box(Vector3(0.16, 0.5, 0.16), _t(side * 0.24, 1.14, 0.32), s)
		b.add_box(Vector3(0.07, 1.0, 0.85), _trs(Vector3(side * 0.48, 2.0, -0.32), Vector3(-12, 0, side * -22)), s.lightened(0.05))
		_tube(b, [Vector3(side * 0.1, 2.12, 0.2), Vector3(side * 0.2, 2.38, 0.05), Vector3(side * 0.22, 2.6, -0.15)], 0.05, 0.015, s.lightened(0.15), 5)
	b.add_sphere(_trs(Vector3(0, 1.96, 0.24), Vector3.ZERO, Vector3(0.34, 0.34, 0.4)), s, 8)
	b.add_box(Vector3(0.2, 0.16, 0.3), _t(0, 1.9, 0.48), s)
	_tube(b, [Vector3(0, 0.95, -0.45), Vector3(0.4, 0.92, -0.55), Vector3(0.6, 0.92, -0.2), Vector3(0.55, 0.92, 0.2)], 0.12, 0.03, s.darkened(0.05), 6)


## Cracked rubble cluster: broken blocks and an arch piece, roots, cyan glints. 0.8 m.
static func _rubble(b: LevelMeshKit.Builder, g: LevelMeshKit.Builder) -> void:
	var rocks := [[Vector3(-0.5, 0.15, 0.2), Vector3(0.7, 0.45, 0.6)], [Vector3(0.45, 0.12, -0.1), Vector3(0.6, 0.4, 0.55)], [Vector3(0.0, 0.1, 0.55), Vector3(0.45, 0.3, 0.4)], [Vector3(0.2, 0.1, -0.6), Vector3(0.5, 0.35, 0.45)]]
	for i in rocks.size():
		b.add_rock(Transform3D(Basis.from_scale(rocks[i][1]), rocks[i][0]), RUBBLE_STONE.lightened(0.05 * (i % 2)), i + 3)
	b.add_box(Vector3(1.1, 0.32, 0.4), _trs(Vector3(0.05, 0.32, 0.0), Vector3(10, 35, 28)), RUBBLE_STONE.lightened(0.08))
	b.add_box(Vector3(0.4, 0.8, 0.35), _trs(Vector3(-0.35, 0.38, -0.35), Vector3(0, 15, -18)), RUBBLE_STONE)
	for k in 3:
		var dir := LevelMeshKit.direction(40.0 + k * 120.0)
		_tube(b, [Vector3(0, 0.2, 0), dir * 0.6 + Vector3(0, 0.1, 0), dir * 1.1 + Vector3(0, 0.02, 0)], 0.06, 0.02, VINE, 4)
	for d in [Vector3(0.3, 0.25, 0.4), Vector3(-0.2, 0.3, -0.5), Vector3(0.6, 0.15, 0.15)]:
		_dot(g, d, 0.06, CYAN)
