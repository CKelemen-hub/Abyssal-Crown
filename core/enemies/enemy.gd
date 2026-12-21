class_name Enemy
extends CharacterBody3D
## Reusable fighting enemy driven by either an EnemyArchetype + tier (T1 Normal,
## T2 Epic, T3 Mini-boss) or a BossData (final boss inheriting a map's archetypes).
## Chases its target, telegraphs attacks on the floor, fires abilities through
## AbilityCaster (target_mask = PhysicsLayers.PLAYER), reacts to hits, and dies.

signal died(enemy: Enemy)
signal attack_started(enemy: Enemy, ability: AbilityData)
## A boss wiped every ailment off itself (Ultimate Cleanse). For VFX and sound.
signal ultimate_cleanse_used(enemy: Enemy)

enum State { IDLE, CHASE, WINDUP, RECOVER, DEAD }

const GRAVITY := 30.0
const TELEGRAPH_COLOR := Color(0.95, 0.22, 0.22)
const HIT_VFX_PATH := "res://Vefects/Free Blood VFX/VFX/Particles/Once/VFX_Splat_01_Floor_Rot_Once.tscn"
const BOSS_DEATH_VFX_PATH := "res://Vefects/Zap VFX/VFX/Zap/Particles/VFX_Zap_02_Blue.tscn"

static var _hit_vfx_scene: PackedScene
static var _hit_vfx_checked := false
static var _boss_death_vfx_scene: PackedScene
static var _boss_death_vfx_checked := false

@export var archetype: EnemyArchetype
@export_range(1, 3) var tier: int = 1
@export var boss: BossData
@export var target: Node3D

var health: Health
var status: StatusEffects
var caster: AbilityCaster
var state: State = State.IDLE
var facing: Vector3 = Vector3.FORWARD
var display_name: String = "Enemy"
## How this enemy is drawn, so effects can copy it (a shade raised from it). Set in _ready.
var body_look: BodyLook
## Shows the red floor ring while winding up an attack. Allies turn it off.
var shows_telegraph: bool = true

var _move_speed := 4.0
var _aggro_range := 16.0
var _preferred_range := 2.4
var _attack_cooldown := 1.2
var _cooldown_left := 0.4
var _cleanse_left := 0.0
var _state_time := 0.0
var _active_slot := -1
var _active_ability: AbilityData
var _knockback := Vector3.ZERO
var _visual: Node3D
var _anim: AnimationPlayer
var _material: ShaderMaterial
var _model_meshes: Array[MeshInstance3D] = []
var _glb_flash_mat: StandardMaterial3D
var _rim_color := Color(0.35, 0.85, 0.78)
var _flash_tween: Tween
var _squash_tween: Tween
var _telegraph: Node3D
var _telegraph_fill: MeshInstance3D
var _hp_bar_root: Node3D
var _hp_bar_fill: MeshInstance3D
var _hp_bar_width := 1.15


static func from_archetype(p_archetype: EnemyArchetype, p_tier: int = 1, p_target: Node3D = null) -> Enemy:
	var e := Enemy.new()
	e.archetype = p_archetype
	e.tier = clampi(p_tier, 1, 3)
	e.target = p_target
	return e


static func from_boss(p_boss: BossData, p_target: Node3D = null) -> Enemy:
	var e := Enemy.new()
	e.boss = p_boss
	e.tier = EnemyArchetype.TIER_BOSS
	e.target = p_target
	return e


