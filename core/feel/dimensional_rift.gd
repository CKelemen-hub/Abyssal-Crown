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
const NEBULA_TEX_PATH := "res://assets/vfx/textures/starry_nebula/starry_nebula_albedo.png"
const WORMHOLE_GLB_PATH := "res://assets/models/vfx/5th_dimension_wormhole_animated.glb"
const OPEN_TIME := 0.14
const CLOSE_TIME := 0.28
const SWALLOW_RADIUS := 0.85
const PULL_STRENGTH := 2.65
const SWALLOW_TIME := 0.26

static var _nebula_tex: Texture2D
static var _nebula_checked := false
static var _wormhole_scene: PackedScene
static var _wormhole_checked := false

var _duration := 3.0
var _age := 0.0
var _length := 3.4
var _elevation := 1.18
var _shape_variant := 1
var _violet := Color(0.68, 0.22, 1.0)
var _hot := Color(0.95, 0.72, 1.0)
var _materials: Array[ShaderMaterial] = []
var _wormhole_pivot: Node3D
var _wormhole_materials: Array[StandardMaterial3D] = []
var _core_flare: Node3D
var _light: OmniLight3D
var _arc_timer := 0.0
var _collapse_done := false
var _suction_enabled := true
var _suction_delay := 0.20
var _suction_radius := 2.4
var _swallowed: Dictionary = {}


static func _get_nebula_tex() -> Texture2D:
	if not _nebula_checked:
		_nebula_checked = true
		if ResourceLoader.exists(NEBULA_TEX_PATH):
			_nebula_tex = load(NEBULA_TEX_PATH) as Texture2D
	return _nebula_tex


static func _get_wormhole_scene() -> PackedScene:
	if not _wormhole_checked:
		_wormhole_checked = true
		if ResourceLoader.exists(WORMHOLE_GLB_PATH):
			_wormhole_scene = load(WORMHOLE_GLB_PATH) as PackedScene
	return _wormhole_scene


## Spawns a jagged spatial rift hovering at `elevation` m, oriented across `facing`.
## `shape_variant`: 0 = sleek needle tear, 1 = forked crack, 2 = shattered X-tear, -1 = random.
## Applies a gentler localized black-hole pull than VoidVortex; non-boss enemies directly under
## the crack (<= SWALLOW_RADIUS) get spiraled into the tear and disappear.
static func spawn(parent: Node, origin: Vector3, facing: Vector3, length: float = 3.8,
		duration: float = 3.0, violet: Color = Color(0.68, 0.22, 1.0),
		hot: Color = Color(0.95, 0.72, 1.0), void_col: Color = Color(0.025, 0.012, 0.075, 0.98),
		elevation: float = 1.18, shape_variant: int = -1, suction_enabled: bool = true,
		suction_delay: float = 0.20) -> DimensionalRift:
	var fx := DimensionalRift.new()
	fx._duration = maxf(duration, OPEN_TIME + CLOSE_TIME + 0.1)
	fx._length = clampf(length, 1.8, 6.8)
	fx._elevation = clampf(elevation, 0.35, 3.2)
	fx._shape_variant = shape_variant if shape_variant >= 0 else randi() % 3
	fx._violet = violet
	fx._hot = hot
	fx._suction_enabled = suction_enabled
	fx._suction_delay = maxf(suction_delay, 0.0)
	fx._suction_radius = clampf(fx._length * 0.65, 2.0, 3.2)
	parent.add_child(fx)
	fx.global_position = origin
	fx.rotation.y = FxKit.yaw(facing)
	fx.rotation.z = randf_range(-0.28, 0.28)
	fx.rotation.x = randf_range(-0.14, 0.14)
	fx._build(void_col)
	return fx


