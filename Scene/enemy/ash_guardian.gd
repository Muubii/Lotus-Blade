extends CharacterBody2D
## Ash Guardian - boss of the Heart Shrine. Corrupted stone warden.
##  * Slam: close-range punch, telegraphed by a glow + ground marker.
##  * Stomp: sends out a shockwave ring. Dash through the ring (Shift).
##  * At 66% and 33% HP it calls Ash Wisps.
##  * Below 35% HP it's enraged: faster, and every slam also makes a ring.

signal died
signal health_changed(current: int, maximum: int)
signal enraged

const FX = preload("res://Scene/enemy/enemy_fx.gd")
const RING = preload("res://Scene/enemy/ash_ring.gd")
const WISP = preload("res://Scene/enemy/ash_wisp.gd")

@export var max_health := 620
@export var speed := 52.0
@export var slam_range := 70.0
@export var slam_damage := 18
@export var ring_damage := 12
@export var display_name := "Ash Guardian"

var health: int
var awake := false
var is_enraged := false
var _state := "dormant"   # dormant / chase / slam / stomp / summon / dead
var _sprite: AnimatedSprite2D
var _player: Node2D
var _slam_cd := 1.0
var _stomp_cd := 4.0
var _summons := [0.66, 0.33]
var _marker: Node2D
var _aura: CPUParticles2D

func _ready():
	health = max_health
	add_to_group("enemy")
	_sprite = $AnimatedSprite2D
	_sprite.animation_finished.connect(_on_animation_finished)
	_sprite.frame_changed.connect(_on_frame_changed)
	_sprite.play("idle")
	_sprite.speed_scale = 0.0     # frozen until it wakes up
	_sprite.modulate = Color(0.7, 0.68, 0.74)
	_aura = $Aura

func awaken():
	awake = true
	add_to_group("damageable")
	_sprite.speed_scale = 1.0
	var t := create_tween()
	t.tween_property(_sprite, "modulate", Color(1.8, 1.0, 1.9), 0.3)
	t.tween_property(_sprite, "modulate", Color.WHITE, 0.6)
	_aura.emitting = true
	_state = "chase"
	health_changed.emit(health, max_health)

func _physics_process(delta):
	if _state in ["dormant", "dead"]:
		return
	if _player == null or not is_instance_valid(_player):
		_player = get_tree().get_first_node_in_group("player")
	_slam_cd -= delta
	_stomp_cd -= delta
	velocity = Vector2.ZERO
	if _state == "chase" and _player:
		var to_p := _player.global_position - global_position
		var dist := to_p.length()
		_face(to_p.x)
		if dist <= slam_range and _slam_cd <= 0.0:
			_start_attack("slam")
		elif _stomp_cd <= 0.0 and dist < 300:
			_start_attack("stomp")
		elif dist > slam_range * 0.7:
			velocity = to_p.normalized() * speed * (1.35 if is_enraged else 1.0)
			_sprite.play("run")
		else:
			_sprite.play("idle")
	move_and_slide()

func _face(dx: float):
	if abs(dx) > 2.0:
		_sprite.flip_h = dx < 0

func _front() -> Vector2:
	return global_position + Vector2(-34 if _sprite.flip_h else 34, 0)

func _start_attack(kind: String):
	_state = kind
	_sprite.play("attack")
	_sprite.speed_scale = (0.55 if kind == "stomp" else 0.85) * (1.3 if is_enraged else 1.0)
	_show_marker(_front() if kind == "slam" else global_position, slam_range if kind == "slam" else 60.0)

## Pulsing ground circle that shows where the hit will land.
func _show_marker(at: Vector2, radius: float):
	if _marker:
		_marker.queue_free()
	_marker = Node2D.new()
	_marker.z_index = 0
	_marker.global_position = at
	var poly := Polygon2D.new()
	var pts := PackedVector2Array()
	for i in 32:
		var a := TAU * i / 32.0
		pts.append(Vector2(cos(a) * radius, sin(a) * radius * 0.55))
	poly.polygon = pts
	poly.color = Color(0.9, 0.3, 0.75, 0.0)
	_marker.add_child(poly)
	get_parent().add_child(_marker)
	var t := poly.create_tween()
	t.tween_property(poly, "color:a", 0.35, 0.35)

func _clear_marker():
	if _marker:
		_marker.queue_free()
		_marker = null

