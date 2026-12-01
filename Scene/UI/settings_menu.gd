extends Control
## Settings screen. Works as an overlay on the main menu and in the pause menu.
## Changes apply instantly and are saved when you close it.

signal closed

const UI = preload("res://Scene/UI/ui_kit.gd")
const GS = preload("res://singleton/GameSettings.gd")
var gs: Node

var _speed_button: Button
var _back: Button

func _ready():
	gs = GS.of(self)
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP

	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.55)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(dim)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	var panel := PanelContainer.new()
	var sb := UI.frame(3)
	sb.content_margin_left = 40; sb.content_margin_right = 40
	sb.content_margin_top = 26; sb.content_margin_bottom = 28
	panel.add_theme_stylebox_override("panel", sb)
	center.add_child(panel)

	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 14)
	panel.add_child(col)

	var title := UI.label("Settings", 44, UI.WHITE, true)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(title)

	var columns := HBoxContainer.new()
	columns.add_theme_constant_override("separation", 56)
	col.add_child(columns)
	var grid := _grid(columns)

	_section(grid, "Audio")
	_slider_row(grid, "Master volume", gs.master_volume, func(v): gs.master_volume = v)
	_slider_row(grid, "Music", gs.music_volume, func(v): gs.music_volume = v)
	_slider_row(grid, "Effects", gs.sfx_volume, func(v): gs.sfx_volume = v)

	_section(grid, "Game")
	grid.add_child(UI.label("Text speed", 20))
	_speed_button = UI.button("", 18, 260)
	_speed_button.pressed.connect(_cycle_speed)
	_update_speed_text()
	grid.add_child(_speed_button)
	_toggle_row(grid, "Screen shake", gs.screen_shake, func(on): gs.screen_shake = on)
	_toggle_row(grid, "Fullscreen", gs.fullscreen, func(on): gs.fullscreen = on)

	grid = _grid(columns)
	_section(grid, "Controls")
	for row in [["Move", "W A S D"], ["Slash / combo", "Left click"], ["Dash", "Shift"],
			["Lotus Burst", "Right click / Q"], ["Talk / read", "E"], ["Next line", "Space"], ["Pause", "Esc"]]:
		grid.add_child(UI.label(row[0], 18, Color(1, 1, 1, 0.75)))
		grid.add_child(UI.label(row[1], 18, UI.PINK))

	_back = UI.button("Back", 22)
	_back.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_back.pressed.connect(close)
	col.add_child(_back)
	_back.grab_focus.call_deferred()

func _grid(parent: Control) -> GridContainer:
	var g := GridContainer.new()
	g.columns = 2
	g.add_theme_constant_override("h_separation", 26)
	g.add_theme_constant_override("v_separation", 14)
	parent.add_child(g)
	return g

func _section(grid: GridContainer, text: String):
	var l := UI.label(text.to_upper(), 15, UI.PINK)
	grid.add_child(l)
	grid.add_child(Control.new())   # empty cell

func _slider_row(grid: GridContainer, text: String, value: float, setter: Callable):
	grid.add_child(UI.label(text, 20))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	var s := HSlider.new()
	s.min_value = 0.0; s.max_value = 1.0; s.step = 0.05
	s.value = value
	s.custom_minimum_size = Vector2(200, 24)
	s.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	UI.style_slider(s)
	var pct := UI.label("%d%%" % int(round(value * 100)), 18, Color(1, 1, 1, 0.75))
	pct.custom_minimum_size = Vector2(54, 0)
	s.value_changed.connect(func(v):
		setter.call(v)
		pct.text = "%d%%" % int(round(v * 100))
		gs.apply())
	row.add_child(s)
	row.add_child(pct)
	grid.add_child(row)

func _toggle_row(grid: GridContainer, text: String, value: bool, setter: Callable):
	grid.add_child(UI.label(text, 20))
	var b := UI.button("On" if value else "Off", 18, 260)
	b.toggle_mode = true
	b.button_pressed = value
	b.toggled.connect(func(on):
		setter.call(on)
		b.text = "On" if on else "Off"
		gs.apply())
	grid.add_child(b)

func _cycle_speed():
	gs.text_speed = (gs.text_speed + 1) % GS.TEXT_SPEEDS.size()
	_update_speed_text()
	gs.apply()

func _update_speed_text():
	_speed_button.text = "◂  %s  ▸" % GS.TEXT_SPEEDS[gs.text_speed]

func _unhandled_input(event):
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		close()

func close():
	gs.save_settings()
	closed.emit()
	queue_free()
