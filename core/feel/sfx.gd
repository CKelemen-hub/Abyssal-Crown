class_name Sfx
extends Node
## Lightweight one-shot sound effects helper with stream caching and pitch jitter.

static var _cache: Dictionary = {}


static func play(host: Node, path: String, volume_db: float = -6.0, pitch_jitter: float = 0.08) -> void:
	if DisplayServer.get_name() == "headless":
		return
	if host == null or not host.is_inside_tree():
		return
	var stream: AudioStream = _cache.get(path)
	if stream == null:
		if not ResourceLoader.exists(path):
			return
		var loaded := load(path)
		if not (loaded is AudioStream):
			return
		stream = loaded
		_cache[path] = stream
	var player := AudioStreamPlayer.new()
	player.stream = stream
	player.volume_db = volume_db
	player.pitch_scale = 1.0 + randf_range(-pitch_jitter, pitch_jitter)
	host.get_tree().root.add_child(player)
	player.finished.connect(player.queue_free)
	player.play()
