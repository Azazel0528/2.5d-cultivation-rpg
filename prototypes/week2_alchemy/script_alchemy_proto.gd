extends Control

const ROUTE_COUNT: int = 3
const WAYPOINT_COUNT: int = 6
const FIRE_MIN: float = 0.0
const FIRE_MAX: float = 100.0
const FIRE_DEFAULT: float = 50.0
const FIRE_STEP: float = 5.0
const FIRE_SPEED_MULTIPLIER: float = 0.3
const DILUTE_AMOUNT: float = 0.1
const MARKER_RADIUS: float = 40.0

var fire_intensity: float = FIRE_DEFAULT
var herb_active: Array[bool] = [true, false, false]
var herb_progress: Array[float] = [0.0, 0.0, 0.0]
var herb_routes: Array = []
var marker_positions: Array[Vector2] = []
var is_completed: bool = false

@onready var chart_container: Control = $ChartContainer
@onready var result_label: Label = $ResultLabel

@onready var check_herb1: CheckBox = $ControlPanel/CheckHerb1
@onready var check_herb2: CheckBox = $ControlPanel/CheckHerb2
@onready var check_herb3: CheckBox = $ControlPanel/CheckHerb3

@onready var fire_bar_fill: ColorRect = $ControlPanel/FireBarFill
@onready var fire_label: Label = $ControlPanel/FireLabel
@onready var label_status: Label = $ControlPanel/LabelStatus

var herb_icons: Array[ColorRect] = []
var waypoints_by_route: Array = []
var marker_nodes: Array[ColorRect] = []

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
	for route_idx in range(ROUTE_COUNT):
		var prefix: String = "R" + str(route_idx + 1) + "_WP"
		var route: Array[Vector2] = []
		for wp_idx in range(WAYPOINT_COUNT):
			var wp_name: String = prefix + str(wp_idx)
			var wp_node: ColorRect = chart_container.get_node_or_null(wp_name) as ColorRect
			if wp_node:
				var center_x: float = (wp_node.offset_left + wp_node.offset_right) * 0.5
				var center_y: float = (wp_node.offset_top + wp_node.offset_bottom) * 0.5
				route.append(Vector2(center_x, center_y))
		herb_routes.append(route)

func _gather_markers() -> void:
	marker_positions.clear()
	marker_nodes.clear()
	for label in ["A", "B", "C"]:
		var marker_name: String = "Marker" + label
		var marker: ColorRect = chart_container.get_node_or_null(marker_name) as ColorRect
		if marker:
			marker_nodes.append(marker)
			var center_x: float = (marker.offset_left + marker.offset_right) * 0.5
			var center_y: float = (marker.offset_top + marker.offset_bottom) * 0.5
			marker_positions.append(Vector2(center_x, center_y))

func _gather_herb_icons() -> void:
	herb_icons.clear()
	for i in range(ROUTE_COUNT):
		var icon_name: String = "Herb" + str(i + 1)
		var icon: ColorRect = chart_container.get_node_or_null(icon_name) as ColorRect
		if icon:
			herb_icons.append(icon)

func _gather_waypoint_nodes() -> void:
	waypoints_by_route.clear()
	for route_idx in range(ROUTE_COUNT):
		var prefix: String = "R" + str(route_idx + 1) + "_WP"
		var wps: Array[ColorRect] = []
		for wp_idx in range(WAYPOINT_COUNT):
			var wp_name: String = prefix + str(wp_idx)
			var wp_node: ColorRect = chart_container.get_node_or_null(wp_name) as ColorRect
			if wp_node:
				wps.append(wp_node)
		waypoints_by_route.append(wps)

func _connect_signals() -> void:
	check_herb1.toggled.connect(_on_herb1_toggled)
	check_herb2.toggled.connect(_on_herb2_toggled)
	check_herb3.toggled.connect(_on_herb3_toggled)
	$ControlPanel/BtnDilute.pressed.connect(_on_dilute_pressed)
	$ControlPanel/BtnFormPill.pressed.connect(_on_form_pill_pressed)
	$ControlPanel/BtnReset.pressed.connect(_on_reset_pressed)

