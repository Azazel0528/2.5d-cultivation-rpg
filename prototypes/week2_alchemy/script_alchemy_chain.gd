extends Control

const HERB_COUNT: int = 3
const WAYPOINT_COUNT: int = 7
const FIRE_MIN: float = 0.0
const FIRE_MAX: float = 100.0
const FIRE_DEFAULT: float = 50.0
const FIRE_STEP: float = 5.0
const FIRE_SPEED_MULTIPLIER: float = 0.25
const DILUTE_AMOUNT: float = 0.08
const MARKER_RADIUS: float = 50.0

const ORIGIN_POS: Vector2 = Vector2(400.0, 350.0)

var fire_intensity: float = FIRE_DEFAULT
var herb_added: Array[bool] = [false, false, false]
var herb_progress: Array[float] = [0.0, 0.0, 0.0]
var herb_routes: Array = []
var current_herb_idx: int = -1
var is_completed: bool = false

@onready var chart_area: Control = $ChartArea
@onready var result_label: Label = $ResultLabel

@onready var btn_add_a: Button = $ControlPanel/BtnAddHerbA
@onready var btn_add_b: Button = $ControlPanel/BtnAddHerbB
@onready var btn_add_c: Button = $ControlPanel/BtnAddHerbC
@onready var label_herb_status: Label = $ControlPanel/LabelHerbStatus
@onready var label_current_herb: Label = $ControlPanel/LabelCurrentHerb

@onready var fire_bar_fill: ColorRect = $ControlPanel/FireBarFill
@onready var fire_label: Label = $ControlPanel/FireLabel

var herb_icons: Array[ColorRect] = []
var waypoint_nodes_by_herb: Array = []
var marker_positions: Array[Vector2] = []

func _ready() -> void:
	_build_routes_from_scene()
	_gather_markers()
	_gather_herb_icons()
	_gather_waypoint_nodes()
	_connect_signals()
	_reset_to_initial()
	_update_fire_display()

func _build_routes_from_scene() -> void:
	herb_routes.clear()
	var route_names: Array[String] = ["A", "B", "C"]
	for route_idx in range(HERB_COUNT):
		var prefix: String = "Route" + route_names[route_idx] + "_P"
		var route: Array[Vector2] = []
		for wp_idx in range(WAYPOINT_COUNT):
			var wp_name: String = prefix + str(wp_idx)
			var wp_node: ColorRect = chart_area.get_node_or_null(wp_name) as ColorRect
			if wp_node:
				var center_x: float = (wp_node.offset_left + wp_node.offset_right) * 0.5
				var center_y: float = (wp_node.offset_top + wp_node.offset_bottom) * 0.5
				route.append(Vector2(center_x, center_y))
		herb_routes.append(route)

func _gather_markers() -> void:
	marker_positions.clear()
	for label in ["A", "B", "C"]:
		var marker_name: String = "Marker" + label
		var marker: ColorRect = chart_area.get_node_or_null(marker_name) as ColorRect
		if marker:
			var center_x: float = (marker.offset_left + marker.offset_right) * 0.5
			var center_y: float = (marker.offset_top + marker.offset_bottom) * 0.5
			marker_positions.append(Vector2(center_x, center_y))

func _gather_herb_icons() -> void:
	herb_icons.clear()
	for name in ["HerbA", "HerbB", "HerbC"]:
		var icon: ColorRect = chart_area.get_node_or_null(name) as ColorRect
		if icon:
			herb_icons.append(icon)

func _gather_waypoint_nodes() -> void:
	waypoint_nodes_by_herb.clear()
	var route_names: Array[String] = ["A", "B", "C"]
	for route_idx in range(HERB_COUNT):
		var prefix: String = "Route" + route_names[route_idx] + "_P"
		var wps: Array[ColorRect] = []
		for wp_idx in range(WAYPOINT_COUNT):
			var wp_name: String = prefix + str(wp_idx)
			var wp_node: ColorRect = chart_area.get_node_or_null(wp_name) as ColorRect
			if wp_node:
				wps.append(wp_node)
		waypoint_nodes_by_herb.append(wps)

func _connect_signals() -> void:
	btn_add_a.pressed.connect(_on_add_herb_a)
	btn_add_b.pressed.connect(_on_add_herb_b)
	btn_add_c.pressed.connect(_on_add_herb_c)
	$ControlPanel/BtnDilute.pressed.connect(_on_dilute_pressed)
	$ControlPanel/BtnFormPill.pressed.connect(_on_form_pill_pressed)
	$ControlPanel/BtnReset.pressed.connect(_on_reset_pressed)

func _on_add_herb_a() -> void:
	if herb_added[0]:
		return
	herb_added[0] = true
	herb_progress[0] = 0.0
	current_herb_idx = 0
	_update_herb_position(0)
	_update_ui_state()

func _on_add_herb_b() -> void:
	if herb_added[1]:
		return
	if not herb_added[0]:
		result_label.text = "请先加入赤乌藤！"
		return
	herb_added[1] = true
	herb_progress[1] = 0.0
	current_herb_idx = 1
	_update_herb_position(1)
	_update_ui_state()

func _on_add_herb_c() -> void:
	if herb_added[2]:
		return
	if not herb_added[1]:
		result_label.text = "请先加入幽兰草！"
		return
	herb_added[2] = true
	herb_progress[2] = 0.0
	current_herb_idx = 2
	_update_herb_position(2)
	_update_ui_state()

