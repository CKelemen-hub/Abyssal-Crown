class_name GroundLightning
extends Node3D
## 3D running ground lightning effect that replaces flat painted floor cracks.
## Uses imported Vefects 3D Zap emitters, Vefects 3D Electric/Void Trail runners
## racing across the arena surface, 3D lightning_arrow.glb bolts, volumetric
## LightningArc chains, and flickering OmniLight3D illumination on the ground.

const VEFECTS_ZAP_BLUE := "res://Vefects/Zap VFX/VFX/Zap/Particles/VFX_Zap_02_Blue.tscn"
const VEFECTS_ZAP_PURPLE := "res://Vefects/Zap VFX/VFX/Zap/Particles/VFX_Zap_05_Purple.tscn"
const VEFECTS_ZAP_WHITE := "res://Vefects/Zap VFX/VFX/Zap/Particles/VFX_Zap_06_White.tscn"
const VEFECTS_TRAIL_ELECTRIC := "res://Vefects/Trails VFX/VFX/Particles/VFX_Trail_Electric.tscn"
const VEFECTS_TRAIL_VOID := "res://Vefects/Trails VFX/VFX/Particles/VFX_Trail_Void.tscn"
const LIGHTNING_ARROW_MODEL := "res://assets/models/vfx/lightning_arrow.glb"

enum Mode { STRIP, DISC }

var _mode := Mode.DISC
var _color := Color("38BDF8")
var _violet := false
var _duration := 2.0
var _age := 0.0

# Strip geometry (in local space, extending along -Z from 0 to _length).
var _length := 10.0
var _width := 2.4
# Disc geometry (in local space, centered at origin).
var _radius := 3.5

var _runners: Array[Dictionary] = []
var _lights: Array[OmniLight3D] = []
var _base_light_energy := 3.6
var _arc_timer := 0.0
var _zap_timer := 0.0
var _bolt_timer := 0.0
var _trail_stopped := false


static func spawn_strip(
	parent: Node,
	origin: Vector3,
	direction: Vector3,
	length: float,
	width: float,
	duration: float,
	color: Color,
	violet: bool = false
) -> GroundLightning:
	if parent == null:
		return null
	var fx := GroundLightning.new()
	fx._mode = Mode.STRIP
	fx._length = maxf(length, 1.5)
	fx._width = maxf(width, 0.8)
	fx._duration = maxf(duration, 0.4)
	fx._color = color
	fx._violet = violet
	parent.add_child(fx)
	var flat := Vector3(direction.x, 0.0, direction.z)
	if flat.length_squared() < 0.0001:
		flat = Vector3.FORWARD
	flat = flat.normalized()
	fx.global_position = Vector3(origin.x, origin.y + 0.06, origin.z)
	fx.rotation.y = atan2(-flat.x, -flat.z)
	fx._setup()
	return fx


static func spawn_disc(
	parent: Node,
	center: Vector3,
	radius: float,
	duration: float,
	color: Color,
	violet: bool = false
) -> GroundLightning:
	if parent == null:
		return null
	var fx := GroundLightning.new()
	fx._mode = Mode.DISC
	fx._radius = maxf(radius, 0.8)
	fx._duration = maxf(duration, 0.4)
	fx._color = color
	fx._violet = violet
	parent.add_child(fx)
	fx.global_position = Vector3(center.x, center.y + 0.06, center.z)
	fx._setup()
	return fx


func _setup() -> void:
	# 1. Dynamic flickering OmniLight3D(s) to illuminate the floor & enemies.
	if _mode == Mode.STRIP:
		var num_lights := clampi(int(_length / 5.5), 2, 3)
		_base_light_energy = 4.2
		for i in range(num_lights):
			var t := (float(i) + 0.5) / float(num_lights)
			var light := _make_light(Vector3(0.0, 0.75, -_length * t), clampf(_width * 3.4, 7.5, 11.5))
			_lights.append(light)
	else:
		_base_light_energy = clampf(2.6 + _radius * 0.42, 3.0, 5.2)
		var light := _make_light(Vector3(0.0, 0.85, 0.0), clampf(_radius * 2.4, 6.5, 13.0))
		_lights.append(light)

	# 2. Imported Vefects 3D Electric / Void Trail runners racing along the ground.
	var trail_path := VEFECTS_TRAIL_VOID if _violet else VEFECTS_TRAIL_ELECTRIC
	var trail_scene: PackedScene = load(trail_path) if ResourceLoader.exists(trail_path) else null
	if trail_scene:
		var runner_count := 3 if _mode == Mode.STRIP else 2
		for i in range(runner_count):
			var holder := Node3D.new()
			add_child(holder)
			var inst := trail_scene.instantiate()
			if inst is Node3D:
				_tune_trail_instance(inst as Node3D, 0.42 if _mode == Mode.STRIP else clampf(_radius * 0.14, 0.28, 0.55), i > 0)
				holder.add_child(inst)
			_runners.append({
				"node": holder,
				"phase": float(i) / float(runner_count),
				"speed": randf_range(1.65, 2.45) if _mode == Mode.STRIP else randf_range(2.6, 3.8),
				"lane": (float(i) - float(runner_count - 1) * 0.5) * 0.65,
				"dir": 1.0 if (i % 2 == 0) else -1.0,
				"freq": randf_range(8.0, 14.0),
			})

	# 3. Initial crackling 3D Vefects Zap burst + ground lightning chains.
	_spawn_zap_burst()
	_spawn_ground_arc(true)
	if _mode == Mode.STRIP:
		_spawn_ground_arc(false)
		_spawn_lightning_bolt()


