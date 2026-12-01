extends Node2D
## Tutorial level controller: objectives, HUD, sakura atmosphere and the ending.
## Place the actors in the editor; this script only needs their node names.

@export var map_size := Vector2(1280, 768)
@export var next_scene := "res://main-menu/main-menu.tscn"

@onready var player: CharacterBody2D = $ActorsAndProps/Player
@onready var sage = $ActorsAndProps/Sage
@onready var dummies: Array = $ActorsAndProps/Dummies.get_children()
@onready var golems: Array = $ActorsAndProps/Golems.get_children()
@onready var portal: Node2D = $ActorsAndProps/Portal
@onready var checkpoint: Marker2D = $Checkpoint

const STORY = preload("res://Scene/tutorial/story_tutorial.gd")
## speaker key -> [display name, portrait]
var SPEAKERS := {
	"kai": ["Kai", preload("res://assets/characters/kai/portrait.png")],
	"yuna": ["Yuna", preload("res://assets/characters/yuna/portrait.png")],
	"elder": ["Elder Moku", preload("res://assets/characters/sage/portrait.png")],
	"": ["", null],
}

var step := -1
var _moved_from := Vector2.ZERO
var _dummies_broken := 0
var _golems_left := 0

# HUD
var _objective: Label
var _hp_bar: ProgressBar
var _fade: ColorRect
var _banner: Label
var _font: Font

var _arrow: Node2D
var _hud_layer: CanvasLayer
var _compass_layer: CanvasLayer
var _compass: Control
var _compass_label: Label

func _ready():
	_font = load("res://assets/font/ZEN.TTF") if ResourceLoader.exists("res://assets/font/ZEN.TTF") else null
	_build_atmosphere()
	_build_decor()
	_build_bounds()
	_build_hud()
	_build_arrow()
	add_child(preload("res://Scene/UI/pause_menu.gd").new())

	var cam: Camera2D = player.get_node("Camera2D")
	cam.limit_left = 0
	cam.limit_top = 0
	cam.limit_right = int(map_size.x)
	cam.limit_bottom = int(map_size.y)
	cam.reset_smoothing()

	player.health_changed.connect(_on_player_health)
	player.died.connect(_on_player_died)
	_on_player_health(player.health, player.health_max)

	for d in dummies:
		d.broken.connect(_on_dummy_broken)
	_golems_left = golems.size()
	for g in golems:
		g.active = false
		g.died.connect(_on_golem_died)
	sage.talked.connect(_on_sage_talked)
	player.action_performed.connect(_on_player_action)

	sage.early_conversation = _conv(STORY.ELDER_EARLY)
	sage.main_conversation = _conv(STORY.ELDER_MAIN)
	$ActorsAndProps/Decor/SignStart.text = STORY.SIGN_START
	$ActorsAndProps/Decor/SignPortal.text = STORY.SIGN_PORTAL

	_play_intro()

## Turns [[speaker, text], ...] into DialogManager entries.
func _conv(lines: Array) -> Array:
	var out: Array = []
	for l in lines:
		var sp = SPEAKERS.get(l[0], ["", null])
		out.append({"name": sp[0], "portrait": sp[1], "text": l[1]})
	return out

func _talk(lines: Array):
	DialogManager.play(_conv(lines))
	await DialogManager.dialog_finished

# ---------------------------------------------------------------- story scenes

var _story_layer: CanvasLayer
var _story_bg: ColorRect
var _story_box: VBoxContainer

func _build_story_layer():
	_story_layer = CanvasLayer.new()
	_story_layer.layer = 40    # above the HUD, below the dialog box
	add_child(_story_layer)
	_story_bg = ColorRect.new()
	_story_bg.color = Color(0, 0, 0, 1)
	_story_bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	_story_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_story_layer.add_child(_story_bg)
	_story_box = VBoxContainer.new()
	_story_box.set_anchors_preset(Control.PRESET_FULL_RECT)
	_story_box.alignment = BoxContainer.ALIGNMENT_CENTER
	_story_box.add_theme_constant_override("separation", 14)
	_story_layer.add_child(_story_box)

func _story_text(text: String, size: int, color := Color.WHITE) -> Label:
	var l := _label(text, size, color)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_constant_override("outline_size", 0)
	_story_box.add_child(l)
	return l

