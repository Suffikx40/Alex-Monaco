extends CanvasLayer

var game: Node3D
var root: Control
var info_label: Label
var status_label: Label
var stats_label: Label
var hint_label: Label
var minimap: Control
var pause_overlay: ColorRect
var joy_base: Control
var joy_knob: Control
var joy_touch_id := -1
var camera_touch_id := -1
var joy_radius := 68.0
var player_input := Vector2.ZERO
var gas := 0.0
var brake := 0.0
var steer_left := false
var steer_right := false
var touch_buttons: Dictionary = {}
var active_touches: Dictionary = {}

func setup(main_node: Node3D) -> void:
	game = main_node
	process_mode = Node.PROCESS_MODE_ALWAYS
	root = Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)
	_build_top_hud()
	_build_joystick()
	_build_touch_buttons()
	_build_pause_menu()
	refresh_mode()

func _build_top_hud() -> void:
	var panel := PanelContainer.new()
	panel.offset_left = 18
	panel.offset_top = 14
	panel.offset_right = 465
	panel.offset_bottom = 114
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_theme_stylebox_override("panel",_make_box(Color(0.05,0.08,0.12,0.76),Color(0.35,0.55,0.75,0.5),12))
	root.add_child(panel)
	var vbox := VBoxContainer.new()
	panel.add_child(vbox)
	info_label = Label.new()
	info_label.text = "АЛЕКС МОНОКО 228 • НОВОГРАД"
	info_label.add_theme_font_size_override("font_size",20)
	vbox.add_child(info_label)
	status_label = Label.new()
	status_label.text = "ПЕШКОМ"
	status_label.add_theme_color_override("font_color",Color(0.55,0.88,1))
	vbox.add_child(status_label)
	stats_label = Label.new()
	stats_label.text = "0 ₽ • Заказов: 0 • Цель: -- м"
	stats_label.add_theme_color_override("font_color",Color(1,0.84,0.28))
	vbox.add_child(stats_label)
	hint_label = Label.new()
	hint_label.anchor_left = 0.5
	hint_label.anchor_right = 0.5
	hint_label.anchor_top = 1.0
	hint_label.anchor_bottom = 1.0
	hint_label.offset_left = -260
	hint_label.offset_right = 260
	hint_label.offset_top = -54
	hint_label.offset_bottom = -18
	hint_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint_label.add_theme_font_size_override("font_size",18)
	root.add_child(hint_label)
	minimap = Control.new()
	minimap.set_script(preload("res://scripts/minimap.gd"))
	minimap.anchor_left = 1
	minimap.anchor_right = 1
	minimap.offset_left = -156
	minimap.offset_right = -18
	minimap.offset_top = 14
	minimap.offset_bottom = 152
	root.add_child(minimap)
	minimap.setup(game)
	var pause_btn := Button.new()
	pause_btn.text = "ПАУЗА"
	pause_btn.anchor_left = 1
	pause_btn.anchor_right = 1
	pause_btn.offset_left = -262
	pause_btn.offset_right = -168
	pause_btn.offset_top = 14
	pause_btn.offset_bottom = 60
	pause_btn.pressed.connect(_toggle_pause)
	root.add_child(pause_btn)

func _build_joystick() -> void:
	joy_base = Control.new()
	joy_base.anchor_top = 1
	joy_base.anchor_bottom = 1
	joy_base.offset_left = 34
	joy_base.offset_right = 194
	joy_base.offset_top = -194
	joy_base.offset_bottom = -34
	joy_base.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(joy_base)
	var ring := Panel.new()
	ring.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ring.add_theme_stylebox_override("panel",_make_box(Color(0.08,0.12,0.18,0.45),Color(0.75,0.86,0.96,0.55),80))
	joy_base.add_child(ring)
	joy_knob = Panel.new()
	joy_knob.size = Vector2(62,62)
	joy_knob.position = Vector2(49,49)
	joy_knob.mouse_filter = Control.MOUSE_FILTER_IGNORE
	joy_knob.add_theme_stylebox_override("panel",_make_box(Color(0.85,0.92,1,0.78),Color(1,1,1,0.95),31))
	joy_base.add_child(joy_knob)

