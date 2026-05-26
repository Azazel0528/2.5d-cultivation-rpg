extends Control

const GRID_COLS: int = 10
const GRID_ROWS: int = 6
const CELL_SIZE: int = 48
const GRID_OFFSET: Vector2 = Vector2(10, 70)
const PANEL_WIDTH: int = GRID_COLS * CELL_SIZE + 20
const PANEL_HEIGHT: int = GRID_ROWS * CELL_SIZE + 100

var grid: Array[bool] = []
var items: Array[Dictionary] = []
var dragging_index: int = -1
var drag_offset: Vector2 = Vector2.ZERO
var drag_orig_pos: Vector2 = Vector2.ZERO
var drag_snapped_col: int = -1
var drag_snapped_row: int = -1
var can_place: bool = false
var inventory_open: bool = false

var test_item_defs: Array[Dictionary] = [
	{name = "绷带", cols = 1, rows = 1, color = Color.WHITE},
	{name = "止痛药", cols = 1, rows = 2, color = Color(1.0, 0.3, 0.3)},
	{name = "AK-74", cols = 4, rows = 1, color = Color(0.5, 0.35, 0.2)},
	{name = "弹药箱", cols = 2, rows = 2, color = Color(0.6, 0.5, 0.1)},
	{name = "军用背包", cols = 3, rows = 2, color = Color(0.2, 0.5, 0.3)},
	{name = "水瓶", cols = 1, rows = 1, color = Color(0.3, 0.6, 1.0)},
	{name = "罐头", cols = 1, rows = 1, color = Color(0.8, 0.5, 0.3)},
	{name = "医疗包", cols = 2, rows = 1, color = Color(0.9, 0.2, 0.2)},
]

func _ready() -> void:
	_init_grid()
	_spawn_test_items()
	var panel: Panel = $InventoryPanel
	panel.size = Vector2(PANEL_WIDTH, PANEL_HEIGHT)
	panel.position = Vector2(get_viewport().get_visible_rect().size / 2.0 - panel.size / 2.0)
	var title: Label = panel.get_node("Title")
	title.position = Vector2(10, 8)
	title.text = "背包 (按 I 关闭)"
	var close_btn: Button = panel.get_node("CloseButton")
	close_btn.position = Vector2(PANEL_WIDTH - 90, 5)
	close_btn.size = Vector2(80, 30)
	close_btn.text = "关闭"
	close_btn.pressed.connect(_toggle_inventory)
	hide()

func _init_grid() -> void:
	grid.resize(GRID_COLS * GRID_ROWS)
	grid.fill(false)

func _spawn_test_items() -> void:
	var placements: Array[Dictionary] = [
		{col = 0, row = 0, def_idx = 0},
		{col = 1, row = 0, def_idx = 1},
		{col = 2, row = 0, def_idx = 2},
		{col = 6, row = 1, def_idx = 3},
		{col = 0, row = 3, def_idx = 4},
		{col = 3, row = 3, def_idx = 5},
		{col = 7, row = 4, def_idx = 6},
		{col = 8, row = 0, def_idx = 7},
	]
	for p in placements:
		var def: Dictionary = test_item_defs[p.def_idx]
		if _can_place(p.col, p.row, def.cols, def.rows):
			_try_place(def.name, def.cols, def.rows, def.color, p.col, p.row)

func _process(_delta: float) -> void:
	if Input.is_action_just_pressed("ui_cancel") and inventory_open:
		_toggle_inventory()
	if inventory_open:
		queue_redraw()

func _input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			if not inventory_open:
				return
			var mpos: Vector2 = get_local_mouse_position()
			var panel_pos: Vector2 = $InventoryPanel.position
			var local_pos: Vector2 = mpos - panel_pos
			dragging_index = _find_item_at(local_pos - GRID_OFFSET)
			if dragging_index >= 0:
				drag_orig_pos = Vector2(items[dragging_index].grid_col, items[dragging_index].grid_row)
				drag_offset = local_pos - _grid_to_pixel(items[dragging_index].grid_col, items[dragging_index].grid_row)
			drag_snapped_col = -1
			drag_snapped_row = -1
			can_place = false
		else:
			if dragging_index >= 0 and can_place:
				_commit_drag()
			elif dragging_index >= 0:
				_cancel_drag()
			dragging_index = -1
			can_place = false

func _toggle_inventory() -> void:
	inventory_open = not inventory_open
	visible = inventory_open

func _get_cell_center(col: int, row: int) -> Vector2:
	return GRID_OFFSET + Vector2(col * CELL_SIZE + CELL_SIZE / 2.0, row * CELL_SIZE + CELL_SIZE / 2.0)

func _grid_to_pixel(col: int, row: int) -> Vector2:
	return GRID_OFFSET + Vector2(col * CELL_SIZE, row * CELL_SIZE)

func _pixel_to_grid(pos: Vector2) -> Vector2i:
	var local: Vector2 = pos - GRID_OFFSET
	return Vector2i(floori(local.x / CELL_SIZE), floori(local.y / CELL_SIZE))

func _find_item_at(pos: Vector2) -> int:
	for i in range(items.size()):
		var it: Dictionary = items[i]
		var left: float = it.grid_col * CELL_SIZE
		var top: float = it.grid_row * CELL_SIZE
		var right: float = left + it.cols * CELL_SIZE
		var bottom: float = top + it.rows * CELL_SIZE
		if pos.x >= left and pos.x < right and pos.y >= top and pos.y < bottom:
			return i
	return -1

