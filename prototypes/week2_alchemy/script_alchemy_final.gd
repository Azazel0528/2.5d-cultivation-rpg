extends Control

const HERB_COUNT: int = 3
const FIRE_MIN: float = 0.0
const FIRE_MAX: float = 100.0
const FIRE_DEFAULT: float = 50.0
const FIRE_STEP: float = 5.0
const FIRE_SPEED_MULTIPLIER: float = 0.3
const DILUTE_PULL_RATIO: float = 0.1
const ORIGIN_POS: Vector2 = Vector2(450.0, 400.0)

var fire_intensity: float = FIRE_DEFAULT
var herb_added: Array[bool] = [false, false, false]
var herb_progress: Array[float] = [0.0, 0.0, 0.0]
var herb_routes: Array = []
var add_order: Array[int] = []
var current_herb_idx: int = -1
var is_completed: bool = false
var is_diluting: bool = false

@onready var chart_area: Control = $ChartArea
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

func _ready() -> void:
	_build_routes()
	_gather_markers()
	_gather_herb_icon()
	_gather_route_lines()
	_connect_signals()
	_reset_state()
	_update_fire_display()

func _build_routes() -> void:
	herb_routes.clear()
	
	herb_routes.append([
		ORIGIN_POS,
		Vector2(420, 380),
		Vector2(380, 330),
		Vector2(340, 280),
		Vector2(310, 260),
		Vector2(270, 220),
		Vector2(240, 190),
		Vector2(200, 150),
		Vector2(170, 120),
		Vector2(130, 80),
		Vector2(100, 50),
		Vector2(70, 50),
		Vector2(50, 50)
	])
	
	herb_routes.append([
		ORIGIN_POS,
		Vector2(480, 430),
		Vector2(520, 470),
		Vector2(560, 510),
		Vector2(590, 540),
		Vector2(630, 580),
		Vector2(660, 610),
		Vector2(700, 650),
		Vector2(730, 680),
		Vector2(760, 720),
		Vector2(800, 750),
		Vector2(830, 780),
		Vector2(850, 800)
	])
	
	herb_routes.append([
		ORIGIN_POS,
		Vector2(480, 370),
		Vector2(520, 330),
		Vector2(560, 290),
		Vector2(590, 260),
		Vector2(630, 220),
		Vector2(660, 190),
		Vector2(700, 150),
		Vector2(730, 120),
		Vector2(760, 80),
		Vector2(800, 50),
		Vector2(830, 50),
		Vector2(850, 50)
	])

func _gather_markers() -> void:
	marker_positions.clear()
	for label in ["A", "B", "C"]:
		var marker_name: String = "Marker" + label
		var marker: ColorRect = chart_area.get_node_or_null(marker_name) as ColorRect
		if marker:
			var center_x: float = (marker.offset_left + marker.offset_right) * 0.5
			var center_y: float = (marker.offset_top + marker.offset_bottom) * 0.5
			marker_positions.append(Vector2(center_x, center_y))

func _gather_herb_icon() -> void:
	herb_icon = chart_area.get_node_or_null("HerbIcon") as ColorRect

func _gather_route_lines() -> void:
	route_lines.clear()
	for name in ["RouteALine", "RouteBLine", "RouteCLine"]:
		var line: Line2D = chart_area.get_node_or_null(name) as Line2D
		if line:
			route_lines.append(line)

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
	if herb_added[0]:
		return
	herb_added[0] = true
	herb_progress[0] = 0.0
	add_order.append(0)
	current_herb_idx = 0
	_show_route_line(0)
	_update_herb_icon_color(0)
	_update_herb_position()
	_update_ui_state()

func _on_add_herb_b() -> void:
	if herb_added[1]:
		return
	herb_added[1] = true
	herb_progress[1] = 0.0
	add_order.append(1)
	current_herb_idx = 1
	_show_route_line(1)
	_update_herb_icon_color(1)
	_update_herb_position()
	_update_ui_state()

func _on_add_herb_c() -> void:
	if herb_added[2]:
		return
	herb_added[2] = true
	herb_progress[2] = 0.0
	add_order.append(2)
	current_herb_idx = 2
	_show_route_line(2)
	_update_herb_icon_color(2)
	_update_herb_position()
	_update_ui_state()

func _show_route_line(herb_idx: int) -> void:
	for i in range(route_lines.size()):
		if is_instance_valid(route_lines[i]):
			route_lines[i].visible = (i == herb_idx)
	if herb_idx >= 0 and herb_idx < route_lines.size():
		var line: Line2D = route_lines[herb_idx]
		var base_pos: Vector2 = _get_current_base_position()
		var route: Array = herb_routes[herb_idx]
		if not route.is_empty():
			var offset: Vector2 = base_pos - ORIGIN_POS
			var new_points: PackedVector2Array = []
			for pt in route:
				new_points.append(pt + offset)
			line.points = new_points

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

func _update_fire_display() -> void:
	if fire_bar_fill and is_instance_valid(fire_bar_fill):
		var bar_bg: ColorRect = $ControlPanel/FireBarBg
		if bar_bg:
			var max_width: float = bar_bg.offset_right - bar_bg.offset_left
			var fill_width: float = max_width * (fire_intensity / FIRE_MAX)
			fire_bar_fill.offset_right = fire_bar_fill.offset_left + fill_width
	fire_label.text = "火势：" + str(int(fire_intensity)) + "%"

