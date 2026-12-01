extends Control
## Scrolling credits. Hold Space / click to speed up, Esc or Back to return.
## Edit the CREDITS list below to change what is shown.

const UI = preload("res://Scene/UI/ui_kit.gd")

## ["title", text] big logo text, ["role", text] small pink heading,
## ["name", text] white name, ["gap"] empty space, ["note", text] small grey text
const CREDITS := [
	["title", "Lotus Blade"],
	["note", "Prologue"],
	["gap"],
	["role", "A game by"],
	["name", "Muubii"],
	["gap"],
	["role", "Story, design & programming"],
	["name", "Muubii"],
	["gap"],
	["role", "Characters, guardians & UI art"],
	["name", "Muubii"],
	["note", "with AI-assisted pixel art & code (Claude)"],
	["gap"],
	["role", "Environment art"],
	["name", "EPIC RPG World – Ancient Ruins"],
	["note", "by RafaelMatos"],
	["gap"],
	["role", "Title font"],
	["name", "Zen Masters"],
	["note", "by Iconian Fonts – Daniel Zadorozny (free for non-commercial use)"],
	["gap"],
	["role", "Music"],
	["name", "Petals Over the Old Sanctuary"],
	["note", "original track composed for Lotus Blade"],
	["gap"],
	["role", "Made with"],
	["name", "Godot Engine"],
	["gap"],
	["role", "Special thanks"],
	["name", "Everyone who plays this"],
	["gap"], ["gap"],
	["end", "Thank you for playing"],
]

const SCROLL_SPEED := 45.0      # pixels per second
const FAST_MULTIPLIER := 5.0

var _scroll: VBoxContainer
var _done := false

func _ready():
	# background art, darkened
	var bg := TextureRect.new()
	bg.texture = load("res://assets/background.jpeg")
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	bg.modulate = Color(0.45, 0.42, 0.48)
	add_child(bg)
	var shade := ColorRect.new()
	shade.color = Color(0, 0, 0, 0.45)
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(shade)

	# falling petals
	var petals := CPUParticles2D.new()
	petals.texture = load("res://assets/fx/petal.png")
	petals.amount = 60
	petals.lifetime = 12.0
	petals.preprocess = 12.0
	petals.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	petals.emission_rect_extents = Vector2(700, 10)
	petals.position = Vector2(576, -20)
	petals.direction = Vector2(0.5, 1)
	petals.spread = 20.0
	petals.gravity = Vector2(8, 14)
	petals.initial_velocity_min = 20.0
	petals.initial_velocity_max = 40.0
	petals.angular_velocity_min = -90.0
	petals.angular_velocity_max = 90.0
	petals.scale_amount_min = 1.5
	petals.scale_amount_max = 2.5
	add_child(petals)

	# the scrolling column
	_scroll = VBoxContainer.new()
	_scroll.add_theme_constant_override("separation", 6)
	_scroll.alignment = BoxContainer.ALIGNMENT_BEGIN
	add_child(_scroll)
	for c in CREDITS:
		_scroll.add_child(_make_line(c))
	_scroll.size.x = get_viewport_rect().size.x
	_scroll.position = Vector2(0, get_viewport_rect().size.y + 20)

	var back := UI.button("Back", 18, 120)
	back.position = Vector2(24, 20)
	back.pressed.connect(_back)
	add_child(back)
	var hint := UI.label("Hold Space to speed up  ·  Esc to go back", 14, Color(1, 1, 1, 0.5))
	hint.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	hint.position = get_viewport_rect().size - Vector2(380, 34)
	add_child(hint)

func _make_line(c: Array) -> Control:
	match c[0]:
		"title":
			var l := UI.label(c[1], 72, UI.WHITE, true)
			l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			return l
		"role":
			var l := UI.label(c[1].to_upper(), 16, UI.PINK)
			l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			return l
		"name":
			var l := UI.label(c[1], 28, UI.WHITE)
			l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			return l
		"note":
			var l := UI.label(c[1], 15, Color(1, 1, 1, 0.6))
			l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			return l
		"end":
			var box := VBoxContainer.new()
			box.add_theme_constant_override("separation", 10)
			var icon := TextureRect.new()
			icon.texture = load("res://assets/fx/lotus_hairpin.png")
			icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			icon.custom_minimum_size = Vector2(64, 64)
			icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			box.add_child(icon)
			var l := UI.label(c[1], 34, UI.WHITE, true)
			l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			box.add_child(l)
			box.set_meta("is_end", true)
			return box
	var gap := Control.new()
	gap.custom_minimum_size = Vector2(0, 40)
	return gap

func _process(delta):
	if _done:
		return
	var fast := Input.is_action_pressed("advance_dialog") or Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)
	_scroll.position.y -= SCROLL_SPEED * delta * (FAST_MULTIPLIER if fast else 1.0)
	# stop when the last line ("Thank you for playing") reaches the middle of the screen
	var last: Control = _scroll.get_child(_scroll.get_child_count() - 1)
	var last_center := _scroll.position.y + last.position.y + last.size.y / 2
	if last_center <= get_viewport_rect().size.y / 2:
		_done = true

func _unhandled_input(event):
	if event.is_action_pressed("ui_cancel"):
		_back()

func _back():
	get_tree().change_scene_to_file("res://main-menu/main-menu.tscn")

# kept so the old Back button signal in the scene still works
func _on_back_home_pressed() -> void:
	_back()