func _build(void_col: Color) -> void:
	var parent := get_parent()
	var center := Vector3(0.0, _elevation, 0.0)
	# Pitch toward the top-down camera so the wide starry nebula interior reads unmistakably.
	var ribbon_side := Vector3(0.0, 0.56, 0.83).normalized()

	# 1. Main jagged spatial tear (size and silhouette vary by _length and _shape_variant).
	var main_w := clampf(_length * 0.40, 0.95, 2.55)
	var diag_y := _length * 0.07 * (1.0 if randf() > 0.5 else -1.0)
	_add_fissure(center + Vector3(-_length * 0.52, -diag_y, 0.0), center + Vector3(_length * 0.52, diag_y, 0.0),
		ribbon_side, main_w, 0.48, 0.16, 2.6, void_col)

	# 2. Varied crack shapes: 0 = sleek single tear, 1 = forked branches, 2 = shattered X-crack.
	var branch_w := clampf(main_w * 0.52, 0.55, 1.25)
	if _shape_variant == 1:
		_add_fissure(center + Vector3(-_length * 0.12, 0.04, 0.0), center + Vector3(_length * 0.42, _length * 0.19, -0.16),
			ribbon_side, branch_w, 0.42, 0.16, 2.2, void_col)
		_add_fissure(center + Vector3(-_length * 0.08, -0.05, 0.0), center + Vector3(-_length * 0.46, -_length * 0.17, 0.18),
			ribbon_side, branch_w * 0.9, 0.42, 0.16, 2.2, void_col)
	elif _shape_variant == 2:
		_add_fissure(center + Vector3(-_length * 0.30, _length * 0.24, -0.06), center + Vector3(_length * 0.30, -_length * 0.24, 0.06),
			ribbon_side, main_w * 0.72, 0.45, 0.16, 2.4, void_col)

	# 3. Crisp pinpoint white-violet singularity star + thin anime lens-flare streak (kept tight so nebula stays clear).
	_core_flare = Node3D.new()
	_core_flare.position = center
	add_child(_core_flare)
	_add_flare_quad(_core_flare, Vector2(0.22, 0.22), Color(1.0, 0.94, 1.0), 1.1)
	_add_flare_quad(_core_flare, Vector2(_length * 0.65, 0.045), _hot, 1.15)
	_add_flare_quad(_core_flare, Vector2(0.045, clampf(_length * 0.14, 0.3, 0.55)), _violet.lerp(Color.WHITE, 0.4), 1.0)

	# 3b. Subtle 5th-dimension wormhole depth accent behind the tear (non-obstructive).
	_add_wormhole_mesh(center + Vector3(0.0, -0.06, -0.18))

	# 3c. Subtle black-hole inward-sucking shard particles so the rift visually pulls space inward.
	if _suction_enabled:
		var pull_parts := GPUParticles3D.new()
		pull_parts.name = "RiftSuctionShards"
		pull_parts.amount = 16
		pull_parts.lifetime = 0.85
		pull_parts.position = center
		pull_parts.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var pmat := ParticleProcessMaterial.new()
		pmat.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_RING
		pmat.emission_ring_axis = Vector3.UP
		pmat.emission_ring_radius = _suction_radius * 0.85
		pmat.emission_ring_inner_radius = _suction_radius * 0.35
		pmat.emission_ring_height = 0.65
		pmat.gravity = Vector3.ZERO
		pmat.radial_accel_min = -4.6
		pmat.radial_accel_max = -2.4
		pmat.orbit_velocity_min = 0.45
		pmat.orbit_velocity_max = 0.9
		pmat.scale_min = 0.04
		pmat.scale_max = 0.11
		pmat.color = _violet.lerp(_hot, 0.45)
		pull_parts.process_material = pmat
		var shard_m := PrismMesh.new()
		shard_m.size = Vector3(0.32, 0.65, 0.18)
		var smat := StandardMaterial3D.new()
		smat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		smat.albedo_color = _violet.lerp(_hot, 0.5) * 2.2
		shard_m.material = smat
		pull_parts.draw_pass_1 = shard_m
		add_child(pull_parts)

	# 4. 3D running violet ground lightning when the rift hovers low enough to arc to the floor.
	if _elevation <= 1.35:
		GroundLightning.spawn_disc(parent, global_position, clampf(_length * 0.42, 1.0, 2.4), minf(_duration, 2.2), _violet, true)

	# 5. Initial radial eruption: brief spatial crack snap + sparks + obsidian shards.
	var world_center := to_global(center)
	if ResourceLoader.exists(RIFT_FLIPBOOK_PATH):
		FlipbookBurst.spawn_billboard(parent, world_center, load(RIFT_FLIPBOOK_PATH), _length * 0.68,
			minf(_duration * 0.4, 0.75), _violet.lerp(Color.WHITE, 0.45), 0.72, false)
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
	var segs := 18
	var perp := Vector3(0.0, 1.0, 0.0)
	for i in segs + 1:
		var t := float(i) / segs
		var jag := 0.0 if (i == 0 or i == segs) else randf_range(-0.18, 0.18)
		pts.append(a.lerp(b, t) + perp * jag)
		sides.append(side)
	var span_len := maxf(a.distance_to(b), 0.5)
	var mat := FxKit.shader_material(FRACTURE_SHADER, {
		"slit_color": void_col,
		"lip_color": _hot,
		"glow_color": _violet,
		"violet_accent": Color(0.718, 0.333, 0.973, 1.0),
		"cyan_accent": Color(0.173, 0.988, 0.976, 1.0),
		"energy": energy,
		"slit": slit,
		"lip": lip,
		"aspect": clampf(span_len / maxf(width, 0.1), 1.5, 8.0),
		"reveal": 0.0,
		"fade": 1.0,
		"flash": 0.85,
	})
	var neb := _get_nebula_tex()
	if neb != null:
		mat.set_shader_parameter("nebula_tex", neb)
		mat.set_shader_parameter("use_nebula", 1.0)
	FxKit.mesh_node(self, FxKit.ribbon(pts, sides, width), mat)
	_materials.append(mat)


