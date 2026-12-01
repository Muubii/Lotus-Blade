extends StaticBody2D
## Readable signpost. Press E nearby.

@export_multiline var text := "North — Training Meadow"
@export var talk_range := 34.0

var _prompt: Label

func _ready():
	add_to_group("interactable")
	_prompt = Label.new()
	_prompt.text = "E"
	_prompt.add_theme_font_size_override("font_size", 8)
	_prompt.add_theme_color_override("font_color", Color(1, 0.92, 0.96))
	_prompt.add_theme_color_override("font_outline_color", Color(0.15, 0.08, 0.12))
	_prompt.add_theme_constant_override("outline_size", 3)
	_prompt.position = Vector2(-3, -44)
	_prompt.visible = false
	add_child(_prompt)

func _process(_delta):
	var p = get_tree().get_first_node_in_group("player")
	_prompt.visible = p != null and not DialogManager.is_dialog_active \
		and global_position.distance_to(p.global_position) < talk_range

func interact(_by):
	var lines: Array[String] = []
	for l in text.split("\n"):
		lines.append(l)
	DialogManager.start_dialog(global_position, lines, "Sign")
