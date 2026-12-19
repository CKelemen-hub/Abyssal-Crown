class_name VortexDome
extends Node3D
## A lingering dome of spinning wind over a swirl on the floor, with lightning
## forking inside it. Purely visual: the pull and damage stay in gameplay.
## VortexDome.spawn(parent, center, radius, duration, colour, core, lightning)

const SHADER := preload("res://core/feel/shaders/wind_streak.gdshader")
const SWIRL_SHADER := preload("res://core/feel/shaders/floor_swirl.gdshader")
const GROW_TIME := 0.18
const FADE_TIME := 0.3

var _radius := 3.0
var _duration := 2.0
var _age := 0.0
var _lightning := Color(0.0, 0.0, 0.0, 0.0)
var _materials: Array[ShaderMaterial] = []
var _shells: Array[Node3D] = []
var _light: OmniLight3D
var _arc_timer := 0.0


## center: floor point. radius: the vortex reach in metres. lightning: fork
## colour (alpha 0 = none).
static func spawn(parent: Node, center: Vector3, radius: float, duration: float, color: Color, core: Color,
		lightning: Color = Color(0.0, 0.0, 0.0, 0.0)) -> VortexDome:
	var fx := VortexDome.new()
	fx._radius = radius
	fx._duration = maxf(duration, GROW_TIME + FADE_TIME)
	fx._lightning = lightning
	parent.add_child(fx)
	fx.global_position = center + Vector3.UP * FxKit.FLOOR_LIFT
	for i in 2:
		var shell := Node3D.new()
		fx.add_child(shell)
		var mat := FxKit.shader_material(SHADER, {
			"color": color,
			"core_color": core,
			"energy": 0.8 - i * 0.2,
			"core_energy": 1.6,
			"slant": 0.8 + i * 0.6,
			"rows": 4.0 + i,
			"streak_length": 2.5,
			"scroll": 0.9 + i * 0.7,
			"fade_low": 0.05,
			"fade_high": 0.5,
			"fresnel": 0.5,
			"gaps": 0.55,
			"seed": randf() * 10.0,
		})
		var r := radius * (1.0 - i * 0.3)
		FxKit.mesh_node(shell, FxKit.dome(r, r * (0.55 + i * 0.15), 32, 8), mat)
		fx._materials.append(mat)
		fx._shells.append(shell)
	var swirl := FxKit.shader_material(SWIRL_SHADER, {"color": color, "core_color": core, "energy": 0.9, "arms": 6.0, "seed": randf()})
	FxKit.mesh_node(fx, FxKit.floor_quad(radius * 2.1), swirl)
	fx._materials.append(swirl)
	fx._light = OmniLight3D.new()
	fx._light.light_color = color
	fx._light.light_energy = 1.5
	fx._light.omni_range = radius + 2.0
	fx._light.shadow_enabled = false
	fx._light.position.y = 1.2
	fx.add_child(fx._light)
	var s := FxKit.Burst.new()
	s.amount = 20
	s.lifetime = fx._duration
	s.explosiveness = 0.2
	s.color = FxKit.hdr(core, 2.0)
	s.end_color = Color(color.r, color.g, color.b, 0.0)
	s.size = 0.07
	s.shape = 1
	s.radius = radius * 0.8
	s.direction = Vector3.UP
	s.spread = 15.0
	s.speed_min = 0.4
	s.speed_max = 1.2
	s.orbit = 0.5
	s.radial_accel = -1.5
	s.gravity = Vector3.ZERO
	s.damping = 0.3
	FxKit.burst(parent, fx.global_position + Vector3.UP * 0.2, s)
	return fx


func _process(delta: float) -> void:
	_age += delta
	_shells[0].rotation.y -= delta * 3.5
	_shells[1].rotation.y -= delta * 6.0
	var grow := ease(clampf(_age / GROW_TIME, 0.0, 1.0), 0.3)
	var fade := 1.0 - clampf((_age - (_duration - FADE_TIME)) / FADE_TIME, 0.0, 1.0)
	scale = Vector3(lerpf(0.3, 1.0, grow), lerpf(0.2, 1.0, grow), lerpf(0.3, 1.0, grow))
	for mat in _materials:
		mat.set_shader_parameter("fade", fade * grow)
	_light.light_energy = lerpf(_light.light_energy, 1.2 * fade, 0.2)
	if _lightning.a > 0.0 and fade > 0.3:
		_arc_timer -= delta
		if _arc_timer <= 0.0:
			_arc_timer = randf_range(0.07, 0.14)
			_fork()
	if _age >= _duration:
		queue_free()


func _fork() -> void:
	var c := global_position
	var a := randf() * TAU
	var b := a + randf_range(1.0, 2.5)
	var r := _radius * randf_range(0.5, 0.95)
	var from := c + Vector3(cos(a) * r * 0.3, _radius * randf_range(0.3, 0.5), sin(a) * r * 0.3)
	var to := c + Vector3(cos(b) * r, randf_range(0.1, 0.5), sin(b) * r)
	LightningArc.spawn(get_parent(), from, to, _lightning, 0.1, 0.05, 0.3)
	_light.light_energy = 3.0
