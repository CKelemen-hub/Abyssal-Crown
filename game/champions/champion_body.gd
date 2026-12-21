class_name ChampionBody
extends Node3D
## A champion's placeholder body, built from simple shapes in their palette with
## the toon look, until a real model replaces it. Plays attack motions, shows the
## charge orb, holds cast poses, and is used both in the dungeon and on the select
## screen. Its forward is -Z.
##
## Cast poses (AbilityData.cast_pose), held from begin_pose() until end_pose():
## &"katana_draw" (Severance), &"spirit_brace" (Dragon's Roar Beam),
## &"spirit_merge" (Twin Dragon Ascension), &"storm_sphere" (Spiraling Tempest: a
## StormSphere in the palm until take_storm_sphere()), &"dagger_slam" (Shadow
## Soldiers: leans in and strikes down as the cast lands). Unknown ids do nothing.

var champion: ChampionData
## Gentle breathing motion. Off on the select screen until hovered.
var idle_enabled := true
## Shape used for dash afterimages.
var ghost_mesh: Mesh
var spirit: SpiritCompanion
## Eye positions in this body's own space (for effects that copy the body).
var eye_points := PackedVector3Array()

var _rig: Node3D
var _model_root: Node3D
var _anim: AnimationPlayer
var _moving := false
var _dead := false
var _action_lock := 0.0
var _weapons: Array[Node3D] = []
var _rest_rotation: Array[Vector3] = []
var _rest_position: Array[Vector3] = []
var _tween: Tween
var _lean_tween: Tween
var _katana: Node3D
var _katana_scabbard_blade: Node3D
var _katana_rest: Transform3D
var _katana_tween: Tween
var _katana_back_socket: Node3D
var _katana_hand_socket: Node3D
var _katana_aura: WeaponAura
var _katana_stance := false
var _dagger_fx: Array[BoneAttachment3D] = []
var _dagger_nodes: Array[Node3D] = []
var _katana_materials: Array[StandardMaterial3D] = []
var _pose: StringName = &""
var _storm_sphere: StormSphere
var _phantom_sphere: PhantomVortexImpact

## Where the storm sphere forms, in this body's space (later the palm socket).
const PALM_OFFSET := Vector3(0.35, 1.2, -0.55)
var _charge_orb: MeshInstance3D
var _charge_material: StandardMaterial3D
var _eye_materials: Array[StandardMaterial3D] = []
var _eye_colors: Array[Color] = []
var _aura: OmniLight3D
var _time := 0.0
var _awake := 1.0

const SKIN := Color(0.86, 0.74, 0.66)


static func create(data: ChampionData) -> ChampionBody:
	var body := ChampionBody.new()
	body.name = "Body"
	body.champion = data
	return body


func _ready() -> void:
	_rig = Node3D.new()
	_rig.name = "Rig"
	add_child(_rig)

	# Orb that grows in front of the champion while an ability charges.
	_charge_orb = MeshInstance3D.new()
	var orb := SphereMesh.new()
	orb.radius = 0.22
	orb.height = 0.44
	_charge_orb.mesh = orb
	_charge_orb.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_charge_material = Glow.material(Color.WHITE)
	_charge_orb.material_override = _charge_material
	_charge_orb.visible = false
	_rig.add_child(_charge_orb)

	if champion.model_scene != null:
		_build_from_model()
	else:
		match champion.body_style:
			&"storm":
				_build_storm()
			_:
				_build_shadow()
	for w in _weapons:
		_rest_rotation.append(w.rotation)
		_rest_position.append(w.position)

	_aura = OmniLight3D.new()
	var shadow := champion.body_style == &"shadow"
	_aura.light_color = Color("b480ff") if shadow else champion.primary_color
	_aura.light_energy = 0.095 if shadow else 0.16
	if shadow:
		_aura.light_specular = 0.12
	_aura.omni_range = 3.0
	_aura.position = Vector3(0.0, 1.3, -0.5)
	add_child(_aura)


func _process(delta: float) -> void:
	_time += delta
	if _model_root == null and idle_enabled:
		_rig.position.y = sin(_time * 2.2) * 0.025
	if _anim != null and not _dead:
		if _action_lock > 0.0:
			_action_lock = maxf(_action_lock - delta, 0.0)
		else:
			var want := "idle"
			if _moving:
				want = "run_katana" if (_katana_stance and _anim.has_animation("run_katana")) else "run"
			elif _katana_stance and _anim.has_animation("katana_idle"):
				want = "katana_idle"
			elif not _katana_stance and _anim.has_animation("combat_idle"):
				want = "combat_idle"
			if _anim.has_animation(want) and _anim.current_animation != want:
				_anim.play(want, 0.08 if (want == "combat_idle" or want == "katana_idle") else 0.12)
	for i in _eye_materials.size():
		var c := _eye_colors[i]
		var energy := (2.0 + sin(_time * 3.0 + i) * 0.4) * (0.6 + 0.4 * _awake)
		_eye_materials[i].albedo_color = Color(c.r * energy, c.g * energy, c.b * energy, 1.0)


