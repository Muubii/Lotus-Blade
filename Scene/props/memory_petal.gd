extends Node2D
## A glowing petal that holds one of Kai's memories of Yuna. Optional collectible.
## The level fills in `lines` (conversation) from its story file by memory_id.

@export var memory_id := "m1"
var lines: Array = []

var _sprite: Sprite2D
var _t := 0.0
var _taken := false

func _ready():
	add_to_group("memory_petal")
	var GS = preload("res://Scene/levels_common/game_state.gd")
	if GS.of(self).has_memory(memory_id):
		queue_free()
		return
	z_index = 6
	var glow := Sprite2D.new()
	glow.texture = load("res://assets/fx/glow.png")
	glow.modulate = Color(1, 0.7, 0.9, 0.6)
	var m := CanvasItemMaterial.new(); m.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	glow.material = m
	glow.offset = Vector2(0, -10)
	add_child(glow)
	_sprite = Sprite2D.new()
	_sprite.texture = load("res://assets/fx/memory_petal.png")
	_sprite.hframes = 4
	_sprite.offset = Vector2(0, -12)
	add_child(_sprite)
	var sp := CPUParticles2D.new()
	sp.amount = 6
	sp.lifetime = 1.4
	sp.emission_shape = CPUParticles2D.EMISSION_SHAPE_SPHERE
	sp.emission_sphere_radius = 8.0
	sp.position = Vector2(0, -12)
	sp.gravity = Vector2(0, -12)
	sp.initial_velocity_max = 4.0
	sp.scale_amount_min = 1.0
	sp.scale_amount_max = 2.0
	sp.color = Color(1, 0.85, 0.95, 0.8)
	add_child(sp)

func _process(delta):
	if _taken:
		return
	_t += delta
	_sprite.frame = int(_t * 6) % 4
	_sprite.position.y = sin(_t * 2.5) * 2.0
	var p = get_tree().get_first_node_in_group("player")
	if p and p.can_control and p.global_position.distance_to(global_position) < 20:
		_taken = true
		var lvl = get_tree().current_scene
		var t := create_tween()
		t.tween_property(self, "scale", Vector2(1.8, 1.8), 0.25)
		t.parallel().tween_property(self, "modulate:a", 0.0, 0.25)
		t.tween_callback(queue_free)
		if lvl and lvl.has_method("collect_memory"):
			lvl.collect_memory(self)
