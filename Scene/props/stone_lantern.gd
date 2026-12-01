extends StaticBody2D
## Stone lantern with a soft flickering glow.

@onready var glow: Sprite2D = $Glow

func _ready():
	var mat := CanvasItemMaterial.new()
	mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	glow.material = mat
	var t := create_tween().set_loops()
	var base := glow.modulate.a
	t.tween_property(glow, "modulate:a", base * 0.6, randf_range(0.8, 1.4))
	t.tween_property(glow, "modulate:a", base, randf_range(0.8, 1.4))
