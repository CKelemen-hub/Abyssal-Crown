class_name VortexDome
extends Node3D
## A lingering dome of spinning wind over a swirl on the floor, with lightning
## forking inside it. Purely visual: the pull and damage stay in gameplay.
## VortexDome.spawn(parent, center, radius, duration, colour, core, lightning)

const SHADER := preload("res://core/feel/shaders/wind_streak.gdshader")
const SWIRL_SHADER := preload("res://core/feel/shaders/floor_swirl.gdshader")
const CRACKS_SHADER := preload("res://core/feel/shaders/floor_cracks.gdshader")
const VORTEX_FLIPBOOK_PATH := "res://assets/vfx/flipbooks/storm_vortex_4x4.png"
const ACCRETION_MODEL_PATH := "res://assets/models/vfx/black_hole_feeding.glb"
const GROW_TIME := 0.18
const FADE_TIME := 0.3

var _radius := 3.0
var _duration := 2.0
var _age := 0.0
var _color := Color.CYAN
var _core := Color.WHITE
var _lightning := Color(0.0, 0.0, 0.0, 0.0)
var _materials: Array[ShaderMaterial] = []
var _shells: Array[Node3D] = []
var _accretion_root: Node3D
var _accretion_mats: Array[StandardMaterial3D] = []
var _orbiters: Node3D
var _light: OmniLight3D
var _arc_timer := 0.0
var _burst_done := false


