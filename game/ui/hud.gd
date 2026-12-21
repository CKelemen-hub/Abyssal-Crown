class_name Hud
extends CanvasLayer
## Everything drawn on top of the game: champion name, System messages, quest,
## health and mana, charges, active buffs, the ability slots with their
## cooldowns, and the R slot that fills with the ultimate gauge. Call bind_player() once.

const ABILITY_KEYS := ["RMB", "Q", "E", "C"]
const ULTIMATE_KEY := "R"
const SLOT_SIZE := 72.0
## Gap between a slot's frame and its icon (or the ultimate's fill).
const SLOT_INSET := 8.0
## The ultimate's fill is see-through while it charges and solid once ready.
const ULTIMATE_FILL_ALPHA := 0.6
const HEALTH_COLOR := Color(0.88, 0.11, 0.28)
const MANA_COLOR := Color(0.25, 0.5, 1.0)
const BLOOD_COLOR := Color(0.66, 0.06, 0.22)

var accent := UiTheme.PRIMARY

var _root: Control
var _system_window: SystemWindow
var _name_label: Label
var _title_label: Label
var _quest_label: Label
var _controls_label: Label
var _toast: Label
var _toast_tween: Tween
var _buff_label: Label
var _health_bar: ProgressBar
var _health_text: Label
var _mana_bar: ProgressBar
var _mana_text: Label
var _bars: VBoxContainer
var _charge_bar: ProgressBar
var _charge_text: Label
var _charge_name := "WIND"
var _blood_bar: ProgressBar
var _blood_text: Label
var _blood_hold_box: VBoxContainer
var _blood_hold_label: Label
var _blood_hold_bar: ProgressBar
var _trophy_menu: TrophyMenu
var _slots: Array[Dictionary] = []
## The R slot's parts (frame, style, fill, amount, color, ready). Empty without an ultimate.
var _ultimate: Dictionary = {}
var _ultimate_glow: Tween
var _player: Player
var _boss_box: VBoxContainer
var _boss_name: Label
var _boss_bar: ProgressBar
var _boss_health: Health


