extends StaticBody2D
## Lotus Shrine. Press E to relight it once the ash creatures guarding it are gone.
## Lit shrines heal Kai, become checkpoints, and weaken the ash seal.

signal lit_up(shrine)

@export var shrine_name := "Shrine"
## Enemies in this group must be defeated before the shrine can be lit.
@export var guard_group := ""
@export var talk_range := 40.0

var lit := false
var _sprite: Sprite2D
var _glow: Sprite2D
var _prompt: Label

func _ready():
	add_to_group("interactable")
	add_to_group("lotus_shrine")
	var shadow := Sprite2D.new()
	shadow.texture = load("res://assets/fx/shadow.png")
	shadow.scale = Vector2(2.0, 1.6)
	add_child(shadow)
	_glow = Sprite2D.new()
	_glow.texture = load("res://assets/fx/glow.png")
	_glow.modulate = Color(1, 0.55, 0.85, 0.0)
	_glow.position = Vector2(0, -50)
	var m := CanvasItemMaterial.new(); m.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_glow.material = m
	add_child(_glow)
	_sprite = Sprite2D.new()
	_sprite.texture = load("res://assets/props/lotus_shrine.png")
	_sprite.hframes = 2
	_sprite.offset = Vector2(0, -22)
	_sprite.scale = Vector2(1.5, 1.5)
	add_child(_sprite)
	var cs := CollisionShape2D.new()
	var sh := RectangleShape2D.new(); sh.size = Vector2(30, 10)
	cs.shape = sh
	cs.position = Vector2(0, -6)
	add_child(cs)
	_prompt = Label.new()
	_prompt.text = "E"
	_prompt.add_theme_font_size_override("font_size", 8)
	_prompt.add_theme_color_override("font_color", Color(1, 0.92, 0.96))
	_prompt.add_theme_color_override("font_outline_color", Color(0.15, 0.08, 0.12))
	_prompt.add_theme_constant_override("outline_size", 3)
	_prompt.position = Vector2(-3, -84)
	_prompt.visible = false
	add_child(_prompt)

func _process(_delta):
	var p = get_tree().get_first_node_in_group("player")
	_prompt.visible = not lit and p != null and not DialogManager.is_dialog_active \
		and global_position.distance_to(p.global_position) < talk_range
	if lit:
		_glow.modulate.a = 0.5 + sin(Time.get_ticks_msec() / 400.0) * 0.12

func guards_left() -> int:
	if guard_group == "":
		return 0
	var n := 0
	for e in get_tree().get_nodes_in_group(guard_group):
		if is_instance_valid(e) and (not e.has_method("is_alive") or e.is_alive()):
			n += 1
	return n

func interact(_by):
	if lit or DialogManager.is_dialog_active:
		return
	var left := guards_left()
	if left > 0:
		var lines: Array[String] = [
			"The lotus is buried in cold ash. It won't take the flame.",
			"Ash creatures still prowl nearby. (%d left)" % left,
		]
		DialogManager.start_dialog(global_position, lines, shrine_name)
		return
	light()

func light():
	lit = true
	_sprite.frame = 1
	_sprite.scale = Vector2(1.8, 1.2)
	var t := create_tween()
	t.tween_property(_sprite, "scale", Vector2(1.5, 1.5), 0.4).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.parallel().tween_property(_glow, "modulate:a", 0.6, 0.6)
	var burst := CPUParticles2D.new()
	burst.position = Vector2(0, -40)
	burst.one_shot = true
	burst.explosiveness = 0.9
	burst.amount = 36
	burst.lifetime = 1.6
	burst.texture = load("res://assets/fx/petal.png")
	burst.spread = 180.0
	burst.initial_velocity_min = 40.0
	burst.initial_velocity_max = 110.0
	burst.gravity = Vector2(0, 40)
	burst.angular_velocity_min = -180.0
	burst.angular_velocity_max = 180.0
	burst.z_index = 20
	add_child(burst)
	burst.emitting = true
	lit_up.emit(self)
