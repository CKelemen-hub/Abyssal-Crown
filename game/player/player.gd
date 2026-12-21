class_name Player
extends CharacterBody3D
## The hero: whichever champion was chosen. Everything that differs between
## champions (stats, combo, dash, abilities, ultimate, look) comes from a
## ChampionData file, so this script is the same for all of them.

## Tells the on-screen display why an ability didn't go off (e.g. not enough mana).
## The ultimate reports its own slot, `ultimate_slot`.
signal cast_failed(slot: int, reason: String)
## The ultimate gauge changed (0 to max_value). Also emitted once right after the
## player is ready, so a display bound in the same frame starts with the right value.
signal ultimate_changed(current: float, max_value: float)
## Blood meter changed (Veyrath: fills in combat, spent on 1.5 s hold-Q Epic/Boss summon).
signal blood_changed(current: float, max_value: float)
## Progress of a Q-hold action (absorbing a slain Epic/Boss essence or charging a Blood Summon).
signal blood_hold_changed(active: bool, progress: float, label: String)
## Emitted when Veyrath absorbs a slain T2 Epic or Boss trophy.
signal trophy_absorbed(entry: TrophyEntry)
## Emitted when Veyrath summons his equipped Epic/Boss trophy at full Blood.
signal trophy_summoned(entry: TrophyEntry)
## Every hit this player lands, from any source. Hits.deal() emits it.
signal damage_dealt(target: Node, info: DamageInfo)
## Emitted when the player's health reaches 0.
signal died

## HELD: an ability effect is moving the hero (Severance's chain dash, a leap).
enum State { MOVE, ATTACK, DASH, CAST, HELD, DEAD }

const GRAVITY := 30.0
## Global base attack speed multiplier (0.5 = half swing speed / 2x duration per attack).
const BASE_ATTACK_SPEED := 0.5
const ABILITY_ACTIONS := ["spell_1", "spell_2", "spell_3", "spell_4"]
const ULTIMATE_ACTION := "ultimate"
## Ability hits within this long of using the ability get the full freeze-frame;
## later ones (vortex ticks, far-flying bolts) only shake the camera a little.
const IMPACT_WINDOW_MSEC := 600
const ABSORB_HOLD_TIME := 0.65

@export var champion: ChampionData
@export var acceleration: float = 70.0
## Presses this early still count, so combos, dashes and casts feel responsive.
@export var input_buffer_time: float = 0.2

var camera: FollowCamera
var health: Health
var mana: Mana
## Stacking charges such as Wind Charge. Null if the champion has none.
var charges: Mana
## Secondary Blood meter (Veyrath). Null if champion.has_blood_meter is false.
var blood: Mana
## Fills by dealing and taking damage; the ultimate spends it. Null without an ultimate.
var ultimate_gauge: Mana
## The ultimate's slot in `caster` (-1 without one). Slots below it are champion.abilities.
var ultimate_slot := -1
var status: StatusEffects
## Item and skill stat changes (child "Stats") and what the hero carries (child "Inventory").
var stats: StatSheet
var inventory: Inventory
## How much of each pool/rate stat has already been applied (see _apply_stats).
var _stat_bonus := {}
var caster: AbilityCaster
var body: ChampionBody
var state: State = State.MOVE
var facing: Vector3 = Vector3.FORWARD

## Ultimate skill tree tier (1 = base, 2 = Void Katana Stance, 3 = every 3rd slash opens a 3 s Dimensional Rift).
@export_range(1, 3) var ultimate_tier: int = 1
var _katana_stance_left: float = 0.0
var _katana_slash_count := 0
var _storm_attack_count := 0
const KATANA_STANCE_DURATION := 10.0
const RIFT_DURATION := 3.0
const RIFT_BURST_DAMAGE := 14.0
const RIFT_BURST_RADIUS := 2.6
const STORM_RIFT_BLUE := Color(0.16, 0.58, 1.0)
const STORM_RIFT_HOT := Color(0.75, 0.96, 1.0)
const STORM_RIFT_VOID := Color(0.015, 0.08, 0.14, 0.98)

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
var _recoil_left := 0.0
var _recoil_duration := 0.36
var _recoil_peak_speed := 0.0
var _recoil_dir := Vector3.ZERO
## Skill-tree upgrade (Instant Vortex): dashing while channeling Phantom Vortex Impact
## carries the sphere through the dash and detonates the 100% full-charge vortex on arrival.
var _pending_instant_vortex_slot := -1
var _aim_with_mouse := true
var _held_last_position := Vector3.ZERO
## Plays the champion's Stitch effects (combo swings, dash, ability visuals).
var _vfx: ChampionVfx
var _aim_indicator: AimIndicator
var _charge_ratio := 0.0
var _nearby_essence: SoulEssence
var _absorb_hold_time := 0.0
var _blood_summon_holding := false
var _blood_hold_time := 0.0
var _q_hold_consumed := false
var _blood_hold_ui_active := false


