class_name Player
extends CharacterBody3D
## The hero: whichever champion was chosen. Everything that differs between
## champions (stats, combo, dash, abilities, look) comes from a ChampionData file,
## so this script is the same for all of them.

## Tells the on-screen display why an ability didn't go off (e.g. not enough mana).
signal cast_failed(slot: int, reason: String)

enum State { MOVE, ATTACK, DASH, CAST }

const GRAVITY := 30.0
const ABILITY_ACTIONS := ["spell_1", "spell_2"]
## Ability hits within this long of using the ability get the full freeze-frame;
## later ones (vortex ticks, far-flying bolts) only shake the camera a little.
const IMPACT_WINDOW_MSEC := 600

@export var champion: ChampionData
@export var acceleration: float = 70.0
## Presses this early still count, so combos, dashes and casts feel responsive.
@export var input_buffer_time: float = 0.2

var camera: FollowCamera
var health: Health
var mana: Mana
## Stacking charges such as Wind Charge. Null if the champion has none.
var charges: Mana
var status: StatusEffects
var caster: AbilityCaster
var body: ChampionBody
var state: State = State.MOVE
var facing: Vector3 = Vector3.FORWARD

var _state_time := 0.0
var _combo_index := 0
var _time_since_attack := 99.0
var _attack_step: AttackStep
var _attack_hit_done := false
var _attack_buffer := 0.0
var _dash_buffer := 0.0
var _dash_dir := Vector3.FORWARD
var _dash_cooldown_left := 0.0
var _afterimage_timer := 0.0
var _spell_buffer := 0.0
var _spell_buffer_slot := -1
var _cast_slot := -1
var _cast_released := false
var _release_time := 0.0
var _last_release_msec := 0
var _lunging := false
var _lunge_left := 0.0
var _aim_with_mouse := true


func _ready() -> void:
	collision_layer = PhysicsLayers.PLAYER
	collision_mask = PhysicsLayers.WORLD | PhysicsLayers.ENEMY

	health = Health.new()
	health.name = "Health"
	health.max_health = champion.max_health
	add_child(health)

	mana = Mana.new()
	mana.name = "Mana"
	mana.max_mana = champion.max_mana
	mana.regen_per_second = champion.mana_regen
	add_child(mana)

	if champion.max_charges > 0:
		charges = Mana.new()
		charges.name = "Charges"
		charges.max_mana = float(champion.max_charges)
		charges.regen_per_second = 0.0
		charges.start_full = false
		add_child(charges)

	status = StatusEffects.new()
	status.name = "Status"
	add_child(status)

	caster = AbilityCaster.new()
	caster.name = "AbilityCaster"
	caster.abilities = champion.abilities
	caster.mana = mana
	caster.health = health
	caster.charges = charges
	caster.target_mask = PhysicsLayers.ENEMY
	caster.bonus_vs_marked = champion.bonus_vs_marked
	add_child(caster)
	caster.hits_landed.connect(_on_ability_hits)

	_build_body()
	if charges:
		charges.changed.connect(func(current: float, max_value: float) -> void: body.set_charge_level(current / max_value))


func _input(event: InputEvent) -> void:
	# Aim at the mouse if it was used last, otherwise aim where you are moving.
	if event is InputEventMouseMotion or event is InputEventMouseButton:
		_aim_with_mouse = true
	elif event is InputEventJoypadButton:
		_aim_with_mouse = false
	elif event is InputEventJoypadMotion and absf(event.axis_value) > 0.4:
		_aim_with_mouse = false


func _physics_process(delta: float) -> void:
	_state_time += delta
	_dash_cooldown_left = maxf(_dash_cooldown_left - delta, 0.0)
	_attack_buffer = maxf(_attack_buffer - delta, 0.0)
	_dash_buffer = maxf(_dash_buffer - delta, 0.0)
	_spell_buffer = maxf(_spell_buffer - delta, 0.0)
	_read_buttons()

	match state:
		State.MOVE:
			_time_since_attack += delta
			_process_move(delta)
		State.ATTACK:
			_time_since_attack = 0.0
			_process_attack(delta)
		State.DASH:
			_time_since_attack += delta
			_process_dash(delta)
		State.CAST:
			_time_since_attack += delta
			_process_cast(delta)

	if is_on_floor():
		velocity.y = 0.0
	else:
		velocity.y -= GRAVITY * delta
	move_and_slide()

	var target_yaw := atan2(-facing.x, -facing.z)
	body.rotation.y = lerp_angle(body.rotation.y, target_yaw, 1.0 - exp(-25.0 * delta))


