extends Node3D

const PLAYER_SCRIPT = preload("res://scripts/player.gd")
const CAR_SCRIPT = preload("res://scripts/car.gd")
const HUD_SCRIPT = preload("res://scripts/mobile_hud.gd")
const TRAFFIC_SCRIPT = preload("res://scripts/traffic_car.gd")

const ENTER_CAR_DISTANCE := 5.8
const MISSION_CAPTURE_RADIUS := 4.8

var player: CharacterBody3D
var car: CharacterBody3D
var hud: CanvasLayer
var world_env: WorldEnvironment
var sky_material: ProceduralSkyMaterial
var sun: DirectionalLight3D
var driving := false
var time_of_day := 0.22
var money := 0
var missions_completed := 0
var has_active_mission := false
var mission_target := Vector3.ZERO
var mission_beacon: Node3D
var mission_ring: MeshInstance3D
var mission_spots: Array[Vector3] = [
	Vector3(0, 0, -60), Vector3(60, 0, -30), Vector3(60, 0, 60),
	Vector3(-30, 0, 60), Vector3(-60, 0, 0), Vector3(-60, 0, -60),
	Vector3(30, 0, -30), Vector3(30, 0, 30), Vector3(-30, 0, -30),
	Vector3(0, 0, 60)
]
var last_mission_idx := -1

func _ready() -> void:
	_setup_input_actions()
	_build_city()
	_create_player()
	_create_car()
	_create_traffic()
	_create_mission_beacon()
	_create_hud()
	_spawn_next_mission()
	_update_environment(0.0)
	_set_message("НОВОГРАД • Садитесь в авто и едьте к золотому маяку!")

func _setup_input_actions() -> void:
	_ensure_key_action("move_forward", [KEY_W, KEY_UP])
	_ensure_key_action("move_back", [KEY_S, KEY_DOWN])
	_ensure_key_action("move_left", [KEY_A, KEY_LEFT])
	_ensure_key_action("move_right", [KEY_D, KEY_RIGHT])
	_ensure_key_action("jump", [KEY_SPACE])

func _ensure_key_action(action_name: String, keys: Array) -> void:
	if not InputMap.has_action(action_name):
		InputMap.add_action(action_name)
	for keycode in keys:
		var ev := InputEventKey.new()
		ev.keycode = keycode
		InputMap.action_add_event(action_name, ev)

func _process(delta: float) -> void:
	_update_environment(delta)
	_update_mission(delta)

func _build_city() -> void:
	world_env = WorldEnvironment.new()
	var environment := Environment.new()
	environment.background_mode = Environment.BG_SKY
	environment.sky = Sky.new()
	sky_material = ProceduralSkyMaterial.new()
	environment.sky.sky_material = sky_material
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color(0.65, 0.74, 0.84)
	environment.ambient_light_energy = 0.8
	environment.fog_enabled = true
	environment.fog_density = 0.0038
	world_env.environment = environment
	add_child(world_env)
	sun = DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-48, -32, 0)
	add_child(sun)
	_box(self, "Ground", Vector3(0, -0.55, 0), Vector3(196, 1, 196), Color(0.17, 0.29, 0.19), true)
	for p in [-60.0, -30.0, 0.0, 30.0, 60.0]:
		_box(self, "Road_X", Vector3(0, -0.04, p), Vector3(180, 0.08, 10), Color(0.11, 0.12, 0.13), true)
		_box(self, "Road_Z", Vector3(p, -0.035, 0), Vector3(10, 0.08, 180), Color(0.11, 0.12, 0.13), true)
		_box(self, "Lane_X", Vector3(0, 0.02, p), Vector3(180, 0.025, 0.13), Color(0.86, 0.75, 0.42), false)
		_box(self, "Lane_Z", Vector3(p, 0.02, 0), Vector3(0.13, 0.025, 180), Color(0.86, 0.75, 0.42), false)
	for x in [-75.0, -45.0, -15.0, 15.0, 45.0, 75.0]:
		for z in [-75.0, -45.0, -15.0, 15.0, 45.0, 75.0]:
			if abs(x) < 20 and abs(z) < 20:
				continue
			_box(self, "Sidewalk", Vector3(x, 0.05, z), Vector3(18, 0.18, 18), Color(0.36, 0.38, 0.39), true)
			var h := randf_range(7.0, 18.0)
			var col: Color = [Color(0.35,0.40,0.47), Color(0.48,0.43,0.37), Color(0.29,0.36,0.42)][randi_range(0,2)]
			_box(self, "Building", Vector3(x + randf_range(-2,2), h * 0.5 + 0.15, z + randf_range(-2,2)), Vector3(randf_range(9,14), h, randf_range(9,14)), col, true)
	for p in [Vector3(0,0,-90),Vector3(0,0,90),Vector3(-90,0,0),Vector3(90,0,0)]:
		var size := Vector3(182,2,1.4) if abs(p.z) > 0 else Vector3(1.4,2,182)
		_box(self,"MapBorder",p+Vector3(0,1,0),size,Color(0.28,0.31,0.35),true)

