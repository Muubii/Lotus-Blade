extends StaticBody2D
## Straw training dummy. Wobbles when hit; "breaks" after enough hits.

signal broken

@export var hits_to_break := 3

var hits := 0
@onready var sprite: Sprite2D = $Sprite2D

func _ready():
	add_to_group("damageable")

func take_damage(_amount: int, from_dir: Vector2 = Vector2.ZERO):
	if hits >= hits_to_break:
		return
	hits += 1
	_pop_number(str(hits) + "/" + str(hits_to_break))
	var side := 1.0 if from_dir.x >= 0 else -1.0
	var t := create_tween()
	sprite.modulate = Color(2, 1.7, 1.8)
	t.tween_property(sprite, "rotation", 0.35 * side, 0.06)
	t.parallel().tween_property(sprite, "modulate", Color.WHITE, 0.15)
	t.tween_property(sprite, "rotation", -0.18 * side, 0.1)
	t.tween_property(sprite, "rotation", 0.0, 0.12)
	if hits >= hits_to_break:
		remove_from_group("damageable")
		t.tween_property(sprite, "modulate", Color(0.6, 0.55, 0.5, 0.7), 0.3)
		broken.emit()

func _pop_number(text: String):
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", 8)
	l.add_theme_color_override("font_color", Color(1, 0.85, 0.92))
	l.add_theme_color_override("font_outline_color", Color(0.15, 0.08, 0.12))
	l.add_theme_constant_override("outline_size", 3)
	l.position = Vector2(-10, -46)
	add_child(l)
	var t := create_tween()
	t.tween_property(l, "position:y", -62.0, 0.6)
	t.parallel().tween_property(l, "modulate:a", 0.0, 0.6)
	t.tween_callback(l.queue_free)