func _read_buttons() -> void:
	if Input.is_action_just_pressed("attack"):
		_attack_buffer = input_buffer_time
	if Input.is_action_just_pressed("dash"):
		_dash_buffer = input_buffer_time
	for slot in mini(champion.abilities.size(), ABILITY_ACTIONS.size()):
		if Input.is_action_just_pressed(ABILITY_ACTIONS[slot]):
			_spell_buffer = input_buffer_time
			_spell_buffer_slot = slot


func _can_dash() -> bool:
	return _dash_buffer > 0.0 and _dash_cooldown_left <= 0.0 and champion.dash != null


func _attack_speed() -> float:
	return status.attack_speed_multiplier()


# --- Moving ------------------------------------------------------------------

func _get_move_input() -> Vector3:
	var stick := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	return Vector3(stick.x, 0.0, stick.y)


func _get_aim_direction(move_dir: Vector3) -> Vector3:
	if _aim_with_mouse and camera:
		var mouse := get_viewport().get_mouse_position()
		var ray_from := camera.project_ray_origin(mouse)
		var ray_dir := camera.project_ray_normal(mouse)
		var aim_plane := Plane(Vector3.UP, global_position.y + 1.0)
		var hit = aim_plane.intersects_ray(ray_from, ray_dir)
		if hit != null:
			var to_mouse: Vector3 = hit - global_position
			to_mouse.y = 0.0
			if to_mouse.length() > 0.2:
				return to_mouse.normalized()
	if move_dir.length() > 0.1:
		return move_dir.normalized()
	return facing


func _face(direction: Vector3) -> void:
	facing = direction
	body.rotation.y = atan2(-facing.x, -facing.z)


func _set_horizontal_velocity(value: Vector3) -> void:
	velocity.x = value.x
	velocity.z = value.z


func _process_move(delta: float) -> void:
	var move_dir := _get_move_input()
	_set_horizontal_velocity(Vector3(velocity.x, 0.0, velocity.z).move_toward(move_dir * champion.move_speed, acceleration * delta))
	if move_dir.length() > 0.1:
		facing = move_dir.normalized()
	if _can_dash():
		_start_dash(move_dir)
		return
	if _spell_buffer > 0.0 and _try_start_cast(move_dir):
		return
	if _attack_buffer > 0.0:
		_start_attack(move_dir)


# --- Attacking ---------------------------------------------------------------

func _start_attack(move_dir: Vector3) -> void:
	_attack_buffer = 0.0
	var weapon := champion.weapon
	if weapon == null or weapon.combo.is_empty():
		return
	if _time_since_attack > weapon.combo_reset_time:
		_combo_index = 0
	_attack_step = weapon.combo[_combo_index]
	_combo_index = (_combo_index + 1) % weapon.combo.size()
	_face(_get_aim_direction(move_dir))
	state = State.ATTACK
	_state_time = 0.0
	_attack_hit_done = false
	body.play_attack(_attack_step, _attack_speed())


func _process_attack(delta: float) -> void:
	var step := _attack_step
	var speed := _attack_speed()
	var windup := step.windup / speed
	var recovery := step.recovery / speed
	if _state_time <= windup:
		_set_horizontal_velocity(facing * step.lunge / maxf(windup, 0.01))
	else:
		_set_horizontal_velocity(Vector3(velocity.x, 0.0, velocity.z).move_toward(Vector3.ZERO, acceleration * delta))

	if not _attack_hit_done and _state_time >= windup:
		_attack_hit_done = true
		_land_hit(step)

	# Dash cancels a swing at any time. Once the hit has landed an ability can cancel
	# it, and the next swing can start halfway through recovery.
	if _can_dash():
		_start_dash(_get_move_input())
		return
	if _attack_hit_done and _spell_buffer > 0.0 and _try_start_cast(_get_move_input()):
		return
	if _attack_buffer > 0.0 and _state_time >= windup + recovery * 0.5:
		_start_attack(_get_move_input())
		return
	if _state_time >= windup + recovery:
		state = State.MOVE


