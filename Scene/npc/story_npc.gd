extends CharacterBody2D
## Generic talkable NPC. The level sets `conversation` (DialogManager entries) and
## optionally `repeat_conversation` for later talks.

signal talked

@export var talk_range := 40.0
@export var prompt_height := -66.0

var conversation: Array = []
var repeat_conversation: Array = []
var times_talked := 0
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
	_prompt.position = Vector2(-3, prompt_height)
	_prompt.visible = false
	add_child(_prompt)
	DialogManager.dialog_finished.connect(_on_dialog_finished)

func _process(_delta):
	var p = get_tree().get_first_node_in_group("player")
	_prompt.visible = p != null and not _talking and not DialogManager.is_dialog_active \
		and global_position.distance_to(p.global_position) < talk_range
	if _prompt.visible:
		_prompt.position.y = prompt_height + sin(Time.get_ticks_msec() / 200.0) * 1.5

func interact(_by):
	if _talking or DialogManager.is_dialog_active:
		return
	var conv: Array = conversation if times_talked == 0 or repeat_conversation.is_empty() else repeat_conversation
	if conv.is_empty():
		return
	_talking = true
	DialogManager.play(conv)

func _on_dialog_finished():
	if _talking:
		_talking = false
		times_talked += 1
		talked.emit()
