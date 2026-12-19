class_name ChampionCard
extends PanelContainer
## One champion on the select screen. At rest it is a still, sharp portrait.
## Hovering or focusing it "awakens" it: the portrait floats, zooms and brightens,
## the aura, particles and lightning come alive, and the ability list fades in.
## Click (or press accept) to lock it in; double-click to lock in and start.
##
## The portrait is the champion's painted select_art when there is one. Until then
## it is a live render of the placeholder 3D body, drawn only while awake.

signal chosen(card: ChampionCard)
signal confirmed(card: ChampionCard)

const ART_SHADER := preload("res://game/ui/champion_card_art.gdshader")
const STAGE_SIZE := Vector2i(760, 860)

var champion: ChampionData
## Mirrored cards put the name bottom-right instead of bottom-left.
var mirrored := false
var selected := false

var _art: TextureRect
var _art_material: ShaderMaterial
var _viewport: SubViewport
var _body: ChampionBody
var _overlay: Control
var _particles: GPUParticles2D
var _ring: VortexRing
var _arcs: Control
var _details: VBoxContainer
var _badge: PanelContainer
var _frame_style: StyleBoxFlat
var _hovered := false
var _focused := false
var _awake := false
var _tween: Tween
var _arc_timer := 0.0


func _ready() -> void:
	clip_contents = true
	focus_mode = Control.FOCUS_ALL
	mouse_filter = Control.MOUSE_FILTER_STOP
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_theme_stylebox_override("panel", UiTheme.panel(UiTheme.SURFACE_LOW, Color.TRANSPARENT, 0, 0))

	_build_art()
	_build_scrim()
	_build_overlay()
	_build_content()
	_build_frame()

	mouse_entered.connect(_on_mouse_entered)
	mouse_exited.connect(_on_mouse_exited)
	focus_entered.connect(_on_focus_changed.bind(true))
	focus_exited.connect(_on_focus_changed.bind(false))
	_overlay.resized.connect(_layout_overlay)
	_warm_up()


func set_selected(value: bool) -> void:
	selected = value
	_badge.visible = value
	_frame_style.set_border_width_all(4 if value else 1)
	_frame_style.border_color = champion.ui_accent if value else UiTheme.OUTLINE_VARIANT


func is_awake() -> bool:
	return _awake


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		# Clicking would also give the card keyboard focus and keep it awake after
		# the mouse leaves. Focus is only for keyboard and gamepad.
		release_focus()
		chosen.emit(self)
		if event.double_click:
			confirmed.emit(self)
		accept_event()
	elif event.is_action_pressed("ui_accept"):
		# First press locks the champion in, a second press confirms.
		if selected:
			confirmed.emit(self)
		else:
			chosen.emit(self)
		accept_event()


func _process(delta: float) -> void:
	if not _awake:
		return
	if _ring:
		_ring.rotation += TAU / 8.0 * delta
	_arc_timer -= delta
	if _arc_timer <= 0.0:
		_arc_timer = randf_range(0.08, 0.3)
		_spawn_arc()


# --- Awakening -----------------------------------------------------------------

func _on_mouse_entered() -> void:
	_hovered = true
	# The mouse takes over from keyboard/gamepad focus, so only one card is awake.
	var focus_owner := get_viewport().gui_get_focus_owner()
	if focus_owner is ChampionCard and focus_owner != self:
		get_viewport().gui_release_focus()
	_update_awake()


func _on_mouse_exited() -> void:
	_hovered = false
	_update_awake()


func _on_focus_changed(focused: bool) -> void:
	_focused = focused
	_update_awake()


func _update_awake() -> void:
	var awake := _hovered or _focused
	if awake == _awake:
		return
	_awake = awake
	if _tween:
		_tween.kill()
	_tween = create_tween().set_parallel(true)
	var weight := 1.0 if awake else 0.0
	var from: float = _art_material.get_shader_parameter("hover_weight") if _art_material.get_shader_parameter("hover_weight") != null else 0.0
	_tween.tween_method(_set_hover_weight, from, weight, 0.38 if awake else 0.3).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_tween.tween_property(_overlay, "modulate:a", weight, 0.3)
	_tween.tween_property(_details, "modulate:a", weight, 0.3)
	_particles.emitting = awake
	if _body:
		_body.set_awake(awake)
	if awake:
		if _viewport:
			_viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	else:
		_tween.chain().tween_callback(_freeze)


