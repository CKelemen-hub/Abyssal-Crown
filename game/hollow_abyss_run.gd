extends Node3D
## Playable Hollow Abyss dungeon run (B-2): Sunken Obsidian Sanctum arena with
## 4 escalating waves (T1 Normal -> T2 Epic -> T3 Mini-boss -> The Hollow
## Sovereign final boss). Uses ShadowPortal VFX for enemy spawns, HUD quest
## tracking, System announcements, player death & instant restart.

const SELECT_SCENE := "res://game/character_select.tscn"
const THIS_SCENE := "res://game/hollow_abyss.tscn"
const TOTAL_WAVES := 4

var player: Player
var camera: FollowCamera
var hud: Hud
var room: HollowAbyssSanctum

var wave := 0
var alive_enemies: Array[Enemy] = []
var run_over := false
var victory := false


func _ready() -> void:
	var env := WorldEnvironment.new()
	env.environment = HollowAbyssSanctum.make_environment()
	add_child(env)

	room = HollowAbyssSanctum.new()
	room.name = "Room"
	add_child(room)

	player = Player.new()
	player.name = "Player"
	player.champion = GameState.champion
	player.position = HollowAbyssSanctum.PLAYER_SPAWN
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

	hud.show_message("System", "%s enters the Hollow Abyss.\nSurvive 4 waves and defeat The Hollow Sovereign." % player.champion.display_name, 4.5)
	_start_wave(1)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		Engine.time_scale = 1.0
		get_tree().change_scene_to_file(SELECT_SCENE)
		return
	if run_over and (event.is_action_pressed("dash") or event.is_action_pressed("ultimate")):
		Engine.time_scale = 1.0
		get_tree().change_scene_to_file(THIS_SCENE)


func _start_wave(wave_number: int) -> void:
	wave = wave_number
	alive_enemies.clear()
	var spots := HollowAbyssSanctum.ENEMY_SPOTS
	match wave:
		1:
			_spawn_enemy(Enemy.from_archetype(HollowAbyssRoster.make_juggernaut(), EnemyArchetype.TIER_NORMAL, player), spots[0])
			_spawn_enemy(Enemy.from_archetype(HollowAbyssRoster.make_revenant(), EnemyArchetype.TIER_NORMAL, player), spots[1])
			_spawn_enemy(Enemy.from_archetype(HollowAbyssRoster.make_wraith(), EnemyArchetype.TIER_NORMAL, player), spots[2])
		2:
			_spawn_enemy(Enemy.from_archetype(HollowAbyssRoster.make_juggernaut(), EnemyArchetype.TIER_EPIC, player), spots[0])
			_spawn_enemy(Enemy.from_archetype(HollowAbyssRoster.make_revenant(), EnemyArchetype.TIER_EPIC, player), spots[1])
			_spawn_enemy(Enemy.from_archetype(HollowAbyssRoster.make_wraith(), EnemyArchetype.TIER_NORMAL, player), spots[2])
		3:
			_spawn_enemy(Enemy.from_archetype(HollowAbyssRoster.make_juggernaut(), EnemyArchetype.TIER_BOSS, player), HollowAbyssSanctum.BOSS_SPAWN)
			_spawn_enemy(Enemy.from_archetype(HollowAbyssRoster.make_wraith(), EnemyArchetype.TIER_NORMAL, player), spots[3])
			_spawn_enemy(Enemy.from_archetype(HollowAbyssRoster.make_wraith(), EnemyArchetype.TIER_NORMAL, player), spots[4])
		4:
			var boss := Enemy.from_boss(HollowAbyssRoster.make_hollow_sovereign(), player)
			_spawn_enemy(boss, HollowAbyssSanctum.BOSS_SPAWN)
			hud.show_message("Boss Encounter", "THE HOLLOW SOVEREIGN\nRuler of the Hollow Abyss", 4.5)
	_update_quest()


func _spawn_enemy(enemy: Enemy, spot: Vector3) -> void:
	enemy.position = spot
	add_child(enemy)
	alive_enemies.append(enemy)
	enemy.died.connect(_on_enemy_died)
	ShadowPortal.spawn(self, spot, 1.15, HollowAbyssSanctum.TEAL_FLAME, Color(0.58, 0.32, 0.95), Color(0.04, 0.03, 0.08, 0.9), 1.1)


func _on_enemy_died(enemy: Enemy) -> void:
	alive_enemies.erase(enemy)
	if run_over:
		return
	_update_quest()
	if alive_enemies.is_empty():
		if wave < TOTAL_WAVES:
			var heal := player.health.max_health * 0.3
			player.health.heal(heal)
			hud.show_message("System", "Wave %d cleared!  +%.0f HP\nNext wave incoming..." % [wave, heal], 2.4)
			var next_wave := wave + 1
			get_tree().create_timer(1.8).timeout.connect(func() -> void:
				if not run_over and is_inside_tree():
					_start_wave(next_wave)
			)
		else:
			run_over = true
			victory = true
			hud.set_quest("Hollow Abyss Conquered!   Space / R to play again")
			hud.show_message("System", "THE HOLLOW SOVEREIGN FALLS!\nLevel Up!  Press Space or R to run again, or Esc for champion select.", 30.0)


func _on_player_died() -> void:
	run_over = true
	victory = false
	hud.set_quest("Fallen on Wave %d/%d   Space / R to restart" % [wave, TOTAL_WAVES])
	hud.show_message("System", "%s has fallen in the Hollow Abyss.\nPress Space or R to try again, or Esc for champion select." % player.champion.display_name, 30.0)


func _update_quest() -> void:
	var label := "Boss: The Hollow Sovereign" if wave == TOTAL_WAVES else "Wave %d / %d   %d enemies left" % [wave, TOTAL_WAVES, alive_enemies.size()]
	hud.set_quest("Hollow Abyss   %s" % label)