func _on_herb1_toggled(checked: bool) -> void:
	herb_active[0] = checked
	if checked:
		herb_progress[0] = 0.0
		_update_herb_position(0)
	_refresh_herb_visibility(0, checked)
	_update_status_label()

func _on_herb2_toggled(checked: bool) -> void:
	herb_active[1] = checked
	if checked:
		herb_progress[1] = 0.0
		_update_herb_position(1)
	_refresh_herb_visibility(1, checked)
	_update_status_label()

func _on_herb3_toggled(checked: bool) -> void:
	herb_active[2] = checked
	if checked:
		herb_progress[2] = 0.0
		_update_herb_position(2)
	_refresh_herb_visibility(2, checked)
	_update_status_label()

func _refresh_herb_visibility(route_idx: int, visible: bool) -> void:
	if route_idx < herb_icons.size():
		herb_icons[route_idx].visible = visible
	if route_idx < waypoints_by_route.size():
		for wp in waypoints_by_route[route_idx]:
			if is_instance_valid(wp):
				wp.visible = visible

func _update_status_label() -> void:
	var active_count: int = 0
	for b in herb_active:
		if b:
			active_count += 1

	if active_count == 0:
		label_status.text = "\n状态：等待选择药材"
	elif is_completed:
		label_status.text = "\n状态：炼丹完成！"
	else:
		label_status.text = "\n状态：控火炼丹中...\n" + \
			"已加入 " + str(active_count) + " 种药材"

func _update_fire_display() -> void:
	if fire_bar_fill and is_instance_valid(fire_bar_fill):
		var bar_bg: ColorRect = $ControlPanel/FireBarBg
		if bar_bg:
			var max_width: float = bar_bg.offset_right - bar_bg.offset_left
			var fill_width: float = max_width * (fire_intensity / FIRE_MAX)
			fire_bar_fill.offset_right = fire_bar_fill.offset_left + fill_width
	fire_label.text = "火势：" + str(int(fire_intensity)) + "%"

func _update_herb_position(route_idx: int) -> void:
	if route_idx >= herb_routes.size():
		return
	if route_idx >= herb_icons.size():
		return

	var route: Array = herb_routes[route_idx]
	if route.is_empty():
		return

	var progress: float = herb_progress[route_idx]
	var pos: Vector2 = _interpolate_route(route, progress)
	var icon: ColorRect = herb_icons[route_idx]
	var half_size: float = (icon.offset_right - icon.offset_left) * 0.5
	icon.offset_left = pos.x - half_size
	icon.offset_right = pos.x + half_size
	icon.offset_top = pos.y - half_size
	icon.offset_bottom = pos.y + half_size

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

func _get_active_herb_positions() -> Array[Vector2]:
	var positions: Array[Vector2] = []
	for i in range(ROUTE_COUNT):
		if herb_active[i]:
			var route: Array = herb_routes[i]
			if not route.is_empty():
				positions.append(_interpolate_route(route, herb_progress[i]))
	return positions

func _calculate_quality(herb_positions: Array[Vector2]) -> int:
	if herb_positions.is_empty():
		return 0

	var centroid: Vector2 = Vector2.ZERO
	for pos in herb_positions:
		centroid += pos
	centroid /= herb_positions.size()

	var max_spread: float = 0.0
	for pos in herb_positions:
		max_spread = max(max_spread, pos.distance_to(centroid))

	var nearest_marker_dist: float = INF
	for marker_pos in marker_positions:
		nearest_marker_dist = min(nearest_marker_dist, centroid.distance_to(marker_pos))

	var score: float = 120.0
	score -= max_spread * 0.5
	score -= nearest_marker_dist * 0.3
	score += (herb_positions.size() - 1) * 30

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

