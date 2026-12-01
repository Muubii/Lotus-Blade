extends Node
## Player settings: volumes, text speed, screen shake, fullscreen.
## Saved to user://settings.cfg and applied on start.

signal changed

const SAVE_PATH := "user://settings.cfg"
const TEXT_SPEEDS := ["Slow", "Normal", "Fast"]
const TEXT_SPEED_FACTOR := [1.8, 1.0, 0.45]   # multiplier on the time per letter

var master_volume := 0.8
var music_volume := 0.7
var sfx_volume := 0.8
var text_speed := 1          # index into TEXT_SPEEDS
var screen_shake := true
var fullscreen := false

## Use this instead of the global name, so it also works without an autoload:
##   const GS = preload("res://singleton/GameSettings.gd")
##   GS.of(self).music_volume
static func of(node: Node) -> Node:
	var root := node.get_tree().root
	var gs := root.get_node_or_null("GameSettings")
	if gs == null:
		gs = load("res://singleton/GameSettings.gd").new()
		gs.name = "GameSettings"
		root.add_child.call_deferred(gs)
	return gs

func _init():
	load_settings()

func _ready():
	process_mode = Node.PROCESS_MODE_ALWAYS
	_ensure_bus("Music")
	_ensure_bus("SFX")
	apply()

func _ensure_bus(bus_name: String):
	if AudioServer.get_bus_index(bus_name) == -1:
		AudioServer.add_bus()
		var i := AudioServer.bus_count - 1
		AudioServer.set_bus_name(i, bus_name)
		AudioServer.set_bus_send(i, "Master")

func _set_bus_volume(bus_name: String, value: float):
	var i := AudioServer.get_bus_index(bus_name)
	if i == -1:
		return
	AudioServer.set_bus_mute(i, value <= 0.001)
	AudioServer.set_bus_volume_db(i, linear_to_db(max(value, 0.001)))

func apply():
	_set_bus_volume("Master", master_volume)
	_set_bus_volume("Music", music_volume)
	_set_bus_volume("SFX", sfx_volume)
	# background music: route to the Music bus and stop it fading with distance
	var music = get_node_or_null("/root/BgMusic")
	if music:
		music.bus = "Music"
		if music is AudioStreamPlayer2D:
			music.max_distance = 100000.0
			music.attenuation = 0.0
			music.panning_strength = 0.0
	var mode := DisplayServer.WINDOW_MODE_FULLSCREEN if fullscreen else DisplayServer.WINDOW_MODE_WINDOWED
	if DisplayServer.window_get_mode() != mode:
		DisplayServer.window_set_mode(mode)
	changed.emit()

func text_speed_factor() -> float:
	return TEXT_SPEED_FACTOR[clamp(text_speed, 0, 2)]

func save_settings():
	var cfg := ConfigFile.new()
	cfg.set_value("audio", "master", master_volume)
	cfg.set_value("audio", "music", music_volume)
	cfg.set_value("audio", "sfx", sfx_volume)
	cfg.set_value("game", "text_speed", text_speed)
	cfg.set_value("game", "screen_shake", screen_shake)
	cfg.set_value("video", "fullscreen", fullscreen)
	cfg.save(SAVE_PATH)

func load_settings():
	var cfg := ConfigFile.new()
	if cfg.load(SAVE_PATH) != OK:
		return
	master_volume = cfg.get_value("audio", "master", master_volume)
	music_volume = cfg.get_value("audio", "music", music_volume)
	sfx_volume = cfg.get_value("audio", "sfx", sfx_volume)
	text_speed = cfg.get_value("game", "text_speed", text_speed)
	screen_shake = cfg.get_value("game", "screen_shake", screen_shake)
	fullscreen = cfg.get_value("video", "fullscreen", fullscreen)
