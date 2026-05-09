extends Control

const HERB_COUNT: int = 3
const FIRE_MIN: float = 0.0
const FIRE_MAX: float = 100.0
const FIRE_DEFAULT: float = 50.0
const FIRE_STEP: float = 5.0
const FIRE_SPEED_MULTIPLIER: float = 0.3
const DILUTE_SPEED: float = 40.0
const CLICK_DILUTE_AMOUNT: float = 10.0
const ROUTE_SAMPLES: int = 64
const ORIGIN_POS: Vector2 = Vector2(450.0, 400.0)

var fire_intensity: float = FIRE_DEFAULT
var herb_added: Array[bool] = [false, false, false]
var herb_progress: Array[float] = [0.0, 0.0, 0.0]
var herb_routes_world: Array = []
var add_order: Array[int] = []
var current_herb_idx: int = -1
var is_completed: bool = false
var is_diluting: bool = false

const CAMERA_FOLLOW_SPEED: float = 5.0
const CHART_VIEW_W: float = 900.0
const CHART_VIEW_H: float = 800.0
var camera_offset: Vector2 = Vector2.ZERO
var camera_target: Vector2 = Vector2.ZERO
var endpoint_markers: Array[ColorRect] = []

@onready var chart_area: Control = $ChartArea
@onready var chart_content: Control = $ChartArea/ChartContent
@onready var result_label: Label = $ResultLabel
@onready var btn_add_a: Button = $ControlPanel/BtnAddA
@onready var btn_add_b: Button = $ControlPanel/BtnAddB
@onready var btn_add_c: Button = $ControlPanel/BtnAddC
@onready var label_added: Label = $ControlPanel/LabelAdded
@onready var label_current: Label = $ControlPanel/LabelCurrent
@onready var fire_bar_fill: ColorRect = $ControlPanel/FireBarFill
@onready var fire_label: Label = $ControlPanel/FireLabel

var herb_icon: ColorRect = null
var route_lines: Array[Line2D] = []
var marker_positions: Array[Vector2] = []
var herb_colors: Array[Color] = [
	Color(0.95, 0.25, 0.2, 1),
	Color(0.2, 0.45, 0.95, 1),
	Color(0.2, 0.85, 0.35, 1)
]

var herb_targets: Array[Vector2] = [
	Vector2(50, 50),
	Vector2(850, 800),
	Vector2(850, 50)
]

var herb_configs: Array[Dictionary] = [
	{"wave_count": 2.0, "amplitude": 60.0},
	{"wave_count": 1.5, "amplitude": 55.0},
	{"wave_count": 2.5, "amplitude": 50.0}
]

func _ready() -> void:
	herb_routes_world.clear()
	gather_nodes()
	_connect_signals()
	_reset_state()
	_update_fire_display()
	_gather_endpoint_markers()

func gather_nodes() -> void:
	_gather_markers()
	_gather_herb_icon()
	_gather_route_lines()

func generate_sine_route(target: Vector2, wave_count: float, amplitude: float) -> PackedVector2Array:
	var points: PackedVector2Array = PackedVector2Array()
	var direction: Vector2 = target - ORIGIN_POS
	if direction.length() < 0.5:
		return points
	var perp: Vector2 = Vector2(-direction.y, direction.x).normalized()
	for i in range(ROUTE_SAMPLES + 1):
		var t: float = float(i) / ROUTE_SAMPLES
		var pos: Vector2 = ORIGIN_POS.lerp(target, t)
		var wave: float = sin(t * TAU * wave_count) * amplitude * (1.0 - t * 0.3)
		points.append(pos + perp * wave)
	return points

func compute_route_world(herb_idx: int) -> PackedVector2Array:
	var target: Vector2 = herb_targets[herb_idx]
	var cfg: Dictionary = herb_configs[herb_idx]
	var rel_route: PackedVector2Array = generate_sine_route(target, cfg.wave_count, cfg.amplitude)
	
	var base_pos: Vector2 = ORIGIN_POS
	if not add_order.is_empty():
		base_pos = _get_herb_current_position()
	
	var world_points: PackedVector2Array = PackedVector2Array()
	if rel_route.is_empty():
		return world_points
	var rel_start: Vector2 = rel_route[0]
	for pt in rel_route:
		world_points.append(base_pos + (pt - rel_start))
	return world_points

func _get_herb_current_position() -> Vector2:
	if herb_icon and is_instance_valid(herb_icon):
		var cx: float = (herb_icon.offset_left + herb_icon.offset_right) * 0.5
		var cy: float = (herb_icon.offset_top + herb_icon.offset_bottom) * 0.5
		return Vector2(cx, cy)
	return ORIGIN_POS

