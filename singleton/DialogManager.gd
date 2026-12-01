extends Node
## Dialog box at the bottom of the screen: black box, white border,
## a name tag on top and an optional portrait box (Omori-inspired layout).
## Space or E: finish the line instantly, or go to the next line.

signal dialog_finished

const GS = preload("res://singleton/GameSettings.gd")

const LETTER_TIME := 0.028
const PUNCTUATION_TIME := 0.18
const WHITE := Color(1, 1, 1)
const BLACK := Color(0, 0, 0, 0.96)

var is_dialog_active := false
var dialog_lines: Array[String] = []
var current_line_index := 0
var _entries: Array = []

var _layer: CanvasLayer
var _root: Control
var _box: Panel
var _name_tag: PanelContainer
var _name_label: Label
var _portrait_box: Panel
var _portrait: TextureRect
var _text: Label
var _hint: Label
var _typing := false
var _timer := 0.0
var _font: Font

func _ready():
	process_mode = Node.PROCESS_MODE_ALWAYS
	if ResourceLoader.exists("res://assets/font/ZEN.TTF"):
		_font = load("res://assets/font/ZEN.TTF")
	_build_ui()

func _frame_style(border := 3) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = BLACK
	sb.border_color = WHITE
	sb.set_border_width_all(border)
	sb.set_corner_radius_all(2)
	return sb

func _inner_line(parent: Control):
	# thin second line just inside the border, like a hand-drawn frame
	var r := ReferenceRect.new()
	r.border_color = Color(1, 1, 1, 0.45)
	r.border_width = 1
	r.editor_only = false
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	r.set_anchors_preset(Control.PRESET_FULL_RECT)
	r.offset_left = 6; r.offset_top = 6; r.offset_right = -6; r.offset_bottom = -6
	parent.add_child(r)

func _build_ui():
	_layer = CanvasLayer.new()
	_layer.layer = 50
	add_child(_layer)

	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_layer.add_child(_root)

	# main text box
	_box = Panel.new()
	_box.add_theme_stylebox_override("panel", _frame_style())
	_box.anchor_left = 0.06; _box.anchor_right = 0.94
	_box.anchor_top = 1.0; _box.anchor_bottom = 1.0
	_box.offset_top = -168; _box.offset_bottom = -20
	_root.add_child(_box)
	_inner_line(_box)

	_text = _label(26)
	_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_text.set_anchors_preset(Control.PRESET_FULL_RECT)
	_text.offset_left = 28; _text.offset_top = 24; _text.offset_right = -28; _text.offset_bottom = -30
	_box.add_child(_text)

	_hint = _label(18)
	_hint.text = "▼"
	_hint.anchor_left = 1.0; _hint.anchor_right = 1.0; _hint.anchor_top = 1.0; _hint.anchor_bottom = 1.0
	_hint.offset_left = -40; _hint.offset_top = -36; _hint.offset_right = -18; _hint.offset_bottom = -12
	_box.add_child(_hint)

	# name tag sitting on the top-left edge of the box
	_name_tag = PanelContainer.new()
	var nsb := _frame_style(3)
	nsb.content_margin_left = 18; nsb.content_margin_right = 18
	nsb.content_margin_top = 4; nsb.content_margin_bottom = 6
	_name_tag.add_theme_stylebox_override("panel", nsb)
	_name_tag.anchor_left = 0.06; _name_tag.anchor_right = 0.06
	_name_tag.anchor_top = 1.0; _name_tag.anchor_bottom = 1.0
	_name_tag.offset_left = 20; _name_tag.offset_top = -196; _name_tag.offset_bottom = -158
	_name_tag.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_root.add_child(_name_tag)
	_name_label = _label(20)
	_name_tag.add_child(_name_label)

	# portrait box above the right side of the text box
	_portrait_box = Panel.new()
	_portrait_box.add_theme_stylebox_override("panel", _frame_style())
	_portrait_box.anchor_left = 0.94; _portrait_box.anchor_right = 0.94
	_portrait_box.anchor_top = 1.0; _portrait_box.anchor_bottom = 1.0
	_portrait_box.offset_left = -150; _portrait_box.offset_right = 0
	_portrait_box.offset_top = -168 - 148; _portrait_box.offset_bottom = -168 + 2
	_root.add_child(_portrait_box)
	_inner_line(_portrait_box)
	_portrait = TextureRect.new()
	_portrait.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_portrait.set_anchors_preset(Control.PRESET_FULL_RECT)
	_portrait.offset_left = 12; _portrait.offset_top = 12; _portrait.offset_right = -12; _portrait.offset_bottom = -6
	_portrait_box.add_child(_portrait)

	_root.visible = false