func _ready() -> void:
	collision_layer = PhysicsLayers.PLAYER
	collision_mask = PhysicsLayers.WORLD | PhysicsLayers.ENEMY

	stats = StatSheet.new()
	stats.name = "Stats"
	add_child(stats)
	inventory = Inventory.new()
	inventory.name = "Inventory"
	add_child(inventory)

	health = Health.new()
	health.name = "Health"
	health.max_health = champion.max_health
	add_child(health)
	health.died.connect(_on_died)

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

	if champion.has_blood_meter:
		blood = Mana.new()
		blood.name = "Blood"
		blood.max_mana = champion.blood_max
		blood.regen_per_second = 0.0
		blood.start_full = false
		add_child(blood)
		blood.changed.connect(func(current: float, max_value: float) -> void: blood_changed.emit(current, max_value))
		blood_changed.emit.call_deferred(blood.current, blood.max_mana)

	_build_ultimate_gauge()

	status = StatusEffects.new()
	status.name = "Status"
	add_child(status)

	caster = AbilityCaster.new()
	caster.name = "AbilityCaster"
	caster.abilities = _caster_abilities()
	caster.mana = mana
	caster.health = health
	caster.charges = charges
	caster.gauge = ultimate_gauge
	caster.target_mask = PhysicsLayers.ENEMY
	caster.bonus_vs_marked = champion.bonus_vs_marked
	add_child(caster)
	caster.stats = stats
	stats.changed.connect(_apply_stats)
	# Items follow the hero between regions (GameState keeps plain ids and counts).
	inventory.import_data(GameState.inventory_data)
	inventory.bag_changed.connect(_save_inventory)
	inventory.equipment_changed.connect(_save_inventory)
	caster.hits_landed.connect(_on_ability_hits)
	caster.hold_changed.connect(_on_hold_changed)
	caster.vfx_handler = _on_effect_vfx

	_build_body()
	_aim_indicator = AimIndicator.new()
	_aim_indicator.name = "AimIndicator"
	add_child(_aim_indicator)
	if charges:
		charges.changed.connect(func(current: float, max_value: float) -> void: body.set_charge_level(current / max_value))


## The champion's abilities in slot order, then the ultimate (if any) in the next slot.
func _caster_abilities() -> Array[AbilityData]:
	var list: Array[AbilityData] = champion.abilities.duplicate()
	ultimate_slot = -1
	if champion.ultimate:
		ultimate_slot = list.size()
		list.append(champion.ultimate)
	return list


func _build_ultimate_gauge() -> void:
	health.damaged.connect(_on_damaged)
	damage_dealt.connect(_on_damage_dealt)
	if champion.ultimate == null:
		return
	ultimate_gauge = Mana.new()
	ultimate_gauge.name = "UltimateGauge"
	ultimate_gauge.max_mana = champion.ultimate_gauge_max
	ultimate_gauge.regen_per_second = 0.0
	ultimate_gauge.start_full = false
	add_child(ultimate_gauge)
	ultimate_gauge.changed.connect(_on_ultimate_gauge_changed)
	_on_ultimate_gauge_changed.call_deferred(ultimate_gauge.current, ultimate_gauge.max_mana)


func _input(event: InputEvent) -> void:
	# Aim at the mouse if it was used last, otherwise aim where you are moving.
	if event is InputEventMouseMotion or event is InputEventMouseButton:
		_aim_with_mouse = true
	elif event is InputEventJoypadButton:
		_aim_with_mouse = false
	elif event is InputEventJoypadMotion and absf(event.axis_value) > 0.4:
		_aim_with_mouse = false


func _physics_process(delta: float) -> void:
	if state == State.DEAD:
		return
	_state_time += delta
	_dash_cooldown_left = maxf(_dash_cooldown_left - delta, 0.0)
	_attack_buffer = maxf(_attack_buffer - delta, 0.0)
	_dash_buffer = maxf(_dash_buffer - delta, 0.0)
	_spell_buffer = maxf(_spell_buffer - delta, 0.0)
	_process_blood_and_essence(delta)
	_read_buttons()

	# Frozen solid: no moving, attacking, casting or dashing until the ice breaks.
	if status.is_frozen():
		_thaw_wait(delta)
		return

	if _katana_stance_left > 0.0:
		_katana_stance_left = maxf(_katana_stance_left - delta, 0.0)
		if _katana_stance_left <= 0.0:
			body.set_katana_drawn(false)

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
		State.HELD:
			_time_since_attack += delta
			_process_held()

	# While held, the effect moving the hero owns the position: no gravity or sliding.
	if state != State.HELD:
		if is_on_floor():
			velocity.y = 0.0
		else:
			velocity.y -= GRAVITY * delta
		move_and_slide()

	# Only walking plays the run clip. A cast pose (katana drawn, spirit bracing...)
	# lasts until the ability has played out.
	if state != State.MOVE:
		body.set_moving(false)
	if state != State.CAST and state != State.HELD:
		body.end_pose()

	var target_yaw := atan2(-facing.x, -facing.z)
	body.rotation.y = lerp_angle(body.rotation.y, target_yaw, 1.0 - exp(-25.0 * delta))