func update_route_world(herb_idx: int) -> void:
	while herb_routes_world.size() <= herb_idx:
		herb_routes_world.append(PackedVector2Array())
	var pts: PackedVector2Array = compute_route_world(herb_idx)
	herb_routes_world[herb_idx] = pts

func update_route_visual(idx: int) -> void:
	if idx < 0 or idx >= route_lines.size():
		return
	var line: Line2D = route_lines[idx]
	if not line or not is_instance_valid(line):
		return

	var world_route: PackedVector2Array = herb_routes_world[idx]
	if world_route.is_empty():
		line.clear_points()
		line.visible = false
		return

	var progress: float = herb_progress[idx]
	var point_count: int = world_route.size()
	var start_idx: int = int(progress * float(point_count - 1))
	start_idx = clamp(start_idx, 0, point_count - 1)

	var visible_route: PackedVector2Array = PackedVector2Array()
	for i in range(start_idx, point_count):
		visible_route.append(world_route[i])

	line.clear_points()
	if not visible_route.is_empty():
		line.add_point(visible_route[0])
		for i in range(1, visible_route.size()):
			line.add_point(visible_route[i])
	line.visible = true

func _gather_markers() -> void:
	marker_positions.clear()
	for label in ["A", "B", "C"]:
		var marker_name: String = "Marker" + label
		var marker: ColorRect = chart_content.get_node_or_null(marker_name) as ColorRect
		if marker:
			var center_x: float = (marker.offset_left + marker.offset_right) * 0.5
			var center_y: float = (marker.offset_top + marker.offset_bottom) * 0.5
			marker_positions.append(Vector2(center_x, center_y))

func _gather_herb_icon() -> void:
	herb_icon = chart_content.get_node_or_null("HerbIcon") as ColorRect

func _gather_route_lines() -> void:
	route_lines.clear()
	for name in ["RouteALine", "RouteBLine", "RouteCLine"]:
		var line: Line2D = chart_content.get_node_or_null(name) as Line2D
		if line:
			route_lines.append(line)

func _gather_endpoint_markers() -> void:
	endpoint_markers.clear()
	for name in ["MarkerA", "MarkerB", "MarkerC"]:
		var marker: ColorRect = chart_content.get_node_or_null(name) as ColorRect
		if marker:
			endpoint_markers.append(marker)
	_reset_endpoint_highlight()

func _connect_signals() -> void:
	btn_add_a.pressed.connect(_on_add_herb_a)
	btn_add_b.pressed.connect(_on_add_herb_b)
	btn_add_c.pressed.connect(_on_add_herb_c)
	$ControlPanel/BtnDilute.button_down.connect(_on_dilute_start)
	$ControlPanel/BtnDilute.button_up.connect(_on_dilute_stop)
	$ControlPanel/BtnDilute.focus_exited.connect(_on_dilute_stop)
	$ControlPanel/BtnFormPill.pressed.connect(_on_form_pill_pressed)
	$ControlPanel/BtnReset.pressed.connect(_on_reset_pressed)

func _on_add_herb_a() -> void:
	_on_add_herb(0)

func _on_add_herb_b() -> void:
	_on_add_herb(1)

func _on_add_herb_c() -> void:
	_on_add_herb(2)

func _on_add_herb(idx: int) -> void:
	if herb_added[idx]:
		return
	herb_added[idx] = true
	herb_progress[idx] = 0.0
	add_order.append(idx)
	current_herb_idx = idx
	
	update_route_world(idx)
	update_route_visual(idx)
	_update_herb_icon_color(idx)
	_update_herb_position()
	_update_ui_state()
	_update_endpoint_highlight()
	_update_camera_target()

func _update_herb_icon_color(herb_idx: int) -> void:
	if herb_icon and is_instance_valid(herb_icon):
		if herb_idx >= 0 and herb_idx < herb_colors.size():
			herb_icon.color = herb_colors[herb_idx]
		herb_icon.visible = true

func _update_ui_state() -> void:
	var added_names: Array[String] = []
	var herb_names: Array[String] = ["赤乌藤", "幽兰草", "碧落芝"]
	for idx in add_order:
		if idx >= 0 and idx < HERB_COUNT:
			added_names.append(herb_names[idx])
	if added_names.is_empty():
		label_added.text = "已加入：无"
	else:
		label_added.text = "已加入：" + " → ".join(added_names)
	if current_herb_idx >= 0 and current_herb_idx < HERB_COUNT:
		label_current.text = "当前控制：" + herb_names[current_herb_idx]
	else:
		label_current.text = "当前控制：无"

