class_name UpgradePicker
extends CanvasLayer
## Hades-style "System" 3-card upgrade picker shown after clearing a dungeon
## gauntlet. Pauses the tree while open (PROCESS_MODE_ALWAYS), accepts mouse
## click or keys 1/2/3, applies the chosen upgrade to the player, and frees itself.

signal picked(upgrade_id: StringName)

const UPGRADES: Array[Dictionary] = [
	{
		"id": &"abyssal_might",
		"title": "Abyssal Might",
		"tag": "OFFENCE",
		"desc": "+25% attack speed and +25 Max Health. Strike faster against the Sovereign.",
		"accent": Color(0.95, 0.28, 0.36),
	},
	{
		"id": &"sovereign_vitality",
		"title": "Sovereign Vitality",
		"tag": "SURVIVAL",
		"desc": "+45 Max Health and restore 100% of your Health immediately.",
		"accent": Color(0.24, 0.92, 0.78),
	},
	{
		"id": &"vampiric_edge",
		"title": "Vampiric Edge",
		"tag": "SUSTAIN",
		"desc": "+14% Lifesteal on all hits and +25% Mana regeneration for the rest of the run.",
		"accent": Color(0.68, 0.38, 1.0),
	},
	{
		"id": &"tempest_stride",
		"title": "Tempest Stride",
		"tag": "MOBILITY",
		"desc": "+18% Move Speed and immediately fill 50% of your Ultimate Gauge.",
		"accent": Color(0.36, 0.88, 1.0),
	},
]

var _player: Player
var _choices: Array[Dictionary] = []


static func show_for(parent: Node, player: Player) -> UpgradePicker:
	var picker := UpgradePicker.new()
	picker._player = player
	parent.add_child(picker)
	return picker


func _ready() -> void:
	layer = 20
	process_mode = Node.PROCESS_MODE_ALWAYS
	get_tree().paused = true

	var pool := UPGRADES.duplicate()
	pool.shuffle()
	_choices = pool.slice(0, 3)

	var backdrop := ColorRect.new()
	backdrop.color = Color(0.02, 0.03, 0.05, 0.78)
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(backdrop)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 24)
	center.add_child(vbox)

	var header := UiTheme.label("SYSTEM — LEVEL UP", UiTheme.spaced(UiTheme.body_font(true), 4), 16, UiTheme.PRIMARY)
	header.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vbox.add_child(header)

	var sub := UiTheme.label("Choose an Upgrade  (Click or press 1 · 2 · 3)", UiTheme.display_font(), 32, UiTheme.ON_SURFACE)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vbox.add_child(sub)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 20)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	vbox.add_child(row)

	for i in _choices.size():
		row.add_child(_make_card(i, _choices[i]))


func _make_card(index: int, info: Dictionary) -> Button:
	var accent: Color = info["accent"]
	var btn := Button.new()
	btn.custom_minimum_size = Vector2(280.0, 230.0)
	var normal := UiTheme.panel(Color(0.06, 0.08, 0.11, 0.96), accent.darkened(0.35), 2, 20)
	var hover := UiTheme.panel(Color(0.1, 0.13, 0.18, 0.98), accent, 3, 20)
	btn.add_theme_stylebox_override("normal", normal)
	btn.add_theme_stylebox_override("hover", hover)
	btn.add_theme_stylebox_override("pressed", hover)
	btn.add_theme_stylebox_override("focus", hover)

	var box := VBoxContainer.new()
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_theme_constant_override("separation", 10)
	box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_KEEP_SIZE, 16)
	btn.add_child(box)

	var tag := UiTheme.label("[%d]  %s" % [index + 1, info["tag"]], UiTheme.spaced(UiTheme.body_font(true), 2), 13, accent)
	box.add_child(tag)

	var title := UiTheme.label(info["title"], UiTheme.display_font(), 24, UiTheme.ON_SURFACE)
	box.add_child(title)

	var desc := UiTheme.label(info["desc"], UiTheme.body_font(), 15, UiTheme.ON_SURFACE_VARIANT)
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(desc)

	btn.pressed.connect(_choose.bind(index))
	return btn


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_1:
				_choose(0)
			KEY_2:
				_choose(1)
			KEY_3:
				_choose(2)


func _choose(index: int) -> void:
	if index < 0 or index >= _choices.size():
		return
	var id: StringName = _choices[index]["id"]
	_apply(id)
	get_tree().paused = false
	picked.emit(id)
	queue_free()


func _apply(id: StringName) -> void:
	if _player == null or not is_instance_valid(_player):
		return
	match id:
		&"abyssal_might":
			_player.health.max_health += 25.0
			_player.health.heal(25.0)
			_player.status.add_buff(&"Abyssal Might", 999.0, 0.25, 0.0, Color(0.55, 0.25, 0.95))
		&"sovereign_vitality":
			_player.health.max_health += 45.0
			_player.health.heal(_player.health.max_health)
		&"vampiric_edge":
			_player.status.add_buff(&"Vampiric Edge", 999.0, 0.0, 0.14, Color(0.92, 0.16, 0.36))
			_player.mana.regen_per_second *= 1.25
		&"tempest_stride":
			_player.champion = _player.champion.duplicate()
			_player.champion.move_speed *= 1.18
			if _player.ultimate_gauge:
				_player.ultimate_gauge.gain(_player.ultimate_gauge.max_mana * 0.5)
