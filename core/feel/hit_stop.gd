extends Node
## Freeze-frame on impact: briefly slows the whole game so hits feel heavy.
## Usage from anywhere: HitStop.stop(0.05)

var _until_msec: int = 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS


func stop(duration: float = 0.05, slow_scale: float = 0.05) -> void:
	if duration <= 0.0:
		return
	_until_msec = maxi(_until_msec, Time.get_ticks_msec() + int(duration * 1000.0))
	Engine.time_scale = slow_scale


func _process(_delta: float) -> void:
	# Uses real time, because game time is what we slowed down.
	if Engine.time_scale < 1.0 and Time.get_ticks_msec() >= _until_msec:
		Engine.time_scale = 1.0
