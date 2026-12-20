class_name DimensionalRift
extends Node3D
## Spatial Dimensional Rift (from art/reference/vfx/shadow_r_rift.mp4):
## a jagged deep-violet-black tear in space with two branching side fissures,
## neon violet-magenta glowing lips, a bright white-violet singularity core
## with anime lens-flare streak, crackling electric veins, dark flying debris
## shards, and glowing floor cracks. Holds for `duration` (default 3.0 s), then
## snaps shut with a final spark collapse. Purely visual.

const FRACTURE_SHADER := preload("res://core/feel/shaders/fracture.gdshader")
const CRACKS_SHADER := preload("res://core/feel/shaders/floor_cracks.gdshader")
const RIFT_FLIPBOOK_PATH := "res://assets/vfx/flipbooks/shadow_rift_4x4.png"
const OPEN_TIME := 0.14
const CLOSE_TIME := 0.28

var _duration := 3.0
var _age := 0.0
var _length := 3.4
var _violet := Color(0.68, 0.22, 1.0)
var _hot := Color(0.95, 0.72, 1.0)
var _materials: Array[ShaderMaterial] = []
var _core_flare: Node3D
var _light: OmniLight3D
var _arc_timer := 0.0
var _collapse_done := false


## Spawns a jagged spatial rift hovering at chest height, oriented across `facing`.
static func spawn(parent: Node, origin: Vector3, facing: Vector3, length: float = 3.4,
		duration: float = 3.0, violet: Color = Color(0.68, 0.22, 1.0),
		hot: Color = Color(0.95, 0.72, 1.0), void_col: Color = Color(0.06, 0.015, 0.14, 0.98)) -> DimensionalRift:
	var fx := DimensionalRift.new()
	fx._duration = maxf(duration, OPEN_TIME + CLOSE_TIME + 0.1)
	fx._length = maxf(length, 1.4)
	fx._violet = violet
	fx._hot = hot
	parent.add_child(fx)
	fx.global_position = origin
	fx.rotation.y = FxKit.yaw(facing)
	fx._build(void_col)
	return fx


func _build(void_col: Color) -> void:
	var parent := get_parent()
	var center := Vector3(0.0, 1.15, 0.0)
	# Pitch slightly toward the top-down camera so the jagged void interior reads boldly.
	var ribbon_side := Vector3(0.0, 0.62, 0.78).normalized()

	# 1. Main jagged horizontal-diagonal spatial tear across X.
	_add_fissure(center + Vector3(-_length * 0.56, -0.18, 0.0), center + Vector3(_length * 0.56, 0.22, 0.0),
		ribbon_side, 1.25, 0.34, 0.22, 2.2, void_col)

	# 2. Two branching side fissures (matching shadow_r_rift.mp4's forked crack!).
	_add_fissure(center + Vector3(-_length * 0.14, 0.02, 0.0), center + Vector3(_length * 0.38, 0.62, -0.14),
		ribbon_side, 0.64, 0.26, 0.20, 2.0, void_col)
	_add_fissure(center + Vector3(-_length * 0.08, -0.04, 0.0), center + Vector3(-_length * 0.46, -0.54, 0.16),
		ribbon_side, 0.58, 0.26, 0.20, 2.0, void_col)

	# 3. Crisp pinpoint white-violet singularity star + thin anime lens-flare streak (no bloom blowout).
	_core_flare = Node3D.new()
	_core_flare.position = center
	add_child(_core_flare)
	_add_flare_quad(_core_flare, Vector2(0.38, 0.38), Color(1.0, 0.92, 1.0), 1.65)
	_add_flare_quad(_core_flare, Vector2(_length * 0.68, 0.06), _hot, 1.4)
	_add_flare_quad(_core_flare, Vector2(0.06, 0.65), _violet.lerp(Color.WHITE, 0.4), 1.25)

	# 4. Glowing violet floor cracks grounding the rift in the arena.
	var cmat := FxKit.shader_material(CRACKS_SHADER, {
		"color": _violet,
		"hot_color": _hot,
		"energy": 2.2,
		"shape": 1.0,
		"cells": Vector2(5.0, 5.0),
		"width": 0.065,
		"flicker": 1.0,
		"reveal": 0.0,
		"fade": 1.0,
		"seed": randf() * 10.0,
	})
	var cnode := FxKit.mesh_node(self, FxKit.floor_quad(_length * 1.15), cmat)
	cnode.position.y = FxKit.FLOOR_LIFT
	_materials.append(cmat)

	# 5. Initial radial eruption: MP4-extracted spatial crack flipbook + sparks + obsidian shards.
	var world_center := to_global(center)
	if ResourceLoader.exists(RIFT_FLIPBOOK_PATH):
		FlipbookBurst.spawn_billboard(parent, world_center, load(RIFT_FLIPBOOK_PATH), _length * 1.15,
			minf(_duration * 0.85, 2.2), _violet.lerp(Color.WHITE, 0.45), 1.35, false)
	var sparks := FxKit.Burst.new()
	sparks.amount = 28
	sparks.lifetime = 0.55
	sparks.color = FxKit.hdr(_hot, 3.2)
	sparks.end_color = Color(_violet.r, _violet.g, _violet.b, 0.0)
	sparks.size = 0.085
	sparks.speed_min = 3.5
	sparks.speed_max = 9.5
	sparks.damping = 3.8
	sparks.gravity = Vector3.ZERO
	FxKit.burst(parent, world_center, sparks)

	var shards := FxKit.Burst.new()
	shards.amount = 14
	shards.lifetime = minf(_duration * 0.75, 1.8)
	shards.additive = false
	shards.color = Color(0.10, 0.05, 0.18, 0.95)
	shards.end_color = Color(0.10, 0.05, 0.18, 0.0)
	shards.size = 0.16
	shards.mesh = FxKit.shard_mesh()
	shards.speed_min = 1.6
	shards.speed_max = 4.2
	shards.damping = 2.6
	shards.gravity = Vector3(0.0, -1.2, 0.0)
	shards.spin = 12.0
	FxKit.burst(parent, world_center, shards)

	# Opening snap lightning bolts.
	for i in 4:
		_spawn_rift_arc()

	_light = OmniLight3D.new()
	_light.light_color = _violet
	_light.light_energy = 4.2
	_light.omni_range = _length + 3.0
	_light.shadow_enabled = false
	_light.position = center
	add_child(_light)