func _label(size: int) -> Label:
	var l := Label.new()
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", WHITE)
	return l

## position is kept for older callers; speaker and portrait are optional.
func start_dialog(_position: Vector2, lines: Array[String], speaker: String = "", portrait: Texture2D = null):
	var entries: Array = []
	for l in lines:
		entries.append({"text": l, "name": speaker, "portrait": portrait})
	play(entries)

## Conversation with a different speaker per line:
## play([{"name": "Kai", "portrait": tex, "text": "..."}, {"text": "narration without a name"}])
func play(entries: Array):
	if is_dialog_active or entries.is_empty():
		return
	_entries = entries
	dialog_lines.clear()
	for e in entries:
		dialog_lines.append(e.get("text", ""))
	current_line_index = 0
	is_dialog_active = true
	_dialog_scene = get_tree().current_scene
	_root.visible = true
	_show_line()

func _show_line():
	var e: Dictionary = _entries[current_line_index]
	var speaker: String = e.get("name", "")
	var portrait: Texture2D = e.get("portrait", null)
	_name_label.text = speaker
	_name_tag.visible = speaker != ""
	_portrait.texture = portrait
	_portrait_box.visible = portrait != null
	_text.text = e.get("text", "")
	_text.visible_characters = 0
	_typing = true
	_timer = 0.0
	_hint.visible = false

## Closes the box immediately (used when the scene changes mid-conversation).
func close():
	_root.visible = false
	is_dialog_active = false
	_typing = false
	current_line_index = 0
	_entries = []
	dialog_lines.clear()

var _dialog_scene: Node = null   # the scene that opened the current dialog

func _process(delta):
	# if that scene is gone (e.g. back to the main menu), the dialog goes with it
	if is_dialog_active and get_tree().current_scene != _dialog_scene:
		close()
	if not is_dialog_active or get_tree().paused:
		return
	if _typing:
		_timer -= delta
		while _timer <= 0.0 and _typing:
			_text.visible_characters += 1
			if _text.visible_characters >= _text.get_total_character_count():
				_finish_typing()
				break
			var ch := _text.text[_text.visible_characters - 1]
			var factor: float = GS.of(self).text_speed_factor()
			_timer += (PUNCTUATION_TIME if ch in ".,!?" else LETTER_TIME) * factor
	else:
		# little bounce on the continue marker
		_hint.position.y = _hint.get_parent().size.y - 36 + sin(Time.get_ticks_msec() / 140.0) * 3.0

func _finish_typing():
	_typing = false
	_text.visible_characters = -1
	_hint.visible = true

func _unhandled_input(event: InputEvent) -> void:
	if not is_dialog_active or get_tree().paused:
		return
	if event.is_action_pressed("advance_dialog") or event.is_action_pressed("ui_interact"):
		get_viewport().set_input_as_handled()
		if _typing:
			_finish_typing()
			return
		current_line_index += 1
		if current_line_index >= dialog_lines.size():
			_root.visible = false
			is_dialog_active = false
			current_line_index = 0
			await get_tree().process_frame  # don't let this key press reach the player
			dialog_finished.emit()
			return
		_show_line()
