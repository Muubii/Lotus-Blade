extends RefCounted
## Small shared helpers for enemies: damage numbers, hit flash, death puff, heal drops.

const HEAL_BUD = preload("res://Scene/props/heal_bud.gd")

static func pop_text(parent: Node2D, text: String, color: Color, y := -40.0, size := 10):
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_outline_color", Color(0.12, 0.06, 0.1))
	l.add_theme_constant_override("outline_size", 4)
	l.position = Vector2(randf_range(-14, 4), y)
	l.z_index = 30
	parent.add_child(l)
	var t := l.create_tween()
	t.tween_property(l, "position:y", l.position.y - 16, 0.55).set_ease(Tween.EASE_OUT)
	t.parallel().tween_property(l, "modulate:a", 0.0, 0.55).set_delay(0.2)
	t.tween_callback(l.queue_free)

static func flash(item: CanvasItem, base := Color.WHITE):
	item.modulate = Color(2.2, 1.6, 1.9)
	item.create_tween().tween_property(item, "modulate", base, 0.18)

## Grey ash puff with a few pink sparks, left in the world when something dies.
static func death_puff(at: Vector2, world: Node, big := false):
	var p := CPUParticles2D.new()
	p.global_position = at
	p.z_index = 24
	p.one_shot = true
	p.emitting = true
	p.amount = 40 if big else 18
	p.lifetime = 0.9
	p.explosiveness = 0.95
	p.texture = load("res://assets/fx/ash_flake.png")
	p.spread = 180.0
	p.initial_velocity_min = 30.0
	p.initial_velocity_max = 120.0 if big else 70.0
	p.gravity = Vector2(0, -30)
	p.damping_min = 60.0
	p.damping_max = 90.0
	p.scale_amount_min = 1.0
	p.scale_amount_max = 2.0
	var g := Gradient.new()
	g.set_color(0, Color(1, 0.75, 0.95, 1))
	g.set_color(1, Color(0.6, 0.58, 0.66, 0))
	p.color_ramp = g
	world.add_child(p)
	p.finished.connect(p.queue_free)

static func maybe_drop_heal(at: Vector2, world: Node, chance: float):
	if randf() < chance:
		var bud := Node2D.new()
		bud.set_script(HEAL_BUD)
		bud.global_position = at
		world.call_deferred("add_child", bud)