func _land_hit(step: AttackStep) -> void:
	var origin := global_position + Vector3.UP * 0.9
	var targets := MeleeArc.query(get_world_3d(), origin, facing, step.reach, step.arc_degrees, PhysicsLayers.ENEMY)
	var hits := 0
	for target in targets:
		var push := target.global_position - global_position
		push.y = 0.0
		if Hits.deal(target, DamageInfo.new(step.damage, push.normalized() * step.knockback, self)):
			hits += 1
			if step.mark_duration > 0.0:
				var target_status := StatusEffects.of(target)
				if target_status:
					target_status.mark(step.mark_duration)
	SlashEffect.spawn(get_parent(), origin, facing, step.reach, step.arc_degrees, champion.primary_color)
	if step.mark_duration > 0.0:
		SlashEffect.spawn(get_parent(), origin, facing, step.reach * 0.8, step.arc_degrees, champion.accent_color)
	if hits > 0:
		mana.gain(champion.mana_on_hit * hits)
		if charges and step.charge_gain > 0:
			charges.gain(float(step.charge_gain))
		HitStop.stop(step.hit_stop)
		if camera:
			camera.add_shake(step.shake)


# --- Abilities ---------------------------------------------------------------

## Starts charging the buffered ability. Returns false if it can't be used right now.
func _try_start_cast(move_dir: Vector3) -> bool:
	var slot := _spell_buffer_slot
	if slot < 0 or slot >= champion.abilities.size():
		_spell_buffer = 0.0
		return false
	if not caster.is_ready(slot):
		return false # Keep the press: it fires the moment the cooldown ends.
	_spell_buffer = 0.0
	var missing := caster.missing_cost(slot)
	if not missing.is_empty():
		cast_failed.emit(slot, missing)
		return false
	_cast_slot = slot
	_cast_released = false
	_lunging = false
	_face(_get_aim_direction(move_dir))
	state = State.CAST
	_state_time = 0.0
	body.rest()
	body.show_charge(champion.abilities[slot].color, 0.0)
	return true


func _process_cast(delta: float) -> void:
	var ability := champion.abilities[_cast_slot]
	var move_dir := _get_move_input()

	if _lunging:
		_process_lunge(delta, ability)
		return

	_set_horizontal_velocity(Vector3(velocity.x, 0.0, velocity.z).move_toward(move_dir * champion.move_speed * ability.cast_move_factor, acceleration * delta))

	if not _cast_released:
		body.show_charge(ability.color, _state_time / maxf(ability.cast_time, 0.01))
		if _state_time >= ability.cast_time:
			if ability.lunge_distance > 0.0:
				_start_lunge(ability)
				return
			_release_cast()

	# Dashing cancels the charge (nothing is paid if it hadn't gone off yet).
	if _can_dash():
		body.hide_charge()
		_start_dash(move_dir)
		return
	if not _cast_released:
		return
	var since_release := _state_time - _release_time
	if _spell_buffer > 0.0 and since_release >= ability.recovery * 0.5 and _try_start_cast(move_dir):
		return
	if _attack_buffer > 0.0:
		_start_attack(move_dir)
		return
	if since_release >= ability.recovery:
		state = State.MOVE


func _start_lunge(ability: AbilityData) -> void:
	_lunging = true
	_lunge_left = ability.lunge_time
	_set_horizontal_velocity(facing * ability.lunge_distance / maxf(ability.lunge_time, 0.01))


func _process_lunge(delta: float, ability: AbilityData) -> void:
	_set_horizontal_velocity(facing * ability.lunge_distance / maxf(ability.lunge_time, 0.01))
	_lunge_left -= delta
	body.show_charge(ability.color, 1.0)
	if _can_dash():
		_lunging = false
		body.hide_charge()
		_start_dash(_get_move_input())
		return
	# Goes off at the end of the lunge, or as soon as it reaches an enemy.
	var ahead := global_position + facing * 0.6 + Vector3.UP * 0.9
	var touching := MeleeArc.query(get_world_3d(), ahead, facing, 0.5, 360.0, PhysicsLayers.ENEMY)
	if _lunge_left <= 0.0 or not touching.is_empty():
		_lunging = false
		_set_horizontal_velocity(Vector3.ZERO)
		_release_cast()


