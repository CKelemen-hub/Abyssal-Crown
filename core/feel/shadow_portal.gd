class_name ShadowPortal
extends Node3D
## Effect 4 (Shadow Soldiers): dagger-into-stone ground slam with glowing
## violet-teal cracks and shockwave, plus glowing purple rune summoning portals
## that erupt with dark rising flame/mist pillars and glowing teal shadow wisps.
## Purely visual: summon AI stays in gameplay.

const CRACKS_SHADER := preload("res://core/feel/shaders/floor_cracks.gdshader")
const CIRCLE_SHADER := preload("res://core/feel/shaders/rune_circle.gdshader")
const FLAME_SHADER := preload("res://core/feel/shaders/flame_column.gdshader")
const BLACK_HOLE_MODEL_PATH := "res://assets/models/vfx/black_hole.glb"
const GROW_TIME := 0.25
const FADE_TIME := 0.45

var _duration := 1.4
var _age := 0.0
var _circle_mat: ShaderMaterial
var _flame_mats: Array[ShaderMaterial] = []
var _cracks_mat: ShaderMaterial
var _singularity_root: Node3D
var _singularity_mats: Array[StandardMaterial3D] = []
var _light: OmniLight3D


## Dagger-slam ground impact: radial violet-teal ground cracks, lightning burst,
## and rising stone/ember chips.
static func slam(parent: Node, center: Vector3, edge: Color, glow: Color, duration: float = 0.85) -> ShadowPortal:
	var fx := ShadowPortal.new()
	fx._duration = maxf(duration, 0.35)
	parent.add_child(fx)
	fx.global_position = center + Vector3.UP * FxKit.FLOOR_LIFT
	fx._cracks_mat = FxKit.shader_material(CRACKS_SHADER, {
		"color": glow,
		"hot_color": edge.lerp(Color.WHITE, 0.55),
		"energy": 3.0,
		"shape": 1.0,
		"cells": Vector2(6.0, 6.0),
		"width": 0.07,
		"flicker": 1.0,
		"reveal": 0.0,
		"fade": 1.0,
		"seed": randf() * 10.0,
	})
	FxKit.mesh_node(fx, FxKit.floor_quad(3.2), fx._cracks_mat)
	BurstEffect.ring(parent, center, 2.0, glow, 0.28)
	BurstEffect.ball(parent, center + Vector3.UP * 0.35, 0.85, edge.lerp(Color.WHITE, 0.3), 0.18)
	for i in 4:
		var a := TAU * i / 4.0 + randf_range(-0.35, 0.35)
		var out := center + Vector3(cos(a) * 1.45, randf_range(0.15, 0.9), sin(a) * 1.45)
		LightningArc.spawn(parent, center + Vector3.UP * 0.25, out, glow.lerp(Color.WHITE, 0.3), 0.16, 0.06, 0.22)
	var chips := FxKit.Burst.new()
	chips.amount = 14
	chips.lifetime = 0.5
	chips.additive = false
	chips.color = Color(0.12, 0.1, 0.16, 0.95)
	chips.end_color = Color(0.12, 0.1, 0.16, 0.0)
	chips.size = 0.12
	chips.mesh = FxKit.shard_mesh()
	chips.direction = Vector3.UP
	chips.spread = 55.0
	chips.speed_min = 3.0
	chips.speed_max = 6.5
	chips.gravity = Vector3(0.0, -11.0, 0.0)
	chips.spin = 16.0
	FxKit.burst(parent, center + Vector3.UP * 0.15, chips)
	fx._light = FxKit.flash_light(parent, center + Vector3.UP * 0.8, glow, 3.6, 5.0, fx._duration * 0.75)
	return fx


