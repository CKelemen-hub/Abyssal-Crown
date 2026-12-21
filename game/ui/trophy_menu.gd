class_name TrophyMenu
extends Control
## Lightweight placeholder gameplay menu for Veyrath's absorbed T2 Epic & Boss
## trophies (toggled with T). Lets the player pick which slain monster to equip
## for the full-Blood 1.5 s Hold-Q summon. Designed to be replaced later with
## the user's custom UI art.

var _list: VBoxContainer
var _empty_label: Label
var _equipped_label: Label


func _ready() -> void:
	visible = false
	mouse_filter = Control.MOUSE_FILTER_STOP
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var backdrop := ColorRect.new()
	backdrop.color = Color(0.02, 0.01, 0.04, 0.72)
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(backdrop)

	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(560.0, 420.0)
	panel.add_theme_stylebox_override("panel", UiTheme.panel(Color(0.06, 0.04, 0.09, 0.96), Color(0.86, 0.16, 0.34), 2, 6))
	add_child(panel)
	panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	panel.grow_vertical = Control.GROW_DIRECTION_BOTH

	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 24)
	margin.add_theme_constant_override("margin_right", 24)
	margin.add_theme_constant_override("margin_top", 20)
	margin.add_theme_constant_override("margin_bottom", 20)
	panel.add_child(margin)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 12)
	margin.add_child(vbox)

	# Header
	var header := HBoxContainer.new()
	vbox.add_child(header)
	var title := UiTheme.label("BLOOD TROPHIES  (PLACEHOLDER UI)", UiTheme.display_font(), 22, Color(0.96, 0.88, 0.92))
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(title)
	var close_btn := Button.new()
	close_btn.text = "Close [T]"
	close_btn.pressed.connect(close_menu)
	header.add_child(close_btn)

	_equipped_label = UiTheme.label("Equipped Blood Summon: None", UiTheme.body_font(true), 14, Color(0.95, 0.34, 0.48))
	vbox.add_child(_equipped_label)

	var hint := UiTheme.label("Slay T2 Epic monsters or Bosses and hold Q over their essence to absorb them. At 100% Blood, hold Q for 1.5 s to summon the equipped trophy.", UiTheme.body_font(), 13, UiTheme.ON_SURFACE_VARIANT)
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vbox.add_child(hint)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.custom_minimum_size = Vector2(0.0, 230.0)
	vbox.add_child(scroll)

	_list = VBoxContainer.new()
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list.add_theme_constant_override("separation", 8)
	scroll.add_child(_list)

	_empty_label = UiTheme.label("No T2 Epic or Boss trophies absorbed yet.\nEnter Hollow Abyss (H) or Frozen Alps (F), defeat an Epic or Boss, and hold Q over its essence.", UiTheme.body_font(), 14, UiTheme.ON_SURFACE_VARIANT)
	_empty_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_empty_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vbox.add_child(_empty_label)

	GameState.trophies_changed.connect(refresh)
	refresh()


func toggle() -> void:
	if visible:
		close_menu()
	else:
		open_menu()


func open_menu() -> void:
	refresh()
	visible = true


func close_menu() -> void:
	visible = false


func refresh() -> void:
	if _list == null:
		return
	for c in _list.get_children():
		c.queue_free()

	var equipped := GameState.get_equipped_trophy()
	_equipped_label.text = "Equipped Blood Summon: %s (%s)" % [equipped.display_name, equipped.tier_badge()] if equipped else "Equipped Blood Summon: None"
	_empty_label.visible = GameState.absorbed_trophies.is_empty()

	for entry in GameState.absorbed_trophies:
		var is_eq := equipped != null and equipped.id == entry.id
		var row_panel := PanelContainer.new()
		var border := Color(0.95, 0.22, 0.40) if is_eq else Color(0.32, 0.24, 0.42)
		row_panel.add_theme_stylebox_override("panel", UiTheme.panel(Color(0.09, 0.06, 0.13, 0.92), border, 2 if is_eq else 1, 4))
		_list.add_child(row_panel)

		var row_pad := MarginContainer.new()
		row_pad.add_theme_constant_override("margin_left", 12)
		row_pad.add_theme_constant_override("margin_right", 12)
		row_pad.add_theme_constant_override("margin_top", 8)
		row_pad.add_theme_constant_override("margin_bottom", 8)
		row_panel.add_child(row_pad)

		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 12)
		row_pad.add_child(row)

		var info := VBoxContainer.new()
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(info)

		var name_lbl := UiTheme.label("%s  [%s]" % [entry.display_name, entry.tier_badge()], UiTheme.body_font(true), 15, Color.WHITE)
		info.add_child(name_lbl)
		var stats_lbl := UiTheme.label("HP %d  ·  ATK %d  ·  SPD %.1f" % [roundi(entry.max_health), roundi(entry.attack_damage), entry.move_speed], UiTheme.mono_font(), 12, UiTheme.ON_SURFACE_VARIANT)
		info.add_child(stats_lbl)

		var btn := Button.new()
		btn.custom_minimum_size = Vector2(104.0, 34.0)
		btn.text = "EQUIPPED" if is_eq else "EQUIP"
		btn.disabled = is_eq
		var tid := entry.id
		btn.pressed.connect(func() -> void: GameState.equip_trophy(tid))
		row.add_child(btn)
