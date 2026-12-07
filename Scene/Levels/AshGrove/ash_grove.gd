extends "res://Scene/levels_common/level_base.gd"
## Chapter I, part 2: the Ash Grove.
## Talk to Ren -> relight 3 lotus shrines (clear their guards) -> thorn seal burns ->
## Ash Guardian boss -> Yuna's echo at the Heart Shrine -> chapter end card + stats.

const STORY = preload("res://Scene/Levels/AshGrove/story_grove.gd")

@onready var ren = $ActorsAndProps/Ren
@onready var shrines: Array = $ActorsAndProps/Shrines.get_children()
@onready var barrier = $ActorsAndProps/Barrier
@onready var boss = $ActorsAndProps/AshGuardian
@onready var spring: Node2D = $ActorsAndProps/MoonSpring
@onready var echo_point: Marker2D = $EchoPoint
@onready var arena_entry: Marker2D = $ArenaEntry

## Ash level after 0..3 shrines are lit.
const ASH_STEPS := [1.0, 0.72, 0.46, 0.25]

var _lit := 0
var _spring_cd := 0.0
var _spring_seen := false
var _boss_layer: CanvasLayer
var _boss_bar: ProgressBar
var _boss_home := Vector2.ZERO
var _echo: Node2D

func _init():
	chapter_title = "CHAPTER I  ·  THE ASH GROVE"
	next_scene = "res://Scene/Credits/credits.tscn"
	ash_amount = 1.0
	decor_areas = [
		Rect2(620, 1480, 680, 340),   # entrance glade
		Rect2(150, 1020, 520, 420),   # old ruins
		Rect2(1220, 1020, 520, 420),  # moon spring
		Rect2(660, 640, 600, 260),    # heart shrine plaza
	]

func _level_ready():
	for b in _butterflies:   # butterflies only come back once the grove heals
		b.visible = false
	$ActorsAndProps/Decor/SignGrove.text = STORY.SIGN_GROVE
	ren.conversation = conv(STORY.REN_FIRST)
	ren.repeat_conversation = conv(STORY.REN_REPEAT)
	ren.talked.connect(_on_ren_talked)
	for s in shrines:
		s.lit_up.connect(_on_shrine_lit)
	for p in get_tree().get_nodes_in_group("memory_petal"):
		p.lines = STORY.MEMORIES.get(p.memory_id, [])
	_boss_home = boss.global_position
	boss.died.connect(_on_boss_died)
	boss.health_changed.connect(_on_boss_health)
	boss.enraged.connect(func(): banner_flash("The Guardian is enraged!"))
	_build_boss_bar()
	_play_arrival()

func _play_arrival():
	player.can_control = false
	_story_bg.color.a = 1.0
	player.modulate = Color(2, 1.4, 1.8, 0.0)
	var portal: AnimatedSprite2D = $ActorsAndProps/ArrivalPortal/Portal
	portal.play("ancient_ruins_activated_loop")
	await fade_story_out(1.4)
	await create_tween().tween_property(player, "modulate", Color.WHITE, 0.7).finished
	area_title("CHAPTER I", "The Ash Grove")
	await get_tree().create_timer(1.2).timeout
	await talk(STORY.ARRIVE)
	portal.play_backwards("ancient_ruins_activating")
	player.can_control = true
	set_checkpoint(player.global_position)
	_set_step(0)

# ---------------------------------------------------------------- steps
## 0 talk to Ren, 1 relight shrines, 2 go north, 3 boss, 4 heart shrine, 5 done

func _set_step(s: int):
	step = s
	match step:
		0: say("Someone is lying by the path...\nTalk to them  (E)")
		1: say("Relight the lotus shrines  %d/3\nDefeat the ash creatures guarding each one" % _lit)
		2: say("The ash seal is burning away\nGo north to the Heart Shrine")
		3: say("Defeat the Ash Guardian\nDash (SHIFT) through its shockwaves")
		4: say("Approach the Heart Shrine")

