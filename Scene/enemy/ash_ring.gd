extends Node2D
## Expanding shockwave ring from the Ash Guardian's stomp. Dash through it (i-frames)
## or be outside / inside the ring when the edge passes.

var max_radius := 280.0
var duration := 1.3
var damage := 14
var thickness := 14.0
var _r := 8.0
var _t := 0.0
var _hit := false

func _ready():
	z_index = 0

func _physics_process(delta):
	_t += delta
	_r = lerp(8.0, max_radius, ease(_t / duration, 0.7))
	queue_redraw()
	if _t >= duration:
		queue_free()
		return
	if _hit:
		return
	var p = get_tree().get_first_node_in_group("player")
	if p:
		var d: float = (p.global_position - global_position).length()
		if abs(d - _r) < thickness:
			_hit = true
			p.take_damage(damage, p.global_position - global_position)

func _draw():
	var a := 1.0 - _t / duration
	draw_arc(Vector2.ZERO, _r, 0, TAU, 64, Color(0.55, 0.45, 0.6, 0.55 * a), thickness)
	draw_arc(Vector2.ZERO, _r, 0, TAU, 64, Color(0.95, 0.45, 0.85, 0.9 * a), 3.0)
	draw_arc(Vector2.ZERO, _r - thickness * 0.5, 0, TAU, 64, Color(1, 0.8, 0.95, 0.5 * a), 1.5)