func _build_touch_buttons() -> void:
	_create_button("enter","СЕСТЬ",Vector2(-150,-184),Vector2(126,66),"foot")
	_create_button("jump","ПРЫЖОК",Vector2(-150,-104),Vector2(126,66),"foot")
	_create_button("steer_left","◀",Vector2(28,-138),Vector2(98,98),"drive_left")
	_create_button("steer_right","▶",Vector2(142,-138),Vector2(98,98),"drive_left")
	_create_button("gas","ГАЗ",Vector2(-132,-196),Vector2(108,102),"drive_right")
	_create_button("brake","ТОРМОЗ",Vector2(-252,-142),Vector2(106,86),"drive_right")
	_create_button("exit","ВЫЙТИ",Vector2(-132,-82),Vector2(108,52),"drive_right")

func _create_button(action: String, caption: String, pos: Vector2, dimensions: Vector2, mode: String) -> void:
	var btn := Button.new()
	btn.text = caption
	btn.anchor_left = 1 if mode == "drive_right" or mode == "foot" else 0
	btn.anchor_right = btn.anchor_left
	btn.anchor_top = 1
	btn.anchor_bottom = 1
	btn.offset_left = pos.x
	btn.offset_top = pos.y
	btn.offset_right = pos.x + dimensions.x
	btn.offset_bottom = pos.y + dimensions.y
	btn.add_theme_font_size_override("font_size",18 if caption.length()>2 else 26)
	btn.button_down.connect(func(): _apply_action(action,true))
	btn.button_up.connect(func(): _apply_action(action,false))
	root.add_child(btn)
	touch_buttons[action] = {"node":btn,"mode":mode}

func _build_pause_menu() -> void:
	pause_overlay = ColorRect.new()
	pause_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	pause_overlay.color = Color(0.03,0.05,0.09,0.78)
	pause_overlay.visible = false
	root.add_child(pause_overlay)
	var card := PanelContainer.new()
	card.anchor_left = 0.5
	card.anchor_right = 0.5
	card.anchor_top = 0.5
	card.anchor_bottom = 0.5
	card.offset_left = -180
	card.offset_right = 180
	card.offset_top = -145
	card.offset_bottom = 145
	pause_overlay.add_child(card)
	var vbox := VBoxContainer.new()
	card.add_child(vbox)
	var title := Label.new()
	title.text = "ПАУЗА • НОВОГРАД"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size",22)
	vbox.add_child(title)
	var resume := Button.new()
	resume.text = "ПРОДОЛЖИТЬ"
	resume.pressed.connect(_toggle_pause)
	vbox.add_child(resume)
	var time_btn := Button.new()
	time_btn.text = "СМЕНИТЬ ВРЕМЯ СУТОК"
	time_btn.pressed.connect(func(): game.cycle_time_of_day())
	vbox.add_child(time_btn)
	var reset_btn := Button.new()
	reset_btn.text = "СБРОСИТЬ ПОЗИЦИЮ"
	reset_btn.pressed.connect(func(): game.respawn_actors(); _toggle_pause())
	vbox.add_child(reset_btn)

func _make_box(bg: Color, border: Color, radius: int) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = bg
	style.border_color = border
	style.set_border_width_all(2)
	style.set_corner_radius_all(radius)
	style.content_margin_left = 12
	style.content_margin_right = 12
	style.content_margin_top = 8
	style.content_margin_bottom = 8
	return style

func _toggle_pause() -> void:
	var paused := not get_tree().paused
	get_tree().paused = paused
	pause_overlay.visible = paused
	_clear_controls()
	if not paused:
		set_message("НОВОГРАД • Игра продолжена")

func _clear_controls() -> void:
	active_touches.clear()
	joy_touch_id = -1
	camera_touch_id = -1
	player_input = Vector2.ZERO
	gas = 0
	brake = 0
	steer_left = false
	steer_right = false
	_update_joystick(Vector2.ZERO)
	_push_controls()

func refresh_mode() -> void:
	if not game:
		return
	var driving_now: bool = game.driving
	joy_base.visible = not driving_now
	for action in touch_buttons:
		var entry: Dictionary = touch_buttons[action]
		var mode: String = entry["mode"]
		entry["node"].visible = (mode == "foot" and not driving_now) or (mode != "foot" and driving_now)
	_clear_controls()