func _wait_for_continue():
	while true:
		await get_tree().process_frame
		if get_tree().paused:
			continue
		if Input.is_action_just_pressed("advance_dialog") or Input.is_action_just_pressed("ui_interact") \
				or Input.is_action_just_pressed("attack"):
			return

func _play_intro():
	player.can_control = false
	_build_story_layer()
	_fade.color.a = 0.0
	for card in STORY.INTRO_CARDS:
		var l := _story_text(card, 26)
		l.modulate.a = 0.0
		var hint := _story_text("▼", 18, Color(1, 1, 1, 0.6))
		await create_tween().tween_property(l, "modulate:a", 1.0, 0.8).finished
		await _wait_for_continue()
		await create_tween().tween_property(l, "modulate:a", 0.0, 0.5).finished
		l.queue_free(); hint.queue_free()
	await _talk(STORY.FLASHBACK)
	await create_tween().tween_property(_story_bg, "color:a", 0.0, 1.6).finished
	await _talk(STORY.WAKE_UP)
	player.can_control = true
	_moved_from = player.global_position
	_set_step(0)

func _show_end_card():
	player.can_control = false
	_story_bg.color.a = 0.0
	for c in _story_box.get_children():
		c.queue_free()
	await create_tween().tween_property(_story_bg, "color:a", 1.0, 1.2).finished
	var card := STORY.END_CARD
	var frame := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0, 0, 0)
	sb.border_color = Color.WHITE
	sb.set_border_width_all(3)
	sb.content_margin_left = 60; sb.content_margin_right = 60
	sb.content_margin_top = 30; sb.content_margin_bottom = 34
	frame.add_theme_stylebox_override("panel", sb)
	frame.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	frame.add_child(v)
	var parts := [
		[card.top, 18, Color(0.95, 0.68, 0.82)],
		[card.title, 52, Color.WHITE],
		[card.subtitle, 30, Color(1, 0.85, 0.93)],
		["", 8, Color.WHITE],
		[card.line, 20, Color(1, 1, 1, 0.8)],
	]
	frame.modulate.a = 0.0
	_story_box.add_child(frame)
	for p in parts:
		var l := _label(p[0], p[1], p[2])
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.add_theme_constant_override("outline_size", 0)
		v.add_child(l)
	var lotus := TextureRect.new()
	lotus.texture = load("res://assets/fx/lotus_hairpin.png")
	lotus.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	lotus.custom_minimum_size = Vector2(48, 48)
	lotus.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	lotus.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	v.add_child(lotus)
	v.move_child(lotus, 0)
	await create_tween().tween_property(frame, "modulate:a", 1.0, 1.0).finished
	var hint := _story_text("Press Space to continue", 16, Color(1, 1, 1, 0.6))
	var blink := hint.create_tween().set_loops()
	blink.tween_property(hint, "modulate:a", 0.3, 0.7)
	blink.tween_property(hint, "modulate:a", 1.0, 0.7)
	await get_tree().create_timer(0.6).timeout
	await _wait_for_continue()
	await create_tween().tween_property(frame, "modulate:a", 0.0, 0.6).finished
	get_tree().change_scene_to_file(next_scene)

# ---------------------------------------------------------------- steps

## Steps: 0 move, 1 stairs, 2 dummies, 3 dash, 4 lotus burst, 5 elder, 6 golems,
##        7 pick up hairpin, 8 portal, 9 done
func _set_step(s: int):
	step = s
	match step:
		0: _say("Use  W A S D  to move")
		1: _say("Follow the pink arrow up the stairs")
		2: _say("Left click to slash  -  click 3x fast for a spin combo\nBreak the training dummies  0/%d" % dummies.size())
		3: _say("Press  SHIFT  to dash\nYou can't be hit while dashing")
		4: _say("Press  Right click  or  Q  for Lotus Burst\nIt hits everything around you")
		5:
			sage.ready_to_teach = true
			_say("Talk to Elder Moku  (press E)")
		6: _say("Defeat the corrupted guardians  0/%d\nCombo, dash away from slams, use Lotus Burst" % golems.size())
		7: _say("Something glints in the rubble...")
		8: _say("The portal has awakened\nFollow Yuna - step inside")

var _hairpin: Node2D

