extends CanvasLayer
## CS-02, Veyrath's Hollow Abyss page. Keep art, speech and lettering independent.
signal finished

const FADE_SECONDS := 0.32
const BEAT_SECONDS := 2.0
const PAGE := Vector2(1920, 1080)
const BACKDROP := preload("res://assets/comics/cs02/CS02_PG01_bg.jpg")
const FRAME := preload("res://assets/comics/cs02/frame_hollow_abyss_boss_v01.png")
const BURST := preload("res://assets/comics/cs02/frame_hollow_abyss_clash_v02.png")
const ART := [
	preload("res://assets/comics/cs02/CS02_PG01_P01_shadow_v01.png"),
	preload("res://assets/comics/cs02/CS02_PG01_P02_boss_v01.png"),
	preload("res://assets/comics/cs02/CS02_PG01_P03_shadow_v01.png"),
	preload("res://assets/comics/cs02/CS02_PG01_P04_clash_shadow_v02.png"),
]
const TYPE := preload("res://assets/fonts/CrimsonPro-VariableFont_wght.ttf")
const BOXES := [Rect2(90, 205, 492, 656), Rect2(660, 144, 600, 800), Rect2(1338, 205, 492, 656)]

var page := Control.new()
var beat := -1
var _done := false
var _was_paused := false
var _panels: Array[Control] = []
var _hint := Label.new()
var _flash := ColorRect.new()
var _black := ColorRect.new()
var _timeline: Tween
var _leaving := false


func _ready() -> void:
	name = "BossComic"
	layer = 90
	process_mode = Node.PROCESS_MODE_ALWAYS
	_was_paused = get_tree().paused
	get_tree().paused = true
	_black.color = Color.BLACK
	_black.modulate.a = 0.0
	page.modulate.a = 0.0
	add_child(_black)
	_black.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(page)
	page.size = PAGE
	page.clip_contents = true
	get_viewport().size_changed.connect(_fit)
	_fit()
	_image(page, BACKDROP, Rect2(Vector2.ZERO, PAGE))
	var shade := ColorRect.new()
	shade.size = PAGE
	var mat := ShaderMaterial.new()
	mat.shader = Shader.new()
	mat.shader.code = """
shader_type canvas_item;
void fragment() {
	float edge = smoothstep(0.21, 0.69, length(UV - vec2(0.5)));
	float dots = 1.0 - smoothstep(0.13, 0.28, length(fract(UV * vec2(240.,135.)) - 0.5));
	COLOR = vec4(0.004,0.009,0.025,0.32 + edge * (0.36 + 0.20 * dots));
}"""
	shade.material = mat
	page.add_child(shade)
	for i in 4:
		var panel := Control.new()
		var rect: Rect2 = BOXES[i] if i < 3 else Rect2(Vector2.ZERO, PAGE)
		panel.position = rect.position
		panel.size = rect.size
		panel.pivot_offset = rect.size / 2
		panel.hide()
		page.add_child(panel)
		_panels.append(panel)
		if i < 3:
			_image(panel, ART[i], Rect2(rect.size * Vector2(0.145, 0.155), rect.size * Vector2(0.71, 0.70)))
			_image(panel, FRAME, Rect2(Vector2.ZERO, rect.size))
		else:
			_image(panel, ART[i], Rect2(168, 96, 1584, 891))
			_image(panel, BURST, Rect2(Vector2.ZERO, PAGE))
			_letters(panel)
	_bubble(_panels[1], Rect2(-86, -115, 446, 106), "You made it this far.\nKneel.", false)
	_bubble(_panels[2], Rect2(56, 654, 372, 84), "Try to make me.", true)
	_flash.size = PAGE
	_flash.color = Color(0.76, 1, 1, 0)
	page.add_child(_flash)
	_hint.position = Vector2(72, 1007)
	_hint.size = Vector2(1776, 52)
	_hint.add_theme_font_size_override("font_size", 25)
	_hint.add_theme_constant_override("outline_size", 6)
	_hint.add_theme_color_override("font_outline_color", Color.BLACK)
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	page.add_child(_hint)
	_hint.text = "Esc · B   Skip"
	# The page and its tweens belong to this always-processing layer.
	# Keep the arena frozen until the black backing has fully cleared.
	_timeline = create_tween()
	_timeline.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_timeline.tween_property(_black, "modulate:a", 1.0, FADE_SECONDS)
	_timeline.tween_property(page, "modulate:a", 1.0, FADE_SECONDS)
	for i in _panels.size():
		_timeline.tween_callback(_reveal.bind(i))
		_timeline.tween_interval(BEAT_SECONDS)
	_timeline.tween_callback(_leave)