func _ready() -> void:
	collision_layer = PhysicsLayers.ENEMY
	collision_mask = PhysicsLayers.WORLD | PhysicsLayers.PLAYER | PhysicsLayers.ENEMY

	var max_hp := 50.0
	var abilities: Array[AbilityData] = []
	var body_radius := 0.42
	var body_height := 1.85
	var body_color := Color(0.24, 0.28, 0.32)
	var rim_color := Color(0.35, 0.85, 0.78)
	var body_scale := 1.0
	var model_scene: PackedScene = null
	var model_yaw := 180.0

	if boss != null:
		display_name = boss.display_name
		max_hp = boss.max_health
		_move_speed = boss.move_speed
		_aggro_range = boss.aggro_range
		_preferred_range = boss.preferred_range
		_attack_cooldown = boss.attack_cooldown
		abilities = boss.all_abilities()
		body_radius = boss.body_radius
		body_height = boss.body_height
		body_color = boss.body_color
		rim_color = boss.rim_color
		model_scene = boss.model_scene
		model_yaw = boss.model_yaw_degrees
	elif archetype != null:
		display_name = archetype.display_name
		max_hp = archetype.health_for_tier(tier)
		_move_speed = archetype.move_speed
		_aggro_range = archetype.aggro_range
		_preferred_range = archetype.preferred_range
		_attack_cooldown = archetype.attack_cooldown
		abilities = archetype.abilities_for_tier(tier)
		body_radius = archetype.body_radius
		body_height = archetype.body_height
		body_color = archetype.body_color
		rim_color = archetype.rim_color
		body_scale = archetype.scale_for_tier(tier)
		model_scene = archetype.model_scene
		model_yaw = archetype.model_yaw_degrees

	body_look = BodyLook.new()
	body_look.model_scene = model_scene
	body_look.model_yaw_degrees = model_yaw
	body_look.model_scale = body_scale
	body_look.height = body_height
	body_look.radius = body_radius

	health = Health.new()
	health.name = "Health"
	health.max_health = max_hp
	add_child(health)
	health.damaged.connect(_on_damaged)
	health.died.connect(_on_died)

	status = StatusEffects.new()
	status.name = "Status"
	# Ordinary enemies cannot shake off ailments; bosses take less and may carry a cleanse.
	status.ailments.cleansable = false
	if boss != null:
		status.ailments.buildup_scale = boss.ailment_buildup_scale
	add_child(status)

	caster = AbilityCaster.new()
	caster.name = "AbilityCaster"
	caster.abilities = abilities
	caster.health = health
	caster.target_mask = PhysicsLayers.PLAYER
	add_child(caster)

	_rim_color = rim_color
	_build_body(body_radius * body_scale, body_height * body_scale, body_color, rim_color, model_scene, model_yaw, body_scale)
	if boss == null:
		_build_hp_bar(body_height * body_scale + 0.42)


func _physics_process(delta: float) -> void:
	if state == State.DEAD:
		return
	_cleanse_left = maxf(_cleanse_left - delta, 0.0)
	_try_ultimate_cleanse()
	if status.is_frozen():
		_frozen_hold(delta)
		return
	# Chill slows everything the enemy does: walking, windups, recovery, cooldowns.
	var slow := status.ailment_speed_multiplier()
	if _anim != null:
		_anim.speed_scale = maxf(slow, 0.2)
	_state_time += delta * slow
	_cooldown_left = maxf(_cooldown_left - delta * slow, 0.0)
	_knockback = _knockback.move_toward(Vector3.ZERO, Hits.KNOCKBACK_DECEL * delta)

	match state:
		State.IDLE:
			_process_idle()
		State.CHASE:
			_process_chase(delta)
		State.WINDUP:
			_process_windup()
		State.RECOVER:
			_process_recover()

	if is_on_floor():
		velocity.y = 0.0
	else:
		velocity.y -= GRAVITY * delta
	move_and_slide()

	if _visual:
		var yaw := atan2(-facing.x, -facing.z)
		_visual.rotation.y = lerp_angle(_visual.rotation.y, yaw, 1.0 - exp(-14.0 * delta))
	_update_anim()


## Frozen: stuck in place (an attack in progress is lost), animation stopped, still falls.
func _frozen_hold(delta: float) -> void:
	if state == State.WINDUP or state == State.RECOVER:
		_hide_telegraph()
		state = State.CHASE
		_state_time = 0.0
	if _anim != null:
		_anim.speed_scale = 0.0
	_knockback = _knockback.move_toward(Vector3.ZERO, Hits.KNOCKBACK_DECEL * delta)
	velocity.x = 0.0
	velocity.z = 0.0
	if is_on_floor():
		velocity.y = 0.0
	else:
		velocity.y -= GRAVITY * delta
	move_and_slide()