func _ready() -> void:
	_root = Control.new()
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_root)
	_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	# Champion name and title, top left.
	var name_box := VBoxContainer.new()
	name_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	name_box.add_theme_constant_override("separation", 0)
	_name_label = _shadowed(UiTheme.label(" ", UiTheme.display_font(), 30, UiTheme.ON_SURFACE))
	name_box.add_child(_name_label)
	_title_label = _shadowed(UiTheme.label(" ", UiTheme.spaced(UiTheme.body_font(true), 1), 13, accent))
	name_box.add_child(_title_label)
	_root.add_child(name_box)
	name_box.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT, Control.PRESET_MODE_MINSIZE, UiTheme.GUTTER_LG)

	# System window, top centre.
	var top := VBoxContainer.new()
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(top)
	top.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	top.offset_top = 40.0
	_system_window = SystemWindow.new()
	_system_window.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	top.add_child(_system_window)

	# Boss health bar, top centre (hidden until bind_boss is called).
	_boss_box = VBoxContainer.new()
	_boss_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_boss_box.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_boss_box.add_theme_constant_override("separation", 4)
	_boss_box.visible = false
	_boss_name = _shadowed(UiTheme.label("BOSS", UiTheme.display_font(), 22, Color(0.95, 0.96, 0.98)))
	_boss_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_boss_box.add_child(_boss_name)
	_boss_bar = _make_bar(Color(0.18, 0.9, 0.72))
	_boss_bar.custom_minimum_size = Vector2(520.0, 22.0)
	_boss_box.add_child(_boss_bar)
	top.add_child(_boss_box)

	# Quest, top right.
	_quest_label = _shadowed(UiTheme.label(" ", UiTheme.body_font(true), 18, UiTheme.ON_SURFACE))
	_root.add_child(_quest_label)
	_quest_label.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT, Control.PRESET_MODE_MINSIZE, UiTheme.GUTTER_LG)
	_quest_label.grow_horizontal = Control.GROW_DIRECTION_BEGIN

	# Controls reminder, bottom right.
	_controls_label = _shadowed(UiTheme.label(" ", UiTheme.body_font(), 14, UiTheme.ON_SURFACE_VARIANT))
	_controls_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_root.add_child(_controls_label)
	_controls_label.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT, Control.PRESET_MODE_MINSIZE, UiTheme.GUTTER_LG)
	_controls_label.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_controls_label.grow_vertical = Control.GROW_DIRECTION_BEGIN

	# Buffs, health, mana and charges, bottom left.
	_bars = VBoxContainer.new()
	_bars.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bars.add_theme_constant_override("separation", 6)
	_buff_label = _shadowed(UiTheme.label("", UiTheme.body_font(true), 15, UiTheme.TERTIARY))
	_bars.add_child(_buff_label)
	_health_bar = _make_bar(HEALTH_COLOR)
	_health_text = _bar_label(_health_bar)
	_bars.add_child(_health_bar)
	_mana_bar = _make_bar(MANA_COLOR)
	_mana_text = _bar_label(_mana_bar)
	_bars.add_child(_mana_bar)
	_root.add_child(_bars)
	_bars.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT, Control.PRESET_MODE_MINSIZE, UiTheme.GUTTER_LG)
	_bars.grow_vertical = Control.GROW_DIRECTION_BEGIN

	# Short warnings such as "Not enough mana", just above the ability slots.
	_toast = _shadowed(UiTheme.label(" ", UiTheme.body_font(true), 20, UiTheme.TERTIARY))
	_toast.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_toast.modulate.a = 0.0
	_root.add_child(_toast)
	_toast.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM, Control.PRESET_MODE_MINSIZE, 150)
	_toast.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_toast.grow_vertical = Control.GROW_DIRECTION_BEGIN

	# Hold-Q channel bar (absorbing slain Epic/Boss essence or charging 1.5 s Blood Summon).
	_blood_hold_box = VBoxContainer.new()
	_blood_hold_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_blood_hold_box.add_theme_constant_override("separation", 4)
	_blood_hold_box.visible = false
	_blood_hold_label = _shadowed(UiTheme.label("", UiTheme.body_font(true), 15, Color(1.0, 0.84, 0.88)))
	_blood_hold_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_blood_hold_box.add_child(_blood_hold_label)
	_blood_hold_bar = _make_bar(Color(0.92, 0.16, 0.36))
	_blood_hold_bar.custom_minimum_size = Vector2(280.0, 14.0)
	_blood_hold_bar.max_value = 100.0
	_blood_hold_box.add_child(_blood_hold_bar)
	_root.add_child(_blood_hold_box)
	_blood_hold_box.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM, Control.PRESET_MODE_MINSIZE, 128)
	_blood_hold_box.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_blood_hold_box.grow_vertical = Control.GROW_DIRECTION_BEGIN

	_trophy_menu = TrophyMenu.new()
	_root.add_child(_trophy_menu)


