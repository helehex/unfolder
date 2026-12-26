class_name Head
extends Node3D

const Parity = preload("res://head/parity.gd").Parity

## heads can be dead, alive, or alive with parity
var parity := Parity.Dead

## the global id of this head, only used internally
var id: int

## the holographic coordinates of this head, ie. (x = old_id, y = depth)
## used to get global coordinates of this head, ie. ((..., depth), depth)
var cell: Vector2i


# completion is different from death:
# complete means this heads old_id is present in a parents walk
# no more heads will be created once a complete head dies

## a list of walks that this node does not complete
## [{walk}, {walk}]
var incomplete_walks = []

## a queue of new rules to be added once this head dies
## {parent, parent, parent}
var incomplete_rules = {}


func set_material(material: Material):
	$Mesh.set_surface_override_material(0, material)


#const pitch_stagger
const pitch_offset = [0.0/12.0, 12.0/12.0,  0.0/12.0]
const pitch_factor = [1.0/12.0,  1.0/12.0,   1.0/12.0]
func snap(audio_player: AudioStreamPlayer3D):
	audio_player.position = position
	var idx = parity + 1
	var note = (cell.x * pitch_factor[idx]) + pitch_offset[idx]
	audio_player.pitch_scale = 2.0**note


func _on_body_mouse_entered() -> void:
	mouse_over.emit(self)


func _on_body_mouse_exited() -> void:
	mouse_over.emit(null)


func _on_body_input_event(camera: Node, event: InputEvent, event_position: Vector3, normal: Vector3, shape_idx: int) -> void:
	if event is InputEventMouseButton:
		if event.button_index == 1 and event.pressed:
			head_incremented.emit(self)


signal mouse_over(head: Head)
signal head_incremented(head: Head)
