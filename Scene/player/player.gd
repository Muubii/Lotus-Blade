extends CharacterBody2D
## Lotus Blade player (top-down, 4 directions).
## Move: WASD / arrows
## Attack: left mouse (click again during a swing for a 3-hit combo, the 3rd hit is a spin)
## Dash: Shift (short invincible dodge)
## Lotus Burst: right mouse or Q (hits everything around you, has a cooldown)
## Talk / read: E

const GS = preload("res://singleton/GameSettings.gd")

signal health_changed(current: int, maximum: int)
signal died
signal action_performed(action: String)   # "attack", "combo", "dash", "burst"

@export_enum("kai", "yuna") var character: String = "kai":
	set(value):
		character = value
		if is_node_ready():
			_load_character()

@export_group("Movement")
@export var speed := 140.0
@export var dash_speed := 420.0
@export var dash_time := 0.16
@export var dash_cooldown := 0.6

@export_group("Combat")
@export var attack_damage := 20
@export var finisher_damage := 32
@export var attack_range := 44.0
@export var combo_window := 0.45        ## seconds after a swing in which the next click continues the combo
@export var burst_damage := 35
@export var burst_radius := 72.0
@export var burst_cooldown := 6.0

@export_group("Health")
@export var health := 100
@export var health_max := 100
@export var health_min := 0
@export var invincible_time := 0.6

@onready var animated_sprite: AnimatedSprite2D = $AnimatedSprite2D
@onready var interaction_area: Area2D = $InteractionArea
@onready var camera: Camera2D = $Camera2D

const CHARACTER_FRAMES = {
	"kai": preload("res://assets/characters/kai/kai_frames.tres"),
	"yuna": preload("res://assets/characters/yuna/yuna_frames.tres"),
}
const FACING_VECTORS = {
	"down": Vector2.DOWN, "up": Vector2.UP, "left": Vector2.LEFT, "right": Vector2.RIGHT,
}

var facing := "down"
var attacking := false
var can_control := true
var combo_step := 0          # 0 = next click is hit 1
var dash_cooldown_left := 0.0
var burst_cooldown_left := 0.0

var _combo_timer := 0.0
var _queued_attack := false
var _dash_left := 0.0
var _dash_dir := Vector2.ZERO
var _ghost_timer := 0.0
var _invincible := 0.0
var _knockback := Vector2.ZERO

func _ready():
	add_to_group("player")
	_ensure_input_actions()
	_load_character()
	animated_sprite.animation_finished.connect(_on_animation_finished)
	health_changed.emit(health, health_max)

## Adds the dash / skill keys if the project doesn't have them yet.
func _ensure_input_actions():
	if not InputMap.has_action("dash"):
		InputMap.add_action("dash")
		for key in [KEY_SHIFT]:
			var e := InputEventKey.new(); e.physical_keycode = key
			InputMap.action_add_event("dash", e)
	if not InputMap.has_action("skill"):
		InputMap.add_action("skill")
		var m := InputEventMouseButton.new(); m.button_index = MOUSE_BUTTON_RIGHT
		InputMap.action_add_event("skill", m)
		var q := InputEventKey.new(); q.physical_keycode = KEY_Q
		InputMap.action_add_event("skill", q)

func _load_character():
	animated_sprite.sprite_frames = CHARACTER_FRAMES[character]
	animated_sprite.play("idle_" + facing)

func _is_busy() -> bool:
	return not can_control or DialogManager.is_dialog_active

func _unhandled_input(event):
	if _is_busy():
		return
	if event.is_action_pressed("attack"):
		if attacking:
			_queued_attack = true      # buffer the click for the next combo hit
		else:
			attack()
	elif event.is_action_pressed("dash"):
		dash()
	elif event.is_action_pressed("skill"):
		lotus_burst()
	elif event.is_action_pressed("ui_interact"):
		interact()

