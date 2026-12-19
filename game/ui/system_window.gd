class_name SystemWindow
extends PanelContainer
## The "System" notification box: an obsidian panel with a glowing hairline
## border. Call show_message(title, body, seconds).

var accent := UiTheme.PRIMARY

var _style: StyleBoxFlat
var _title: Label
var _body: Label
var _tween: Tween


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_style = UiTheme.panel(Color(UiTheme.SURFACE_LOWEST, 0.92), accent, 1, 4)
	_style.shadow_color = Color(accent, 0.35)
	_style.shadow_size = 16
	_style.content_margin_left = UiTheme.GUTTER_XL
	_style.content_margin_right = UiTheme.GUTTER_XL
	_style.content_margin_top = UiTheme.GUTTER_MD
	_style.content_margin_bottom = UiTheme.GUTTER_MD + 4
	add_theme_stylebox_override("panel", _style)

	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", UiTheme.GUTTER_SM)
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(column)
	_title = UiTheme.label("", UiTheme.spaced(UiTheme.mono_font(), 2), 13, accent)
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(_title)
	_body = UiTheme.label("", UiTheme.display_font(), 28, UiTheme.ON_SURFACE)
	_body.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(_body)
	modulate.a = 0.0


func set_accent(color: Color) -> void:
	accent = color
	_style.border_color = color
	_style.shadow_color = Color(color, 0.35)
	_title.add_theme_color_override("font_color", color)


func show_message(title: String, body: String, seconds: float = 4.0) -> void:
	_title.text = "[ %s ]" % title.to_upper()
	_body.text = body
	if _tween:
		_tween.kill()
	_tween = create_tween()
	_tween.tween_property(self, "modulate:a", 1.0, 0.24)
	_tween.tween_interval(seconds)
	_tween.tween_property(self, "modulate:a", 0.0, 0.5)
