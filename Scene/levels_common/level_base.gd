extends Node2D
## Shared level controller: HUD, compass, skill bar, story cards, dialog helpers,
## sakura / ash atmosphere, pause menu, deaths + checkpoints, memory petals.
## A level script extends this and overrides the "virtual" functions at the bottom.

const GameState = preload("res://Scene/levels_common/game_state.gd")

@export var map_size := Vector2(1280, 768)
@export var chapter_title := "LOTUS BLADE"
@export var next_scene := "res://main-menu/main-menu.tscn"
## 0 = full sakura spring, 1 = grey ash
@export_range(0.0, 1.0) var ash_amount := 0.0

## speaker key -> [display name, portrait]
var SPEAKERS := {
	"kai": ["Kai", preload("res://assets/characters/kai/portrait.png")],
	"yuna": ["Yuna", preload("res://assets/characters/yuna/portrait.png")],
	"elder": ["Elder Moku", preload("res://assets/characters/sage/portrait.png")],
	"ren": ["Ren", preload("res://assets/characters/ren/portrait.png")],
	"": ["", null],
}

## Grass areas where fallen petals and butterflies may appear (override per level).
var decor_areas: Array = []

var step := -1
var player: CharacterBody2D
var checkpoint_pos := Vector2.ZERO
var state: Node   # GameState

# HUD
var _objective: Label
var _hp_bar: ProgressBar
var _hp_text: Label
var _memories_label: Label
var _fade: ColorRect
var _banner: Label
var _hud_layer: CanvasLayer
var _compass_layer: CanvasLayer
var _compass: Control
var _compass_label: Label
var _arrow: Node2D
var _skills := {}

# atmosphere
var _tint: CanvasModulate
var _petals: CPUParticles2D
var _ash: CPUParticles2D
var _rays: Node2D
var _butterflies: Array = []

# story layer
var _story_layer: CanvasLayer
var _story_bg: ColorRect
var _story_box: VBoxContainer

func _ready():
	state = GameState.of(self)
	player = $ActorsAndProps/Player
	checkpoint_pos = player.global_position
	_build_atmosphere()
	_build_decor()
	_build_bounds()
	_build_hud()
	_build_compass()
	_build_story_layer()
	add_child(preload("res://Scene/UI/pause_menu.gd").new())

	var cam: Camera2D = player.get_node("Camera2D")
	cam.limit_left = 0
	cam.limit_top = 0
	cam.limit_right = int(map_size.x)
	cam.limit_bottom = int(map_size.y)
	cam.reset_smoothing()

	if state.hp > 0:
		player.health = state.hp
	player.health_changed.connect(_on_player_health)
	player.died.connect(_on_player_died_base)
	player.action_performed.connect(_on_player_action)
	_on_player_health(player.health, player.health_max)
	_update_memories()
	set_ash(ash_amount, 0.0)
	_level_ready()

# ================================================================ dialog helpers

## Turns [[speaker, text], ...] into DialogManager entries.
func conv(lines: Array) -> Array:
	var out: Array = []
	for l in lines:
		var sp = SPEAKERS.get(l[0], ["", null])
		out.append({"name": sp[0], "portrait": sp[1], "text": l[1]})
	return out

func talk(lines: Array):
	DialogManager.play(conv(lines))
	await DialogManager.dialog_finished

## Plays a conversation with the player frozen.
func cutscene(lines: Array):
	player.can_control = false
	await talk(lines)
	player.can_control = true

# ================================================================ story cards

func _build_story_layer():
	_story_layer = CanvasLayer.new()
	_story_layer.layer = 40    # above the HUD, below the dialog box
	add_child(_story_layer)
	_story_bg = ColorRect.new()
	_story_bg.color = Color(0, 0, 0, 0)
	_story_bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	_story_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_story_layer.add_child(_story_bg)
	_story_box = VBoxContainer.new()
	_story_box.set_anchors_preset(Control.PRESET_FULL_RECT)
	_story_box.alignment = BoxContainer.ALIGNMENT_CENTER
	_story_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_story_box.add_theme_constant_override("separation", 14)
	_story_layer.add_child(_story_box)