## One frame of being frozen: drop whatever was happening, hang in place, keep falling.
func _thaw_wait(delta: float) -> void:
	_attack_buffer = 0.0
	_dash_buffer = 0.0
	_spell_buffer = 0.0
	if state == State.ATTACK or state == State.CAST or state == State.DASH:
		state = State.MOVE
		body.end_pose()
	_set_horizontal_velocity(Vector3.ZERO)
	body.set_moving(false)
	if is_on_floor():
		velocity.y = 0.0
	else:
		velocity.y -= GRAVITY * delta
	move_and_slide()


func _read_buttons() -> void:
	if Input.is_action_just_pressed("attack"):
		_attack_buffer = input_buffer_time
	if Input.is_action_just_pressed("dash"):
		_dash_buffer = input_buffer_time
	for slot in mini(champion.abilities.size(), ABILITY_ACTIONS.size()):
		if Input.is_action_just_pressed(ABILITY_ACTIONS[slot]):
			if slot == 1 and _intercept_q_press():
				continue
			_spell_buffer = input_buffer_time
			_spell_buffer_slot = slot
	if ultimate_slot >= 0 and Input.is_action_just_pressed(ULTIMATE_ACTION):
		_spell_buffer = input_buffer_time
		_spell_buffer_slot = ultimate_slot


func _can_dash() -> bool:
	return _dash_buffer > 0.0 and _dash_cooldown_left <= 0.0 and champion.dash != null


func _save_inventory() -> void:
	GameState.inventory_data = inventory.export_data()


func _attack_speed() -> float:
	return BASE_ATTACK_SPEED * status.attack_speed_multiplier() * stats.multiplier(Stat.ATTACK_SPEED) \
		* maxf(status.ailment_speed_multiplier(), 0.05)


## Walking speed after items and chill.
func _move_speed() -> float:
	return champion.move_speed * stats.multiplier(Stat.MOVE_SPEED) * status.ailment_speed_multiplier()


## Pushes item and skill stats into the pools. Only the change since last time is
## applied, so upgrades that edit a pool directly (the upgrade picker) are kept.
func _apply_stats() -> void:
	var pools := {
		Stat.MAX_HEALTH: health, Stat.MAX_MANA: mana, Stat.MAX_WIND: charges, Stat.MAX_BLOOD: blood,
	}
	var bases := {
		Stat.MAX_HEALTH: champion.max_health, Stat.MAX_MANA: champion.max_mana,
		Stat.MAX_WIND: float(champion.max_charges), Stat.MAX_BLOOD: champion.blood_max,
	}
	for stat in pools:
		if pools[stat] == null:
			continue
		var bonus: float = stats.value(stat, bases[stat]) - bases[stat]
		var delta: float = bonus - float(_stat_bonus.get(stat, 0.0))
		_stat_bonus[stat] = bonus
		if stat == Stat.MAX_HEALTH:
			health.adjust_max(delta)
		else:
			(pools[stat] as Mana).adjust_max(delta)
	var regen_bonus := stats.value(Stat.MANA_REGEN, 0.0)
	mana.regen_per_second += regen_bonus - float(_stat_bonus.get(Stat.MANA_REGEN, 0.0))
	_stat_bonus[Stat.MANA_REGEN] = regen_bonus
	health.regen_per_second = stats.value(Stat.HEALTH_REGEN, 0.0)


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
	body.set_moving(move_dir.length() > 0.1)
	_set_horizontal_velocity(Vector3(velocity.x, 0.0, velocity.z).move_toward(move_dir * _move_speed(), acceleration * delta))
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
	var speed := _attack_speed()
	if _time_since_attack > weapon.combo_reset_time / speed:
		_combo_index = 0
	var step_idx := _combo_index
	_attack_step = weapon.combo[_combo_index]
	_combo_index = (_combo_index + 1) % weapon.combo.size()
	_face(_get_aim_direction(move_dir))
	state = State.ATTACK
	_state_time = 0.0
	_attack_hit_done = false
	body.play_attack(_attack_step, speed, step_idx)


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
	var in_stance := _katana_stance_left > 0.0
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
					var look := _vfx.mark_colors()
					target_status.mark(step.mark_duration, look[0], look[1], look[2])
	if in_stance:
		Sfx.play(self, "res://assets/audio/sfx/slash_heavy.wav", -5.0)
		_vfx.katana_slash(get_parent(), step, global_position, facing)
		_katana_slash_count += 1
		if ultimate_tier >= 3 and _katana_slash_count % 3 == 0:
			_crack_dimensional_rift(global_position + facing * (step.reach * 0.85))
	else:
		if champion.id == &"storm":
			Sfx.play(self, "res://assets/audio/sfx/punch_whoosh.wav", -6.0)
		else:
			Sfx.play(self, "res://assets/audio/sfx/slash_light.wav", -6.0)
		_vfx.attack(get_parent(), step, global_position, facing)
		if champion.id == &"storm" and ultimate_tier >= 3:
			_storm_attack_count += 1
			if _storm_attack_count % 5 == 0:
				# Purely graphical blue Dimensional Rift on every 5th attack (future: void suction).
				DimensionalRift.spawn(get_parent(), global_position + facing * (step.reach * 0.85), facing,
					3.4, RIFT_DURATION, STORM_RIFT_BLUE, STORM_RIFT_HOT, STORM_RIFT_VOID)
	if hits > 0:
		Sfx.play(self, "res://assets/audio/sfx/hit_impact.wav", -5.0)
		mana.gain(champion.mana_on_hit * hits)
		if charges and step.charge_gain > 0:
			charges.gain(float(step.charge_gain) * stats.multiplier(Stat.WIND_GAIN))
		HitStop.stop(step.hit_stop)
		if camera:
			camera.add_shake(step.shake)


