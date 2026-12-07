extends StaticBody2D
## Wall of ash thorns sealing a path. burn() opens it, raise() closes it again.

@export var width := 256.0
@export var closed := true

var _shape: CollisionShape2D
var _sprites: Array = []
var _t := 0.0

func _ready():
	collision_layer = 1
	var tex: Texture2D = load("res://assets/props/ash_thorns.png")
	var n := int(ceil(width / 24.0))
	for i in n:
		var s := Sprite2D.new()
		s.texture = tex
		s.hframes = 2
		s.frame = i % 2
		s.flip_h = i % 3 == 0
		s.offset = Vector2(0, -22)
		s.scale = Vector2(1.2, 1.2) * randf_range(0.9, 1.15)
		s.position = Vector2(-width / 2 + 12 + i * 24, randf_range(-4, 4))
		add_child(s)
		_sprites.append(s)
	_shape = CollisionShape2D.new()
	var sh := RectangleShape2D.new()
	sh.size = Vector2(width, 22)
	_shape.shape = sh
	_shape.position = Vector2(0, -8)
	add_child(_shape)
	if not closed:
		_set_open_now()

func _process(delta):
	_t += delta
	for i in _sprites.size():
		_sprites[i].frame = (i + int(_t * 2)) % 2

func burn():
	closed = false
	_shape.set_deferred("disabled", true)
	var i := 0
	for s in _sprites:
		var t: Tween = s.create_tween()
		t.tween_interval(i * 0.05)
		t.tween_property(s, "modulate", Color(2.2, 1.0, 1.9), 0.3)
		t.tween_property(s, "modulate:a", 0.0, 0.6)
		t.parallel().tween_property(s, "scale:y", 0.2, 0.6)
		i += 1
	var p := CPUParticles2D.new()
	p.one_shot = true
	p.explosiveness = 0.6
	p.amount = 60
	p.lifetime = 1.5
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	p.emission_rect_extents = Vector2(width / 2, 10)
	p.position = Vector2(0, -20)
	p.texture = load("res://assets/fx/petal.png")
	p.gravity = Vector2(0, -30)
	p.initial_velocity_max = 30.0
	p.z_index = 20
	add_child(p)
	p.emitting = true

func raise():
	closed = true
	_shape.set_deferred("disabled", false)
	for s in _sprites:
		s.modulate = Color(1, 1, 1, 0)
		s.scale.y = 0.2
		var t: Tween = s.create_tween()
		t.tween_property(s, "modulate:a", 1.0, 0.4)
		t.parallel().tween_property(s, "scale:y", 1.2, 0.4).set_trans(Tween.TRANS_BACK)

func _set_open_now():
	_shape.disabled = true
	for s in _sprites:
		s.modulate.a = 0.0