## Bosses with an Ultimate Cleanse wipe every ailment (even a freeze) off themselves.
func _try_ultimate_cleanse() -> void:
	if boss == null or not boss.ultimate_cleanse or _cleanse_left > 0.0:
		return
	var ailments := status.ailments
	if not (ailments.is_frozen() or ailments.severity() >= boss.cleanse_severity):
		return
	status.ultimate_cleanse()
	for kind in Ailments.ALL:
		ailments.grant_immunity(kind, 3.0)
	_cleanse_left = boss.cleanse_cooldown
	ultimate_cleanse_used.emit(self)


func _has_living_target() -> bool:
	if target == null or not is_instance_valid(target):
		return false
	var h := Health.of(target)
	return h == null or not h.is_dead


func _process_idle() -> void:
	var drift := _idle_velocity()
	velocity.x = _knockback.x + drift.x
	velocity.z = _knockback.z + drift.z
	if not _has_living_target():
		return
	var dist := _flat_distance(target.global_position)
	if dist <= _aggro_range:
		state = State.CHASE
		_state_time = 0.0


func _process_chase(_delta: float) -> void:
	if not _has_living_target():
		state = State.IDLE
		return
	var to_target := target.global_position - global_position
	to_target.y = 0.0
	var dist := to_target.length()
	if dist > 0.05:
		facing = to_target / dist

	if dist <= _preferred_range and _cooldown_left <= 0.0:
		var slot := _pick_ready_slot()
		if slot >= 0:
			_begin_windup(slot)
			return

	var desired := Vector3.ZERO
	if dist > _preferred_range * 0.85:
		desired = facing * _move_speed * status.ailment_speed_multiplier()
	velocity.x = desired.x + _knockback.x
	velocity.z = desired.z + _knockback.z


func _pick_ready_slot() -> int:
	# Prefer higher-tier skills when ready so T2/T3/Boss showcase their full kit.
	for i in range(caster.abilities.size() - 1, -1, -1):
		if caster.is_ready(i):
			return i
	return -1


func _begin_windup(slot: int) -> void:
	_active_slot = slot
	_active_ability = caster.abilities[slot]
	state = State.WINDUP
	_state_time = 0.0
	velocity.x = _knockback.x
	velocity.z = _knockback.z
	if shows_telegraph:
		_show_telegraph(_preferred_range)
	attack_started.emit(self, _active_ability)


func _process_windup() -> void:
	velocity.x = _knockback.x
	velocity.z = _knockback.z
	if _has_living_target():
		var to_t := target.global_position - global_position
		to_t.y = 0.0
		if to_t.length() > 0.05:
			facing = to_t.normalized()
	var windup := maxf(_active_ability.cast_time, 0.25) if _active_ability else 0.35
	if _telegraph_fill and is_instance_valid(_telegraph_fill):
		var prog := clampf(_state_time / windup, 0.05, 1.0)
		_telegraph_fill.scale = Vector3(prog, 1.0, prog)
	if _state_time >= windup:
		_hide_telegraph()
		if _anim != null and _anim.has_animation("attack"):
			_anim.stop()
			_anim.play("attack", 0.06)
		_fire_active_ability()
		state = State.RECOVER
		_state_time = 0.0
		_cooldown_left = _attack_cooldown


func _fire_active_ability() -> void:
	if _active_slot < 0 or _active_ability == null:
		return
	var origin := global_position + Vector3.UP * 1.0
	caster.release(_active_slot, origin, facing, get_parent())


func _process_recover() -> void:
	velocity.x = _knockback.x
	velocity.z = _knockback.z
	var rec := maxf(_active_ability.recovery, 0.25) if _active_ability else 0.3
	if _state_time >= rec:
		_active_slot = -1
		_active_ability = null
		state = State.CHASE
		_state_time = 0.0


