extends Node
## Automated check, run without a window. Opens the champion select screen, then
## plays both champions in the training room: combo, passive, dash and its effect,
## both abilities, costs and refusals. Prints PASS or FAIL.
## Run: Godot_console.exe --headless --path <project folder> res://tools/smoke_test.tscn

const PHYSICS_FPS := 60.0

var _failures: Array[String] = []


func _ready() -> void:
	await _test_select_screen()
	for id in [&"shadow", &"storm"]:
		GameState.select(id)
		print("-- %s --" % id)
		await _test_champion(id)
	_finish()


# --- Select screen -----------------------------------------------------------------

func _test_select_screen() -> void:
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


# --- One champion in the training room -----------------------------------------------

func _test_champion(id: StringName) -> void:
	var main: Node3D = load("res://game/main.tscn").instantiate()
	add_child(main)
	await _physics_frames(10)

	var player: Player = main.player
	var champion := player.champion
	_check(champion.id == id, "the training room should load the chosen champion (%s)" % champion.id)
	_check(is_equal_approx(player.health.max_health, champion.max_health), "health should come from the champion (%s)" % player.health.max_health)
	# Ignore the real mouse (it may be over the window) and aim where the test says.
	player.set_process_input(false)
	player._aim_with_mouse = false

	var combo := champion.weapon.combo
	var dummy := _find_dummy_at(main, Vector3(0, 0, -2))
	_place(player, Vector3(0.0, 0.0, -0.6), Vector3.FORWARD)
	await _physics_frames(5)

	# 1. The first hit of the combo.
	dummy.health.revive()
	await _tap("attack")
	await _physics_frames(30)
	_check_damage(dummy, combo[0].damage, "first hit")

	# 2. The full combo, after it resets.
	await _physics_frames(40)
	dummy.health.revive()
	var combo_total := 0.0
	for step in combo:
		combo_total += step.damage
		await _tap("attack")
		await _physics_frames(ceili((step.windup + step.recovery * 0.5) * PHYSICS_FPS) + 2)
	await _physics_frames(60)
	_check_damage(dummy, combo_total, "full %d-hit combo" % combo.size())
	if champion.bonus_vs_marked > 0.0:
		_check(StatusEffects.of(dummy).is_marked(), "the combo finisher should mark the dummy")
	if player.charges:
		_check(is_equal_approx(player.charges.current, 1.0), "a landed finisher should give 1 %s (has %s)" % [champion.charge_name, player.charges.current])
	dummy.health.revive()

	# 3. Dash about 5 m, passing through enemies.
	var charges_before := player.charges.current if player.charges else 0.0
	var start := player.global_position
	await _tap("dash")
	await _physics_frames(30)
	var travelled := Vector2(player.global_position.x - start.x, player.global_position.z - start.z).length()
	_check(travelled > 4.0, "dash should travel about %.0f m (went %.2f m)" % [champion.dash.distance, travelled])
	_check(not player.health.invulnerable, "invulnerability should end after the dash")
	if player.charges:
		_check(is_equal_approx(player.charges.current, charges_before + 1.0), "a dash should give 1 %s" % champion.charge_name)

	# 4. The dash's own effect where it started (shadow remnant / updraft).
	await _physics_frames(30)
	var west := _find_dummy_at(main, Vector3(-5, 0, 0))
	_fresh(west)
	_place(player, Vector3(-3.6, 0.0, 0.0), Vector3.RIGHT)
	await _physics_frames(5)
	await _tap("dash")
	await _physics_frames(60)
	_check_damage(west, _dash_effect_damage(champion.dash), champion.dash.display_name + " effect")

	# 5. Special ability (slot 0).
	await _physics_frames(20)
	if id == &"shadow":
		await _test_crimson_pact(main, player)
	else:
		await _test_spiral_tempest(main, player)

	# 6. Cast ability (slot 1): a piercing shot at the east dummy from 6 m away.
	await _physics_frames(20)
	var east := _find_dummy_at(main, Vector3(5, 0, 0))
	_fresh(east)
	if player.charges:
		player.charges.spend(player.charges.current)
	_place(player, Vector3(-1.0, 0.0, 0.0), Vector3.RIGHT)
	await _physics_frames(5)
	var cast := champion.abilities[1]
	var mana_before := player.mana.current
	await _tap("spell_2")
	await _physics_frames(50)
	_check_damage(east, (cast.effects[0] as ProjectileEffect).damage, cast.display_name)
	_check(player.mana.current < mana_before, "%s should spend mana (%.1f -> %.1f)" % [cast.display_name, mana_before, player.mana.current])

	# 7. With no mana, a cast is refused and the display is told why.
	await _physics_frames(int(cast.cooldown * PHYSICS_FPS) + 5)
	var refusals: Array = []
	player.cast_failed.connect(func(slot: int, reason: String) -> void: refusals.append([slot, reason]))
	player.mana.current = 0.0
	await _tap("spell_2")
	await _physics_frames(5)
	_check(refusals == [[1, "Not enough mana"]], "a cast without mana should be refused (refusals: %s)" % [refusals])
	_check(player.state != Player.State.CAST, "a refused cast should not start casting")

	# 8. Basic attacks restore mana.
	player.mana.current = 0.0
	_fresh(east)
	_place(player, Vector3(5.0, 0.0, 1.3), Vector3.FORWARD)
	await _physics_frames(30)
	var mana_before_swing := player.mana.current
	await _tap("attack")
	await _physics_frames(20)
	_check(player.mana.current >= mana_before_swing + champion.mana_on_hit, "a basic attack should restore %.0f mana (%.1f -> %.1f)" % [champion.mana_on_hit, mana_before_swing, player.mana.current])

	# 9. Freeze-frames must always release.
	_check(is_equal_approx(Engine.time_scale, 1.0), "time scale should return to 1 after hit stop (is %s)" % Engine.time_scale)
	main.queue_free()
	await _physics_frames(5)


