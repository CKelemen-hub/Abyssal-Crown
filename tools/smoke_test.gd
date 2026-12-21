extends Node
## Automated check, run without a window. Opens the champion select screen, then
## plays both champions in the training room: combo, passive, dash and its effect,
## both abilities, costs and refusals, the ultimate gauge and the ultimate.
## Prints PASS or FAIL; exit code 0 only on PASS.
## Run: Godot_console.exe --headless --path <project folder> res://tools/smoke_test.tscn
##
## It can't pass by accident: every step must reach its last line (a GDScript error
## ends a step early), and any error the engine reports during the run (script
## errors anywhere, push_error) fails it. A watchdog fails a run that gets stuck.

const PHYSICS_FPS := 60.0
## Real seconds before a stuck run is failed.
const WATCHDOG_SECONDS := 300.0
## The player's position for the tests that need every dummy out of an ultimate's reach
## (all training dummies are more than 11.5 m away from here).
const FAR_FROM_DUMMIES := Vector3(0.0, 0.0, 10.5)
## Dummy health during the Shadow Soldiers test: tough enough that the allies can't
## break one (which would log an extra kill and start a 2 s rebuild).
const SOLDIER_DUMMY_HEALTH := 500.0
## Shadow Soldiers' allies deal this much extra to marked targets (A2-Q: x1.15).
const SOLDIER_MARK_BONUS := 0.15


## Collects every error the engine reports, from any thread.
class ErrorLog extends Logger:
	var _mutex := Mutex.new()
	var _lines: Array[String] = []

	func _log_error(_function: String, file: String, line: int, code: String, rationale: String, _editor_notify: bool, error_type: int, _script_backtraces: Array[ScriptBacktrace]) -> void:
		if error_type == ERROR_TYPE_WARNING:
			return
		_mutex.lock()
		_lines.append("%s (%s:%d)" % [rationale if not rationale.is_empty() else code, file, line])
		_mutex.unlock()

	func lines() -> Array[String]:
		_mutex.lock()
		var copy: Array[String] = []
		copy.assign(_lines)
		_mutex.unlock()
		return copy


var _failures: Array[String] = []
var _errors := ErrorLog.new()
var _finished := false
var _current_step := ""
var _steps_completed := 0

# The champion under test and its training room.
var _main: Node3D
var _player: Player
var _champion: ChampionData
## TrainingDummy -> where it stood when the room loaded.
var _homes := {}
## Every [slot, reason] the player's cast_failed reported.
var _refusals: Array = []
## The first ultimate_changed the player sent, as [current, max_value].
var _first_gauge_report: Array = []
## Damage the dummies took while Shadow Soldiers' allies were out: dictionaries with
## amount, data (the ally's SummonData, null if not an ally), source, marked, frame.
var _ally_hits: Array = []


func _ready() -> void:
	OS.add_logger(_errors)
	get_tree().create_timer(WATCHDOG_SECONDS, true, false, true).timeout.connect(_on_watchdog)
	await _run_step("select screen", _test_select_screen)
	for id in [&"shadow", &"storm"]:
		GameState.select(id)
		print("-- %s --" % id)
		await _run_step(String(id), _test_champion.bind(id))
	await _run_step("camera steady on leap", _test_camera_steady_on_leap)
	await _run_step("enemy framework and player death", _test_enemy_framework_and_death)
	await _run_step("shadow soldiers leave with their summoner", _test_soldiers_leave_on_death)
	await _run_step("hollow abyss run waves", _test_hollow_abyss_run)
	for id in [&"shadow", &"storm"]:
		await _run_step("region portal to frozen alps (%s)" % id, _test_region_portal.bind(id))
	await _run_step("frozen alps progression gates", _test_frozen_alps_gates)
	await _run_step("blossom pond rim and model checks", _test_blossom_pond_and_models)
	await _run_step("veyrath blood meter and epic/boss trophies", _test_blood_trophies)
	await _run_step("ailment rules, stats and items", _test_ailment_rules)
	await _run_step("ailments, items and cleanses in play", _test_items_and_ailments_in_play)
	_finish()


# --- Select screen -----------------------------------------------------------------

func _test_select_screen() -> bool:
	print("-- select screen --")
	GameState.select(&"shadow")
	var select: CharacterSelect = load("res://game/character_select.tscn").instantiate()
	add_child(select)
	await _physics_frames(5)
	_check(select.cards.size() == 2, "select screen should show 2 champions (shows %d)" % select.cards.size())
	_check(select.selected_champion().id == &"shadow", "the last played champion should start selected")
	_check(select.cards[0].selected and not select.cards[1].selected, "only the first card should show as selected")

	select.select_card(1)
	_check(select.selected_champion().id == &"storm", "choosing the second card should select the storm champion")
	_check(select._confirm.text == "Ascend the Storm", "the button should read 'Ascend the Storm' (reads '%s')" % select._confirm.text)
	_check(select.cards[1].selected and not select.cards[0].selected, "the selected badge should move to the second card")

	select.cards[0].grab_focus()
	await _physics_frames(2)
	_check(select.cards[0].is_awake(), "a focused card should awaken")
	select.cards[0].release_focus()
	await _physics_frames(2)
	_check(not select.cards[0].is_awake(), "a card should rest again when focus leaves")
	select.queue_free()
	await _physics_frames(5)
	return true


# --- One champion in the training room -----------------------------------------------

func _test_champion(id: StringName) -> bool:
	_first_gauge_report = []
	_main = load("res://game/main.tscn").instantiate()
	# Listen to the player before it is ready: its first gauge report comes right after.
	_main.child_entered_tree.connect(_on_room_child_entered)
	add_child(_main)
	await _physics_frames(10)

	_player = _main.player
	_champion = _player.champion
	_homes.clear()
	for child in _main.get_children():
		if child is TrainingDummy:
			_homes[child] = child.global_position
	_refusals.clear()
	_player.cast_failed.connect(func(slot: int, reason: String) -> void: _refusals.append([slot, reason]))
	_check(_champion.id == id, "the training room should load the chosen champion (%s)" % _champion.id)
	_check(is_equal_approx(_player.health.max_health, _champion.max_health), "health should come from the champion (%s)" % _player.health.max_health)
	_check(_homes.size() == 5, "the training room should have 5 dummies (has %d)" % _homes.size())
	# Ignore the real mouse (it may be over the window) and aim where the test says.
	_player.set_process_input(false)
	_player._aim_with_mouse = false

	await _run_step("%s 1. first hit" % id, _step_first_hit)
	await _run_step("%s 2. full combo" % id, _step_full_combo)
	await _run_step("%s 3. dash" % id, _step_dash)
	await _run_step("%s 4. dash effect" % id, _step_dash_effect)
	await _run_step("%s 5. special (slot 0)" % id, _step_special)
	await _run_step("%s 6. cast (slot 1)" % id, _step_cast)
	await _run_step("%s 7. refused cast" % id, _step_refused_cast)
	await _run_step("%s 8. mana on hit" % id, _step_mana_on_hit)
	await _run_step("%s 9. hit stop releases" % id, _step_time_scale)
	await _run_step("%s 10. ultimate gauge" % id, _step_gauge)
	await _run_step("%s 11. ultimate" % id, _step_ultimate)
	_main.queue_free()
	await _physics_frames(5)
	return true


func _on_room_child_entered(node: Node) -> void:
	if node is Player:
		(node as Player).ultimate_changed.connect(_on_first_gauge_report)


func _on_first_gauge_report(current: float, max_value: float) -> void:
	if _first_gauge_report.is_empty():
		_first_gauge_report = [current, max_value]


# 1. The first hit of the combo.
func _step_first_hit() -> bool:
	var dummy := _dummy_at(Vector3(0, 0, -2))
	_place(Vector3(0.0, 0.0, -0.6), Vector3.FORWARD)
	await _physics_frames(5)
	_fresh(dummy)
	await _tap("attack")
	await _physics_frames(45)
	_check_damage(dummy, _champion.weapon.combo[0].damage, "first hit")
	return true


# 2. The full combo, after it resets.
func _step_full_combo() -> bool:
	var combo := _champion.weapon.combo
	var dummy := _dummy_at(Vector3(0, 0, -2))
	var attack_speed := _player._attack_speed()
	await _physics_frames(ceili(_champion.weapon.combo_reset_time / attack_speed * PHYSICS_FPS) + 10)
	dummy.health.revive()
	var combo_total := 0.0
	for step in combo:
		combo_total += step.damage
		await _tap("attack")
		await _physics_frames(ceili((step.windup + step.recovery * 0.5) / attack_speed * PHYSICS_FPS) + 2)
	await _physics_frames(60)
	_check_damage(dummy, combo_total, "full %d-hit combo" % combo.size())
	if _champion.bonus_vs_marked > 0.0:
		_check(StatusEffects.of(dummy).is_marked(), "the combo finisher should mark the dummy")
	if _player.charges:
		_check(is_equal_approx(_player.charges.current, 1.0), "a landed finisher should give 1 %s (has %s)" % [_champion.charge_name, _player.charges.current])
	dummy.health.revive()
	return true


# 3. Dash about 5 m, passing through enemies.
func _step_dash() -> bool:
	var charges_before := _player.charges.current if _player.charges else 0.0
	var start := _player.global_position
	await _tap("dash")
	await _physics_frames(30)
	var travelled := Vector2(_player.global_position.x - start.x, _player.global_position.z - start.z).length()
	_check(travelled > 4.0, "dash should travel about %.0f m (went %.2f m)" % [_champion.dash.distance, travelled])
	_check(not _player.health.invulnerable, "invulnerability should end after the dash")
	if _player.charges:
		_check(is_equal_approx(_player.charges.current, charges_before + 1.0), "a dash should give 1 %s" % _champion.charge_name)
	return true


# 4. The dash's own effect where it started (shadow remnant / updraft).
func _step_dash_effect() -> bool:
	await _physics_frames(30)
	var west := _dummy_at(Vector3(-5, 0, 0))
	_fresh(west)
	_place(Vector3(-3.6, 0.0, 0.0), Vector3.RIGHT)
	await _physics_frames(5)
	await _tap("dash")
	await _physics_frames(60)
	_check_damage(west, _dash_effect_damage(_champion.dash), _champion.dash.display_name + " effect")
	return true


# 5. Special ability (slot 0).
func _step_special() -> bool:
	await _physics_frames(20)
	if _champion.abilities[0].health_cost_fraction > 0.0:
		await _test_blood_sacrifice()
	else:
		await _test_spiraling_tempest()
	return true


