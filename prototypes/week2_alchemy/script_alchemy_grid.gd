extends Control

const GRID_SIZE: int = 6
const CELL_SIZE: int = 80
const GAP_SIZE: int = 1

const COLOR_CELL_DEFAULT: Color = Color(0.14, 0.14, 0.18, 1.0)
const COLOR_CELL_PATH: Color = Color(0.25, 0.4, 0.6, 1.0)
const COLOR_CELL_HOVER: Color = Color(0.2, 0.2, 0.28, 1.0)
const COLOR_CELL_START: Color = Color(0.15, 0.5, 0.2, 1.0)
const COLOR_CELL_END: Color = Color(0.5, 0.35, 0.1, 1.0)

var grid_cells: Array = []
var path_indices: Array[int] = []
var is_drawing: bool = false
var last_hovered_cell: int = -1

var herbs_collected: int = 0
var traps_hit: int = 0
var total_steps: int = 0
var is_completed: bool = false

var herb_cells: Dictionary = {}
var trap_cells: Dictionary = {}
var start_cell: int = -1
var end_cell: int = -1

@onready var grid_area: Control = $GridArea
@onready var label_steps: Label = $InfoPanel/LabelSteps
@onready var label_herbs: Label = $InfoPanel/LabelHerbs
@onready var label_traps: Label = $InfoPanel/LabelTraps
@onready var label_score: Label = $InfoPanel/LabelScore
@onready var label_result: Label = $LabelResult
@onready var btn_reset: Button = $BtnReset

func _ready() -> void:
	_build_cell_map()
	_map_herb_and_trap_cells()
	_reset_state()
	btn_reset.pressed.connect(_on_reset_pressed)

func _build_cell_map() -> void:
	grid_cells.clear()
	for y in range(GRID_SIZE):
		for x in range(GRID_SIZE):
			var cell_name: String = "Cell_" + str(x) + "_" + str(y)
			var cell: ColorRect = grid_area.get_node_or_null(cell_name) as ColorRect
			if cell:
				grid_cells.append(cell)

func _map_herb_and_trap_cells() -> void:
	var herb_names: Array[String] = ["Herb_2_1", "Herb_4_2", "Herb_1_3", "Herb_3_4"]
	var trap_names: Array[String] = ["Trap_3_1", "Trap_1_4"]

	herb_cells.clear()
	trap_cells.clear()

	for herb_name in herb_names:
		var pos: Vector2 = _get_marker_cell_position(herb_name)
		if pos.x >= 0:
			herb_cells[pos] = true

	for trap_name in trap_names:
		var pos: Vector2 = _get_marker_cell_position(trap_name)
		if pos.x >= 0:
			trap_cells[pos] = true

	start_cell = _pos_to_index(Vector2(0, 0))
	end_cell = _pos_to_index(Vector2(GRID_SIZE - 1, GRID_SIZE - 1))

func _get_marker_cell_position(marker_name: String) -> Vector2:
	var parts: PackedStringArray = marker_name.split("_")
	if parts.size() == 3:
		var col: int = int(parts[1])
		var row: int = int(parts[2])
		return Vector2(col, row)
	return Vector2(-1, -1)

func _pos_to_index(pos: Vector2) -> int:
	return int(pos.y) * GRID_SIZE + int(pos.x)

func _index_to_pos(index: int) -> Vector2:
	return Vector2(index % GRID_SIZE, index / GRID_SIZE)

func _index_to_global_rect(index: int) -> Rect2:
	var pos: Vector2 = _index_to_pos(index)
	var local_x: float = pos.x * (CELL_SIZE + GAP_SIZE) + GAP_SIZE
	var local_y: float = pos.y * (CELL_SIZE + GAP_SIZE) + GAP_SIZE
	return Rect2(
		grid_area.global_position.x + local_x,
		grid_area.global_position.y + local_y,
		CELL_SIZE - GAP_SIZE * 2,
		CELL_SIZE - GAP_SIZE * 2
	)

func _global_to_index(global_pos: Vector2) -> int:
	var local_pos: Vector2 = global_pos - grid_area.global_position
	var col: int = int(local_pos.x / (CELL_SIZE + GAP_SIZE))
	var row: int = int(local_pos.y / (CELL_SIZE + GAP_SIZE))
	if col < 0 or col >= GRID_SIZE or row < 0 or row >= GRID_SIZE:
		return -1
	return int(row) * GRID_SIZE + int(col)

func _is_adjacent(from_index: int, to_index: int) -> bool:
	var from_pos: Vector2 = _index_to_pos(from_index)
	var to_pos: Vector2 = _index_to_pos(to_index)
	var dx: int = abs(int(from_pos.x) - int(to_pos.x))
	var dy: int = abs(int(from_pos.y) - int(to_pos.y))
	return (dx + dy) == 1

func _is_valid_next_cell(cell_index: int) -> bool:
	if cell_index < 0 or cell_index >= grid_cells.size():
		return false
	if path_indices.is_empty():
		return cell_index == start_cell
	if cell_index in path_indices:
		return false
	return _is_adjacent(path_indices.back(), cell_index)

func _add_cell_to_path(cell_index: int) -> void:
	if not _is_valid_next_cell(cell_index):
		return

	path_indices.append(cell_index)
	total_steps += 1

	var cell_pos: Vector2 = _index_to_pos(cell_index)

	if herb_cells.has(cell_pos):
		herbs_collected += 1
		if not is_completed:
			_remove_herb_marker(cell_pos)
		herb_cells.erase(cell_pos)

	if trap_cells.has(cell_pos):
		traps_hit += 1
		if not is_completed:
			_remove_trap_marker(cell_pos)

	_update_cell_color(cell_index)
	_update_info_labels()

	if cell_index == end_cell:
		_complete_path()