func _crack_dimensional_rift(rift_pos: Vector3) -> void:
	Sfx.play(self, "res://assets/audio/sfx/lightning.wav", -5.0)
	DimensionalRift.spawn(get_parent(), rift_pos, facing, 3.4, RIFT_DURATION)
	var origin := rift_pos + Vector3.UP * 0.9
	for target in MeleeArc.query(get_world_3d(), origin, facing, RIFT_BURST_RADIUS, 360.0, PhysicsLayers.ENEMY):
		var push := target.global_position - rift_pos
		push.y = 0.0
		var info := DamageInfo.new(RIFT_BURST_DAMAGE, push.normalized() * 3.0, self)
		info.fills_gauge = false
		Hits.deal(target, info)
	if camera:
		camera.add_shake(0.32)


# --- Abilities ---------------------------------------------------------------

## Starts charging the buffered ability. Returns false if it can't be used right now.
func _try_start_cast(move_dir: Vector3) -> bool:
	var slot := _spell_buffer_slot
	if slot < 0 or slot >= caster.abilities.size():
		_spell_buffer = 0.0
		return false
	if not caster.is_ready(slot):
		return false # Keep the press: it fires the moment the cooldown ends.
	_spell_buffer = 0.0
	var aim := _get_aim_direction(move_dir)
	var missing := caster.blocked_reason(slot, _cast_center(), aim, get_parent())
	if not missing.is_empty():
		cast_failed.emit(slot, missing)
		return false
	var ability := caster.abilities[slot]
	_cast_slot = slot
	_cast_released = false
	_lunging = false
	_recoil_left = 0.0
	_charge_ratio = 0.0
	_face(aim)
	state = State.CAST
	_state_time = 0.0
	if ability.cast_move_factor <= 0.0:
		_set_horizontal_velocity(Vector3.ZERO)
	body.rest()
	body.show_charge(ability.color, 0.0)
	body.begin_pose(ability.cast_pose, ability.cast_time, get_parent())
	_update_aim_indicator(ability)
	_start_opening_beat(ability)
	return true


## Ultimates open with an optional fullscreen cut-in video, then a short slow-motion beat.
func _start_opening_beat(ability: AbilityData) -> void:
	if ability.cutscene:
		var overlay := CutsceneOverlay.play(self, ability.cutscene, ability.color)
		if overlay:
			overlay.finished.connect(func() -> void:
				if is_inside_tree() and ability.opening_slow_motion > 0.0:
					HitStop.stop(ability.opening_slow_motion, ability.opening_time_scale)
					_vfx_ultimate_opening(ability))
			return
	if ability.opening_slow_motion <= 0.0:
		return
	HitStop.stop(ability.opening_slow_motion, ability.opening_time_scale)
	_vfx_ultimate_opening(ability)


func _cast_center() -> Vector3:
	return global_position + Vector3.UP * 1.0


func _action_for_slot(slot: int) -> StringName:
	if slot == ultimate_slot:
		return ULTIMATE_ACTION
	if slot >= 0 and slot < ABILITY_ACTIONS.size():
		return ABILITY_ACTIONS[slot]
	return &""