func _test_crimson_pact(main: Node, player: Player) -> void:
	var pact := player.champion.abilities[0]
	var dummy := _find_dummy_at(main, Vector3(0, 0, -2))
	_fresh(dummy)
	StatusEffects.of(dummy).mark(6.0)
	_place(player, Vector3(0.0, 0.0, 0.0), Vector3.FORWARD)
	await _physics_frames(5)
	var hp_before := player.health.current
	await _tap("spell_1")
	await _physics_frames(30)
	_check(is_equal_approx(player.health.current, hp_before * (1.0 - pact.health_cost_fraction)), "Crimson Pact should cost 10%% of current health (%.1f -> %.1f)" % [hp_before, player.health.current])
	var ring := pact.effects[0] as AreaEffect
	_check_damage(dummy, ring.damage * (1.0 + player.champion.bonus_vs_marked), "Crimson Pact ring on a marked enemy")
	_check(is_equal_approx(player.status.attack_speed_multiplier(), 1.35), "Crimson Pact should give +35%% attack speed (x%.2f)" % player.status.attack_speed_multiplier())
	_check(is_equal_approx(player.status.lifesteal(), 0.15), "Crimson Pact should give 15%% lifesteal (%.2f)" % player.status.lifesteal())
	_check(player.caster.missing_cost(0).is_empty(), "Crimson Pact should be affordable with health left")
	var hp_mid := player.health.current
	await _tap("attack")
	await _physics_frames(20)
	_check(player.health.current > hp_mid, "lifesteal should heal on hit (%.2f -> %.2f)" % [hp_mid, player.health.current])
	var saved := player.health.current
	player.health.current = 1.0
	_check(player.caster.missing_cost(0) == "Not enough health", "Crimson Pact should be refused at 1 health")
	player.health.current = saved


func _test_spiral_tempest(main: Node, player: Player) -> void:
	var dummy := _find_dummy_at(main, Vector3(0, 0, -2))
	_fresh(dummy)
	# Exactly 2 charges (dashes and the combo have already built some).
	player.charges.spend(player.charges.current)
	player.charges.gain(2.0)
	_place(player, Vector3(0.0, 0.0, 3.0), Vector3.FORWARD)
	await _physics_frames(5)
	var mana_before := player.mana.current
	var hp_before := dummy.health.current
	var start_z := player.global_position.z
	await _tap("spell_1")
	await _physics_frames(60)
	_check(is_equal_approx(player.charges.current, 0.0), "Spiral Tempest should spend all Wind Charge (has %s)" % player.charges.current)
	_check(player.mana.current < mana_before - 20.0, "Spiral Tempest should cost 30 mana (%.1f -> %.1f)" % [mana_before, player.mana.current])
	_check(start_z - player.global_position.z > 2.0, "Spiral Tempest should lunge forward (moved %.2f m)" % (start_z - player.global_position.z))
	var taken := hp_before - dummy.health.current
	# Slam 14 and vortex ticks of 6, both +30% from 2 charges: at least slam + one tick.
	_check(taken >= (14.0 + 6.0) * 1.3 - 0.01, "the slam and vortex should both hurt (took %.1f)" % taken)
	await _physics_frames(90)


# --- Helpers -----------------------------------------------------------------------

func _dash_effect_damage(dash: DashData) -> float:
	var effect := dash.start_effect
	if effect is DelayedEffect:
		effect = (effect as DelayedEffect).effect
	return (effect as AreaEffect).damage if effect is AreaEffect else 0.0


func _check_damage(dummy: TrainingDummy, expected: float, what: String) -> void:
	var taken := dummy.health.max_health - dummy.health.current
	_check(is_equal_approx(taken, expected), "%s should deal %.1f (dealt %.1f)" % [what, expected, taken])


## Full health, no mark.
func _fresh(dummy: TrainingDummy) -> void:
	dummy.health.revive()
	StatusEffects.of(dummy).clear_mark()


func _place(player: Player, spot: Vector3, direction: Vector3) -> void:
	player.global_position = spot
	player.velocity = Vector3.ZERO
	player.facing = direction


func _find_dummy_at(main: Node, spot: Vector3) -> TrainingDummy:
	for child in main.get_children():
		if child is TrainingDummy and child.global_position.distance_to(spot) < 0.5:
			return child
	return null


func _tap(action: StringName) -> void:
	Input.action_press(action)
	await _physics_frames(2)
	Input.action_release(action)


func _physics_frames(count: int) -> void:
	for i in count:
		await get_tree().physics_frame


func _check(condition: bool, message: String) -> void:
	if condition:
		print("  ok   ", message)
	else:
		print("  FAIL ", message)
		_failures.append(message)


func _finish() -> void:
	if _failures.is_empty():
		print("SMOKE TEST: PASS")
		get_tree().quit(0)
	else:
		print("SMOKE TEST: FAIL (%d)" % _failures.size())
		get_tree().quit(1)
