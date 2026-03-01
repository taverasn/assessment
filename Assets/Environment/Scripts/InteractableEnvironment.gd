extends RigidBody3D
class_name InteractableEnvironment

enum State { CLOSED, OPENED, MOVING }
enum Axis {NONE, X, Y, Z}

# open and close forces may need to be need negative or positive or both the same 
# depending on if the interaction causes linear or angular movement
@export var open_force: float = 1.0
@export var close_force: float = -1.0

# minimum velocity to be considered moving
@export var velocity_threshold: float = 0.05

# rotation axis limits
@export var upper_limit : float = 0
@export var lower_limit : float = 0

# we only use the moving state for when limit axis isnt NONE
# this is to prevent "bouncing" at upper and lower limits
@export var limit_axis : Axis = Axis.NONE

@export var force_direction : Axis = Axis.Z
@export var interaction_cooldown : float = 0.2

var current_state : State = State.CLOSED
var cooldown_timer: float = 0.0

func _physics_process(_delta: float) -> void:
	# Only check limits if we are moving
	if current_state == State.MOVING:
		if cooldown_timer > 0:
			cooldown_timer -= _delta
			return
		var speed = linear_velocity.length()
		
		# Check if we've hit a boundary
		var check_rotation : float
		match limit_axis:
			Axis.X:
				check_rotation = rotation.x
			Axis.Y:
				check_rotation = rotation.y
			Axis.Z:
				check_rotation = rotation.z
		
		var hit_upper = check_rotation >= deg_to_rad(upper_limit) and speed > velocity_threshold
		var hit_lower = check_rotation <= deg_to_rad(lower_limit) and speed > velocity_threshold
		
		if hit_upper or hit_lower:
			freeze = true
			linear_velocity = Vector3.ZERO
			angular_velocity = Vector3.ZERO
			current_state = State.OPENED if hit_upper else State.CLOSED

func interact() -> void:
	# Dont interact if we're in motion
	if linear_velocity.length() > velocity_threshold:
		return
	freeze = false
	cooldown_timer = interaction_cooldown
	var local_forward : Vector3
	match force_direction:
		Axis.X:
			local_forward = global_transform.basis.x
		Axis.Y:
			local_forward = global_transform.basis.y
		Axis.Z:
			local_forward = global_transform.basis.z
	
	match current_state:
		State.CLOSED:
			_apply_move_force(local_forward * open_force) 
			current_state = State.OPENED if limit_axis == Axis.NONE else State.MOVING
		State.OPENED:
			_apply_move_force(local_forward * close_force)
			current_state = State.CLOSED if limit_axis == Axis.NONE else State.MOVING

func _apply_move_force(direction: Vector3):
	apply_central_impulse(direction)
	await get_tree().create_timer(0.5).timeout
