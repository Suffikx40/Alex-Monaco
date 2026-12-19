extends Node3D

var waypoints: Array[Vector3] = []
var current_index := 0
var speed := 9.0
var main_ref: Node3D

func setup(points: Array[Vector3], move_speed: float, game_main: Node3D) -> void:
	waypoints = points
	speed = move_speed
	main_ref = game_main
	if waypoints.size() > 0:
		global_position = waypoints[0]
		current_index = 1 % waypoints.size()

func _process(delta: float) -> void:
	if waypoints.size() < 2:
		return
	var target := waypoints[current_index]
	var to_target := target - global_position
	to_target.y = 0.0
	var dist := to_target.length()
	if dist < 1.5:
		current_index = (current_index + 1) % waypoints.size()
		return
	var dir := to_target / dist
	var blocked := false
	if main_ref:
		var player_pos: Vector3 = main_ref.get_active_position()
		var to_player := player_pos - global_position
		to_player.y = 0.0
		if to_player.length() < 7.5 and to_player.length() > 0.01 and to_player.normalized().dot(dir) > 0.55:
			blocked = true
		elif main_ref.car:
			var to_car: Vector3 = main_ref.car.global_position - global_position
			to_car.y = 0.0
			if to_car.length() < 8.0 and to_car.length() > 0.01 and to_car.normalized().dot(dir) > 0.55:
				blocked = true
	if not blocked:
		global_position += dir * speed * delta
		var target_yaw := atan2(-dir.x, -dir.z)
		rotation.y = lerp_angle(rotation.y, target_yaw, delta * 6.0)