func _process(_delta):
	match step:
		0:
			if player.global_position.distance_to(_moved_from) > 60:
				_set_step(1)
		1:
			if player.global_position.y < 560:
				checkpoint.global_position = player.global_position
				_set_step(2)
		7:
			if _hairpin and player.global_position.distance_to(_hairpin.global_position) < 18:
				_collect_hairpin()
		8:
			if player.global_position.distance_to(portal.global_position + Vector2(0, -10)) < 26:
				step = 9
				_show_end_card()
	_update_skill_bar()
	# keep the screen clean while someone is talking or a story scene plays
	var show_hud: bool = player.can_control and not DialogManager.is_dialog_active
	if _hud_layer: _hud_layer.visible = show_hud
	if _compass_layer: _compass_layer.visible = show_hud

func _on_player_action(action: String):
	if step == 3 and action == "dash":
		_set_step(4)
	elif step == 4 and action == "burst":
		_set_step(5)

func _on_dummy_broken():
	_dummies_broken += 1
	if step < 2:
		_set_step(2)
	if step == 2:
		_say("Left click to slash  -  click 3x fast for a spin combo\nBreak the training dummies  %d/%d" % [_dummies_broken, dummies.size()])
		if _dummies_broken >= dummies.size():
			_set_step(3)

func _on_sage_talked():
	if step == 5:
		checkpoint.global_position = player.global_position
		for g in golems:
			g.active = true
		_set_step(6)

var _last_golem_pos := Vector2.ZERO

func _on_golem_died():
	_golems_left -= 1
	for g in golems:
		if is_instance_valid(g) and g.health <= 0:
			_last_golem_pos = g.global_position
	if step == 6:
		_say("Defeat the corrupted guardians  %d/%d\nCombo, dash away from slams, use Lotus Burst" % [golems.size() - _golems_left, golems.size()])
	if _golems_left <= 0 and step == 6:
		_spawn_hairpin(_last_golem_pos)
		_set_step(7)

func _spawn_hairpin(at: Vector2):
	_hairpin = Node2D.new()
	_hairpin.global_position = at + Vector2(0, 4)
	_hairpin.z_index = 15
	var glow := Sprite2D.new()
	glow.texture = load("res://assets/fx/glow.png")
	glow.modulate = Color(1, 0.6, 0.85, 0.7)
	var m := CanvasItemMaterial.new(); m.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	glow.material = m
	var pin := Sprite2D.new()
	pin.texture = load("res://assets/fx/lotus_hairpin.png")
	pin.offset = Vector2(0, -8)
	_hairpin.add_child(glow)
	_hairpin.add_child(pin)
	add_child(_hairpin)
	var t := pin.create_tween().set_loops()
	t.tween_property(pin, "position:y", -3.0, 0.6).set_trans(Tween.TRANS_SINE)
	t.tween_property(pin, "position:y", 0.0, 0.6).set_trans(Tween.TRANS_SINE)

func _collect_hairpin():
	step = -2   # pause objectives during the scene
	_hairpin.queue_free()
	_hairpin = null
	player.can_control = false
	await _talk(STORY.HAIRPIN)
	player.can_control = true
	_activate_portal()
	_set_step(8)

func _activate_portal():
	var spr: AnimatedSprite2D = portal.get_node("Portal")
	spr.play("ancient_ruins_activating")
	await spr.animation_finished
	spr.play("ancient_ruins_activated_loop")

func _on_player_died():
	_banner_flash("You fell... try again")
	player.respawn(checkpoint.global_position)
	for g in golems:
		if is_instance_valid(g) and g.health > 0:
			g.health = g.max_health

func _finish():
	player.can_control = false
	_banner.text = "Tutorial complete"
	var t := create_tween()
	t.tween_property(_banner, "modulate:a", 1.0, 0.6)
	t.tween_interval(1.4)
	t.tween_property(_fade, "color:a", 1.0, 1.0)
	t.tween_callback(func(): get_tree().change_scene_to_file(next_scene))

# ---------------------------------------------------------------- HUD

