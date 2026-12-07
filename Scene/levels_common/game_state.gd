extends Node
## Progress for the current run, carried between maps: HP, memories found, deaths, play time.
## Works without an autoload:  GameState.of(self).memories
## Reset when the player starts a New Game.

const TOTAL_MEMORIES := 6

var hp := -1                 # -1 = full health on the next map
var memories: Array = []     # ids of memory petals found
var deaths := 0
var start_msec := 0
var flags := {}

static var _instance: Node

static func of(node: Node) -> Node:
	if _instance == null or not is_instance_valid(_instance):
		_instance = load("res://Scene/levels_common/game_state.gd").new()
		_instance.name = "GameState"
		_instance.start_msec = Time.get_ticks_msec()
		node.get_tree().root.add_child.call_deferred(_instance)
	return _instance

func reset():
	hp = -1
	memories = []
	deaths = 0
	flags = {}
	start_msec = Time.get_ticks_msec()

func has_memory(id: String) -> bool:
	return id in memories

func add_memory(id: String):
	if not has_memory(id):
		memories.append(id)

func play_time_text() -> String:
	var s := int((Time.get_ticks_msec() - start_msec) / 1000)
	return "%d:%02d" % [s / 60, s % 60]
