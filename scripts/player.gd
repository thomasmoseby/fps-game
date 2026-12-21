extends CharacterBody3D
class_name Player

@onready var camera_pivot: Node3D = %CameraPivot
@onready var third_person_camera: Camera3D = %ThirdPersonCamera
@onready var first_person_camera: Camera3D = %FirstPersonCamera
@onready var mesh_instance_3d: MeshInstance3D = $MeshInstance3D

@export_group("Camera")
@export_range(0.0, 1.0) var mouse_sensitivity: float = 0.25
@export var _max_rotation_x_TP: float = 60.0
@export var _min_rotation_x_TP: float = -30.0
@export var _max_rotation_x_FP: float = 90.0
@export var _min_rotation_x_FP: float = -89.0
@export var _invert_camera: bool = false
enum CameraMode {THIRD_PERSON, FIRST_PERSON}
@export var _camera_mode: CameraMode = CameraMode.THIRD_PERSON

@export_group("Movement")
@export var move_speed: float = 8.0
@export var acceleration: float = 20.0
@export var jump_velocity: float = 5.0
@export var rotation_speed: float = 12.0
@export var can_jump: bool = true

var active_camera: Camera3D
var _camera_input_direction := Vector2.ZERO
var _last_movement_direction := Vector3.BACK

var _max_camera_rotation_x: float
var _min_camera_rotation_x: float

func _ready() -> void:
	# Set Camera mode
	if _camera_mode == CameraMode.THIRD_PERSON:
		active_camera = third_person_camera
		_max_camera_rotation_x = _max_rotation_x_TP
		_min_camera_rotation_x = _min_rotation_x_TP
		camera_pivot.rotation.x = deg_to_rad(-40.0)
	elif _camera_mode == CameraMode.FIRST_PERSON:
		active_camera = first_person_camera
		_max_camera_rotation_x = _max_rotation_x_FP
		_min_camera_rotation_x = _min_rotation_x_FP
		camera_pivot.rotation.x = deg_to_rad(0.0)
	active_camera.current = true
	

func _physics_process(delta: float) -> void:

	# Camera movement
	var _invert_val: float = -1.0 if _invert_camera else 1.0
	camera_pivot.rotation.x -= (_camera_input_direction.y * _invert_val) * delta
	camera_pivot.rotation.x = clamp(camera_pivot.rotation.x, 
	deg_to_rad(_min_camera_rotation_x), 
	deg_to_rad(_max_camera_rotation_x))
	camera_pivot.rotation.y -= _camera_input_direction.x  * delta
	_camera_input_direction = Vector2.ZERO
	
	# Add the gravity.
	if not is_on_floor():
		velocity += get_gravity() * delta

	# Handle jump.
	if Input.is_action_just_pressed("Jump") and is_on_floor() and can_jump:
		velocity.y = jump_velocity

	# Get the input direction and handle the movement/deceleration.
	# As good practice, you should replace UI actions with custom gameplay actions.
	var input_dir := Input.get_vector("Left", "Right", "Up", "Down")
	var forward := active_camera.global_basis.z
	var right := active_camera.global_basis.x
	var move_direction := forward * input_dir.y + right * input_dir.x
	move_direction.y = 0.0
	move_direction = move_direction.normalized()
	
	if move_direction:
		velocity.x = move_direction.x * move_speed
		velocity.z = move_direction.z * move_speed
	else:
		velocity.x = move_toward(velocity.x, 0, move_speed)
		velocity.z = move_toward(velocity.z, 0, move_speed)

	move_and_slide()
	
	if move_direction.length() > 0.1:
		_last_movement_direction = move_direction
	var target_angle := Vector3.BACK.signed_angle_to(_last_movement_direction, Vector3.UP)
	mesh_instance_3d.global_rotation.y = lerp_angle(mesh_instance_3d.rotation.y, target_angle, rotation_speed * delta)

func _input(event: InputEvent) -> void:
	if event.is_action_pressed("Left-click"): Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	if event.is_action_pressed("ui_cancel"): Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	
func _unhandled_input(event: InputEvent) -> void:
	var is_camera_motion : bool = (
		event is InputEventMouseMotion and 
		Input.get_mouse_mode() == Input.MOUSE_MODE_CAPTURED
	)
	if is_camera_motion:
		_camera_input_direction = event.screen_relative * mouse_sensitivity
		