func _can_place(col: int, row: int, cols: int, rows: int, exclude_idx: int = -1) -> bool:
	if col < 0 or row < 0 or col + cols > GRID_COLS or row + rows > GRID_ROWS:
		return false
	for r in range(row, row + rows):
		for c in range(col, col + cols):
			var idx: int = r * GRID_COLS + c
			if grid[idx]:
				var occupied_by: int = -1
				for j in range(items.size()):
					if j == exclude_idx:
						continue
					var it: Dictionary = items[j]
					if c >= it.grid_col and c < it.grid_col + it.cols and r >= it.grid_row and r < it.grid_row + it.rows:
						occupied_by = j
						break
				if occupied_by != exclude_idx and occupied_by >= 0:
					return false
	return true

func _mark_grid_cells(col: int, row: int, cols: int, rows: int, val: bool) -> void:
	for r in range(row, row + rows):
		for c in range(col, col + cols):
			grid[r * GRID_COLS + c] = val

func _try_place(nm: String, cols: int, rows: int, clr: Color, col: int, row: int) -> bool:
	if not _can_place(col, row, cols, rows):
		return false
	_mark_grid_cells(col, row, cols, rows, true)
	var item: Dictionary = {
		name = nm,
		cols = cols,
		rows = rows,
		color = clr,
		grid_col = col,
		grid_row = row,
	}
	items.append(item)
	return true

func _commit_drag() -> void:
	var it: Dictionary = items[dragging_index]
	var old_col: int = it.grid_col
	var old_row: int = it.grid_row
	var old_cols: int = it.cols
	var old_rows: int = it.rows
	_mark_grid_cells(old_col, old_row, old_cols, old_rows, false)
	_mark_grid_cells(drag_snapped_col, drag_snapped_row, old_cols, old_rows, true)
	it.grid_col = drag_snapped_col
	it.grid_row = drag_snapped_row
	dragging_index = -1

func _cancel_drag() -> void:
	dragging_index = -1

func _get_drag_snap_col() -> int:
	var mpos: Vector2 = get_local_mouse_position()
	var panel_pos: Vector2 = $InventoryPanel.position
	var local: Vector2 = mpos - panel_pos - GRID_OFFSET - drag_offset + Vector2(CELL_SIZE / 2.0, CELL_SIZE / 2.0)
	return floori(local.x / CELL_SIZE)

func _get_drag_snap_row() -> int:
	var mpos: Vector2 = get_local_mouse_position()
	var panel_pos: Vector2 = $InventoryPanel.position
	var local: Vector2 = mpos - panel_pos - GRID_OFFSET - drag_offset + Vector2(CELL_SIZE / 2.0, CELL_SIZE / 2.0)
	return floori(local.y / CELL_SIZE)

func _draw() -> void:
	if not inventory_open:
		return
	var panel: Panel = $InventoryPanel
	var ppos: Vector2 = panel.position
	var rect: Rect2 = Rect2(ppos + GRID_OFFSET, Vector2(GRID_COLS * CELL_SIZE, GRID_ROWS * CELL_SIZE))

	# grid border
	draw_rect(rect, Color(0.0, 0.0, 0.0), false, 2.0)

	# grid lines
	for c in range(1, GRID_COLS):
		var x: float = rect.position.x + c * CELL_SIZE
		draw_line(Vector2(x, rect.position.y), Vector2(x, rect.position.y + rect.size.y), Color(0.3, 0.3, 0.35))
	for r in range(1, GRID_ROWS):
		var y: float = rect.position.y + r * CELL_SIZE
		draw_line(Vector2(rect.position.x, y), Vector2(rect.position.x + rect.size.x, y), Color(0.3, 0.3, 0.35))

	# items
	for i in range(items.size()):
		if i == dragging_index:
			continue
		var it: Dictionary = items[i]
		_draw_item(it.grid_col, it.grid_row, it.cols, it.rows, it.color, it.name, ppos)

	# drag ghost
	if dragging_index >= 0:
		var it: Dictionary = items[dragging_index]
		var dc: int = _get_drag_snap_col()
		var dr: int = _get_drag_snap_row()
		if dc != drag_snapped_col or dr != drag_snapped_row:
			drag_snapped_col = dc
			drag_snapped_row = dr
			can_place = _can_place(dc, dr, it.cols, it.rows, dragging_index)
		var highlight: Color = Color.GREEN if can_place else Color.RED
		highlight.a = 0.4
		var ghost_r: Rect2 = Rect2(ppos + _grid_to_pixel(dc, dr), Vector2(it.cols * CELL_SIZE, it.rows * CELL_SIZE))
		draw_rect(ghost_r, highlight, true)
		draw_rect(ghost_r, Color.WHITE if can_place else Color.RED, false, 2.0)
		# label
		var lbl_pos: Vector2 = ghost_r.position + ghost_r.size / 2.0
		draw_string(ThemeDB.fallback_font, lbl_pos - Vector2(20, -5), it.name, HORIZONTAL_ALIGNMENT_CENTER, ghost_r.size.x, 16, Color.WHITE)

func _draw_item(col: int, row: int, cols: int, rows: int, clr: Color, nm: String, ppos: Vector2) -> void:
	var r: Rect2 = Rect2(ppos + _grid_to_pixel(col, row), Vector2(cols * CELL_SIZE, rows * CELL_SIZE))
	draw_rect(r, clr.darkened(0.3), true)
	draw_rect(r, clr, false, 1.5)
	var lbl_pos: Vector2 = r.position + r.size / 2.0
	draw_string(ThemeDB.fallback_font, lbl_pos - Vector2(20, -5), nm, HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 16, Color.WHITE)
	if cols > 1 or rows > 1:
		var sz_label: String = "%dx%d" % [cols, rows]
		draw_string(ThemeDB.fallback_font, r.position + Vector2(4, 4), sz_label, HORIZONTAL_ALIGNMENT_LEFT, r.size.x, 12, Color(1, 1, 1, 0.6))

func _on_toggle() -> void:
	_toggle_inventory()