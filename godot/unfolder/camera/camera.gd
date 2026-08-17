extends Camera3D

const Parity = preload("res://head/parity.gd").Parity

@onready
var unfolder: Unfolder = $"../Unfolder"

var rot = Vector2(0, 0)
var vel = Vector3(0, 0, 0)
var rot_speed = 0.005
var vel_speed = 10
var rot_decay = 20
var vel_decay = 5

func _process(delta):
	var mbr = int(Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT))
	var dir = Vector2(
		int(Input.is_key_pressed(KEY_D)) - int(Input.is_key_pressed(KEY_A)),
		int(Input.is_key_pressed(KEY_S)) - int(Input.is_key_pressed(KEY_W)))
		
	var target_rot = mouse_delta/delta * mbr
	var target_vel = Vector3(dir.x, dir.y * (mbr - 1), dir.y * mbr)
	
	rot = rot.lerp(target_rot, 1.0 - exp(-rot_decay*delta))
	vel = vel.lerp(target_vel, 1.0 - exp(-vel_decay*delta))
	
	rotate(Vector3(0, -1, 0), rot.x * rot_speed * delta)
	rotate_object_local(Vector3(-1, 0, 0), rot.y * rot_speed * delta)
	translate_object_local(vel * vel_speed * delta)
	
	mouse_delta = Vector2.ZERO


func _unhandled_input(event):
	match event:
		var mouse_motion_event when event is InputEventMouseMotion:
			handle_mouse_motion(mouse_motion_event)
		var mouse_button_event when event is InputEventMouseButton:
			handle_mouse_button(mouse_button_event)


var mouse_delta: Vector2
func handle_mouse_motion(mouse_motion_event: InputEventMouseMotion):
	mouse_delta += mouse_motion_event.relative


func handle_mouse_button(mouse_button_event: InputEventMouseButton):
	match mouse_button_event.button_index:
		MOUSE_BUTTON_RIGHT:
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED if mouse_button_event.pressed else Input.MOUSE_MODE_VISIBLE
		MOUSE_BUTTON_WHEEL_UP:
			vel_speed *= 1.1**mouse_button_event.factor
		MOUSE_BUTTON_WHEEL_DOWN:
			vel_speed /= 1.1**mouse_button_event.factor