func _get_current_base_position() -> Vector2:
	if add_order.is_empty():
		return ORIGIN_POS
	var order_pos: int = add_order.find(current_herb_idx)
	if order_pos <= 0:
		return ORIGIN_POS
	var prev_idx: int = add_order[order_pos - 1]
	return _get_herb_position(prev_idx)

func _get_herb_position(herb_idx: int) -> Vector2:
	if herb_idx >= herb_routes.size():
		return ORIGIN_POS
	var route: Array = herb_routes[herb_idx]
	if route.is_empty():
		return ORIGIN_POS
	var base_pos: Vector2 = ORIGIN_POS
	var order_pos: int = add_order.find(herb_idx)
	if order_pos > 0:
		var prev_idx: int = add_order[order_pos - 1]
		base_pos = _get_herb_position(prev_idx)
	var route_pos: Vector2 = _interpolate_route(route, herb_progress[herb_idx])
	var relative_offset: Vector2 = route_pos - route[0]
	return base_pos + relative_offset

func _interpolate_route(waypoints: Array, progress: float) -> Vector2:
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
	var pos: Vector2 = _get_herb_position(current_herb_idx)
	var half_size: float = (herb_icon.offset_right - herb_icon.offset_left) * 0.5
	herb_icon.offset_left = pos.x - half_size
	herb_icon.offset_right = pos.x + half_size
	herb_icon.offset_top = pos.y - half_size
	herb_icon.offset_bottom = pos.y + half_size

func _get_final_position() -> Vector2:
	if add_order.is_empty():
		return ORIGIN_POS
	return _get_herb_position(add_order.back())

func _calculate_quality() -> int:
	var final_pos: Vector2 = _get_final_position()
	var nearest_dist: float = INF
	var nearest_name: String = "无"
	for i in range(marker_positions.size()):
		var d: float = final_pos.distance_to(marker_positions[i])
		if d < nearest_dist:
			nearest_dist = d
			var labels: Array[String] = ["标点A", "标点B", "标点C"]
			nearest_name = labels[i]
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
	is_diluting = true

func _on_dilute_stop() -> void:
	is_diluting = false

func _process_dilute(delta: float) -> void:
	if not is_diluting:
		return
	if add_order.is_empty():
		return
	
	var pull_amount: float = DILUTE_PULL_RATIO * 2.0 * delta
	for idx in add_order:
		var current_pos: Vector2 = _get_herb_position(idx)
		var direction: Vector2 = (ORIGIN_POS - current_pos).normalized()
		var pull_distance: float = current_pos.distance_to(ORIGIN_POS) * pull_amount
		var new_pos: Vector2 = current_pos + direction * pull_distance
		var route: Array = herb_routes[idx]
		if not route.is_empty():
			herb_progress[idx] = _find_progress_for_position(route, new_pos, idx)
	_update_herb_position()

func _find_progress_for_position(route: Array, target_pos: Vector2, herb_idx: int) -> float:
	var base_pos: Vector2 = ORIGIN_POS
	var order_pos: int = add_order.find(herb_idx)
	if order_pos > 0:
		var prev_idx: int = add_order[order_pos - 1]
		base_pos = _get_herb_position(prev_idx)
	var start_offset: Vector2 = route[0] - ORIGIN_POS
	var local_target: Vector2 = target_pos - base_pos + start_offset
	var min_dist: float = INF
	var best_progress: float = 0.0
	for test_progress in range(0, 101):
		var p: float = test_progress / 100.0
		var route_pos: Vector2 = _interpolate_route(route, p)
		var d: float = route_pos.distance_to(local_target)
		if d < min_dist:
			min_dist = d
			best_progress = p
	return best_progress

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
	fire_intensity = FIRE_DEFAULT
	current_herb_idx = -1
	add_order.clear()
	for i in range(HERB_COUNT):
		herb_added[i] = false
		herb_progress[i] = 0.0
	for line in route_lines:
		if is_instance_valid(line):
			line.visible = false
	if herb_icon and is_instance_valid(herb_icon):
		herb_icon.visible = false
		herb_icon.offset_left = 435.0
		herb_icon.offset_top = 385.0
		herb_icon.offset_right = 465.0
		herb_icon.offset_bottom = 415.0
	_update_ui_state()
	result_label.text = "请加入药材开始炼丹"
	result_label.set("theme_override_colors/font_color", Color(0.6, 0.6, 0.65, 1))

func _process(delta: float) -> void:
	if is_completed:
		return
	
	_process_dilute(delta)
	
	if current_herb_idx < 0 or current_herb_idx >= HERB_COUNT:
		return
	if not herb_added[current_herb_idx]:
		return
	var speed: float = (fire_intensity / FIRE_MAX) * FIRE_SPEED_MULTIPLIER * delta
	herb_progress[current_herb_idx] = min(1.0, max(0.0, herb_progress[current_herb_idx] + speed))
	_update_herb_position()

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