func _update_aim_indicator(ability: AbilityData) -> void:
	if _aim_indicator == null or ability == null or ability.indicator_type == 0:
		_hide_aim_indicator()
		return
	var stacks := int(charges.current) if (charges != null and ability.consumes_charges) else 0
	var size_mult := (1.0 + float(stacks) * ability.size_per_charge) * (1.0 + _charge_ratio * ability.charge_size_bonus)
	var base_pos := Vector3(global_position.x, global_position.y, global_position.z)
	if ability.indicator_type == 1:
		var origin := base_pos + facing * ability.indicator_forward_offset
		_aim_indicator.show_line(origin, facing, ability.indicator_length, ability.indicator_width * size_mult, _charge_ratio, ability.color)
	elif ability.indicator_type == 2:
		var center := base_pos + facing * ability.indicator_forward_offset
		_aim_indicator.show_aoe(center, ability.indicator_radius * size_mult, _charge_ratio, ability.color)


func _hide_aim_indicator() -> void:
	if _aim_indicator != null:
		_aim_indicator.hide_indicator()


func _process_cast(delta: float) -> void:
	var ability := caster.abilities[_cast_slot]
	var move_dir := _get_move_input()

	if _lunging:
		_process_lunge(delta, ability)
		return

	if _recoil_left > 0.0:
		_recoil_left = maxf(_recoil_left - delta, 0.0)
		var t := _recoil_left / maxf(_recoil_duration, 0.01)
		_set_horizontal_velocity(_recoil_dir * (_recoil_peak_speed * t))
	elif ability.cast_move_factor <= 0.0:
		_set_horizontal_velocity(Vector3.ZERO)
	else:
		_set_horizontal_velocity(Vector3(velocity.x, 0.0, velocity.z).move_toward(move_dir * _move_speed() * ability.cast_move_factor, acceleration * delta))

	# Check Dash BEFORE lunge/release so E + Space ("Instant Vortex") triggers reliably at any point during channel!
	if _can_dash():
		if not _cast_released and ability.cast_pose == &"phantom_vortex":
			_pending_instant_vortex_slot = _cast_slot
		body.hide_charge()
		_hide_aim_indicator()
		_start_dash(move_dir)
		return

	if not _cast_released:
		# Allow continuous mouse aiming while charging so the cyan indicator tracks the cursor.
		_face(_get_aim_direction(move_dir))
		var action := _action_for_slot(_cast_slot)
		var holding := ability.max_charge_time > 0.0 and not action.is_empty() and Input.is_action_pressed(action)
		if _state_time < ability.cast_time:
			_charge_ratio = 0.0
			body.show_charge(ability.color, _state_time / maxf(ability.cast_time, 0.01))
			_update_aim_indicator(ability)
		elif holding and _state_time < ability.cast_time + ability.max_charge_time:
			_charge_ratio = clampf((_state_time - ability.cast_time) / ability.max_charge_time, 0.0, 1.0)
			body.show_charge(ability.color, _charge_ratio)
			_update_aim_indicator(ability)
		else:
			if holding and ability.max_charge_time > 0.0:
				_charge_ratio = 1.0
			_hide_aim_indicator()
			if ability.lunge_distance > 0.0:
				_start_lunge(ability)
				return
			_release_cast()
			if state != State.CAST:
				return # An effect took over (HELD).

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
		if ability.cast_pose == &"phantom_vortex":
			_pending_instant_vortex_slot = _cast_slot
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
	_hide_aim_indicator()
	var center := _cast_center()
	if not caster.release(_cast_slot, center, facing, get_parent(), _charge_ratio):
		var reason := caster.blocked_reason(_cast_slot, center, facing, get_parent())
		cast_failed.emit(_cast_slot, reason if not reason.is_empty() else "Not ready")
	else:
		if _cast_slot == ultimate_slot:
			Sfx.play(self, "res://assets/audio/sfx/ultimate_trigger.wav", -4.0, 0.04)
		elif champion.id == &"storm":
			var storm_sfx := "res://assets/audio/sfx/thunder.wav" if _cast_slot == 1 else "res://assets/audio/sfx/lightning.wav"
			Sfx.play(self, storm_sfx, -5.0)
		else:
			Sfx.play(self, "res://assets/audio/sfx/dark_cast.wav", -5.0)
		var fired := caster.abilities[_cast_slot]
		if fired != null and fired.recoil_distance > 0.0:
			var recoil_dist := fired.recoil_distance * (1.0 + _charge_ratio * fired.recoil_charge_bonus)
			_recoil_duration = clampf(minf(fired.recovery * 0.68, 0.44), 0.24, 0.44)
			_recoil_left = _recoil_duration
			_recoil_dir = -facing
			_recoil_peak_speed = (2.0 * recoil_dist) / _recoil_duration
			if camera:
				camera.add_shake(0.20 + _charge_ratio * 0.28)
		if fired != null and fired.cast_pose == &"phantom_vortex":
			HitStop.stop(0.055 + _charge_ratio * 0.045)
			if camera:
				camera.add_shake(0.45 + _charge_ratio * 0.42)
		if _cast_slot == ultimate_slot and champion.id == &"shadow":
			_katana_stance_left = KATANA_STANCE_DURATION
			_katana_slash_count = 0
			body.set_katana_drawn(true)
		elif _cast_slot == ultimate_slot and champion.id == &"storm" and ultimate_tier >= 3:
			_spawn_storm_ultimate_rifts(global_position)


