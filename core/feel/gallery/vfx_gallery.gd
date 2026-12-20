extends Node3D
## Effect gallery: plays every effect class in core/feel at the gameplay camera
## (offset (0, 15, 10) from the focus, 40 degree field of view) on a plain
## one-metre grid, with simple stand-in bodies, and can save screenshots.
## The colours below are sample values for checking the look; real colours
## come from whoever calls the effects.
##
## Godot.exe --path <project> res://core/feel/gallery/vfx_gallery.tscn -- <png folder> [effect numbers]
## No folder: plays the tour on a loop without saving. "check" as the folder
## runs every effect once without screenshots and quits (works headless).

const FLOOR_SHADER := preload("res://core/feel/gallery/gallery_floor.gdshader")
const CAMERA_OFFSET := Vector3(0.0, 15.0, 10.0)

const TEAL := Color(0.31, 0.859, 0.784)
const OBSIDIAN := Color(0.043, 0.055, 0.082)
const VIOLET := Color(0.62, 0.32, 1.0)
const BLOOD := Color(0.78, 0.04, 0.1)
const BLOOD_HOT := Color(1.0, 0.702, 0.714)
const CYAN := Color(0.365, 0.902, 1.0)
const TURQUOISE := Color(0.0, 0.796, 0.902)
const SILVER := Color(0.878, 0.886, 0.925)
const BOLT := Color(0.72, 0.86, 1.0)
const ELECTRIC_BLUE := Color(0.23, 0.51, 0.96)

var _out_dir := ""
var _save := false
var _only: Array[int] = []
var _camera: Camera3D
var _focus := Vector3.ZERO
var _stage: Node3D
var _label: Label
var _actor: Node3D


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		_out_dir = args[0]
		_save = _out_dir != "check" and DisplayServer.get_name() != "headless"
		if _save:
			DirAccess.make_dir_recursive_absolute(_out_dir)
		for i in range(1, args.size()):
			_only.append(int(args[i]))
	_build_world()
	while true:
		await _tour()
		if _out_dir != "":
			break
	print("VFX gallery: done")
	get_tree().quit()


func _process(_delta: float) -> void:
	_camera.global_position = _focus + CAMERA_OFFSET
	_camera.look_at(_focus + Vector3.UP, Vector3.UP)


func _tour() -> void:
	var steps: Array[Callable] = [
		_ink_slash, _decoy, _sigil_pulse, _shadow_portal, _dimension_slash,
		_claw_and_cone, _wind_cyclone, _storm_sphere, _spirit_beam, _tempest_dragon,
		_dimensional_rift,
	]
	for i in steps.size():
		var number := i + 1
		if not _only.is_empty() and not _only.has(number):
			continue
		_reset_stage()
		await steps[i].call()
		await _wait(0.6)


# --- Effects ----------------------------------------------------------------------

func _ink_slash() -> void:
	_title("01 InkSlash + FloorSigil")
	_actor = _mannequin(OBSIDIAN, VIOLET, Vector3.ZERO, Vector3.FORWARD)
	var dummy := _dummy(Vector3(0.0, 0.0, -2.0))
	_focus = Vector3(0.0, 0.0, -0.8)
	await _wait(0.3)
	var ink := Color(OBSIDIAN, 0.92)
	var core := Color(VIOLET, 0.2)
	InkSlash.spawn(_stage, Vector3.ZERO, Vector3.FORWARD, 2.2, 150.0, ink, TEAL, 0.32, core, TEAL, false, 0.9, VIOLET)
	await _wait(0.1)
	await _shot("01a_ink_slash_sweep")
	await _wait(0.25)
	InkSlash.spawn(_stage, Vector3.ZERO, Vector3.FORWARD, 2.0, 360.0, ink, TEAL, 0.36, core, TEAL, true, 0.9, VIOLET)
	await _wait(0.12)
	await _shot("01b_ink_slash_spin")
	await _wait(0.3)
	InkSlash.spawn(_stage, Vector3.ZERO, Vector3.FORWARD, 2.8, 50.0, ink, TEAL, 0.3, core, TEAL, false, 0.9, VIOLET)
	FloorSigil.attach(dummy, 1.25, TEAL, Color(0.08, 0.03, 0.16, 0.6), 6.0, Color(VIOLET, 0.5))
	await _wait(0.16)
	await _shot("01c_ink_slash_mark_and_burn")
	await _wait(0.9)
	await _shot("01d_floor_sigil_pulse")


