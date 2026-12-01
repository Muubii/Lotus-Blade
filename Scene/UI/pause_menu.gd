extends CanvasLayer
## Esc in-game: Resume / Settings / Main menu.

const UI = preload("res://Scene/UI/ui_kit.gd")
const SETTINGS = preload("res://Scene/UI/settings_menu.gd")

@export var main_menu_scene := "res://main-menu/main-menu.tscn"

var _root: Control
var _resume: Button
var _settings_open := false

func _ready():
	layer = 70
	process_mode = Node.PROCESS_MODE_ALWAYS
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_root)

	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.6)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.add_child(dim)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.add_child(center)
	var panel := PanelContainer.new()
	var sb := UI.frame(3)
	sb.content_margin_left = 50; sb.content_margin_right = 50
	sb.content_margin_top = 26; sb.content_margin_bottom = 30
	panel.add_theme_stylebox_override("panel", sb)
	center.add_child(panel)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 14)
	panel.add_child(col)
	var title := UI.label("Paused", 44, UI.WHITE, true)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(title)
	_resume = UI.button("Resume")
	_resume.pressed.connect(close)
	col.add_child(_resume)
	var settings := UI.button("Settings")
	settings.pressed.connect(_open_settings)
	col.add_child(settings)
	var menu := UI.button("Main menu")
	menu.pressed.connect(_to_menu)
	col.add_child(menu)
	_root.visible = false

func _unhandled_input(event):
	if not event.is_action_pressed("ui_cancel") or _settings_open:
		return
	get_viewport().set_input_as_handled()
	if _root.visible:
		close()
	else:
		open()

func open():
	_root.visible = true
	get_tree().paused = true
	_resume.grab_focus()

func close():
	_root.visible = false
	get_tree().paused = false

func _open_settings():
	_settings_open = true
	var s := SETTINGS.new()
	s.closed.connect(func():
		_settings_open = false
		_resume.grab_focus())
	_root.add_child(s)

func _to_menu():
	get_tree().paused = false
	DialogManager.close()
	get_tree().change_scene_to_file(main_menu_scene)