# 6. Cast ability (slot 1) at the east dummy, fired from 6 m away.
func _step_cast() -> bool:
	await _physics_frames(20)
	var east := _dummy_at(Vector3(5, 0, 0))
	var cast := _champion.abilities[1]
	var effect := cast.effects[0]
	if _player.charges:
		_player.charges.spend(_player.charges.current)
	_place(Vector3(-1.0, 0.0, 0.0), Vector3.RIGHT)
	await _physics_frames(5)
	var regen := _pause_mana_regen()
	var mana_before := _player.mana.current
	if effect is BeamEffect:
		var beam := effect as BeamEffect
		var beam_damage := roundi(beam.duration / beam.tick_interval) * beam.tick_damage
		var ground_damage := roundi(beam.ground_duration / beam.ground_tick_interval) * beam.ground_tick_damage
		_fresh(east, 200.0)
		await _tap("spell_2")
		await _physics_frames(ceili((cast.cast_time + beam.duration) * PHYSICS_FPS) + 12)
		_check_damage(east, beam_damage, cast.display_name + " (beam only)")
		await _physics_frames(ceili(beam.ground_duration * PHYSICS_FPS) + 30)
		_check_damage(east, beam_damage + ground_damage, cast.display_name + " beam plus %.0f s of shocked ground" % beam.ground_duration)
	elif effect is ProjectileEffect:
		_fresh(east)
		await _tap("spell_2")
		await _physics_frames(50)
		_check_damage(east, (effect as ProjectileEffect).damage, cast.display_name)
	elif effect is SummonEffect:
		await _test_shadow_soldiers(cast, effect as SummonEffect)
	else:
		_check(false, "the smoke test has no check for a slot-1 %s yet" % effect.get_script().get_global_name())
	_check(is_equal_approx(mana_before - _player.mana.current, cast.mana_cost), "%s should cost %.0f mana (%.1f -> %.1f)" % [cast.display_name, cast.mana_cost, mana_before, _player.mana.current])
	_player.mana.regen_per_second = regen
	_fresh(east)
	return true


# 7. With no mana, a cast is refused and the display is told why.
func _step_refused_cast() -> bool:
	var cast := _champion.abilities[1]
	await _physics_frames(ceili(_player.caster.cooldown_left(1) * PHYSICS_FPS) + 5)
	_refusals.clear()
	_player.mana.current = 0.0
	await _tap("spell_2")
	await _physics_frames(5)
	_check(_refusals == [[1, "Not enough mana"]], "%s without mana should be refused (refusals: %s)" % [cast.display_name, _refusals])
	_check(_player.state != Player.State.CAST, "a refused cast should not start casting")
	return true


# 8. Basic attacks restore mana.
func _step_mana_on_hit() -> bool:
	var east := _dummy_at(Vector3(5, 0, 0))
	_player.mana.current = 0.0
	_fresh(east)
	_place(Vector3(5.0, 0.0, 1.3), Vector3.FORWARD)
	await _physics_frames(30)
	var mana_before_swing := _player.mana.current
	await _tap("attack")
	await _physics_frames(30)
	_check(_player.mana.current >= mana_before_swing + _champion.mana_on_hit, "a basic attack should restore %.0f mana (%.1f -> %.1f)" % [_champion.mana_on_hit, mana_before_swing, _player.mana.current])
	return true


# 9. Freeze-frames must always release.
func _step_time_scale() -> bool:
	_check(is_equal_approx(Engine.time_scale, 1.0), "time scale should return to 1 after hit stop (is %s)" % Engine.time_scale)
	return true


# 10. The ultimate gauge: starts empty, fills by dealing and taking damage, and the
# ultimate is refused until it is full.
func _step_gauge() -> bool:
	var gauge := _player.ultimate_gauge
	var gauge_max := _champion.ultimate_gauge_max
	_check(_player.ultimate_slot == _champion.abilities.size(), "the ultimate should use the slot after the abilities (%d)" % _player.ultimate_slot)
	_check(_first_gauge_report == [0.0, gauge_max], "the gauge should first report (0, %.0f) (reported %s)" % [gauge_max, _first_gauge_report])

	var east := _dummy_at(Vector3(5, 0, 0))
	_fresh(east)
	_place(Vector3(5.0, 0.0, 1.3), Vector3.FORWARD)
	await _physics_frames(30)
	gauge.spend(gauge.current)
	await _tap("attack")
	await _physics_frames(50)
	var dealt := east.health.max_health - east.health.current
	var per_point := _champion.damage_per_gauge_point
	_check(dealt > 0.0 and is_equal_approx(gauge.current, dealt / per_point), "dealing %.0f damage should add %.2f to the gauge, 1 per %.0f (has %.2f)" % [dealt, dealt / per_point, per_point, gauge.current])

	var before := gauge.current
	Hits.deal(_player, DamageInfo.new(1.0, Vector3.ZERO, null))
	_check(is_equal_approx(gauge.current, before + _champion.gauge_per_hit_taken), "taking a hit should add %.0f to the gauge (%.2f -> %.2f)" % [_champion.gauge_per_hit_taken, before, gauge.current])

	gauge.spend(gauge.current)
	gauge.gain(gauge_max - 1.0)
	_refusals.clear()
	await _tap("ultimate")
	await _physics_frames(5)
	_check(_refusals == [[_player.ultimate_slot, "Ultimate not ready"]], "the ultimate should be refused until the gauge is full (refusals: %s)" % [_refusals])
	_check(_player.state == Player.State.MOVE, "a refused ultimate should not start casting")
	_check(is_equal_approx(gauge.current, gauge_max - 1.0), "a refused ultimate should keep the gauge (has %.2f)" % gauge.current)
	_fresh(east)
	return true


# 11. The ultimate.
func _step_ultimate() -> bool:
	await _physics_frames(10)
	var effect := _champion.ultimate.effects[0]
	if effect is ChainDashEffect:
		await _test_chain_dash_ultimate(effect as ChainDashEffect)
	elif effect is LeapEffect:
		await _test_leap_ultimate(effect as LeapEffect)
	else:
		_check(false, "the smoke test has no check for an ultimate %s yet" % effect.get_script().get_global_name())
	_check(is_equal_approx(Engine.time_scale, 1.0), "time scale should return to 1 after %s (is %s)" % [_champion.ultimate.display_name, Engine.time_scale])
	return true


# --- Ability tests -----------------------------------------------------------------

func _test_blood_sacrifice() -> void:
	var pact := _champion.abilities[0]
	var ring := pact.effects[0] as AreaEffect
	var buff := pact.effects[1] as BuffEffect
	var dummy := _dummy_at(Vector3(0, 0, -2))
	_fresh(dummy)
	StatusEffects.of(dummy).mark(6.0)
	_place(Vector3(0.0, 0.0, 0.0), Vector3.FORWARD)
	await _physics_frames(5)
	var hp_before := _player.health.current
	await _tap("spell_1")
	await _physics_frames(30)
	_check(is_equal_approx(_player.health.current, hp_before * (1.0 - pact.health_cost_fraction)), "%s should cost %.0f%% of current health (%.1f -> %.1f)" % [pact.display_name, pact.health_cost_fraction * 100.0, hp_before, _player.health.current])
	_check_damage(dummy, ring.damage * (1.0 + _champion.bonus_vs_marked), "%s ring on a marked enemy" % pact.display_name)
	_check(is_equal_approx(_player.status.attack_speed_multiplier(), 1.0 + buff.attack_speed_bonus), "%s should give +%.0f%% attack speed (x%.2f)" % [pact.display_name, buff.attack_speed_bonus * 100.0, _player.status.attack_speed_multiplier()])
	_check(is_equal_approx(_player.status.lifesteal(), buff.lifesteal), "%s should give %.0f%% lifesteal (%.2f)" % [pact.display_name, buff.lifesteal * 100.0, _player.status.lifesteal()])
	_check(_player.caster.missing_cost(0).is_empty(), "%s should be affordable with health left" % pact.display_name)
	var hp_mid := _player.health.current
	await _tap("attack")
	await _physics_frames(20)
	_check(_player.health.current > hp_mid, "lifesteal should heal on hit (%.2f -> %.2f)" % [hp_mid, _player.health.current])
	var saved := _player.health.current
	_player.health.current = _player.health.max_health * 0.08
	_check(_player.caster.missing_cost(0) == "Health below 10%", "%s should be refused below 10%% health (got '%s')" % [pact.display_name, _player.caster.missing_cost(0)])
	_player.health.current = saved


func _test_spiraling_tempest() -> void:
	var tempest := _champion.abilities[0]
	var slam := tempest.effects[0] as AreaEffect
	var vortex := tempest.effects[1] as VortexEffect
	var dummy := _dummy_at(Vector3(0, 0, -2))
	_fresh(dummy)
	# Exactly 2 charges (dashes and the combo have already built some).
	_player.charges.spend(_player.charges.current)
	_player.charges.gain(2.0)
	_place(Vector3(0.0, 0.0, 3.0), Vector3.FORWARD)
	await _physics_frames(5)
	var regen := _pause_mana_regen()
	var mana_before := _player.mana.current
	var hp_before := dummy.health.current
	var start_z := _player.global_position.z
	await _tap("spell_1")
	await _physics_frames(60)
	_check(is_equal_approx(_player.charges.current, 0.0), "%s should spend all %s (has %s)" % [tempest.display_name, _champion.charge_name, _player.charges.current])
	_check(is_equal_approx(mana_before - _player.mana.current, tempest.mana_cost), "%s should cost %.0f mana (%.1f -> %.1f)" % [tempest.display_name, tempest.mana_cost, mana_before, _player.mana.current])
	_player.mana.regen_per_second = regen
	_check(start_z - _player.global_position.z > 2.0, "%s should lunge forward (moved %.2f m)" % [tempest.display_name, start_z - _player.global_position.z])
	var taken := hp_before - dummy.health.current
	# 2 charges power up the slam and the vortex ticks: at least slam + one tick.
	var powered := 1.0 + 2.0 * tempest.damage_per_charge
	_check(taken >= (slam.damage + vortex.tick_damage) * powered - 0.01, "the %s slam and vortex should both hurt (took %.1f)" % [tempest.display_name, taken])
	await _physics_frames(90)


## Shadow's ultimate: refused out of range, marked enemies only when any are marked,
## otherwise the nearest.
func _test_chain_dash_ultimate(chain: ChainDashEffect) -> void:
	var ult := _champion.ultimate
	var slot := _player.ultimate_slot
	var gauge := _player.ultimate_gauge
	var per_target := chain.slice_damage + chain.burst_damage

	# Out of range: refused, nothing paid.
	for dummy in _homes:
		_fresh(dummy)
	_place(FAR_FROM_DUMMIES, Vector3.FORWARD)
	await _physics_frames(10)
	_fill_gauge()
	_refusals.clear()
	await _tap("ultimate")
	await _physics_frames(5)
	_check(_refusals == [[slot, "No target in range"]], "%s with no enemy within %.0f m should be refused (refusals: %s)" % [ult.display_name, chain.search_radius, _refusals])
	_check(_player.state == Player.State.MOVE, "a refused %s should not start" % ult.display_name)
	_check(is_equal_approx(gauge.current, gauge.max_mana), "a refused %s should keep the gauge (has %.1f)" % [ult.display_name, gauge.current])

	# Two marked dummies: only they are hit, with the mark bonus.
	var marked := [_dummy_at(Vector3(0, 0, -2)), _dummy_at(Vector3(5, 0, 0))]
	for dummy in marked:
		StatusEffects.of(dummy).mark(6.0)
	_place(Vector3.ZERO, Vector3.FORWARD)
	await _physics_frames(5)
	_refusals.clear()
	await _cast_held_ultimate()
	var with_bonus := per_target * (1.0 + _champion.bonus_vs_marked)
	for dummy in _homes:
		var expected := with_bonus if marked.has(dummy) else 0.0
		_check_damage(dummy, expected, "%s with 2 marked, on the %s dummy at %s" % [ult.display_name, "marked" if marked.has(dummy) else "unmarked", _spot(dummy)])
	_check(_refusals.is_empty(), "%s with a full gauge should go off (refusals: %s)" % [ult.display_name, _refusals])
	_check(is_equal_approx(gauge.current, 0.0), "%s should empty the gauge, and its own hits should not refill it (has %.2f)" % [ult.display_name, gauge.current])

	# Nothing marked: the nearest ones, all 5 dummies here.
	await _physics_frames(60)
	await _wait_until(func() -> bool: return _player.caster.is_ready(slot), 120)
	for dummy in _homes:
		_fresh(dummy)
	_place(Vector3.ZERO, Vector3.FORWARD)
	await _physics_frames(5)
	_fill_gauge()
	await _cast_held_ultimate()
	for dummy in _homes:
		_check_damage(dummy, per_target, "%s with none marked, on the dummy at %s" % [ult.display_name, _spot(dummy)])
	_check(is_equal_approx(gauge.current, 0.0), "%s's own hits should not refill the gauge (has %.2f)" % [ult.display_name, gauge.current])
	await _physics_frames(30)
	for dummy in _homes:
		_fresh(dummy)