func bind_player(player: Player) -> void:
	_player = player
	var champion := player.champion
	accent = champion.ui_accent
	_name_label.text = champion.display_name
	_title_label.text = champion.title.to_upper()
	_title_label.add_theme_color_override("font_color", accent)
	_system_window.set_accent(accent)

	var dash_name := champion.dash.display_name if champion.dash else "Dash"
	var weapon_name := champion.weapon.display_name if champion.weapon else "Attack"
	var lines := ["WASD move   ·   Space %s   ·   LMB / J %s" % [dash_name, weapon_name]]
	var ability_parts: Array[String] = []
	for i in mini(champion.abilities.size(), ABILITY_KEYS.size()):
		ability_parts.append("%s %s" % ["RMB / K" if i == 0 else ABILITY_KEYS[i], champion.abilities[i].display_name])
	if champion.ultimate:
		ability_parts.append("%s %s" % [ULTIMATE_KEY, champion.ultimate.display_name])
	lines.append("   ·   ".join(ability_parts))
	if player.blood != null:
		lines.append("T  Blood Trophies   ·   Esc  change champion")
	else:
		lines.append("Esc  change champion")
	_controls_label.text = "\n".join(lines)

	player.health.changed.connect(func(_current: float, _max: float) -> void: _refresh_health())
	player.mana.changed.connect(_on_mana_changed)
	player.cast_failed.connect(_on_cast_failed)
	_refresh_health()
	_on_mana_changed(player.mana.current, player.mana.max_mana)
	if player.blood != null:
		_build_blood_meter()
		player.blood_changed.connect(_on_blood_changed)
		player.blood_hold_changed.connect(_on_blood_hold_changed)
		player.trophy_absorbed.connect(_on_trophy_absorbed)
		player.trophy_summoned.connect(_on_trophy_summoned)
		GameState.trophies_changed.connect(func() -> void:
			if _player and _player.blood:
				_on_blood_changed(_player.blood.current, _player.blood.max_mana))
		_on_blood_changed(player.blood.current, player.blood.max_mana)
	if player.charges:
		_build_charge_meter(champion)
		player.charges.changed.connect(_on_charges_changed)
		_on_charges_changed(player.charges.current, player.charges.max_mana)

	# Ability slots, bottom centre.
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", 14)
	for i in champion.abilities.size():
		var key: String = ABILITY_KEYS[i] if i < ABILITY_KEYS.size() else ""
		row.add_child(_make_slot(champion.abilities[i], key))
	if champion.ultimate:
		row.add_child(_make_ultimate_slot(champion.ultimate))
		player.ultimate_changed.connect(_on_ultimate_changed)
		# The player also reports the gauge once after ready; this covers a late bind.
		if player.ultimate_gauge:
			_on_ultimate_changed(player.ultimate_gauge.current, player.ultimate_gauge.max_mana)
		else:
			_on_ultimate_changed(0.0, champion.ultimate_gauge_max)
	_root.add_child(row)
	row.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM, Control.PRESET_MODE_MINSIZE, UiTheme.GUTTER_LG)
	row.grow_horizontal = Control.GROW_DIRECTION_BOTH
	row.grow_vertical = Control.GROW_DIRECTION_BEGIN


func show_message(title: String, body: String, seconds: float = 4.0) -> void:
	_system_window.show_message(title, body, seconds)


func set_quest(text: String) -> void:
	_quest_label.text = text


func _process(_delta: float) -> void:
	if _player == null:
		return
	var caster := _player.caster
	for i in _slots.size():
		var slot := _slots[i]
		var ratio := caster.cooldown_ratio(i)
		var shade: ColorRect = slot["shade"]
		shade.size = Vector2(SLOT_SIZE, SLOT_SIZE * ratio)
		shade.position = Vector2(0.0, SLOT_SIZE * (1.0 - ratio))
		var left := caster.cooldown_left(i)
		var timer: Label = slot["timer"]
		timer.text = "%.1f" % left if left > 0.05 else ""
		# Dim the icon while you can't pay for the ability.
		var icon: Control = slot["icon"]
		icon.modulate = Color.WHITE if caster.can_afford(i) else Color(0.35, 0.35, 0.45)

	var buffs: Array[String] = []
	for buff in _player.status.active_buffs():
		buffs.append("%s  %.1fs" % [buff[0], buff[1]])
	_buff_label.text = "   ".join(buffs)


func _refresh_health() -> void:
	var health := _player.health
	_health_bar.max_value = health.max_health
	_health_bar.value = health.current
	_health_text.text = "HP   %d / %d" % [ceili(health.current), roundi(health.max_health)]


func _on_mana_changed(current: float, max_value: float) -> void:
	_mana_bar.max_value = max_value
	_mana_bar.value = current
	_mana_text.text = "MP   %d / %d" % [floori(current), roundi(max_value)]


func _on_charges_changed(current: float, max_value: float) -> void:
	if _charge_bar == null:
		return
	_charge_bar.max_value = max_value
	_charge_bar.value = current
	_charge_text.text = "%s   %d / %d" % [_charge_name, floori(current), roundi(max_value)]
	var fill_style := _charge_bar.get_theme_stylebox("fill") as StyleBoxFlat
	if fill_style:
		var full := max_value > 0.0 and current >= max_value
		fill_style.shadow_size = 10 if full else 0