func _update_endpoint_highlight() -> void:
	_reset_endpoint_highlight()
	if add_order.is_empty():
		return
	var last_idx: int = add_order.back()
	if last_idx >= 0 and last_idx < endpoint_markers.size():
		var marker: ColorRect = endpoint_markers[last_idx]
		if marker and is_instance_valid(marker):
			marker.color = Color(0.95, 0.85, 0.3, 0.7)

func _reset_endpoint_highlight() -> void:
	for marker in endpoint_markers:
		if marker and is_instance_valid(marker):
			marker.color = Color(0.9, 0.75, 0.15, 0.3)

func _update_camera_target() -> void:
	if is_diluting:
		return
	if current_herb_idx < 0:
		return
	var pos: Vector2 = get_herb_world_pos(current_herb_idx)
	camera_target = pos - Vector2(CHART_VIEW_W * 0.5, CHART_VIEW_H * 0.5)

func _update_fire_display() -> void:
	if fire_bar_fill and is_instance_valid(fire_bar_fill):
		var bar_bg: ColorRect = $ControlPanel/FireBarBg
		if bar_bg:
			var max_width: float = bar_bg.offset_right - bar_bg.offset_left
			var fill_width: float = max_width * (fire_intensity / FIRE_MAX)
			fire_bar_fill.offset_right = fire_bar_fill.offset_left + fill_width
	fire_label.text = "火势：" + str(int(fire_intensity)) + "%"

func get_herb_world_pos(herb_idx: int) -> Vector2:
	if herb_idx >= herb_routes_world.size():
		return ORIGIN_POS
	var route: Array = herb_routes_world[herb_idx]
	if route.is_empty():
		return ORIGIN_POS
	return interpolate_route(route, herb_progress[herb_idx])

func interpolate_route(waypoints: Array, progress: float) -> Vector2:
	var n: int = waypoints.size()
	if n == 0:
		return Vector2.ZERO
	if progress <= 0.0:
		return waypoints[0]
	if progress >= 1.0:
		return waypoints[n - 1]
	var segment_count: int = n - 1
	var segment: float = progress * segment_count
	var i: int = int(segment)
	var t: float = segment - i
	return waypoints[i].lerp(waypoints[i + 1], t)

func _update_herb_position() -> void:
	if not herb_icon or not is_instance_valid(herb_icon):
		return
	if current_herb_idx < 0:
		return
	var pos: Vector2 = get_herb_world_pos(current_herb_idx)
	var half_size: float = (herb_icon.offset_right - herb_icon.offset_left) * 0.5
	herb_icon.offset_left = pos.x - half_size
	herb_icon.offset_right = pos.x + half_size
	herb_icon.offset_top = pos.y - half_size
	herb_icon.offset_bottom = pos.y + half_size

func _get_final_position() -> Vector2:
	if add_order.is_empty():
		return ORIGIN_POS
	return get_herb_world_pos(add_order.back())

func _calculate_quality() -> int:
	var final_pos: Vector2 = _get_final_position()
	var nearest_dist: float = INF
	for i in range(marker_positions.size()):
		var d: float = final_pos.distance_to(marker_positions[i])
		if d < nearest_dist:
			nearest_dist = d
	var score: float = 100.0
	score -= nearest_dist * 0.35
	score += (add_order.size() - 1) * 30
	return max(0, int(score))

func _get_evaluation(quality: int) -> String:
	if quality >= 130:
		return "完美丹药！"
	elif quality >= 90:
		return "上品丹药"
	elif quality >= 50:
		return "中品丹药"
	else:
		return "下品丹药"

func _on_dilute_start() -> void:
	if is_completed:
		return
	if add_order.is_empty():
		return
	_apply_dilute_shift(CLICK_DILUTE_AMOUNT)
	is_diluting = true

func _on_dilute_stop() -> void:
	is_diluting = false

func _apply_dilute_shift(amount: float) -> void:
	var latest_idx: int = add_order.back()
	var latest_route: Array = herb_routes_world[latest_idx]
	if latest_route.is_empty():
		return
	
	var herb_pos: Vector2 = _get_herb_current_position()
	var to_origin: Vector2 = ORIGIN_POS - herb_pos
	if to_origin.length() < 1.0:
		return
	
	var direction: Vector2 = to_origin.normalized()
	var shift: Vector2 = direction * min(amount, to_origin.length())
	
	for idx in add_order:
		var route: PackedVector2Array = herb_routes_world[idx]
		if route.is_empty():
			continue
		for j in range(route.size()):
			route[j] += shift
		herb_routes_world[idx] = route
	
	for idx in add_order:
		update_route_visual(idx)
	
	_update_herb_position()

