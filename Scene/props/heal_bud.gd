extends Node2D
## Lotus bud dropped by enemies. Walk over it to heal.

@export var heal_amount := 20
@export var lifetime := 20.0

var _sprite: Sprite2D
var _age := 0.0

func _ready():
	z_index = 5
	_sprite = Sprite2D.new()
	_sprite.texture = load("res://assets/fx/heal_bud.png")
	_sprite.offset = Vector2(0, -6)
	add_child(_sprite)
	# pop out of the enemy
	var t := create_tween()
	_sprite.position.y = -10
	t.tween_property(_sprite, "position:y", 0.0, 0.35).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)

func _process(delta):
	_age += delta
	_sprite.position.y = sin(_age * 4.0) * 1.5 if _age > 0.4 else _sprite.position.y
	if _age > lifetime - 4.0:
		visible = int(_age * 8) % 2 == 0
	if _age > lifetime:
		queue_free()
		return
	var p = get_tree().get_first_node_in_group("player")
	if p and _age > 0.4 and p.global_position.distance_to(global_position) < 18:
		if p.health >= p.health_max:
			return
		p.heal(heal_amount)
		var fx = preload("res://Scene/enemy/enemy_fx.gd")
		fx.pop_text(p, "+%d" % heal_amount, Color(0.7, 1, 0.75), -52, 12)
		queue_free()
