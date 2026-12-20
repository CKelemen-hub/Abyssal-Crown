class_name CharacterSelect
extends Control
## Hades-style champion select, laid out to the Abyssal Crown spec:
## header, two full-height champion cards side by side, and a command dock with
## the confirm button. Cards rest still and awaken on hover or focus.
## Mouse: hover, click to lock in, double-click or the button to start.
## Keyboard / gamepad: left / right to move, accept to lock in, accept again to start.

signal champion_confirmed(champion_id: StringName)

const GAME_SCENE := "res://game/main.tscn"
const TITLE_SCENE := "res://game/title_screen.tscn"

var cards: Array[ChampionCard] = []
var selected_index := 0

var _dot_style: StyleBoxFlat
var _selected_name: Label
var _confirm: Button
var _button_styles := {}
var _ready_done := false


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var background := ColorRect.new()
	background.color = UiTheme.SURFACE_LOWEST
	background.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(background)
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var layout := VBoxContainer.new()
	layout.add_theme_constant_override("separation", 0)
	add_child(layout)
	layout.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	layout.add_child(_build_header())

	var showcase := HBoxContainer.new()
	showcase.add_theme_constant_override("separation", 0)
	showcase.size_flags_vertical = Control.SIZE_EXPAND_FILL
	layout.add_child(showcase)
	for i in GameState.CHAMPIONS.size():
		var card := ChampionCard.new()
		card.champion = GameState.CHAMPIONS[i]
		card.mirrored = i % 2 == 1
		showcase.add_child(card)
		card.chosen.connect(_on_card_chosen)
		card.confirmed.connect(_on_card_confirmed)
		cards.append(card)

	layout.add_child(_build_dock())

	# Keyboard / gamepad: cards lead to each other and down to the button.
	for i in cards.size():
		var card := cards[i]
		card.focus_neighbor_left = card.get_path_to(cards[(i - 1 + cards.size()) % cards.size()])
		card.focus_neighbor_right = card.get_path_to(cards[(i + 1) % cards.size()])
		card.focus_neighbor_bottom = card.get_path_to(_confirm)
	_confirm.focus_neighbor_top = _confirm.get_path_to(cards[0])

	select_card(maxi(GameState.CHAMPIONS.find(GameState.champion), 0))
	_ready_done = true


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_tree().quit()
		return
	# First keyboard or gamepad press with nothing focused: focus the selected card.
	if get_viewport().gui_get_focus_owner() == null:
		for action in ["ui_left", "ui_right", "ui_up", "ui_down", "ui_accept"]:
			if event.is_action_pressed(action):
				cards[selected_index].grab_focus()
				get_viewport().set_input_as_handled()
				return


func select_card(index: int) -> void:
	selected_index = clampi(index, 0, cards.size() - 1)
	for i in cards.size():
		cards[i].set_selected(i == selected_index)
	var champion := cards[selected_index].champion
	_dot_style.bg_color = champion.ui_accent
	_selected_name.text = champion.display_name
	_confirm.text = champion.select_confirm_text
	_style_confirm(champion)
	if _ready_done:
		Sfx.play(self, "res://assets/audio/sfx/ui_click.wav", -6.0, 0.04)


func selected_champion() -> ChampionData:
	return cards[selected_index].champion


func confirm() -> void:
	if _ready_done:
		Sfx.play(self, "res://assets/audio/sfx/ui_click.wav", -4.0, 0.04)
	var champion := selected_champion()
	champion_confirmed.emit(champion.id)
	GameState.select(champion.id)
	if champion.title_video and DisplayServer.get_name() != "headless":
		get_tree().change_scene_to_file(TITLE_SCENE)
	else:
		get_tree().change_scene_to_file(GAME_SCENE)


func _on_card_chosen(card: ChampionCard) -> void:
	var was_selected := card.selected
	select_card(cards.find(card))
	# Accept on an already selected, focused card moves on to the button.
	if was_selected and card.has_focus():
		_confirm.grab_focus()


func _on_card_confirmed(card: ChampionCard) -> void:
	select_card(cards.find(card))
	confirm()


# --- Header and dock -------------------------------------------------------------

