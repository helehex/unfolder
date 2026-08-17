class_name Unfolder
extends Node

const Head = preload("res://head/head.gd")
const HeadScene = preload("res://head/head.tscn")
const EdgeScene = preload("res://head/edge.tscn")
const Parity = preload("res://head/parity.gd").Parity
var Voice = preload("res://voice/voice.tscn")

@export
var materials = [preload("res:///head/dead_material.tres"), preload("res://head/alive_material.tres"), preload("res://head/parity_material.tres")]


# This is an interactive enviroment with the asynchronous unfolder rule
# incomplete walks become complete walks which become new rules which become old rules

# 2D grid of heads
var cell_to_head: Dictionary[Vector2i, Head]

var id_to_cell: Array[Vector2i]

func get_global_coord(head: Head) -> Array[int]:
	var cell = head.cell
	var coord: Array[int] = [cell.y]
	while cell.x != 0:
		cell = id_to_cell[cell.x]
		coord.push_front(cell.y)
	return coord

# a dictionary of available heads.
# maps each heads identity to their world node.
# when a head is incremented, it 'dies'
# sorts heads by dead state

var heads = [{}, {}, {}]
var edges: Array[Node3D]

# apart from dying, incrementing a head also adds a rule to `new_rules`.
# trying to increment a dead head will put you under this new set of rules.
# ? you could trace the rules independently instead of removing the heads
var old_rules = [{}, {}]
var new_rules = [{}, {}]
var old_rule_count := 0
var new_rule_count := 0
var incomplete_walk_count := 0
var walk_count := 0

var voices = []

func _ready():
	clear()
	new_head(Vector2(0, 0), Parity.Dead)

	#voices = [Voice.instantiate(), Voice.instantiate(), Voice.instantiate()]
	#for parity in [0, 1, 2]:
		#add_child(voices[parity])
		#voices[parity].play()
	#voices[2].volume_db = -40
	#voices[0].stop()
	#voices[1].stop()


var mouse_over_head: Head = null
func _on_mouse_over_head(head: Head):
	mouse_over_head = head
	$Label.visible = head != null
	if head != null:
		$Label.text = str(get_global_coord(head))
		$Label.position = Vector3(head.position.x, head.position.y, 0.35)


func reach_head(parent: Head, id: int, parity: Parity) -> Head:
	var cell = Vector2(id, parent.cell.y + 1)
	
	# check whether this node has already been reached by a different head.
	var presence = cell_to_head.get(cell) as Head
	if presence != null:
		add_parent(presence, parent, parity)
		set_head_state(presence, parity)
		return presence
	
	# this is the first head to reach this identity.
	# instantiate a head node to follow it.
	presence = new_head(cell, parity)
	add_parent(presence, parent, parity)
	return presence


func new_head(cell: Vector2i, parity: Parity) -> Head:
	var head = HeadScene.instantiate() as Head
	add_child(head)
	head.mouse_over.connect(_on_mouse_over_head)
	head.head_incremented.connect(step)
	head.id = len(id_to_cell)
	id_to_cell.append(cell)
	head.cell = cell
	cell_to_head[cell] = head
	set_head_state(head, parity)
	var prev_cell = id_to_cell[cell.x]
	head.position = Vector3(prev_cell.y, -cell.y, -prev_cell.x)
	return head


func add_parent(head: Head, parent: Head, parity: Parity):
	head.incomplete_rules[parent] = parity
	if head.cell.x == parent.cell.x:
		walk_count += 1
		return
	
	if len(parent.incomplete_walks) == 0:
		head.incomplete_walks.append({parent.cell.x: true})
		incomplete_walk_count += 1
		return
	
	for walk in parent.incomplete_walks:
		if head.cell.x not in walk:
			var new_walk = walk.duplicate()
			new_walk[parent.cell.x] = true
			head.incomplete_walks.append(new_walk)
			incomplete_walk_count += 1
		else:
			walk_count += 1


func set_head_state(head: Head, parity: Parity):
	heads[head.parity].erase(head.id)
	head.parity = parity
	heads[parity][head.id] = head
	head.set_material(materials[parity])
	
	if mouse_over_head == head:
		$Label.text = str(get_global_coord(head))


func step(head: Head):
	if head.parity == Parity.Dead:
		return next_rule(head)
	
	set_head_state(head, Parity.Dead)
	for rule in head.incomplete_rules.keys():
		add_rule(rule, head, head.incomplete_rules[rule])
	if len(head.incomplete_walks) != 0:
		follow_rule(head)
	head.incomplete_rules = {}
	incomplete_walk_count -= len(head.incomplete_walks)
	head.incomplete_walks = []


func add_rule(src: Head, dst: Head, parity: int):
	add_dir_rule(src, dst, parity)
	add_dir_rule(dst, src, -parity)


func add_dir_rule(src: Head, dst: Head, parity: int):
	var rule = new_rules[int(parity < 0)].get(src.id, [])
	if not rule.has(dst.id):
		rule.append(dst.id)
		if parity > 0: new_edge(src, dst)
		new_rule_count += parity
		new_rules[int(parity < 0)][src.id] = rule


func new_edge(src: Head, dst: Head):
	var edge = EdgeScene.instantiate() as Node3D
	add_child(edge)
	edges.append(edge)
	edge.position = src.position
	edge.scale.z = src.position.distance_to(dst.position)
	edge.look_at(dst.position)


func next_rule(head: Head):
	var cell = Vector2(head.id, 0)
	clear()
	old_rules = new_rules
	new_rules = [{}, {}]
	follow_rule(new_head(cell, Parity.Dead))


func follow_rule(head: Head):
	var tail = reach_head(head, head.cell.x, Parity.Alive)
	for parity in [-1, 1]:
		for neighbor in old_rules[int(parity < 0)].get(head.cell.x, []):
				reach_head(head, neighbor, parity)


func clear():
	incomplete_walk_count = 0
	walk_count = 0
	old_rule_count = new_rule_count
	new_rule_count = 0
	for state in [0, 1, 2]:
		for node in heads[state].values():
			node.queue_free()
		heads[state] = {}
	for edge in edges:
		edge.queue_free()
	edges = []
	cell_to_head = {}


func get_head(priority = [2, 1], idx = -1) -> Head:
	for state in priority:
		if -len(heads[state]) <= idx and idx < len(heads[state]):
			return heads[state].values()[idx]
	return null


func random_head(priority = [2, 1]) -> Head:
	for state in priority:
		if len(heads[state]) != 0:
			return heads[state].values()[randi_range(0, len(heads[state]) - 1)]
	return null
