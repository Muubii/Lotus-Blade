extends Node2D
## Projectile spat by an Ash Sprout. Slash it to break it, or dash through it.

const FX = preload("res://Scene/enemy/enemy_fx.gd")

var direction := Vector2.RIGHT
var speed := 125.0
var damage := 10
var life := 3.0
var _sprite: Sprite2D
var _t := 0.0

func _ready():
	add_to_group("damageable")
	z_index = 8
	_sprite = Sprite2D.new()
	_sprite.texture = load("res://assets/enemies/ash_orb.png")
	_sprite.hframes = 2
	_sprite.offset = Vector2(0, -14)
	_sprite.scale = Vector2(1.4, 1.4)
	add_child(_sprite)
	var glow := Sprite2D.new()
	glow.texture = load("res://assets/fx/glow.png")
	glow.modulate = Color(0.9, 0.35, 0.8, 0.45)
	glow.scale = Vector2(0.45, 0.45)
	glow.position = Vector2(0, -14)
	var m := CanvasItemMaterial.new(); m.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	glow.material = m
	add_child(glow)

func _physics_process(delta):
	_t += delta
	_sprite.frame = int(_t * 10) % 2
	global_position += direction * speed * delta
	if _t > life:
		_pop()
		return
	var p = get_tree().get_first_node_in_group("player")
	if p and p.global_position.distance_to(global_position) < 13:
		p.take_damage(damage, direction)
		_pop()
		return
	# stop on walls / trees
	var q := PhysicsPointQueryParameters2D.new()
	q.position = global_position
	q.collision_mask = 1
	for hit in get_world_2d().direct_space_state.intersect_point(q, 4):
		var c = hit.collider
		if c and not c.is_in_group("enemy") and not c.is_in_group("damageable"):
			_pop()
			return

func take_damage(_amount: int, _from_dir: Vector2 = Vector2.ZERO):
	FX.pop_text(self, "break!", Color(1, 0.9, 0.97), -30, 8)
	_pop()

func _pop():
	remove_from_group("damageable")
	FX.death_puff(global_position + Vector2(0, -14), get_parent())
	queue_free()