# --- Animation -----------------------------------------------------------------

func set_moving(moving: bool) -> void:
	_moving = moving


func play_dash() -> void:
	if _anim != null and _anim.has_animation("dash"):
		_anim.play("dash", 0.05)
		_action_lock = 0.25


func play_death() -> void:
	_dead = true
	_kill_tween()
	if _anim != null and _anim.has_animation("death"):
		var anim_res := _anim.get_animation("death")
		if anim_res != null:
			anim_res.loop_mode = Animation.LOOP_NONE
		_anim.stop()
		_anim.play("death", 0.08)
		_action_lock = anim_res.length if anim_res != null else 2.5


## Plays one combo hit. `speed` scales animation and weapon-swing pace (e.g. 0.5 at base, higher with buffs).
## `combo_index` (0..3) selects dedicated `combo_1`..`combo_4` skeletal clips when present.
func play_attack(step: AttackStep, speed: float = 1.0, combo_index: int = -1) -> void:
	var effective_speed := maxf(speed, 0.1)
	var attack_dur := (step.windup + step.recovery) / effective_speed
	var played_authored_combo := false
	if _anim != null and not _dead:
		var clip := ""
		if champion != null and champion.body_style == &"shadow":
			_spark_daggers()
			if _katana_stance and _anim.has_animation("attack_katana"):
				clip = "attack_katana"
			elif combo_index >= 0 and _anim.has_animation("combo_%d" % (combo_index + 1)):
				clip = "combo_%d" % (combo_index + 1)
				played_authored_combo = true
			elif _anim.has_animation("attack_daggers"):
				clip = "attack_daggers"
		elif champion != null and champion.body_style == &"storm":
			if step.motion == AttackStep.Motion.SPIN and _anim.has_animation("attack_kick"):
				clip = "attack_kick"
			elif _anim.has_animation("attack_combo"):
				clip = "attack_combo"
		if clip.is_empty() and _anim.has_animation("attack"):
			clip = "attack"
		if not clip.is_empty():
			var clip_speed := effective_speed
			if played_authored_combo:
				var anim_res := _anim.get_animation(clip)
				var anim_len := anim_res.length if anim_res != null else attack_dur
				clip_speed = clampf(anim_len / maxf(attack_dur, 0.08), 0.65, 2.2)
			_anim.stop()
			_anim.play(clip, 0.05, clip_speed)
			_action_lock = attack_dur
	_kill_tween()
	_rig.rotation.y = 0.0
	var strike := (step.windup + 0.04) / effective_speed
	var hold := step.recovery * 0.5 / effective_speed
	_tween = create_tween().set_parallel(true)
	for i in _weapons.size():
		var w := _weapons[i]
		var side := 1.0 if i == 0 else -1.0
		match step.motion:
			AttackStep.Motion.SWING:
				w.position = _rest_position[i]
				w.rotation = Vector3(0.0, deg_to_rad(step.swing_from * side), 0.0)
				_tween.tween_property(w, "rotation:y", deg_to_rad(step.swing_to * side), strike).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
			AttackStep.Motion.SPIN:
				w.position = _rest_position[i]
				w.rotation = Vector3(0.0, deg_to_rad(-80.0 * side), 0.0)
			AttackStep.Motion.THRUST:
				w.rotation = Vector3(0.0, deg_to_rad(-6.0 * side), 0.0)
				w.position = _rest_position[i] + Vector3(0.0, 0.0, 0.3)
				_tween.tween_property(w, "position:z", _rest_position[i].z - 0.4, strike).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	if step.motion == AttackStep.Motion.SPIN and not played_authored_combo:
		_tween.tween_property(_rig, "rotation:y", -TAU, strike + 0.08 / effective_speed).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	if spirit:
		spirit.flare()
	_tween.chain().tween_interval(hold)
	_tween.chain().tween_callback(func() -> void: _rig.rotation.y = 0.0)
	_return_to_rest(0.15 / effective_speed, true)


## Returns the live world position of Veyrath's right or left dagger (socket_hand_R/L),
## falling back to hand height at the body origin.
func get_dagger_world_position(right: bool = true) -> Vector3:
	if _model_root != null and is_instance_valid(_model_root):
		var skel := _find_skeleton(_model_root)
		if skel != null:
			var bname := "socket_hand_R" if right else "socket_hand_L"
			var idx := skel.find_bone(bname)
			if idx < 0:
				idx = skel.find_bone("RightHand" if right else "LeftHand")
			if idx >= 0:
				return skel.global_transform * skel.get_bone_global_pose(idx).origin
	var side := 0.32 if right else -0.32
	return global_transform * Vector3(side, 1.08, -0.22)