func _build_header() -> Control:
	var header := PanelContainer.new()
	var style := UiTheme.panel(Color(UiTheme.SURFACE_LOWEST, 0.9), UiTheme.OUTLINE_VARIANT, 0, 0)
	style.border_width_bottom = 1
	style.content_margin_left = UiTheme.GUTTER_XL
	style.content_margin_right = UiTheme.GUTTER_XL
	style.content_margin_top = UiTheme.GUTTER_MD
	style.content_margin_bottom = UiTheme.GUTTER_MD
	header.add_theme_stylebox_override("panel", style)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", UiTheme.GUTTER_MD)
	header.add_child(row)
	var brand := UiTheme.label("ABYSSAL CROWN", UiTheme.spaced(UiTheme.body_font(true), 3), 12, UiTheme.PRIMARY)
	brand.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(brand)
	var divider := UiTheme.label("/", UiTheme.body_font(), 16, UiTheme.OUTLINE_VARIANT)
	divider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(divider)
	row.add_child(UiTheme.label("Choose Your Vessel", UiTheme.display_font(), 30, UiTheme.ON_SURFACE))
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(spacer)

	var pill := PanelContainer.new()
	pill.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var pill_style := UiTheme.panel(UiTheme.SURFACE_LOW, UiTheme.OUTLINE_VARIANT, 1, 4)
	pill_style.content_margin_left = 12
	pill_style.content_margin_right = 12
	pill_style.content_margin_top = 6
	pill_style.content_margin_bottom = 6
	pill.add_theme_stylebox_override("panel", pill_style)
	pill.add_child(UiTheme.label("Hover to Awaken  •  Click to Lock In", UiTheme.body_font(), 12, UiTheme.ON_SURFACE_VARIANT))
	row.add_child(pill)
	return header


func _build_dock() -> Control:
	var dock := PanelContainer.new()
	var style := UiTheme.panel(Color(UiTheme.SURFACE_LOWEST, 0.95), UiTheme.OUTLINE_VARIANT, 0, 0)
	style.border_width_top = 1
	style.content_margin_left = UiTheme.GUTTER_XL
	style.content_margin_right = UiTheme.GUTTER_XL
	style.content_margin_top = UiTheme.GUTTER_MD
	style.content_margin_bottom = UiTheme.GUTTER_MD
	dock.add_theme_stylebox_override("panel", style)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", UiTheme.GUTTER_SM + 2)
	dock.add_child(row)

	var dot := Panel.new()
	dot.custom_minimum_size = Vector2(12.0, 12.0)
	dot.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_dot_style = UiTheme.panel(UiTheme.PRIMARY, Color.TRANSPARENT, 0, 6)
	dot.add_theme_stylebox_override("panel", _dot_style)
	row.add_child(dot)
	var label := UiTheme.label("Selected Champion:", UiTheme.body_font(), 12, UiTheme.ON_SURFACE_VARIANT)
	label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(label)
	_selected_name = UiTheme.label("", UiTheme.body_font(true), 16, UiTheme.ON_SURFACE)
	_selected_name.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(_selected_name)
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(spacer)

	_confirm = Button.new()
	_confirm.focus_mode = Control.FOCUS_ALL
	_confirm.add_theme_font_override("font", UiTheme.spaced(UiTheme.body_font(true), 1))
	_confirm.add_theme_font_size_override("font_size", 14)
	for state in ["normal", "hover", "pressed", "focus"]:
		var button_style := UiTheme.panel(UiTheme.PRIMARY, Color.TRANSPARENT, 0, 4)
		button_style.content_margin_left = UiTheme.GUTTER_LG
		button_style.content_margin_right = UiTheme.GUTTER_LG
		button_style.content_margin_top = 12
		button_style.content_margin_bottom = 12
		_button_styles[state] = button_style
		_confirm.add_theme_stylebox_override(state, button_style)
	_confirm.pressed.connect(confirm)
	row.add_child(_confirm)
	return dock


func _style_confirm(champion: ChampionData) -> void:
	var accent := champion.ui_accent
	_button_styles["normal"].bg_color = accent
	_button_styles["hover"].bg_color = accent.lightened(0.15)
	_button_styles["pressed"].bg_color = accent.darkened(0.15)
	var focus: StyleBoxFlat = _button_styles["focus"]
	focus.bg_color = accent.lightened(0.15)
	focus.border_color = UiTheme.ON_SURFACE
	focus.set_border_width_all(2)
	for color_name in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		_confirm.add_theme_color_override(color_name, champion.ui_on_accent)