func _process(delta: float) -> void:
	_age += delta
	if _age >= _duration + 0.55:
		queue_free()
		return

	var active := _age < _duration
	var fade := clampf((_duration - _age) / 0.4, 0.0, 1.0) if active else 0.0

	# Move Vefects 3D electric trails rapidly across the ground surface.
	for r in _runners:
		var raw: Variant = r["node"]
		if not is_instance_valid(raw):
			continue
		var holder := raw as Node3D
		if not active:
			holder.visible = false
			continue
		if _mode == Mode.STRIP:
			var t := fmod(_age * float(r["speed"]) + float(r["phase"]), 1.0)
			var lane := float(r["lane"]) * _width * 0.42
			var zig := sin(_age * float(r["freq"]) + float(r["phase"]) * TAU) * _width * 0.24
			var y := 0.14 + absf(cos(_age * 16.0 + float(r["phase"]) * 9.0)) * 0.22
			holder.position = Vector3(lane + zig, y, -t * _length)
		else:
			var ang := _age * float(r["speed"]) * float(r["dir"]) + float(r["phase"]) * TAU
			var rad := _radius * (0.48 + 0.42 * sin(_age * 5.2 + float(r["phase"]) * 5.0))
			var y := 0.14 + absf(sin(_age * 15.0 + float(r["phase"]) * 7.0)) * 0.24
			holder.position = Vector3(cos(ang) * rad, y, sin(ang) * rad)

	# Flicker dynamic OmniLight3Ds like live high-voltage electricity.
	var flicker := 0.72 + 0.52 * sin(_age * 47.0) * cos(_age * 29.0)
	for i in range(_lights.size()):
		var l := _lights[i]
		if is_instance_valid(l):
			var phase_f := 0.8 + 0.35 * sin(_age * 53.0 + float(i) * 2.1)
			l.light_energy = _base_light_energy * flicker * phase_f * fade

	if not active:
		if not _trail_stopped:
			_trail_stopped = true
			for r in _runners:
				var raw: Variant = r["node"]
				if is_instance_valid(raw):
					(raw as Node3D).queue_free()
			_runners.clear()
		return

	# Periodic 3D LightningArc chains leaping across the ground.
	_arc_timer -= delta
	if _arc_timer <= 0.0:
		_arc_timer = 0.075 if _mode == Mode.STRIP else 0.11
		_spawn_ground_arc(false)

	# Periodic Vefects 3D Zap particle bursts along the strip / ring.
	_zap_timer -= delta
	if _zap_timer <= 0.0:
		_zap_timer = 0.24 if _mode == Mode.STRIP else 0.32
		_spawn_zap_burst()

	# Periodic 3D lightning_arrow.glb bolts surging across the floor.
	_bolt_timer -= delta
	if _bolt_timer <= 0.0:
		_bolt_timer = 0.28 if _mode == Mode.STRIP else 0.42
		_spawn_lightning_bolt()


func _make_light(local_pos: Vector3, range_m: float) -> OmniLight3D:
	var light := OmniLight3D.new()
	light.position = local_pos
	light.light_color = _color.lerp(Color.WHITE, 0.2)
	light.light_energy = _base_light_energy
	light.omni_range = range_m
	light.omni_attenuation = 1.45
	add_child(light)
	return light


func _spawn_zap_burst() -> void:
	var zap_path := VEFECTS_ZAP_PURPLE if _violet else VEFECTS_ZAP_BLUE
	if not _violet and randf() < 0.22:
		zap_path = VEFECTS_ZAP_WHITE
	if not ResourceLoader.exists(zap_path):
		return
	var scene: PackedScene = load(zap_path)
	if scene == null:
		return
	var inst := scene.instantiate()
	if not (inst is Node3D):
		inst.queue_free()
		return
	var fx := inst as Node3D
	add_child(fx)
	if _mode == Mode.STRIP:
		var z := -randf_range(0.4, _length - 0.3)
		var x := randf_range(-_width * 0.42, _width * 0.42)
		fx.position = Vector3(x, 0.16, z)
		var sc := clampf(_width * 0.28, 0.45, 0.95)
		fx.scale = Vector3(sc, sc * 0.55, sc)
	else:
		var ang := randf() * TAU
		var rad := randf_range(0.15, _radius * 0.88)
		fx.position = Vector3(cos(ang) * rad, 0.16, sin(ang) * rad)
		var sc := clampf(_radius * 0.18, 0.38, 0.9)
		fx.scale = Vector3(sc, sc * 0.52, sc)
	fx.rotation.y = randf() * TAU
	_restart_particles(fx)
	var tw := fx.create_tween()
	tw.tween_interval(0.95)
	tw.tween_callback(fx.queue_free)