## Plays a rapid 3-hit twin-dagger flurry (combo_1 -> combo_2 -> combo_4) synced
## to Crimson Dimensional Slashes so each slash visibly launches from his daggers.
func play_crimson_slash_flurry() -> void:
	_spark_daggers()
	if _anim == null or _dead:
		return
	var clips := ["combo_1", "combo_3", "combo_4"]
	var delays := [0.0, 0.18, 0.36]
	_action_lock = 0.72
	for i in clips.size():
		var clip_name: String = clips[i]
		if not _anim.has_animation(clip_name):
			clip_name = "attack"
		if not _anim.has_animation(clip_name):
			continue
		var d: float = delays[i]
		if d <= 0.0:
			_anim.stop()
			_anim.play(clip_name, 0.04, 1.35)
		else:
			var tw := create_tween()
			tw.tween_interval(d)
			tw.tween_callback(func() -> void:
				if not _dead and _anim != null and _anim.has_animation(clip_name):
					_anim.stop()
					_anim.play(clip_name, 0.04, 1.25))


## Puts the weapons back at rest straight away (e.g. when a dash cancels a swing).
func rest() -> void:
	_kill_tween()
	_rig.rotation.y = 0.0
	for i in _weapons.size():
		_weapons[i].rotation = _rest_rotation[i]
		_weapons[i].position = _rest_position[i]


## Shows the charge orb at `amount` (0 to 1) of its full size. Hidden while a pose
## brings its own charge effect (the storm sphere).
func show_charge(color: Color, amount: float) -> void:
	if _pose == &"storm_sphere":
		_charge_orb.visible = false
		return
	if _pose == &"phantom_vortex":
		_charge_orb.visible = false
		if is_instance_valid(_phantom_sphere):
			_phantom_sphere.set_charge_ratio(amount)
		return
	_charge_material.albedo_color = Color(color.r * 2.5, color.g * 2.5, color.b * 2.5, 0.9)
	_charge_orb.scale = Vector3.ONE * lerpf(0.2, 1.0, clampf(amount, 0.0, 1.0))
	_charge_orb.visible = true


func hide_charge() -> void:
	_charge_orb.visible = false


## 0 to 1: how full the champion's charges are (the spirit glows brighter).
func set_charge_level(amount: float) -> void:
	if spirit:
		spirit.set_power(amount)


## Select screen: "asleep" is dim and still, "awake" glows and breathes.
func set_awake(awake: bool, instant: bool = false) -> void:
	idle_enabled = awake
	var glow := 1.0 if awake else 0.0
	var energy := 2.2 if awake else 0.6
	if champion.body_style == &"shadow":
		energy *= 0.11
	elif champion.body_style == &"storm":
		energy *= 0.15
	if not awake:
		_rig.position.y = 0.0
	if instant:
		_awake = glow
		_aura.light_energy = energy
		return
	var tween := create_tween().set_parallel(true)
	tween.tween_property(self, "_awake", glow, 0.3)
	tween.tween_property(_aura, "light_energy", energy, 0.3)


# --- Cast poses (placeholders; task A2-W swaps in the Stitch effects) --------------

## Holds a cast pose until end_pose(). Empty or unknown ids do nothing.
## `charge_time` and `effects_parent` are for poses that spawn an effect.
func begin_pose(pose: StringName, charge_time: float = 0.0, effects_parent: Node = null) -> void:
	end_pose()
	_pose = pose
	match pose:
		&"storm_sphere":
			_vfx_tempest_sphere(charge_time, effects_parent)
		&"katana_draw":
			_vfx_severance_draw()
		&"spirit_brace":
			_vfx_roar_spirit_brace()
		&"spirit_merge":
			_vfx_ascension_merge()
		&"dagger_slam":
			_pose_dagger_slam(charge_time)
		&"phantom_vortex":
			_vfx_phantom_vortex_charge(charge_time, effects_parent)


## Lets go of the current cast pose. Cheap when there is none.
func end_pose() -> void:
	if _pose.is_empty():
		return
	match _pose:
		&"katana_draw":
			_vfx_severance_sheathe()
		&"spirit_brace", &"spirit_merge":
			if spirit:
				spirit.settle()
		&"dagger_slam":
			_lean(0.0, 0.2, Tween.TRANS_QUAD, Tween.EASE_OUT)
		&"storm_sphere":
			# Cancelled before the slam: the orb just goes.
			if is_instance_valid(_storm_sphere):
				_storm_sphere.queue_free()
			_storm_sphere = null
		&"phantom_vortex":
			if spirit:
				spirit.settle()
			if is_instance_valid(_phantom_sphere):
				_phantom_sphere.queue_free()
			_phantom_sphere = null
	_pose = &""


## Hands over the charged Phantom Wind Sphere on release and pins Susanoo's wife
## gracefully at the launch point while he blink-jumps into the ground slam.
func take_phantom_sphere() -> PhantomVortexImpact:
	var orb := _phantom_sphere if is_instance_valid(_phantom_sphere) else null
	_phantom_sphere = null
	if spirit:
		spirit.hold_launch_spot(0.75)
	return orb


func _vfx_phantom_vortex_charge(charge_time: float, effects_parent: Node) -> void:
	if spirit:
		spirit.assist_palm()
	if effects_parent == null:
		return
	_phantom_sphere = PhantomVortexImpact.spawn_sphere(effects_parent, self, Vector3(0.32, 1.32, -0.78), maxf(charge_time, 0.25))


