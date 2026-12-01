extends RefCounted
## Shared look for menus: black boxes, white borders, pink accents (matches the dialog box).
## Use with: const UI = preload("res://Scene/UI/ui_kit.gd")

const PINK := Color(0.95, 0.62, 0.8)
const WHITE := Color(1, 1, 1)

static func font() -> Font:
	if ResourceLoader.exists("res://assets/font/ZEN.TTF"):
		return load("res://assets/font/ZEN.TTF")
	return null

static func frame(border := 3, bg := Color(0, 0, 0, 0.94), border_color := WHITE) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border_color
	sb.set_border_width_all(border)
	sb.set_corner_radius_all(2)
	return sb

static func label(text: String, size := 20, color := WHITE, use_title_font := false) -> Label:
	var l := Label.new()
	l.text = text
	if use_title_font and font():
		l.add_theme_font_override("font", font())
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	return l

static func button(text: String, size := 22, min_width := 220.0) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(min_width, 46)
	b.focus_mode = Control.FOCUS_ALL
	b.add_theme_font_size_override("font_size", size)
	b.add_theme_color_override("font_color", WHITE)
	b.add_theme_color_override("font_hover_color", PINK)
	b.add_theme_color_override("font_focus_color", PINK)
	b.add_theme_color_override("font_pressed_color", PINK)
	var normal := frame(2)
	var hover := frame(3, Color(0.1, 0.05, 0.09, 0.96), PINK)
	b.add_theme_stylebox_override("normal", normal)
	b.add_theme_stylebox_override("hover", hover)
	b.add_theme_stylebox_override("focus", hover)
	b.add_theme_stylebox_override("pressed", frame(3, Color(0.2, 0.08, 0.15), PINK))
	return b

static func style_slider(s: HSlider):
	var track := StyleBoxFlat.new()
	track.bg_color = Color(1, 1, 1, 0.25)
	track.content_margin_top = 3; track.content_margin_bottom = 3
	var fill := StyleBoxFlat.new()
	fill.bg_color = PINK
	fill.content_margin_top = 3; fill.content_margin_bottom = 3
	s.add_theme_stylebox_override("slider", track)
	s.add_theme_stylebox_override("grabber_area", fill)
	s.add_theme_stylebox_override("grabber_area_highlight", fill)
