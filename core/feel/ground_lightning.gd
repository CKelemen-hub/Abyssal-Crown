class_name GroundLightning
extends Node3D
## Stylized dark-anime 3D ground lightning effect (replaces flat floor cracks).
## Spawns thinned-out, independent anime cel-shaded lightning tendrils that
## slowly crawl and scatter outward in different directions across the floor,
## hugged by dark storm-ink mist, subtle Vefects Zap sparks, and deep royal-blue
## / violet flickering OmniLight3D illumination.

const VEFECTS_ZAP_BLUE := "res://Vefects/Zap VFX/VFX/Zap/Particles/VFX_Zap_02_Blue.tscn"
const VEFECTS_ZAP_PURPLE := "res://Vefects/Zap VFX/VFX/Zap/Particles/VFX_Zap_05_Purple.tscn"

enum Mode { STRIP, DISC }

var _mode := Mode.DISC
var _color := Color("2552EB")
var _violet := false
var _duration := 2.0
var _age := 0.0

var _length := 10.0
var _width := 2.4
var _radius := 3.5

var _lights: Array[OmniLight3D] = []
var _base_light_energy := 2.6
var _tendril_timer := 0.0
var _zap_timer := 0.0
var _tendril_idx := 0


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
	fx._color = Color("7C3AED") if violet else Color("2552EB")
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
	fx._color = Color("7C3AED") if violet else Color("2552EB")
	fx._violet = violet
	parent.add_child(fx)
	fx.global_position = Vector3(center.x, center.y + 0.06, center.z)
	fx._setup()
	return fx


func _setup() -> void:
	# 1. Deep royal-indigo / violet flickering OmniLight3Ds (moody, never blinding white).
	if _mode == Mode.STRIP:
		var num_lights := clampi(int(_length / 5.5), 2, 3)
		_base_light_energy = 2.8
		for i in range(num_lights):
			var t := (float(i) + 0.5) / float(num_lights)
			_lights.append(_make_light(Vector3(0.0, 0.72, -_length * t), clampf(_width * 3.2, 6.5, 10.5)))
	else:
		_base_light_energy = clampf(2.0 + _radius * 0.3, 2.2, 3.6)
		_lights.append(_make_light(Vector3(0.0, 0.8, 0.0), clampf(_radius * 2.2, 6.0, 11.5)))

	# 2. Dark storm-ink ground mist hugging the lightning paths (like dark anime storm cloud).
	_spawn_dark_mist()

	# 3. Initial thinned-out volley of slowly crawling tendrils fanning out in different directions.
	var initial_bolts := 5 if _mode == Mode.STRIP else 5
	for _i in range(initial_bolts):
		_spawn_crawling_tendril(_i == 0)
	_spawn_subtle_zap()


func _process(delta: float) -> void:
	_age += delta
	if _age >= _duration + 0.5:
		queue_free()
		return

	var active := _age < _duration
	var fade := clampf((_duration - _age) / 0.45, 0.0, 1.0) if active else 0.0

	# Flicker dynamic lights subtly like dark storm electricity.
	var flicker := 0.76 + 0.34 * sin(_age * 36.0) * cos(_age * 21.0)
	for i in range(_lights.size()):
		var l := _lights[i]
		if is_instance_valid(l):
			var phase_f := 0.85 + 0.22 * sin(_age * 41.0 + float(i) * 2.1)
			l.light_energy = _base_light_energy * flicker * phase_f * fade

	if not active:
		return

	# Slowly spawn individual thinned-out bolts scattering in different directions.
	_tendril_timer -= delta
	if _tendril_timer <= 0.0:
		_tendril_timer = 0.14 if _mode == Mode.STRIP else 0.17
		_spawn_crawling_tendril(false)

	# Sparse subtle Vefects Zap sparkle at small scale (never clutters the floor).
	_zap_timer -= delta
	if _zap_timer <= 0.0:
		_zap_timer = 0.55 if _mode == Mode.STRIP else 0.65
		_spawn_subtle_zap()


func _make_light(local_pos: Vector3, range_m: float) -> OmniLight3D:
	var light := OmniLight3D.new()
	light.position = local_pos
	light.light_color = _color
	light.light_energy = _base_light_energy
	light.omni_range = range_m
	light.omni_attenuation = 1.65
	add_child(light)
	return light