func _on_form_pill_pressed() -> void:
	if is_completed:
		return

	var active_count: int = 0
	for b in herb_active:
		if b:
			active_count += 1
	if active_count == 0:
		result_label.text = "请先选择至少一种药材！"
		return

	var positions: Array[Vector2] = _get_active_herb_positions()
	var quality: int = _calculate_quality(positions)
	var evaluation: String = _get_evaluation(quality)
	var overlap_info: String = _get_overlap_info(positions)

	is_completed = true
	result_label.text = "成丹！品质：" + evaluation + "（" + str(quality) + "分）" + overlap_info

	if quality >= 90:
		result_label.set("theme_override_colors/font_color", Color(0.2, 0.95, 0.35, 1))
	elif quality >= 50:
		result_label.set("theme_override_colors/font_color", Color(0.9, 0.75, 0.15, 1))
	else:
		result_label.set("theme_override_colors/font_color", Color(0.9, 0.35, 0.2, 1))

	_update_status_label()

func _get_overlap_info(positions: Array[Vector2]) -> String:
	if positions.size() < 2:
		return ""

	var centroid: Vector2 = Vector2.ZERO
	for pos in positions:
		centroid += pos
	centroid /= positions.size()

	var max_spread: float = 0.0
	for pos in positions:
		max_spread = max(max_spread, pos.distance_to(centroid))

	var nearest_name: String = "无"
	var nearest_dist: float = INF
	var marker_labels: Array[String] = ["标点A", "标点C", "标点B"]
	for i in range(marker_positions.size()):
		var d: float = centroid.distance_to(marker_positions[i])
		if d < nearest_dist:
			nearest_dist = d
			nearest_name = marker_labels[i]

	var info: String = " | 药材聚集度：" + str(int(max(0, 100 - max_spread * 1.5))) + "%"
	info += " | 靠近：" + nearest_name
	return info

func _on_dilute_pressed() -> void:
	if is_completed:
		return
	for i in range(ROUTE_COUNT):
		if herb_active[i]:
			herb_progress[i] = max(0.0, herb_progress[i] - DILUTE_AMOUNT)
			_update_herb_position(i)

func _on_reset_pressed() -> void:
	_reset_to_initial()
	_update_fire_display()

func _reset_to_initial() -> void:
	is_completed = false
	fire_intensity = FIRE_DEFAULT
	for i in range(ROUTE_COUNT):
		herb_progress[i] = 0.0
		_update_herb_position(i)

	check_herb1.button_pressed = true
	check_herb2.button_pressed = false
	check_herb3.button_pressed = false
	herb_active = [true, false, false]

	for i in range(ROUTE_COUNT):
		_refresh_herb_visibility(i, herb_active[i])

	result_label.text = "请选择药材开始炼丹"
	result_label.set("theme_override_colors/font_color", Color(0.6, 0.6, 0.65, 1))
	_update_status_label()

func _process(delta: float) -> void:
	if is_completed:
		return

	var any_active: bool = false
	for b in herb_active:
		if b:
			any_active = true
			break
	if not any_active:
		return

	var speed: float = (fire_intensity / FIRE_MAX) * FIRE_SPEED_MULTIPLIER * delta

	for i in range(ROUTE_COUNT):
		if herb_active[i]:
			herb_progress[i] = min(1.0, herb_progress[i] + speed)
			_update_herb_position(i)

func _input(event: InputEvent) -> void:
	if is_completed:
		return

	var any_active: bool = false
	for b in herb_active:
		if b:
			any_active = true
			break
	if not any_active:
		return

	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP and event.pressed:
			fire_intensity = min(FIRE_MAX, fire_intensity + FIRE_STEP)
			_update_fire_display()
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN and event.pressed:
			fire_intensity = max(FIRE_MIN, fire_intensity - FIRE_STEP)
			_update_fire_display()