func _set_hover_weight(value: float) -> void:
	_art_material.set_shader_parameter("hover_weight", value)


## Draws the 3D stage one last time in its resting pose, then stops drawing it.
func _freeze() -> void:
	if not _awake and _viewport:
		_viewport.render_target_update_mode = SubViewport.UPDATE_ONCE


func _warm_up() -> void:
	# Let shaders compile for a few frames before taking the still portrait.
	for i in 12:
		await get_tree().process_frame
	if is_inside_tree():
		_freeze()


# --- Portrait --------------------------------------------------------------------

func _build_art() -> void:
	_art = TextureRect.new()
	_art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_art_material = ShaderMaterial.new()
	_art_material.shader = ART_SHADER
	_art.material = _art_material
	if champion.select_art:
		_art.texture = champion.select_art
	else:
		_build_stage()
		_art.texture = _viewport.get_texture()
	add_child(_art)


## A tiny 3D scene with the placeholder body, lit like a portrait.
func _build_stage() -> void:
	_viewport = SubViewport.new()
	_viewport.size = STAGE_SIZE
	_viewport.own_world_3d = true
	_viewport.msaa_3d = Viewport.MSAA_4X
	_viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(_viewport)

	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = UiTheme.SURFACE_LOWEST.lerp(champion.primary_color, 0.05)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.35, 0.38, 0.55)
	env.ambient_light_energy = 0.45
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.glow_enabled = true
	env.tonemap_exposure = 0.85
	env.glow_intensity = 0.4
	env.glow_hdr_threshold = 1.6
	var world_env := WorldEnvironment.new()
	world_env.environment = env
	_viewport.add_child(world_env)

	# Framed so the whole body sits in the upper part, leaving room for the text.
	var camera := Camera3D.new()
	camera.fov = 30.0
	_viewport.add_child(camera)
	camera.look_at_from_position(Vector3(0.0, 1.6, -8.5), Vector3(0.0, 0.55, 0.0))

	var key := DirectionalLight3D.new()
	key.rotation_degrees = Vector3(-35.0, 160.0 if not mirrored else 200.0, 0.0)
	key.light_energy = 0.8
	key.shadow_enabled = true
	_viewport.add_child(key)
	for rim in [[Vector3(1.4, 2.3, 1.0), champion.primary_color, 2.4], [Vector3(-1.4, 1.5, 1.0), champion.secondary_color, 1.8]]:
		var light := OmniLight3D.new()
		light.position = rim[0]
		light.light_color = rim[1]
		light.light_energy = rim[2]
		light.omni_range = 4.0
		_viewport.add_child(light)

	# A faint halo standing behind the champion, like a seal or a sigil.
	var halo := MeshInstance3D.new()
	var halo_ring := TorusMesh.new()
	halo_ring.inner_radius = 1.25
	halo_ring.outer_radius = 1.3
	halo_ring.rings = 64
	halo.mesh = halo_ring
	halo.rotation.x = deg_to_rad(90.0)
	halo.position = Vector3(0.0, 1.35, 1.2)
	halo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	halo.material_override = Glow.material(champion.ui_accent, 1.1, 0.4)
	_viewport.add_child(halo)

	var floor_mesh := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(12.0, 12.0)
	floor_mesh.mesh = plane
	var floor_material := StandardMaterial3D.new()
	floor_material.albedo_color = UiTheme.SURFACE
	floor_material.roughness = 1.0
	floor_mesh.material_override = floor_material
	_viewport.add_child(floor_mesh)

	var circle := MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = 0.95
	torus.outer_radius = 1.0
	torus.rings = 64
	circle.mesh = torus
	circle.scale = Vector3(1.0, 0.05, 1.0)
	circle.position.y = 0.02
	circle.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	circle.material_override = Glow.material(champion.ui_accent, 1.6, 0.9)
	_viewport.add_child(circle)

	_body = ChampionBody.create(champion)
	_viewport.add_child(_body)
	# Turned three-quarters, toward the middle of the screen.
	_body.rotation.y = deg_to_rad(-20.0 if mirrored else 20.0)
	_body.set_awake(false, true)