## Storm's ultimate: untouchable in the air, lands where he left, then a vortex that
## hurts every dummy inside its radius and none outside.
func _test_leap_ultimate(leap: LeapEffect) -> void:
	var ult := _champion.ultimate
	var gauge := _player.ultimate_gauge
	var vortex := leap.landing_effect as VortexEffect
	# From here 3 dummies stand well inside the vortex and 2 well outside it.
	var spot := Vector3(0.0, 0.0, 1.5)
	for dummy in _homes:
		_fresh(dummy, 500.0)
	_place(spot, Vector3.FORWARD)
	await _physics_frames(10)
	var floor_y := _player.global_position.y
	_fill_gauge()
	_refusals.clear()
	await _tap("ultimate")

	var peak := floor_y
	var tested_in_air := false
	var hurt_in_air := false
	var was_held := false
	for i in 180:
		await get_tree().physics_frame
		peak = maxf(peak, _player.global_position.y)
		was_held = was_held or _player.state == Player.State.HELD
		if not tested_in_air and _player.global_position.y > floor_y + 2.5:
			tested_in_air = true
			var hp_before := _player.health.current
			var landed := Hits.deal(_player, DamageInfo.new(10.0, Vector3.ZERO, null))
			hurt_in_air = landed or _player.health.current < hp_before
		if was_held and _player.state != Player.State.HELD:
			break
	_check(_refusals.is_empty(), "%s with a full gauge should go off (refusals: %s)" % [ult.display_name, _refusals])
	_check(peak > floor_y + 2.5, "%s should leap about %.1f m up (reached %.2f m)" % [ult.display_name, leap.height, peak - floor_y])
	_check(tested_in_air and not hurt_in_air, "%s: he should not be hurt while airborne" % ult.display_name)
	_check(was_held and _player.state != Player.State.HELD, "%s should give control back after landing" % ult.display_name)
	await _physics_frames(5)
	_check(absf(_player.global_position.y - floor_y) < 0.05 and _player.is_on_floor(), "%s should land back on the floor (height %.2f)" % [ult.display_name, _player.global_position.y - floor_y])
	_check(not _player.health.invulnerable, "%s: invulnerability should end on landing" % ult.display_name)
	var land := Vector2(_player.global_position.x, _player.global_position.z)

	await _physics_frames(ceili(vortex.duration * PHYSICS_FPS) + 30)
	var vortex_damage := ceili(vortex.duration / vortex.tick_interval) * vortex.tick_damage
	for dummy in _homes:
		var home: Vector3 = _homes[dummy]
		var inside := land.distance_to(Vector2(home.x, home.z)) < vortex.radius
		_check_damage(dummy, vortex_damage if inside else 0.0, "%s vortex on the dummy at %s (%s %.0f m)" % [ult.display_name, _spot(dummy), "inside" if inside else "outside", vortex.radius])
	_check(is_equal_approx(gauge.current, 0.0), "%s should empty the gauge, and its own hits should not refill it (has %.2f)" % [ult.display_name, gauge.current])
	for dummy in _homes:
		_fresh(dummy)


## Shadow's Shadow Soldiers (A2-Q). First the effect on its own, straight from her
## caster so the 14 s cooldown isn't waited out four times: shades from recent kills
## and the kill limits. Then one real cast with no kills: cost, timing, the two wolves,
## their hits and their whole 10 s life (most of the cooldown step 7 waits for). Every
## ally is gone and every dummy restored before it returns.
func _test_shadow_soldiers(cast: AbilityData, summon: SummonEffect) -> void:
	_check(is_equal_approx(cast.mana_cost, 40.0) and is_equal_approx(cast.cooldown, 14.0) and is_equal_approx(cast.cast_time, 0.3) and is_zero_approx(cast.cast_move_factor) and is_equal_approx(cast.recovery, 0.3), "%s should cost 40 mana, cool down 14 s, charge 0.3 s rooted and recover 0.3 s (%.0f mana, %.1f s, %.2f s at move x%.2f, %.2f s)" % [cast.display_name, cast.mana_cost, cast.cooldown, cast.cast_time, cast.cast_move_factor, cast.recovery])
	_check(summon.raised != null and summon.raised.display_name == "Shade" and summon.fallback != null and summon.fallback.display_name == "Shadow Wolf" and summon.count == 2 and is_equal_approx(summon.lifetime, 10.0) and not summon.fill_missing, "%s should raise up to 2 Shades (else Shadow Wolves) for 10 s, without topping up" % cast.display_name)
	var hooks := []
	for dummy: TrainingDummy in _homes:
		var hook := _on_dummy_damaged.bind(dummy)
		dummy.health.damaged.connect(hook)
		hooks.append([dummy, hook])
		_fresh(dummy, SOLDIER_DUMMY_HEALTH)
	await _soldiers_from_kills(summon)
	await _soldiers_cast(cast, summon)
	for pair in hooks:
		(pair[0] as TrainingDummy).health.damaged.disconnect(pair[1])
	for dummy in _homes:
		_fresh(dummy)
	FallenLog.clear()


## Shades rise from recent nearby kills; old or far kills give wolves instead.
func _soldiers_from_kills(summon: SummonEffect) -> void:
	var spot := Vector3(-1.0, 0.0, 0.0)
	var east := _dummy_at(Vector3(5, 0, 0))
	_place(spot, Vector3.RIGHT)
	await _physics_frames(5)

	# One kill: one shade where it fell, no wolf, and the kill is used up.
	FallenLog.clear()
	var fell := east.global_position
	_kill(east)
	_check(FallenLog.size() == 1, "a killing blow through Hits.deal should be noted in FallenLog (size %d)" % FallenLog.size())
	var summoned := Engine.get_physics_frames()
	var allies := _summon_now(summon)
	_check(allies.size() == 1 and allies[0].data == summon.raised, "Shadow Soldiers 1 kill within 8 s and 10 m should raise exactly 1 Shade and no wolf (%s)" % _describe(allies))
	if allies.size() == 1:
		_check(_flat_distance(allies[0].global_position, fell) < 0.1, "the Shade should rise where the dummy fell %s (at %s)" % [fell, allies[0].global_position])
	_check(FallenLog.size() == 0, "raising a Shade should use up its kill (size %d)" % FallenLog.size())
	_player.ultimate_gauge.spend(_player.ultimate_gauge.current)
	await _watch_soldiers_fight(summoned, "the Shade")
	_check_ally_hits(8.0, summon.raised, "the Shade")
	await _dismiss_soldiers()

	# Three kills: the nearest 2 rise (count 2), the third stays in the log.
	FallenLog.clear()
	var nearest := [_dummy_at(Vector3(0, 0, -2)), _dummy_at(Vector3(-5, 0, 0))]
	for dummy in nearest + [_dummy_at(Vector3(-1.2, 0, -6))]:
		_kill(dummy)
	_check(FallenLog.size() == 3, "3 kills should be noted in FallenLog (size %d)" % FallenLog.size())
	allies = _summon_now(summon)
	var on_kills := allies.size() == 2
	for ally in allies:
		var on_one := false
		for dummy in nearest:
			on_one = on_one or _flat_distance(ally.global_position, _homes[dummy]) < 0.1
		on_kills = on_kills and on_one and ally.data == summon.raised
	_check(on_kills, "Shadow Soldiers after 3 kills should raise 2 Shades, on the 2 nearest kills (%s)" % _describe(allies))
	_check(FallenLog.size() == 1, "raising 2 Shades should use up only their 2 kills (size %d)" % FallenLog.size())
	await _dismiss_soldiers()

	# A kill farther than 10 m: wolves, and the kill is not used.
	FallenLog.clear()
	_kill(_dummy_at(Vector3(1.2, 0, -6)))
	_place(FAR_FROM_DUMMIES, Vector3.FORWARD)
	await _physics_frames(2)
	allies = _summon_now(summon)
	_check(_all_wolves(allies, summon) and FallenLog.size() == 1, "a kill more than %.0f m away should give 2 Shadow Wolves and stay in the log (%s, log size %d)" % [summon.raise_radius, _describe(allies), FallenLog.size()])
	await _dismiss_soldiers()

	# A kill older than 8 s: wolves. Its time is moved back instead of waiting 8 s.
	FallenLog.clear()
	_place(spot, Vector3.RIGHT)
	var rebuilt := await _wait_until(func() -> bool: return east.collision_layer == PhysicsLayers.ENEMY, 180)
	_check(rebuilt, "the east dummy should rebuild itself 2 s after it broke")
	_kill(east)
	for entry in FallenLog.recent(_main, east.global_position, 1.0, 60.0):
		entry.time_msec -= int((summon.raise_window + 1.0) * 1000.0)
	allies = _summon_now(summon)
	_check(_all_wolves(allies, summon) and FallenLog.size() == 1, "a kill older than %.0f s should give 2 Shadow Wolves and stay in the log (%s, log size %d)" % [summon.raise_window, _describe(allies), FallenLog.size()])
	await _dismiss_soldiers()

	# Every dummy rebuilt (2 s after it broke), then tough again.
	var all_back := await _wait_until(_all_dummies_standing, 240)
	_check(all_back, "every broken dummy should rebuild itself")
	for dummy in _homes:
		_fresh(dummy, SOLDIER_DUMMY_HEALTH)
	FallenLog.clear()


