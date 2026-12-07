extends StaticBody2D
## Ash Sprout: rooted plant that spits slow ash orbs at the player.

signal died

const FX = preload("res://Scene/enemy/enemy_fx.gd")
const ORB = preload("res://Scene/enemy/ash_orb.gd")

@export var max_health := 50
@export var fire_range := 240.0
@export var fire_interval := 2.4
@export var orb_damage := 10
@export var heal_drop_chance := 0.5
@export var active := true

var health: int
var _sprite: Sprite2D
var _timer := 1.0
var _t := 0.0
var _dead := false
var _shooting := false
var _shape: CollisionShape2D

func _ready():
	health = max_health
	_timer = randf_range(0.8, 1.8)
	add_to_group("damageable")
	add_to_group("enemy")
	collision_layer = 1
	var shadow := Sprite2D.new()
	shadow.texture = load("res://assets/fx/shadow.png")
	shadow.scale = Vector2(1.3, 1.2)
	add_child(shadow)
	_sprite = Sprite2D.new()
	_sprite.texture = load("res://assets/enemies/ash_sprout.png")
	_sprite.hframes = 4
	_sprite.offset = Vector2(0, -19)
	_sprite.scale = Vector2(1.4, 1.4)
	add_child(_sprite)
	var cs := CollisionShape2D.new()
	var sh := CircleShape2D.new(); sh.radius = 9.0
	cs.shape = sh
	cs.position = Vector2(0, -4)
	add_child(cs)
	_shape = cs

func _physics_process(delta):
	if _dead:
		return
	_t += delta
	if not _shooting:
		_sprite.frame = int(_t * 2.5) % 2
	var p = get_tree().get_first_node_in_group("player")
	if not active or p == null:
		return
	var to_p: Vector2 = p.global_position - global_position
	_sprite.flip_h = to_p.x < 0
	if to_p.length() > fire_range:
		return
	_timer -= delta
	if _timer <= 0.0 and not _shooting:
		_shoot(p)

func _shoot(p: Node2D):
	_shooting = true
	_sprite.frame = 2
	_sprite.modulate = Color(1.5, 1.05, 1.4)
	var t := create_tween()
	t.tween_property(_sprite, "scale", Vector2(1.55, 1.25), 0.4)
	await t.finished
	if _dead or not is_instance_valid(p):
		return
	_sprite.frame = 3
	_sprite.modulate = Color.WHITE
	_sprite.scale = Vector2(1.4, 1.4)
	var orb := Node2D.new()
	orb.set_script(ORB)
	orb.global_position = global_position + Vector2(0, 2)
	orb.direction = (p.global_position - global_position).normalized()
	orb.damage = orb_damage
	get_parent().add_child(orb)
	await get_tree().create_timer(0.25).timeout
	_shooting = false
	_timer = fire_interval

func take_damage(amount: int, _from_dir: Vector2 = Vector2.ZERO):
	if _dead:
		return
	health -= amount
	FX.pop_text(self, str(amount), Color(1, 0.85, 0.93), -44)
	FX.flash(_sprite)
	if health <= 0:
		_dead = true
		remove_from_group("damageable")
		remove_from_group("enemy")
		_shape.set_deferred("disabled", true)
		FX.death_puff(global_position + Vector2(0, -16), get_parent())
		FX.maybe_drop_heal(global_position + Vector2(0, 10), get_parent(), heal_drop_chance)
		died.emit()
		var t := create_tween()
		t.tween_property(_sprite, "scale", Vector2(1.8, 0.2), 0.25)
		t.parallel().tween_property(_sprite, "modulate:a", 0.0, 0.25)
		t.tween_callback(queue_free)

func is_alive() -> bool:
	return not _dead