# --- Effects overlay -------------------------------------------------------------

func _build_overlay() -> void:
	_overlay = Control.new()
	_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_overlay.modulate.a = 0.0
	add_child(_overlay)

	var tint := TextureRect.new()
	tint.texture = _vertical_gradient([[0.0, Color(champion.ui_accent, 0.0)], [0.3, Color(champion.ui_accent, 0.0)], [1.0, Color(champion.ui_accent, 0.25)]])
	tint.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tint.stretch_mode = TextureRect.STRETCH_SCALE
	tint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_overlay.add_child(tint)
	tint.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	# Extra shade behind the ability list and description (UI-B1 readability over Storm's glow).
	var text_scrim := TextureRect.new()
	text_scrim.texture = _vertical_gradient([[0.0, Color(UiTheme.SURFACE_LOWEST, 0.0)], [0.32, Color(UiTheme.SURFACE_LOWEST, 0.12)], [0.56, Color(UiTheme.SURFACE_LOWEST, 0.82)], [1.0, Color(UiTheme.SURFACE_LOWEST, 0.94)]])
	text_scrim.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	text_scrim.stretch_mode = TextureRect.STRETCH_SCALE
	text_scrim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_overlay.add_child(text_scrim)
	text_scrim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	if champion.max_charges > 0:
		_ring = VortexRing.new()
		_ring.color = Color(champion.ui_accent, 0.55)
		_overlay.add_child(_ring)

	_particles = GPUParticles2D.new()
	_particles.amount = 70
	_particles.lifetime = 3.2
	_particles.emitting = false
	_particles.texture = _soft_dot()
	var additive := CanvasItemMaterial.new()
	additive.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_particles.material = additive
	var process := ParticleProcessMaterial.new()
	process.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	process.direction = Vector3(0.0, -1.0, 0.0)
	process.spread = 18.0
	process.initial_velocity_min = 45.0
	process.initial_velocity_max = 120.0
	process.gravity = Vector3(0.0, -15.0, 0.0)
	process.scale_min = 0.15
	process.scale_max = 0.5
	var fade := Gradient.new()
	fade.set_color(0, Color(1.0, 1.0, 1.0, 0.0))
	fade.set_color(1, Color(1.0, 1.0, 1.0, 0.0))
	fade.add_point(0.15, Color(1.0, 1.0, 1.0, 1.0))
	fade.add_point(0.7, Color(1.0, 1.0, 1.0, 0.6))
	var fade_texture := GradientTexture1D.new()
	fade_texture.gradient = fade
	process.color_ramp = fade_texture
	# Each particle picks a colour between the champion's two energy colours.
	var palette := Gradient.new()
	palette.set_color(0, champion.ui_accent)
	palette.set_color(1, UiTheme.TERTIARY if champion.bonus_vs_marked > 0.0 else champion.secondary_color.lightened(0.3))
	var palette_texture := GradientTexture1D.new()
	palette_texture.gradient = palette
	process.color_initial_ramp = palette_texture
	_particles.process_material = process
	_overlay.add_child(_particles)

	_arcs = Control.new()
	_arcs.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_overlay.add_child(_arcs)
	_arcs.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func _layout_overlay() -> void:
	var area := _overlay.size
	_particles.position = Vector2(area.x * 0.5, area.y + 10.0)
	(_particles.process_material as ParticleProcessMaterial).emission_box_extents = Vector3(area.x * 0.42, 8.0, 1.0)
	_particles.visibility_rect = Rect2(-area.x * 0.5, -area.y - 40.0, area.x, area.y + 80.0)
	if _ring:
		_ring.size = area
		_ring.pivot_offset = Vector2(area.x * 0.5, area.y * 0.33)
		_ring.radius = minf(area.x, area.y) * 0.3
		_ring.queue_redraw()