func _on_ultimate_changed(current: float, max_value: float) -> void:
	if _ultimate.is_empty():
		return
	var ratio := clampf(current / max_value, 0.0, 1.0) if max_value > 0.0 else 0.0
	var inner := SLOT_SIZE - SLOT_INSET * 2.0
	var fill: ColorRect = _ultimate["fill"]
	fill.size = Vector2(inner, inner * ratio)
	fill.position = Vector2(SLOT_INSET, SLOT_INSET + inner * (1.0 - ratio))
	var is_ready := max_value > 0.0 and current >= max_value
	var amount: Label = _ultimate["amount"]
	amount.text = "READY" if is_ready else str(floori(current))
	amount.add_theme_font_size_override("font_size", 13 if is_ready else 20)
	if is_ready != _ultimate["ready"]:
		_set_ultimate_ready(is_ready)


## Ready: the fill turns solid and the frame pulses with a glow. Otherwise the
## fill is see-through and there is no glow.
func _set_ultimate_ready(is_ready: bool) -> void:
	_ultimate["ready"] = is_ready
	var fill: ColorRect = _ultimate["fill"]
	var fill_color: Color = _ultimate["color"]
	fill.color = Color(fill_color, 1.0 if is_ready else ULTIMATE_FILL_ALPHA)
	var style: StyleBoxFlat = _ultimate["style"]
	if _ultimate_glow:
		_ultimate_glow.kill()
		_ultimate_glow = null
	style.shadow_size = 0
	if is_ready:
		_ultimate_glow = create_tween().set_loops()
		_ultimate_glow.tween_property(style, "shadow_size", 16, 0.6).from(6).set_trans(Tween.TRANS_SINE)
		_ultimate_glow.tween_property(style, "shadow_size", 6, 0.6).set_trans(Tween.TRANS_SINE)


func _on_cast_failed(slot: int, reason: String) -> void:
	if _player and _player.ultimate_slot >= 0 and slot == _player.ultimate_slot and not _ultimate.is_empty():
		# A refused ultimate is about the gauge, so flash its slot, not a bar.
		var ultimate_style: StyleBoxFlat = _ultimate["style"]
		ultimate_style.border_color = UiTheme.TERTIARY
		create_tween().tween_property(ultimate_style, "border_color", accent, 0.4)
		var frame: Control = _ultimate["frame"]
		frame.modulate = Color(1.0, 0.45, 0.45)
		create_tween().tween_property(frame, "modulate", Color.WHITE, 0.4)
	else:
		if slot >= 0 and slot < _slots.size():
			var style: StyleBoxFlat = _slots[slot]["style"]
			style.border_color = UiTheme.TERTIARY
			create_tween().tween_property(style, "border_color", accent, 0.4)
		var bar := _health_bar if reason.contains("health") else _mana_bar
		bar.modulate = Color(1.0, 0.45, 0.45)
		create_tween().tween_property(bar, "modulate", Color.WHITE, 0.4)
	_toast.text = reason
	if _toast_tween:
		_toast_tween.kill()
	_toast.modulate.a = 1.0
	_toast_tween = create_tween()
	_toast_tween.tween_interval(0.5)
	_toast_tween.tween_property(_toast, "modulate:a", 0.0, 0.4)


# --- Building blocks ---------------------------------------------------------

func _unhandled_input(event: InputEvent) -> void:
	if _player == null or _player.blood == null or _trophy_menu == null:
		return
	if event is InputEventKey and event.pressed and not event.echo:
		if event.physical_keycode == KEY_T:
			_trophy_menu.toggle()
			get_viewport().set_input_as_handled()
		elif event.physical_keycode == KEY_ESCAPE and _trophy_menu.visible:
			_trophy_menu.close_menu()
			get_viewport().set_input_as_handled()


func _on_blood_changed(current: float, max_value: float) -> void:
	if _blood_bar == null:
		return
	_blood_bar.max_value = max_value
	_blood_bar.value = current
	var full := max_value > 0.0 and current >= max_value
	var trophy := GameState.get_equipped_trophy()
	if full and trophy != null:
		_blood_text.text = "BLOOD   %d / %d  ·  HOLD Q: %s" % [floori(current), roundi(max_value), trophy.display_name.to_upper()]
	elif full:
		_blood_text.text = "BLOOD   %d / %d  ·  READY" % [floori(current), roundi(max_value)]
	else:
		_blood_text.text = "BLOOD   %d / %d" % [floori(current), roundi(max_value)]
	var fill_style := _blood_bar.get_theme_stylebox("fill") as StyleBoxFlat
	if fill_style:
		fill_style.shadow_size = 12 if full else 0
		fill_style.bg_color = Color(0.95, 0.14, 0.34) if full else BLOOD_COLOR


