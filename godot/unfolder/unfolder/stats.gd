extends Node

@onready var unfolder: Unfolder = $"../Unfolder"
@onready var heads_meter = $"../CanvasLayer/Top/HBoxContainer/heads"
@onready var rules_meter = $"../CanvasLayer/Top/HBoxContainer/rules"
@onready var walks_meter = $"../CanvasLayer/Top/HBoxContainer/walks"

func _process(delta):
	update_stats()

func update_stats():
	heads_meter.text = "heads: " + str(len(unfolder.heads[0])) + ", " + str(len(unfolder.heads[1])) + ", " + str(len(unfolder.heads[2]))
	rules_meter.text = "rules: " + str(unfolder.new_rule_count) + ":" + str(unfolder.old_rule_count)
	walks_meter.text = "walks: " + str(unfolder.incomplete_walk_count) + "/" + str(unfolder.walk_count)
