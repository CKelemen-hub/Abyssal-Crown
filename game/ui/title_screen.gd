class_name TitleScreen
extends Control
## Animated per-champion title screen: loops the selected champion's title_video
## (.ogv) fullscreen with audio, and overlays clean Play / Change Champion / Quit
## actions in the champion's UI accent.

const GAME_SCENE := "res://game/main.tscn"
const SELECT_SCENE := "res://game/character_select.tscn"

var _video: VideoStreamPlayer
var _play_button: Button


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var champion := GameState.champion
	var accent := champion.ui_accent if champion else UiTheme.PRIMARY
	var on_accent := champion.ui_on_accent if champion else UiTheme.SURFACE_LOWEST

	var bg := ColorRect.new()
	bg.color = UiTheme.SURFACE_LOWEST
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	if champion and champion.title_video and DisplayServer.get_name() != "headless":
		_video = VideoStreamPlayer.new()
		_video.stream = champion.title_video
		_video.expand = true
		_video.loop = true
		_video.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(_video)
		_video.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		_video.play()

	# Subtle bottom gradient scrim so menu buttons read crisply over the animated video.
	var scrim := ColorRect.new()
	scrim.color = Color(0.02, 0.03, 0.05, 0.62)
	scrim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(scrim)
	scrim.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	scrim.offset_top = -132.0

	var dock := HBoxContainer.new()
	dock.alignment = BoxContainer.ALIGNMENT_CENTER
	dock.add_theme_constant_override("separation", 18)
	add_child(dock)
	dock.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	dock.offset_top = -96.0
	dock.offset_bottom = -32.0

	_play_button = _make_button("PLAY", accent, on_accent, true)
	_play_button.pressed.connect(_start_game)
	dock.add_child(_play_button)

	var swap_btn := _make_button("CHANGE CHAMPION", Color(UiTheme.SURFACE_LOW, 0.88), UiTheme.ON_SURFACE, false, accent)
	swap_btn.pressed.connect(_change_champion)
	dock.add_child(swap_btn)

	var quit_btn := _make_button("QUIT", Color(UiTheme.SURFACE_LOW, 0.88), UiTheme.ON_SURFACE_VARIANT, false, UiTheme.OUTLINE_VARIANT)
	quit_btn.pressed.connect(func() -> void: get_tree().quit())
	dock.add_child(quit_btn)

	_play_button.grab_focus()


func _make_button(text: String, bg_color: Color, text_color: Color, primary: bool, border_color: Color = Color.TRANSPARENT) -> Button:
	var btn := Button.new()
	btn.text = text
	btn.custom_minimum_size = Vector2(210.0 if primary else 190.0, 50.0)
	btn.add_theme_font_override("font", UiTheme.spaced(UiTheme.body_font(true), 2))
	btn.add_theme_font_size_override("font_size", 15 if primary else 13)
	btn.add_theme_color_override("font_color", text_color)
	btn.add_theme_color_override("font_hover_color", text_color)
	btn.add_theme_color_override("font_focus_color", text_color)
	var border := border_color if border_color.a > 0.0 else bg_color.lightened(0.25)
	var normal := UiTheme.panel(bg_color, border, 2 if primary else 1, 4)
	var hover := UiTheme.panel(bg_color.lightened(0.12), border.lightened(0.2), 2, 4)
	if primary:
		normal.shadow_color = Color(bg_color, 0.45)
		normal.shadow_size = 10
		hover.shadow_color = Color(bg_color, 0.7)
		hover.shadow_size = 14
	btn.add_theme_stylebox_override("normal", normal)
	btn.add_theme_stylebox_override("hover", hover)
	btn.add_theme_stylebox_override("focus", hover)
	btn.add_theme_stylebox_override("pressed", normal)
	return btn


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_change_champion()


func _start_game() -> void:
	get_tree().change_scene_to_file(GAME_SCENE)


func _change_champion() -> void:
	get_tree().change_scene_to_file(SELECT_SCENE)