## center: floor point. radius: the vortex reach in metres. lightning: fork
## colour (alpha 0 = none).
static func spawn(parent: Node, center: Vector3, radius: float, duration: float, color: Color, core: Color,
		lightning: Color = Color(0.0, 0.0, 0.0, 0.0)) -> VortexDome:
	var fx := VortexDome.new()
	fx._radius = radius
	fx._duration = maxf(duration, GROW_TIME + FADE_TIME)
	fx._color = color
	fx._core = core
	fx._lightning = lightning
	parent.add_child(fx)
	fx.global_position = center + Vector3.UP * FxKit.FLOOR_LIFT
	for i in 2:
		var shell := Node3D.new()
		fx.add_child(shell)
		var mat := FxKit.shader_material(SHADER, {
			"color": color,
			"core_color": core,
			"energy": 0.68 - i * 0.16,
			"core_energy": 1.45,
			"slant": 0.8 + i * 0.6,
			"rows": 4.0 + i,
			"streak_length": 2.5,
			"scroll": 0.9 + i * 0.7,
			"fade_low": 0.05,
			"fade_high": 0.5,
			"fresnel": 0.45,
			"gaps": 0.58,
			"seed": randf() * 10.0,
		})
		var r := radius * (1.0 - i * 0.3)
		FxKit.mesh_node(shell, FxKit.dome(r, r * (0.55 + i * 0.15), 32, 8), mat)
		fx._materials.append(mat)
		fx._shells.append(shell)
	var swirl := FxKit.shader_material(SWIRL_SHADER, {"color": color, "core_color": core, "energy": 0.9, "arms": 6.0, "seed": randf()})
	FxKit.mesh_node(fx, FxKit.floor_quad(radius * 2.1), swirl)
	fx._materials.append(swirl)
	# Electrified ground cracks beneath the vortex (from storm_rmb.mp4).
	var cracks := FxKit.shader_material(CRACKS_SHADER, {
		"color": color,
		"hot_color": core,
		"energy": 2.0,
		"shape": 1.0,
		"cells": Vector2(5.0, 5.0),
		"width": 0.06,
		"flicker": 1.0,
		"reveal": 1.0,
		"fade": 1.0,
		"seed": randf() * 10.0,
	})
	var crack_node := FxKit.mesh_node(fx, FxKit.floor_quad(radius * 2.05), cracks)
	crack_node.position.y = 0.02
	fx._materials.append(cracks)
	if ResourceLoader.exists(VORTEX_FLIPBOOK_PATH):
		FlipbookBurst.spawn_floor(parent, center, load(VORTEX_FLIPBOOK_PATH), radius * 2.1, fx._duration, color.lerp(Color.WHITE, 0.3), 1.05, true)
	# Rotating accretion-disk core inside the vortex.
	if ResourceLoader.exists(ACCRETION_MODEL_PATH):
		var bh_scene: PackedScene = load(ACCRETION_MODEL_PATH)
		if bh_scene != null:
			var bh_inst := bh_scene.instantiate()
			if bh_inst is Node3D:
				var bh_node := bh_inst as Node3D
				var aabb := _merged_aabb(bh_node)
				var max_dim := maxf(aabb.size.x, maxf(aabb.size.y, aabb.size.z))
				if max_dim > 0.001:
					var norm := (radius * 0.9 * 2.0) / max_dim
					bh_node.position = -aabb.get_center() * norm
					bh_node.scale = Vector3.ONE * norm
				var tint := color.lerp(core, 0.3)
				_style_accretion(bh_node, tint, fx._accretion_mats)
				fx._accretion_root = Node3D.new()
				fx._accretion_root.position = Vector3(0.0, 0.15, 0.0)
				fx._accretion_root.add_child(bh_node)
				fx.add_child(fx._accretion_root)
	# Two orbiting lightning-serpent wind ribbons circling inside the dome.
	fx._orbiters = Node3D.new()
	fx.add_child(fx._orbiters)
	for strand in 2:
		var pts := PackedVector3Array()
		var sides := PackedVector3Array()
		var segs := 24
		for k in segs + 1:
			var t := float(k) / segs
			var a := t * PI * 1.15 + PI * strand
			var r := radius * lerpf(0.55, 0.85, sin(t * PI))
			var y := lerpf(0.25, radius * 0.48, t) + sin(t * PI * 2.0) * 0.18
			pts.append(Vector3(cos(a) * r, y, sin(a) * r))
			sides.append(Vector3.UP)
		var omat := FxKit.shader_material(SHADER, {
			"color": color,
			"core_color": core,
			"energy": 2.6,
			"core_energy": 3.0,
			"taper": 1.0,
			"rows": 2.0,
			"streak_length": 2.0,
			"scroll": 5.0,
			"gaps": 0.25,
			"fade": 1.0,
			"seed": randf() * 10.0,
		})
		FxKit.mesh_node(fx._orbiters, FxKit.ribbon(pts, sides, 0.34), omat)
		fx._materials.append(omat)
		# Glowing spirit-head flare at the leading tip of each orbiting lightning serpent.
		var head_quad := QuadMesh.new()
		head_quad.size = Vector2(0.55, 0.55)
		var hmat := StandardMaterial3D.new()
		hmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		hmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		hmat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		hmat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		hmat.albedo_texture = FxKit.soft_dot()
		hmat.albedo_color = FxKit.hdr(core.lerp(color, 0.25), 2.4)
		hmat.disable_fog = true
		var hnode := FxKit.mesh_node(fx._orbiters, head_quad, hmat)
		hnode.position = pts[pts.size() - 1]
	fx._light = OmniLight3D.new()
	fx._light.light_color = color
	fx._light.light_energy = 1.5
	fx._light.omni_range = radius + 2.0
	fx._light.shadow_enabled = false
	fx._light.position.y = 1.2
	fx.add_child(fx._light)
	var s := FxKit.Burst.new()
	s.amount = 20
	s.lifetime = fx._duration
	s.explosiveness = 0.2
	s.color = FxKit.hdr(core, 2.0)
	s.end_color = Color(color.r, color.g, color.b, 0.0)
	s.size = 0.07
	s.shape = 1
	s.radius = radius * 0.8
	s.direction = Vector3.UP
	s.spread = 15.0
	s.speed_min = 0.4
	s.speed_max = 1.2
	s.orbit = 0.5
	s.radial_accel = -1.5
	s.gravity = Vector3.ZERO
	s.damping = 0.3
	FxKit.burst(parent, fx.global_position + Vector3.UP * 0.2, s)
	return fx