## Purely graphical for now: cracks open 3 to 5 electric-blue Dimensional Rifts around
## Susanoo's Twin Dragon Ascension ultimate (future systems hook: void suction).
func _spawn_storm_ultimate_rifts(center: Vector3) -> void:
	Sfx.play(self, "res://assets/audio/sfx/lightning.wav", -5.0)
	var count := randi_range(3, 5)
	for i in count:
		var a := TAU * float(i) / float(count) + randf_range(-0.28, 0.28)
		var dist := randf_range(2.4, 4.6)
		var pos := center + Vector3(cos(a) * dist, 0.0, sin(a) * dist)
		var outward := Vector3(cos(a), 0.0, sin(a))
		DimensionalRift.spawn(get_parent(), pos, outward, randf_range(2.8, 3.8), RIFT_DURATION,
			STORM_RIFT_BLUE, STORM_RIFT_HOT, STORM_RIFT_VOID)


func _on_ability_hits(ability: AbilityData, _count: int) -> void:
	if Time.get_ticks_msec() - _last_release_msec <= IMPACT_WINDOW_MSEC:
		HitStop.stop(ability.hit_stop)
		if camera:
			camera.add_shake(ability.shake)
	elif camera:
		camera.add_shake(ability.shake * 0.3)


# --- Held by an effect (chain dash, leap) --------------------------------------

func _on_hold_changed(held: bool) -> void:
	if held:
		state = State.HELD
		_state_time = 0.0
		_lunging = false
		velocity = Vector3.ZERO
		_held_last_position = global_position
		body.hide_charge()
	elif state == State.HELD:
		state = State.MOVE
		velocity = Vector3.ZERO


## The effect moves the hero; just face the way it is carrying him.
func _process_held() -> void:
	var moved := global_position - _held_last_position
	moved.y = 0.0
	if moved.length() > 0.05:
		facing = moved.normalized()
	_held_last_position = global_position


# --- Ultimate gauge ------------------------------------------------------------

func _on_damage_dealt(target: Node, info: DamageInfo) -> void:
	if ultimate_gauge and info.fills_gauge and champion.damage_per_gauge_point > 0.0:
		ultimate_gauge.gain(info.amount / champion.damage_per_gauge_point)
	if blood != null and info.fills_gauge:
		blood.gain(champion.blood_per_hit * stats.multiplier(Stat.BLOOD_GAIN))
		var target_hp := target.get_node_or_null("Health") as Health if target else null
		if target_hp != null and target_hp.current <= 0.0:
			blood.gain(champion.blood_per_kill * stats.multiplier(Stat.BLOOD_GAIN))


# --- Blood meter: Hold Q to absorb slain Epic/Boss life force or summon equipped trophy ---

## True when pressing Q should be handled by SoulEssence absorption or the 1.5 s Blood Summon
## hold instead of firing normal Shadow Soldiers immediately.
func _intercept_q_press() -> bool:
	if blood == null or state != State.MOVE:
		return false
	if _nearby_essence != null and is_instance_valid(_nearby_essence) and not _nearby_essence.absorbed:
		_absorb_hold_time = 0.0
		_q_hold_consumed = false
		return true
	if blood.current >= blood.max_mana and GameState.get_equipped_trophy() != null:
		_blood_summon_holding = true
		_blood_hold_time = 0.0
		_q_hold_consumed = false
		return true
	return false