func _build_hud():
	var layer := CanvasLayer.new()
	_hud_layer = layer
	layer.layer = 10
	add_child(layer)

	var panel := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.09, 0.07, 0.12, 0.72)
	sb.border_color = Color(0.86, 0.5, 0.68, 0.9)
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(6)
	sb.content_margin_left = 14; sb.content_margin_right = 14
	sb.content_margin_top = 8; sb.content_margin_bottom = 10
	panel.add_theme_stylebox_override("panel", sb)
	panel.position = Vector2(16, 16)
	layer.add_child(panel)

	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	panel.add_child(box)

	var title := _label("LOTUS BLADE  ·  PROLOGUE", 14, Color(0.95, 0.68, 0.82))
	box.add_child(title)
	_objective = _label("", 20, Color(1, 0.97, 0.98))
	box.add_child(_objective)

	var hp_row := HBoxContainer.new()
	hp_row.add_theme_constant_override("separation", 8)
	box.add_child(hp_row)
	hp_row.add_child(_label("HP", 14, Color(0.95, 0.68, 0.82)))
	_hp_bar = ProgressBar.new()
	_hp_bar.show_percentage = false
	_hp_bar.custom_minimum_size = Vector2(160, 10)
	_hp_bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var bg := StyleBoxFlat.new(); bg.bg_color = Color(0.2, 0.12, 0.18)
	bg.set_corner_radius_all(3)
	var fg := StyleBoxFlat.new(); fg.bg_color = Color(0.9, 0.42, 0.62)
	fg.set_corner_radius_all(3)
	_hp_bar.add_theme_stylebox_override("background", bg)
	_hp_bar.add_theme_stylebox_override("fill", fg)
	hp_row.add_child(_hp_bar)

	_banner = _label("", 40, Color(1, 0.93, 0.96))
	_banner.set_anchors_preset(Control.PRESET_CENTER)
	_banner.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_banner.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_banner.grow_vertical = Control.GROW_DIRECTION_BOTH
	_banner.modulate.a = 0.0
	layer.add_child(_banner)

	_build_skill_bar(layer)

	_fade = ColorRect.new()
	_fade.color = Color(0.05, 0.03, 0.06, 1.0)
	_fade.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(_fade)

# skill bar (bottom left): key, name and a cooldown overlay per move
var _skills := {}

func _build_skill_bar(layer: CanvasLayer):
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	row.anchor_top = 1.0; row.anchor_bottom = 1.0
	row.offset_left = 16; row.offset_top = -86; row.offset_bottom = -16
	row.grow_vertical = Control.GROW_DIRECTION_BEGIN
	layer.add_child(row)
	for info in [["slash", "LMB", "Slash"], ["dash", "SHIFT", "Dash"], ["burst", "RMB / Q", "Lotus Burst"]]:
		var slot := PanelContainer.new()
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(0, 0, 0, 0.85)
		sb.border_color = Color(1, 1, 1)
		sb.set_border_width_all(2)
		sb.content_margin_left = 10; sb.content_margin_right = 10
		sb.content_margin_top = 4; sb.content_margin_bottom = 6
		slot.add_theme_stylebox_override("panel", sb)
		slot.custom_minimum_size = Vector2(96, 0)
		var v := VBoxContainer.new()
		v.add_theme_constant_override("separation", 0)
		slot.add_child(v)
		v.add_child(_label(info[1], 12, Color(0.95, 0.68, 0.82)))
		var name_label := _label(info[2], 16, Color(1, 1, 1))
		v.add_child(name_label)
		row.add_child(slot)
		_skills[info[0]] = [slot, name_label, info[2]]

func _update_skill_bar():
	if _skills.is_empty():
		return
	for key in ["dash", "burst"]:
		var slot: Control = _skills[key][0]
		var name_label: Label = _skills[key][1]
		var left: float = player.dash_cooldown_left if key == "dash" else player.burst_cooldown_left
		if left > 0.0:
			slot.modulate = Color(1, 1, 1, 0.45)
			name_label.text = "%s  %.1fs" % [_skills[key][2], left]
		else:
			slot.modulate = Color.WHITE
			name_label.text = _skills[key][2]

func _label(text: String, size: int, color: Color) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_outline_color", Color(0.1, 0.05, 0.09))
	l.add_theme_constant_override("outline_size", 4)
	return l

func _say(text: String):
	_objective.text = text
	_objective.modulate = Color(1.6, 1.3, 1.5)
	create_tween().tween_property(_objective, "modulate", Color.WHITE, 0.4)

func _banner_flash(text: String):
	_banner.text = text
	var t := create_tween()
	t.tween_property(_banner, "modulate:a", 1.0, 0.25)
	t.tween_interval(1.2)
	t.tween_property(_banner, "modulate:a", 0.0, 0.5)

func _fade_in():
	_fade.color.a = 1.0
	create_tween().tween_property(_fade, "color:a", 0.0, 1.2)

