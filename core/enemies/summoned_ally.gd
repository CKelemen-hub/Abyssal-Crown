class_name SummonedAlly
extends Enemy
## A timed ally raised by SummonEffect. Runs on the Enemy brain (chase, windup,
## attack through an AbilityCaster) but fights for its summoner: it goes for the
## nearest living body on `hostile_mask`, and follows the summoner when nothing is
## in range. It has no collision layer, so nothing can hit it and it never blocks
## the player; it only bumps into walls and enemies.
##
## Drawn as a dark silhouette with a rim light and glowing eyes. With a model
## (copied from a fallen enemy) the eyes sit on its `socket_eye_L` / `socket_eye_R`
## bones, else in front of its head bone, else at head height. Rises out of the
## floor, fights for `lifetime` seconds, then sinks away (dismiss()). Also leaves
## when its summoner dies or is gone.

## Emitted once as it starts to leave (time up, summoner dead, or dismiss()).
signal expired(ally: SummonedAlly)

const RISE_DELAY := 0.12
const RISE_TIME := 0.55
const LEAVE_DELAY := 0.15
const LEAVE_TIME := 0.6
const RETARGET_INTERVAL := 0.2
const EYE_SIZE := 0.045
const SHADOW_SOLDIER_SHADER := preload("res://core/feel/shaders/shadow_soldier.gdshader")

var data: SummonData
var look: BodyLook
var summoner: Node3D
var hostile_mask: int = PhysicsLayers.ENEMY
## Extra damage against marked targets (the summoner's).
var bonus_vs_marked: float = 0.0
var lifetime: float = 10.0
## Game visual hook and id for the portal as it leaves (see SummonEffect).
var vfx: Callable
var vfx_id: StringName = &""
var portal_radius: float = 1.0

var _life_left := 0.0
var _rise_left := 0.0
var _leaving := false
var _retarget_left := 0.0
var _eye_spots := PackedVector3Array()
## Four-legged grey-box: the parts that bob while it trots.
var _trot_root: Node3D
var _trot := 0.0


static func create(p_data: SummonData, p_look: BodyLook, p_summoner: Node3D, p_hostile_mask: int, p_lifetime: float) -> SummonedAlly:
	var ally := SummonedAlly.new()
	ally.data = p_data
	ally.look = p_look if p_look else p_data.make_look()
	ally.summoner = p_summoner
	ally.hostile_mask = p_hostile_mask
	ally.lifetime = p_lifetime
	ally.archetype = _archetype_for(p_data, ally.look)
	ally.tier = EnemyArchetype.TIER_NORMAL
	ally.name = "Summon"
	return ally


## Seconds left before it leaves.
func time_left() -> float:
	return maxf(_life_left, 0.0)


## True once it has started to leave.
func is_leaving() -> bool:
	return _leaving


## Sinks back into a portal and frees itself. Safe to call more than once.
func dismiss() -> void:
	if _leaving:
		return
	_leaving = true
	state = State.DEAD
	velocity = Vector3.ZERO
	target = null
	_hide_telegraph()
	_show_portal(0.4 + LEAVE_DELAY + LEAVE_TIME)
	if _squash_tween:
		_squash_tween.kill()
	var tween := create_tween()
	tween.tween_interval(LEAVE_DELAY)
	tween.tween_property(_visual, "position:y", _sunk_height(), LEAVE_TIME).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	tween.tween_callback(queue_free)
	expired.emit(self)


static func _archetype_for(d: SummonData, l: BodyLook) -> EnemyArchetype:
	var a := EnemyArchetype.new()
	a.id = &"summon"
	a.display_name = d.display_name
	a.max_health = d.max_health
	a.move_speed = d.move_speed
	a.aggro_range = d.search_radius
	a.preferred_range = d.attack_reach
	a.attack_cooldown = d.attack_cooldown
	a.basic_attack = d.make_attack()
	a.model_scene = l.model_scene
	a.model_yaw_degrees = l.model_yaw_degrees
	a.body_radius = l.radius
	a.body_height = l.height
	a.body_color = d.ink_color
	a.rim_color = d.rim_color
	return a