## Movement while idle (no target in range). Enemies stand still; allies override
## this to follow their summoner.
func _idle_velocity() -> Vector3:
	return Vector3.ZERO


## True while the run animation should play.
func _is_walking() -> bool:
	return state == State.CHASE and Vector2(velocity.x, velocity.z).length() > 0.4


func _flat_distance(point: Vector3) -> float:
	return Vector2(point.x - global_position.x, point.z - global_position.z).length()


func _on_damaged(info: DamageInfo) -> void:
	_knockback = info.knockback * (0.35 if boss != null else 1.0)
	var big := info.amount >= 20.0
	var color := Color(1.0, 0.85, 0.4) if big else Color.WHITE
	DamageNumber.spawn(get_parent(), global_position + Vector3.UP * 2.2, info.amount, color, big)
	var impact_y := body_look.scaled_height() * 0.52 if body_look else 1.0
	_spawn_one_shot_vfx(_get_hit_vfx(), global_position + Vector3.UP * impact_y, 0.32, 1.2)
	_update_hp_bar()
	_flash()
	_squash(Vector3(1.18, 0.84, 1.18))


func _on_died(_info: DamageInfo) -> void:
	state = State.DEAD
	_hide_telegraph()
	collision_layer = 0
	collision_mask = 0
	status.clear_mark()
	var parent := get_parent()
	if parent:
		var is_major := boss != null or tier >= EnemyArchetype.TIER_BOSS
		var ring_radius := 2.4 if boss != null else (1.8 if tier >= EnemyArchetype.TIER_BOSS else 1.25)
		var ring_color := Color(0.95, 0.25, 0.4) if boss != null else (Color(0.95, 0.72, 0.22) if tier >= EnemyArchetype.TIER_BOSS else _rim_color)
		BurstEffect.ring(parent, global_position + Vector3.UP * 0.1, ring_radius, ring_color, 0.45 if is_major else 0.35)
		if is_major:
			_spawn_one_shot_vfx(_get_boss_death_vfx(), global_position + Vector3.UP * 0.6, 0.4, 1.5)
		if not (self is SummonedAlly) and (boss != null or tier >= EnemyArchetype.TIER_EPIC):
			SoulEssence.spawn_from_enemy(parent, self)
	died.emit(self)
	if _squash_tween:
		_squash_tween.kill()
	_squash_tween = create_tween()
	_squash_tween.tween_property(_visual, "scale", Vector3(1.3, 0.05, 1.3), 0.18).set_ease(Tween.EASE_IN)
	_squash_tween.tween_callback(queue_free)


func _flash() -> void:
	if _material != null:
		if _flash_tween:
			_flash_tween.kill()
		_flash_tween = create_tween()
		_flash_tween.tween_method(func(e: float) -> void: _material.set_shader_parameter("emission_energy", e), 2.5, 0.0, 0.14)
		return
	if _model_meshes.is_empty():
		return
	if _glb_flash_mat == null:
		_glb_flash_mat = StandardMaterial3D.new()
		_glb_flash_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_glb_flash_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_glb_flash_mat.albedo_color = Color(1.0, 0.96, 0.9, 0.72)
		_glb_flash_mat.emission_enabled = true
		_glb_flash_mat.emission = Color(1.0, 0.96, 0.9)
		_glb_flash_mat.emission_energy_multiplier = 2.0
	if _flash_tween:
		_flash_tween.kill()
	_glb_flash_mat.albedo_color.a = 0.72
	for mi in _model_meshes:
		if is_instance_valid(mi):
			mi.material_overlay = _glb_flash_mat
	_flash_tween = create_tween()
	_flash_tween.tween_property(_glb_flash_mat, "albedo_color:a", 0.0, 0.14)
	_flash_tween.tween_callback(_clear_glb_flash)


func _clear_glb_flash() -> void:
	for mi in _model_meshes:
		if is_instance_valid(mi):
			mi.material_overlay = null