func _on_player_health(current: int, maximum: int):
	_hp_bar.max_value = maximum
	_hp_bar.value = current

# ---------------------------------------------------------------- atmosphere

func _build_atmosphere():
	# soft pink-warm tint over the whole world (like the menu art)
	var tint := CanvasModulate.new()
	tint.color = Color(1.0, 0.93, 0.95)
	add_child(tint)

	# light shafts
	var ray_tex: Texture2D = load("res://assets/fx/light_ray.png")
	var add_mat := CanvasItemMaterial.new()
	add_mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	var rays := Node2D.new()
	rays.name = "LightRays"
	rays.z_index = 20
	add_child(rays)
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for i in 9:
		var r := Sprite2D.new()
		r.texture = ray_tex
		r.material = add_mat
		r.centered = false
		r.position = Vector2(80 + i * 140 + rng.randf_range(-30, 30), -40)
		r.rotation = deg_to_rad(-28)
		r.scale = Vector2(rng.randf_range(0.8, 1.6), rng.randf_range(2.6, 3.4))
		r.modulate = Color(1, 0.9, 0.92, rng.randf_range(0.10, 0.18))
		rays.add_child(r)
		var t := r.create_tween().set_loops()
		t.tween_property(r, "modulate:a", r.modulate.a * 0.45, rng.randf_range(2.5, 4.0))
		t.tween_property(r, "modulate:a", r.modulate.a, rng.randf_range(2.5, 4.0))

	# falling sakura petals that follow the camera
	var petals := CPUParticles2D.new()
	petals.name = "Petals"
	petals.z_index = 25
	petals.texture = load("res://assets/fx/petal.png")
	petals.amount = 70
	petals.lifetime = 9.0
	petals.preprocess = 9.0
	petals.local_coords = false
	petals.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	petals.emission_rect_extents = Vector2(420, 10)
	petals.direction = Vector2(0.6, 1)
	petals.spread = 20.0
	petals.gravity = Vector2(6, 10)
	petals.initial_velocity_min = 12.0
	petals.initial_velocity_max = 26.0
	petals.angular_velocity_min = -90.0
	petals.angular_velocity_max = 90.0
	petals.angle_min = 0.0
	petals.angle_max = 360.0
	petals.scale_amount_min = 0.7
	petals.scale_amount_max = 1.3
	petals.color = Color(1, 1, 1, 0.9)
	add_child(petals)
	set_meta("petals", petals)

func _physics_process(_delta):
	var petals: CPUParticles2D = get_meta("petals")
	petals.global_position = player.global_position + Vector2(-60, -230)
	_update_arrow()
	_process_butterflies()

# ---------------------------------------------------------------- waypoint arrow

## Where the current objective is (null = nothing to point at).
func _objective_target():
	match step:
		0, 1:
			return $StairsMarker.global_position
		2:
			return _nearest(dummies.filter(func(d): return d.hits < d.hits_to_break))
		5:
			return sage.global_position
		6:
			return _nearest(golems.filter(func(g): return is_instance_valid(g) and g.health > 0))
		7:
			return _hairpin.global_position if _hairpin else null
		8:
			return portal.global_position + Vector2(0, -10)
	return null

func _nearest(nodes: Array):
	var best = null
	var best_d := INF
	for n in nodes:
		var d := player.global_position.distance_to(n.global_position)
		if d < best_d:
			best_d = d
			best = n.global_position
	return best

func _target_name() -> String:
	match step:
		0, 1: return "Stairs"
		2: return "Training dummy"
		5: return "Elder Moku"
		6: return "Guardian"
		7: return "Glinting object"
		8: return "Portal"
	return ""