func _decoy() -> void:
	_title("02 AfterimageDecoy")
	_actor = _mannequin(OBSIDIAN, VIOLET, Vector3(-2.0, 0.0, 0.0), Vector3.RIGHT)
	_focus = Vector3(0.0, 0.0, 0.0)
	await _wait(0.3)
	var style := AfterimageDecoy.Style.new()
	style.rim = VIOLET
	style.eyes = TEAL
	style.wisps = TEAL
	style.lightning = VIOLET
	AfterimageDecoy.spawn(_stage, _actor, style, 0.6)
	AfterimageDecoy.trail(_stage, Vector3(-2.0, 0.0, 0.0), Vector3(3.0, 0.0, 0.0), TEAL, VIOLET, 0.55)
	var tween := _actor.create_tween()
	tween.tween_property(_actor, "position", Vector3(3.0, 0.0, 0.0), 0.2)
	await _wait(0.15)
	await _shot("02a_decoy_standing")
	await _wait(0.3)
	await _shot("02b_decoy_mist")
	await _wait(0.12)
	await _shot("02c_decoy_implode")


func _sigil_pulse() -> void:
	_title("03 SigilPulse + TetherBeam")
	_actor = _mannequin(OBSIDIAN, VIOLET, Vector3.ZERO, Vector3.FORWARD)
	var targets: Array = []
	for spot in [Vector3(-3.5, 0.0, -2.0), Vector3(3.2, 0.0, -2.5), Vector3(0.5, 0.0, -4.4)]:
		targets.append(_dummy(spot))
	_focus = Vector3(0.0, 0.0, -1.2)
	await _wait(0.3)
	SigilPulse.spawn(_stage, Vector3.ZERO, 5.0, BLOOD, BLOOD_HOT, targets, 0.9)
	await _wait(0.1)
	for t in targets:
		var dummy := t as Node3D
		var pull := dummy.create_tween()
		pull.tween_interval(0.05)
		pull.tween_property(dummy, "position", dummy.position * 0.55, 0.35).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	await _shot("03a_sigil_grow_tethers")
	await _wait(0.2)
	await _shot("03b_sigil_full")
	await _wait(0.3)
	await _shot("03c_sigil_fading")


func _shadow_portal() -> void:
	_title("04 ShadowPortal (Shadow Soldiers)")
	_actor = _mannequin(OBSIDIAN, VIOLET, Vector3(-1.8, 0.0, 0.5), Vector3.RIGHT)
	_focus = Vector3(0.0, 0.0, 0.0)
	await _wait(0.3)
	ShadowPortal.slam(_stage, Vector3(-0.6, 0.0, 0.5), TEAL, VIOLET, 0.9)
	await _wait(0.12)
	await _shot("04a_portal_slam")
	ShadowPortal.spawn(_stage, Vector3(1.4, 0.0, -0.8), 1.15, TEAL, VIOLET, Color(OBSIDIAN, 0.92), 1.6)
	ShadowPortal.spawn(_stage, Vector3(1.8, 0.0, 1.3), 1.15, TEAL, VIOLET, Color(OBSIDIAN, 0.92), 1.6)
	await _wait(0.45)
	await _shot("04b_portal_pillars")


func _dimension_slash() -> void:
	_title("05 DimensionSlash (Void Severance)")
	_actor = _mannequin(OBSIDIAN, VIOLET, Vector3(-2.5, 0.0, 1.5), Vector3.FORWARD)
	var spots := [Vector3(-1.5, 0.0, -1.8), Vector3(2.2, 0.0, -1.2), Vector3(0.5, 0.0, 1.2)]
	for sp in spots:
		_dummy(sp)
	_focus = Vector3(0.0, 0.0, -0.3)
	await _wait(0.3)
	DimensionSlash.draw(_stage, Vector3(-2.5, 0.0, 1.5), TEAL, VIOLET)
	await _wait(0.12)
	DimensionSlash.cut(_stage, Vector3(-2.5, 0.0, 1.5), spots[0], TEAL, VIOLET, 0.55, BLOOD)
	await _wait(0.09)
	DimensionSlash.cut(_stage, spots[0], spots[1], TEAL, VIOLET, 0.46, BLOOD)
	await _wait(0.09)
	DimensionSlash.cut(_stage, spots[1], spots[2], TEAL, VIOLET, 0.37, BLOOD)
	await _wait(0.12)
	await _shot("05a_dimension_cuts")
	await _wait(0.35)
	for sp in spots:
		DimensionSlash.shatter(_stage, sp, TEAL, VIOLET, BLOOD)
	await _wait(0.1)
	await _shot("05b_dimension_shatter")


