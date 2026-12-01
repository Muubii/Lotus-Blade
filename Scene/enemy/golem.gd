extends CharacterBody2D
## Simple melee enemy for the ERW Stone Golem (or any scene whose AnimatedSprite2D
## has idle / run / attack / hurt / death animations).

signal died

@export var max_health := 90
@export var speed := 45.0
@export var aggro_range := 150.0
@export var attack_range := 38.0
@export var attack_damage := 12
@export var attack_cooldown := 1.2
@export var active := true            ## inactive enemies just idle (tutorial wakes them up)
@export var sprite_faces_right := true

var health: int
var _sprite: AnimatedSprite2D
var _player: Node2D
var _state := "idle"                   # idle / chase / attack / hurt / dead
var _cooldown := 0.0
var _knockback := Vector2.ZERO
var _bar: ProgressBar

func _ready():
	health = max_health
	add_to_group("damageable")
	add_to_group("enemy")
	for c in get_children():
		if c is AnimatedSprite2D:
			_sprite = c
			break
	_sprite.animation_finished.connect(_on_animation_finished)
	_sprite.frame_changed.connect(_on_frame_changed)
	_make_health_bar()

func _make_health_bar():
	_bar = ProgressBar.new()
	_bar.show_percentage = false
	_bar.max_value = max_health
	_bar.value = health
	_bar.size = Vector2(28, 4)
	_bar.position = Vector2(-14, -70)
	var bg := StyleBoxFlat.new(); bg.bg_color = Color(0.1, 0.07, 0.1, 0.8)
	var fg := StyleBoxFlat.new(); fg.bg_color = Color(0.86, 0.42, 0.6)
	_bar.add_theme_stylebox_override("background", bg)
	_bar.add_theme_stylebox_override("fill", fg)
	_bar.visible = false
	add_child(_bar)

func _physics_process(delta):
	if _state == "dead":
		return
	_cooldown = max(0.0, _cooldown - delta)
	if _player == null or not is_instance_valid(_player):
		_player = get_tree().get_first_node_in_group("player")
	velocity = _knockback
	_knockback = _knockback.move_toward(Vector2.ZERO, 600 * delta)

	if active and _player and _state in ["idle", "chase"]:
		var to_player := _player.global_position - global_position
		var dist := to_player.length()
		if dist <= attack_range and _cooldown <= 0.0:
			_start_attack(to_player)
		elif dist <= aggro_range and dist > attack_range * 0.8:
			_state = "chase"
			velocity += to_player.normalized() * speed
			_face(to_player.x)
			_sprite.play("run")
		else:
			_state = "idle"
			_sprite.play("idle")
	move_and_slide()

func _face(dx: float):
	if abs(dx) > 1.0:
		_sprite.flip_h = (dx < 0) == sprite_faces_right

func _start_attack(to_player: Vector2):
	_state = "attack"
	_face(to_player.x)
	_sprite.play("attack")

## The slam lands on frame 3 of the attack animation.
func _on_frame_changed():
	if _state == "attack" and _sprite.animation == "attack" and _sprite.frame == 3:
		if _player and is_instance_valid(_player):
			var d := _player.global_position - global_position
			if d.length() <= attack_range + 12 and _player.has_method("take_damage"):
				_player.take_damage(attack_damage, d)

func take_damage(amount: int, from_dir: Vector2 = Vector2.ZERO):
	if _state == "dead":
		return
	active = true  # hitting a sleeping golem wakes it up
	health -= amount
	_bar.visible = true
	_bar.value = health
	_knockback = from_dir.normalized() * 140.0
	_flash()
	if health <= 0:
		_die()
	else:
		_state = "hurt"
		_sprite.play("hurt")

func _flash():
	_sprite.modulate = Color(2.2, 1.6, 1.9)
	create_tween().tween_property(_sprite, "modulate", Color.WHITE, 0.18)

func _die():
	_state = "dead"
	_bar.visible = false
	remove_from_group("damageable")
	$CollisionShape2D.set_deferred("disabled", true)
	_sprite.play("death")
	died.emit()

func _on_animation_finished():
	match _sprite.animation:
		"attack":
			_cooldown = attack_cooldown
			_state = "idle"
		"hurt":
			_state = "idle"
		"death":
			var t := create_tween()
			t.tween_property(self, "modulate:a", 0.0, 0.6)
			t.tween_callback(queue_free)
