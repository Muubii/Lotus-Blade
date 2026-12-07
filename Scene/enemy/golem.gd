extends CharacterBody2D
## Simple melee enemy for the ERW Stone Golem (or any scene whose AnimatedSprite2D
## has idle / run / attack / hurt / death animations).

signal died

const FX = preload("res://Scene/enemy/enemy_fx.gd")

@export var max_health := 90
@export var speed := 45.0
@export var aggro_range := 150.0
@export var attack_range := 38.0
@export var attack_damage := 12
@export var attack_cooldown := 1.2
@export var active := true            ## inactive enemies just idle (tutorial wakes them up)
@export var sprite_faces_right := true
@export var heal_drop_chance := 0.0   ## chance to drop a lotus bud on death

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
	# keep some space between guardians so they don't stack on top of each other
	for other in get_tree().get_nodes_in_group("enemy"):
		if other != self and is_instance_valid(other):
			var away: Vector2 = global_position - other.global_position
			if away.length() < 46.0 and away.length() > 0.01:
				velocity += away.normalized() * (46.0 - away.length()) * 6.0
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
	if _state == "attack" and _sprite.animation == "attack" and _sprite.frame == 0:
		# warn the player: brief pink glow while the arms go up
		_sprite.modulate = Color(1.5, 1.05, 1.3)
		create_tween().tween_property(_sprite, "modulate", Color.WHITE, 0.3)
	if _state == "attack" and _sprite.animation == "attack" and _sprite.frame == 3:
		if _player and is_instance_valid(_player):
			var d := _player.global_position - global_position
			if d.length() <= attack_range + 12 and _player.has_method("take_damage"):
				_player.take_damage(attack_damage, d)

func take_damage(amount: int, from_dir: Vector2 = Vector2.ZERO):
	if _state == "dead":
		return
	if not active:
		# dormant guardians are still sealed: the blade just bounces off
		_pop_text("...", Color(0.75, 0.75, 0.8))
		var t := create_tween()
		t.tween_property(_sprite, "position:x", 2.0, 0.04)
		t.tween_property(_sprite, "position:x", -2.0, 0.04)
		t.tween_property(_sprite, "position:x", 0.0, 0.04)
		return
	health -= amount
	_pop_text(str(amount), Color(1, 0.85, 0.93) if amount < 30 else Color(1, 0.55, 0.8))
	_bar.visible = true
	_bar.value = health
	_knockback = from_dir.normalized() * 140.0
	_flash()
	if health <= 0:
		_die()
	else:
		_state = "hurt"
		_sprite.play("hurt")

func _pop_text(text: String, color: Color):
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", 10)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_outline_color", Color(0.12, 0.06, 0.1))
	l.add_theme_constant_override("outline_size", 4)
	l.position = Vector2(randf_range(-14, 4), -88)
	l.z_index = 30
	add_child(l)
	var t := create_tween()
	t.tween_property(l, "position:y", l.position.y - 16, 0.55).set_ease(Tween.EASE_OUT)
	t.parallel().tween_property(l, "modulate:a", 0.0, 0.55).set_delay(0.2)
	t.tween_callback(l.queue_free)

func _flash():
	_sprite.modulate = Color(2.2, 1.6, 1.9)
	create_tween().tween_property(_sprite, "modulate", Color.WHITE, 0.18)

func _die():
	_state = "dead"
	_bar.visible = false
	remove_from_group("damageable")
	$CollisionShape2D.set_deferred("disabled", true)
	_sprite.play("death")
	FX.maybe_drop_heal(global_position + Vector2(0, 6), get_parent(), heal_drop_chance)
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

func is_alive() -> bool:
	return _state != "dead"