## Hands over the charged storm sphere so it can be slammed (null if there is none).
func take_storm_sphere() -> StormSphere:
	var orb := _storm_sphere if is_instance_valid(_storm_sphere) else null
	_storm_sphere = null
	return orb


## The Stitch Compressed Storm Sphere forming in his palm while Spiraling Tempest charges.
func _vfx_tempest_sphere(charge_time: float, effects_parent: Node) -> void:
	if effects_parent == null:
		return
	var c := champion.fx_colors
	_storm_sphere = StormSphere.spawn(effects_parent, PALM_OFFSET, 0.35, c.get(&"wind", champion.primary_color),
		c.get(&"silver", Color.WHITE), c.get(&"lightning", champion.secondary_color), maxf(charge_time, 0.05), self)


## The katana leaves his back for his right hand, blade forward, and ignites its infused aura.
func _vfx_severance_draw() -> void:
	if _anim != null and not _dead and _anim.has_animation("katana_draw"):
		_anim.stop()
		_anim.play("katana_draw", 0.05)
		_action_lock = minf(_anim.get_animation("katana_draw").length, 0.65)
	if _katana == null:
		return
	_katana.visible = true
	if _katana_scabbard_blade != null and is_instance_valid(_katana_scabbard_blade):
		_katana_scabbard_blade.visible = false
	if _katana_aura:
		_katana_aura.infused = true
	if _katana_hand_socket != null:
		if _katana.get_parent() != _katana_hand_socket:
			_katana.reparent(_katana_hand_socket, false)
		_katana.transform = Transform3D(Basis.from_euler(Vector3(deg_to_rad(-80.0), deg_to_rad(90.0), 0.0)), Vector3.ZERO)
		return
	# Placeholder body fallback: hilt sits in front of his chest.
	_move_katana(Transform3D(Basis.from_euler(Vector3(deg_to_rad(90.0), 0.0, 0.0)), Vector3(0.35, 1.1, -0.9)), 0.08)


## Draws or sheathes Veyrath's Void Katana (safe no-op for non-shadow champions).
func set_katana_drawn(drawn: bool) -> void:
	if champion == null or champion.body_style != &"shadow":
		return
	_katana_stance = drawn
	_set_daggers_visible(not drawn)
	_set_katana_emissive(drawn)
	if drawn:
		_vfx_severance_draw()
	else:
		_vfx_severance_sheathe()


## Tier 2+ Void Katana Stance: keeps the infused katana drawn in hand after Void Severance.
func set_katana_stance(active: bool) -> void:
	set_katana_drawn(active)


func _set_daggers_visible(show: bool) -> void:
	for w in _weapons:
		if is_instance_valid(w):
			w.visible = show
	for fx in _dagger_fx:
		fx.visible = show
	for d in _dagger_nodes:
		if is_instance_valid(d):
			d.visible = show


func _set_katana_emissive(active: bool) -> void:
	for mat in _katana_materials:
		if mat == null:
			continue
		mat.emission_enabled = active
		if active:
			mat.emission = Color(1.0, 0.045, 0.085)
			mat.emission_energy_multiplier = 1.85


func _vfx_severance_sheathe() -> void:
	if _katana == null or _katana_stance:
		return
	if _katana_aura:
		_katana_aura.infused = false
	if _katana_scabbard_blade != null and is_instance_valid(_katana_scabbard_blade):
		_katana_scabbard_blade.visible = true
	if _katana_back_socket != null:
		_katana.visible = false
		if _katana.get_parent() != _katana_back_socket:
			_katana.reparent(_katana_back_socket, false)
		_katana.transform = _katana_rest
		return
	_move_katana(_katana_rest, 0.2)


func _move_katana(to: Transform3D, duration: float) -> void:
	if _katana_tween:
		_katana_tween.kill()
	_katana_tween = create_tween()
	_katana_tween.tween_property(_katana, "transform", to, duration).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)


## Shadow Soldiers: he leans over and drives a dagger down, landing as the charge ends.
## Stand-in motion (the attack clip plus a lean) until a dedicated clip exists.
func _pose_dagger_slam(charge_time: float) -> void:
	var strike := maxf(charge_time, 0.08)
	if _anim != null and _anim.has_animation("attack"):
		_anim.stop()
		var clip := _anim.get_animation("attack").length
		_anim.play("attack", 0.05, clampf(clip * 0.5 / strike, 0.5, 3.0))
		_action_lock = strike + 0.3
	_lean(deg_to_rad(-20.0), strike, Tween.TRANS_BACK, Tween.EASE_IN)


## Tilts the whole body forward (negative) or back upright, separately from swings.
func _lean(angle: float, duration: float, trans: Tween.TransitionType, ease_type: Tween.EaseType) -> void:
	if _lean_tween:
		_lean_tween.kill()
	_lean_tween = create_tween()
	_lean_tween.tween_property(_rig, "rotation:x", angle, duration).set_trans(trans).set_ease(ease_type)