func _add_wormhole_mesh(center: Vector3) -> void:
	var scene := _get_wormhole_scene()
	if scene == null:
		return
	var inst := scene.instantiate() as Node3D
	if inst == null:
		return
	_wormhole_pivot = Node3D.new()
	_wormhole_pivot.position = center
	_wormhole_pivot.scale = Vector3.ONE * 0.001
	add_child(_wormhole_pivot)

	var norm_holder := Node3D.new()
	_wormhole_pivot.add_child(norm_holder)
	norm_holder.add_child(inst)

	var aabb := _compute_local_aabb(inst)
	var max_extent := maxf(aabb.size.x, maxf(aabb.size.y, aabb.size.z))
	if max_extent > 0.0001:
		var target_size := clampf(_length * 0.22, 0.55, 1.1)
		var norm_scale := target_size / max_extent
		norm_holder.scale = Vector3.ONE * norm_scale
		norm_holder.position = -aabb.get_center() * norm_scale

	_style_wormhole_tree(inst)


func _compute_local_aabb(root: Node3D) -> AABB:
	var combined := AABB()
	var has_aabb := false
	var stack: Array = [[root, Transform3D.IDENTITY]]
	while not stack.is_empty():
		var pair: Array = stack.pop_back()
		var node: Node = pair[0]
		var xform: Transform3D = pair[1]
		if node is MeshInstance3D:
			var mi := node as MeshInstance3D
			if mi.mesh != null:
				var mesh_aabb := xform * mi.mesh.get_aabb()
				if not has_aabb:
					combined = mesh_aabb
					has_aabb = true
				else:
					combined = combined.merge(mesh_aabb)
		for child in node.get_children():
			var child_xform := xform
			if child is Node3D:
				child_xform = xform * (child as Node3D).transform
			stack.append([child, child_xform])
	return combined


func _style_wormhole_tree(root: Node) -> void:
	var stack: Array[Node] = [root]
	while not stack.is_empty():
		var node: Node = stack.pop_back()
		if node is MeshInstance3D:
			var mi := node as MeshInstance3D
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			var surf_count := mi.mesh.get_surface_count() if mi.mesh != null else 0
			for s in surf_count:
				var src_mat := mi.get_active_material(s)
				var mat := StandardMaterial3D.new()
				if src_mat is StandardMaterial3D:
					var std := src_mat as StandardMaterial3D
					mat.albedo_texture = std.albedo_texture
					mat.uv1_scale = std.uv1_scale
					mat.uv1_offset = std.uv1_offset
				mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
				mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
				mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
				mat.cull_mode = BaseMaterial3D.CULL_DISABLED
				mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
				mat.disable_fog = true
				mat.emission_enabled = true
				mat.emission = _violet * 0.75
				mat.emission_energy_multiplier = 0.55
				mat.albedo_color = Color(_violet.r * 0.9, _violet.g * 0.9, _violet.b * 0.9, 0.22)
				mi.set_surface_override_material(s, mat)
				_wormhole_materials.append(mat)
		elif node is AnimationPlayer:
			var ap := node as AnimationPlayer
			var anims := ap.get_animation_list()
			if anims.size() > 0:
				var anim := ap.get_animation(anims[0])
				if anim != null:
					anim.loop_mode = Animation.LOOP_LINEAR
				ap.play(anims[0])
		for child in node.get_children():
			stack.append(child)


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
	if _wormhole_pivot:
		_wormhole_pivot.rotate_z(delta * 0.65)
		_wormhole_pivot.rotate_y(delta * 0.25)
		_wormhole_pivot.scale = Vector3.ONE * maxf(rev * fade, 0.001)
		var w_vis := rev * fade * (0.9 + 0.1 * pulse)
		var w_tint := _violet.lerp(_hot, clampf(opening_flash * 0.25, 0.0, 0.35))
		for wmat in _wormhole_materials:
			wmat.albedo_color = Color(w_tint.r * 0.9, w_tint.g * 0.9, w_tint.b * 0.9, 0.22 * w_vis)
			wmat.emission = w_tint * 0.75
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


