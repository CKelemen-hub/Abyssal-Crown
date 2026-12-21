extends Node
## Plays a short scripted tour and saves screenshots, for checking the look
## without playing by hand. Needs a window (not --headless):
## Godot.exe --path <project folder> res://tools/showcase.tscn -- <folder for the PNGs>

var _out_dir := "user://showcase"


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		_out_dir = args[0]
	DirAccess.make_dir_recursive_absolute(_out_dir)
	await _select_screen()
	await _shadow()
	await _storm()
	get_tree().quit()


func _select_screen() -> void:
	GameState.select(&"shadow")
	var select: CharacterSelect = load("res://game/character_select.tscn").instantiate()
	add_child(select)
	await _frames(40)
	await _shot("select_1_rest")
	_hover(select.cards[0], true)
	await _frames(45)
	await _shot("select_2_shadow_awake")
	_hover(select.cards[0], false)
	select.select_card(1)
	_hover(select.cards[1], true)
	await _frames(45)
	await _shot("select_3_storm_awake")
	select.queue_free()
	await _frames(5)


func _shadow() -> void:
	var main := await _open_room(&"shadow")
	var player: Player = main.player
	_place(player, Vector3(0.0, 0.0, -0.4), Vector3.FORWARD)
	await _frames(20)
	await _shot("shadow_1_idle")
	for i in 4:
		await _tap("attack")
		await _frames(9 if i < 3 else 4)
		if i == 1:
			await _shot("shadow_2_spin")
	await _frames(3)
	await _shot("shadow_3_impale_mark")
	await _frames(30)
	await _tap("spell_1")
	await _frames(16)
	await _shot("shadow_4_crimson_pact")
	await _frames(40)
	_place(player, Vector3(-2.0, 0.0, 3.0), Vector3.RIGHT)
	await _frames(10)
	await _tap("dash")
	await _frames(14)
	await _shot("shadow_5_void_flicker")
	await _frames(20)
	await _shot("shadow_6_remnant_blast")
	_place(player, Vector3(-3.0, 0.0, 0.0), Vector3.RIGHT)
	await _frames(10)
	await _tap("spell_2")
	# Shadow Soldiers: wait for the soldiers to appear, then until they have risen and
	# their portal columns (which hide them while they last) have faded.
	for i in 240:
		if main.get_children().any(func(c: Node) -> bool: return c is SummonedAlly):
			break
		await _frames(1)
	var summon := player.champion.abilities[1].effects[0] as SummonEffect
	var portal := summon.portal_duration if summon else 0.0
	await get_tree().create_timer(maxf(SummonedAlly.RISE_DELAY + SummonedAlly.RISE_TIME, portal) + 0.1).timeout
	await _shot("shadow_7_shadow_soldiers")
	_place(player, Vector3(0.0, 0.0, 2.8), Vector3.FORWARD)
	await _frames(8)
	await _tap("spell_3")
	await _frames(32)
	await _shot("shadow_8_void_vortex")
	# Blood meter + slain T2 Epic SoulEssence pop-up prompt
	var jugg := HollowAbyssRoster.make_juggernaut()
	var epic := Enemy.from_archetype(jugg, EnemyArchetype.TIER_EPIC, player)
	main.add_child(epic)
	epic.global_position = Vector3(0.0, 0.0, 0.4)
	await _frames(4)
	Hits.deal(epic, DamageInfo.new(999.0, Vector3.ZERO, player))
	player.blood.gain(100.0)
	_place(player, Vector3(0.0, 0.0, 2.2), Vector3.FORWARD)
	await _frames(15)
	await _shot("shadow_9_blood_essence")
	_place(player, Vector3(-3.8, 0.0, 3.6), Vector3.RIGHT)
	await _frames(6)
	await _tap("spell_4")
	await _frames(26)
	await _shot("shadow_10_crimson_slashes")
	main.queue_free()
	await _frames(5)


func _storm() -> void:
	var main := await _open_room(&"storm")
	var player: Player = main.player
	_place(player, Vector3(0.0, 0.0, -0.4), Vector3.FORWARD)
	await _frames(20)
	await _shot("storm_1_idle")
	for i in 3:
		await _tap("attack")
		await _frames(12 if i < 2 else 8)
		if i == 1:
			await _shot("storm_2_kick")
	await _shot("storm_3_thunder_palm")
	await _frames(30)
	player.charges.gain(3.0)
	_place(player, Vector3(0.0, 0.0, 3.5), Vector3.FORWARD)
	await _frames(10)
	await _tap("spell_1")
	await _frames(16)
	await _shot("storm_4_tempest_charge")
	await _frames(30)
	await _shot("storm_5_vortex")
	await _frames(90)
	_place(player, Vector3(-3.0, 0.0, 0.0), Vector3.RIGHT)
	await _frames(10)
	await _tap("spell_2")
	await _frames(22)
	await _shot("storm_6_dragons_roar")
	main.queue_free()
	await _frames(5)


func _open_room(id: StringName) -> Node3D:
	GameState.select(id)
	var main: Node3D = load("res://game/main.tscn").instantiate()
	add_child(main)
	await _frames(10)
	main.player.set_process_input(false)
	main.player._aim_with_mouse = false
	return main


func _hover(card: ChampionCard, on: bool) -> void:
	card._hovered = on
	card._update_awake()


func _place(player: Player, spot: Vector3, direction: Vector3) -> void:
	player.global_position = spot
	player.velocity = Vector3.ZERO
	player.facing = direction


func _tap(action: StringName) -> void:
	Input.action_press(action)
	await _frames(2)
	Input.action_release(action)


func _frames(count: int) -> void:
	for i in count:
		await get_tree().process_frame


func _shot(shot_name: String) -> void:
	await RenderingServer.frame_post_draw
	var image := get_viewport().get_texture().get_image()
	image.save_png(_out_dir.path_join(shot_name + ".png"))