## The spirit moves right behind him and glows, as if pushing her power into the beam.
func _vfx_roar_spirit_brace() -> void:
	if spirit:
		spirit.brace()


## The spirit sinks into him and fades, until the leap has landed.
func _vfx_ascension_merge() -> void:
	if spirit:
		spirit.merge()


func _return_to_rest(duration: float, chained: bool) -> void:
	for i in _weapons.size():
		var first := i == 0
		var rot_tween := _tween.chain() if (chained and first) else _tween
		rot_tween.tween_property(_weapons[i], "rotation", _rest_rotation[i], duration)
		_tween.tween_property(_weapons[i], "position", _rest_position[i], duration)


func _kill_tween() -> void:
	if _tween:
		_tween.kill()
		_tween = null


# --- Shadow champion: tall, narrow, long coat, twin daggers, katana on the back ---

# --- Imported 3D model ---------------------------------------------------------

func _build_from_model() -> void:
	var inst := champion.model_scene.instantiate()
	if inst is Node3D:
		_model_root = inst as Node3D
		_model_root.rotation_degrees.y = champion.model_yaw_degrees
		_rig.add_child(_model_root)
		_anim = _find_animation_player(_model_root)
		if _anim != null:
			if champion.body_style == &"storm" and not _anim.has_animation("combat_idle"):
				# Keep imported clips shared while isolating the added idle to this actor.
				var library := _anim.get_animation_library(&"").duplicate() as AnimationLibrary
				library.add_animation(&"combat_idle", preload("res://game/champions/storm/combat_idle.tres"))
				_anim.remove_animation_library(&"")
				_anim.add_animation_library(&"", library)
			for loop_clip in ["idle", "combat_idle", "katana_idle", "run", "run_katana"]:
				if _anim.has_animation(loop_clip):
					_anim.get_animation(loop_clip).loop_mode = Animation.LOOP_LINEAR
			for oneshot_clip in ["combo_1", "combo_2", "combo_3", "combo_4"]:
				if _anim.has_animation(oneshot_clip):
					_anim.get_animation(oneshot_clip).loop_mode = Animation.LOOP_NONE
			var start_idle := "combat_idle" if _anim.has_animation("combat_idle") else "idle"
			if _anim.has_animation(start_idle):
				_anim.play(start_idle)
				if champion.body_style == &"storm":
					_anim.advance(0.0)
	var ghost := CapsuleMesh.new()
	ghost.radius = 0.36
	ghost.height = 1.65
	ghost_mesh = ghost
	eye_points = PackedVector3Array([Vector3(-0.04, 1.73, -0.08), Vector3(0.04, 1.73, -0.08)])
	if champion.body_style == &"storm":
		spirit = SpiritCompanion.new()
		spirit.name = "Spirit"
		spirit.anchor = self
		add_child(spirit)
	elif champion.body_style == &"shadow":
		_collect_dagger_nodes(_model_root)
		_prepare_shadow_finish()
		_attach_shadow_katana()


func _prepare_shadow_finish() -> void:
	# Keep the source skin and cloth textures, tint only this instance.
	for part: MeshInstance3D in _model_root.find_children("*", "MeshInstance3D"):
		for i in part.mesh.get_surface_count():
			var mat := part.get_active_material(i) as StandardMaterial3D
			if mat == null:
				continue
			var id := mat.resource_name.to_lower()
			if id.contains("shadow_skin") or id.contains("shadow_coat"):
				var local := mat.duplicate() as StandardMaterial3D
				local.albedo_color = Color("c4a39e") if id.contains("skin") else Color("c991b4")
				local.roughness = 0.79
				local.metallic = 0.0
				part.set_surface_override_material(i, local)
	var skeleton := _find_skeleton(_model_root)
	if not skeleton:
		return
	for hand: String in ["LeftHand", "RightHand"]:
		var index := skeleton.find_bone(hand)
		if index < 0:
			continue
		var anchor := BoneAttachment3D.new()
		anchor.bone_name = hand
		skeleton.add_child(anchor)
		_dagger_fx.append(anchor)
		# Convert the forged edge endpoints from bind pose to hand-local space.
		var inv := skeleton.get_bone_global_rest(index).affine_inverse()
		var left := hand == "LeftHand"
		var guard := Vector3(0.7023, 0.9682, -0.0026) if left else Vector3(-0.7057, 0.9676, 0.0114)
		var tip := Vector3(0.9716, 0.6608, -0.1185) if left else Vector3(-0.9919, 0.6572, -0.0357)
		anchor.set_meta("guard", inv * guard)
		anchor.set_meta("tip", inv * tip)


func _spark_daggers() -> void:
	if _katana_stance or _dead:
		return
	for anchor in _dagger_fx:
		LightningArc.spawn(anchor, anchor.get_meta("guard"), anchor.get_meta("tip"),
				Color("ae54ff"), 0.17, 0.016, 0.049, 1)