func _on_blood_hold_changed(active: bool, progress: float, label: String) -> void:
	if _blood_hold_box == null:
		return
	_blood_hold_box.visible = active
	if active:
		_blood_hold_label.text = label
		_blood_hold_bar.value = clampf(progress * 100.0, 0.0, 100.0)


func _on_trophy_absorbed(entry: TrophyEntry) -> void:
	show_message("LIFE FORCE ABSORBED", "%s (%s) added to Blood Trophies. Press T to equip." % [entry.display_name, entry.tier_badge()], 4.0)


func _on_trophy_summoned(entry: TrophyEntry) -> void:
	show_message("BLOOD SUMMON", "%s rises to fight for Veyrath!" % entry.display_name, 3.0)


func _build_blood_meter() -> void:
	_blood_bar = _make_bar(BLOOD_COLOR)
	_blood_bar.custom_minimum_size = Vector2(320.0, 20.0)
	var bg := _blood_bar.get_theme_stylebox("background") as StyleBoxFlat
	if bg:
		bg.border_color = Color(0.86, 0.16, 0.34, 0.55)
	var fill := _blood_bar.get_theme_stylebox("fill") as StyleBoxFlat
	if fill:
		fill.shadow_color = Color(0.95, 0.18, 0.38, 0.75)
	_blood_text = _bar_label(_blood_bar)
	_blood_text.add_theme_font_size_override("font_size", 11)
	_bars.add_child(_blood_bar)


func _build_charge_meter(champion: ChampionData) -> void:
	_charge_name = champion.charge_name.to_upper()
	_charge_bar = _make_bar(accent)
	_charge_bar.custom_minimum_size = Vector2(320.0, 18.0)
	var bg := _charge_bar.get_theme_stylebox("background") as StyleBoxFlat
	if bg:
		bg.border_color = Color(accent, 0.45)
	var fill := _charge_bar.get_theme_stylebox("fill") as StyleBoxFlat
	if fill:
		fill.shadow_color = Color(accent, 0.65)
	_charge_text = _bar_label(_charge_bar)
	_charge_text.add_theme_font_size_override("font_size", 11)
	_bars.add_child(_charge_bar)


func _make_slot(ability: AbilityData, key: String) -> Control:
	var column := VBoxContainer.new()
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_theme_constant_override("separation", 4)

	var frame := Panel.new()
	frame.custom_minimum_size = Vector2(SLOT_SIZE, SLOT_SIZE)
	frame.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var style := UiTheme.panel(Color(UiTheme.SURFACE_LOWEST, 0.9), accent, 2, 4)
	frame.add_theme_stylebox_override("panel", style)
	column.add_child(frame)

	# The ability's icon, or a coloured square until a painted icon exists.
	var icon: Control
	if ability.icon:
		var picture := TextureRect.new()
		picture.texture = ability.icon
		picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		icon = picture
	else:
		var square := ColorRect.new()
		square.color = ability.color
		icon = square
	icon.position = Vector2(SLOT_INSET, SLOT_INSET)
	icon.size = Vector2.ONE * (SLOT_SIZE - SLOT_INSET * 2.0)
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.add_child(icon)

	# Dark cover that drains away as the cooldown runs out.
	var shade := ColorRect.new()
	shade.color = Color(0.0, 0.0, 0.0, 0.7)
	shade.size = Vector2(SLOT_SIZE, 0.0)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.add_child(shade)

	var timer := _shadowed(UiTheme.label("", UiTheme.mono_font(), 22, Color.WHITE))
	timer.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	timer.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	frame.add_child(timer)
	timer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var key_label := _shadowed(UiTheme.label(key, UiTheme.mono_font(), 12, accent))
	frame.add_child(key_label)
	key_label.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT, Control.PRESET_MODE_MINSIZE, 4)
	key_label.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	key_label.grow_vertical = Control.GROW_DIRECTION_BEGIN

	var name_label := _shadowed(UiTheme.label(ability.display_name, UiTheme.body_font(true), 14, UiTheme.ON_SURFACE))
	name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(name_label)

	_slots.append({"style": style, "icon": icon, "shade": shade, "timer": timer})
	return column