func _on_ren_talked():
	if step == 0:
		_set_step(1)
	if step >= 2:
		ren.repeat_conversation = conv(STORY.REN_AFTER_SHRINES)

func _on_shrine_lit(shrine):
	_lit += 1
	set_checkpoint(shrine.global_position + Vector2(0, 30))
	player.heal(player.health_max)
	set_ash(ASH_STEPS[min(_lit, 3)], 2.5)
	for i in _butterflies.size():   # a few butterflies return with every shrine
		if i < _lit * 3:
			_butterflies[i].visible = true
	if step == 0:
		step = 1
	await cutscene(STORY.SHRINE_LIT[_lit])
	if _lit >= 3:
		barrier.burn()
		player.shake(4.0)
		ren.repeat_conversation = conv(STORY.REN_AFTER_SHRINES)
		_set_step(2)
	else:
		_set_step(1)

func _level_process(delta):
	_spring_cd = max(0.0, _spring_cd - delta)
	# Moon Spring: walk up to it to heal
	if player.can_control and _spring_cd <= 0.0 and player.health < player.health_max \
			and player.global_position.distance_to(spring.global_position + Vector2(0, 10)) < 46:
		_spring_cd = 8.0
		player.heal(player.health_max)
		if not _spring_seen:
			_spring_seen = true
			cutscene(STORY.SPRING)
		else:
			banner_flash("The Moon Spring heals you")
	match step:
		2:
			if player.global_position.y < arena_entry.global_position.y:
				_start_boss()
		4:
			if _echo and player.global_position.distance_to(_echo.global_position) < 48:
				step = 5
				_final_scene()

# ---------------------------------------------------------------- boss

func _start_boss():
	step = 3
	player.can_control = false
	barrier.raise()
	set_checkpoint(arena_entry.global_position + Vector2(0, -20))
	await talk(STORY.BOSS_INTRO)
	boss.awaken()
	player.can_control = true
	_boss_layer.visible = true
	_set_step(3)

func _build_boss_bar():
	_boss_layer = CanvasLayer.new()
	_boss_layer.layer = 12
	_boss_layer.visible = false
	add_child(_boss_layer)
	var box := VBoxContainer.new()
	box.anchor_left = 0.5; box.anchor_right = 0.5
	box.anchor_top = 1.0; box.anchor_bottom = 1.0
	box.offset_left = -230; box.offset_right = 230
	box.offset_top = -78; box.offset_bottom = -30
	box.add_theme_constant_override("separation", 4)
	_boss_layer.add_child(box)
	var name_l := _label(boss.display_name.to_upper() + "  ·  WARDEN OF THE HEART SHRINE", 15, Color(1, 0.88, 0.95))
	name_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(name_l)
	_boss_bar = ProgressBar.new()
	_boss_bar.show_percentage = false
	_boss_bar.custom_minimum_size = Vector2(460, 14)
	var bg := StyleBoxFlat.new(); bg.bg_color = Color(0.08, 0.05, 0.09, 0.9)
	bg.border_color = Color.WHITE; bg.set_border_width_all(2)
	var fg := StyleBoxFlat.new(); fg.bg_color = Color(0.72, 0.3, 0.78)
	_boss_bar.add_theme_stylebox_override("background", bg)
	_boss_bar.add_theme_stylebox_override("fill", fg)
	box.add_child(_boss_bar)

func _on_boss_health(current: int, maximum: int):
	_boss_bar.max_value = maximum
	_boss_bar.value = current
	if boss.is_enraged:
		(_boss_bar.get_theme_stylebox("fill") as StyleBoxFlat).bg_color = Color(0.95, 0.32, 0.62)

func _on_respawn():
	if step == 3:
		boss.reset_fight(_boss_home)
		(_boss_bar.get_theme_stylebox("fill") as StyleBoxFlat).bg_color = Color(0.72, 0.3, 0.78)

