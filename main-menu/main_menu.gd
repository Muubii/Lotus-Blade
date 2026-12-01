extends Control

const UI = preload("res://Scene/UI/ui_kit.gd")

func _ready() -> void:
	# loads saved settings (volume, fullscreen...) as soon as the game starts
	preload("res://singleton/GameSettings.gd").of(self)
	get_tree().paused = false
	DialogManager.close()   # never show a leftover dialog on the menu
	_style_menu()

## Gives the buttons the same black / white / pink look as the rest of the game,
## adds a Quit button and falling petals.
func _style_menu():
	var box: VBoxContainer = $VBoxContainer
	var quit := Button.new()
	quit.name = "Quit"
	quit.text = "Quit"
	quit.size_flags_vertical = Control.SIZE_EXPAND_FILL
	quit.pressed.connect(func(): get_tree().quit())
	box.add_child(quit)
	box.offset_bottom += 60
	for b in box.get_children():
		if b is Button:
			b.add_theme_font_size_override("font_size", 28)
			b.add_theme_color_override("font_color", Color.WHITE)
			for c in ["font_hover_color", "font_focus_color", "font_pressed_color"]:
				b.add_theme_color_override(c, UI.PINK)
			var normal := UI.frame(2, Color(0, 0, 0, 0.72))
			var hover := UI.frame(3, Color(0.12, 0.05, 0.1, 0.85), UI.PINK)
			b.add_theme_stylebox_override("normal", normal)
			b.add_theme_stylebox_override("hover", hover)
			b.add_theme_stylebox_override("focus", hover)
			b.add_theme_stylebox_override("pressed", UI.frame(3, Color(0.2, 0.08, 0.15, 0.9), UI.PINK))
			if UI.font():
				b.add_theme_font_override("font", UI.font())
	var title: Label = $Label
	title.add_theme_color_override("font_outline_color", Color(0.12, 0.05, 0.1))
	title.add_theme_constant_override("outline_size", 10)
	# soft falling petals over the background
	var petals := CPUParticles2D.new()
	petals.texture = load("res://assets/fx/petal.png")
	petals.amount = 45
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
	move_child(petals, 1)   # above the background, below the buttons
	$"VBoxContainer/New-Game".grab_focus()

func _on_new_game_pressed() -> void:
	# The tutorial map uses the "EPIC RPG World - Ancient Ruins" pack.
	if not DirAccess.dir_exists_absolute("res://RafaelMatos/asset packs/EPIC RPG World - Ancient Ruins"):
		OS.alert("The Ancient Ruins asset pack is missing.\n\nCopy the 'RafaelMatos' folder from Godot-Ancient_Ruins_V2_3.zip into the project root (next to project.godot), then reopen Godot.", "Lotus Blade")
		return
	get_tree().change_scene_to_file("res://Scene/Levels/Tutorial/tutorial.tscn")



func _on_settings_pressed() -> void:
	var settings = preload("res://Scene/UI/settings_menu.gd").new()
	settings.closed.connect(func(): $VBoxContainer/Settings.grab_focus())
	add_child(settings)



func _on_credits_pressed() -> void:
	get_tree().change_scene_to_file("res://Scene/Credits/credits.tscn")


#func _on_exit_pressed() -> void:
	#get_tree().quit()

# old signal connection from the scene; New game is handled by _on_new_game_pressed
func _on_start_pressed() -> void:
	pass