## The R slot: same frame as the ability slots, filled from the bottom by the
## ultimate gauge, with the gauge as a number (READY at full).
func _make_ultimate_slot(ability: AbilityData) -> Control:
	var column := VBoxContainer.new()
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_theme_constant_override("separation", 4)

	var frame := Panel.new()
	frame.custom_minimum_size = Vector2(SLOT_SIZE, SLOT_SIZE)
	frame.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var style := UiTheme.panel(Color(UiTheme.SURFACE_LOWEST, 0.9), accent, 2, 4)
	style.shadow_color = Color(accent, 0.6)
	frame.add_theme_stylebox_override("panel", style)
	column.add_child(frame)

	var fill := ColorRect.new()
	fill.color = Color(ability.color, ULTIMATE_FILL_ALPHA)
	fill.position = Vector2(SLOT_INSET, SLOT_SIZE - SLOT_INSET)
	fill.size = Vector2(SLOT_SIZE - SLOT_INSET * 2.0, 0.0)
	fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.add_child(fill)

	var amount := _shadowed(UiTheme.label("0", UiTheme.mono_font(), 20, Color.WHITE))
	amount.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	amount.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	frame.add_child(amount)
	amount.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var key_label := _shadowed(UiTheme.label(ULTIMATE_KEY, UiTheme.mono_font(), 12, accent))
	frame.add_child(key_label)
	key_label.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT, Control.PRESET_MODE_MINSIZE, 4)
	key_label.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	key_label.grow_vertical = Control.GROW_DIRECTION_BEGIN

	var name_label := _shadowed(UiTheme.label(ability.display_name, UiTheme.body_font(true), 14, UiTheme.ON_SURFACE))
	name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(name_label)

	_ultimate = {"frame": frame, "style": style, "fill": fill, "amount": amount, "color": ability.color, "ready": false}
	return column


func _make_bar(fill_color: Color) -> ProgressBar:
	var bar := ProgressBar.new()
	bar.custom_minimum_size = Vector2(320.0, 22.0)
	bar.show_percentage = false
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar.add_theme_stylebox_override("background", UiTheme.panel(Color(UiTheme.SURFACE_LOWEST, 0.88), UiTheme.OUTLINE_VARIANT, 1, 2))
	bar.add_theme_stylebox_override("fill", UiTheme.panel(fill_color, Color.TRANSPARENT, 0, 2))
	return bar


func _bar_label(bar: ProgressBar) -> Label:
	var label := _shadowed(UiTheme.label("", UiTheme.mono_font(), 13, Color.WHITE))
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	bar.add_child(label)
	label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	return label


## Shows a top-centre Boss HP bar bound to `boss_enemy.health`.
func bind_boss(boss_enemy: Enemy, subtitle: String = "") -> void:
	clear_boss()
	if boss_enemy == null or boss_enemy.health == null:
		return
	_boss_health = boss_enemy.health
	_boss_name.text = "%s — %s" % [boss_enemy.display_name.to_upper(), subtitle] if not subtitle.is_empty() else boss_enemy.display_name.to_upper()
	_boss_bar.max_value = _boss_health.max_health
	_boss_bar.value = _boss_health.current
	_boss_health.changed.connect(_on_boss_health_changed)
	_boss_box.visible = true


func clear_boss() -> void:
	if _boss_health and is_instance_valid(_boss_health) and _boss_health.changed.is_connected(_on_boss_health_changed):
		_boss_health.changed.disconnect(_on_boss_health_changed)
	_boss_health = null
	if _boss_box:
		_boss_box.visible = false


func _on_boss_health_changed(current: float, max_value: float) -> void:
	_boss_bar.max_value = max_value
	_boss_bar.value = current
	if current <= 0.0:
		_boss_box.visible = false


## Adds a dark outline so text stays readable over the bright 3D scene.
func _shadowed(label: Label) -> Label:
	label.add_theme_color_override("font_outline_color", Color(UiTheme.SURFACE_LOWEST, 0.9))
	label.add_theme_constant_override("outline_size", 6)
	return label
