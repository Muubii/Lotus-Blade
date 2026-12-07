extends "res://Scene/levels_common/level_base.gd"
## Chapter I, part 1: the Outer Sanctuary (tutorial).
## Objectives, the elder, the guardians, Yuna's hairpin, then the portal to the Ash Grove.
## Shared HUD / compass / atmosphere live in level_base.gd.

@onready var sage = $ActorsAndProps/Sage
@onready var dummies: Array = $ActorsAndProps/Dummies.get_children()
@onready var golems: Array = $ActorsAndProps/Golems.get_children()
@onready var portal: Node2D = $ActorsAndProps/Portal
@onready var checkpoint: Marker2D = $Checkpoint

const STORY = preload("res://Scene/tutorial/story_tutorial.gd")
const GROVE := "res://Scene/Levels/AshGrove/ash_grove.tscn"

var _moved_from := Vector2.ZERO
var _dummies_broken := 0
var _golems_left := 0
var _hairpin: Node2D
var _last_golem_pos := Vector2.ZERO

func _init():
	chapter_title = "CHAPTER I  ·  OUTER SANCTUARY"
	decor_areas = [
		Rect2(60, 660, 380, 100),   # start courtyard
		Rect2(150, 390, 480, 120),  # training meadow
		Rect2(300, 130, 330, 150),  # sage garden
		Rect2(40, 190, 180, 130),   # portal plateau
	]

func _level_ready():
	state.reset()        # this is where a new run starts
	player.heal(player.health_max)
	checkpoint_pos = checkpoint.global_position
	for d in dummies:
		d.broken.connect(_on_dummy_broken)
	_golems_left = golems.size()
	for g in golems:
		g.active = false
		g.died.connect(_on_golem_died)
	sage.talked.connect(_on_sage_talked)

	sage.early_conversation = conv(STORY.ELDER_EARLY)
	sage.main_conversation = conv(STORY.ELDER_MAIN)
	$ActorsAndProps/Decor/SignStart.text = STORY.SIGN_START
	$ActorsAndProps/Decor/SignPortal.text = STORY.SIGN_PORTAL
	for p in get_tree().get_nodes_in_group("memory_petal"):
		p.lines = STORY.MEMORIES.get(p.memory_id, [])
	_play_intro()

func _play_intro():
	player.can_control = false
	await story_cards(STORY.INTRO_CARDS)
	await talk(STORY.FLASHBACK)
	await fade_story_out(1.6)
	await talk(STORY.WAKE_UP)
	player.can_control = true
	_moved_from = player.global_position
	_set_step(0)

# ---------------------------------------------------------------- steps

## Steps: 0 move, 1 stairs, 2 dummies, 3 dash, 4 lotus burst, 5 elder, 6 golems,
##        7 pick up hairpin, 8 portal, 9 leaving
func _set_step(s: int):
	step = s
	match step:
		0: say("Use  W A S D  to move")
		1: say("Follow the pink arrow up the stairs")
		2: say("Left click to slash  -  click 3x fast for a spin combo\nBreak the training dummies  0/%d" % dummies.size())
		3: say("Press  SHIFT  to dash\nYou can't be hit while dashing")
		4: say("Press  Right click  or  Q  for Lotus Burst\nIt hits everything around you")
		5:
			sage.ready_to_teach = true
			say("Talk to Elder Moku  (press E)")
		6: say("Defeat the corrupted guardians  0/%d\nCombo, dash away from slams, use Lotus Burst" % golems.size())
		7: say("Something glints in the rubble...")
		8: say("The portal has awakened\nFollow Yuna - step inside")

func _level_process(_delta):
	match step:
		0:
			if player.global_position.distance_to(_moved_from) > 60:
				_set_step(1)
		1:
			if player.global_position.y < 560:
				set_checkpoint(player.global_position)
				_set_step(2)
		7:
			if _hairpin and player.global_position.distance_to(_hairpin.global_position) < 18:
				_collect_hairpin()
		8:
			if player.global_position.distance_to(portal.global_position + Vector2(0, -10)) < 26:
				step = 9
				_enter_portal()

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
		say("Left click to slash  -  click 3x fast for a spin combo\nBreak the training dummies  %d/%d" % [_dummies_broken, dummies.size()])
		if _dummies_broken >= dummies.size():
			_set_step(3)

func _on_sage_talked():
	if step == 5:
		set_checkpoint(player.global_position)
		for g in golems:
			g.active = true
		_set_step(6)

func _on_golem_died():
	_golems_left -= 1
	for g in golems:
		if is_instance_valid(g) and g.health <= 0:
			_last_golem_pos = g.global_position
	if step == 6:
		say("Defeat the corrupted guardians  %d/%d\nCombo, dash away from slams, use Lotus Burst" % [golems.size() - _golems_left, golems.size()])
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
	state.flags["hairpin"] = true
	await cutscene(STORY.HAIRPIN)
	_activate_portal()
	_set_step(8)

func _activate_portal():
	var spr: AnimatedSprite2D = portal.get_node("Portal")
	spr.play("ancient_ruins_activating")
	await spr.animation_finished
	spr.play("ancient_ruins_activated_loop")

func _enter_portal():
	player.can_control = false
	state.hp = player.health
	var t := create_tween()
	t.tween_property(player, "modulate", Color(2, 1.4, 1.8, 0.0), 0.8)
	await t.finished
	clear_story()
	await create_tween().tween_property(_story_bg, "color:a", 1.0, 0.8).finished
	await story_cards(STORY.PORTAL_CARDS)
	get_tree().change_scene_to_file(GROVE)

func _on_respawn():
	for g in golems:
		if is_instance_valid(g) and g.health > 0:
			g.health = g.max_health

# ---------------------------------------------------------------- compass

func objective_target():
	match step:
		0, 1:
			return $StairsMarker.global_position
		2:
			return nearest(dummies.filter(func(d): return d.hits < d.hits_to_break))
		5:
			return sage.global_position
		6:
			return nearest(golems.filter(func(g): return is_instance_valid(g) and g.health > 0))
		7:
			return _hairpin.global_position if _hairpin else null
		8:
			return portal.global_position + Vector2(0, -10)
	return null

func target_name() -> String:
	match step:
		0, 1: return "Stairs"
		2: return "Training dummy"
		5: return "Elder Moku"
		6: return "Guardian"
		7: return "Glinting object"
		8: return "Portal"
	return ""
