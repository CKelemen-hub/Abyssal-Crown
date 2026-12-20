class_name CutsceneOverlay
extends CanvasLayer
## Fullscreen animated cut-in / cutscene player for ultimates and story beats.
## Plays a Godot-native VideoStream (.ogv) on top of the HUD while pausing
## gameplay so enemies, timers, and hits freeze cleanly during the cut-in.
## Headless-safe: returns immediately in headless/smoke-test runs.

signal finished

var _player: VideoStreamPlayer
var _backdrop: ColorRect
var _accent_top: ColorRect
var _accent_bottom: ColorRect
var _closing := false
var _paused_tree := false


## Plays `stream` fullscreen with optional `accent` cinema bars.
## Pauses the scene tree while playing (when `pause_game` is true) and
## restores it when the clip finishes or the player skips (Space / Esc).
static func play(host: Node, stream: VideoStream, accent: Color = Color(0.31, 0.86, 0.78),
		pause_game: bool = true) -> CutsceneOverlay:
	if stream == null or host == null or DisplayServer.get_name() == "headless":
		return null
	var tree := host.get_tree()
	if tree == null:
		return null
	var overlay := CutsceneOverlay.new()
	overlay._paused_tree = pause_game and not tree.paused
	overlay.layer = 90
	overlay.process_mode = Node.PROCESS_MODE_ALWAYS
	tree.root.add_child(overlay)
	overlay._build(stream, accent)
	if overlay._paused_tree:
		tree.paused = true
	return overlay


func _build(stream: VideoStream, accent: Color) -> void:
	_backdrop = ColorRect.new()
	_backdrop.color = Color(0.015, 0.015, 0.025, 0.0)
	_backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_backdrop.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_backdrop)

	_player = VideoStreamPlayer.new()
	_player.stream = stream
	_player.expand = true
	_player.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_player.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_player.modulate.a = 0.0
	_player.finished.connect(_close)
	add_child(_player)

	# Thin glowing accent bars at top and bottom for an anime cut-in frame.
	_accent_top = _bar(accent, true)
	_accent_bottom = _bar(accent, false)
	add_child(_accent_top)
	add_child(_accent_bottom)

	_player.play()
	var t := create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS).set_parallel(true)
	t.tween_property(_backdrop, "color:a", 1.0, 0.08)
	t.tween_property(_player, "modulate:a", 1.0, 0.08)


func _bar(accent: Color, top: bool) -> ColorRect:
	var bar := ColorRect.new()
	bar.color = Color(accent.r, accent.g, accent.b, 0.85)
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if top:
		bar.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
		bar.offset_bottom = 4.0
	else:
		bar.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
		bar.offset_top = -4.0
	return bar


func _unhandled_input(event: InputEvent) -> void:
	if _closing:
		return
	if event.is_action_pressed("ui_cancel") or event.is_action_pressed("ui_accept"):
		get_viewport().set_input_as_handled()
		_close()


func _close() -> void:
	if _closing:
		return
	_closing = true
	var t := create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS).set_parallel(true)
	t.tween_property(_player, "modulate:a", 0.0, 0.14)
	t.tween_property(_backdrop, "color:a", 0.0, 0.14)
	t.tween_property(_accent_top, "modulate:a", 0.0, 0.12)
	t.tween_property(_accent_bottom, "modulate:a", 0.0, 0.12)
	t.chain().tween_callback(_finish)


func _finish() -> void:
	if _paused_tree and is_inside_tree():
		get_tree().paused = false
	finished.emit()
	queue_free()