func story_text(text: String, size: int, color := Color.WHITE) -> Label:
	var l := _label(text, size, color)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_constant_override("outline_size", 0)
	_story_box.add_child(l)
	return l

func clear_story():
	for c in _story_box.get_children():
		c.queue_free()

func wait_for_continue():
	while true:
		await get_tree().process_frame
		if get_tree().paused:
			continue
		if Input.is_action_just_pressed("advance_dialog") or Input.is_action_just_pressed("ui_interact") \
				or Input.is_action_just_pressed("attack"):
			return

## Black screen with centred story lines, one per key press.
func story_cards(cards: Array):
	_story_bg.color.a = 1.0
	for card in cards:
		var l := story_text(card, 26)
		l.modulate.a = 0.0
		var hint := story_text("▼", 18, Color(1, 1, 1, 0.6))
		await create_tween().tween_property(l, "modulate:a", 1.0, 0.8).finished
		await wait_for_continue()
		await create_tween().tween_property(l, "modulate:a", 0.0, 0.5).finished
		l.queue_free(); hint.queue_free()

func fade_story_out(time := 1.4):
	await create_tween().tween_property(_story_bg, "color:a", 0.0, time).finished

## Small area title that fades in and out over the game ("— The Ash Grove —").
func area_title(top: String, title: String):
	var box := VBoxContainer.new()
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.set_anchors_preset(Control.PRESET_CENTER_TOP)
	box.offset_top = 110
	box.grow_horizontal = Control.GROW_DIRECTION_BOTH
	box.add_theme_constant_override("separation", 2)
	var a := _label(top, 16, Color(0.95, 0.68, 0.82)); a.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var b := _label(title, 38, Color(1, 0.96, 0.98)); b.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var f := UIKit.font()
	if f: b.add_theme_font_override("font", f)
	box.add_child(a); box.add_child(b)
	box.modulate.a = 0.0
	_story_layer.add_child(box)
	var t := create_tween()
	t.tween_property(box, "modulate:a", 1.0, 0.9)
	t.tween_interval(2.4)
	t.tween_property(box, "modulate:a", 0.0, 1.0)
	t.tween_callback(box.queue_free)

const UIKit = preload("res://Scene/UI/ui_kit.gd")