func _spawn_one_shot_vfx(scene: PackedScene, pos: Vector3, fx_scale: float, lifetime: float) -> void:
	if scene == null:
		return
	var parent := get_parent()
	if parent == null:
		return
	var inst := scene.instantiate()
	if not (inst is Node3D):
		inst.queue_free()
		return
	var fx := inst as Node3D
	parent.add_child(fx)
	fx.global_position = pos
	fx.scale = Vector3.ONE * fx_scale
	_restart_particles(fx)
	var tw := fx.create_tween()
	tw.tween_interval(lifetime)
	tw.tween_callback(fx.queue_free)


static func _get_hit_vfx() -> PackedScene:
	if not _hit_vfx_checked:
		_hit_vfx_checked = true
		if ResourceLoader.exists(HIT_VFX_PATH):
			_hit_vfx_scene = load(HIT_VFX_PATH) as PackedScene
	return _hit_vfx_scene


static func _get_boss_death_vfx() -> PackedScene:
	if not _boss_death_vfx_checked:
		_boss_death_vfx_checked = true
		if ResourceLoader.exists(BOSS_DEATH_VFX_PATH):
			_boss_death_vfx_scene = load(BOSS_DEATH_VFX_PATH) as PackedScene
	return _boss_death_vfx_scene


static func _restart_particles(node: Node) -> void:
	if node is GPUParticles3D:
		var p := node as GPUParticles3D
		p.restart()
		p.emitting = true
	for child in node.get_children():
		_restart_particles(child)


func _squash(amount: Vector3) -> void:
	if _squash_tween:
		_squash_tween.kill()
	_visual.scale = amount
	_squash_tween = create_tween()
	_squash_tween.tween_property(_visual, "scale", Vector3.ONE, 0.22).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)


func _show_telegraph(radius: float) -> void:
	_hide_telegraph()
	var r := maxf(radius, 0.9)
	_telegraph = Node3D.new()
	_telegraph.position.y = FxKit.FLOOR_LIFT + 0.02
	add_child(_telegraph)

	var torus := TorusMesh.new()
	torus.inner_radius = r * 0.9
	torus.outer_radius = r
	torus.rings = 32
	var rim := MeshInstance3D.new()
	rim.mesh = torus
	rim.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	rim.material_override = Glow.material(TELEGRAPH_COLOR, 2.4, 0.78)
	rim.scale = Vector3(1.0, 0.05, 1.0)
	_telegraph.add_child(rim)

	var disc := CylinderMesh.new()
	disc.top_radius = r * 0.94
	disc.bottom_radius = r * 0.94
	disc.height = 0.015
	disc.radial_segments = 28
	_telegraph_fill = MeshInstance3D.new()
	_telegraph_fill.mesh = disc
	_telegraph_fill.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_telegraph_fill.material_override = Glow.material(TELEGRAPH_COLOR, 1.4, 0.24)
	_telegraph_fill.scale = Vector3(0.05, 1.0, 0.05)
	_telegraph.add_child(_telegraph_fill)


func _hide_telegraph() -> void:
	if _telegraph and is_instance_valid(_telegraph):
		_telegraph.queue_free()
	_telegraph = null
	_telegraph_fill = null


func _update_anim() -> void:
	if _anim == null:
		return
	if state == State.RECOVER and _anim.is_playing() and _anim.current_animation == "attack":
		return
	var want := "run" if _is_walking() else "idle"
	if _anim.has_animation(want) and _anim.current_animation != want:
		_anim.play(want, 0.14)