func _claw_and_cone() -> void:
	_title("06 ClawTrail + ThunderCone")
	_actor = _mannequin(Color(0.12, 0.16, 0.23), CYAN, Vector3.ZERO, Vector3.FORWARD)
	_focus = Vector3(0.0, 0.0, -1.0)
	await _wait(0.3)
	ClawTrail.spawn(_stage, Vector3.ZERO, Vector3.FORWARD, 2.0, 0.0, TURQUOISE, SILVER, BOLT, 0.26)
	await _wait(0.07)
	await _shot("06a_claw_jab")
	await _wait(0.35)
	ClawTrail.spawn(_stage, Vector3.ZERO, Vector3.FORWARD, 2.4, 220.0, TURQUOISE, SILVER, BOLT, 0.32, 3, true)
	await _wait(0.1)
	await _shot("06b_claw_kick")
	await _wait(0.4)
	ThunderCone.spawn(_stage, Vector3.ZERO, Vector3.FORWARD, 3.2, 28.0, CYAN, SILVER, BOLT, 0.3)
	await _wait(0.08)
	await _shot("06c_thunder_cone")
	await _wait(0.08)
	await _shot("06d_thunder_cone_late")


func _wind_cyclone() -> void:
	_title("07 WindCyclone")
	var start := Vector3(-2.5, 0.0, 0.5)
	var end := Vector3(2.5, 0.0, 0.5)
	_actor = _mannequin(Color(0.12, 0.16, 0.23), CYAN, start, Vector3.RIGHT)
	_focus = Vector3(0.0, 0.0, 0.0)
	await _wait(0.3)
	WindCyclone.spawn(_stage, start, 1.2, 2.0, TURQUOISE, SILVER, 1.0, BOLT)
	WindCyclone.trail(_stage, start, end, 0.6, TURQUOISE, SILVER, 0.2, 0.45, 0.9, BOLT)
	WindCyclone.wrap(_actor, 0.75, 2.0, TURQUOISE, SILVER, 0.3)
	var tween := _actor.create_tween()
	tween.tween_property(_actor, "position", end, 0.2)
	await _wait(0.12)
	await _shot("07a_wind_wrap_trail")
	await _wait(0.2)
	await _shot("07b_wind_cyclone")
	await _wait(0.4)
	await _shot("07c_wind_cyclone_late")


func _storm_sphere() -> void:
	_title("08 StormSphere + VortexDome")
	_actor = _mannequin(Color(0.12, 0.16, 0.23), CYAN, Vector3(0.0, 0.0, 1.0), Vector3.FORWARD)
	_focus = Vector3(0.0, 0.0, -1.0)
	await _wait(0.3)
	var orb := StormSphere.spawn(_stage, Vector3(0.35, 1.2, -0.55), 0.38, TURQUOISE, SILVER, BOLT, 0.35, _actor)
	await _wait(0.32)
	await _shot("08a_storm_sphere_charged")
	orb.slam(Vector3(0.0, 0.0, -3.0), 0.12, 3.0, 2.0)
	await _wait(0.22)
	await _shot("08b_vortex_dome_impact")
	await _wait(0.8)
	await _shot("08c_vortex_dome_linger")


func _spirit_beam() -> void:
	_title("09 SpiritBeam (Dragon's Roar Beam)")
	_actor = _mannequin(Color(0.12, 0.16, 0.23), CYAN, Vector3(-4.0, 0.0, 0.0), Vector3.RIGHT)
	_focus = Vector3(1.0, 0.0, 0.0)
	await _wait(0.3)
	SpiritBeam.spawn(_stage, Vector3(-3.4, 0.0, 0.0), Vector3.RIGHT, 11.0, 1.4, 0.65, 2.2, CYAN, SILVER, BOLT, ELECTRIC_BLUE)
	await _wait(0.25)
	await _shot("09a_spirit_beam_fire")
	await _wait(0.75)
	await _shot("09b_spirit_beam_ground")


func _tempest_dragon() -> void:
	_title("10 TempestDragon (Twin Dragon Ascension)")
	_actor = _mannequin(Color(0.12, 0.16, 0.23), CYAN, Vector3.ZERO, Vector3.FORWARD)
	_focus = Vector3(0.0, 0.0, 0.0)
	await _wait(0.3)
	TempestDragon.takeoff(_stage, Vector3.ZERO, 2.4, TURQUOISE, SILVER, BOLT, 0.6)
	await _wait(0.2)
	await _shot("10a_tempest_takeoff")
	await _wait(0.35)
	TempestDragon.dive(_stage, Vector3.ZERO, 5.5, 3.0, TURQUOISE, SILVER, BOLT, ELECTRIC_BLUE)
	await _wait(0.22)
	await _shot("10b_tempest_dragon_dive")
	await _wait(0.85)
	await _shot("10c_tempest_dragon_coil")


