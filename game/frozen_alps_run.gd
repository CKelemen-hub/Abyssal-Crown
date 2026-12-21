extends Node3D
## Playable Frozen Alps region run (Map 2), walked west to east (FrozenAlpsMap):
##   1 Frost Ridge Approach  two open enemy packs along the ridge
##   2 Runic Frost Gauntlet  entering the gauntlet seals it for 2 waves:
##                           Wave 1 (4 Frozen Alps enemies) + Wave 2 (Glacial
##                           Colossus T3 mini-boss + 2 escorts), healing and
##                           opening the UpgradePicker + path east on clear
##   3 Black-Ice Citadel     Black-Ice Matriarch region boss encounter

const SELECT_SCENE := "res://game/character_select.tscn"
const THIS_SCENE := "res://game/frozen_alps.tscn"
const REGION_ID := &"frozen_alps"
const GAUNTLET_MUSIC := "res://assets/audio/music/boss_pack/loops/4_ruinlord_ascendant_loop.ogg"
const BOSS_MUSIC := "res://assets/audio/music/boss_pack/loops/5_the_unseen_monarch_loop.ogg"

var player: Player
var camera: FollowCamera
var hud: Hud
var map: FrozenAlpsMap

var alive_enemies: Array[Enemy] = []
var gauntlet_wave := 0
var gauntlet_started := false
var gauntlet_cleared := false
var boss_started := false
var run_over := false
var victory := false
## The region the player came from through a portal (GP-01), &"" when the run
## was opened directly (the F shortcut, a restart).
var arrived_from: StringName = &""
var _gauntlet_enemies: Array[Enemy] = []
var _boss_enemy: Enemy
var _music_player: AudioStreamPlayer


func _ready() -> void:
	arrived_from = GameState.consume_arrival(REGION_ID)
	var env := WorldEnvironment.new()
	env.environment = FrozenAlpsMap.make_environment()
	add_child(env)

	map = FrozenAlpsMap.new()
	map.name = "Map"
	add_child(map)

	player = Player.new()
	player.name = "Player"
	player.champion = GameState.champion
	player.position = FrozenAlpsMap.PLAYER_SPAWN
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

	_music_player = AudioStreamPlayer.new()
	_music_player.name = "MusicPlayer"
	add_child(_music_player)

	_spawn_open_world_packs()
	hud.show_message(
		"Frozen Alps",
		"%s ascends the Frozen Alps.\nFight across the Glacial Ridge to the Runic Frost Gauntlet, then storm the Black-Ice Citadel." % player.champion.display_name,
		5.0
	)
	_update_quest()


func _physics_process(_delta: float) -> void:
	if run_over or player == null:
		return
	var p := player.global_position
	if not gauntlet_started and FrozenAlpsMap.in_gauntlet_trigger(p):
		_start_gauntlet()
	if gauntlet_cleared and not boss_started and FrozenAlpsMap.in_boss_arena(p):
		_start_boss_encounter()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		Engine.time_scale = 1.0
		GameState.clear_inventory()
		get_tree().change_scene_to_file(SELECT_SCENE)
		return
	if run_over and (event.is_action_pressed("dash") or event.is_action_pressed("ultimate")):
		Engine.time_scale = 1.0
		GameState.clear_inventory()
		get_tree().change_scene_to_file(THIS_SCENE)


func _play_music(path: String, volume_db: float) -> void:
	if _music_player == null or not ResourceLoader.exists(path):
		return
	var stream := load(path) as AudioStream
	if stream == null:
		return
	if stream is AudioStreamOggVorbis:
		(stream as AudioStreamOggVorbis).loop = true
	_music_player.stream = stream
	_music_player.volume_db = volume_db
	_music_player.play()


## Two open enemy packs along the Frozen Alps ridge.
func _spawn_open_world_packs() -> void:
	var packs := FrozenAlpsMap.ridge_pack_spots()
	if packs.size() < 2:
		return
	var offsets: Array[Vector3] = [
		Vector3(-1.4, 0.0, -1.2),
		Vector3(1.4, 0.0, -1.2),
		Vector3(-1.4, 0.0, 1.2),
		Vector3(1.4, 0.0, 1.2),
	]
	var first: Array[Enemy] = [
		Enemy.from_archetype(FrozenAlpsRoster.make_berserker(), EnemyArchetype.TIER_NORMAL, player),
		Enemy.from_archetype(FrozenAlpsRoster.make_archer(), EnemyArchetype.TIER_NORMAL, player),
		Enemy.from_archetype(FrozenAlpsRoster.make_relic_caller(), EnemyArchetype.TIER_NORMAL, player),
		Enemy.from_archetype(FrozenAlpsRoster.make_archer(), EnemyArchetype.TIER_EPIC, player),
	]
	var second: Array[Enemy] = [
		Enemy.from_archetype(FrozenAlpsRoster.make_berserker(), EnemyArchetype.TIER_NORMAL, player),
		Enemy.from_archetype(FrozenAlpsRoster.make_relic_caller(), EnemyArchetype.TIER_EPIC, player),
		Enemy.from_archetype(FrozenAlpsRoster.make_archer(), EnemyArchetype.TIER_NORMAL, player),
		Enemy.from_archetype(FrozenAlpsRoster.make_berserker(), EnemyArchetype.TIER_NORMAL, player),
	]
	for i in 4:
		_spawn_enemy(first[i], packs[0] + offsets[i], false)
		_spawn_enemy(second[i], packs[1] + offsets[i], false)


