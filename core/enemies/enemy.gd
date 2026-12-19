class_name Enemy
extends CharacterBody3D
## Reusable fighting enemy driven by either an EnemyArchetype + tier (T1 Normal,
## T2 Epic, T3 Mini-boss) or a BossData (final boss inheriting a map's archetypes).
## Chases its target, telegraphs attacks on the floor, fires abilities through
## AbilityCaster (target_mask = PhysicsLayers.PLAYER), reacts to hits, and dies.

signal died(enemy: Enemy)
signal attack_started(enemy: Enemy, ability: AbilityData)

enum State { IDLE, CHASE, WINDUP, RECOVER, DEAD }

const GRAVITY := 30.0
const TELEGRAPH_COLOR := Color(0.95, 0.22, 0.22)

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

var _move_speed := 4.0
var _aggro_range := 16.0
var _preferred_range := 2.4
var _attack_cooldown := 1.2
var _cooldown_left := 0.4
var _state_time := 0.0
var _active_slot := -1
var _active_ability: AbilityData
var _knockback := Vector3.ZERO
var _visual: Node3D
var _material: ShaderMaterial
var _flash_tween: Tween
var _squash_tween: Tween
var _telegraph: MeshInstance3D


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

	health = Health.new()
	health.name = "Health"
	health.max_health = max_hp
	add_child(health)
	health.damaged.connect(_on_damaged)
	health.died.connect(_on_died)

	status = StatusEffects.new()
	status.name = "Status"
	add_child(status)

	caster = AbilityCaster.new()
	caster.name = "AbilityCaster"
	caster.abilities = abilities
	caster.health = health
	caster.target_mask = PhysicsLayers.PLAYER
	add_child(caster)

	_build_body(body_radius * body_scale, body_height * body_scale, body_color, rim_color)


func _physics_process(delta: float) -> void:
	if state == State.DEAD:
		return
	_state_time += delta
	_cooldown_left = maxf(_cooldown_left - delta, 0.0)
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


func _has_living_target() -> bool:
	if target == null or not is_instance_valid(target):
		return false
	var h := Health.of(target)
	return h == null or not h.is_dead


func _process_idle() -> void:
	velocity.x = _knockback.x
	velocity.z = _knockback.z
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
		desired = facing * _move_speed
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
	if _state_time >= windup:
		_hide_telegraph()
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


func _flat_distance(point: Vector3) -> float:
	return Vector2(point.x - global_position.x, point.z - global_position.z).length()


func _on_damaged(info: DamageInfo) -> void:
	_knockback = info.knockback * (0.35 if boss != null else 1.0)
	var big := info.amount >= 20.0
	var color := Color(1.0, 0.85, 0.4) if big else Color.WHITE
	DamageNumber.spawn(get_parent(), global_position + Vector3.UP * 2.2, info.amount, color, big)
	_flash()
	_squash(Vector3(1.18, 0.84, 1.18))


func _on_died(_info: DamageInfo) -> void:
	state = State.DEAD
	_hide_telegraph()
	collision_layer = 0
	collision_mask = 0
	status.clear_mark()
	died.emit(self)
	if _squash_tween:
		_squash_tween.kill()
	_squash_tween = create_tween()
	_squash_tween.tween_property(_visual, "scale", Vector3(1.3, 0.05, 1.3), 0.18).set_ease(Tween.EASE_IN)
	_squash_tween.tween_callback(queue_free)


func _flash() -> void:
	if _flash_tween:
		_flash_tween.kill()
	_flash_tween = create_tween()
	_flash_tween.tween_method(func(e: float) -> void: _material.set_shader_parameter("emission_energy", e), 2.5, 0.0, 0.14)


func _squash(amount: Vector3) -> void:
	if _squash_tween:
		_squash_tween.kill()
	_visual.scale = amount
	_squash_tween = create_tween()
	_squash_tween.tween_property(_visual, "scale", Vector3.ONE, 0.22).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)


func _show_telegraph(radius: float) -> void:
	_hide_telegraph()
	var torus := TorusMesh.new()
	torus.inner_radius = maxf(radius * 0.82, 0.4)
	torus.outer_radius = maxf(radius, 0.55)
	torus.rings = 32
	_telegraph = MeshInstance3D.new()
	_telegraph.mesh = torus
	_telegraph.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_telegraph.material_override = Glow.material(TELEGRAPH_COLOR, 2.2, 0.65)
	_telegraph.scale = Vector3(1.0, 0.06, 1.0)
	_telegraph.position.y = FxKit.FLOOR_LIFT + 0.02
	add_child(_telegraph)


func _hide_telegraph() -> void:
	if _telegraph and is_instance_valid(_telegraph):
		_telegraph.queue_free()
	_telegraph = null


func _build_body(radius: float, height: float, color: Color, rim: Color) -> void:
	var shape := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = radius
	capsule.height = height
	shape.shape = capsule
	shape.position.y = height * 0.5
	add_child(shape)

	_material = Toon.glowing(color, Color.WHITE, 0.0, rim)
	_material.set_shader_parameter("rim_strength", 0.55)

	_visual = Node3D.new()
	_visual.name = "Visual"
	add_child(_visual)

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