func _process_blood_and_essence(delta: float) -> void:
	if blood == null:
		return
	# 1. Track nearest slain Epic/Boss SoulEssence and toggle its floating pop-up prompt.
	var nearest := SoulEssence.find_nearest(get_tree(), global_position)
	if _nearby_essence != nearest:
		if _nearby_essence != null and is_instance_valid(_nearby_essence):
			_nearby_essence.set_prompt_state(false, 0.0)
		_nearby_essence = nearest
		_absorb_hold_time = 0.0

	var q_held := Input.is_action_pressed("spell_2")
	if not q_held:
		_q_hold_consumed = false

	# 2. Hold Q near a SoulEssence -> channel Absorb Life Force.
	if _nearby_essence != null and is_instance_valid(_nearby_essence) and not _nearby_essence.absorbed:
		if q_held and not _q_hold_consumed and state == State.MOVE:
			_absorb_hold_time += delta
			var ratio := clampf(_absorb_hold_time / ABSORB_HOLD_TIME, 0.0, 1.0)
			_nearby_essence.set_prompt_state(true, ratio)
			body.show_charge(Color(0.92, 0.16, 0.36), ratio)
			_set_blood_hold_ui(true, ratio, "ABSORBING %s" % _nearby_essence.entry.display_name.to_upper())
			if _absorb_hold_time >= ABSORB_HOLD_TIME:
				var trophy := _nearby_essence.absorb(self)
				_nearby_essence = null
				_absorb_hold_time = 0.0
				_q_hold_consumed = true
				body.hide_charge()
				_set_blood_hold_ui(false, 0.0, "")
				if trophy != null:
					GameState.absorb_trophy(trophy)
					Sfx.play(self, "res://assets/audio/sfx/dark_cast.wav", -4.0)
					if camera:
						camera.add_shake(0.22)
					trophy_absorbed.emit(trophy)
			return
		else:
			_absorb_hold_time = 0.0
			_nearby_essence.set_prompt_state(true, 0.0)
			if _blood_hold_ui_active and not _blood_summon_holding:
				body.hide_charge()
				_set_blood_hold_ui(false, 0.0, "")

	# 3. Hold Q for 1.5 s at full Blood with an equipped Trophy -> summon Epic/Boss & reset Blood to 0.
	if _blood_summon_holding:
		var trophy := GameState.get_equipped_trophy()
		if state != State.MOVE or trophy == null or blood.current < blood.max_mana:
			_cancel_blood_summon_hold()
			return
		if q_held and not _q_hold_consumed:
			_blood_hold_time += delta
			var hold_target := maxf(champion.blood_summon_hold_time, 0.1)
			var ratio := clampf(_blood_hold_time / hold_target, 0.0, 1.0)
			body.show_charge(Color(0.92, 0.16, 0.36), ratio)
			if _aim_indicator:
				var spot := Vector3(global_position.x, global_position.y, global_position.z) + facing * 2.4
				_aim_indicator.show_aoe(spot, 2.2, ratio, Color(0.92, 0.16, 0.36))
			_set_blood_hold_ui(true, ratio, "SUMMONING %s" % trophy.display_name.to_upper())
			if _blood_hold_time >= hold_target:
				_blood_summon_holding = false
				_blood_hold_time = 0.0
				_q_hold_consumed = true
				body.hide_charge()
				_hide_aim_indicator()
				_set_blood_hold_ui(false, 0.0, "")
				_summon_equipped_trophy(trophy)
		else:
			# Released Q early before 1.5 s: fire normal Shadow Soldiers (costs 0 Blood!).
			_cancel_blood_summon_hold()
			if not _q_hold_consumed:
				_spell_buffer = input_buffer_time
				_spell_buffer_slot = 1


func _cancel_blood_summon_hold() -> void:
	_blood_summon_holding = false
	_blood_hold_time = 0.0
	body.hide_charge()
	_hide_aim_indicator()
	_set_blood_hold_ui(false, 0.0, "")


func _set_blood_hold_ui(active: bool, progress: float, label: String) -> void:
	_blood_hold_ui_active = active
	blood_hold_changed.emit(active, progress, label)


## Spawns the equipped T2 Epic or Boss Trophy as a shadow-crimson SummonedAlly and resets Blood to 0.
func _summon_equipped_trophy(trophy: TrophyEntry) -> void:
	if trophy == null or blood == null:
		return
	blood.spend(blood.max_mana)
	var parent := get_parent()
	if parent == null:
		return
	var spot := Vector3(global_position.x, 0.0, global_position.z) + facing * 2.4
	var sd := trophy.make_summon_data()
	var ally := SummonedAlly.create(sd, trophy.body_look, self, PhysicsLayers.ENEMY, champion.blood_summon_lifetime)
	ally.bonus_vs_marked = champion.bonus_vs_marked
	ally.vfx = _on_effect_vfx
	ally.vfx_id = &"shadow_portal"
	ally.portal_radius = 1.65 if (trophy.is_final_boss or trophy.tier >= EnemyArchetype.TIER_BOSS) else 1.35
	parent.add_child(ally)
	ally.global_position = spot
	ally.facing = facing
	_on_effect_vfx(&"shadow_portal", {"stage": &"slam", "center": Vector3(global_position.x, 0.0, global_position.z)})
	_on_effect_vfx(&"shadow_portal", {"stage": &"portal", "center": spot, "radius": ally.portal_radius, "duration": 1.1})
	Sfx.play(self, "res://assets/audio/sfx/ultimate_trigger.wav", -5.0)
	if camera:
		camera.add_shake(0.35)
	trophy_summoned.emit(trophy)