func _physics_process(delta):
	dash_cooldown_left = max(0.0, dash_cooldown_left - delta)
	burst_cooldown_left = max(0.0, burst_cooldown_left - delta)
	if not attacking and _combo_timer > 0.0:
		_combo_timer -= delta
		if _combo_timer <= 0.0:
			combo_step = 0
	if _invincible > 0.0:
		_invincible -= delta
		if _dash_left <= 0.0:
			animated_sprite.modulate.a = 0.4 if int(_invincible * 20) % 2 == 0 else 1.0
		if _invincible <= 0.0:
			animated_sprite.modulate = Color.WHITE

	var input_direction := Vector2.ZERO
	if not _is_busy():
		input_direction = Input.get_vector("left", "right", "up", "down")

	if _dash_left > 0.0:
		_dash_left -= delta
		velocity = _dash_dir * dash_speed
		_ghost_timer -= delta
		if _ghost_timer <= 0.0:
			_ghost_timer = 0.03
			_spawn_ghost()
	else:
		velocity = input_direction * speed
		if attacking:
			velocity *= 0.25
	velocity += _knockback
	_knockback = _knockback.move_toward(Vector2.ZERO, 900 * delta)
	move_and_slide()
	_update_animation(input_direction)

func _update_animation(input_direction: Vector2):
	if attacking:
		return
	if input_direction != Vector2.ZERO:
		if abs(input_direction.x) > abs(input_direction.y):
			facing = "right" if input_direction.x > 0 else "left"
		else:
			facing = "down" if input_direction.y > 0 else "up"
		animated_sprite.play("run_" + facing)
	else:
		animated_sprite.play("idle_" + facing)

# ---------------------------------------------------------------- attacks

func attack():
	attacking = true
	_queued_attack = false
	var is_finisher := combo_step == 2
	if is_finisher:
		animated_sprite.play("spin")
		action_performed.emit("combo")
	else:
		animated_sprite.play("attack_" + facing)
		action_performed.emit("attack")
	await get_tree().create_timer(0.08).timeout
	if is_finisher:
		_hit_around(attack_range + 8, finisher_damage, 260.0)
		shake(3.0)
	else:
		_hit_in_front(attack_damage)
	combo_step = (combo_step + 1) % 3

func _hit_in_front(damage: int):
	var dir: Vector2 = FACING_VECTORS[facing]
	var origin := global_position + Vector2(0, -14)
	for target in get_tree().get_nodes_in_group("damageable"):
		if not is_instance_valid(target) or not target.has_method("take_damage"):
			continue
		var to_target: Vector2 = (target.global_position + Vector2(0, -14)) - origin
		if to_target.length() <= attack_range and dir.dot(to_target.normalized()) > 0.25:
			target.take_damage(damage, dir)

func _hit_around(radius: float, damage: int, push: float):
	var origin := global_position + Vector2(0, -14)
	for target in get_tree().get_nodes_in_group("damageable"):
		if not is_instance_valid(target) or not target.has_method("take_damage"):
			continue
		var to_target: Vector2 = (target.global_position + Vector2(0, -14)) - origin
		if to_target.length() <= radius:
			target.take_damage(damage, to_target.normalized() * (push / 140.0))

func dash():
	if dash_cooldown_left > 0.0 or _dash_left > 0.0:
		return
	var dir := Input.get_vector("left", "right", "up", "down")
	_dash_dir = dir.normalized() if dir != Vector2.ZERO else FACING_VECTORS[facing]
	_dash_left = dash_time
	dash_cooldown_left = dash_cooldown
	_invincible = max(_invincible, dash_time + 0.05)
	attacking = false
	_queued_attack = false
	action_performed.emit("dash")

func _spawn_ghost():
	# pink afterimage left behind while dashing
	var g := Sprite2D.new()
	g.texture = animated_sprite.sprite_frames.get_frame_texture(animated_sprite.animation, animated_sprite.frame)
	g.global_position = animated_sprite.global_position
	g.offset = animated_sprite.offset
	g.scale = animated_sprite.scale
	g.flip_h = animated_sprite.flip_h
	g.modulate = Color(1, 0.55, 0.8, 0.55)
	g.z_index = z_index - 1
	get_parent().add_child(g)
	var t := g.create_tween()
	t.tween_property(g, "modulate:a", 0.0, 0.22)
	t.tween_callback(g.queue_free)

