extends CharacterBody2D
## Ash Wisp: a small floating ember. Hovers, then winds up and darts at the player.
## Dash (Shift) through it or step aside, then punish while it recovers.

signal died

const FX = preload("res://Scene/enemy/enemy_fx.gd")

@export var max_health := 30
@export var speed := 60.0
@export var aggro_range := 170.0
@export var dash_speed := 300.0
@export var contact_damage := 8
@export var heal_drop_chance := 0.3
@export var active := true

var health: int
var _state := "idle"     # idle / chase / windup / dash / recover / dead
var _timer := 0.0
var _dash_dir := Vector2.ZERO
var _knockback := Vector2.ZERO
var _home := Vector2.ZERO
var _t := 0.0
var _player: Node2D
var _sprite: Sprite2D
var _hit_this_dash := false

func _ready():
	health = max_health
	add_to_group("damageable")
	add_to_group("enemy")
	_home = global_position
	_t = randf() * 10.0
	collision_layer = 0
	collision_mask = 1
	motion_mode = CharacterBody2D.MOTION_MODE_FLOATING
	var shadow := Sprite2D.new()
	shadow.texture = load("res://assets/fx/shadow.png")
	shadow.scale = Vector2(0.8, 0.8)
	shadow.modulate = Color(1, 1, 1, 0.5)
	add_child(shadow)
	_sprite = Sprite2D.new()
	_sprite.texture = load("res://assets/enemies/ash_wisp.png")
	_sprite.hframes = 4
	_sprite.offset = Vector2(0, -22)
	_sprite.scale = Vector2(1.5, 1.5)
	add_child(_sprite)
	var glow := Sprite2D.new()
	glow.texture = load("res://assets/fx/glow.png")
	glow.modulate = Color(0.9, 0.4, 0.85, 0.35)
	glow.scale = Vector2(0.6, 0.6)
	glow.position = Vector2(0, -30)
	var m := CanvasItemMaterial.new(); m.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	glow.material = m
	add_child(glow)
	var cs := CollisionShape2D.new()
	var sh := CircleShape2D.new(); sh.radius = 5.0
	cs.shape = sh
	add_child(cs)

func _physics_process(delta):
	if _state == "dead":
		return
	_t += delta
	_sprite.frame = int(_t * 8) % 4
	if _player == null or not is_instance_valid(_player):
		_player = get_tree().get_first_node_in_group("player")
	var bob := sin(_t * 3.0) * 3.0
	velocity = _knockback
	_knockback = _knockback.move_toward(Vector2.ZERO, 500 * delta)
	_timer -= delta
	var to_player := Vector2.ZERO
	var dist := INF
	if _player:
		to_player = _player.global_position - global_position
		dist = to_player.length()
	match _state:
		"idle", "chase":
			_sprite.position = Vector2(0, bob)
			if active and dist < aggro_range:
				_state = "chase"
				if dist > 80:
					velocity += to_player.normalized() * speed
				elif _timer <= 0.0:
					_state = "windup"
					_timer = 0.5
			else:
				_state = "idle"
				var to_home := _home + Vector2(sin(_t * 0.7) * 24, cos(_t * 0.5) * 12) - global_position
				velocity += to_home.limit_length(1.0) * speed * 0.5 * clamp(to_home.length() / 20.0, 0, 1)
		"windup":
			# shiver + glow brighter so the player can read the attack
			_sprite.position = Vector2(randf_range(-1.5, 1.5), bob)
			_sprite.modulate = Color(1.6, 1.1, 1.5)
			if _timer <= 0.0:
				_sprite.modulate = Color.WHITE
				_dash_dir = to_player.normalized() if dist < INF else Vector2.DOWN
				_state = "dash"
				_timer = 0.38
				_hit_this_dash = false
		"dash":
			velocity += _dash_dir * dash_speed
			_spawn_trail()
			if not _hit_this_dash and _player and dist < 18 and _player.has_method("take_damage"):
				_hit_this_dash = true
				_player.take_damage(contact_damage, _dash_dir)
			if _timer <= 0.0:
				_state = "recover"
				_timer = 0.9
		"recover":
			_sprite.position = Vector2(0, bob * 0.3)
			_sprite.modulate = Color(0.75, 0.72, 0.8)
			if _timer <= 0.0:
				_sprite.modulate = Color.WHITE
				_state = "idle"
				_timer = randf_range(0.6, 1.2)
	move_and_slide()
	if _state == "dash" and get_slide_collision_count() > 0:
		_state = "recover"
		_timer = 0.9

func _spawn_trail():
	var g := Sprite2D.new()
	g.texture = _sprite.texture
	g.hframes = 4
	g.frame = _sprite.frame
	g.offset = _sprite.offset
	g.scale = _sprite.scale
	g.global_position = global_position
	g.modulate = Color(0.9, 0.5, 0.9, 0.45)
	get_parent().add_child(g)
	var t := g.create_tween()
	t.tween_property(g, "modulate:a", 0.0, 0.2)
	t.tween_callback(g.queue_free)

func take_damage(amount: int, from_dir: Vector2 = Vector2.ZERO):
	if _state == "dead":
		return
	health -= amount
	FX.pop_text(self, str(amount), Color(1, 0.85, 0.93), -48)
	FX.flash(_sprite)
	_knockback = from_dir.normalized() * 220.0
	if _state in ["windup", "dash"]:
		_state = "recover"   # hitting a wisp cancels its attack
		_timer = 0.5
	if health <= 0:
		_die()

func _die():
	_state = "dead"
	remove_from_group("damageable")
	remove_from_group("enemy")
	FX.death_puff(global_position + Vector2(0, -22), get_parent())
	FX.maybe_drop_heal(global_position, get_parent(), heal_drop_chance)
	died.emit()
	queue_free()

func is_alive() -> bool:
	return _state != "dead"