func process_dilute(delta: float) -> void:
	if not is_diluting:
		return
	if add_order.is_empty():
		return
	_apply_dilute_shift(DILUTE_SPEED * delta)

func _on_form_pill_pressed() -> void:
	if is_completed:
		return
	if add_order.is_empty():
		result_label.text = "请先加入药材！"
		return
	is_completed = true
	var quality: int = _calculate_quality()
	var evaluation: String = _get_evaluation(quality)
	var final_pos: Vector2 = _get_final_position()
	var nearest_dist: float = INF
	var nearest_name: String = "无"
	for i in range(marker_positions.size()):
		var d: float = final_pos.distance_to(marker_positions[i])
		if d < nearest_dist:
			nearest_dist = d
			var labels: Array[String] = ["标点A", "标点B", "标点C"]
			nearest_name = labels[i]
	result_label.text = "成丹！" + evaluation + "（" + str(quality) + "分）| 最靠近：" + nearest_name
	if quality >= 90:
		result_label.set("theme_override_colors/font_color", Color(0.2, 0.95, 0.35, 1))
	elif quality >= 50:
		result_label.set("theme_override_colors/font_color", Color(0.9, 0.75, 0.15, 1))
	else:
		result_label.set("theme_override_colors/font_color", Color(0.9, 0.35, 0.2, 1))

func _on_reset_pressed() -> void:
	_reset_state()
	_update_fire_display()

func _reset_state() -> void:
	is_completed = false
	is_diluting = false
	fire_intensity = FIRE_DEFAULT
	current_herb_idx = -1
	add_order.clear()
	for i in range(HERB_COUNT):
		herb_added[i] = false
		herb_progress[i] = 0.0
	herb_routes_world.clear()
	for line in route_lines:
		if is_instance_valid(line):
			line.visible = false
	if herb_icon and is_instance_valid(herb_icon):
		herb_icon.visible = false
		herb_icon.offset_left = 435.0
		herb_icon.offset_top = 385.0
		herb_icon.offset_right = 465.0
		herb_icon.offset_bottom = 415.0
	_reset_endpoint_highlight()
	camera_offset = Vector2.ZERO
	camera_target = Vector2.ZERO
	if chart_content and is_instance_valid(chart_content):
		chart_content.offset_left = 0.0
		chart_content.offset_top = 0.0
		chart_content.offset_right = CHART_VIEW_W
		chart_content.offset_bottom = CHART_VIEW_H
	_update_ui_state()
	result_label.text = "请加入药材开始炼丹"
	result_label.set("theme_override_colors/font_color", Color(0.6, 0.6, 0.65, 1))

func _process(delta: float) -> void:
	if is_completed:
		return
	
	if not add_order.is_empty():
		is_diluting = $ControlPanel/BtnDilute.button_pressed
	
	process_dilute(delta)
	
	if current_herb_idx < 0 or current_herb_idx >= HERB_COUNT:
		_process_camera(delta)
		return
	if not herb_added[current_herb_idx]:
		_process_camera(delta)
		return
	var speed: float = (fire_intensity / FIRE_MAX) * FIRE_SPEED_MULTIPLIER * delta
	if not is_diluting:
		herb_progress[current_herb_idx] = min(1.0, max(0.0, herb_progress[current_herb_idx] + speed))
	_update_herb_position()
	update_route_visual(current_herb_idx)
	_update_camera_target()
	_process_camera(delta)

func _process_camera(delta: float) -> void:
	if not chart_content or not is_instance_valid(chart_content):
		return
	camera_offset = camera_offset.lerp(camera_target, CAMERA_FOLLOW_SPEED * delta)
	camera_offset.x = clamp(camera_offset.x, -500.0, 1000.0)
	camera_offset.y = clamp(camera_offset.y, -500.0, 1000.0)
	chart_content.offset_left = -camera_offset.x
	chart_content.offset_top = -camera_offset.y
	chart_content.offset_right = chart_content.offset_left + CHART_VIEW_W
	chart_content.offset_bottom = chart_content.offset_top + CHART_VIEW_H

func _input(event: InputEvent) -> void:
	if is_completed:
		return
	if current_herb_idx < 0:
		return
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP and event.pressed:
			fire_intensity = min(FIRE_MAX, fire_intensity + FIRE_STEP)
			_update_fire_display()
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN and event.pressed:
			fire_intensity = max(FIRE_MIN, fire_intensity - FIRE_STEP)
			_update_fire_display()