## The real cast with no recent kills: cost and timing, two wolves beside her that
## don't block anything, their hits, and their whole life.
func _soldiers_cast(cast: AbilityData, summon: SummonEffect) -> void:
	FallenLog.clear()
	_place(Vector3(-1.0, 0.0, 0.0), Vector3.RIGHT)
	await _physics_frames(5)
	var gauge := _player.ultimate_gauge
	gauge.spend(gauge.current)
	var start := _player.global_position
	# Press the cast, then hold a move key while it charges (she should stay put).
	Input.action_press(&"spell_2")
	var frames := 0
	var allies: Array[SummonedAlly] = []
	while frames < 90 and allies.is_empty():
		await get_tree().physics_frame
		frames += 1
		if frames == 2:
			Input.action_release(&"spell_2")
		if frames >= 2 and _player.state == Player.State.CAST and not Input.is_action_pressed(&"move_down"):
			Input.action_press(&"move_down")
		allies = _allies(_main)
	Input.action_release(&"move_down")
	_ally_hits.clear()
	var released := Engine.get_physics_frames() - 1
	var cast_frames := roundi(cast.cast_time * PHYSICS_FPS)
	_check(frames >= cast_frames and frames <= cast_frames + 4, "%s should go off %.1f s after the press (went off after %.2f s)" % [cast.display_name, cast.cast_time, frames / PHYSICS_FPS])
	var drift := Vector2(_player.global_position.x - start.x, _player.global_position.z - start.z).length()
	_check(drift < 0.05, "%s should root her while it charges, even with a move key held (moved %.2f m)" % [cast.display_name, drift])
	var cooldown := _player.caster.cooldown_left(1)
	_check(cooldown > cast.cooldown - 0.1 and cooldown <= cast.cooldown, "%s should start its %.0f s cooldown (%.2f s left)" % [cast.display_name, cast.cooldown, cooldown])

	# Two wolves, 0.8 m in front of her and 1.4 m to each side.
	_check(allies.size() == 2 and allies.all(func(a: SummonedAlly) -> bool: return a.data == summon.fallback and a.look.quadruped), "%s with no recent kills should summon exactly 2 four-legged Shadow Wolves (%s)" % [cast.display_name, _describe(allies)])
	if allies.size() != 2:
		await _dismiss_soldiers()
		return
	var forward := Vector3(_player.facing.x, 0.0, _player.facing.z).normalized()
	var right := forward.cross(Vector3.UP).normalized()
	var placed := []
	var placed_ok := true
	for ally in allies:
		var offset := ally.global_position - _player.global_position
		placed.append(Vector2(offset.dot(forward), offset.dot(right)))
		placed_ok = placed_ok and absf(offset.dot(forward) - 0.8) < 0.15 and absf(absf(offset.dot(right)) - 1.4) < 0.15
	_check(placed_ok and placed[0].y * placed[1].y < 0.0, "the wolves should stand about 0.8 m in front of her and 1.4 m to each side (forward, side: %s)" % [placed])

	# Nothing collides with them: no layer, PLAYER/ENEMY queries miss them, she walks through.
	var found_one := false
	var layers_off := true
	for ally in allies:
		layers_off = layers_off and ally.collision_layer == 0
		var found := MeleeArc.query(_main.get_world_3d(), ally.global_position + Vector3.UP * 0.5, Vector3.FORWARD, 1.2, 360.0, PhysicsLayers.PLAYER | PhysicsLayers.ENEMY)
		found_one = found_one or found.any(func(b: Node3D) -> bool: return b is SummonedAlly)
	_check(layers_off and not found_one, "summoned allies should have no collision layer, so PLAYER and ENEMY queries never find them")
	var wolf := allies[0] if placed[0].y > 0.0 else allies[1]
	var through := (wolf.global_position - _player.global_position) * Vector3(1.6, 0.0, 1.6)
	var bump := KinematicCollision3D.new()
	var blocked := _player.test_move(_player.global_transform.translated(Vector3.UP * 0.1), through, bump) and bump.get_collider() is SummonedAlly
	_check(not blocked, "she should walk straight through a summoned wolf")

	# Recovery, then the wolves rise and fight.
	var recovering := 0
	while _player.state == Player.State.CAST and recovering < 60:
		await get_tree().physics_frame
		recovering += 1
	_check(absi(recovering - roundi(cast.recovery * PHYSICS_FPS)) <= 3, "%s should recover for %.1f s (recovered after %.2f s)" % [cast.display_name, cast.recovery, recovering / PHYSICS_FPS])
	var expired := []
	var watched := []
	for ally in allies:
		ally.expired.connect(func(a: SummonedAlly) -> void: expired.append([Engine.get_physics_frames(), a.is_leaving()]))
		watched.append(ally)
	allies.clear()
	await _watch_soldiers_fight(released, "the Shadow Wolves")

	# Their life: they leave at 10 s (expired, is_leaving) and are freed about 0.75 s later.
	var freed_frame := -1
	for i in ceili((summon.lifetime + 2.0) * PHYSICS_FPS):
		if watched.all(func(a: Variant) -> bool: return not is_instance_valid(a)):
			freed_frame = Engine.get_physics_frames()
			break
		await get_tree().physics_frame
	_check(expired.size() == 2 and expired.all(func(e: Array) -> bool: return e[1]), "each wolf should send expired once as it starts to leave, with is_leaving() true (%s)" % [expired])
	if expired.size() == 2:
		var lived: float = (maxi(expired[0][0], expired[1][0]) - released) / PHYSICS_FPS
		_check(absf(lived - 10.0) < 0.1, "the wolves should start to leave at 10 s (left at %.2f s)" % lived)
		var fading: float = (freed_frame - maxi(expired[0][0], expired[1][0])) / PHYSICS_FPS
		_check(freed_frame > 0 and fading > 0.6 and fading < 1.0, "the wolves should be freed about 0.75 s after they start to leave (%s)" % ("%.2f s" % fading if freed_frame > 0 else "not freed"))
	_check_ally_hits(6.0, summon.fallback, "the Shadow Wolves")
	_check(is_zero_approx(gauge.current), "the wolves' hits over their whole life should not fill the ultimate gauge (has %.2f)" % gauge.current)
	await _dismiss_soldiers()


## Waits for the allies' first hit, which must come after they have risen and must not
## mark; then marks every dummy and waits for a hit on a marked one. Their damage is
## checked afterwards with _check_ally_hits().
func _watch_soldiers_fight(summoned_frame: int, what: String) -> void:
	var gauge_before := _player.ultimate_gauge.current
	var rise := SummonedAlly.RISE_DELAY + SummonedAlly.RISE_TIME
	var fought := await _wait_until(func() -> bool: return not _ally_hits.is_empty(), 240)
	_check(fought, "%s should fight the dummies once risen" % what)
	if not fought:
		return
	var first_after: float = (_ally_hits[0]["frame"] - summoned_frame) / PHYSICS_FPS
	_check(absf(rise - 0.67) < 0.02 and first_after >= rise - 1.0 / PHYSICS_FPS, "%s should rise for about 0.67 s before fighting (rise %.2f s, first hit after %.2f s)" % [what, rise, first_after])
	await _physics_frames(1)
	var any_marked := false
	for dummy in _homes:
		any_marked = any_marked or StatusEffects.of(dummy).is_marked()
	_check(not any_marked, "hits by %s should not apply Shadow Mark" % what)
	for dummy in _homes:
		StatusEffects.of(dummy).mark(6.0)
	var on_marked := await _wait_until(func() -> bool: return _ally_hits.any(func(h: Dictionary) -> bool: return h["marked"]), 240)
	_check(on_marked, "%s should also hit a marked dummy" % what)
	_check(is_equal_approx(_player.ultimate_gauge.current, gauge_before), "hits by %s should not fill the ultimate gauge (%.2f -> %.2f)" % [what, gauge_before, _player.ultimate_gauge.current])
	for dummy in _homes:
		StatusEffects.of(dummy).clear_mark()


## Every hit in _ally_hits came from an ally with `data` and dealt `base`, or `base`
## x1.15 on a marked dummy; at least one of each was seen.
func _check_ally_hits(base: float, data: SummonData, what: String) -> void:
	var wrong: Array[String] = []
	var plain := 0
	var marked := 0
	for hit in _ally_hits:
		var want: float = base * (1.0 + SOLDIER_MARK_BONUS) if hit["marked"] else base
		if hit["data"] != data or not is_equal_approx(hit["amount"], want):
			wrong.append("%.2f from %s%s" % [hit["amount"], hit["source"], " (marked)" if hit["marked"] else ""])
		elif hit["marked"]:
			marked += 1
		else:
			plain += 1
	_check(wrong.is_empty() and plain > 0 and marked > 0, "%s should hit through Hits.deal as the ally for %.0f, or %.1f on marked targets (%d plain and %d marked hits; wrong: %s)" % [what, base, base * (1.0 + SOLDIER_MARK_BONUS), plain, marked, wrong])


func _on_dummy_damaged(info: DamageInfo, dummy: TrainingDummy) -> void:
	var ally := info.source as SummonedAlly
	_ally_hits.append({"amount": info.amount, "data": ally.data if ally else null, "source": str(info.source), "marked": StatusEffects.of(dummy).is_marked(), "frame": Engine.get_physics_frames()})


## Shadow Soldiers' effect, straight from her caster (no cast, cost or cooldown), the
## way a cast would use it. Returns the allies in the room.
func _summon_now(summon: SummonEffect) -> Array[SummonedAlly]:
	var ctx := _player.caster.make_context(_player.global_position + Vector3.UP, _player.facing, _main, _champion.abilities[1].color)
	summon.apply(ctx)
	_ally_hits.clear()
	return _allies(_main)


## Sends every ally away and waits until they are freed.
func _dismiss_soldiers() -> void:
	for ally in _allies(_main):
		ally.dismiss()
	var gone := await _wait_until(func() -> bool: return _allies(_main).is_empty(), 90)
	_check(gone, "dismissed allies should be freed within 1.5 s")


## Shadow Soldiers' allies leave as soon as their summoner dies (in a room of their own,
## since she can't get up again).
func _test_soldiers_leave_on_death() -> bool:
	print("-- shadow soldiers leave with their summoner (A2-Q) --")
	GameState.select(&"shadow")
	var main: Node3D = load("res://game/main.tscn").instantiate()
	add_child(main)
	await _physics_frames(5)
	var player: Player = main.player
	var summon := player.champion.abilities[1].effects[0] as SummonEffect
	_check(summon != null, "shadow's slot 1 should be a SummonEffect")
	if summon:
		FallenLog.clear()
		summon.apply(player.caster.make_context(player.global_position + Vector3.UP, player.facing, main, Color.WHITE))
		var allies := _allies(main)
		await _physics_frames(45)
		_check(allies.size() == 2 and not allies.any(func(a: SummonedAlly) -> bool: return a.is_leaving()), "2 wolves should be out and fighting before she falls (%s)" % _describe(allies))
		Hits.deal(player, DamageInfo.new(player.health.max_health + 100.0))
		await _physics_frames(1)
		_check(player.state == Player.State.DEAD and allies.all(func(a: SummonedAlly) -> bool: return a.is_leaving()), "her allies should start to leave on the physics frame after she falls")
	main.queue_free()
	await _physics_frames(3)
	FallenLog.clear()
	return true


# --- Helpers -----------------------------------------------------------------------

## Runs one step. A step returns true from its last line; a GDScript error ends the
## function early and it returns null instead, which fails the run.
func _run_step(step_name: String, step: Callable) -> void:
	var outer := _current_step
	_current_step = step_name
	var finished: Variant = await step.call()
	_current_step = outer
	if finished is bool and finished:
		_steps_completed += 1
	else:
		_check(false, "step '%s' stopped before its end (see the SCRIPT ERROR above)" % step_name)


## Presses the ultimate and waits until the effect holding the player lets go.
func _cast_held_ultimate() -> void:
	await _tap("ultimate")
	await _wait_until(func() -> bool: return _player.state == Player.State.HELD, 90)
	await _wait_until(func() -> bool: return _player.state != Player.State.HELD, 300)
	await _physics_frames(10)


func _fill_gauge() -> void:
	_player.ultimate_gauge.gain(_player.ultimate_gauge.max_mana)


