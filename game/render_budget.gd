extends Node
## Bound 3D rendering separately from the native UI. Leave headless tests alone.

const TARGET_HEIGHT := 1440.0
const MIN_HEIGHT := 1080.0
const SAMPLE_SECONDS := 0.5

var _base_lod := 1.0
var _height := TARGET_HEIGHT
var _last_usec := 0
var _elapsed := 0.0
var _frames := 0
var _fast_windows := 0
var _slow_windows := 0


func _ready() -> void:
	if DisplayServer.get_name() == "headless":
		set_process(false)
		return
	_base_lod = get_window().mesh_lod_threshold
	get_window().size_changed.connect(_apply_scale)
	_apply_scale()


func _apply_scale() -> void:
	var pressure := (TARGET_HEIGHT - _height) / (TARGET_HEIGHT - MIN_HEIGHT)
	get_window().mesh_lod_threshold = _base_lod * (1.0 + pressure)
	get_window().set_meta(&"burst_density", 1.0 - 0.4 * pressure)
	var size := get_window().size
	if size.y > 0 and size.x > 0:
		get_window().scaling_3d_scale = _scale_for(size)


func _scale_for(size: Vector2i) -> float:
	var effective_height := maxf(size.y, size.x * 9.0 / 16.0)
	return minf(1.0, _height / effective_height)


func _process(_delta: float) -> void:
	# Use real frame duration so hit stop and time scaling cannot drive resolution.
	var now := Time.get_ticks_usec()
	var seconds := (now - _last_usec) / 1000000.0
	_last_usec = now
	_sample(seconds)


func _sample(seconds: float) -> void:
	if seconds <= 0.0 or seconds > 0.5:
		return
	_elapsed += seconds
	_frames += 1
	if _elapsed < SAMPLE_SECONDS:
		return
	var fps := _frames / _elapsed
	_elapsed = 0.0
	_frames = 0
	_slow_windows = _slow_windows + 1 if fps < 56.0 else 0
	_fast_windows = _fast_windows + 1 if fps >= 59.0 else 0
	if _slow_windows >= 2 or _fast_windows >= 8:
		_height = clampf(_height + (-120.0 if _slow_windows >= 2 else 120.0),
				MIN_HEIGHT, TARGET_HEIGHT)
		_slow_windows = 0
		_fast_windows = 0
		_apply_scale()