func _spawn_arc() -> void:
	var area := _overlay.size
	var start := Vector2(area.x * randf_range(0.32, 0.68), area.y * randf_range(0.1, 0.45))
	var heading := Vector2.from_angle(randf() * TAU)
	var length := randf_range(60.0, 150.0)
	var line := Line2D.new()
	line.width = randf_range(1.5, 3.0)
	var crimson := champion.bonus_vs_marked > 0.0 and randf() < 0.35
	line.default_color = UiTheme.TERTIARY if crimson else champion.ui_accent.lightened(0.35)
	var additive := CanvasItemMaterial.new()
	additive.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	line.material = additive
	var side := heading.orthogonal()
	var segments := 7
	for i in segments + 1:
		var t := float(i) / segments
		var jag := 0.0 if i == 0 or i == segments else randf_range(-14.0, 14.0)
		line.add_point(start + heading * length * t + side * jag)
	_arcs.add_child(line)
	var tween := line.create_tween()
	tween.tween_property(line, "modulate:a", 0.0, randf_range(0.1, 0.22))
	tween.tween_callback(line.queue_free)


func _build_scrim() -> void:
	var scrim := TextureRect.new()
	scrim.texture = _vertical_gradient([[0.0, Color(UiTheme.SURFACE_LOWEST, 0.0)], [0.5, Color(UiTheme.SURFACE_LOWEST, 0.0)], [1.0, Color(UiTheme.SURFACE_LOWEST, 0.95)]])
	scrim.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	scrim.stretch_mode = TextureRect.STRETCH_SCALE
	scrim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(scrim)


# --- Name, details, badge, frame ------------------------------------------------

func _build_content() -> void:
	var margin := MarginContainer.new()
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, UiTheme.GUTTER_XL)
	add_child(margin)

	var column := VBoxContainer.new()
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_theme_constant_override("separation", 2)
	margin.add_child(column)

	_badge = PanelContainer.new()
	_badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_badge.size_flags_horizontal = Control.SIZE_SHRINK_END
	var badge_style := UiTheme.panel(champion.ui_accent, Color.TRANSPARENT, 0, 4)
	badge_style.content_margin_left = 10
	badge_style.content_margin_right = 10
	badge_style.content_margin_top = 4
	badge_style.content_margin_bottom = 4
	_badge.add_theme_stylebox_override("panel", badge_style)
	_badge.add_child(UiTheme.label("SELECTED", UiTheme.spaced(UiTheme.mono_font(), 2), 12, champion.ui_on_accent))
	_badge.visible = false
	column.add_child(_badge)

	var spacer := Control.new()
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_child(spacer)

	var align := HORIZONTAL_ALIGNMENT_RIGHT if mirrored else HORIZONTAL_ALIGNMENT_LEFT
	var shrink := Control.SIZE_SHRINK_END if mirrored else Control.SIZE_SHRINK_BEGIN

	# Shown only while awake, above the name so the name never moves.
	_details = VBoxContainer.new()
	_details.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_details.add_theme_constant_override("separation", 6)
	_details.modulate.a = 0.0
	var description := UiTheme.label(champion.description, UiTheme.body_font(), 14, UiTheme.ON_SURFACE_VARIANT)
	description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	description.custom_minimum_size.x = 440.0
	description.horizontal_alignment = align
	description.size_flags_horizontal = shrink
	_details.add_child(description)
	var gap := Control.new()
	gap.custom_minimum_size.y = 4.0
	_details.add_child(gap)
	_details.add_child(_ability_row("PASSIVE", champion.passive_name, align, shrink))
	if champion.weapon:
		_details.add_child(_ability_row("LMB", champion.weapon.display_name, align, shrink))
	if champion.dash:
		_details.add_child(_ability_row("SPACE", champion.dash.display_name, align, shrink))
	var keys := ["RMB", "Q"]
	for i in mini(champion.abilities.size(), keys.size()):
		_details.add_child(_ability_row(keys[i], champion.abilities[i].display_name, align, shrink))
	if champion.ultimate:
		_details.add_child(_ability_row("R", champion.ultimate.display_name, align, shrink))
	var gap_after := Control.new()
	gap_after.custom_minimum_size.y = UiTheme.GUTTER_MD
	_details.add_child(gap_after)
	column.add_child(_details)

	var name_label := UiTheme.label(champion.display_name, UiTheme.display_font(), 44, UiTheme.ON_SURFACE)
	name_label.horizontal_alignment = align
	column.add_child(name_label)
	var title_label := UiTheme.label(champion.title, UiTheme.display_font(), 22, champion.ui_accent)
	title_label.horizontal_alignment = align
	column.add_child(title_label)
	var role_label := UiTheme.label(champion.role.to_upper(), UiTheme.spaced(UiTheme.mono_font(), 1), 12, UiTheme.ON_SURFACE_VARIANT)
	role_label.horizontal_alignment = align
	column.add_child(role_label)


