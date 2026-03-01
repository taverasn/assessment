extends CharacterBody3D

@export_group("Movement")
@export var speed: float = 10.0
@export var jump_velocity: float = 5.0
@export var acceleration: float = 15.0
@export var friction: float = 10.0
@export var air_control: float = 0.3

@export_group("Look Settings")
@export var mouse_sensitivity : float = 0.002
@export var vertical_clamp_up : float = 80.0
@export var vertical_clamp_down : float = -80.0

@onready var head: Node3D = $Head
@onready var camera: Camera3D = $Head/Camera3D

var gravity = ProjectSettings.get_setting("physics/3d/default_gravity")
var vertical_rotation : float = 0.0
var picked_object

func _ready():
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _unhandled_input(event):
	if event is InputEventMouseMotion:
		# Horizontal rotation: Rotate the whole body
		rotate_y(-event.relative.x * mouse_sensitivity)
		
		# Vertical rotation: Rotate only the camera/head
		vertical_rotation -= event.relative.y * mouse_sensitivity
		vertical_rotation = clamp(vertical_rotation, deg_to_rad(vertical_clamp_down), deg_to_rad(vertical_clamp_up))
		camera.rotation.x = vertical_rotation

func _physics_process(delta: float):
	# Gravity
	if not is_on_floor():
		velocity.y -= gravity * delta
	
	# Jump
	if Input.is_action_just_pressed("jump") and is_on_floor():
		velocity.y = jump_velocity
	
	# Input direction
	var input_dir = Input.get_vector("left", "right", "forward", "backward")
	var direction = (transform.basis * Vector3(input_dir.x, 0, input_dir.y)).normalized()
	
	# Movement
	var target_vel = direction * speed
	var accel_to_use = acceleration if is_on_floor() else acceleration * air_control
	
	if direction:
		# Move toward the target velocity
		velocity.x = lerp(velocity.x, target_vel.x, accel_to_use * delta)
		velocity.z = lerp(velocity.z, target_vel.z, accel_to_use * delta)
	else:
		# Apply friction when no input is given
		velocity.x = lerp(velocity.x, 0.0, friction * delta)
		velocity.z = lerp(velocity.z, 0.0, friction * delta)
	
	move_and_slide()
	check_interaction()

# Check for and interact with available objects based off center screen position
func check_interaction():
	# Get mouse position
	var space_state = get_world_3d().direct_space_state
	var mouse_pos = get_viewport().get_size() / 2
	
	# Get Objects in view
	var origin = camera.project_ray_origin(mouse_pos)
	var end = origin + camera.project_ray_normal(mouse_pos) * 5.0 
	var query = PhysicsRayQueryParameters3D.create(origin, end)
	
	# Add self to exlusion list
	query.exclude = [get_rid()]
	
	var result = space_state.intersect_ray(query)
	var hit_node = null
	if result:
		hit_node = result.collider
	
	if Input.is_action_pressed("interact") and hit_node:
		if hit_node is InteractableEnvironment:
			hit_node.interact()
		
	if Input.is_action_pressed("pick_up"):
		if hit_node and hit_node is Item and picked_object == null:
			hit_node.pick_up_object($CarryObjectMarker)
			# need to wait here so item doesnt get dropped as soon as its picked up
			await get_tree().create_timer(0.1).timeout
			picked_object = hit_node
		elif picked_object:
			picked_object.drop_object()
			# need to wait here so item doesnt get picked up as soon as its dropped
			await get_tree().create_timer(0.1).timeout
			picked_object = null