func _attach_shadow_katana() -> void:
	const KATANA_PATH := "res://assets/characters/shadow/katana040.glb"
	if _model_root == null or not ResourceLoader.exists(KATANA_PATH):
		return
	var scene: PackedScene = load(KATANA_PATH)
	if scene == null:
		return
	var inst := scene.instantiate()
	if not (inst is Node3D):
		return
	_katana = inst as Node3D
	_katana.name = "VoidKatana"
	var skel := _find_skeleton(_model_root)
	if skel != null and skel.find_bone("socket_back_weapon") >= 0:
		var back := BoneAttachment3D.new()
		back.name = "KatanaBackSocket"
		back.bone_name = "socket_back_weapon"
		skel.add_child(back)
		_katana_back_socket = back
	if skel != null and skel.find_bone("socket_hand_R") >= 0:
		var hand := BoneAttachment3D.new()
		hand.name = "KatanaHandSocket"
		hand.bone_name = "socket_hand_R"
		skel.add_child(hand)
		_katana_hand_socket = hand

	if _katana_back_socket != null:
		# The violet back blade is skinned to UpperChest. Swap to the hand socket on draw.
		_katana_rest = Transform3D.IDENTITY
		_katana_back_socket.add_child(_katana)
		_katana.transform = _katana_rest
		_katana.visible = false
	else:
		_katana_rest = Transform3D(Basis.from_euler(Vector3(deg_to_rad(145.0), 0.0, deg_to_rad(-32.0))), Vector3(0.18, 1.48, 0.22))
		_rig.add_child(_katana)
		_katana.transform = _katana_rest
		_katana.visible = false

	_katana_scabbard_blade = _find_node_named(_model_root, "shadow_katana")
	_katana_aura = WeaponAura.attach(_katana, Vector3(0.0, 0.18, 0.0), Vector3(0.0, 1.15, -0.09),
		Color(1.0, 0.14, 0.26), Color(0.08, 0.02, 0.04, 0.8), false)
	_collect_katana_materials(_katana)


func _find_node_named(node: Node, target_name: String) -> Node3D:
	if node == null:
		return null
	if node is Node3D and String(node.name).to_lower() == target_name:
		return node as Node3D
	for child in node.get_children():
		var found := _find_node_named(child, target_name)
		if found != null:
			return found
	return null


func _collect_dagger_nodes(node: Node) -> void:
	if node == null:
		return
	if node is Node3D and node != _model_root and String(node.name).to_lower().contains("dagger"):
		_dagger_nodes.append(node as Node3D)
		return
	for child in node.get_children():
		_collect_dagger_nodes(child)


func _collect_katana_materials(node: Node) -> void:
	if node == null:
		return
	if node is MeshInstance3D:
		var mi := node as MeshInstance3D
		if mi.mesh != null:
			for s in mi.mesh.get_surface_count():
				var src := mi.get_active_material(s)
				if src is StandardMaterial3D and src.emission_enabled:
					var dup := src.duplicate() as StandardMaterial3D
					mi.set_surface_override_material(s, dup)
					_katana_materials.append(dup)
	for child in node.get_children():
		_collect_katana_materials(child)


static func _find_skeleton(node: Node) -> Skeleton3D:
	if node is Skeleton3D:
		return node as Skeleton3D
	for child in node.get_children():
		var found := _find_skeleton(child)
		if found != null:
			return found
	return null


static func _find_animation_player(node: Node) -> AnimationPlayer:
	if node is AnimationPlayer:
		return node as AnimationPlayer
	for child in node.get_children():
		var found := _find_animation_player(child)
		if found != null:
			return found
	return null


