extends Node3D
## Playable Hollow Abyss region run: four connected rooms from the Stitch zone
## map (R-9), walked west to east (HollowAbyssMap):
##   1 Start Room     the start point, no enemies
##   2 Corridor       two open enemy packs along the winding path
##   3 Gauntlet Room  stepping onto a rune door's floor rune seals the room for
##                    two waves (spawned at its four pack spots), a heal after
##                    each wave, then the upgrade picker and the way east opens
##   4 Boss Arena     The Hollow Sovereign; beating him opens the Frozen Alps portal
## The `archive_*` names are the older ones for the gauntlet; the smoke test
## reads `archive_started`, so they stay.

const SELECT_SCENE := "res://game/character_select.tscn"
const THIS_SCENE := "res://game/hollow_abyss.tscn"
const BGM_GAUNTLET := "res://assets/audio/music/boss_pack/loops/1_abyssal_tyrant_loop.ogg"
const BGM_BOSS := "res://assets/audio/music/boss_pack/loops/2_soulrend_sovereign_loop.ogg"

var player: Player
var camera: FollowCamera
var hud: Hud
var map: HollowAbyssMap

var alive_enemies: Array[Enemy] = []
var gauntlet_wave := 0
## True once the Gauntlet Room's waves have started.
var archive_started := false
## True once both gauntlet waves are beaten.
var archive_cleared := false
var boss_started := false
var run_over := false
var victory := false

var _gauntlet_enemies: Array[Enemy] = []
var _boss_enemy: Enemy
var _gauntlet_hint_shown := false
var _bgm: AudioStreamPlayer
var _bgm_tween: Tween


func _ready() -> void:
	var env := WorldEnvironment.new()
	env.environment = HollowAbyssMap.make_environment()
	add_child(env)

	map = HollowAbyssMap.new()
	map.name = "Map"
	add_child(map)

	player = Player.new()
	player.name = "Player"
	player.champion = GameState.champion
	player.position = HollowAbyssMap.PLAYER_SPAWN
	add_child(player)
	player.died.connect(_on_player_died)

	camera = FollowCamera.new()
	camera.name = "Camera"
	camera.target = player
	add_child(camera)
	camera.make_current()
	player.camera = camera

	hud = Hud.new()
	add_child(hud)
	hud.bind_player(player)
	VfxPrewarm.warm_up(self)

	_bgm = AudioStreamPlayer.new()
	_bgm.name = "BGM"
	add_child(_bgm)

	_spawn_open_world_packs()
	hud.show_message("Hollow Abyss", "%s enters the Start Room.\nFollow the Corridor east to the Gauntlet Room, then face The Hollow Sovereign in the Boss Arena." % player.champion.display_name, 5.0)
	_update_quest()


func _physics_process(_delta: float) -> void:
	if run_over or player == null:
		return
	var p := player.global_position
	if not archive_started:
		if HollowAbyssMap.in_gauntlet_trigger(p):
			_start_archive_gauntlet()
		elif not _gauntlet_hint_shown and HollowAbyssMap.in_gauntlet_room(p):
			_gauntlet_hint_shown = true
			_update_quest()
	if archive_cleared and not boss_started and HollowAbyssMap.in_boss_arena(p):
		_start_boss_encounter()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		Engine.time_scale = 1.0
		get_tree().change_scene_to_file(SELECT_SCENE)
		return
	if run_over and (event.is_action_pressed("dash") or event.is_action_pressed("ultimate")):
		Engine.time_scale = 1.0
		get_tree().change_scene_to_file(THIS_SCENE)


## The Corridor's two packs of four (the zone map draws two packs along the path).
func _spawn_open_world_packs() -> void:
	var packs := HollowAbyssMap.corridor_pack_spots()
	var offsets: Array[Vector3] = [Vector3(-1.4, 0.0, -1.2), Vector3(1.4, 0.0, -1.2), Vector3(-1.4, 0.0, 1.2), Vector3(1.4, 0.0, 1.2)]
	var first: Array[Enemy] = [
		Enemy.from_archetype(HollowAbyssRoster.make_juggernaut(), EnemyArchetype.TIER_NORMAL, player),
		Enemy.from_archetype(HollowAbyssRoster.make_revenant(), EnemyArchetype.TIER_NORMAL, player),
		Enemy.from_archetype(HollowAbyssRoster.make_wraith(), EnemyArchetype.TIER_NORMAL, player),
		Enemy.from_archetype(HollowAbyssRoster.make_revenant(), EnemyArchetype.TIER_EPIC, player),
	]
	var second: Array[Enemy] = [
		Enemy.from_archetype(HollowAbyssRoster.make_wraith(), EnemyArchetype.TIER_NORMAL, player),
		Enemy.from_archetype(HollowAbyssRoster.make_juggernaut(), EnemyArchetype.TIER_NORMAL, player),
		Enemy.from_archetype(HollowAbyssRoster.make_revenant(), EnemyArchetype.TIER_EPIC, player),
		Enemy.from_archetype(HollowAbyssRoster.make_wraith(), EnemyArchetype.TIER_NORMAL, player),
	]
	for i in 4:
		_spawn_enemy(first[i], packs[0] + offsets[i], false)
		_spawn_enemy(second[i], packs[1] + offsets[i], false)