func _on_frame_changed():
	if _sprite.animation != "attack":
		return
	if _sprite.frame == 0:
		_sprite.modulate = Color(1.6, 1.0, 1.6)
		create_tween().tween_property(_sprite, "modulate", _base_color(), 0.4)
	if _sprite.frame == 3:
		_clear_marker()
		if _player and _player.has_method("shake"):
			_player.shake(5.0 if _state == "stomp" else 3.5)
		FX.death_puff(_front() if _state == "slam" else global_position, get_parent())
		if _state == "slam":
			if _player and _player.global_position.distance_to(_front()) <= slam_range:
				_player.take_damage(slam_damage, _player.global_position - global_position)
			if is_enraged:
				_ring(200.0)
		elif _state == "stomp":
			_ring(300.0)
			if _player and _player.global_position.distance_to(global_position) < 50:
				_player.take_damage(ring_damage, _player.global_position - global_position)

func _ring(radius: float):
	var r := Node2D.new()
	r.set_script(RING)
	r.global_position = global_position
	r.max_radius = radius
	r.damage = ring_damage
	get_parent().add_child(r)

func _on_animation_finished():
	match _sprite.animation:
		"attack":
			_sprite.speed_scale = 1.0
			if _state == "slam":
				_slam_cd = 0.9 if is_enraged else 1.5
			else:
				_stomp_cd = 3.6 if is_enraged else 6.0
				_slam_cd = max(_slam_cd, 0.6)
			_state = "chase"
		"death":
			var t := create_tween()
			t.tween_property(self, "modulate:a", 0.0, 1.2)
			t.tween_callback(queue_free)

func _base_color() -> Color:
	return Color(1.15, 0.85, 1.15) if is_enraged else Color.WHITE

func take_damage(amount: int, _from_dir: Vector2 = Vector2.ZERO):
	if _state in ["dead", "dormant"]:
		return
	health = max(0, health - amount)
	FX.pop_text(self, str(amount), Color(1, 0.85, 0.93) if amount < 30 else Color(1, 0.55, 0.8), -150, 12)
	_sprite.modulate = Color(2.2, 1.6, 1.9)
	create_tween().tween_property(_sprite, "modulate", _base_color(), 0.18)
	health_changed.emit(health, max_health)
	if health <= 0:
		_die()
		return
	var ratio := float(health) / max_health
	if _summons.size() > 0 and ratio <= _summons[0]:
		_summons.pop_front()
		_summon()
	if not is_enraged and ratio <= 0.35:
		is_enraged = true
		_aura.amount = 60
		enraged.emit()
		FX.pop_text(self, "ENRAGED", Color(1, 0.5, 0.85), -170, 14)

## Called when the player falls during the fight. To keep the first boss friendly,
## it only heals back up to 70% if the player had already worn it down.
func reset_fight(home: Vector2):
	if _state == "dead":
		return
	health = max(health, int(max_health * 0.7))
	_summons = [0.66, 0.33].filter(func(r): return float(health) / max_health > r)
	is_enraged = false
	_aura.amount = 30
	_clear_marker()
	global_position = home
	_state = "chase"
	_sprite.speed_scale = 1.0
	_sprite.modulate = Color.WHITE
	_slam_cd = 1.5
	_stomp_cd = 4.0
	health_changed.emit(health, max_health)
	for m in get_tree().get_nodes_in_group("boss_minion"):
		m.queue_free()

func _summon():
	FX.pop_text(self, "The ash answers...", Color(0.85, 0.8, 0.95), -170, 11)
	# a lotus bud breaks loose from its chest, so the player can recover
	FX.maybe_drop_heal(global_position + Vector2(randf_range(-60, 60), 50), get_parent(), 1.0)
	for i in 3:
		var a := TAU * i / 3.0 + randf() * 0.5
		var w := CharacterBody2D.new()
		w.set_script(WISP)
		w.heal_drop_chance = 0.6
		w.add_to_group("boss_minion")
		w.global_position = global_position + Vector2(cos(a), sin(a) * 0.6) * 90.0
		get_parent().call_deferred("add_child", w)
		FX.death_puff(w.global_position + Vector2(0, -20), get_parent())

func _die():
	_state = "dead"
	_clear_marker()
	remove_from_group("damageable")
	remove_from_group("enemy")
	_aura.emitting = false
	$CollisionShape2D.set_deferred("disabled", true)
	_sprite.speed_scale = 0.6
	_sprite.play("death")
	FX.death_puff(global_position + Vector2(0, -40), get_parent(), true)
	died.emit()

func is_alive() -> bool:
	return _state != "dead"
