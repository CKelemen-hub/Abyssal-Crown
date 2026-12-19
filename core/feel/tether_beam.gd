class_name TetherBeam
extends Node3D
## A glowing tether that shoots from an anchor point, latches onto a target
## with a small burst, stays taut while the target moves (for example while it
## is pulled in), then fades. TetherBeam.spawn(parent, anchor, target, colour)

const SHADER := preload("res://core/feel/shaders/fracture.gdshader")
const SHOOT_TIME := 0.08
const FADE_TIME := 0.12
const POINTS := 10

var _anchor := Vector3.ZERO
var _target: Node3D
var _last_target_pos := Vector3.ZERO
var _target_height := 1.0
var _width := 0.18
var _duration := 0.5
var _age := 0.0
var _color := Color.RED
var _material: ShaderMaterial
var _mesh: ImmediateMesh
var _latched := false
var _phase := 0.0


## anchor: world point the tether starts from. target: node it latches onto
## (followed every frame; if it is freed the tether keeps its last position).
## color: the glow; hot: the bright core line.
static func spawn(parent: Node, anchor: Vector3, target: Node3D, color: Color, hot: Color,
		duration: float = 0.5, width: float = 0.18, target_height: float = 1.0) -> TetherBeam:
	var fx := TetherBeam.new()
	fx._anchor = anchor
	fx._target = target
	fx._last_target_pos = target.global_position
	fx._target_height = target_height
	fx._width = width
	fx._duration = maxf(duration, SHOOT_TIME + FADE_TIME)
	fx._color = color
	fx._phase = randf() * TAU
	fx._material = FxKit.shader_material(SHADER, {
		"slit": 0.0,
		"lip": 0.22,
		"slit_color": hot,
		"lip_color": hot,
		"glow_color": color,
		"energy": 2.6,
	})
	fx._mesh = ImmediateMesh.new()
	# The mesh is rebuilt in world space each frame.
	fx.top_level = true
	parent.add_child(fx)
	fx.global_transform = Transform3D.IDENTITY
	FxKit.mesh_node(fx, fx._mesh, fx._material)
	return fx


func _process(delta: float) -> void:
	_age += delta
	if is_instance_valid(_target):
		_last_target_pos = _target.global_position
	var end := _last_target_pos + Vector3.UP * _target_height
	var shoot := clampf(_age / SHOOT_TIME, 0.0, 1.0)
	var tip := _anchor.lerp(end, ease(shoot, 0.5))
	if shoot >= 1.0 and not _latched:
		_latched = true
		_latch_burst(end)
	var fade := 1.0 - clampf((_age - (_duration - FADE_TIME)) / FADE_TIME, 0.0, 1.0)
	_material.set_shader_parameter("fade", fade)
	_material.set_shader_parameter("flash", 1.0 if _age < SHOOT_TIME + 0.05 else 0.0)
	# A whip-like wave that straightens once it has latched on.
	var slack := (1.0 - clampf((_age - SHOOT_TIME) / 0.12, 0.0, 1.0)) * 0.35
	_rebuild(tip, slack)
	if _age >= _duration:
		queue_free()


func _rebuild(tip: Vector3, slack: float) -> void:
	_mesh.clear_surfaces()
	var along := tip - _anchor
	if along.length() < 0.01:
		return
	var dir := along.normalized()
	var camera := get_viewport().get_camera_3d()
	var to_cam := Vector3.UP
	if camera:
		to_cam = (camera.global_position - _anchor.lerp(tip, 0.5)).normalized()
	var side := dir.cross(to_cam).normalized()
	if side.length() < 0.1:
		side = dir.cross(Vector3.UP).normalized()
	_mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	var prev_a := Vector3.ZERO
	var prev_b := Vector3.ZERO
	for i in POINTS + 1:
		var t := float(i) / POINTS
		var wave := sin(t * PI * 3.0 + _phase + _age * 30.0) * sin(t * PI) * slack
		var p := _anchor.lerp(tip, t) + side * wave
		var a := p - side * _width * 0.5
		var b := p + side * _width * 0.5
		if i > 0:
			var t0 := float(i - 1) / POINTS
			_vertex(prev_a, Vector2(t0, 0.0))
			_vertex(a, Vector2(t, 0.0))
			_vertex(b, Vector2(t, 1.0))
			_vertex(prev_a, Vector2(t0, 0.0))
			_vertex(b, Vector2(t, 1.0))
			_vertex(prev_b, Vector2(t0, 1.0))
		prev_a = a
		prev_b = b
	_mesh.surface_end()


func _vertex(p: Vector3, uv: Vector2) -> void:
	_mesh.surface_set_uv(uv)
	_mesh.surface_add_vertex(p)


func _latch_burst(at: Vector3) -> void:
	var s := FxKit.Burst.new()
	s.amount = 10
	s.lifetime = 0.3
	s.color = FxKit.hdr(_color, 3.0)
	s.end_color = Color(_color.r, _color.g, _color.b, 0.0)
	s.size = 0.08
	s.speed_min = 1.5
	s.speed_max = 4.0
	s.damping = 5.0
	s.radius = 0.15
	FxKit.burst(get_parent(), at, s)