func _dimensional_rift() -> void:
	_title("11 DimensionalRift (Veyrath Violet + Susanoo Blue)")
	_actor = _mannequin(OBSIDIAN, VIOLET, Vector3(0.0, 0.0, 1.5), Vector3.FORWARD)
	_focus = Vector3(0.0, 0.0, -0.5)
	await _wait(0.3)
	DimensionalRift.spawn(_stage, Vector3(-2.0, 0.0, -1.2), Vector3.FORWARD, 3.4, 3.0)
	DimensionalRift.spawn(_stage, Vector3(2.0, 0.0, -1.2), Vector3.FORWARD, 3.4, 3.0,
		Color(0.16, 0.58, 1.0), Color(0.75, 0.96, 1.0), Color(0.015, 0.08, 0.14, 0.98))
	await _wait(0.22)
	await _shot("11a_dimensional_rift_open")
	await _wait(1.2)
	await _shot("11b_dimensional_rift_hold")


# --- World and stand-ins ----------------------------------------------------------

func _build_world() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.05, 0.08, 0.1)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.36, 0.5, 0.58)
	env.ambient_light_energy = 0.5
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	# Same glow settings as the game's rooms, so effects bloom the same way.
	env.glow_enabled = true
	env.glow_intensity = 0.9
	env.glow_bloom = 0.05
	env.glow_hdr_threshold = 0.9
	var world_env := WorldEnvironment.new()
	world_env.environment = env
	add_child(world_env)

	var sun := DirectionalLight3D.new()
	sun.light_color = Color(0.7, 0.85, 0.95)
	sun.light_energy = 0.8
	sun.shadow_enabled = true
	sun.rotation_degrees = Vector3(-55.0, 150.0, 0.0)
	add_child(sun)

	var ground := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(60.0, 60.0)
	ground.mesh = plane
	var mat := ShaderMaterial.new()
	mat.shader = FLOOR_SHADER
	ground.material_override = mat
	add_child(ground)

	_camera = Camera3D.new()
	_camera.fov = 40.0
	add_child(_camera)
	_camera.make_current()

	var layer := CanvasLayer.new()
	layer.layer = 10
	add_child(layer)
	_label = Label.new()
	_label.position = Vector2(24.0, 18.0)
	_label.add_theme_font_size_override("font_size", 22)
	_label.add_theme_color_override("font_color", Color(0.88, 0.89, 0.93))
	layer.add_child(_label)


func _reset_stage() -> void:
	if _stage:
		_stage.queue_free()
	_stage = Node3D.new()
	_stage.name = "Stage"
	add_child(_stage)


func _title(text: String) -> void:
	_label.text = text


## A plain stand-in body (feet at the origin, facing -Z), built from simple
## shapes with the shared toon look.
func _mannequin(color: Color, rim: Color, spot: Vector3, facing: Vector3) -> Node3D:
	var body := Node3D.new()
	_stage.add_child(body)
	body.position = spot
	body.rotation.y = FxKit.yaw(facing)
	var mat := Toon.material(color, rim, 0.6)
	var skin := Toon.material(Color(0.78, 0.72, 0.7), rim, 0.5)
	_part(body, _capsule(0.11, 0.9), mat, Vector3(-0.13, 0.45, 0.0))
	_part(body, _capsule(0.11, 0.9), mat, Vector3(0.13, 0.45, 0.0))
	_part(body, _capsule(0.24, 0.85), mat, Vector3(0.0, 1.25, 0.0))
	_part(body, _capsule(0.08, 0.75), mat, Vector3(-0.34, 1.2, -0.05))
	_part(body, _capsule(0.08, 0.75), mat, Vector3(0.34, 1.2, -0.05))
	var head := SphereMesh.new()
	head.radius = 0.2
	head.height = 0.4
	_part(body, head, skin, Vector3(0.0, 1.82, 0.0))
	return body


func _dummy(spot: Vector3) -> Node3D:
	var body := Node3D.new()
	_stage.add_child(body)
	body.position = spot
	_part(body, _capsule(0.35, 1.7), Toon.material(Color(0.32, 0.26, 0.2), Color(0.9, 0.7, 0.4), 0.4), Vector3(0.0, 0.85, 0.0))
	return body


func _capsule(radius: float, height: float) -> CapsuleMesh:
	var capsule := CapsuleMesh.new()
	capsule.radius = radius
	capsule.height = height
	return capsule


func _part(parent: Node3D, mesh: Mesh, mat: Material, pos: Vector3) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	parent.add_child(mi)
	return mi


# --- Timing and screenshots -------------------------------------------------------

func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


func _shot(shot_name: String) -> void:
	if not _save:
		return
	await RenderingServer.frame_post_draw
	var image := get_viewport().get_texture().get_image()
	image.save_png(_out_dir.path_join(shot_name + ".png"))