func _ready() -> void:
	shows_telegraph = false
	super._ready()
	display_name = data.display_name
	collision_layer = 0
	collision_mask = PhysicsLayers.WORLD | PhysicsLayers.ENEMY
	caster.target_mask = hostile_mask
	caster.bonus_vs_marked = bonus_vs_marked
	_life_left = lifetime
	_rise_left = RISE_DELAY + RISE_TIME
	_cooldown_left = 0.0
	_dress_as_shade()
	_visual.rotation.y = atan2(-facing.x, -facing.z)
	_visual.position.y = _sunk_height()
	var tween := create_tween()
	tween.tween_interval(RISE_DELAY)
	tween.tween_property(_visual, "position:y", 0.0, RISE_TIME).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)


func _physics_process(delta: float) -> void:
	if _leaving or state == State.DEAD:
		return
	_life_left -= delta
	if _life_left <= 0.0 or not _summoner_alive():
		dismiss()
		return
	if _rise_left > 0.0:
		_rise_left -= delta
		return
	_retarget_left -= delta
	if _retarget_left <= 0.0:
		_retarget_left = RETARGET_INTERVAL
		_pick_target()
	super._physics_process(delta)
	_trot_bob(delta)


# --- Brain ---------------------------------------------------------------------

## The nearest living body on hostile_mask within reach. Keeps its target mid-swing.
func _pick_target() -> void:
	if state == State.WINDUP or state == State.RECOVER:
		return
	var best: Node3D = null
	var best_distance := INF
	var found := MeleeArc.query(get_world_3d(), global_position + Vector3.UP, Vector3.FORWARD, data.search_radius, 360.0, hostile_mask)
	for body in found:
		if body == self:
			continue
		var h := Health.of(body)
		if h == null or h.is_dead:
			continue
		var d := _flat_distance(body.global_position)
		if d < best_distance:
			best_distance = d
			best = body
	target = best


func _idle_velocity() -> Vector3:
	if summoner == null or not is_instance_valid(summoner):
		return Vector3.ZERO
	var to_summoner := summoner.global_position - global_position
	to_summoner.y = 0.0
	var d := to_summoner.length()
	if d <= data.follow_distance:
		return Vector3.ZERO
	facing = to_summoner / d
	return facing * data.move_speed * clampf((d - data.follow_distance) / 1.5, 0.35, 1.0)


func _is_walking() -> bool:
	return (state == State.CHASE or state == State.IDLE) and Vector2(velocity.x, velocity.z).length() > 0.4


func _fire_active_ability() -> void:
	super._fire_active_ability()
	_knockback = facing * Hits.slide_speed(data.lunge_distance)
	if _anim == null:
		_squash(Vector3(0.9, 1.08, 1.22))


func _summoner_alive() -> bool:
	if summoner == null or not is_instance_valid(summoner):
		return false
	var h := Health.of(summoner)
	return h == null or not h.is_dead


func _show_portal(duration: float) -> void:
	if vfx.is_valid() and not vfx_id.is_empty():
		vfx.call(vfx_id, {"stage": &"spawn", "center": global_position, "radius": portal_radius * 0.9, "duration": duration})
	else:
		BurstEffect.ring(get_parent(), global_position + Vector3.UP * 0.1, portal_radius, data.rim_color, 0.4)


func _sunk_height() -> float:
	return -(look.scaled_height() + 0.3)


func _trot_bob(delta: float) -> void:
	if _trot_root == null:
		return
	if _is_walking():
		_trot += delta * 15.0
		_trot_root.position.y = absf(sin(_trot)) * 0.06
	else:
		_trot_root.position.y = move_toward(_trot_root.position.y, 0.0, delta * 0.5)


# --- Body ----------------------------------------------------------------------

func _build_body(radius: float, height: float, color: Color, rim: Color, model_scene: PackedScene, model_yaw: float, body_scale: float) -> void:
	if model_scene == null and look.quadruped:
		_build_four_legged(look.scaled_height(), look.scaled_radius())
		return
	var s := look.model_scale
	super._build_body(radius * s, height * s, color, rim, model_scene, model_yaw, body_scale * s)
	if look.quadruped and (_anim == null or not _anim.has_animation("run")) and _visual.get_child_count() > 0:
		var child := _visual.get_child(0)
		if child is Node3D:
			_trot_root = child as Node3D