## Stops mana refilling so a cost can be measured exactly. Returns the old rate.
func _pause_mana_regen() -> float:
	var regen := _player.mana.regen_per_second
	_player.mana.regen_per_second = 0.0
	return regen


func _dash_effect_damage(dash: DashData) -> float:
	var effect := dash.start_effect
	if effect is DelayedEffect:
		effect = (effect as DelayedEffect).effect
	return (effect as AreaEffect).damage if effect is AreaEffect else 0.0


func _check_damage(dummy: TrainingDummy, expected: float, what: String) -> void:
	var taken := dummy.health.max_health - dummy.health.current
	_check(is_equal_approx(taken, expected), "%s should deal %.2f (dealt %.2f)" % [what, expected, taken])


## Full health, no mark. `max_health` above 0 makes it tougher than usual.
func _fresh(dummy: TrainingDummy, max_health := 0.0) -> void:
	dummy.health.max_health = max_health if max_health > 0.0 else dummy.max_health
	dummy.health.revive()
	StatusEffects.of(dummy).clear_mark()


func _place(spot: Vector3, direction: Vector3) -> void:
	_player.global_position = spot
	_player.velocity = Vector3.ZERO
	_player.facing = direction


## Where `dummy` stood when the room loaded, as "(x, z)" for messages.
func _spot(dummy: TrainingDummy) -> String:
	var home: Vector3 = _homes[dummy]
	return "(%.1f, %.1f)" % [home.x, home.z]


## A killing blow from the player, through Hits.deal (so FallenLog notes it).
func _kill(dummy: TrainingDummy) -> void:
	Hits.deal(dummy, DamageInfo.new(999.0, Vector3.ZERO, _player))


## Every summoned ally in `room` that hasn't been freed yet (leaving ones too).
func _allies(room: Node) -> Array[SummonedAlly]:
	var found: Array[SummonedAlly] = []
	for child in room.get_children():
		if child is SummonedAlly and not child.is_queued_for_deletion():
			found.append(child)
	return found


func _all_wolves(allies: Array[SummonedAlly], summon: SummonEffect) -> bool:
	return allies.size() == 2 and allies.all(func(a: SummonedAlly) -> bool: return a.data == summon.fallback)


func _all_dummies_standing() -> bool:
	for dummy: TrainingDummy in _homes:
		if dummy.health.is_dead or dummy.collision_layer != PhysicsLayers.ENEMY:
			return false
	return true


## "[Shade at (x, z), ...]" for messages.
func _describe(allies: Array[SummonedAlly]) -> String:
	var parts: Array[String] = []
	for ally in allies:
		parts.append("%s at (%.1f, %.1f)" % [ally.data.display_name, ally.global_position.x, ally.global_position.z])
	return "[%s]" % ", ".join(parts)


