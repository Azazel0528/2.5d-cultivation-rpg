extends Control

const HERB_COUNT: int = 3
const FIRE_MIN: float = 0.0
const FIRE_MAX: float = 100.0
const FIRE_DEFAULT: float = 50.0
const FIRE_STEP: float = 5.0
const FIRE_SPEED_MULTIPLIER: float = 0.3
const DILUTE_RATIO: float = 0.1

const HERB_NAMES: Array[String] = ["赤乌藤", "幽兰草", "碧落芝"]
const ROUTE_COLORS: Array[Color] = [
	Color(0.3, 0.1, 0.1, 1),
	Color(0.1, 0.15, 0.3, 1),
	Color(0.1, 0.3, 0.15, 1)
]
const ICON_COLORS: Array[Color] = [
	Color(0.95, 0.25, 0.2, 1),
	Color(0.2, 0.45, 0.95, 1),
	Color(0.2, 0.85, 0.35, 1)
]

var fire_intensity: float = FIRE_DEFAULT
var herb_added: Array[bool] = [false, false, false]
var herb_progress: Array[float] = [0.0, 0.0, 0.0]
var herb_routes: Array = []
var add_order: Array[int] = []
var prod_chain: Array[float] = []
var is_completed: bool = false

@onready var chart_area: Control = $ChartArea
@onready var result_label: Label = $ResultLabel

@onready var btn_add_a: Button = $ControlPanel/BtnAddA
@onready var btn_add_b: Button = $ControlPanel/BtnAddB
@onready var btn_add_c: Button = $ControlPanel/BtnAddC
@onready var label_chain: Label = $ControlPanel/LabelChain
@onready var label_current: Label = $ControlPanel/LabelCurrent

@onready var fire_bar_fill: ColorRect = $ControlPanel/FireBarFill
@onready var fire_label: Label = $ControlPanel/FireLabel

@onready var route_a: Line2D = $ChartArea/RouteA
@onready var route_b: Line2D = $ChartArea/RouteB
@onready var route_c: Line2D = $ChartArea/RouteC
@onready var herb_icon: ColorRect = $ChartArea/HerbIcon

var route_lines: Array[Line2D] = []
var markers: Array[Vector2] = []

func _ready() -> void:
	_build_routes()
	_gather_markers()
	route_lines = [route_a, route_b, route_c]
	_connect_signals()
	_reset_to_initial()
	_update_fire_display()

func _build_routes() -> void:
	herb_routes.clear()
	herb_routes.append([
		Vector2(0, 0),
		Vector2(80, 50),
		Vector2(160, 130),
		Vector2(240, 220),
		Vector2(320, 320),
		Vector2(400, 430),
		Vector2(480, 540),
		Vector2(560, 620)
	])
	herb_routes.append([
		Vector2(0, 0),
		Vector2(80, 70),
		Vector2(160, 170),
		Vector2(240, 280),
		Vector2(320, 400),
		Vector2(400, 520),
		Vector2(480, 640),
		Vector2(560, 720)
	])
	herb_routes.append([
		Vector2(0, 0),
		Vector2(100, 40),
		Vector2(200, 100),
		Vector2(300, 170),
		Vector2(400, 250),
		Vector2(500, 320),
		Vector2(600, 370),
		Vector2(700, 400)
	])

func _gather_markers() -> void:
	markers.clear()
	for label in ["A", "B", "C"]:
		var m: ColorRect = chart_area.get_node_or_null("Marker" + label) as ColorRect
		if m:
			var cx: float = (m.offset_left + m.offset_right) * 0.5
			var cy: float = (m.offset_top + m.offset_bottom) * 0.5
			markers.append(Vector2(cx, cy))

func _connect_signals() -> void:
	btn_add_a.pressed.connect(_add_herb.bind(0))
	btn_add_b.pressed.connect(_add_herb.bind(1))
	btn_add_c.pressed.connect(_add_herb.bind(2))
	$ControlPanel/BtnDilute.pressed.connect(_dilute)
	$ControlPanel/BtnFormPill.pressed.connect(_form_pill)
	$ControlPanel/BtnReset.pressed.connect(_reset)

func _add_herb(idx: int) -> void:
	if herb_added[idx]:
		return
	if is_completed:
		return

	herb_added[idx] = true
	herb_progress[idx] = 0.0
	add_order.append(idx)

	_hide_all_routes_and_herb()
	_show_current_route_and_herb()
	_update_herb_position()
	_update_ui_state()

func _hide_all_routes_and_herb() -> void:
	for line in route_lines:
		line.visible = false
	herb_icon.visible = false

func _show_current_route_and_herb() -> void:
	var idx: int = add_order.back()
	route_lines[idx].visible = true
	herb_icon.visible = true
	herb_icon.color = ICON_COLORS[idx]

func _update_ui_state() -> void:
	var parts: Array[String] = []
	for idx in add_order:
		parts.append(HERB_NAMES[idx])
	if parts.is_empty():
		label_chain.text = "炼制链：空"
		label_current.text = "当前炼制：无"
	else:
		label_chain.text = "炼制链：" + " → ".join(parts)
		label_current.text = "当前炼制：" + HERB_NAMES[add_order.back()]

