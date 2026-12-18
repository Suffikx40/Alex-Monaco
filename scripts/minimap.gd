extends Control

var game: Node3D
const WORLD_HALF := 90.0

func setup(main_node: Node3D) -> void:
	game = main_node
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func _process(_delta: float) -> void:
	queue_redraw()

func _world_to_map(pos: Vector3) -> Vector2:
	var nx: float = clamp((pos.x + WORLD_HALF) / (WORLD_HALF * 2.0), 0.03, 0.97)
	var nz: float = clamp((pos.z + WORLD_HALF) / (WORLD_HALF * 2.0), 0.03, 0.97)
	return Vector2(nx * size.x, nz * size.y)

func _draw() -> void:
	var rect := Rect2(Vector2.ZERO, size)
	draw_rect(rect, Color(0.06, 0.09, 0.13, 0.84), true)
	var road_color := Color(0.24, 0.28, 0.34, 0.95)
	for p in [-60.0, -30.0, 0.0, 30.0, 60.0]:
		var px: float = ((p + WORLD_HALF) / (WORLD_HALF * 2.0)) * size.x
		var pz: float = ((p + WORLD_HALF) / (WORLD_HALF * 2.0)) * size.y
		draw_line(Vector2(0, pz), Vector2(size.x, pz), road_color, 4.0)
		draw_line(Vector2(px, 0), Vector2(px, size.y), road_color, 4.0)
	if not game:
		draw_rect(rect, Color(0.55, 0.68, 0.82, 0.7), false, 2.0)
		return
	if game.has_active_mission:
		var m_pt := _world_to_map(game.mission_target)
		draw_circle(m_pt, 6.5, Color(1.0, 0.82, 0.16, 0.95))
		draw_arc(m_pt, 9.5, 0.0, TAU, 20, Color(1.0, 0.82, 0.16, 0.55), 1.8)
	if game.car and not game.driving:
		var c_pt := _world_to_map(game.car.global_position)
		draw_rect(Rect2(c_pt - Vector2(4.0, 4.0), Vector2(8.0, 8.0)), Color(0.25, 0.78, 1.0, 0.95), true)
	var active_pos: Vector3 = game.get_active_position()
	var active_yaw: float = game.get_active_yaw()
	var p_pt := _world_to_map(active_pos)
	var fwd := Vector2(-sin(active_yaw), -cos(active_yaw))
	var right := Vector2(-fwd.y, fwd.x)
	var pts := PackedVector2Array([p_pt + fwd * 8.5, p_pt - fwd * 5.5 + right * 5.0, p_pt - fwd * 5.5 - right * 5.0])
	var arrow_color := Color(0.22, 0.95, 0.52, 1.0) if game.driving else Color(1.0, 1.0, 1.0, 1.0)
	draw_colored_polygon(pts, arrow_color)
	draw_rect(rect, Color(0.55, 0.68, 0.82, 0.7), false, 2.0)