func _on_damaged(_info: DamageInfo) -> void:
	if ultimate_gauge:
		ultimate_gauge.gain(champion.gauge_per_hit_taken)


func _on_ultimate_gauge_changed(current: float, max_value: float) -> void:
	ultimate_changed.emit(current, max_value)


# --- Ability visuals -------------------------------------------------------------

## Effects that name a game visual (vfx_id) hand it over here.
func _on_effect_vfx(id: StringName, data: Dictionary) -> void:
	_vfx.effect(get_parent(), id, data)


# Placeholders below stay until the Stitch effects for the ultimates exist (VX-1b).

## Both ultimates: the screen dims for the slow-motion beat (stand-in for the
## Stitch desaturation), and a flash at the hero.
func _vfx_ultimate_opening(ability: AbilityData) -> void:
	BurstEffect.ring(get_parent(), global_position, 2.0, ability.color, 0.3)
	var layer := CanvasLayer.new()
	layer.layer = 5
	var shade := ColorRect.new()
	shade.color = Color(0.03, 0.04, 0.06, 0.4)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	layer.add_child(shade)
	add_child(layer)
	var tween := layer.create_tween().set_ignore_time_scale(true)
	tween.tween_interval(ability.opening_slow_motion * 0.6)
	tween.tween_property(shade, "color:a", 0.0, ability.opening_slow_motion * 0.4)
	tween.tween_callback(layer.queue_free)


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
	if _pending_instant_vortex_slot < 0:
		body.rest()
		body.hide_charge()
	else:
		body.show_charge(Color(0.365, 0.902, 1.0), 1.0)
	body.play_dash()
	Sfx.play(self, "res://assets/audio/sfx/dash.wav", -6.0)
	_vfx.dash_start(get_parent(), self, global_position, global_position + _dash_dir * dash.distance, dash, _dash_effect_delay(dash))
	# The dash's own effect (shadow remnant, updraft...) where it started.
	if dash.start_effect:
		var ctx := caster.make_context(global_position + Vector3.UP * 0.9, _dash_dir, get_parent(), dash.color)
		ctx.on_hits = _on_dash_hits
		dash.start_effect.apply(ctx)
	if charges and dash.charge_gain > 0:
		charges.gain(float(dash.charge_gain) * stats.multiplier(Stat.WIND_GAIN))


## How long the dash's start effect waits before going off (the remnant's 0.6 s).
func _dash_effect_delay(dash: DashData) -> float:
	var delayed := dash.start_effect as DelayedEffect
	return delayed.delay if delayed else 0.6


func _process_dash(delta: float) -> void:
	var dash := champion.dash
	_set_horizontal_velocity(_dash_dir * dash.distance / dash.time)
	_afterimage_timer -= delta
	if _afterimage_timer <= 0.0:
		_afterimage_timer = 0.03
		if dash.afterimages:
			_spawn_afterimage(dash.color)
	if _state_time >= dash.time:
		_end_dash()


func _end_dash() -> void:
	state = State.MOVE
	health.invulnerable = false
	collision_mask = PhysicsLayers.WORLD | PhysicsLayers.ENEMY
	_set_horizontal_velocity(_dash_dir * _move_speed())
	if _pending_instant_vortex_slot >= 0:
		var slot := _pending_instant_vortex_slot
		_pending_instant_vortex_slot = -1
		_cast_slot = slot
		_charge_ratio = 1.0
		_release_cast()
		body.end_pose()


func _on_dash_hits(_count: int) -> void:
	if camera:
		camera.add_shake(0.15)


func _on_died(_info: DamageInfo) -> void:
	if state == State.DEAD:
		return
	state = State.DEAD
	velocity = Vector3.ZERO
	collision_layer = 0
	Engine.time_scale = 1.0
	body.set_moving(false)
	body.end_pose()
	if _katana_stance_left > 0.0:
		_katana_stance_left = 0.0
		body.set_katana_drawn(false)
	var tw := create_tween()
	tw.tween_property(body, "scale", Vector3(1.25, 0.08, 1.25), 0.22).set_ease(Tween.EASE_IN)
	died.emit()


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
	_vfx = ChampionVfx.new(champion, body)

	# A soft light that travels with the hero, so they always stand out in the dark.
	var aura := OmniLight3D.new()
	aura.light_color = Color(0.75, 0.8, 1.0).lerp(champion.primary_color, 0.25)
	aura.light_energy = 1.6
	aura.omni_range = 5.0
	aura.position = Vector3(0.0, 2.6, 0.8)
	add_child(aura)