func _remove_herb_marker(pos: Vector2) -> void:
	var marker_name: String = "Herb_" + str(int(pos.x)) + "_" + str(int(pos.y))
	var marker: Node = grid_area.get_node_or_null(marker_name)
	if marker:
		marker.queue_free()

func _remove_trap_marker(pos: Vector2) -> void:
	var marker_name: String = "Trap_" + str(int(pos.x)) + "_" + str(int(pos.y))
	var marker: Node = grid_area.get_node_or_null(marker_name)
	if marker:
		marker.queue_free()

func _update_cell_color(cell_index: int) -> void:
	if cell_index < 0 or cell_index >= grid_cells.size():
		return
	if cell_index == start_cell:
		grid_cells[cell_index].color = COLOR_CELL_START
	elif cell_index == end_cell:
		grid_cells[cell_index].color = COLOR_CELL_END
	else:
		grid_cells[cell_index].color = COLOR_CELL_PATH

func _update_info_labels() -> void:
	label_steps.text = "步数：" + str(total_steps)
	label_herbs.text = "药材收集：" + str(herbs_collected) + " / 4"
	label_traps.text = "陷阱触发：" + str(traps_hit) + " / 2"
	label_score.text = "评分：" + str(_calculate_score())

func _calculate_score() -> int:
	var score: int = herbs_collected * 50
	score -= traps_hit * 30
	score += max(0, 20 - total_steps) * 5
	return max(0, score)

func _complete_path() -> void:
	is_completed = true
	var score: int = _calculate_score()
	var evaluation: String = _get_evaluation(score)
	label_result.text = "炼丹完成！评分：" + str(score) + " 分 —— " + evaluation
	if score >= 150:
		label_result.set("theme_override_colors/font_color", Color(0.2, 0.9, 0.3, 1))
	elif score >= 80:
		label_result.set("theme_override_colors/font_color", Color(0.9, 0.7, 0.15, 1))
	else:
		label_result.set("theme_override_colors/font_color", Color(0.9, 0.2, 0.15, 1))

func _get_evaluation(score: int) -> String:
	if score >= 180:
		return "完美丹药！"
	elif score >= 120:
		return "上品丹药"
	elif score >= 60:
		return "中品丹药"
	else:
		return "下品丹药"

func _reset_state() -> void:
	path_indices.clear()
	is_drawing = false
	last_hovered_cell = -1
	herbs_collected = 0
	traps_hit = 0
	total_steps = 0
	is_completed = false

	for cell in grid_cells:
		if is_instance_valid(cell):
			cell.color = COLOR_CELL_DEFAULT

	label_steps.text = "步数：0"
	label_herbs.text = "药材收集：0 / 4"
	label_traps.text = "陷阱触发：0 / 2"
	label_score.text = "评分：0"
	label_result.text = "请在网格上拖拽鼠标绘制炼丹路径"
	label_result.set("theme_override_colors/font_color", Color(0.6, 0.6, 0.65, 1))

	_map_herb_and_trap_cells()

func _on_reset_pressed() -> void:
	_reset_state()
	if grid_area:
		_remove_markers_in_scene()
	_remove_filename_herb_markers()
	_reset_state()

func _remove_markers_in_scene() -> void:
	var pattern: String = "Herb_"
	for child in grid_area.get_children():
		if child.name.begins_with(pattern) or child.name.begins_with("Trap_"):
			child.queue_free()

func _remove_filename_herb_markers() -> void:
	for y in range(GRID_SIZE):
		for x in range(GRID_SIZE):
			var herb_name: String = "Herb_" + str(x) + "_" + str(y)
			var herb: Node = grid_area.get_node_or_null(herb_name)
			if herb:
				herb.queue_free()
			var trap_name: String = "Trap_" + str(x) + "_" + str(y)
			var trap: Node = grid_area.get_node_or_null(trap_name)
			if trap:
				trap.queue_free()

func _process(_delta: float) -> void:
	if is_drawing and not is_completed:
		var mouse_pos: Vector2 = get_global_mouse_position()
		var hovered: int = _global_to_index(mouse_pos)
		if hovered != last_hovered_cell:
			if last_hovered_cell >= 0 and last_hovered_cell < grid_cells.size():
				if last_hovered_cell not in path_indices:
					grid_cells[last_hovered_cell].color = COLOR_CELL_DEFAULT
			if hovered >= 0 and _is_valid_next_cell(hovered):
				grid_cells[hovered].color = COLOR_CELL_HOVER
			last_hovered_cell = hovered

func _input(event: InputEvent) -> void:
	if is_completed:
		return

	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_LEFT:
			if event.pressed:
				_try_start_path()
			else:
				_finish_drawing()

func _try_start_path() -> void:
	var mouse_pos: Vector2 = get_global_mouse_position()
	var cell_index: int = _global_to_index(mouse_pos)
	if path_indices.is_empty() and cell_index == start_cell:
		is_drawing = true
		label_result.text = "正在绘制路径..."

func _finish_drawing() -> void:
	if is_drawing and not is_completed and not path_indices.is_empty():
		var last_cell: int = path_indices.back()
		if last_cell == end_cell:
			_complete_path()
		else:
			label_result.text = "路径未到达终点，请重新开始"
	is_drawing = false
	last_hovered_cell = -1