func _start_archive_gauntlet() -> void:
	archive_started = true
	gauntlet_wave = 1
	map.set_gauntlet_sealed(true)
	map.set_rune_doors_state(HollowAbyssMap.RuneDoors.ACTIVE)
	hud.show_message("Gauntlet Room — Sealed!", "The rune door seals the Gauntlet Room!\nSurvive 2 gauntlet waves to break the seal.", 3.8)
	_play_bgm(BGM_GAUNTLET, -10.0)
	_spawn_gauntlet_wave(1)


## Waves spawn at the Gauntlet Room's four pack spots (NW, NE, SW, SE).
func _spawn_gauntlet_wave(num: int) -> void:
	gauntlet_wave = num
	_gauntlet_enemies.clear()
	var spots := HollowAbyssMap.gauntlet_pack_spots()
	if num == 1:
		_gauntlet_enemies.append(_spawn_enemy(Enemy.from_archetype(HollowAbyssRoster.make_juggernaut(), EnemyArchetype.TIER_EPIC, player), spots[0], true))
		_gauntlet_enemies.append(_spawn_enemy(Enemy.from_archetype(HollowAbyssRoster.make_wraith(), EnemyArchetype.TIER_NORMAL, player), spots[1], true))
		_gauntlet_enemies.append(_spawn_enemy(Enemy.from_archetype(HollowAbyssRoster.make_wraith(), EnemyArchetype.TIER_NORMAL, player), spots[2], true))
		_gauntlet_enemies.append(_spawn_enemy(Enemy.from_archetype(HollowAbyssRoster.make_revenant(), EnemyArchetype.TIER_NORMAL, player), spots[3], true))
	else:
		_gauntlet_enemies.append(_spawn_enemy(Enemy.from_archetype(HollowAbyssRoster.make_juggernaut(), EnemyArchetype.TIER_BOSS, player), spots[1], true))
		_gauntlet_enemies.append(_spawn_enemy(Enemy.from_archetype(HollowAbyssRoster.make_revenant(), EnemyArchetype.TIER_EPIC, player), spots[2], true))
	_update_quest()


func _start_boss_encounter() -> void:
	boss_started = true
	map.set_boss_sealed(true)
	if player.champion.id == &"shadow":
		var comic := preload("res://game/ui/boss_comic.gd").new()
		comic.finished.connect(_spawn_sovereign, CONNECT_ONE_SHOT)
		add_child(comic)
		return
	_spawn_sovereign()


func _spawn_sovereign() -> void:
	var boss_data := HollowAbyssRoster.make_hollow_sovereign()
	_boss_enemy = _spawn_enemy(Enemy.from_boss(boss_data, player), HollowAbyssMap.BOSS_SPAWN, true)
	hud.bind_boss(_boss_enemy, boss_data.title)
	hud.show_message("Region Boss", "THE HOLLOW SOVEREIGN\nDefeat him to unlock the Frozen Alps.", 4.5)
	_play_bgm(BGM_BOSS, -8.0)
	_update_quest()


func _spawn_enemy(enemy: Enemy, spot: Vector3, portal_fx: bool) -> Enemy:
	enemy.position = spot
	add_child(enemy)
	alive_enemies.append(enemy)
	enemy.died.connect(_on_enemy_died)
	if portal_fx:
		ShadowPortal.spawn(self, spot, 1.15, HollowAbyssMap.ELECTRIC_CYAN, HollowAbyssMap.TOXIC_VIOLET, Color(0.04, 0.03, 0.08, 0.9), 1.1)
	return enemy


