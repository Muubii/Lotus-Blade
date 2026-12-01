extends CharacterBody2D
## Old sage who explains the basics. Press E nearby to talk.

signal talked

@export var dialog_lines: Array[String] = [
	"Ah... you're finally awake.",
	"These ruins were a sanctuary once. Now the stone guardians wander without a master.",
	"Your blade still remembers the old forms. Show me.",
	"Two golems stir in the eastern garden. Put them back to sleep.",
	"Then the portal will open for you. Go, young one.",
]
## Said when the player talks to the sage before finishing the dummies.
@export var early_lines: Array[String] = [
	"Hm? Not yet, young one.",
	"Warm up first. Break those training dummies, then come back to me.",
]
@export var talk_range := 40.0

## Conversations as DialogManager entries ({name, portrait, text}); the level fills these in.
## If empty, the plain dialog_lines / early_lines above are used.
var early_conversation: Array = []
var main_conversation: Array = []

var ready_to_teach := false  ## set by the level when the player may get the real talk

const PORTRAIT = preload("res://assets/characters/sage/portrait.png")

var _prompt: Label
var _talking := false

func _ready():
	add_to_group("interactable")
	_prompt = Label.new()
	_prompt.text = "E"
	_prompt.add_theme_font_size_override("font_size", 8)
	_prompt.add_theme_color_override("font_color", Color(1, 0.92, 0.96))
	_prompt.add_theme_color_override("font_outline_color", Color(0.15, 0.08, 0.12))
	_prompt.add_theme_constant_override("outline_size", 3)
	_prompt.position = Vector2(-3, -66)
	_prompt.visible = false
	add_child(_prompt)
	DialogManager.dialog_finished.connect(_on_dialog_finished)

func _process(_delta):
	var p = get_tree().get_first_node_in_group("player")
	_prompt.visible = p != null and not _talking and global_position.distance_to(p.global_position) < talk_range
	if _prompt.visible:
		_prompt.position.y = -66 + sin(Time.get_ticks_msec() / 200.0) * 1.5

func interact(_by):
	if _talking or DialogManager.is_dialog_active:
		return
	_talking = true
	var conv: Array = main_conversation if ready_to_teach else early_conversation
	if conv.is_empty():
		DialogManager.start_dialog(global_position, dialog_lines if ready_to_teach else early_lines, "Elder Moku", PORTRAIT)
	else:
		DialogManager.play(conv)

func _on_dialog_finished():
	if _talking:
		_talking = false
		if ready_to_teach:
			talked.emit()