func lotus_burst():
	if burst_cooldown_left > 0.0:
		return
	burst_cooldown_left = burst_cooldown
	attacking = true
	_queued_attack = false
	combo_step = 0
	animated_sprite.play("spin")
	action_performed.emit("burst")
	_burst_effect()
	shake(5.0)
	await get_tree().create_timer(0.1).timeout
	_hit_around(burst_radius, burst_damage, 320.0)

func _burst_effect():
	var center := global_position + Vector2(0, -12)
	# expanding pink ring
	var ring := Line2D.new()
	var pts := PackedVector2Array()
	for i in 33:
		var a := TAU * i / 32.0
		pts.append(Vector2(cos(a), sin(a) * 0.6))
	ring.points = pts
	ring.width = 0.12
	ring.default_color = Color(1, 0.65, 0.85, 0.9)
	ring.global_position = center
	ring.scale = Vector2(8, 8)
	ring.z_index = 20
	get_parent().add_child(ring)
	var t := ring.create_tween()
	t.tween_property(ring, "scale", Vector2(burst_radius, burst_radius), 0.3).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	t.parallel().tween_property(ring, "modulate:a", 0.0, 0.35)
	t.tween_callback(ring.queue_free)
	# petal burst
	var p := CPUParticles2D.new()
	p.texture = load("res://assets/fx/petal.png")
	p.one_shot = true
	p.explosiveness = 1.0
	p.amount = 40
	p.lifetime = 0.7
	p.spread = 180.0
	p.gravity = Vector2(0, 40)
	p.initial_velocity_min = 90.0
	p.initial_velocity_max = 170.0
	p.angular_velocity_min = -360.0
	p.angular_velocity_max = 360.0
	p.scale_amount_min = 1.0
	p.scale_amount_max = 1.8
	p.global_position = center
	p.z_index = 21
	get_parent().add_child(p)
	p.emitting = true
	get_tree().create_timer(1.2).timeout.connect(p.queue_free)

func shake(strength: float):
	if not GS.of(self).screen_shake:
		return
	var t := create_tween()
	for i in 5:
		t.tween_property(camera, "offset", Vector2(randf_range(-1, 1), randf_range(-1, 1)) * strength, 0.03)
	t.tween_property(camera, "offset", Vector2.ZERO, 0.04)

# ---------------------------------------------------------------- other

## Talks to / reads the closest thing in the "interactable" group.
@export var interact_range := 40.0

func interact():
	var best: Node2D = null
	var best_d := interact_range
	for n in get_tree().get_nodes_in_group("interactable"):
		if n == self or not n.has_method("interact"):
			continue
		var d := global_position.distance_to(n.global_position)
		if d <= best_d:
			best_d = d
			best = n
	if best:
		best.interact(self)

func take_damage(amount: int = 1, from_dir: Vector2 = Vector2.ZERO):
	if _invincible > 0.0 or health <= health_min:
		return
	health = clamp(health - amount, health_min, health_max)
	health_changed.emit(health, health_max)
	_invincible = invincible_time
	_knockback = from_dir.normalized() * 220.0
	shake(2.5)
	if health <= health_min:
		die()

func heal(amount: int = 1):
	health = clamp(health + amount, health_min, health_max)
	health_changed.emit(health, health_max)

func die():
	if died.get_connections().is_empty():
		get_tree().change_scene_to_file("res://main-menu/main-menu.tscn")
	else:
		died.emit()

func respawn(at: Vector2):
	global_position = at
	health = health_max
	_invincible = 1.0
	_knockback = Vector2.ZERO
	health_changed.emit(health, health_max)

func _on_animation_finished():
	var anim := animated_sprite.animation
	if anim.begins_with("attack_") or anim == "spin":
		attacking = false
		if _queued_attack and not _is_busy():
			attack()                  # chain into the next combo hit
		else:
			_combo_timer = combo_window
			if anim == "spin":
				combo_step = 0