func _box(parent: Node3D, node_name: String, pos: Vector3, dimensions: Vector3, color: Color, collision: bool) -> MeshInstance3D:
	var mesh_node := MeshInstance3D.new()
	mesh_node.name = node_name
	var box_mesh := BoxMesh.new()
	box_mesh.size = dimensions
	mesh_node.mesh = box_mesh
	mesh_node.position = pos
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = 0.78
	mesh_node.material_override = mat
	parent.add_child(mesh_node)
	if collision:
		var body := StaticBody3D.new()
		body.position = pos
		parent.add_child(body)
		var shape_node := CollisionShape3D.new()
		var shape := BoxShape3D.new()
		shape.size = dimensions
		shape_node.shape = shape
		body.add_child(shape_node)
	return mesh_node

func _create_player() -> void:
	player = CharacterBody3D.new()
	player.name = "Player"
	player.set_script(PLAYER_SCRIPT)
	player.position = Vector3(-2.5, 0.35, 6)
	add_child(player)
	var collision := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.42
	capsule.height = 1.8
	collision.shape = capsule
	collision.position.y = 0.9
	player.add_child(collision)
	player.body_collision = collision
	var visual := Node3D.new()
	visual.position.y = 0.9
	player.add_child(visual)
	player.visual_root = visual
	_box(visual, "Torso", Vector3(0,0.05,0), Vector3(0.65,0.85,0.35), Color(0.12,0.25,0.55), false)
	_box(visual, "Head", Vector3(0,0.72,0), Vector3(0.42,0.42,0.42), Color(0.78,0.59,0.43), false)
	var pivot := Node3D.new()
	pivot.position = Vector3(0,0.45,0)
	player.add_child(pivot)
	var camera := Camera3D.new()
	camera.position = Vector3(0,2.4,5.4)
	camera.current = true
	pivot.add_child(camera)
	player.camera_pivot = pivot
	player.camera = camera

func _create_car() -> void:
	car = CharacterBody3D.new()
	car.name = "Monaco_Sedan"
	car.set_script(CAR_SCRIPT)
	car.position = Vector3(2.4,0.25,3)
	add_child(car)
	_box(car,"Body",Vector3(0,0.62,0),Vector3(2.05,0.62,4.3),Color(0.08,0.14,0.22),false)
	_box(car,"Cabin",Vector3(0,1.12,0.12),Vector3(1.68,0.54,2.05),Color(0.14,0.28,0.38),false)
	for wx in [-0.98,0.98]:
		for wz in [-1.32,1.32]:
			var pivot := Node3D.new()
			pivot.position = Vector3(wx,0.34,wz)
			car.add_child(pivot)
			var wheel := MeshInstance3D.new()
			var cylinder := CylinderMesh.new()
			cylinder.top_radius = 0.34
			cylinder.bottom_radius = 0.34
			cylinder.height = 0.28
			wheel.mesh = cylinder
			wheel.rotation_degrees.z = 90
			pivot.add_child(wheel)
			car.wheel_spinners.append(pivot)
			if wz < 0:
				car.front_wheel_pivots.append(pivot)
	var shape_node := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(2.05,1.28,4.3)
	shape_node.shape = shape
	shape_node.position.y = 0.66
	car.add_child(shape_node)
	var cam_pivot := Node3D.new()
	cam_pivot.position = Vector3(0,1.55,0)
	car.add_child(cam_pivot)
	var cam := Camera3D.new()
	cam.position = Vector3(0,2.35,7.6)
	cam.fov = 72
	cam.current = false
	cam_pivot.add_child(cam)
	car.camera_pivot = cam_pivot
	car.camera = cam

func _create_traffic() -> void:
	var routes := [
		[Vector3(-60,0.1,-60),Vector3(60,0.1,-60),Vector3(60,0.1,60),Vector3(-60,0.1,60)],
		[Vector3(30,0.1,60),Vector3(30,0.1,-60),Vector3(-30,0.1,-60),Vector3(-30,0.1,60)]
	]
	for i in routes.size():
		var npc := Node3D.new()
		npc.set_script(TRAFFIC_SCRIPT)
		add_child(npc)
		_box(npc,"TrafficBody",Vector3(0,0.55,0),Vector3(1.9,0.58,3.9),Color(0.68,0.18+0.2*i,0.16),false)
		var points: Array[Vector3] = []
		for point in routes[i]:
			points.append(point)
		npc.setup(points,9.0,self)