func _on_enemy_died(enemy: Enemy) -> void:
	alive_enemies.erase(enemy)
	_gauntlet_enemies.erase(enemy)
	if run_over:
		return

	if archive_started and not archive_cleared and _gauntlet_enemies.is_empty():
		if gauntlet_wave == 1:
			var heal := player.health.max_health * 0.25
			player.health.heal(heal)
			hud.show_message("Gauntlet Room", "Wave 1/2 cleared!  +%.0f HP\nMini-boss incoming!" % heal, 2.4)
			get_tree().create_timer(1.2).timeout.connect(func() -> void:
				if not run_over and is_inside_tree():
					_spawn_gauntlet_wave(2)
			)
		else:
			archive_cleared = true
			map.set_gauntlet_sealed(false)
			map.set_boss_path_open(true)
			map.set_rune_doors_state(HollowAbyssMap.RuneDoors.SPENT)
			var heal := player.health.max_health * 0.35
			player.health.heal(heal)
			hud.show_message("Seal Broken!", "The Gauntlet Room is cleared!  +%.0f HP\nChoose a System Upgrade, then head east to the Boss Arena." % heal, 3.8)
			UpgradePicker.show_for(self, player)

	if boss_started and enemy == _boss_enemy:
		run_over = true
		victory = true
		_stop_bgm(1.4)
		hud.clear_boss()
		map.set_boss_sealed(false)
		map.show_region_portal()
		hud.set_quest("Hollow Abyss Conquered!   Frozen Alps Gate Open")
		hud.show_message("Region Cleared!", "THE HOLLOW SOVEREIGN FALLS!\nThe gate to the Frozen Alps opens!\nPress Space or R to run again, or Esc for champion select.", 30.0)
		return

	_update_quest()


func _on_player_died() -> void:
	run_over = true
	victory = false
	_stop_bgm(1.0)
	hud.set_quest("Fallen in the Hollow Abyss   Space / R to restart")
	hud.show_message("System", "%s has fallen in the Hollow Abyss.\nPress Space or R to try again, or Esc for champion select." % player.champion.display_name, 30.0)


func _play_bgm(path: String, target_db: float, fade_in: float = 0.8) -> void:
	if _bgm == null or not ResourceLoader.exists(path):
		return
	var stream := load(path) as AudioStream
	if stream == null:
		return
	if stream is AudioStreamOggVorbis:
		(stream as AudioStreamOggVorbis).loop = true
	if _bgm_tween:
		_bgm_tween.kill()
	if _bgm.playing and _bgm.stream == stream:
		_bgm_tween = create_tween()
		_bgm_tween.tween_property(_bgm, "volume_db", target_db, fade_in).set_ease(Tween.EASE_OUT)
		return
	if _bgm.playing:
		_bgm_tween = create_tween()
		_bgm_tween.tween_property(_bgm, "volume_db", -36.0, 0.45).set_ease(Tween.EASE_IN)
		_bgm_tween.tween_callback(func() -> void:
			_bgm.stream = stream
			_bgm.play()
		)
		_bgm_tween.tween_property(_bgm, "volume_db", target_db, fade_in).set_ease(Tween.EASE_OUT)
	else:
		_bgm.stream = stream
		_bgm.volume_db = -36.0
		_bgm.play()
		_bgm_tween = create_tween()
		_bgm_tween.tween_property(_bgm, "volume_db", target_db, fade_in).set_ease(Tween.EASE_OUT)


func _stop_bgm(fade_out: float = 1.2) -> void:
	if _bgm == null or not _bgm.playing:
		return
	if _bgm_tween:
		_bgm_tween.kill()
	_bgm_tween = create_tween()
	_bgm_tween.tween_property(_bgm, "volume_db", -40.0, fade_out).set_ease(Tween.EASE_IN)
	_bgm_tween.tween_callback(_bgm.stop)


func _update_quest() -> void:
	if boss_started:
		hud.set_quest("Boss Arena   Defeat The Hollow Sovereign")
	elif archive_started and not archive_cleared:
		hud.set_quest("Gauntlet Room   Wave %d / 2   (%d left)" % [gauntlet_wave, _gauntlet_enemies.size()])
	elif archive_cleared:
		hud.set_quest("Hollow Abyss   Head east to the Boss Arena")
	elif _gauntlet_hint_shown:
		hud.set_quest("Gauntlet Room   Step onto a rune door's glowing circle to begin")
	else:
		hud.set_quest("Hollow Abyss   Follow the Corridor east to the Gauntlet Room")