func _build_shadow() -> void:
	var c := champion
	var coat := Color(0.07, 0.085, 0.12)
	var trim := c.secondary_color.darkened(0.55)
	var rim := c.primary_color

	var torso := CapsuleMesh.new()
	torso.radius = 0.34
	torso.height = 1.64
	_toon_part(torso, Toon.material(coat, rim, 1.1), Vector3(0.0, 0.82, 0.0))
	ghost_mesh = torso

	# Split coat-tails flaring out behind.
	for side in [-1.0, 1.0]:
		var tail := BoxMesh.new()
		tail.size = Vector3(0.24, 0.95, 0.05)
		var part := _toon_part(tail, Toon.material(trim, rim, 0.9), Vector3(side * 0.14, 0.5, 0.3))
		part.rotation = Vector3(deg_to_rad(18.0), 0.0, deg_to_rad(side * 9.0))

	# High collar.
	var collar := CylinderMesh.new()
	collar.top_radius = 0.27
	collar.bottom_radius = 0.22
	collar.height = 0.32
	_toon_part(collar, Toon.material(trim, rim, 1.0), Vector3(0.0, 1.58, 0.02))

	# Armour plates on the shoulders.
	for side in [-1.0, 1.0]:
		var plate := BoxMesh.new()
		plate.size = Vector3(0.2, 0.08, 0.3)
		var part := _toon_part(plate, Toon.material(trim, rim, 1.0), Vector3(side * 0.34, 1.45, 0.0))
		part.rotation.z = deg_to_rad(-side * 20.0)

	var head := SphereMesh.new()
	head.radius = 0.21
	head.height = 0.42
	_toon_part(head, Toon.material(Color(0.78, 0.73, 0.72), rim, 0.6), Vector3(0.0, 1.8, 0.0))
	# Messy black hair.
	var hair := SphereMesh.new()
	hair.radius = 0.235
	hair.height = 0.4
	_toon_part(hair, Toon.material(Color(0.04, 0.04, 0.07), c.secondary_color, 0.9), Vector3(0.0, 1.87, 0.05))
	for spike in [Vector3(-0.12, 1.98, 0.12), Vector3(0.1, 2.0, 0.1), Vector3(0.0, 1.95, 0.2)]:
		var cone := CylinderMesh.new()
		cone.top_radius = 0.0
		cone.bottom_radius = 0.08
		cone.height = 0.22
		var part := _toon_part(cone, Toon.material(Color(0.04, 0.04, 0.07), c.secondary_color, 0.9), spike)
		part.rotation.x = deg_to_rad(55.0)

	# Asymmetric eyes: left (-X) void teal-violet, right (+X) blood crimson.
	_add_eye(Vector3(-0.075, 1.82, -0.19), c.primary_color.lerp(c.secondary_color, 0.3))
	_add_eye(Vector3(0.075, 1.82, -0.19), c.accent_color)

	# Katana across the back, hilt over the right shoulder.
	var katana := Node3D.new()
	katana.position = Vector3(0.0, 1.25, 0.37)
	katana.rotation.z = deg_to_rad(-40.0)
	_rig.add_child(katana)
	var scabbard := BoxMesh.new()
	scabbard.size = Vector3(0.07, 1.0, 0.07)
	_toon_part(scabbard, Toon.glowing(Color(0.03, 0.03, 0.05), c.secondary_color, 0.6, rim), Vector3.ZERO, katana)
	var guard := BoxMesh.new()
	guard.size = Vector3(0.16, 0.03, 0.16)
	_toon_part(guard, Toon.material(trim, rim, 0.8), Vector3(0.0, 0.52, 0.0), katana)
	var hilt := BoxMesh.new()
	hilt.size = Vector3(0.05, 0.3, 0.05)
	_toon_part(hilt, Toon.glowing(Color(0.05, 0.05, 0.08), c.primary_color, 1.5, rim), Vector3(0.0, 0.68, 0.0), katana)
	_katana = katana
	_katana_rest = katana.transform

	# Twin daggers, held reverse-grip at the sides.
	for side in [1.0, -1.0]:
		var pivot := Node3D.new()
		pivot.position = Vector3(side * 0.12, 1.05, 0.0)
		pivot.rotation = Vector3(deg_to_rad(-70.0), deg_to_rad(-120.0 * side), 0.0)
		_rig.add_child(pivot)
		var blade := BoxMesh.new()
		blade.size = Vector3(0.05, 0.02, 0.55)
		var part := _toon_part(blade, Toon.glowing(Color(0.03, 0.03, 0.05), c.primary_color, 3.0, rim, false), Vector3(0.0, 0.0, -0.6), pivot)
		part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_weapons.append(pivot)

	_charge_orb_position(Vector3(0.0, 1.1, -0.65))


# --- Storm champion: broad martial artist, glowing dragon arm, spirit companion ---