func _build_arrow():
	# compass bar at the top middle of the screen
	var layer := CanvasLayer.new()
	_compass_layer = layer
	layer.layer = 11
	add_child(layer)

	var panel := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.09, 0.07, 0.12, 0.72)
	sb.border_color = Color(0.86, 0.5, 0.68, 0.9)
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(6)
	sb.content_margin_left = 12; sb.content_margin_right = 16
	sb.content_margin_top = 6; sb.content_margin_bottom = 6
	panel.add_theme_stylebox_override("panel", sb)
	panel.anchor_left = 0.5
	panel.anchor_right = 0.5
	panel.offset_top = 16
	panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	layer.add_child(panel)
	_compass = panel

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	panel.add_child(row)

	# arrow lives in a fixed-size box so rotating it doesn't move the layout
	var holder := Control.new()
	holder.custom_minimum_size = Vector2(32, 32)
	row.add_child(holder)
	_arrow = Node2D.new()
	_arrow.position = Vector2(16, 16)
	_arrow.scale = Vector2(1.4, 1.4)
	var tri := Polygon2D.new()
	tri.polygon = PackedVector2Array([Vector2(10, 0), Vector2(-5, -7), Vector2(-2, 0), Vector2(-5, 7)])
	tri.color = Color(1, 0.62, 0.82)
	var outline := Line2D.new()
	outline.points = PackedVector2Array([Vector2(10, 0), Vector2(-5, -7), Vector2(-2, 0), Vector2(-5, 7), Vector2(10, 0)])
	outline.width = 1.5
	outline.default_color = Color(0.2, 0.08, 0.15)
	_arrow.add_child(tri)
	_arrow.add_child(outline)
	holder.add_child(_arrow)

	_compass_label = _label("", 18, Color(1, 0.97, 0.98))
	_compass_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(_compass_label)

func _update_arrow():
	var target = _objective_target()
	if target == null or step < 0 or step >= 9:
		_compass.visible = false
		return
	_compass.visible = true
	var center := player.global_position + Vector2(0, -22)
	var dist := center.distance_to(target)
	var meters := int(dist / 32.0)  # one tile = one metre
	if dist < 70:
		_arrow.visible = false
		_compass_label.text = _target_name() + "  ·  here"
	else:
		_arrow.visible = true
		_arrow.rotation = (target - center).angle()
		_compass_label.text = "%s  ·  %dm" % [_target_name(), meters]

# ---------------------------------------------------------------- small details

## Grass areas where fallen petals and butterflies may appear.
const DECOR_AREAS = [
	Rect2(60, 660, 380, 100),   # start courtyard
	Rect2(150, 390, 480, 120),  # training meadow
	Rect2(300, 130, 330, 150),  # sage garden
	Rect2(40, 190, 180, 130),   # portal plateau
]

var _butterflies: Array = []

func _build_decor():
	var rng := RandomNumberGenerator.new()
	rng.seed = 42
	var ground := Node2D.new()
	ground.name = "FallenPetals"
	ground.z_index = -1
	add_child(ground)
	var patch: Texture2D = load("res://assets/fx/petal_patch.png")
	for area in DECOR_AREAS:
		for i in 9:
			var sp := Sprite2D.new()
			sp.texture = patch
			sp.position = area.position + Vector2(rng.randf() * area.size.x, rng.randf() * area.size.y)
			sp.flip_h = rng.randf() < 0.5
			sp.flip_v = rng.randf() < 0.5
			ground.add_child(sp)

	var tex: Texture2D = load("res://assets/fx/butterfly.png")
	for area in DECOR_AREAS:
		for i in 2:
			var b := Sprite2D.new()
			b.texture = tex
			b.hframes = 2
			b.z_index = 22
			b.set_meta("home", area.position + Vector2(rng.randf() * area.size.x, rng.randf() * area.size.y))
			b.set_meta("phase", rng.randf() * TAU)
			b.set_meta("speed", rng.randf_range(0.4, 0.8))
			add_child(b)
			_butterflies.append(b)

func _process_butterflies():
	var t := Time.get_ticks_msec() / 1000.0
	for b in _butterflies:
		var ph: float = b.get_meta("phase")
		var sp: float = b.get_meta("speed")
		var home: Vector2 = b.get_meta("home")
		# lazy figure-eight around its home spot
		b.position = home + Vector2(sin(t * sp + ph) * 40, sin(t * sp * 2 + ph) * 14 - 18)
		b.frame = int(t * 8 + ph * 3) % 2

func _build_bounds():
	# invisible walls around the map edge
	var body := StaticBody2D.new()
	body.name = "MapBounds"
	add_child(body)
	var t := 32.0
	for r in [Rect2(-t, -t, map_size.x + 2 * t, t), Rect2(-t, map_size.y, map_size.x + 2 * t, t),
			Rect2(-t, 0, t, map_size.y), Rect2(map_size.x, 0, t, map_size.y)]:
		var cs := CollisionShape2D.new()
		var sh := RectangleShape2D.new()
		sh.size = r.size
		cs.shape = sh
		cs.position = r.position + r.size / 2
		body.add_child(cs)