func _start_gauntlet() -> void:
	gauntlet_started = true
	gauntlet_wave = 1
	map.set_gauntlet_sealed(true)
	_play_music(GAUNTLET_MUSIC, -10.0)
	hud.show_message("Runic Frost Gauntlet — Sealed!", "Ancient ice runes seal the gauntlet!\nSurvive 2 waves to open the Black-Ice Citadel.", 3.8)
	_spawn_gauntlet_wave(1)


func _spawn_gauntlet_wave(num: int) -> void:
	gauntlet_wave = num
	_gauntlet_enemies.clear()
	var spots := FrozenAlpsMap.gauntlet_pack_spots()
	if num == 1:
		_gauntlet_enemies.append(_spawn_enemy(Enemy.from_archetype(FrozenAlpsRoster.make_berserker(), EnemyArchetype.TIER_EPIC, player), spots[0], true))
		_gauntlet_enemies.append(_spawn_enemy(Enemy.from_archetype(FrozenAlpsRoster.make_archer(), EnemyArchetype.TIER_NORMAL, player), spots[1 % spots.size()], true))
		_gauntlet_enemies.append(_spawn_enemy(Enemy.from_archetype(FrozenAlpsRoster.make_archer(), EnemyArchetype.TIER_NORMAL, player), spots[2 % spots.size()], true))
		_gauntlet_enemies.append(_spawn_enemy(Enemy.from_archetype(FrozenAlpsRoster.make_relic_caller(), EnemyArchetype.TIER_NORMAL, player), spots[3 % spots.size()], true))
	else:
		_gauntlet_enemies.append(_spawn_enemy(Enemy.from_archetype(FrozenAlpsRoster.make_frost_giant(), EnemyArchetype.TIER_BOSS, player), spots[0], true))
		_gauntlet_enemies.append(_spawn_enemy(Enemy.from_archetype(FrozenAlpsRoster.make_archer(), EnemyArchetype.TIER_EPIC, player), spots[1 % spots.size()], true))
		_gauntlet_enemies.append(_spawn_enemy(Enemy.from_archetype(FrozenAlpsRoster.make_relic_caller(), EnemyArchetype.TIER_EPIC, player), spots[2 % spots.size()], true))
	_update_quest()


func _start_boss_encounter() -> void:
	boss_started = true
	map.set_boss_sealed(true)
	_play_music(BOSS_MUSIC, -8.0)
	var boss_data := FrozenAlpsRoster.make_black_ice_matriarch()
	_boss_enemy = _spawn_enemy(Enemy.from_boss(boss_data, player), FrozenAlpsMap.BOSS_SPAWN, true)
	hud.bind_boss(_boss_enemy, boss_data.title)
	hud.show_message("Region Boss", "BLACK-ICE MATRIARCH\nSovereign of the Frozen Alps", 4.5)
	_update_quest()


func _spawn_enemy(enemy: Enemy, spot: Vector3, portal_fx: bool) -> Enemy:
	enemy.position = spot
	add_child(enemy)
	alive_enemies.append(enemy)
	enemy.died.connect(_on_enemy_died)
	if portal_fx:
		ShadowPortal.spawn(self, spot, 1.15, FrozenAlpsRoster.TRUE_ICE_CYAN, FrozenAlpsRoster.FROST_GLOW, Color(0.03, 0.06, 0.12, 0.9), 1.1)
	return enemy


func _on_enemy_died(enemy: Enemy) -> void:
	alive_enemies.erase(enemy)
	_gauntlet_enemies.erase(enemy)
	if run_over:
		return

	if gauntlet_started and not gauntlet_cleared and _gauntlet_enemies.is_empty():
		if gauntlet_wave == 1:
			var heal := player.health.max_health * 0.25
			player.health.heal(heal)
			hud.show_message("Runic Frost Gauntlet", "Wave 1/2 cleared!  +%.0f HP\nGlacial Colossus approaching!" % heal, 2.4)
			get_tree().create_timer(1.2).timeout.connect(func() -> void:
				if not run_over and is_inside_tree():
					_spawn_gauntlet_wave(2)
			)
		else:
			gauntlet_cleared = true
			map.set_gauntlet_sealed(false)
			map.set_boss_path_open(true)
			var heal := player.health.max_health * 0.35
			player.health.heal(heal)
			hud.show_message("Frost Seal Shattered!", "The Runic Frost Gauntlet is cleared!  +%.0f HP\nChoose a System Upgrade, then head east to the Black-Ice Citadel." % heal, 3.8)
			UpgradePicker.show_for(self, player)

	if boss_started and enemy == _boss_enemy:
		run_over = true
		victory = true
		hud.clear_boss()
		map.set_boss_sealed(false)
		hud.set_quest("Frozen Alps Conquered!   Black-Ice Matriarch Defeated")
		hud.show_message("Region Cleared!", "THE BLACK-ICE MATRIARCH FALLS!\nThe Frozen Alps are conquered!\nPress Space or R to run again, or Esc for champion select.", 30.0)
		return

	_update_quest()


func _on_player_died() -> void:
	run_over = true
	victory = false
	hud.set_quest("Fallen in the Frozen Alps   Space / R to restart")
	hud.show_message("System", "%s has fallen in the Frozen Alps.\nPress Space or R to try again, or Esc for champion select." % player.champion.display_name, 30.0)


func _update_quest() -> void:
	if boss_started:
		hud.set_quest("Black-Ice Citadel   Defeat the Black-Ice Matriarch")
	elif gauntlet_started and not gauntlet_cleared:
		hud.set_quest("Runic Frost Gauntlet   Wave %d / 2   (%d left)" % [gauntlet_wave, _gauntlet_enemies.size()])
	elif gauntlet_cleared:
		hud.set_quest("Frozen Alps   Head east to the Black-Ice Citadel")
	else:
		hud.set_quest("Frozen Alps   Advance east to the Runic Frost Gauntlet")