func _release_cast() -> void:
	_cast_released = true
	_release_time = _state_time
	_last_release_msec = Time.get_ticks_msec()
	body.hide_charge()
	var center := global_position + Vector3.UP * 1.0
	if not caster.release(_cast_slot, center, facing, get_parent()):
		var reason := caster.missing_cost(_cast_slot)
		cast_failed.emit(_cast_slot, reason if not reason.is_empty() else "Not ready")


func _on_ability_hits(ability: AbilityData, _count: int) -> void:
	if Time.get_ticks_msec() - _last_release_msec <= IMPACT_WINDOW_MSEC:
		HitStop.stop(ability.hit_stop)
		if camera:
			camera.add_shake(ability.shake)
	elif camera:
		camera.add_shake(ability.shake * 0.3)


# --- Dashing -----------------------------------------------------------------

func _start_dash(move_dir: Vector3) -> void:
	var dash := champion.dash
	_dash_buffer = 0.0
	_dash_dir = move_dir.normalized() if move_dir.length() > 0.1 else facing
	facing = _dash_dir
	state = State.DASH
	_state_time = 0.0
	_lunging = false
	_dash_cooldown_left = dash.time + dash.cooldown
	_afterimage_timer = 0.0
	# Start moving this very frame, so the dash feels instant and covers its full distance.
	_set_horizontal_velocity(_dash_dir * dash.distance / dash.time)
	# Can't be hurt mid-dash, and can pass through enemies.
	health.invulnerable = true
	collision_mask = PhysicsLayers.WORLD
	body.rest()
	body.hide_charge()
	# The dash's own effect (shadow remnant, updraft...) where it started.
	if dash.start_effect:
		var ctx := caster.make_context(global_position + Vector3.UP * 0.9, _dash_dir, get_parent(), dash.color)
		ctx.on_hits = _on_dash_hits
		dash.start_effect.apply(ctx)
	if charges and dash.charge_gain > 0:
		charges.gain(float(dash.charge_gain))


func _process_dash(delta: float) -> void:
	var dash := champion.dash
	_set_horizontal_velocity(_dash_dir * dash.distance / dash.time)
	_afterimage_timer -= delta
	if _afterimage_timer <= 0.0:
		_afterimage_timer = 0.03
		_spawn_afterimage(dash.color)
	if _state_time >= dash.time:
		_end_dash()


func _end_dash() -> void:
	state = State.MOVE
	health.invulnerable = false
	collision_mask = PhysicsLayers.WORLD | PhysicsLayers.ENEMY
	_set_horizontal_velocity(_dash_dir * champion.move_speed)


func _on_dash_hits(_count: int) -> void:
	if camera:
		camera.add_shake(0.15)


func _spawn_afterimage(color: Color) -> void:
	var ghost := MeshInstance3D.new()
	ghost.mesh = body.ghost_mesh
	ghost.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mat := Glow.material(color, 1.0, 0.45)
	ghost.material_override = mat
	get_parent().add_child(ghost)
	ghost.global_position = global_position + Vector3.UP * 0.95
	var tween := ghost.create_tween()
	tween.tween_property(mat, "albedo_color:a", 0.0, 0.25)
	tween.tween_callback(ghost.queue_free)


# --- Body (placeholder until a real model exists) ------------------------------

func _build_body() -> void:
	var shape := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.4
	capsule.height = 1.8
	shape.shape = capsule
	shape.position.y = 0.9
	add_child(shape)

	body = ChampionBody.create(champion)
	add_child(body)

	# A soft light that travels with the hero, so they always stand out in the dark.
	var aura := OmniLight3D.new()
	aura.light_color = Color(0.75, 0.8, 1.0).lerp(champion.primary_color, 0.25)
	aura.light_energy = 1.6
	aura.omni_range = 5.0
	aura.position = Vector3(0.0, 2.6, 0.8)
	add_child(aura)