func _flat_distance(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


## The dummy that started at `spot` when the room loaded.
func _dummy_at(spot: Vector3) -> TrainingDummy:
	for dummy in _homes:
		if (_homes[dummy] as Vector3).distance_to(spot) < 0.5:
			return dummy
	return null


func _tap(action: StringName) -> void:
	Input.action_press(action)
	await _physics_frames(2)
	Input.action_release(action)


func _physics_frames(count: int) -> void:
	for i in count:
		await get_tree().physics_frame


func _test_camera_steady_on_leap() -> bool:
	print("-- camera steady on leap (C-1) --")
	var target := Node3D.new()
	add_child(target)
	target.global_position = Vector3.ZERO
	var cam := FollowCamera.new()
	cam.target = target
	add_child(cam)
	await _physics_frames(2)
	var base_y := cam.global_position.y
	target.global_position = Vector3(0.0, 3.5, 0.0)
	await _physics_frames(20)
	_check(absf(cam.global_position.y - base_y) < 0.05, "camera y should stay steady during a 3.5 m leap (was %.2f, now %.2f)" % [base_y, cam.global_position.y])
	cam.queue_free()
	target.queue_free()
	await _physics_frames(2)
	return true


func _test_enemy_framework_and_death() -> bool:
	print("-- enemy framework & player death (B-1) --")
	var jugg := HollowAbyssRoster.make_juggernaut()
	_check(jugg.abilities_for_tier(1).size() == 1, "T1 Normal should have 1 ability (basic only)")
	_check(jugg.abilities_for_tier(2).size() == 2, "T2 Epic should have 2 abilities (basic + skill 1)")
	_check(jugg.abilities_for_tier(3).size() == 3, "T3 Boss should have 3 abilities (basic + skill 1 + skill 2)")
	var boss := HollowAbyssRoster.make_hollow_sovereign()
	_check(boss.all_abilities().size() == 9, "Hollow Sovereign should inherit all 9 abilities from 3 archetypes (has %d)" % boss.all_abilities().size())

	var alps_b := FrozenAlpsRoster.make_berserker()
	var alps_a := FrozenAlpsRoster.make_archer()
	var alps_r := FrozenAlpsRoster.make_relic_caller()
	var alps_boss := FrozenAlpsRoster.make_black_ice_matriarch()
	_check(alps_b.model_scene != null and alps_a.model_scene != null and alps_r.model_scene != null and alps_boss.model_scene != null, "Frozen Alps roster should load all 4 mob GLB model scenes")
	_check(alps_boss.all_abilities().size() == 9, "Black-Ice Matriarch should inherit all 9 abilities from 3 Frozen Alps archetypes (has %d)" % alps_boss.all_abilities().size())

	GameState.select(&"shadow")
	var main: Node3D = load("res://game/main.tscn").instantiate()
	add_child(main)
	await _physics_frames(5)
	var player: Player = main.get_node("Player")
	player.global_position = Vector3(0.0, 0.0, 4.0)

	var enemy := Enemy.from_archetype(jugg, EnemyArchetype.TIER_EPIC, player)
	main.add_child(enemy)
	enemy.global_position = Vector3(0.0, 0.0, 2.2)
	await _physics_frames(3)
	_check(enemy.caster.abilities.size() == 2, "spawned T2 enemy should load 2 abilities into AbilityCaster")

	var start_hp := player.health.current
	var hurt := await _wait_until(func() -> bool: return player.health.current < start_hp, 180)
	_check(hurt, "fighting enemy should attack and damage the player (hp %.1f -> %.1f)" % [start_hp, player.health.current])

	var enemy_died := [false]
	enemy.died.connect(func(_e: Enemy) -> void: enemy_died[0] = true)
	Hits.deal(enemy, DamageInfo.new(999.0, Vector3.ZERO, player))
	await _physics_frames(3)
	_check(enemy_died[0], "killing an enemy should emit Enemy.died")

	var player_died := [false]
	player.died.connect(func() -> void: player_died[0] = true)
	Hits.deal(player, DamageInfo.new(player.health.max_health + 100.0))
	await _physics_frames(3)
	_check(player_died[0] and player.state == Player.State.DEAD, "fatal damage should put player in State.DEAD and emit Player.died")

	main.queue_free()
	await _physics_frames(3)
	return true


func _test_hollow_abyss_run() -> bool:
	print("-- hollow abyss connected 4-zone map & gauntlet (B-2 / Q-4) --")
	GameState.select(&"shadow")
	var run: Node3D = load("res://game/hollow_abyss.tscn").instantiate()
	add_child(run)
	await _physics_frames(5)
	_check(run.alive_enemies.size() >= 8, "Hollow Abyss open zones should spawn 8 enemies across the Corridor packs (alive %d)" % run.alive_enemies.size())
	_check(HollowAbyssMap.in_gauntlet_trigger(HollowAbyssMap.SOUTH_TRIGGER), "south rune circle should trigger the Gauntlet Room")
	var east_gate: Node = run.map.get_node_or_null("GauntletEastSeal")
	if east_gate is Node3D:
		_check((east_gate as Node3D).visible, "Gauntlet Room east exit should start sealed before Wave 2 is cleared")
	# Step onto the south rune circle in the Gauntlet Room to start Wave 1.
	run.player.global_position = HollowAbyssMap.SOUTH_TRIGGER
	await _physics_frames(5)
	_check(run.archive_started and run.gauntlet_wave == 1, "stepping on the Gauntlet Room south rune circle should start Gauntlet Wave 1")
	var w1: Array = run._gauntlet_enemies.duplicate()
	for e in w1:
		Hits.deal(e, DamageInfo.new(999.0, Vector3.ZERO, run.player))
	var reached_w2 := await _wait_until(func() -> bool: return run.gauntlet_wave == 2 and not run._gauntlet_enemies.is_empty(), 150)
	_check(reached_w2, "clearing Gauntlet Wave 1 should spawn Wave 2 with the T3 Mini-Boss")
	var w2: Array = run._gauntlet_enemies.duplicate()
	for e in w2:
		Hits.deal(e, DamageInfo.new(999.0, Vector3.ZERO, run.player))
	var cleared := await _wait_until(func() -> bool: return run.archive_cleared, 150)
	_check(cleared, "clearing Gauntlet Wave 2 should open the path east to the Boss Arena")
	# Close the UpgradePicker popup (which pauses the tree) before walking into the Boss Arena.
	for child in run.get_children():
		if child is UpgradePicker:
			child.queue_free()
	get_tree().paused = false
	# Walk into the Boss Arena to verify the encounter & arena seal trigger.
	run.player.global_position = HollowAbyssMap.ARENA_CENTER
	await _physics_frames(5)
	_check(run.boss_started, "entering the Boss Arena should start the boss encounter and seal the arena")
	run.queue_free()
	await _physics_frames(3)
	return true


# --- GP-01: Hollow Abyss victory portal -> Frozen Alps ------------------------------

## Loads the Hollow Abyss for `id` with a scene-change recorder in place of the
## real change. Returns [run, scene_changes: Array].
func _portal_run(id: StringName, hook_result := OK) -> Array:
	GameState.select(id)
	GameState.cancel_region_transition()
	var run: Node3D = load("res://game/hollow_abyss.tscn").instantiate()
	var changes: Array = []
	run.change_scene_hook = func(path: String) -> int:
		changes.append(path)
		return hook_result
	add_child(run)
	await _physics_frames(5)
	return [run, changes]


## Kills The Hollow Sovereign through the real boss path (gauntlet marked won).
func _defeat_portal_boss(run: Node3D) -> void:
	for e in run.alive_enemies.duplicate():
		if is_instance_valid(e):
			e.queue_free()
	run.alive_enemies.clear()
	run.archive_started = true
	run.archive_cleared = true
	run.map.set_boss_path_open(true)
	run.player.global_position = HollowAbyssMap.ARENA_CENTER + Vector3(-6.0, 0.0, 0.0)
	await _physics_frames(3)
	# Veyrath's boss comic (CS-02) holds the Sovereign back: skip it, as Esc/B would.
	for child in run.get_children():
		if child.get_script() != null and String(child.get_script().resource_path).ends_with("boss_comic.gd"):
			child._finish()
	await _physics_frames(3)
	var boss: Enemy = run._boss_enemy
	if boss != null:
		Hits.deal(boss, DamageInfo.new(99999.0, Vector3.ZERO, run.player))
	await _wait_until(func() -> bool: return run.victory, 60)


func _test_region_portal(id: StringName) -> bool:
	print("-- GP-01 region portal (%s) --" % id)
	var events: Array = []
	var on_event := func(source: StringName, destination: StringName, champion_id: StringName) -> void:
		events.append([source, destination, champion_id])
	GameState.region_transition_started.connect(on_event)

	# 1. Locked: no entry before the boss falls, even standing on the portal.
	var setup: Array = await _portal_run(id)
	var run: Node3D = setup[0]
	var changes: Array = setup[1]
	var portal := run.map.get_node_or_null("RegionPortal") as Node3D
	_check(portal != null and run.get_node_or_null("Map/RegionPortal/RegionPortalTrigger") != null, "%s: the portal trigger should sit on the map's RegionPortal marker" % id)
	_check(not run.try_enter_portal(run.player), "%s: the portal should refuse entry before The Hollow Sovereign falls" % id)
	run.player.global_position = HollowAbyssMap.REGION_PORTAL_SPOT
	await _physics_frames(6)
	_check(changes.is_empty() and events.is_empty() and not run.transition_started, "%s: standing on the locked portal should not transfer" % id)

	# 2. Boss defeat opens it; invalid actors are refused.
	await _defeat_portal_boss(run)
	_check(run.victory and run.portal_open and portal != null and portal.visible, "%s: defeating The Hollow Sovereign should open and show the portal" % id)
	var intruder := Enemy.from_archetype(HollowAbyssRoster.make_wraith(), EnemyArchetype.TIER_NORMAL, run.player)
	run.add_child(intruder)
	var stray := CharacterBody3D.new()
	stray.collision_layer = PhysicsLayers.PLAYER
	run.add_child(stray)
	_check(not run.try_enter_portal(intruder) and not run.try_enter_portal(stray) and not run.try_enter_portal(null),
		"%s: enemies, other player-layer bodies (companions, summons) and null should be refused" % id)
	intruder.queue_free()
	stray.queue_free()

	# 3. Two callbacks in the same frame: exactly one transfer.
	var first: bool = run.try_enter_portal(run.player)
	var second: bool = run.try_enter_portal(run.player)
	run._on_portal_body_entered(run.player)
	await _physics_frames(3)
	_check(first and not second, "%s: the first portal callback should be accepted and the second refused" % id)
	_check(changes.size() == 1 and changes[0] == run.FROZEN_ALPS_SCENE, "%s: one deferred change to the Frozen Alps scene (got %s)" % [id, str(changes)])
	_check(events.size() == 1 and events[0] == [&"hollow_abyss", &"frozen_alps", id], "%s: one transition event with source, destination and champion ID (got %s)" % [id, str(events)])
	_check(GameState.champion.id == id, "%s: GameState should keep the champion for the next region" % id)

	# 4. Arrival: the Frozen Alps reads the transition once and starts at the waypoint.
	var alps: Node3D = load("res://game/frozen_alps.tscn").instantiate()
	add_child(alps)
	await _physics_frames(5)
	var p: Vector3 = alps.player.global_position
	var waypoint := FrozenAlpsMap.ENTRY_CENTER + Vector3(0.0, 0.0, 0.4)
	var ray := PhysicsRayQueryParameters3D.create(p + Vector3.UP * 3.0, p + Vector3.DOWN * 3.0, PhysicsLayers.WORLD)
	var floor_hit := alps.get_world_3d().direct_space_state.intersect_ray(ray)
	_check(alps.arrived_from == &"hollow_abyss" and alps.player.champion.id == id, "%s: the Frozen Alps should know the player came from the Hollow Abyss with the same champion" % id)
	_check(_flat_distance(p, waypoint) <= 2.5 and not floor_hit.is_empty() and not FrozenAlpsMap.in_gauntlet_trigger(p) and not FrozenAlpsMap.in_boss_arena(p),
		"%s: arrival should be on the floor at the outpost waypoint, outside every encounter trigger (at %s)" % [id, str(p)])
	_check(GameState.arrival_source.is_empty(), "%s: the arrival should be consumed once" % id)
	alps.queue_free()
	run.queue_free()
	await _physics_frames(3)

	# 5. Restart, then the overlap path.
	setup = await _portal_run(id)
	run = setup[0]
	changes = setup[1]
	_check(not run.portal_open and not run.transition_started, "%s: a restarted run should start with the portal locked and the guard reset" % id)
	await _defeat_portal_boss(run)
	await _physics_frames(2)
	run.player.global_position = HollowAbyssMap.REGION_PORTAL_SPOT
	var walked_in := await _wait_until(func() -> bool: return changes.size() == 1, 30)
	await _physics_frames(6)
	_check(walked_in and changes.size() == 1, "%s: walking onto the open portal should transfer exactly once (changes %d)" % [id, changes.size()])
	run.queue_free()
	await _physics_frames(3)

	# 6. A failed scene change re-arms the portal; player death locks it again.
	setup = await _portal_run(id, ERR_CANT_OPEN)
	run = setup[0]
	changes = setup[1]
	await _defeat_portal_boss(run)
	var failed_ok: bool = run.try_enter_portal(run.player)
	await _physics_frames(2)
	_check(failed_ok and changes.size() == 1 and not run.transition_started and GameState.arrival_source.is_empty(), "%s: a failed scene change should reset the guard and drop the pending arrival" % id)
	Hits.deal(run.player, DamageInfo.new(999999.0, Vector3.ZERO, run))
	var died := await _wait_until(func() -> bool: return run.player.state == Player.State.DEAD, 60)
	_check(died and not run.portal_open and not run.transition_started and not run.try_enter_portal(run.player), "%s: a dead player should not enter, and death should lock the portal and reset the guard" % id)

	GameState.region_transition_started.disconnect(on_event)
	GameState.cancel_region_transition()
	run.queue_free()
	await _physics_frames(3)
	return true


func _test_frozen_alps_gates() -> bool:
	print("-- GP-01 frozen alps progression gates --")
	GameState.select(&"storm")
	GameState.cancel_region_transition()
	var run: Node3D = load("res://game/frozen_alps.tscn").instantiate()
	add_child(run)
	await _physics_frames(5)
	_check(run.arrived_from.is_empty(), "opening the Frozen Alps directly (F shortcut) should not count as a portal arrival")
	_check(not run.gauntlet_started and not run.boss_started, "the Frozen Alps should start with no encounter running")
	# The boss must not start before the gauntlet is won.
	run.player.global_position = FrozenAlpsMap.BOSS_SPAWN
	await _physics_frames(5)
	_check(not run.boss_started, "the Black-Ice Citadel boss should stay locked until the gauntlet is cleared")
	run.player.global_position = FrozenAlpsMap.GAUNTLET_CENTER
	await _physics_frames(5)
	_check(run.gauntlet_started and run.gauntlet_wave == 1, "the gauntlet trigger should seal the courtyard and start Wave 1")
	for e in run._gauntlet_enemies.duplicate():
		Hits.deal(e, DamageInfo.new(99999.0, Vector3.ZERO, run.player))
	var w2 := await _wait_until(func() -> bool: return run.gauntlet_wave == 2 and not run._gauntlet_enemies.is_empty(), 150)
	_check(w2 and not run.gauntlet_cleared, "clearing Wave 1 should spawn Wave 2 without opening the citadel")
	for e in run._gauntlet_enemies.duplicate():
		Hits.deal(e, DamageInfo.new(99999.0, Vector3.ZERO, run.player))
	var cleared := await _wait_until(func() -> bool: return run.gauntlet_cleared, 150)
	_check(cleared, "clearing Wave 2 should open the path to the Black-Ice Citadel")
	for child in run.get_children():
		if child is UpgradePicker:
			child.queue_free()
	get_tree().paused = false
	run.player.global_position = FrozenAlpsMap.BOSS_SPAWN + Vector3(-6.0, 0.0, 0.0)
	await _physics_frames(5)
	_check(run.boss_started and run._boss_enemy != null, "entering the citadel after the gauntlet should start the Black-Ice Matriarch")
	Hits.deal(run._boss_enemy, DamageInfo.new(99999.0, Vector3.ZERO, run.player))
	var won := await _wait_until(func() -> bool: return run.victory, 60)
	_check(won and run.run_over, "defeating the Black-Ice Matriarch should clear the Frozen Alps")
	run.queue_free()
	await _physics_frames(3)
	return true


func _test_blossom_pond_and_models() -> bool:
	print("-- blossom pond rim & model checks (Q-1 / S-08 / E-2) --")
	_check(BlossomPond.POND_RADIUS > 10.0 and BlossomPond.DUMMY_SPOTS.size() == 5, "BlossomPond room API constants should be defined (radius %.1f, %d dummy spots)" % [BlossomPond.POND_RADIUS, BlossomPond.DUMMY_SPOTS.size()])
	var all_props_ok := true
	for prop_id in HollowAbyssProps.IDS:
		all_props_ok = all_props_ok and HollowAbyssProps.has_model(prop_id)
	all_props_ok = all_props_ok and HollowAbyssProps.has_model(&"stone_pillar", &"broken")
	_check(all_props_ok, "all 15 Hollow Abyss E-2 prop models + broken pillar variant should be exported")

	GameState.select(&"shadow")
	var main: Node3D = load("res://game/main.tscn").instantiate()
	add_child(main)
	await _physics_frames(5)
	var player: Player = main.player
	_check(player.champion.model_scene != null, "Shadow champion model_scene should load cleanly (S-08)")
	# Push player outward against the rim wall and verify they stay inside POND_RADIUS + 0.6 m.
	player.global_position = Vector3(BlossomPond.POND_RADIUS - 0.8, 0.0, 0.0)
	Input.action_press(&"move_right")
	await _physics_frames(45)
	Input.action_release(&"move_right")
	var dist := Vector2(player.global_position.x, player.global_position.z).length()
	_check(dist <= BlossomPond.POND_RADIUS + 0.6, "BlossomPond rim wall should keep the player inside the arena (at %.2f m, radius %.2f m)" % [dist, BlossomPond.POND_RADIUS])
	main.queue_free()
	await _physics_frames(3)
	return true


func _test_blood_trophies() -> bool:
	print("-- veyrath blood meter & epic/boss trophies --")
	GameState.clear_trophies()
	GameState.select(&"shadow")
	var main: Node3D = load("res://game/main.tscn").instantiate()
	add_child(main)
	await _physics_frames(5)
	var player: Player = main.player
	_check(player.blood != null and is_equal_approx(player.blood.max_mana, 100.0) and is_equal_approx(player.blood.current, 0.0),
		"Veyrath should start with a 0/100 Blood meter")

	# 1. Killing a T1 Normal enemy must NOT leave a SoulEssence.
	var jugg := HollowAbyssRoster.make_juggernaut()
	var t1 := Enemy.from_archetype(jugg, EnemyArchetype.TIER_NORMAL, player)
	main.add_child(t1)
	t1.global_position = Vector3(0.0, 0.0, 2.0)
	await _physics_frames(2)
	Hits.deal(t1, DamageInfo.new(999.0, Vector3.ZERO, player))
	await _physics_frames(3)
	_check(SoulEssence.find_nearest(get_tree(), Vector3(0.0, 0.0, 2.0), 5.0) == null,
		"T1 Normal enemy death should NOT spawn a SoulEssence")
	_check(player.blood.current > 0.0, "slaying an enemy should fill Veyrath's Blood meter (now %.1f)" % player.blood.current)

	# 2. Killing a T2 Epic enemy DOES spawn a SoulEssence; holding Q absorbs it.
	var t2 := Enemy.from_archetype(jugg, EnemyArchetype.TIER_EPIC, player)
	main.add_child(t2)
	t2.global_position = Vector3(0.0, 0.0, 2.2)
	player.global_position = Vector3(0.0, 0.0, 0.5)
	await _physics_frames(2)
	Hits.deal(t2, DamageInfo.new(999.0, Vector3.ZERO, player))
	await _physics_frames(3)
	var epic_soul := SoulEssence.find_nearest(get_tree(), player.global_position, 5.0)
	_check(epic_soul != null and epic_soul.entry.tier == EnemyArchetype.TIER_EPIC,
		"T2 Epic enemy death should spawn a SoulEssence")

	var absorbed_list: Array[TrophyEntry] = []
	player.trophy_absorbed.connect(func(e: TrophyEntry) -> void: absorbed_list.append(e))
	Input.action_press(&"spell_2")
	await _physics_frames(46) # > 0.65 s absorb hold
	Input.action_release(&"spell_2")
	await _physics_frames(3)
	_check(absorbed_list.size() == 1 and GameState.absorbed_trophies.size() == 1 and GameState.get_equipped_trophy() != null,
		"holding Q near T2 Epic essence should absorb and equip it as a Blood Trophy")

	# 3. Killing a Final Boss spawns a Boss SoulEssence; absorbing adds a 2nd trophy & we can equip it.
	var boss_data := HollowAbyssRoster.make_hollow_sovereign()
	var boss := Enemy.from_boss(boss_data, player)
	main.add_child(boss)
	boss.global_position = Vector3(0.0, 0.0, 2.2)
	await _physics_frames(2)
	Hits.deal(boss, DamageInfo.new(999.0, Vector3.ZERO, player))
	await _physics_frames(3)
	var boss_soul := SoulEssence.find_nearest(get_tree(), player.global_position, 5.0)
	_check(boss_soul != null and boss_soul.entry.is_final_boss, "Boss death should spawn a Boss SoulEssence")
	Input.action_press(&"spell_2")
	await _physics_frames(46)
	Input.action_release(&"spell_2")
	await _physics_frames(3)
	_check(GameState.absorbed_trophies.size() == 2, "absorbing a Boss should keep both trophies in GameState (has %d)" % GameState.absorbed_trophies.size())
	GameState.equip_trophy(boss_data.id)
	_check(GameState.get_equipped_trophy().id == boss_data.id, "equip_trophy should select the Boss trophy for Blood Summon")

	# 4. Fill Blood to 100%, hold Q for 1.5 s -> summons the equipped Boss & resets Blood to 0.
	player.blood.gain(100.0)
	var summoned_list: Array[TrophyEntry] = []
	player.trophy_summoned.connect(func(e: TrophyEntry) -> void: summoned_list.append(e))
	Input.action_press(&"spell_2")
	await _physics_frames(100) # > 1.5 s hold at 60 fps
	Input.action_release(&"spell_2")
	await _physics_frames(4)
	var allies := _allies(main)
	_check(summoned_list.size() == 1 and summoned_list[0].id == boss_data.id,
		"holding Q for 1.5 s at full Blood should summon the equipped Boss trophy")
	_check(is_equal_approx(player.blood.current, 0.0),
		"Blood Summon should reset the Blood meter to 0 (is %.1f)" % player.blood.current)
	_check(allies.any(func(a: SummonedAlly) -> bool: return a.display_name == boss_data.display_name),
		"the summoned Boss trophy should spawn in the room as a SummonedAlly")

	for a in allies:
		a.dismiss()

	# 5. DimensionalRift gentle pull & swallow when directly on top of a non-boss enemy.
	var pull_enemy := Enemy.from_archetype(jugg, EnemyArchetype.TIER_NORMAL, player)
	var swallow_enemy := Enemy.from_archetype(jugg, EnemyArchetype.TIER_NORMAL, player)
	main.add_child(pull_enemy)
	main.add_child(swallow_enemy)
	var rift_pos := Vector3(4.0, 0.0, 4.0)
	pull_enemy.global_position = rift_pos + Vector3(1.8, 0.0, 0.0)
	swallow_enemy.global_position = rift_pos + Vector3(0.2, 0.0, 0.0)
	await _physics_frames(2)
	var start_pull_dist := Vector2(pull_enemy.global_position.x - rift_pos.x, pull_enemy.global_position.z - rift_pos.z).length()
	var rift := DimensionalRift.spawn(main, rift_pos, Vector3.FORWARD, 3.6, 1.5)
	await _physics_frames(40) # ~0.66 s: enough for 0.20 s suction_delay + pull + 0.26 s swallow vanish
	var end_pull_dist := Vector2(pull_enemy.global_position.x - rift_pos.x, pull_enemy.global_position.z - rift_pos.z).length() if is_instance_valid(pull_enemy) else 0.0
	_check(end_pull_dist < start_pull_dist - 0.1, "DimensionalRift should gently pull nearby enemies inward (%.2f -> %.2f m)" % [start_pull_dist, end_pull_dist])
	_check(not is_instance_valid(swallow_enemy) or swallow_enemy.is_queued_for_deletion() or not swallow_enemy.visible,
		"DimensionalRift directly on top of a non-boss enemy should suck them in and make them disappear")
	if is_instance_valid(rift):
		rift.queue_free()

	# 6. Crimson Slashes (slot 3): 5-15% HP cost by charge, blocked below 10% HP, refunds spent HP + 10-30% on hit.
	var cs_slot := 3
	var cs_dummy: TrainingDummy = null
	for child in main.get_children():
		if child is TrainingDummy:
			cs_dummy = child as TrainingDummy
			break
	player.health.current = player.health.max_health * 0.08
	_check(player.caster.missing_cost(cs_slot) == "Health below 10%", "Crimson Slashes should be refused below 10%% HP (got '%s')" % player.caster.missing_cost(cs_slot))
	# Full charge (1.0) aimed at a dummy: spends 15% max HP and refunds +30% bonus on hit!
	var cs_start_hp := player.health.max_health * 0.65
	player.health.current = cs_start_hp
	player.global_position = Vector3(cs_dummy.global_position.x - 3.0, 0.0, cs_dummy.global_position.z)
	player.facing = Vector3.RIGHT
	await _physics_frames(2)
	var ok_cs := player.caster.release(cs_slot, player.global_position + Vector3.UP, Vector3.RIGHT, main, 1.0)
	_check(ok_cs, "Crimson Slashes at 65%% HP should fire")
	await _physics_frames(18)
	var expected_hp := cs_start_hp - (player.health.max_health * 0.15) + (player.health.max_health * 0.15) * 1.30
	_check(is_equal_approx(player.health.current, expected_hp),
		"full-charge Crimson Slashes hit should spend 15%% max HP and refund +30%% bonus (%.1f -> %.2f, got %.2f)" % [cs_start_hp, expected_hp, player.health.current])

	GameState.clear_trophies()
	main.queue_free()
	await _physics_frames(3)
	return true


## Waits until `condition` is true, at most `max_frames` physics frames. Returns it.
# --- Ailments, stats and items (ITEM-1) ---------------------------------------------

## The pure rules: no scene needed.
func _test_ailment_rules() -> bool:
	print("-- ailment rules, stats and items --")
	# Chill slows, then freezes at 100, then thaws with a short immunity.
	var a := Ailments.new()
	_check(is_equal_approx(a.speed_multiplier(), 1.0), "no chill should not slow")
	a.add(Ailments.CHILL, 50.0)
	_check(is_equal_approx(a.speed_multiplier(), 0.7), "50 chill should slow to 0.7 (is %.2f)" % a.speed_multiplier())
	a.add(Ailments.CHILL, 80.0)
	_check(a.is_frozen() and a.speed_multiplier() == 0.0, "100 chill should freeze")
	a.tick(Ailments.FREEZE_TIME + 0.1)
	_check(not a.is_frozen() and a.buildup(Ailments.CHILL) == 0.0, "the freeze should thaw and reset chill")
	_check(a.add(Ailments.CHILL, 50.0) == 0.0, "a thawed target should be immune to chill for a while")
	a.tick(Ailments.THAW_IMMUNITY + 0.1)
	_check(a.add(Ailments.CHILL, 10.0) > 0.0, "chill should work again after the thaw immunity")

	# Bleed: 1.0x, 1.2x, 1.4x, 1.8x, then 2.0x with a health drain that never fades.
	var b := Ailments.new()
	var expected := {10.0: 1.0, 25.0: 1.2, 50.0: 1.4, 75.0: 1.8, 100.0: 2.0}
	for amount in expected:
		b = Ailments.new()
		b.add(Ailments.BLEED, amount)
		_check(is_equal_approx(b.damage_taken_multiplier(), expected[amount]), "%d bleed should be %.1fx (is %.2f)" % [amount, expected[amount], b.damage_taken_multiplier()])
	_check(is_equal_approx(b.damage_per_second(1000.0), 30.0), "hemorrhage should drain 3%% max health a second (is %.1f)" % b.damage_per_second(1000.0))
	b.tick(60.0)
	_check(b.buildup(Ailments.BLEED) >= 100.0, "hemorrhage should not fade by itself")
	var partial := Ailments.new()
	partial.add(Ailments.BLEED, 60.0)
	_check(partial.damage_per_second(1000.0) == 0.0, "below full buildup bleed only multiplies damage")
	partial.tick(Ailments.DECAY_DELAY + 4.0)
	_check(partial.buildup(Ailments.BLEED) < 60.0, "partial bleed should fade")

	# Burn: damage over time up the same ladder, never fading at 100.
	var burn := Ailments.new()
	burn.add(Ailments.BURN, 30.0)
	var low := burn.damage_per_second(1000.0)
	burn.add(Ailments.BURN, 70.0)
	_check(burn.damage_per_second(1000.0) > low * 1.5, "full burn should hurt much more than light burn")
	burn.tick(60.0)
	_check(burn.is_terminal(Ailments.BURN), "inferno should not fade by itself")

	# Curse: heals fade, then none at all while cursed.
	var curse := Ailments.new()
	curse.add(Ailments.CURSE, 50.0)
	_check(is_equal_approx(curse.heal_multiplier(), 0.75), "50 curse should cut healing to 75%%")
	curse.add(Ailments.CURSE, 60.0)
	_check(curse.is_cursed() and curse.heal_multiplier() == 0.0, "100 curse should block all healing")
	curse.tick(Ailments.CURSE_TIME + 0.1)
	_check(not curse.is_cursed() and curse.heal_multiplier() == 1.0, "a curse should wear off")

	# Cleanse: only for fighters that allow it, unless forced.
	var fixed := Ailments.new()
	fixed.cleansable = false
	fixed.add(Ailments.BURN, 60.0)
	_check(fixed.cleanse([Ailments.BURN]).is_empty() and fixed.buildup(Ailments.BURN) > 0.0, "enemy ailments must not be cleansable")
	_check(not fixed.cleanse([], true).is_empty() and not fixed.any_active(), "a forced (boss) cleanse should remove everything")
	var scaled := Ailments.new()
	scaled.buildup_scale = 0.5
	scaled.add(Ailments.CHILL, 100.0)
	_check(is_equal_approx(scaled.buildup(Ailments.CHILL), 50.0), "boss buildup scale should halve buildup")

	# Stats: (base + flat) * (1 + percent), resistances capped.
	var sheet := StatSheet.new()
	sheet.add_source(&"item:a", [StatModifier.add(Stat.MAX_HEALTH, 50.0), StatModifier.percent(Stat.MAX_HEALTH, 0.10)])
	_check(is_equal_approx(sheet.value(Stat.MAX_HEALTH, 1000.0), 1155.0), "stat math should be (1000+50)*1.1 (is %.1f)" % sheet.value(Stat.MAX_HEALTH, 1000.0))
	sheet.add_source(&"item:b", [StatModifier.add(Stat.BURN_RESIST, 2.0)])
	_check(is_equal_approx(sheet.value(Stat.BURN_RESIST, 0.0), Stat.MAX_RESIST), "resistance should cap at 90%%")
	sheet.remove_source(&"item:a")
	_check(is_equal_approx(sheet.value(Stat.MAX_HEALTH, 1000.0), 1000.0), "removing a source should remove its stats")
	sheet.free()

	# The library: every item is valid and names are unique.
	var seen := {}
	for item in ItemLibrary.all():
		_check(not seen.has(item.id) and not item.display_name.is_empty(), "item ids must be unique and named (%s)" % item.id)
		seen[item.id] = true
		_check(not item.is_equipment() or not item.modifiers.is_empty(), "equipment should give at least one stat (%s)" % item.id)
	_check(ItemLibrary.find(&"ultimate_cleanse") != null and ItemLibrary.find(&"ice_elixir") != null and ItemLibrary.find(&"immune_potion") != null, "the cleanse items should exist")
	return true


## Players and enemies in the training room.
func _test_items_and_ailments_in_play() -> bool:
	print("-- ailments, items and cleanses in play --")
	GameState.select(&"shadow")
	GameState.clear_inventory()
	var main: Node3D = load("res://game/main.tscn").instantiate()
	add_child(main)
	await _physics_frames(5)
	var player: Player = main.player
	player.set_process_input(false)
	var base_hp := player.health.max_health
	var inv := player.inventory

	# Equipment changes stats and pools; unequipping restores them.
	inv.add_item(&"vital_signet")
	_check(inv.equip(&"vital_signet"), "equipping from the bag should work")
	_check(is_equal_approx(player.health.max_health, base_hp * 1.1), "a +10%% max health ring should raise max health (is %.1f)" % player.health.max_health)
	_check(player.health.regen_per_second > 0.0, "the ring should give health regen")
	inv.add_item(&"swiftgrip_bracer")
	inv.equip(&"swiftgrip_bracer")
	_check(player.stats.multiplier(Stat.ATTACK_SPEED) > 1.1, "a bracer should raise attack speed")
	inv.add_item(&"thrifty_sigil")
	inv.equip(&"thrifty_sigil")
	var probe := AbilityData.new()
	probe.mana_cost = 100.0
	_check(is_equal_approx(player.caster.mana_cost_of(probe), 85.0), "a thrifty sigil should cut mana costs by 15%%")
	inv.unequip(&"vital_signet")
	_check(is_equal_approx(player.health.max_health, base_hp), "unequipping should restore max health (is %.1f)" % player.health.max_health)
	_check(not inv.add_item(&"swiftgrip_bracer"), "an item already worn can't be picked up twice")

	# Chill slows the player, then freezes in place.
	var walk := player._move_speed()
	player.status.add_buildup(Ailments.CHILL, 50.0)
	_check(player._move_speed() < walk * 0.75, "chill should slow movement")
	player.status.add_buildup(Ailments.CHILL, 60.0)
	_check(player.status.is_frozen() and player._move_speed() == 0.0, "100 chill should freeze the player")
	await _physics_frames(3)
	_check(player.velocity.x == 0.0 and player.velocity.z == 0.0, "a frozen player should not move")
	player.status.cleanse([Ailments.CHILL])
	_check(not player.status.is_frozen(), "a player's freeze can be cleansed")

	# Burn drains health until an Ice Elixir puts it out.
	player.health.heal(1.0)
	var before := player.health.current
	player.status.add_buildup(Ailments.BURN, 100.0)
	await _physics_frames(70)
	_check(player.health.current < before - 5.0, "burning should drain health (%.1f -> %.1f)" % [before, player.health.current])
	inv.add_item(&"ice_elixir")
	_check(inv.use(&"ice_elixir"), "an Ice Elixir should be usable")
	_check(not player.status.ailments.is_active(Ailments.BURN), "an Ice Elixir should cleanse burn, even an Inferno")
	_check(player.status.add_buildup(Ailments.BURN, 50.0) == 0.0, "an Ice Elixir should leave brief burn immunity")

	# Curse blocks every kind of healing until the Immune Potion.
	player.health.current = player.health.max_health * 0.5
	player.status.add_buildup(Ailments.CURSE, 100.0)
	var cursed_hp := player.health.current
	player.health.heal(100.0)
	_check(is_equal_approx(player.health.current, cursed_hp), "a cursed player must not heal")
	inv.add_item(&"healing_draught")
	_check(not inv.use(&"healing_draught"), "a healing draught should be refused while cursed")
	_check(inv.count_of(&"healing_draught") == 1, "a refused potion should not be used up")
	await _physics_frames(30)
	_check(is_equal_approx(player.health.current, cursed_hp), "a cursed player must not regenerate")
	inv.add_item(&"immune_potion")
	_check(inv.use(&"immune_potion") and not player.status.ailments.is_cursed(), "the Immune Potion should break a curse")
	_check(inv.use(&"healing_draught") and player.health.current > cursed_hp, "healing should work once the curse is gone")

	# The Ultimate Cleanse wipes everything, even Hemorrhage and a freeze.
	player.status.add_buildup(Ailments.BLEED, 100.0)
	player.status.add_buildup(Ailments.CHILL, 100.0)
	inv.add_item(&"ultimate_cleanse")
	_check(inv.use(&"ultimate_cleanse") and not player.status.ailments.any_active() and not player.status.is_frozen(), "the Ultimate Cleanse should remove every ailment")

	# Enemies: ailments land through hits, bleed multiplies damage, nothing cleanses.
	var grunt := Enemy.from_archetype(HollowAbyssRoster.make_juggernaut(), EnemyArchetype.TIER_NORMAL, null)
	main.add_child(grunt)
	grunt.global_position = Vector3(0.0, 0.0, -6.0)
	await _physics_frames(2)
	grunt.health.adjust_max(1000.0)
	var hit := DamageInfo.new(10.0, Vector3.ZERO, player)
	hit.ailments = {Ailments.BLEED: 50.0}
	var hp := grunt.health.current
	Hits.deal(grunt, hit)
	_check(grunt.status.ailments.buildup(Ailments.BLEED) >= 50.0, "a hit carrying bleed should build bleed on the enemy")
	var second := DamageInfo.new(10.0, Vector3.ZERO, player)
	Hits.deal(grunt, second)
	_check(is_equal_approx(hp - grunt.health.current, 10.0 + 14.0), "a bleeding enemy should take 1.4x (took %.1f)" % (hp - grunt.health.current))
	_check(grunt.status.cleanse([Ailments.BLEED]).is_empty(), "an ordinary enemy cannot cleanse")
	var chill_hit := DamageInfo.new(1.0, Vector3.ZERO, player)
	chill_hit.ailments = {Ailments.CHILL: 100.0}
	Hits.deal(grunt, chill_hit)
	await _physics_frames(2)
	_check(grunt.status.is_frozen() and grunt.velocity.x == 0.0 and grunt.velocity.z == 0.0, "a frozen enemy should stand still")

	# A boss with an Ultimate Cleanse breaks free; one without stays frozen.
	var boss := Enemy.from_boss(HollowAbyssRoster.make_hollow_sovereign(), null)
	main.add_child(boss)
	boss.global_position = Vector3(6.0, 0.0, -6.0)
	await _physics_frames(2)
	var cleansed := [0]
	boss.ultimate_cleanse_used.connect(func(_e: Enemy) -> void: cleansed[0] += 1)
	for i in 3:
		var freeze := DamageInfo.new(1.0, Vector3.ZERO, player)
		freeze.ailments = {Ailments.CHILL: 100.0}
		Hits.deal(boss, freeze)
	await _physics_frames(3)
	_check(cleansed[0] == 1 and not boss.status.is_frozen(), "a boss with an Ultimate Cleanse should break out of a freeze")
	var plain_boss_data := HollowAbyssRoster.make_hollow_sovereign()
	plain_boss_data.ultimate_cleanse = false
	var plain := Enemy.from_boss(plain_boss_data, null)
	main.add_child(plain)
	plain.global_position = Vector3(-6.0, 0.0, -6.0)
	await _physics_frames(2)
	for i in 3:
		var freeze2 := DamageInfo.new(1.0, Vector3.ZERO, player)
		freeze2.ailments = {Ailments.CHILL: 100.0}
		Hits.deal(plain, freeze2)
	await _physics_frames(3)
	_check(plain.status.is_frozen(), "a boss without the cleanse should stay frozen")

	# Enemy abilities carry ailments for the player to suffer.
	var wraith := HollowAbyssRoster.make_wraith()
	_check(wraith.basic_attack.ailments.has(Ailments.CURSE), "wraiths should curse")
	_check(FrozenAlpsRoster.make_berserker().skill_1.ailments.has(Ailments.CHILL), "frozen alps enemies should chill")

	# Items follow the hero into the next region and are gone after a restart.
	inv.add_item(&"healing_draught", 2)
	inv.equip(&"swiftgrip_bracer")
	main.queue_free()
	await _physics_frames(5)
	var next: Node3D = load("res://game/main.tscn").instantiate()
	add_child(next)
	await _physics_frames(5)
	var again: Player = next.player
	_check(again.inventory.is_equipped(&"swiftgrip_bracer") and again.inventory.count_of(&"healing_draught") == 2, "worn items and potions should carry to the next scene")
	_check(again.stats.multiplier(Stat.ATTACK_SPEED) > 1.1, "carried equipment should still give its stats")
	GameState.clear_inventory()
	next.queue_free()
	await _physics_frames(5)
	var fresh: Node3D = load("res://game/main.tscn").instantiate()
	add_child(fresh)
	await _physics_frames(5)
	_check(fresh.player.inventory.bag_items().is_empty() and fresh.player.inventory.equipped().is_empty(), "a restart should start with an empty inventory")
	fresh.queue_free()
	await _physics_frames(5)
	return true


func _wait_until(condition: Callable, max_frames: int) -> bool:
	for i in max_frames:
		if condition.call():
			return true
		await get_tree().physics_frame
	return condition.call()


func _check(condition: bool, message: String) -> void:
	if condition:
		print("  ok   ", message)
	else:
		print("  FAIL ", message)
		_failures.append(message)


func _on_watchdog() -> void:
	if _finished:
		return
	_check(false, "the run did not finish within %.0f s (stuck in step '%s')" % [WATCHDOG_SECONDS, _current_step])
	_finish()


func _finish() -> void:
	if _finished:
		return
	_finished = true
	Engine.time_scale = 1.0
	OS.remove_logger(_errors)
	for line in _errors.lines():
		_check(false, "the engine reported an error: %s" % line)
	print("steps completed: %d" % _steps_completed)
	if _failures.is_empty():
		print("SMOKE TEST: PASS")
		get_tree().quit(0)
	else:
		print("SMOKE TEST: FAIL (%d)" % _failures.size())
		get_tree().quit(1)