func _create_mission_beacon() -> void:
	mission_beacon = Node3D.new()
	add_child(mission_beacon)
	var pillar := MeshInstance3D.new()
	var pm := CylinderMesh.new()
	pm.top_radius = 0.8
	pm.bottom_radius = 1.1
	pm.height = 10
	pillar.mesh = pm
	pillar.position.y = 5
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(1,0.8,0.15,0.35)
	mat.emission_enabled = true
	mat.emission = Color(1,0.72,0.08)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	pillar.material_override = mat
	mission_beacon.add_child(pillar)
	mission_ring = MeshInstance3D.new()
	var ring := TorusMesh.new()
	ring.inner_radius = 1.8
	ring.outer_radius = 2.2
	mission_ring.mesh = ring
	mission_beacon.add_child(mission_ring)

func _spawn_next_mission() -> void:
	var idx := randi() % mission_spots.size()
	if idx == last_mission_idx:
		idx = (idx + 1) % mission_spots.size()
	last_mission_idx = idx
	mission_target = mission_spots[idx]
	has_active_mission = true
	mission_beacon.global_position = mission_target
	mission_beacon.visible = true

func _update_mission(delta: float) -> void:
	if not has_active_mission:
		return
	mission_ring.rotate_y(delta * 1.8)
	if get_distance_to_mission() <= MISSION_CAPTURE_RADIUS:
		missions_completed += 1
		var reward := 500 + missions_completed * 150
		money += reward
		_set_message("Заказ #%d выполнен! +%d ₽" % [missions_completed,reward])
		_spawn_next_mission()

func _create_hud() -> void:
	hud = CanvasLayer.new()
	hud.set_script(HUD_SCRIPT)
	add_child(hud)
	hud.setup(self)

func _update_environment(delta: float) -> void:
	time_of_day = fposmod(time_of_day + delta * 0.0025,1.0)
	var daylight: float = clamp(0.18 + 0.82 * ((sin(time_of_day * TAU)+1.0)*0.5),0.12,1.0)
	if world_env and world_env.environment:
		world_env.environment.ambient_light_energy = 0.25 + daylight * 0.65
	if sky_material:
		sky_material.sky_top_color = Color(0.03,0.05,0.11).lerp(Color(0.18,0.45,0.78),daylight)
		sky_material.sky_horizon_color = Color(0.11,0.12,0.2).lerp(Color(0.68,0.79,0.88),daylight)
	if sun:
		sun.light_energy = lerp(0.18,1.35,daylight)
		sun.rotation_degrees = Vector3(lerp(-12.0,-58.0,daylight),-35.0+time_of_day*120.0,0)
	if car:
		car.set_headlights_night(daylight < 0.42)

func cycle_time_of_day() -> void:
	time_of_day = fposmod(time_of_day + 0.33,1.0)
	_update_environment(0)

func is_player_near_car() -> bool:
	return player != null and car != null and player.global_position.distance_to(car.global_position) <= ENTER_CAR_DISTANCE

func try_toggle_vehicle() -> void:
	if not driving:
		if not is_player_near_car():
			_set_message("Подойдите ближе к Monaco Sedan")
			return
		driving = true
		player.reset_controls()
		player.set_active_on_foot(false)
		car.enabled = true
		car.camera.current = true
		_set_message("Вы за рулём Monaco Sedan")
	else:
		driving = false
		car.reset_controls()
		car.enabled = false
		car.camera.current = false
		var exit_pos := car.global_position + car.global_transform.basis.x * 2.5 + Vector3(0,0.35,0)
		player.global_position = exit_pos
		player.set_active_on_foot(true)
		_set_message("Вы вышли из автомобиля")
	if hud:
		hud.refresh_mode()

func respawn_actors() -> void:
	if driving:
		try_toggle_vehicle()
	player.reset_controls()
	car.reset_controls()
	car.car_speed = 0
	car.velocity = Vector3.ZERO
	car.global_position = Vector3(2.4,0.35,3)
	car.rotation = Vector3.ZERO
	player.global_position = Vector3(-2.5,0.35,6)
	_set_message("Позиция сброшена")

func get_active_position() -> Vector3:
	if driving and car:
		return car.global_position
	if player:
		return player.global_position
	return Vector3.ZERO

func get_active_yaw() -> float:
	if driving and car:
		return car.rotation.y
	if player:
		return player.cam_yaw
	return 0.0

func get_distance_to_mission() -> float:
	var p := get_active_position()
	return Vector2(p.x-mission_target.x,p.z-mission_target.z).length()

func _set_message(value: String) -> void:
	if hud:
		hud.set_message(value)