## Big framed card. card = {top, title, subtitle, line}. With stats it also lists
## time, deaths and memories. Waits for a key, then loads next_scene.
func show_end_card(card: Dictionary, stats := false, goto := ""):
	player.can_control = false
	clear_story()
	await create_tween().tween_property(_story_bg, "color:a", 1.0, 1.2).finished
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
	var lotus := TextureRect.new()
	lotus.texture = load("res://assets/fx/lotus_hairpin.png")
	lotus.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	lotus.custom_minimum_size = Vector2(48, 48)
	lotus.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	lotus.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	v.add_child(lotus)
	var parts := [
		[card.get("top", ""), 18, Color(0.95, 0.68, 0.82)],
		[card.get("title", ""), 52, Color.WHITE],
		[card.get("subtitle", ""), 30, Color(1, 0.85, 0.93)],
		["", 8, Color.WHITE],
		[card.get("line", ""), 20, Color(1, 1, 1, 0.8)],
	]
	for i in parts.size():
		var p: Array = parts[i]
		var l := _label(p[0], p[1], p[2])
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.add_theme_constant_override("outline_size", 0)
		if i == 1 and UIKit.font():
			l.add_theme_font_override("font", UIKit.font())   # title in the Zen title font
		v.add_child(l)
	if stats:
		var gap := Control.new(); gap.custom_minimum_size = Vector2(0, 6)
		v.add_child(gap)
		var row := HBoxContainer.new()
		row.alignment = BoxContainer.ALIGNMENT_CENTER
		row.add_theme_constant_override("separation", 34)
		for s in [["TIME", state.play_time_text()], ["MEMORIES", "%d / %d" % [state.memories.size(), GameState.TOTAL_MEMORIES]], ["FALLS", str(state.deaths)]]:
			var col := VBoxContainer.new()
			col.add_theme_constant_override("separation", 0)
			var k := _label(s[0], 14, Color(0.95, 0.68, 0.82)); k.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			var val := _label(s[1], 26, Color.WHITE); val.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			val.add_theme_constant_override("outline_size", 0); k.add_theme_constant_override("outline_size", 0)
			col.add_child(k); col.add_child(val)
			row.add_child(col)
		v.add_child(row)
	frame.modulate.a = 0.0
	_story_box.add_child(frame)
	await create_tween().tween_property(frame, "modulate:a", 1.0, 1.0).finished
	var hint := story_text("Press Space to continue", 16, Color(1, 1, 1, 0.6))
	var blink := hint.create_tween().set_loops()
	blink.tween_property(hint, "modulate:a", 0.3, 0.7)
	blink.tween_property(hint, "modulate:a", 1.0, 0.7)
	await get_tree().create_timer(0.6).timeout
	await wait_for_continue()
	await create_tween().tween_property(frame, "modulate:a", 0.0, 0.6).finished
	get_tree().change_scene_to_file(goto if goto != "" else next_scene)

## Fade to black and load another map, keeping HP.
func travel_to(scene_path: String):
	player.can_control = false
	state.hp = player.health
	await create_tween().tween_property(_story_bg, "color:a", 1.0, 1.0).finished
	get_tree().change_scene_to_file(scene_path)

# ================================================================ process

func _process(delta):
	_level_process(delta)
	_update_skill_bar()
	var show_hud: bool = player.can_control and not DialogManager.is_dialog_active
	_hud_layer.visible = show_hud
	_compass_layer.visible = show_hud

func _physics_process(_delta):
	var follow := player.global_position + Vector2(-60, -230)
	_petals.global_position = follow
	_ash.global_position = follow
	_update_compass()
	_process_butterflies()

# ================================================================ deaths

func set_checkpoint(pos: Vector2):
	checkpoint_pos = pos

func _on_player_died_base():
	state.deaths += 1
	banner_flash("You fell... try again")
	player.respawn(checkpoint_pos)
	_on_respawn()

# ================================================================ memory petals

## Called by memory_petal.gd when the player touches it.
func collect_memory(petal: Node):
	var lines: Array = petal.lines
	state.add_memory(petal.memory_id)
	_update_memories()
	banner_flash("Memory recovered  %d / %d" % [state.memories.size(), GameState.TOTAL_MEMORIES])
	if lines.size() > 0:
		player.can_control = false
		await get_tree().create_timer(0.8).timeout
		await cutscene(lines)

func _update_memories():
	_memories_label.text = "Memories  %d / %d" % [state.memories.size(), GameState.TOTAL_MEMORIES]

# ================================================================ HUD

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

	box.add_child(_label(chapter_title, 14, Color(0.95, 0.68, 0.82)))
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
	_hp_text = _label("", 12, Color(1, 1, 1, 0.8))
	hp_row.add_child(_hp_text)
	_memories_label = _label("", 13, Color(1, 0.85, 0.93, 0.9))
	box.add_child(_memories_label)

	_banner = _label("", 40, Color(1, 0.93, 0.96))
	_banner.set_anchors_preset(Control.PRESET_CENTER)
	_banner.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_banner.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_banner.grow_vertical = Control.GROW_DIRECTION_BOTH
	_banner.modulate.a = 0.0
	layer.add_child(_banner)

	_build_skill_bar(layer)

	_fade = ColorRect.new()
	_fade.color = Color(0.05, 0.03, 0.06, 0.0)
	_fade.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(_fade)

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