func _add_fissure(a: Vector3, b: Vector3, side: Vector3, width: float, slit: float,
		lip: float, energy: float, void_col: Color) -> void:
	var pts := PackedVector3Array()
	var sides := PackedVector3Array()
	var segs := 14
	var perp := Vector3(0.0, 1.0, 0.0)
	for i in segs + 1:
		var t := float(i) / segs
		var jag := 0.0 if (i == 0 or i == segs) else randf_range(-0.14, 0.14)
		pts.append(a.lerp(b, t) + perp * jag)
		sides.append(side)
	var mat := FxKit.shader_material(FRACTURE_SHADER, {
		"slit_color": void_col,
		"lip_color": _hot,
		"glow_color": _violet,
		"energy": energy,
		"slit": slit,
		"lip": lip,
		"reveal": 0.0,
		"fade": 1.0,
		"flash": 0.85,
	})
	FxKit.mesh_node(self, FxKit.ribbon(pts, sides, width), mat)
	_materials.append(mat)


func _add_flare_quad(holder: Node3D, quad_size: Vector2, col: Color, energy: float) -> void:
	var q := QuadMesh.new()
	q.size = quad_size
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	mat.albedo_texture = FxKit.soft_dot()
	mat.albedo_color = FxKit.hdr(col, energy)
	mat.disable_fog = true
	FxKit.mesh_node(holder, q, mat)


func _spawn_rift_arc() -> void:
	var parent := get_parent()
	if parent == null:
		return
	var x0 := randf_range(-_length * 0.48, _length * 0.1)
	var x1 := clampf(x0 + randf_range(_length * 0.25, _length * 0.55), -_length * 0.5, _length * 0.5)
	var a := to_global(Vector3(x0, 1.15 + randf_range(-0.22, 0.22), randf_range(-0.15, 0.15)))
	var b := to_global(Vector3(x1, 1.15 + randf_range(-0.22, 0.22), randf_range(-0.15, 0.15)))
	LightningArc.spawn(parent, a, b, _hot, 0.14, 0.055, 0.24)


func _process(delta: float) -> void:
	_age += delta
	var rev := ease(clampf(_age / OPEN_TIME, 0.0, 1.0), 0.35)
	var fade := 1.0 - clampf((_age - (_duration - CLOSE_TIME)) / CLOSE_TIME, 0.0, 1.0)
	var pulse := 0.88 + 0.18 * sin(_age * 14.0)
	var opening_flash := maxf(0.0, 1.0 - _age / 0.24) * 1.4

	if _core_flare:
		_core_flare.scale = Vector3.ONE * (rev * fade * pulse)
	if _light:
		_light.light_energy = (2.8 * pulse + opening_flash * 2.0) * fade * rev

	for mat in _materials:
		if mat.shader == FRACTURE_SHADER:
			mat.set_shader_parameter("reveal", rev)
			mat.set_shader_parameter("fade", fade)
			mat.set_shader_parameter("flash", opening_flash)
		else:
			mat.set_shader_parameter("reveal", rev)
			mat.set_shader_parameter("fade", fade)

	if fade > 0.35:
		_arc_timer -= delta
		if _arc_timer <= 0.0:
			_arc_timer = randf_range(0.09, 0.18)
			_spawn_rift_arc()

	if not _collapse_done and _age >= _duration - CLOSE_TIME:
		_collapse_done = true
		var world_center := to_global(Vector3(0.0, 1.15, 0.0))
		BurstEffect.ball(get_parent(), world_center, 0.55, _hot, 0.18)
		BurstEffect.ring(get_parent(), global_position, _length * 0.65, _violet, 0.24)

	if _age >= _duration:
		queue_free()