func _spawn_ground_arc(with_light: bool) -> void:
	var parent := get_parent()
	if parent == null:
		return
	var a_local: Vector3
	var b_local: Vector3
	if _mode == Mode.STRIP:
		var z0 := -randf_range(0.1, maxf(0.2, _length - 2.4))
		var z1 := clampf(z0 - randf_range(2.2, 4.8), -_length, -0.2)
		a_local = Vector3(randf_range(-_width * 0.46, _width * 0.46), randf_range(0.08, 0.32), z0)
		b_local = Vector3(randf_range(-_width * 0.46, _width * 0.46), randf_range(0.08, 0.38), z1)
	else:
		var ang0 := randf() * TAU
		var ang1 := ang0 + randf_range(0.7, 2.2)
		var r0 := randf_range(_radius * 0.12, _radius * 0.92)
		var r1 := randf_range(_radius * 0.25, _radius * 0.98)
		a_local = Vector3(cos(ang0) * r0, randf_range(0.08, 0.32), sin(ang0) * r0)
		b_local = Vector3(cos(ang1) * r1, randf_range(0.08, 0.38), sin(ang1) * r1)
	LightningArc.spawn(
		parent,
		global_transform * a_local,
		global_transform * b_local,
		_color,
		randf_range(0.11, 0.19),
		0.085,
		0.32,
		1,
		with_light
	)


func _spawn_lightning_bolt() -> void:
	if not ResourceLoader.exists(LIGHTNING_ARROW_MODEL):
		return
	var scene: PackedScene = load(LIGHTNING_ARROW_MODEL)
	if scene == null:
		return
	var inst := scene.instantiate()
	if not (inst is Node3D):
		inst.queue_free()
		return
	var bolt := inst as Node3D
	add_child(bolt)
	var start_l: Vector3
	var end_l: Vector3
	if _mode == Mode.STRIP:
		var z0 := -randf_range(0.2, maxf(0.4, _length * 0.65))
		var z1 := clampf(z0 - randf_range(2.8, 5.4), -_length, -0.4)
		start_l = Vector3(randf_range(-_width * 0.35, _width * 0.35), 0.16, z0)
		end_l = Vector3(randf_range(-_width * 0.35, _width * 0.35), 0.20, z1)
	else:
		var ang := randf() * TAU
		start_l = Vector3(cos(ang) * _radius * 0.15, 0.16, sin(ang) * _radius * 0.15)
		end_l = Vector3(cos(ang) * _radius * 0.95, 0.20, sin(ang) * _radius * 0.95)
	bolt.position = start_l
	var dir := end_l - start_l
	if dir.length_squared() > 0.01:
		bolt.rotation.y = atan2(-dir.x, -dir.z)
	var sc := clampf((_width if _mode == Mode.STRIP else _radius) * 0.28, 0.55, 1.15)
	bolt.scale = Vector3(sc, sc * 0.65, sc * 1.25)
	_tint_bolt(bolt, _color)
	var dur := randf_range(0.16, 0.26)
	var tw := bolt.create_tween()
	tw.set_parallel(true)
	tw.tween_property(bolt, "position", end_l, dur).set_ease(Tween.EASE_OUT)
	tw.tween_property(bolt, "scale", Vector3(sc * 0.3, sc * 0.2, sc * 1.4), dur).set_ease(Tween.EASE_IN)
	tw.chain().tween_callback(bolt.queue_free)


static func _tune_trail_instance(node: Node3D, trail_scale: float, mute_audio: bool) -> void:
	node.scale = Vector3.ONE * trail_scale
	for child in node.get_children():
		if child is AudioStreamPlayer3D:
			var ap := child as AudioStreamPlayer3D
			if mute_audio:
				ap.autoplay = false
				ap.stop()
				ap.queue_free()
			else:
				ap.volume_db = -10.0
		elif child is Node3D:
			_tune_trail_instance(child as Node3D, 1.0, mute_audio)


static func _tint_bolt(node: Node, bolt_color: Color) -> void:
	if node is MeshInstance3D:
		var mi := node as MeshInstance3D
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var mesh := mi.mesh
		if mesh:
			for s in range(mesh.get_surface_count()):
				var src := mesh.surface_get_material(s)
				var mat: StandardMaterial3D
				if src is StandardMaterial3D:
					mat = (src as StandardMaterial3D).duplicate() as StandardMaterial3D
				else:
					mat = StandardMaterial3D.new()
				mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
				mat.cull_mode = BaseMaterial3D.CULL_DISABLED
				mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
				mat.albedo_color = bolt_color.lerp(Color.WHITE, 0.45)
				mat.emission_enabled = true
				mat.emission = bolt_color
				mat.emission_energy_multiplier = 3.6
				mi.set_surface_override_material(s, mat)
	for child in node.get_children():
		_tint_bolt(child, bolt_color)


static func _restart_particles(node: Node) -> void:
	if node is GPUParticles3D:
		(node as GPUParticles3D).restart()
	elif node is CPUParticles3D:
		(node as CPUParticles3D).restart()
	for child in node.get_children():
		_restart_particles(child)