func _build_storm() -> void:
	var c := champion
	var gi := c.base_color.lightened(0.12)
	var rim := c.primary_color

	var torso := CapsuleMesh.new()
	torso.radius = 0.44
	torso.height = 1.56
	var body := _toon_part(torso, Toon.material(gi, rim, 0.9), Vector3(0.0, 0.78, 0.0))
	body.scale = Vector3(1.12, 1.0, 0.95)
	ghost_mesh = torso

	# Gold-trimmed belt and prayer beads.
	var belt := TorusMesh.new()
	belt.inner_radius = 0.42
	belt.outer_radius = 0.5
	var belt_part := _toon_part(belt, Toon.glowing(c.accent_color.darkened(0.2), c.accent_color, 0.5, rim), Vector3(0.0, 0.98, 0.0))
	belt_part.scale = Vector3(1.12, 1.0, 0.95)
	var beads := TorusMesh.new()
	beads.inner_radius = 0.4
	beads.outer_radius = 0.46
	var beads_part := _toon_part(beads, Toon.material(Color(0.32, 0.18, 0.1), rim, 0.5), Vector3(0.0, 0.88, -0.02))
	beads_part.rotation.x = deg_to_rad(12.0)
	beads_part.scale = Vector3(1.15, 1.0, 1.0)

	var head := SphereMesh.new()
	head.radius = 0.23
	head.height = 0.46
	_toon_part(head, Toon.material(SKIN, rim, 0.6), Vector3(0.0, 1.72, 0.0))
	# Windswept white hair, swept back.
	var hair := SphereMesh.new()
	hair.radius = 0.25
	hair.height = 0.42
	_toon_part(hair, Toon.material(Color(0.92, 0.94, 0.97), rim, 0.7), Vector3(0.0, 1.8, 0.07))
	for spike in [Vector3(-0.12, 1.84, 0.26), Vector3(0.12, 1.84, 0.26), Vector3(0.0, 1.9, 0.28)]:
		var cone := CylinderMesh.new()
		cone.top_radius = 0.0
		cone.bottom_radius = 0.09
		cone.height = 0.3
		var part := _toon_part(cone, Toon.material(Color(0.92, 0.94, 0.97), rim, 0.7), spike)
		part.rotation.x = deg_to_rad(100.0)

	# Jade-and-gold dragon-horn circlet.
	var circlet := TorusMesh.new()
	circlet.inner_radius = 0.22
	circlet.outer_radius = 0.255
	_toon_part(circlet, Toon.glowing(c.accent_color.darkened(0.1), c.accent_color, 0.8, rim), Vector3(0.0, 1.8, 0.0))
	for side in [-1.0, 1.0]:
		var horn := CylinderMesh.new()
		horn.top_radius = 0.0
		horn.bottom_radius = 0.045
		horn.height = 0.26
		var part := _toon_part(horn, Toon.glowing(Color(0.1, 0.55, 0.45), Color(0.2, 0.9, 0.7), 1.2, rim), Vector3(side * 0.17, 1.95, 0.05))
		part.rotation = Vector3(deg_to_rad(35.0), 0.0, deg_to_rad(-side * 25.0))

	_add_eye(Vector3(-0.075, 1.74, -0.2), c.primary_color)
	_add_eye(Vector3(0.075, 1.74, -0.2), c.primary_color)

	# Right arm: translucent dragon-scale energy crackling with lightning.
	var right := Node3D.new()
	right.position = Vector3(0.52, 1.38, 0.0)
	right.rotation = Vector3(deg_to_rad(-80.0), deg_to_rad(-12.0), 0.0)
	_rig.add_child(right)
	var arm := CapsuleMesh.new()
	arm.radius = 0.14
	arm.height = 0.8
	var arm_part := _glow_part(arm, Glow.material(c.primary_color, 1.4, 0.75), Vector3(0.0, 0.0, -0.4), right)
	arm_part.rotation.x = deg_to_rad(90.0)
	var core := CapsuleMesh.new()
	core.radius = 0.06
	core.height = 0.7
	var core_part := _glow_part(core, Glow.material(c.secondary_color, 2.5, 0.9), Vector3(0.0, 0.0, -0.4), right)
	core_part.rotation.x = deg_to_rad(90.0)
	var claw := SphereMesh.new()
	claw.radius = 0.17
	claw.height = 0.34
	_glow_part(claw, Glow.material(c.primary_color, 2.2, 0.85), Vector3(0.0, 0.0, -0.85), right)
	var fist_light := OmniLight3D.new()
	fist_light.light_color = c.primary_color
	fist_light.light_energy = 1.2
	fist_light.omni_range = 2.5
	fist_light.position = Vector3(0.0, 0.0, -0.85)
	right.add_child(fist_light)
	_weapons.append(right)

	# Left arm: plain, wrapped fist.
	var left := Node3D.new()
	left.position = Vector3(-0.52, 1.38, 0.0)
	left.rotation = Vector3(deg_to_rad(-80.0), deg_to_rad(12.0), 0.0)
	_rig.add_child(left)
	var left_arm := CapsuleMesh.new()
	left_arm.radius = 0.11
	left_arm.height = 0.72
	var left_part := _toon_part(left_arm, Toon.material(SKIN, rim, 0.6), Vector3(0.0, 0.0, -0.36), left)
	left_part.rotation.x = deg_to_rad(90.0)
	var fist := SphereMesh.new()
	fist.radius = 0.13
	fist.height = 0.26
	_toon_part(fist, Toon.material(Color(0.85, 0.82, 0.75), rim, 0.6), Vector3(0.0, 0.0, -0.76), left)
	_weapons.append(left)

	spirit = SpiritCompanion.new()
	spirit.name = "Spirit"
	spirit.anchor = self
	add_child(spirit)

	_charge_orb_position(Vector3(0.35, 1.2, -0.85))


# --- Building blocks -------------------------------------------------------------

func _toon_part(mesh: Mesh, mat: Material, pos: Vector3, parent: Node3D = null) -> MeshInstance3D:
	var part := MeshInstance3D.new()
	part.mesh = mesh
	part.material_override = mat
	part.position = pos
	(parent if parent else _rig).add_child(part)
	return part


func _glow_part(mesh: Mesh, mat: Material, pos: Vector3, parent: Node3D = null) -> MeshInstance3D:
	var part := _toon_part(mesh, mat, pos, parent)
	part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return part


func _add_eye(pos: Vector3, color: Color) -> void:
	var eye := SphereMesh.new()
	eye.radius = 0.04
	eye.height = 0.06
	var mat := Glow.material(color, 2.0)
	_glow_part(eye, mat, pos)
	eye_points.append(pos)
	_eye_materials.append(mat)
	_eye_colors.append(color)


func _charge_orb_position(pos: Vector3) -> void:
	_charge_orb.position = pos