func _process(_delta: float) -> void:
	if not game or get_tree().paused:
		return
	if game.driving and game.car:
		status_label.text = "ЗА РУЛЁМ • %d км/ч" % game.car.get_speed_kmh()
		hint_label.text = "Проведите по экрану, чтобы повернуть камеру"
	else:
		status_label.text = "ПЕШКОМ"
		hint_label.text = "Нажмите СЕСТЬ рядом с автомобилем" if game.is_player_near_car() else ""
	var distance := "%d м" % int(round(game.get_distance_to_mission())) if game.has_active_mission else "-- м"
	stats_label.text = "%d ₽ • Заказов: %d • Цель: %s" % [game.money,game.missions_completed,distance]

func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_ESCAPE:
			_toggle_pause()
			return
		if event.keycode == KEY_E and not get_tree().paused:
			game.try_toggle_vehicle()
			return
	if get_tree().paused or not game:
		return
	if event is InputEventScreenTouch:
		_handle_touch(event.index,event.position,event.pressed)
	elif event is InputEventScreenDrag:
		_handle_drag(event.index,event.position,event.relative)

func _handle_touch(finger_id: int, pos: Vector2, pressed: bool) -> void:
	if pressed:
		if not game.driving and joy_touch_id == -1 and joy_base.get_global_rect().grow(24).has_point(pos):
			joy_touch_id = finger_id
			_update_joystick_from_point(pos)
			return
		for action in touch_buttons:
			var entry: Dictionary = touch_buttons[action]
			var node: Control = entry["node"]
			if node.visible and node.get_global_rect().has_point(pos):
				active_touches[finger_id] = action
				_apply_action(action,true)
				return
		if camera_touch_id == -1:
			camera_touch_id = finger_id
	else:
		if finger_id == joy_touch_id:
			joy_touch_id = -1
			player_input = Vector2.ZERO
			_update_joystick(Vector2.ZERO)
			_push_controls()
		elif active_touches.has(finger_id):
			var action: String = active_touches[finger_id]
			active_touches.erase(finger_id)
			_apply_action(action,false)
		elif finger_id == camera_touch_id:
			camera_touch_id = -1

func _handle_drag(finger_id: int, pos: Vector2, relative: Vector2) -> void:
	if finger_id == joy_touch_id:
		_update_joystick_from_point(pos)
	elif finger_id == camera_touch_id:
		if game.driving and game.car:
			game.car.rotate_camera(relative.x,relative.y)
		elif game.player:
			game.player.rotate_camera(relative.x,relative.y)

func _update_joystick_from_point(pos: Vector2) -> void:
	var rect := joy_base.get_global_rect()
	var delta := pos - (rect.position + rect.size*0.5)
	if delta.length() > joy_radius:
		delta = delta.normalized()*joy_radius
	_update_joystick(delta)
	player_input = delta/joy_radius
	_push_controls()

func _update_joystick(offset: Vector2) -> void:
	if joy_base and joy_knob:
		joy_knob.position = (joy_base.size-joy_knob.size)*0.5+offset

func _apply_action(action: String, pressed: bool) -> void:
	match action:
		"enter":
			if pressed: game.try_toggle_vehicle()
		"exit":
			if pressed and game.driving: game.try_toggle_vehicle()
		"jump":
			if pressed and not game.driving and game.player: game.player.request_jump()
		"gas":
			gas = 1.0 if pressed else 0.0
			_push_controls()
		"brake":
			brake = 1.0 if pressed else 0.0
			_push_controls()
		"steer_left":
			steer_left = pressed
			_push_controls()
		"steer_right":
			steer_right = pressed
			_push_controls()

func _push_controls() -> void:
	if not game:
		return
	var steering := (1.0 if steer_right else 0.0)-(1.0 if steer_left else 0.0)
	if game.driving and game.car:
		game.car.set_controls(gas,steering,brake)
	elif game.player:
		game.player.set_mobile_input(player_input)

func set_message(value: String) -> void:
	if info_label:
		info_label.text = value