func _physics_process(delta: float) -> void:
	if not _suction_enabled or _age < maxf(OPEN_TIME * 0.5, _suction_delay) or _age >= _duration - CLOSE_TIME:
		return
	var floor_center := Vector3(global_position.x, 0.0, global_position.z)
	var targets := MeleeArc.query(get_world_3d(), floor_center + Vector3.UP * 0.9, Vector3.FORWARD, _suction_radius, 360.0, PhysicsLayers.ENEMY)
	for t in targets:
		var enemy := t as Enemy
		if enemy == null or enemy is SummonedAlly or enemy.state == Enemy.State.DEAD:
			continue
		if _swallowed.has(enemy.get_instance_id()):
			continue
		var to_center := floor_center - Vector3(enemy.global_position.x, 0.0, enemy.global_position.z)
		var dist := to_center.length()
		var is_boss := enemy.boss != null or enemy.tier >= EnemyArchetype.TIER_BOSS
		# If the crack is directly on top of a non-boss enemy, suck them straight in and make them disappear!
		if not is_boss and dist <= SWALLOW_RADIUS:
			_swallow_enemy(enemy)
			continue
		# Otherwise apply a gentle black-hole tug (noticeably weaker than VoidVortex).
		if dist > 0.15:
			var falloff := clampf(1.0 - (dist / _suction_radius), 0.18, 1.0)
			var resist := 0.42 if is_boss else 1.0
			var step := to_center.normalized() * (PULL_STRENGTH * falloff * resist * delta)
			enemy.global_position += Vector3(step.x, 0.0, step.z)


func _swallow_enemy(enemy: Enemy) -> void:
	_swallowed[enemy.get_instance_id()] = true
	enemy.state = Enemy.State.DEAD
	enemy.collision_layer = 0
	enemy.collision_mask = 0
	enemy.velocity = Vector3.ZERO
	var rift_core := to_global(Vector3(0.0, _elevation, 0.0))
	var parent := get_parent()
	if parent:
		BurstEffect.ring(parent, Vector3(enemy.global_position.x, 0.12, enemy.global_position.z), 1.35, _violet, 0.28)
		TetherBeam.spawn(parent, rift_core, enemy, _violet, _hot, SWALLOW_TIME, 0.16, 0.85)
	var tw := enemy.create_tween().set_parallel(true)
	tw.tween_property(enemy, "global_position", rift_core, SWALLOW_TIME).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_property(enemy, "scale", Vector3(0.01, 0.01, 0.01), SWALLOW_TIME).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_property(enemy, "rotation:y", enemy.rotation.y + TAU * 1.5, SWALLOW_TIME)
	tw.chain().tween_callback(func() -> void:
		if not is_instance_valid(enemy):
			return
		enemy.visible = false
		if parent and is_instance_valid(parent):
			BurstEffect.ball(parent, rift_core, 0.45, _hot, 0.18)
		# Deal lethal void damage (fills_gauge = false) so wave counters, FallenLog & SoulEssence fire cleanly.
		var info := DamageInfo.new(99999.0, Vector3.ZERO, null)
		info.fills_gauge = false
		Hits.deal(enemy, info)
		if is_instance_valid(enemy):
			enemy.queue_free()
	)