func _process(delta: float) -> void:
	_age += delta
	_shells[0].rotation.y -= delta * 3.5
	_shells[1].rotation.y -= delta * 6.0
	if _orbiters:
		_orbiters.rotation.y -= delta * 7.5
	if _accretion_root:
		_accretion_root.rotation.y -= delta * 4.2
	var grow := ease(clampf(_age / GROW_TIME, 0.0, 1.0), 0.3)
	var fade := 1.0 - clampf((_age - (_duration - FADE_TIME)) / FADE_TIME, 0.0, 1.0)
	scale = Vector3(lerpf(0.3, 1.0, grow), lerpf(0.2, 1.0, grow), lerpf(0.3, 1.0, grow))
	for mat in _materials:
		mat.set_shader_parameter("fade", fade * grow)
	for amat in _accretion_mats:
		amat.albedo_color.a = 0.62 * fade * grow
	_light.light_energy = lerpf(_light.light_energy, 1.2 * fade, 0.2)
	if _lightning.a > 0.0 and fade > 0.3:
		_arc_timer -= delta
		if _arc_timer <= 0.0:
			_arc_timer = randf_range(0.07, 0.14)
			_fork()
	# Finale cyan shockwave burst as the vortex collapses (from storm_rmb.mp4).
	if not _burst_done and _age >= _duration - FADE_TIME:
		_burst_done = true
		BurstEffect.ring(get_parent(), global_position, _radius * 1.15, _core, 0.3)
		BurstEffect.ball(get_parent(), global_position + Vector3.UP * 0.6, _radius * 0.45, _color, 0.2)
		FxKit.flash_light(get_parent(), global_position + Vector3.UP * 1.0, _core, 3.2, _radius + 3.0, 0.25)
	if _age >= _duration:
		queue_free()


func _fork() -> void:
	var c := global_position
	var a := randf() * TAU
	var b := a + randf_range(1.0, 2.5)
	var r := _radius * randf_range(0.5, 0.95)
	var from := c + Vector3(cos(a) * r * 0.3, _radius * randf_range(0.3, 0.5), sin(a) * r * 0.3)
	var to := c + Vector3(cos(b) * r, randf_range(0.1, 0.5), sin(b) * r)
	LightningArc.spawn(get_parent(), from, to, _lightning, 0.1, 0.05, 0.3)
	_light.light_energy = 3.0


static func _merged_aabb(root: Node3D) -> AABB:
	var result := AABB()
	var has_bounds := false
	var stack: Array = [[root, Transform3D.IDENTITY]]
	while not stack.is_empty():
		var item: Array = stack.pop_back()
		var node: Node = item[0]
		var xform: Transform3D = item[1]
		if node is MeshInstance3D:
			var mi := node as MeshInstance3D
			if mi.mesh != null:
				var box: AABB = xform * mi.mesh.get_aabb()
				if not has_bounds:
					result = box
					has_bounds = true
				else:
					result = result.merge(box)
		for child in node.get_children():
			var child_xform := xform
			if child is Node3D:
				child_xform = xform * (child as Node3D).transform
			stack.append([child, child_xform])
	return result


static func _style_accretion(node: Node, tint: Color, out_mats: Array[StandardMaterial3D]) -> void:
	if node is MeshInstance3D:
		var mi := node as MeshInstance3D
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
		if mi.mesh != null and mi.mesh.get_surface_count() > 0:
			for s in mi.mesh.get_surface_count():
				var mat := _make_accretion_mat(mi.get_active_material(s), tint)
				mi.set_surface_override_material(s, mat)
				out_mats.append(mat)
		else:
			var mat := _make_accretion_mat(mi.material_override, tint)
			mi.material_override = mat
			out_mats.append(mat)
	for child in node.get_children():
		_style_accretion(child, tint, out_mats)


static func _make_accretion_mat(src: Material, tint: Color) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	if src is BaseMaterial3D:
		var bsrc := src as BaseMaterial3D
		if bsrc.albedo_texture != null:
			mat.albedo_texture = bsrc.albedo_texture
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	mat.disable_fog = true
	mat.albedo_color = Color(tint.r * 1.15, tint.g * 1.15, tint.b * 1.15, 0.62)
	return mat
