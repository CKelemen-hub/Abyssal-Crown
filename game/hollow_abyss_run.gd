extends Node3D
## Playable Hollow Abyss region run (Path of Exile x Hades connected traversal):
##   Zone 1: Sunken Obsidian Sanctum (open pack)
##   Zone 2: Twin-Lane Root Corridor (open packs across both lanes & bridge)
##   Zone 3: Sunken Archive Courtyard (locked 2-wave story gauntlet -> unseals Cathedral)
##   Zone 4: Spectral Cathedral Boss Arena (The Hollow Sovereign -> opens Frozen Alps portal)

const SELECT_SCENE := "res://game/character_select.tscn"
const THIS_SCENE := "res://game/hollow_abyss.tscn"

var player: Player
var camera: FollowCamera
var hud: Hud
var map: HollowAbyssMap

var alive_enemies: Array[Enemy] = []
var gauntlet_wave := 0
var archive_started := false
var archive_cleared := false
var boss_started := false
var run_over := false
var victory := false

var _gauntlet_enemies: Array[Enemy] = []
var _boss_enemy: Enemy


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

	_spawn_open_world_packs()
	hud.show_message("Hollow Abyss", "%s enters the Sunken Obsidian Sanctum.\nPush north through the Corridor and Archive to face The Hollow Sovereign." % player.champion.display_name, 5.0)
	_update_quest()


func _physics_process(_delta: float) -> void:
	if run_over or player == null:
		return
	var pz := player.global_position.z
	if not archive_started and pz <= HollowAbyssMap.ARCHIVE_TRIGGER_Z:
		_start_archive_gauntlet()
	if archive_cleared and not boss_started and pz <= HollowAbyssMap.BOSS_TRIGGER_Z:
		_start_boss_encounter()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		Engine.time_scale = 1.0
		get_tree().change_scene_to_file(SELECT_SCENE)
		return
	if run_over and (event.is_action_pressed("dash") or event.is_action_pressed("ultimate")):
		Engine.time_scale = 1.0
		get_tree().change_scene_to_file(THIS_SCENE)


func _spawn_open_world_packs() -> void:
	# Zone 1: Sunken Obsidian Sanctum pack (T1 Normal)
	_spawn_enemy(Enemy.from_archetype(HollowAbyssRoster.make_juggernaut(), EnemyArchetype.TIER_NORMAL, player), Vector3(-3.5, 0.0, -4.5), false)
	_spawn_enemy(Enemy.from_archetype(HollowAbyssRoster.make_revenant(), EnemyArchetype.TIER_NORMAL, player), Vector3(3.5, 0.0, -5.5), false)
	_spawn_enemy(Enemy.from_archetype(HollowAbyssRoster.make_wraith(), EnemyArchetype.TIER_NORMAL, player), Vector3(0.0, 0.0, -9.5), false)

	# Zone 2: Twin-Lane Root Corridor packs (left lane, central bridge, right lane)
	_spawn_enemy(Enemy.from_archetype(HollowAbyssRoster.make_revenant(), EnemyArchetype.TIER_EPIC, player), Vector3(-5.8, 0.0, -24.0), false)
	_spawn_enemy(Enemy.from_archetype(HollowAbyssRoster.make_wraith(), EnemyArchetype.TIER_NORMAL, player), Vector3(5.8, 0.0, -25.0), false)
	_spawn_enemy(Enemy.from_archetype(HollowAbyssRoster.make_juggernaut(), EnemyArchetype.TIER_NORMAL, player), Vector3(0.0, 0.0, -30.0), false)
	_spawn_enemy(Enemy.from_archetype(HollowAbyssRoster.make_revenant(), EnemyArchetype.TIER_EPIC, player), Vector3(5.8, 0.0, -38.0), false)
	_spawn_enemy(Enemy.from_archetype(HollowAbyssRoster.make_wraith(), EnemyArchetype.TIER_NORMAL, player), Vector3(-5.8, 0.0, -39.0), false)


func _start_archive_gauntlet() -> void:
	archive_started = true
	gauntlet_wave = 1
	map.set_archive_sealed(true)
	hud.show_message("Sunken Archive — Sealed!", "The archive gates lock behind a spectral seal!\nSurvive 2 gauntlet waves to break the barrier.", 3.8)
	_spawn_gauntlet_wave(1)