## PLACEHOLDER grey-box: a wolf-sized four-legged shape (body, head, four legs) until
## a design exists. `height` is the shoulder height.
func _build_four_legged(height: float, radius: float) -> void:
	var shape := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = radius
	capsule.height = maxf(height, radius * 2.0)
	shape.shape = capsule
	shape.position.y = capsule.height * 0.5
	add_child(shape)

	_visual = Node3D.new()
	_visual.name = "Visual"
	add_child(_visual)
	_trot_root = Node3D.new()
	_visual.add_child(_trot_root)

	var h := height
	var torso := CapsuleMesh.new()
	torso.radius = h * 0.28
	torso.height = h * 1.45
	_add_part(torso, Vector3(0.0, h * 0.68, 0.0), Vector3(PI * 0.5, 0.0, 0.0))
	var head := CapsuleMesh.new()
	head.radius = h * 0.16
	head.height = h * 0.6
	_add_part(head, Vector3(0.0, h * 0.9, -h * 0.82), Vector3(PI * 0.5, 0.0, 0.0))
	for x: float in [-1.0, 1.0]:
		for z: float in [-1.0, 1.0]:
			var leg := CylinderMesh.new()
			leg.top_radius = h * 0.075
			leg.bottom_radius = h * 0.06
			leg.height = h * 0.56
			_add_part(leg, Vector3(x * h * 0.17, h * 0.28, z * h * 0.48), Vector3.ZERO)
	_eye_spots = PackedVector3Array([Vector3(-h * 0.08, h * 0.97, -h * 0.98), Vector3(h * 0.08, h * 0.97, -h * 0.98)])


func _add_part(mesh: Mesh, pos: Vector3, rot: Vector3) -> void:
	var part := MeshInstance3D.new()
	part.mesh = mesh
	part.position = pos
	part.rotation = rot
	_trot_root.add_child(part)


## Every mesh becomes the universal black-body + purple anime flame & lightning silhouette,
## plus rising shadow-flame particles and glowing eyes. Works on any 3D mob model.
func _dress_as_shade() -> void:
	_material = ShaderMaterial.new()
	_material.shader = SHADOW_SOLDIER_SHADER
	_material.set_shader_parameter("ink_color", Color(0.02, 0.008, 0.045, 1.0))
	_material.set_shader_parameter("deep_purple", Color(0.24, 0.05, 0.56, 1.0))
	_material.set_shader_parameter("flame_purple", Color(0.64, 0.20, 1.0, 1.0))
	_material.set_shader_parameter("lavender_glow", Color(0.88, 0.68, 1.0, 1.0))
	_material.set_shader_parameter("lightning_hot", Color(1.0, 0.94, 1.0, 1.0))
	for mesh in _meshes_in(_visual):
		mesh.material_override = _material
	_add_shadow_flame_aura()
	_add_eyes()


func _add_shadow_flame_aura() -> void:
	var h := maxf(look.scaled_height(), 0.8)
	var r := maxf(look.scaled_radius(), 0.35)
	var aura := GPUParticles3D.new()
	aura.name = "ShadowFlameAura"
	aura.amount = 14
	aura.lifetime = 0.65
	aura.position = Vector3(0.0, h * 0.52, 0.0)
	aura.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var pmat := ParticleProcessMaterial.new()
	pmat.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pmat.emission_box_extents = Vector3(r * 0.75, h * 0.42, r * 0.75)
	pmat.direction = Vector3(0.0, 1.0, 0.0)
	pmat.spread = 22.0
	pmat.initial_velocity_min = 0.9
	pmat.initial_velocity_max = 2.0
	pmat.gravity = Vector3(0.0, 1.1, 0.0)
	pmat.scale_min = 0.12 * clampf(h / 1.8, 0.6, 1.6)
	pmat.scale_max = 0.24 * clampf(h / 1.8, 0.6, 1.6)
	var grad := Gradient.new()
	grad.offsets = PackedFloat32Array([0.0, 0.35, 0.75, 1.0])
	grad.colors = PackedColorArray([
		Color(0.74, 0.36, 1.0, 0.48),
		Color(0.48, 0.12, 0.88, 0.38),
		Color(0.14, 0.02, 0.32, 0.22),
		Color(0.02, 0.005, 0.05, 0.0),
	])
	var gtex := GradientTexture1D.new()
	gtex.gradient = grad
	pmat.color_ramp = gtex
	aura.process_material = pmat
	var quad := QuadMesh.new()
	quad.size = Vector2(0.45, 0.72)
	var smat := StandardMaterial3D.new()
	smat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	smat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	smat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	smat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	smat.vertex_color_use_as_albedo = true
	smat.albedo_texture = FxKit.soft_dot()
	quad.material = smat
	aura.draw_pass_1 = quad
	_visual.add_child(aura)

	var glow_light := OmniLight3D.new()
	glow_light.light_color = Color(0.68, 0.24, 1.0)
	glow_light.light_energy = 1.4
	glow_light.omni_range = maxf(h * 2.2, 3.2)
	glow_light.shadow_enabled = false
	glow_light.position = Vector3(0.0, h * 0.7, 0.0)
	_visual.add_child(glow_light)


