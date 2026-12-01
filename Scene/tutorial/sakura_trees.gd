@tool
extends Node
## Applies the sakura shader to every tree under `target` whose name starts with
## one of `prefixes`. Runs in the editor too, so you can see the pink trees while mapping.

@export var target: NodePath = ^"../ActorsAndProps"
@export var prefixes: PackedStringArray = ["Trees", "BirchTrees"]
@export var shader: Shader = preload("res://Scene/tutorial/sakura.gdshader")

func _ready():
	apply()

func apply():
	var root := get_node_or_null(target)
	if root == null:
		return
	var mat := ShaderMaterial.new()
	mat.shader = shader
	for n in root.get_children():
		for p in prefixes:
			if String(n.name).begins_with(p):
				_set_material(n, mat)
				break

func _set_material(n: Node, mat: Material):
	if n is CanvasItem:
		n.material = mat
	for c in n.get_children():
		if c is CanvasItem:
			c.use_parent_material = true
			_set_material_children(c)

func _set_material_children(n: Node):
	for c in n.get_children():
		if c is CanvasItem:
			c.use_parent_material = true
			_set_material_children(c)