func _spawn_gauntlet_wave(num: int) -> void:
	gauntlet_wave = num
	_gauntlet_enemies.clear()
	if num == 1:
		_gauntlet_enemies.append(_spawn_enemy(Enemy.from_archetype(HollowAbyssRoster.make_juggernaut(), EnemyArchetype.TIER_EPIC, player), Vector3(-5.0, 0.0, -60.0), true))
		_gauntlet_enemies.append(_spawn_enemy(Enemy.from_archetype(HollowAbyssRoster.make_wraith(), EnemyArchetype.TIER_NORMAL, player), Vector3(4.5, 0.0, -63.0), true))
		_gauntlet_enemies.append(_spawn_enemy(Enemy.from_archetype(HollowAbyssRoster.make_wraith(), EnemyArchetype.TIER_NORMAL, player), Vector3(-4.0, 0.0, -68.0), true))
	else:
		_gauntlet_enemies.append(_spawn_enemy(Enemy.from_archetype(HollowAbyssRoster.make_juggernaut(), EnemyArchetype.TIER_BOSS, player), Vector3(0.0, 0.0, -65.0), true))
		_gauntlet_enemies.append(_spawn_enemy(Enemy.from_archetype(HollowAbyssRoster.make_revenant(), EnemyArchetype.TIER_EPIC, player), Vector3(-5.5, 0.0, -61.0), true))
	_update_quest()


func _start_boss_encounter() -> void:
	boss_started = true
	map.set_boss_sealed(true)
	var boss_data := HollowAbyssRoster.make_hollow_sovereign()
	_boss_enemy = _spawn_enemy(Enemy.from_boss(boss_data, player), HollowAbyssMap.BOSS_SPAWN, true)
	hud.bind_boss(_boss_enemy, boss_data.title)
	hud.show_message("Region Boss", "THE HOLLOW SOVEREIGN\nDefeat him to unlock the Frozen Alps.", 4.5)
	_update_quest()


func _spawn_enemy(enemy: Enemy, spot: Vector3, portal_fx: bool) -> Enemy:
	enemy.position = spot
	add_child(enemy)
	alive_enemies.append(enemy)
	enemy.died.connect(_on_enemy_died)
	if portal_fx:
		ShadowPortal.spawn(self, spot, 1.15, HollowAbyssMap.TEAL_FLAME, HollowAbyssMap.VIOLET_GLOW, Color(0.04, 0.03, 0.08, 0.9), 1.1)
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
			hud.show_message("Archive Gauntlet", "Wave 1/2 cleared!  +%.0f HP\nMini-boss incoming!" % heal, 2.4)
			get_tree().create_timer(1.2).timeout.connect(func() -> void:
				if not run_over and is_inside_tree():
					_spawn_gauntlet_wave(2)
			)
		else:
			archive_cleared = true
			map.set_archive_sealed(false)
			var heal := player.health.max_health * 0.35
			player.health.heal(heal)
			hud.show_message("Seal Broken!", "The Sunken Archive is cleared!  +%.0f HP\nChoose a System Upgrade, then proceed north." % heal, 3.8)
			UpgradePicker.show_for(self, player)

	if boss_started and enemy == _boss_enemy:
		run_over = true
		victory = true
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
	hud.set_quest("Fallen in the Hollow Abyss   Space / R to restart")
	hud.show_message("System", "%s has fallen in the Hollow Abyss.\nPress Space or R to try again, or Esc for champion select." % player.champion.display_name, 30.0)


func _update_quest() -> void:
	if boss_started:
		hud.set_quest("Spectral Cathedral   Defeat The Hollow Sovereign")
	elif archive_started and not archive_cleared:
		hud.set_quest("Sunken Archive Gauntlet   Wave %d / 2   (%d left)" % [gauntlet_wave, _gauntlet_enemies.size()])
	elif archive_cleared:
		hud.set_quest("Hollow Abyss   Enter the Spectral Cathedral (North)")
	else:
		hud.set_quest("Hollow Abyss   Push North through the Corridor to the Archive")
