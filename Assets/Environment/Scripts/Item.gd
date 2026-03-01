extends RigidBody3D
class_name Item

func pick_up_object(parent : Node3D) -> void:
	reparent(parent)
	global_position = parent.global_position
	freeze = true
	sleeping = true
	
func drop_object() -> void:
	reparent(get_tree().current_scene)
	freeze = false
	sleeping = false