func _add_eyes() -> void:
	var eye_mat := Glow.material(Color(0.95, 0.80, 1.0), 4.5)
	if not _eye_spots.is_empty():
		for spot in _eye_spots:
			_add_eye(_trot_root, spot, EYE_SIZE * look.model_scale, eye_mat)
		return
	var skeleton := _find_skeleton(_visual)
	if skeleton:
		var left := skeleton.find_bone("socket_eye_L")
		var right := skeleton.find_bone("socket_eye_R")
		if left >= 0 and right >= 0:
			for bone: int in [left, right]:
				_add_eye(_bone_anchor(skeleton, bone), Vector3.ZERO, EYE_SIZE, eye_mat)
			return
		var head := _find_head_bone(skeleton)
		if head >= 0:
			_add_eyes_on_head(skeleton, head, eye_mat)
			return
	# No eye or head bones: at head height, on the front of the head.
	var s := look.model_scale
	var y := look.height * 0.88 * s
	var front := -(look.radius * 0.62 * s + 0.02)
	for side: float in [-1.0, 1.0]:
		_add_eye(_visual, Vector3(side * 0.07 * s, y, front), EYE_SIZE * s, eye_mat)


## Two eyes a little above and in front of the head bone, following it as it moves.
func _add_eyes_on_head(skeleton: Skeleton3D, head: int, eye_mat: Material) -> void:
	var anchor := _bone_anchor(skeleton, head)
	var rest := skeleton.global_transform * skeleton.get_bone_global_rest(head)
	var s := look.model_scale
	var forward := -_visual.global_basis.z.normalized()
	var right := _visual.global_basis.x.normalized()
	for side: float in [-1.0, 1.0]:
		var eye := rest.origin + Vector3.UP * 0.1 * s + forward * 0.2 * s + right * side * 0.055 * s
		_add_eye(anchor, rest.affine_inverse() * eye, EYE_SIZE, eye_mat)


func _bone_anchor(skeleton: Skeleton3D, bone: int) -> BoneAttachment3D:
	var anchor := BoneAttachment3D.new()
	anchor.bone_name = skeleton.get_bone_name(bone)
	skeleton.add_child(anchor)
	return anchor


func _add_eye(parent: Node3D, pos: Vector3, size: float, mat: Material) -> void:
	var sphere := SphereMesh.new()
	sphere.radius = size
	sphere.height = size * 1.6
	sphere.radial_segments = 10
	sphere.rings = 5
	var eye := MeshInstance3D.new()
	eye.mesh = sphere
	eye.material_override = mat
	eye.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	eye.position = pos
	parent.add_child(eye)


static func _meshes_in(node: Node) -> Array[MeshInstance3D]:
	var found: Array[MeshInstance3D] = []
	if node is MeshInstance3D:
		found.append(node as MeshInstance3D)
	for child in node.get_children():
		found.append_array(_meshes_in(child))
	return found


static func _find_skeleton(node: Node) -> Skeleton3D:
	if node is Skeleton3D:
		return node as Skeleton3D
	for child in node.get_children():
		var found := _find_skeleton(child)
		if found:
			return found
	return null


static func _find_head_bone(skeleton: Skeleton3D) -> int:
	var exact := skeleton.find_bone("Head")
	if exact >= 0:
		return exact
	for i in skeleton.get_bone_count():
		if skeleton.get_bone_name(i).to_lower().contains("head"):
			return i
	return -1