func _ability_row(key: String, ability_name: String, align: HorizontalAlignment, shrink: int) -> Control:
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", 10)
	row.size_flags_horizontal = shrink
	var tag := PanelContainer.new()
	tag.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tag.custom_minimum_size.x = 76.0
	var tag_style := UiTheme.panel(Color(UiTheme.SURFACE_HIGH, 0.85), UiTheme.OUTLINE_VARIANT, 1, 4)
	tag_style.content_margin_left = 6
	tag_style.content_margin_right = 6
	tag_style.content_margin_top = 2
	tag_style.content_margin_bottom = 2
	tag.add_theme_stylebox_override("panel", tag_style)
	var key_label := UiTheme.label(key, UiTheme.mono_font(), 12, champion.ui_accent)
	key_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tag.add_child(key_label)
	var name_label := UiTheme.label(ability_name, UiTheme.body_font(true), 15, UiTheme.ON_SURFACE)
	if align == HORIZONTAL_ALIGNMENT_RIGHT:
		row.add_child(name_label)
		row.add_child(tag)
	else:
		row.add_child(tag)
		row.add_child(name_label)
	return row


func _build_frame() -> void:
	var frame := Panel.new()
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_frame_style = UiTheme.panel(Color.TRANSPARENT, UiTheme.OUTLINE_VARIANT, 1, 0)
	_frame_style.draw_center = false
	frame.add_theme_stylebox_override("panel", _frame_style)
	add_child(frame)


# --- Textures --------------------------------------------------------------------

## A top-to-bottom gradient. Stops are [offset 0..1, colour] pairs.
func _vertical_gradient(stops: Array) -> GradientTexture2D:
	var gradient := Gradient.new()
	gradient.offsets = PackedFloat32Array(stops.map(func(s: Array) -> float: return s[0]))
	gradient.colors = PackedColorArray(stops.map(func(s: Array) -> Color: return s[1]))
	var texture := GradientTexture2D.new()
	texture.gradient = gradient
	texture.width = 4
	texture.height = 256
	texture.fill_from = Vector2(0.0, 0.0)
	texture.fill_to = Vector2(0.0, 1.0)
	return texture


func _soft_dot() -> GradientTexture2D:
	var gradient := Gradient.new()
	gradient.set_color(0, Color(1.0, 1.0, 1.0, 1.0))
	gradient.set_color(1, Color(1.0, 1.0, 1.0, 0.0))
	var texture := GradientTexture2D.new()
	texture.gradient = gradient
	texture.width = 32
	texture.height = 32
	texture.fill = GradientTexture2D.FILL_RADIAL
	texture.fill_from = Vector2(0.5, 0.5)
	texture.fill_to = Vector2(1.0, 0.5)
	return texture


## Broken rings of wind that slowly turn behind the storm champion.
class VortexRing extends Control:
	var color := Color.WHITE
	var radius := 200.0

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var center := pivot_offset
		for i in 3:
			var start := i * TAU / 3.0
			draw_arc(center, radius, start, start + deg_to_rad(95.0), 48, color, 2.0, true)
			draw_arc(center, radius * 0.82, start + 0.6, start + 0.6 + deg_to_rad(60.0), 32, Color(color, color.a * 0.6), 1.5, true)