func _on_boss_died():
	step = 4
	_boss_layer.visible = false
	for m in get_tree().get_nodes_in_group("boss_minion"):
		if is_instance_valid(m) and m.has_method("take_damage"):
			m.take_damage(999)
	player.can_control = false
	await get_tree().create_timer(1.6).timeout
	set_ash(0.0, 3.0)
	for b in _butterflies:
		b.visible = true
	barrier.burn()
	_bloom_burst(boss.global_position if is_instance_valid(boss) else _boss_home)
	await talk(STORY.BOSS_DEAD)
	_spawn_echo()
	player.can_control = true
	set_checkpoint(player.global_position)
	_set_step(4)

func _bloom_burst(at: Vector2):
	var p := CPUParticles2D.new()
	p.global_position = at + Vector2(0, -40)
	p.z_index = 24
	p.one_shot = true
	p.explosiveness = 0.85
	p.amount = 120
	p.lifetime = 3.0
	p.texture = load("res://assets/fx/petal.png")
	p.spread = 180.0
	p.initial_velocity_min = 60.0
	p.initial_velocity_max = 220.0
	p.damping_min = 40.0
	p.damping_max = 80.0
	p.gravity = Vector2(0, 30)
	p.angular_velocity_min = -200.0
	p.angular_velocity_max = 200.0
	add_child(p)
	p.emitting = true
	player.shake(6.0)

## Yuna's echo: a pink, see-through Yuna standing at the shrine steps.
func _spawn_echo():
	_echo = Node2D.new()
	_echo.global_position = echo_point.global_position
	_echo.z_index = 12
	var glow := Sprite2D.new()
	glow.texture = load("res://assets/fx/glow.png")
	glow.modulate = Color(1, 0.6, 0.88, 0.7)
	glow.scale = Vector2(1.4, 1.4)
	glow.position = Vector2(0, -24)
	var m := CanvasItemMaterial.new(); m.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	glow.material = m
	_echo.add_child(glow)
	var spr := AnimatedSprite2D.new()
	spr.sprite_frames = load("res://assets/characters/yuna/yuna_frames.tres")
	spr.animation = "idle_down"
	spr.scale = Vector2(1.5, 1.5)
	spr.offset = Vector2(0, -20)
	spr.modulate = Color(1.3, 0.85, 1.15, 0.0)
	spr.play()
	_echo.add_child(spr)
	var motes := CPUParticles2D.new()
	motes.amount = 16
	motes.lifetime = 2.0
	motes.position = Vector2(0, -20)
	motes.emission_shape = CPUParticles2D.EMISSION_SHAPE_SPHERE
	motes.emission_sphere_radius = 14.0
	motes.gravity = Vector2(0, -16)
	motes.initial_velocity_max = 6.0
	motes.texture = load("res://assets/fx/petal.png")
	motes.color = Color(1, 0.85, 0.95, 0.8)
	_echo.add_child(motes)
	$ActorsAndProps.add_child(_echo)
	spr.create_tween().tween_property(spr, "modulate:a", 0.75, 1.5)
	var bob := spr.create_tween().set_loops()
	bob.tween_property(spr, "position:y", -3.0, 1.2).set_trans(Tween.TRANS_SINE)
	bob.tween_property(spr, "position:y", 0.0, 1.2).set_trans(Tween.TRANS_SINE)

func _final_scene():
	player.can_control = false
	await talk(STORY.YUNA_ECHO)
	var t := create_tween()
	for c in _echo.get_children():
		if c is CanvasItem:
			t.parallel().tween_property(c, "modulate:a", 0.0, 1.5)
	await t.finished
	await get_tree().create_timer(0.6).timeout
	show_end_card(STORY.END_CARD, true)

# ---------------------------------------------------------------- compass

func objective_target():
	match step:
		0: return ren.global_position
		1: return nearest(shrines.filter(func(s): return not s.lit))
		2: return arena_entry.global_position + Vector2(0, -40)
		4: return _echo.global_position if _echo else null
	return null

func target_name() -> String:
	match step:
		0: return "Wounded disciple"
		1: return "Lotus shrine"
		2: return "Heart Shrine"
		4: return "Heart Shrine"
	return ""
