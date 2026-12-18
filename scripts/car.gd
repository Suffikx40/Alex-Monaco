extends CharacterBody3D

var camera_pivot: Node3D
var camera: Camera3D
var front_wheel_pivots: Array[Node3D] = []
var wheel_spinners: Array[Node3D] = []
var brake_light_mat: StandardMaterial3D
var headlight_mat: StandardMaterial3D

var gas_input := 0.0
var brake_input := 0.0
var steer_input := 0.0
var current_steer := 0.0
var car_speed := 0.0
var max_forward_speed := 28.0
var max_reverse_speed := -10.5
var acceleration := 15.0
var reverse_accel := 10.5
var brake_decel := 28.0
var coast_decel := 7.0
var turn_rate := 1.85
var gravity := 20.0
var enabled := false
var cam_orbit_yaw := 0.0
var cam_orbit_pitch := -0.22
var user_orbit_timer := 0.0

func set_controls(gas: float, steer: float, brake: float) -> void:
	gas_input = clamp(gas, 0.0, 1.0)
	steer_input = clamp(steer, -1.0, 1.0)
	brake_input = clamp(brake, 0.0, 1.0)

func reset_controls() -> void:
	gas_input = 0.0
	steer_input = 0.0
	brake_input = 0.0

func rotate_camera(delta_x: float, delta_y: float) -> void:
	cam_orbit_yaw -= delta_x * 0.006
	cam_orbit_pitch = clamp(cam_orbit_pitch - delta_y * 0.004, -0.65, 0.22)
	user_orbit_timer = 2.0

func get_speed_kmh() -> int:
	return int(round(abs(car_speed) * 3.6))

func set_headlights_night(is_night: bool) -> void:
	if headlight_mat:
		headlight_mat.emission_energy_multiplier = 3.2 if is_night else 0.7

func _physics_process(delta: float) -> void:
	var gas := gas_input
	var brake := brake_input
	var steer := steer_input
	if enabled:
		if gas < 0.05 and InputMap.has_action("move_forward") and Input.is_action_pressed("move_forward"):
			gas = 1.0
		if brake < 0.05 and InputMap.has_action("move_back") and Input.is_action_pressed("move_back"):
			brake = 1.0
		if abs(steer) < 0.05:
			var kb_steer := 0.0
			if InputMap.has_action("move_left") and Input.is_action_pressed("move_left"):
				kb_steer -= 1.0
			if InputMap.has_action("move_right") and Input.is_action_pressed("move_right"):
				kb_steer += 1.0
			steer = kb_steer
	else:
		gas = 0.0
		brake = 0.0
		steer = 0.0
	if enabled:
		if gas > 0.05 and brake <= 0.05:
			if car_speed < 0.0:
				car_speed = move_toward(car_speed, 0.0, brake_decel * delta)
			else:
				car_speed = move_toward(car_speed, max_forward_speed * gas, acceleration * delta)
		elif brake > 0.05:
			if car_speed > 0.4:
				car_speed = move_toward(car_speed, 0.0, brake_decel * delta)
			else:
				car_speed = move_toward(car_speed, max_reverse_speed * brake, reverse_accel * delta)
		else:
			car_speed = move_toward(car_speed, 0.0, coast_decel * delta)
	else:
		car_speed = move_toward(car_speed, 0.0, coast_decel * 1.8 * delta)
	current_steer = move_toward(current_steer, steer, delta * 5.5)
	if abs(car_speed) > 0.2:
		var speed_factor: float = clamp(abs(car_speed) / 6.5, 0.25, 1.0)
		var high_speed_damp: float = lerp(1.0, 0.62, clamp(abs(car_speed) / max_forward_speed, 0.0, 1.0))
		rotation.y -= current_steer * turn_rate * high_speed_damp * delta * sign(car_speed) * speed_factor
	var forward := -global_transform.basis.z
	velocity.x = forward.x * car_speed
	velocity.z = forward.z * car_speed
	if not is_on_floor():
		velocity.y -= gravity * delta
	else:
		velocity.y = 0.0
	move_and_slide()
	var hit_wall := false
	for i in range(get_slide_collision_count()):
		var col := get_slide_collision(i)
		if col and abs(col.get_normal().y) < 0.55:
			hit_wall = true
			break
	if hit_wall:
		car_speed *= 0.45
	for pivot in front_wheel_pivots:
		pivot.rotation.y = -current_steer * 0.42
	for spinner in wheel_spinners:
		spinner.rotation.x -= car_speed * delta * 2.4
	if brake_light_mat:
		brake_light_mat.emission_energy_multiplier = 3.0 if enabled and brake > 0.05 else 0.55
	if user_orbit_timer > 0.0:
		user_orbit_timer -= delta
	elif abs(car_speed) > 1.5:
		cam_orbit_yaw = lerp_angle(cam_orbit_yaw, 0.0, delta * 2.2)
	if camera_pivot:
		camera_pivot.rotation = Vector3(cam_orbit_pitch, cam_orbit_yaw, 0.0)
