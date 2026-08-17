extends Node

@onready var unfolder: Unfolder = $"../Unfolder"
@onready var auto_toggle = $"../CanvasLayer/Bottom/HBoxContainer/AutoToggle"
@onready var auto_speed = $"../CanvasLayer/Bottom/HBoxContainer/AutoSpeed"
var rem := 0.0

func _process(delta):
	update_heads(delta)


func update_heads(delta):
	rem += delta * auto_speed.value
	if rem < 1.0: return
	rem = 0.0
	if Input.is_key_pressed(KEY_SPACE) or auto_toggle.button_pressed:
		var h1 = unfolder.get_head([1, 2], -1)
		#var h2 = unfolder.get_head([1, 2], -2)
		#var h3 = unfolder.get_head([1, 2], -3)
		step_head(h1)
		#step_head(h2)
		#step_head(h3)
	if Input.is_key_pressed(KEY_SHIFT):
		step_head(unfolder.get_head([1, 2], 0))
	if Input.is_key_pressed(KEY_R):
		step_head(unfolder.random_head([1, 2]))


func step_head(head: Head):
	if head != null:
		unfolder.step(head)