func say(text: String):
	_objective.text = text
	_objective.modulate = Color(1.6, 1.3, 1.5)
	create_tween().tween_property(_objective, "modulate", Color.WHITE, 0.4)

func banner_flash(text: String):
	_banner.text = text
	var t := create_tween()
	t.tween_property(_banner, "modulate:a", 1.0, 0.25)
	t.tween_interval(1.4)
	t.tween_property(_banner, "modulate:a", 0.0, 0.5)

func _on_player_health(current: int, maximum: int):
	_hp_bar.max_value = maximum
	_hp_bar.value = current
	_hp_text.text = "%d" % current

# ================================================================ compass (top centre)

func _build_compass():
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

func _update_compass():
	var target = objective_target()
	if target == null or step < 0:
		_compass.visible = false
		return
	_compass.visible = true
	var center := player.global_position + Vector2(0, -22)
	var dist := center.distance_to(target)
	if dist < 70:
		_arrow.visible = false
		_compass_label.text = target_name() + "  ·  here"
	else:
		_arrow.visible = true
		_arrow.rotation = (target - center).angle()
		_compass_label.text = "%s  ·  %dm" % [target_name(), int(dist / 32.0)]

func nearest(nodes: Array):
	var best = null
	var best_d := INF
	for n in nodes:
		if not is_instance_valid(n):
			continue
		var d := player.global_position.distance_to(n.global_position)
		if d < best_d:
			best_d = d
			best = n.global_position
	return best

# ================================================================ atmosphere

func _build_atmosphere():
	_tint = CanvasModulate.new()
	_tint.color = Color(1.0, 0.93, 0.95)
	add_child(_tint)

	var ray_tex: Texture2D = load("res://assets/fx/light_ray.png")
	var add_mat := CanvasItemMaterial.new()
	add_mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_rays = Node2D.new()
	_rays.name = "LightRays"
	_rays.z_index = 20
	add_child(_rays)
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for i in int(map_size.x / 140.0) + 1:
		var r := Sprite2D.new()
		r.texture = ray_tex
		r.material = add_mat
		r.centered = false
		r.position = Vector2(80 + i * 140 + rng.randf_range(-30, 30), -40)
		r.rotation = deg_to_rad(-28)
		r.scale = Vector2(rng.randf_range(0.8, 1.6), rng.randf_range(2.6, 3.4) * map_size.y / 768.0)
		r.modulate = Color(1, 0.9, 0.92, rng.randf_range(0.10, 0.18))
		_rays.add_child(r)
		var t := r.create_tween().set_loops()
		t.tween_property(r, "modulate:a", r.modulate.a * 0.45, rng.randf_range(2.5, 4.0))
		t.tween_property(r, "modulate:a", r.modulate.a, rng.randf_range(2.5, 4.0))

	_petals = _make_particles(load("res://assets/fx/petal.png"), 70, Color(1, 1, 1, 0.9))
	_petals.name = "Petals"
	_ash = _make_particles(load("res://assets/fx/ash_flake.png"), 90, Color(0.85, 0.83, 0.9, 0.8))
	_ash.name = "Ash"
	_ash.gravity = Vector2(10, 4)
	_ash.angular_velocity_min = -30.0
	_ash.angular_velocity_max = 30.0

func _make_particles(tex: Texture2D, amount: int, color: Color) -> CPUParticles2D:
	var p := CPUParticles2D.new()
	p.z_index = 25
	p.texture = tex
	p.amount = amount
	p.lifetime = 9.0
	p.preprocess = 9.0
	p.local_coords = false
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	p.emission_rect_extents = Vector2(420, 10)
	p.direction = Vector2(0.6, 1)
	p.spread = 20.0
	p.gravity = Vector2(6, 10)
	p.initial_velocity_min = 12.0
	p.initial_velocity_max = 26.0
	p.angular_velocity_min = -90.0
	p.angular_velocity_max = 90.0
	p.angle_max = 360.0
	p.scale_amount_min = 0.7
	p.scale_amount_max = 1.3
	p.color = color
	add_child(p)
	return p