func _build_hp_bar(height: float) -> void:
	_hp_bar_root = Node3D.new()
	_hp_bar_root.position.y = height
	_hp_bar_root.visible = false
	add_child(_hp_bar_root)

	var bg := QuadMesh.new()
	bg.size = Vector2(_hp_bar_width + 0.08, 0.16)
	var bg_mat := StandardMaterial3D.new()
	bg_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	bg_mat.albedo_color = Color(0.04, 0.05, 0.08, 0.85)
	bg_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	bg_mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	bg_mat.disable_fog = true
	var bg_mi := MeshInstance3D.new()
	bg_mi.mesh = bg
	bg_mi.material_override = bg_mat
	bg_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_hp_bar_root.add_child(bg_mi)

	var fg := QuadMesh.new()
	fg.size = Vector2(_hp_bar_width, 0.1)
	var fg_mat := StandardMaterial3D.new()
	fg_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	fg_mat.albedo_color = Color(0.95, 0.72, 0.22) if tier == EnemyArchetype.TIER_BOSS else Color(0.92, 0.2, 0.28)
	fg_mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	fg_mat.disable_fog = true
	fg_mat.render_priority = 1
	_hp_bar_fill = MeshInstance3D.new()
	_hp_bar_fill.mesh = fg
	_hp_bar_fill.material_override = fg_mat
	_hp_bar_fill.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_hp_bar_root.add_child(_hp_bar_fill)


func _update_hp_bar() -> void:
	if _hp_bar_root == null or _hp_bar_fill == null:
		return
	var frac := clampf(health.current / maxf(health.max_health, 1.0), 0.0, 1.0)
	_hp_bar_root.visible = frac > 0.0 and frac < 0.999
	_hp_bar_fill.scale.x = maxf(frac, 0.01)


func _build_body(radius: float, height: float, color: Color, rim: Color, model_scene: PackedScene, model_yaw: float, body_scale: float) -> void:
	var shape := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = radius
	capsule.height = height
	shape.shape = capsule
	shape.position.y = height * 0.5
	add_child(shape)

	_visual = Node3D.new()
	_visual.name = "Visual"
	add_child(_visual)

	if model_scene != null:
		var inst := model_scene.instantiate()
		if inst is Node3D:
			var m := inst as Node3D
			m.rotation_degrees.y = model_yaw
			m.scale = Vector3.ONE * body_scale
			_visual.add_child(m)
			_model_meshes = _collect_meshes(m)
			_anim = _find_anim(m)
			if _anim != null and _anim.has_animation("idle"):
				_anim.play("idle")
	else:
		_material = Toon.glowing(color, Color.WHITE, 0.0, rim)
		_material.set_shader_parameter("rim_strength", 0.55)
		var body_mesh := CapsuleMesh.new()
		body_mesh.radius = radius * 0.85
		body_mesh.height = height * 0.72
		var torso := MeshInstance3D.new()
		torso.mesh = body_mesh
		torso.position.y = height * 0.42
		torso.material_override = _material
		_visual.add_child(torso)

		var head_mesh := SphereMesh.new()
		head_mesh.radius = radius * 0.58
		head_mesh.height = radius * 1.16
		var head := MeshInstance3D.new()
		head.mesh = head_mesh
		head.position.y = height * 0.86
		head.material_override = _material
		_visual.add_child(head)

	# Tier ring on the floor for T2 (Epic), T3 (Mini-boss), and Boss readability.
	if tier >= EnemyArchetype.TIER_EPIC or boss != null:
		var ring := TorusMesh.new()
		ring.inner_radius = radius * 1.15
		ring.outer_radius = radius * 1.38
		ring.rings = 24
		var badge := MeshInstance3D.new()
		badge.mesh = ring
		badge.scale = Vector3(1.0, 0.08, 1.0)
		badge.position.y = FxKit.FLOOR_LIFT
		badge.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var badge_color := Color(0.95, 0.25, 0.4) if boss != null else (Color(0.95, 0.72, 0.2) if tier == EnemyArchetype.TIER_BOSS else rim)
		badge.material_override = Glow.material(badge_color, 2.0, 0.8)
		_visual.add_child(badge)


static func _find_anim(node: Node) -> AnimationPlayer:
	if node is AnimationPlayer:
		return node as AnimationPlayer
	for c in node.get_children():
		var f := _find_anim(c)
		if f != null:
			return f
	return null


static func _collect_meshes(node: Node) -> Array[MeshInstance3D]:
	var found: Array[MeshInstance3D] = []
	if node is MeshInstance3D:
		found.append(node as MeshInstance3D)
	for c in node.get_children():
		found.append_array(_collect_meshes(c))
	return found