func _update_fire_display() -> void:
	if fire_bar_fill and is_instance_valid(fire_bar_fill):
		var bg: ColorRect = $ControlPanel/FireBarBg
		if bg:
			var max_w: float = bg.offset_right - bg.offset_left
			var fill_w: float = max_w * (fire_intensity / FIRE_MAX)
			fire_bar_fill.offset_right = fire_bar_fill.offset_left + fill_w
	fire_label.text = "火势：" + str(int(fire_intensity)) + "%"

func _get_herb_world_pos(idx: int) -> Vector2:
	var route: Array = herb_routes[idx]
	if route.is_empty():
		return Vector2.ZERO

	var base_pos: Vector2 = _get_base_pos(idx)
	var route_pos: Vector2 = _interpolate_route(route, herb_progress[idx])
	return base_pos + route_pos - route[0]

func _get_base_pos(idx: int) -> Vector2:
	var pos: int = add_order.find(idx)
	if pos <= 0:
		return Vector2.ZERO
	var prev_idx: int = add_order[pos - 1]
	return _get_herb_world_pos(prev_idx)

func _interpolate_route(wp: Array, t: float) -> Vector2:
	var n: int = wp.size()
	if n == 0:
		return Vector2.ZERO
	if t <= 0.0:
		return wp[0]
	if t >= 1.0:
		return wp[n - 1]

	var seg: int = n - 1
	var s: float = t * seg
	var i: int = int(s)
	var f: float = s - i
	return wp[i].lerp(wp[i + 1], f)

func _update_herb_position() -> void:
	var idx: int = add_order.back()
	var pos: Vector2 = _get_herb_world_pos(idx)
	var half: float = (herb_icon.offset_right - herb_icon.offset_left) * 0.5
	herb_icon.offset_left = pos.x - half
	herb_icon.offset_right = pos.x + half
	herb_icon.offset_top = pos.y - half
	herb_icon.offset_bottom = pos.y + half

func _dilute() -> void:
	if is_completed:
		return
	if add_order.is_empty():
		return

	for idx in add_order:
		herb_progress[idx] = max(0.0, herb_progress[idx] - DILUTE_RATIO)

	_update_herb_position()

func _form_pill() -> void:
	if is_completed:
		return
	if add_order.is_empty():
		result_label.text = "请先加入药材！"
		return

	is_completed = true
	var final_pos: Vector2 = _get_herb_world_pos(add_order.back())
	var nearest_dist: float = INF
	var nearest_name: String = "无"

	var marker_labels: Array[String] = ["标点A", "标点B", "标点C"]
	for i in range(markers.size()):
		var d: float = final_pos.distance_to(markers[i])
		if d < nearest_dist:
			nearest_dist = d
			nearest_name = marker_labels[i]

	var score: float = 100.0
	score -= nearest_dist * 0.25
	score += (add_order.size() - 1) * 25

	var q: int = max(0, int(score))
	var ev: String = _eval(q)
	result_label.text = "成丹！" + ev + "（" + str(q) + "分）| 靠近：" + nearest_name

	if q >= 90:
		result_label.set("theme_override_colors/font_color", Color(0.2, 0.95, 0.35, 1))
	elif q >= 50:
		result_label.set("theme_override_colors/font_color", Color(0.9, 0.75, 0.15, 1))
	else:
		result_label.set("theme_override_colors/font_color", Color(0.9, 0.35, 0.2, 1))

	label_current.text = "当前炼制：完成"

func _eval(q: int) -> String:
	if q >= 120:
		return "完美丹药！"
	elif q >= 80:
		return "上品丹药"
	elif q >= 40:
		return "中品丹药"
	else:
		return "下品丹药"

func _reset() -> void:
	is_completed = false
	fire_intensity = FIRE_DEFAULT
	add_order.clear()

	for i in range(HERB_COUNT):
		herb_added[i] = false
		herb_progress[i] = 0.0

	_hide_all_routes_and_herb()
	_update_ui_state()
	result_label.text = "请加入药材开始炼丹"
	result_label.set("theme_override_colors/font_color", Color(0.6, 0.6, 0.65, 1))
	_update_fire_display()

func _process(delta: float) -> void:
	if is_completed:
		return
	if add_order.is_empty():
		return

	var idx: int = add_order.back()
	var speed: float = (fire_intensity / FIRE_MAX) * FIRE_SPEED_MULTIPLIER * delta
	herb_progress[idx] = min(1.0, herb_progress[idx] + speed)
	_update_herb_position()

func _input(event: InputEvent) -> void:
	if is_completed:
		return
	if add_order.is_empty():
		return

	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP and event.pressed:
			fire_intensity = min(FIRE_MAX, fire_intensity + FIRE_STEP)
			_update_fire_display()
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN and event.pressed:
			fire_intensity = max(FIRE_MIN, fire_intensity - FIRE_STEP)
			_update_fire_display()
