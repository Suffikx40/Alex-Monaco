extends CharacterBody3D

var camera_pivot: Node3D
var camera: Camera3D
var body_collision: CollisionShape3D
var visual_root: Node3D
var left_leg: Node3D
var right_leg: Node3D
var left_arm: Node3D
var right_arm: Node3D
var speed := 6.2
var jump_velocity := 6.6
var gravity := 19.0
var move_input := Vector2.ZERO
var jump_requested := false
var cam_yaw := 0.0
var cam_pitch := -0.24
var walk_cycle := 0.0

func set_mobile_input(value: Vector2) -> void:
	move_input = value

func request_jump() -> void:
	jump_requested = true

func rotate_camera(delta_x: float, delta_y: float) -> void:
	cam_yaw -= delta_x * 0.0065
	cam_pitch = clamp(cam_pitch - delta_y * 0.0045, -0.75, 0.28)
	_apply_camera_rotation()

func reset_controls() -> void:
	move_input = Vector2.ZERO
	jump_requested = false
	velocity = Vector3.ZERO

func set_active_on_foot(active: bool) -> void:
	visible = active
	set_physics_process(active)
	if body_collision:
		body_collision.disabled = not active
	if camera:
		camera.current = active

func _apply_camera_rotation() -> void:
	if camera_pivot:
		camera_pivot.rotation = Vector3(cam_pitch, cam_yaw, 0.0)

func _ready() -> void:
	_apply_camera_rotation()

func _physics_process(delta: float) -> void:
	if not is_on_floor():
		velocity.y -= gravity * delta
	else:
		if jump_requested or (InputMap.has_action("jump") and Input.is_action_just_pressed("jump")):
			velocity.y = jump_velocity
		jump_requested = false
	var input_vec := move_input
	if input_vec.length() < 0.05:
		input_vec = _get_keyboard_input()
	if input_vec.length() > 1.0:
		input_vec = input_vec.normalized()
	if input_vec.length() > 0.08:
		var yaw_basis := Basis(Vector3.UP, cam_yaw)
		var forward := -yaw_basis.z
		var right := yaw_basis.x
		var world_dir := right * input_vec.x + forward * (-input_vec.y)
		world_dir.y = 0.0
		if world_dir.length() > 0.001:
			world_dir = world_dir.normalized()
			var move_speed: float = speed * clamp(input_vec.length(), 0.25, 1.0)
			velocity.x = world_dir.x * move_speed
			velocity.z = world_dir.z * move_speed
			if visual_root:
				var target_angle := atan2(-world_dir.x, -world_dir.z)
				visual_root.rotation.y = lerp_angle(visual_root.rotation.y, target_angle, delta * 11.0)
	else:
		velocity.x = move_toward(velocity.x, 0.0, speed * 8.0 * delta)
		velocity.z = move_toward(velocity.z, 0.0, speed * 8.0 * delta)
	move_and_slide()
	_animate_character(delta)

func _get_keyboard_input() -> Vector2:
	var x := 0.0
	var y := 0.0
	if InputMap.has_action("move_left") and Input.is_action_pressed("move_left"):
		x -= 1.0
	if InputMap.has_action("move_right") and Input.is_action_pressed("move_right"):
		x += 1.0
	if InputMap.has_action("move_forward") and Input.is_action_pressed("move_forward"):
		y -= 1.0
	if InputMap.has_action("move_back") and Input.is_action_pressed("move_back"):
		y += 1.0
	return Vector2(x, y)

func _animate_character(delta: float) -> void:
	var horiz_speed := Vector2(velocity.x, velocity.z).length()
	if horiz_speed > 0.35 and is_on_floor():
		walk_cycle += delta * horiz_speed * 2.2
		var swing := sin(walk_cycle) * 0.55
		if left_leg:
			left_leg.rotation.x = swing
		if right_leg:
			right_leg.rotation.x = -swing
		if left_arm:
			left_arm.rotation.x = -swing * 0.75
		if right_arm:
			right_arm.rotation.x = swing * 0.75
	else:
		if left_leg:
			left_leg.rotation.x = move_toward(left_leg.rotation.x, 0.0, delta * 8.0)
		if right_leg:
			right_leg.rotation.x = move_toward(right_leg.rotation.x, 0.0, delta * 8.0)
		if left_arm:
			left_arm.rotation.x = move_toward(left_arm.rotation.x, 0.0, delta * 8.0)
		if right_arm:
			right_arm.rotation.x = move_toward(right_arm.rotation.x, 0.0, delta * 8.0)
