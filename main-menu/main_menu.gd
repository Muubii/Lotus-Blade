extends Control

func _on_new_game_pressed() -> void:
	# The tutorial map uses the "EPIC RPG World - Ancient Ruins" pack.
	if not DirAccess.dir_exists_absolute("res://RafaelMatos/asset packs/EPIC RPG World - Ancient Ruins"):
		OS.alert("The Ancient Ruins asset pack is missing.\n\nCopy the 'RafaelMatos' folder from Godot-Ancient_Ruins_V2_3.zip into the project root (next to project.godot), then reopen Godot.", "Lotus Blade")
		return
	get_tree().change_scene_to_file("res://Scene/Levels/Tutorial/tutorial.tscn")



func _on_settings_pressed() -> void:
	print("start sett")



func _on_credits_pressed() -> void:
	get_tree().change_scene_to_file("res://Scene/Credits/credits.tscn")


#func _on_exit_pressed() -> void:
	#get_tree().quit()