func _fit() -> void:
	var bounds := get_viewport().get_visible_rect().size
	page.scale = Vector2.ONE * minf(bounds.x / PAGE.x, bounds.y / PAGE.y)
	page.position = (bounds - PAGE * page.scale) / 2


func _image(parent: Control, art: Texture2D, rect: Rect2) -> void:
	var image := TextureRect.new()
	image.texture = art
	image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	image.position = rect.position
	image.size = rect.size
	parent.add_child(image)


func _bubble(parent: Control, rect: Rect2, line: String, up: bool) -> void:
	var paper := Color("f4f4ef")
	var tail := Polygon2D.new()
	tail.position = rect.position + Vector2(rect.size.x * 0.6, 0 if up else rect.size.y)
	tail.polygon = PackedVector2Array([Vector2(-26, -6), Vector2(16, -6), Vector2(-55 if up else 60, 57)])
	tail.scale.y = -1 if up else 1
	tail.color = paper
	parent.add_child(tail)
	var box := Label.new()
	box.position = rect.position
	box.size = rect.size
	box.text = line
	box.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	box.add_theme_font_override("font", TYPE)
	box.add_theme_font_size_override("font_size", 39)
	box.add_theme_color_override("font_color", Color("111522"))
	var style := StyleBoxFlat.new()
	style.bg_color = paper
	style.set_corner_radius_all(23)
	style.set_border_width_all(3)
	style.border_color = Color("171523")
	box.add_theme_stylebox_override("normal", style)
	parent.add_child(box)
	parent.move_child(tail, -1)


func _letters(panel: Control) -> void:
	for i in 7:
		var glyph := Label.new()
		glyph.text = "KRRANG!"[i]
		glyph.position = Vector2(791 + 33*i - 2*i*i, 137 + 50*i)
		glyph.rotation_degrees = -30 + 3*i
		glyph.add_theme_font_size_override("font_size", 76)
		glyph.add_theme_color_override("font_color", Color(0.4, 1, 0.88, 0.24))
		glyph.add_theme_color_override("font_outline_color", Color(1, 1, 1, 0.86))
		glyph.add_theme_constant_override("outline_size", 3)
		glyph.add_theme_color_override("font_shadow_color", Color("36fbd2"))
		glyph.add_theme_constant_override("shadow_outline_size", 9)
		panel.add_child(glyph)


func _input(event: InputEvent) -> void:
	if _done or event.is_echo() or not event.is_pressed():
		return
	var button := -1
	if event is InputEventJoypadButton:
		button = event.button_index
	if button == JOY_BUTTON_B or event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_leave()


func _leave() -> void:
	if _leaving:
		return
	_leaving = true
	_timeline.kill()
	var fade := create_tween()
	fade.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	if page.modulate.a > 0.0:
		fade.tween_property(page, "modulate:a", 0.0, FADE_SECONDS * page.modulate.a)
	fade.tween_property(_black, "modulate:a", 0.0, FADE_SECONDS)
	fade.tween_callback(_finish)


func _reveal(index: int) -> void:
	beat = index
	var panel := _panels[beat]
	panel.show()
	var motion := create_tween().set_parallel().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	if beat == 3:
		for i in 3:
			_panels[i].hide()
		motion.tween_property(panel, "scale", Vector2.ONE, 0.45).from(Vector2.ONE * 1.19)
		motion.tween_property(_flash, "color:a", 0.0, 0.22).from(0.65)
	else:
		motion.tween_property(panel, "modulate:a", 1.0, 0.25).from(0.0)
		if beat == 1:
			motion.tween_property(panel, "scale", Vector2.ONE, 0.3).from(Vector2.ONE * 0.93)
		else:
			var offset := Vector2(0, 58) if beat == 0 else Vector2(58, 0)
			motion.tween_property(panel, "position", panel.position, 0.25).from(panel.position + offset)
	if beat == 1 or beat == 3:
		motion.tween_method(_shake.bind(panel, panel.position, 18.0 if beat == 3 else 4.0), 0.0, 1.0, 0.3)


func _shake(t: float, panel: Control, origin: Vector2, strength: float) -> void:
	panel.position = origin + Vector2(sin(37*t), sin(51*t)) * strength * (1.0 - t)


func _finish() -> void:
	if _done:
		return
	_done = true
	hide()
	get_tree().paused = _was_paused
	queue_free()
	finished.emit()


func _exit_tree() -> void:
	if not _done:
		get_tree().paused = _was_paused