const SAKURA_TINT := Color(1.0, 0.93, 0.95)
const ASH_TINT := Color(0.56, 0.55, 0.63)
const ASH_TREE := Color(0.55, 0.52, 0.58)

## Blend the world between sakura (0) and ash (1).
func set_ash(amount: float, time := 2.0):
	ash_amount = amount
	var col := SAKURA_TINT.lerp(ASH_TINT, amount)
	# blossoming trees lose their colour under the ash
	var tree_col := Color.WHITE.lerp(ASH_TREE, amount)
	var forest := get_node_or_null("ActorsAndProps/Forest")
	if forest:
		for tr in forest.get_children():
			if String(tr.name).begins_with("Bloom"):
				if time <= 0.0:
					tr.self_modulate = tree_col
					for c in tr.get_children():
						if c is CanvasItem: c.self_modulate = tree_col
				else:
					for c in tr.get_children():
						if c is CanvasItem:
							c.create_tween().tween_property(c, "self_modulate", tree_col, time)
	if time <= 0.0:
		_tint.color = col
		_petals.modulate.a = 1.0 - amount
		_ash.modulate.a = amount
		_rays.modulate.a = 1.0 - amount * 0.8
		return
	var t := create_tween().set_parallel()
	t.tween_property(_tint, "color", col, time)
	t.tween_property(_petals, "modulate:a", 1.0 - amount, time)
	t.tween_property(_ash, "modulate:a", amount, time)
	t.tween_property(_rays, "modulate:a", 1.0 - amount * 0.8, time)

func _build_decor():
	var rng := RandomNumberGenerator.new()
	rng.seed = 42
	var ground := Node2D.new()
	ground.name = "FallenPetals"
	ground.z_index = -1
	add_child(ground)
	var patch: Texture2D = load("res://assets/fx/petal_patch.png")
	for area in decor_areas:
		for i in 9:
			var sp := Sprite2D.new()
			sp.texture = patch
			sp.position = area.position + Vector2(rng.randf() * area.size.x, rng.randf() * area.size.y)
			sp.flip_h = rng.randf() < 0.5
			sp.flip_v = rng.randf() < 0.5
			ground.add_child(sp)
	var tex: Texture2D = load("res://assets/fx/butterfly.png")
	for area in decor_areas:
		for i in 2:
			add_butterfly(area.position + Vector2(rng.randf() * area.size.x, rng.randf() * area.size.y), tex)

func add_butterfly(home: Vector2, tex: Texture2D = null):
	var b := Sprite2D.new()
	b.texture = tex if tex else load("res://assets/fx/butterfly.png")
	b.hframes = 2
	b.z_index = 22
	b.set_meta("home", home)
	b.set_meta("phase", randf() * TAU)
	b.set_meta("speed", randf_range(0.4, 0.8))
	add_child(b)
	_butterflies.append(b)
	return b

func _process_butterflies():
	var t := Time.get_ticks_msec() / 1000.0
	for b in _butterflies:
		var ph: float = b.get_meta("phase")
		var sp: float = b.get_meta("speed")
		var home: Vector2 = b.get_meta("home")
		b.position = home + Vector2(sin(t * sp + ph) * 40, sin(t * sp * 2 + ph) * 14 - 18)
		b.frame = int(t * 8 + ph * 3) % 2

func _build_bounds():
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

# ================================================================ virtual

func _level_ready(): pass
func _level_process(_delta: float): pass
func _on_player_action(_action: String): pass
func _on_respawn(): pass
## Where the current objective is (null = nothing to point at).
func objective_target(): return null
func target_name() -> String: return ""