func _update_ui_state() -> void:
	var added_names: Array[String] = []
	if herb_added[0]:
		added_names.append("赤乌藤")
	if herb_added[1]:
		added_names.append("幽兰草")
	if herb_added[2]:
		added_names.append("碧落芝")

	if added_names.is_empty():
		label_herb_status.text = "已加入：无"
	else:
		label_herb_status.text = "已加入：" + " → ".join(added_names)

	var herb_names: Array[String] = ["赤乌藤", "幽兰草", "碧落芝"]
	if current_herb_idx >= 0 and current_herb_idx < HERB_COUNT:
		label_current_herb.text = "当前控制：" + herb_names[current_herb_idx]
	else:
		label_current_herb.text = "当前控制：无"

	for i in range(HERB_COUNT):
		if i < herb_icons.size():
			herb_icons[i].visible = herb_added[i]
		if i < waypoint_nodes_by_herb.size():
			for wp in waypoint_nodes_by_herb[i]:
				if is_instance_valid(wp):
					wp.visible = herb_added[i]

func _update_fire_display() -> void:
	if fire_bar_fill and is_instance_valid(fire_bar_fill):
		var bar_bg: ColorRect = $ControlPanel/FireBarBg
		if bar_bg:
			var max_width: float = bar_bg.offset_right - bar_bg.offset_left
			var fill_width: float = max_width * (fire_intensity / FIRE_MAX)
			fire_bar_fill.offset_right = fire_bar_fill.offset_left + fill_width
	fire_label.text = "火势：" + str(int(fire_intensity)) + "%"

func _get_base_position(herb_idx: int) -> Vector2:
	if herb_idx <= 0:
		return ORIGIN_POS
	if herb_added[herb_idx - 1]:
		return _get_herb_screen_position(herb_idx - 1)
	return ORIGIN_POS

func _get_herb_screen_position(herb_idx: int) -> Vector2:
	if herb_idx >= herb_routes.size():
		return ORIGIN_POS
	var route: Array = herb_routes[herb_idx]
	if route.is_empty():
		return ORIGIN_POS

	var base_pos: Vector2 = _get_base_position(herb_idx)
	var route_offset: Vector2 = _interpolate_route(route, herb_progress[herb_idx])
	var start_offset: Vector2 = route[0] - ORIGIN_POS

	return base_pos + route_offset - start_offset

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

func _update_herb_position(herb_idx: int) -> void:
	if herb_idx >= herb_icons.size():
		return
	var icon: ColorRect = herb_icons[herb_idx]
	var pos: Vector2 = _get_herb_screen_position(herb_idx)
	var half_size: float = (icon.offset_right - icon.offset_left) * 0.5
	icon.offset_left = pos.x - half_size
	icon.offset_right = pos.x + half_size
	icon.offset_top = pos.y - half_size
	icon.offset_bottom = pos.y + half_size

func _get_final_position() -> Vector2:
	var final_idx: int = -1
	for i in range(HERB_COUNT - 1, -1, -1):
		if herb_added[i]:
			final_idx = i
			break
	if final_idx < 0:
		return ORIGIN_POS
	return _get_herb_screen_position(final_idx)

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
	score -= nearest_dist * 0.4

	var added_count: int = 0
	for b in herb_added:
		if b:
			added_count += 1
	score += (added_count - 1) * 25

	return max(0, int(score))

func _get_evaluation(quality: int) -> String:
	if quality >= 120:
		return "完美丹药！"
	elif quality >= 80:
		return "上品丹药"
	elif quality >= 40:
		return "中品丹药"
	else:
		return "下品丹药"

func _on_dilute_pressed() -> void:
	if is_completed:
		return
	if current_herb_idx < 0 or current_herb_idx >= HERB_COUNT:
		return
	if not herb_added[current_herb_idx]:
		return
	herb_progress[current_herb_idx] = max(0.0, herb_progress[current_herb_idx] - DILUTE_AMOUNT)
	_update_herb_position(current_herb_idx)

func _on_form_pill_pressed() -> void:
	if is_completed:
		return

	var added_count: int = 0
	for b in herb_added:
		if b:
			added_count += 1
	if added_count == 0:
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

	if quality >= 80:
		result_label.set("theme_override_colors/font_color", Color(0.2, 0.95, 0.35, 1))
	elif quality >= 40:
		result_label.set("theme_override_colors/font_color", Color(0.9, 0.75, 0.15, 1))
	else:
		result_label.set("theme_override_colors/font_color", Color(0.9, 0.35, 0.2, 1))

func _on_reset_pressed() -> void:
	_reset_to_initial()
	_update_fire_display()

func _reset_to_initial() -> void:
	is_completed = false
	fire_intensity = FIRE_DEFAULT
	current_herb_idx = -1

	for i in range(HERB_COUNT):
		herb_added[i] = false
		herb_progress[i] = 0.0
		_update_herb_position(i)

	_update_ui_state()
	result_label.text = "请加入药材开始炼丹"
	result_label.set("theme_override_colors/font_color", Color(0.6, 0.6, 0.65, 1))

func _process(delta: float) -> void:
	if is_completed:
		return
	if current_herb_idx < 0 or current_herb_idx >= HERB_COUNT:
		return
	if not herb_added[current_herb_idx]:
		return

	var speed: float = (fire_intensity / FIRE_MAX) * FIRE_SPEED_MULTIPLIER * delta
	herb_progress[current_herb_idx] = min(1.0, herb_progress[current_herb_idx] + speed)
	_update_herb_position(current_herb_idx)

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
