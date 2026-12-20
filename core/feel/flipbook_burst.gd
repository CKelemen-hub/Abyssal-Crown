class_name FlipbookBurst
extends Node3D
## Plays a 4x4 (16-frame) painted/video-extracted AAA VFX flipbook sprite sheet
## either as a camera-facing billboard or flat on the arena floor, with silky
## inter-frame cross-fade interpolation.

const SHADER := preload("res://core/feel/shaders/flipbook_vfx.gdshader")

var _mat: ShaderMaterial
var _age := 0.0
var _duration := 0.8
var _loop := false
var _fade_in := 0.08
var _fade_out := 0.22


static func spawn_billboard(parent: Node, pos: Vector3, texture: Texture2D, size: float,
		duration: float = 0.85, tint: Color = Color.WHITE, energy: float = 1.5,
		loop: bool = false) -> FlipbookBurst:
	return _spawn(parent, pos, texture, size, duration, tint, energy, loop, true)


static func spawn_floor(parent: Node, pos: Vector3, texture: Texture2D, size: float,
		duration: float = 1.1, tint: Color = Color.WHITE, energy: float = 1.35,
		loop: bool = false, yaw: float = 0.0) -> FlipbookBurst:
	var fx := _spawn(parent, pos + Vector3.UP * (FxKit.FLOOR_LIFT + 0.03), texture, size, duration, tint, energy, loop, false)
	if fx:
		fx.rotation.y = yaw
	return fx


static func _spawn(parent: Node, pos: Vector3, texture: Texture2D, size: float,
		duration: float, tint: Color, energy: float, loop: bool, is_billboard: bool) -> FlipbookBurst:
	if parent == null or texture == null:
		return null
	var fx := FlipbookBurst.new()
	fx._duration = maxf(duration, 0.12)
	fx._loop = loop
	fx._fade_out = minf(0.26, fx._duration * 0.3)
	parent.add_child(fx)
	fx.global_position = pos
	fx._mat = FxKit.shader_material(SHADER, {
		"flipbook": texture,
		"tint": tint,
		"energy": energy,
		"progress": 0.0,
		"fade": 1.0,
		"grid": 4.0,
		"billboard": 1.0 if is_billboard else 0.0,
	})
	var mesh: Mesh
	if is_billboard:
		var q := QuadMesh.new()
		q.size = Vector2(size, size)
		mesh = q
	else:
		mesh = FxKit.floor_quad(size)
	FxKit.mesh_node(fx, mesh, fx._mat)
	return fx


func _process(delta: float) -> void:
	_age += delta
	var t := _age / _duration
	var prog := fmod(t, 1.0) if _loop else clampf(t, 0.0, 1.0)
	var fade := clampf(_age / _fade_in, 0.0, 1.0) * (1.0 - clampf((_age - (_duration - _fade_out)) / _fade_out, 0.0, 1.0))
	_mat.set_shader_parameter("progress", prog)
	_mat.set_shader_parameter("fade", fade)
	if not _loop and _age >= _duration:
		queue_free()