## Glowing purple rune summoning portal on the floor with rising dark-violet
## flame/mist pillars and teal-eyed shadow wisps.
static func spawn(parent: Node, position: Vector3, radius: float, edge: Color, glow: Color,
		ink: Color = Color(0.04, 0.03, 0.08, 0.92), duration: float = 1.6) -> ShadowPortal:
	var fx := ShadowPortal.new()
	fx._duration = maxf(duration, GROW_TIME + FADE_TIME)
	parent.add_child(fx)
	fx.global_position = position + Vector3.UP * FxKit.FLOOR_LIFT

	fx._circle_mat = FxKit.shader_material(CIRCLE_SHADER, {
		"main_color": glow,
		"hot_color": edge.lerp(Color.WHITE, 0.5),
		"fill_color": Color(ink.r, ink.g, ink.b, 0.72),
		"extent": 1.2,
		"expand": 0.0,
		"fade": 1.0,
		"seed": randf() * 10.0,
	})
	FxKit.mesh_node(fx, FxKit.floor_quad(radius * 2.4), fx._circle_mat)

	# Flat rotating void singularity core at the portal base.
	if ResourceLoader.exists(BLACK_HOLE_MODEL_PATH):
		var bh_scene: PackedScene = load(BLACK_HOLE_MODEL_PATH)
		if bh_scene != null:
			var bh_inst := bh_scene.instantiate()
			if bh_inst is Node3D:
				var bh_node := bh_inst as Node3D
				var aabb := _merged_aabb(bh_node)
				var max_xz := maxf(aabb.size.x, aabb.size.z)
				if max_xz > 0.001:
					var norm := (radius * 1.15 * 2.0) / max_xz
					var flat_y := norm * 0.08
					var center := aabb.get_center()
					bh_node.position = Vector3(-center.x * norm, -center.y * flat_y, -center.z * norm)
					bh_node.scale = Vector3(norm, flat_y, norm)
				var tint := edge.lerp(glow, 0.5)
				_style_singularity(bh_node, tint, fx._singularity_mats)
				fx._singularity_root = Node3D.new()
				fx._singularity_root.position = Vector3(0.0, 0.04, 0.0)
				fx._singularity_root.scale = Vector3.ONE * 0.01
				fx._singularity_root.add_child(bh_node)
				fx.add_child(fx._singularity_root)

	# Outer dark-violet mist column + inner teal-edged shadow flame pillar.
	for i in 2:
		var fmat := FxKit.shader_material(FLAME_SHADER, {
			"ink_color": ink,
			"edge_color": glow if i == 0 else edge,
			"edge_energy": 2.0 + i * 0.35,
			"core_color": Color(glow.r, glow.g, glow.b, 0.25),
			"rise_speed": 1.5 + i * 0.7,
			"noise_scale": 3.0 + i * 1.2,
			"dissolve": 0.0,
			"seed": randf() * 10.0,
		})
		var r := radius * (0.78 - i * 0.24)
		var h := 2.4 + i * 0.7
		FxKit.mesh_node(fx, FxKit.funnel(r, r * 0.65, h, 24, 6, 0.8), fmat)
		fx._flame_mats.append(fmat)

	# Expanding teal-violet summoning ring when the portal opens.
	BurstEffect.ring(parent, position, radius * 1.35, glow.lerp(edge, 0.45), 0.3)

	# Rising black-violet shadow smoke (clears early so emerging summons stay readable: VX-B3).
	var smoke := FxKit.Burst.new()
	smoke.amount = 16
	smoke.lifetime = fx._duration * 0.55
	smoke.explosiveness = 0.45
	smoke.additive = false
	smoke.color = Color(0.08, 0.03, 0.14, 0.78)
	smoke.end_color = Color(0.08, 0.03, 0.14, 0.0)
	smoke.size = 0.68
	smoke.size_end = 1.25
	smoke.shape = 1
	smoke.radius = radius * 0.62
	smoke.direction = Vector3.UP
	smoke.spread = 24.0
	smoke.speed_min = 1.1
	smoke.speed_max = 2.6
	smoke.gravity = Vector3.ZERO
	smoke.damping = 0.6
	FxKit.burst(parent, position + Vector3.UP * 0.2, smoke)

	# Rising glowing teal/violet spirit embers.
	var wisps := FxKit.Burst.new()
	wisps.amount = 18
	wisps.lifetime = fx._duration * 0.68
	wisps.explosiveness = 0.4
	wisps.color = FxKit.hdr(edge, 3.0)
	wisps.end_color = Color(glow.r, glow.g, glow.b, 0.0)
	wisps.size = 0.09
	wisps.shape = 1
	wisps.radius = radius * 0.75
	wisps.direction = Vector3.UP
	wisps.spread = 26.0
	wisps.speed_min = 1.4
	wisps.speed_max = 3.2
	wisps.gravity = Vector3(0.0, 0.4, 0.0)
	FxKit.burst(parent, position + Vector3.UP * 0.15, wisps)

	fx._light = FxKit.flash_light(parent, position + Vector3.UP * 1.1, glow, 3.0, radius + 3.0, fx._duration * 0.85)
	return fx


func _process(delta: float) -> void:
	_age += delta
	var grow := ease(clampf(_age / GROW_TIME, 0.0, 1.0), 0.35)
	var fade := 1.0 - clampf((_age - (_duration - FADE_TIME)) / FADE_TIME, 0.0, 1.0)
	# Dissolve vertical flame column earlier than the floor rune circle so rising
	# Shadow Soldiers/Wolves are clearly visible before they attack (VX-B3).
	var col_clear_start := _duration * 0.32
	var col_clear_dur := maxf(_duration * 0.28, 0.22)
	var col_fade := 1.0 - clampf((_age - col_clear_start) / col_clear_dur, 0.0, 1.0)
	if _cracks_mat:
		_cracks_mat.set_shader_parameter("reveal", ease(clampf(_age / 0.12, 0.0, 1.0), 0.3))
		_cracks_mat.set_shader_parameter("fade", fade)
	if _circle_mat:
		_circle_mat.set_shader_parameter("expand", grow)
		_circle_mat.set_shader_parameter("fade", fade)
		_circle_mat.set_shader_parameter("spin", _age * 0.65)
	for fmat in _flame_mats:
		fmat.set_shader_parameter("dissolve", clampf(1.0 - col_fade * grow, 0.0, 1.0))
	if _singularity_root:
		_singularity_root.rotation.y += delta * 1.85
		var s := maxf(grow * lerpf(0.25, 1.0, fade), 0.001)
		_singularity_root.scale = Vector3.ONE * s
		for smat in _singularity_mats:
			smat.albedo_color.a = 0.72 * grow * fade
	if _age >= _duration:
		queue_free()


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


static func _style_singularity(node: Node, tint: Color, out_mats: Array[StandardMaterial3D]) -> void:
	if node is MeshInstance3D:
		var mi := node as MeshInstance3D
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
		if mi.mesh != null and mi.mesh.get_surface_count() > 0:
			for s in mi.mesh.get_surface_count():
				var mat := _make_singularity_mat(mi.get_active_material(s), tint)
				mi.set_surface_override_material(s, mat)
				out_mats.append(mat)
		else:
			var mat := _make_singularity_mat(mi.material_override, tint)
			mi.material_override = mat
			out_mats.append(mat)
	for child in node.get_children():
		_style_singularity(child, tint, out_mats)


static func _make_singularity_mat(src: Material, tint: Color) -> StandardMaterial3D:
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
	mat.albedo_color = Color(tint.r * 1.35, tint.g * 1.35, tint.b * 1.35, 0.72)
	return mat
