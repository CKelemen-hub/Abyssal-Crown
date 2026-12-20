extends Node3D
## The starter room: the blossom pond (game/levels/blossom_pond), with training
## dummies and a "break 5 dummies" quest. Everything is built in code, so it can
## change without touching the editor.
## Plays as the champion picked on the select screen (GameState.champion).

const SELECT_SCENE := "res://game/character_select.tscn"
const MAIN_SCENE := "res://game/main.tscn"
const HOLLOW_ABYSS_SCENE := "res://game/hollow_abyss.tscn"
const FROZEN_ALPS_SCENE := "res://game/frozen_alps.tscn"
const QUEST_GOAL := 5

var player: Player
var camera: FollowCamera
var hud: Hud
var room: BlossomPond
var _broken_count := 0
var _player_dead := false


func _ready() -> void:
	_build_environment()
	_build_room()
	_spawn_player(GameState.champion)
	_spawn_dummies()
	room.add_wader(player)
	hud = Hud.new()
	add_child(hud)
	hud.bind_player(player)
	player.died.connect(_on_player_died)
	_update_quest()
	VfxPrewarm.warm_up(self)
	hud.show_message("System", "%s enters the Blossom Pond.\nBreak %d training dummies — or press H for Hollow Abyss / F for Frozen Alps." % [player.champion.display_name, QUEST_GOAL], 5.5)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		Engine.time_scale = 1.0
		get_tree().change_scene_to_file(SELECT_SCENE)
		return
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_H:
		Engine.time_scale = 1.0
		get_tree().change_scene_to_file(HOLLOW_ABYSS_SCENE)
		return
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_F:
		Engine.time_scale = 1.0
		get_tree().change_scene_to_file(FROZEN_ALPS_SCENE)
		return
	if _player_dead and (event.is_action_pressed("dash") or event.is_action_pressed("ultimate")):
		restart_run()


func restart_run() -> void:
	Engine.time_scale = 1.0
	get_tree().change_scene_to_file(MAIN_SCENE)


func _on_player_died() -> void:
	_player_dead = true
	hud.set_quest("Fallen   Press Space or R to restart")
	hud.show_message("System", "%s has fallen.\nPress Space or R to try again, or Esc for champion select." % player.champion.display_name, 30.0)


# --- Mood and room: the blossom pond builds itself (lights, mist, rain) --------

func _build_environment() -> void:
	var world_env := WorldEnvironment.new()
	world_env.environment = BlossomPond.make_environment()
	add_child(world_env)


func _build_room() -> void:
	room = BlossomPond.new()
	room.name = "Room"
	add_child(room)


# --- Characters --------------------------------------------------------------

func _spawn_player(champion: ChampionData) -> void:
	player = Player.new()
	player.name = "Player"
	player.champion = champion
	player.position = BlossomPond.PLAYER_SPAWN
	add_child(player)

	camera = FollowCamera.new()
	camera.name = "Camera"
	camera.target = player
	add_child(camera)
	camera.make_current()
	player.camera = camera


func _spawn_dummies() -> void:
	for spot in BlossomPond.DUMMY_SPOTS:
		var dummy := TrainingDummy.new()
		dummy.position = spot
		add_child(dummy)
		dummy.broken.connect(_on_dummy_broken)
		room.add_wader(dummy)


func _on_dummy_broken() -> void:
	_broken_count += 1
	_update_quest()
	if _broken_count == QUEST_GOAL:
		hud.show_message("System", "Quest complete!\nLevel up!   Lv. 1  >  Lv. 2", 5.0)


func _update_quest() -> void:
	if _broken_count >= QUEST_GOAL:
		hud.set_quest("Quest complete")
	else:
		hud.set_quest("Quest   Break training dummies   %d / %d" % [_broken_count, QUEST_GOAL])