func _spawn_dark_mist() -> void:
	var mist := FxKit.Burst.new()
	mist.amount = 18 if _mode == Mode.STRIP else 14
	mist.lifetime = clampf(_duration * 0.85, 0.7, 1.8)
	mist.explosiveness = 0.45
	mist.additive = false
	mist.color = Color(0.05, 0.04, 0.14, 0.42) if _violet else Color(0.03, 0.06, 0.16, 0.42)
	mist.end_color = Color(0.03, 0.04, 0.12, 0.0)
	mist.size = 0.75 if _mode == Mode.STRIP else clampf(_radius * 0.22, 0.55, 1.05)
	mist.speed_min = 0.25
	mist.speed_max = 0.85
	mist.direction = Vector3.UP
	mist.spread = 75.0
	if _mode == Mode.STRIP:
		mist.shape = 2
		mist.box = Vector3(_width * 0.85, 0.15, _length * 0.48)
		FxKit.burst(self, global_transform * Vector3(0.0, 0.16, -_length * 0.5), mist)
	else:
		mist.shape = 1
		mist.radius = _radius * 0.8
		FxKit.burst(self, global_transform * Vector3(0.0, 0.16, 0.0), mist)


func _spawn_crawling_tendril(with_light: bool) -> void:
	var parent := get_parent()
	if parent == null:
		return
	var a_local: Vector3
	var b_local: Vector3
	if _mode == Mode.STRIP:
		# Fan each bolt outward in a DIFFERENT angle (-46° to +46°) so they slowly
		# scatter apart across the arena instead of clumping in one line.
		const FAN_ANGLES := [-0.78, -0.36, 0.08, 0.42, 0.76, -0.58, 0.24, -0.14]
		var base_ang: float = FAN_ANGLES[_tendril_idx % FAN_ANGLES.size()] + randf_range(-0.14, 0.14)
		_tendril_idx += 1
		var start_t := randf_range(0.02, 0.55)
		var start_x := randf_range(-_width * 0.35, _width * 0.35)
		a_local = Vector3(start_x, randf_range(0.08, 0.22), -start_t * _length)
		var reach := randf_range(_length * 0.38, _length * 0.72)
		var dir := Vector3(sin(base_ang), 0.0, -cos(base_ang))
		b_local = a_local + dir * reach
		b_local.y = randf_range(0.08, 0.34)
	else:
		# Radial tendrils shooting outward in distinct directions around the disc.
		var base_ang := (float(_tendril_idx) * 2.39996) + randf_range(-0.25, 0.25) # golden angle scatter
		_tendril_idx += 1
		var r0 := randf_range(0.15, _radius * 0.38)
		var r1 := randf_range(_radius * 0.85, _radius * 1.32)
		a_local = Vector3(cos(base_ang) * r0, randf_range(0.08, 0.22), sin(base_ang) * r0)
		var end_ang := base_ang + randf_range(-0.32, 0.32)
		b_local = Vector3(cos(end_ang) * r1, randf_range(0.08, 0.34), sin(end_ang) * r1)

	var dur := randf_range(0.75, 1.15)
	var grow := randf_range(0.32, 0.54)
	LightningArc.spawn(
		parent,
		global_transform * a_local,
		global_transform * b_local,
		_color,
		dur,
		randf_range(0.24, 0.36),
		randf_range(0.48, 0.82),
		2,
		with_light,
		grow
	)


func _spawn_subtle_zap() -> void:
	var zap_path := VEFECTS_ZAP_PURPLE if _violet else VEFECTS_ZAP_BLUE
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
		var t := randf_range(0.1, 0.92)
		var spread := lerpf(0.5, 1.6, t) * _width
		fx.position = Vector3(randf_range(-spread, spread), 0.14, -t * _length)
	else:
		var ang := randf() * TAU
		var rad := randf_range(0.2, _radius * 0.95)
		fx.position = Vector3(cos(ang) * rad, 0.14, sin(ang) * rad)
	var sc := randf_range(0.24, 0.38)
	fx.scale = Vector3(sc, sc * 0.55, sc)
	fx.rotation.y = randf() * TAU
	_restart_particles(fx)
	var tw := fx.create_tween()
	tw.tween_interval(0.85)
	tw.tween_callback(fx.queue_free)


static func _restart_particles(node: Node) -> void:
	if node is GPUParticles3D:
		(node as GPUParticles3D).restart()
	elif node is CPUParticles3D:
		(node as CPUParticles3D).restart()
	for child in node.get_children():
		_restart_particles(child)
