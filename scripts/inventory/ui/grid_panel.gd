class_name GridPanel
extends Control

## 网格背包/仓库的 UI 面板 —— 支持同网格和跨网格拖拽

signal item_pressed(placed_item: PlacedItem)
signal item_double_pressed(placed_item: PlacedItem)
signal item_right_pressed(placed_item: PlacedItem)
signal drag_started(placed_item: PlacedItem)
signal drag_completed(placed_item: PlacedItem, from_grid: GridInventory, to_grid: GridInventory, to_x: int, to_y: int, rotated: bool)

@export var grid_inventory: GridInventory:
	set(v):
		if grid_inventory:
			grid_inventory.inventory_changed.disconnect(_on_inventory_changed)
		grid_inventory = v
		if grid_inventory:
			grid_inventory.inventory_changed.connect(_on_inventory_changed)
		queue_redraw()

@export var cell_size: int = 48
@export var draw_grid_lines: bool = true

@export_group("Colors")
@export var bg_color: Color = Color(0.1, 0.1, 0.12)
@export var grid_line_color: Color = Color(0.25, 0.25, 0.3)
@export var valid_color: Color = Color(0, 0.8, 0, 0.35)
@export var invalid_color: Color = Color(0.8, 0, 0, 0.35)

# 每个面板自己是否正在拖拽
var _dragging: PlacedItem = null
var _drag_orig_x: int = 0
var _drag_orig_y: int = 0
var _drag_snap_x: int = -1
var _drag_snap_y: int = -1
var _drag_rotated: bool = false
var _drag_valid: bool = false
var _drag_offset: Vector2 = Vector2.ZERO
var _drag_target_panel: GridPanel = null
var _drag_target_grid: GridInventory = null
var _drag_overlay: DragOverlay = null
var _drag_is_merge: bool = false
var _drag_merge_target: PlacedItem = null

# 被其他面板拖拽悬停时的外部预览
var _ext_preview: ItemDef = null
var _ext_snap_x: int = -1
var _ext_snap_y: int = -1
var _ext_rotated: bool = false
var _ext_valid: bool = false

var _hover_cell_x: int = -1
var _hover_cell_y: int = -1
var _mouse_in_grid: bool = false

var _font_size: int = 12
var _small_font_size: int = 10

const _TAG_COLORS: Dictionary = {
	"medical": Color(0.8, 0.15, 0.15),
	"ammo": Color(0.85, 0.65, 0.1),
	"container": Color(0.55, 0.35, 0.15),
	"weapon": Color(0.3, 0.5, 0.7),
	"equipment": Color(0.25, 0.45, 0.55),
	"armor": Color(0.45, 0.5, 0.55),
	"consumable": Color(0.25, 0.6, 0.3),
	"food": Color(0.75, 0.45, 0.2),
	"drink": Color(0.2, 0.5, 0.75),
	"herb": Color(0.45, 0.3, 0.65),
	"alchemy": Color(0.5, 0.25, 0.6),
	"currency": Color(0.85, 0.75, 0.2),
	"cultivation": Color(0.4, 0.6, 0.7),
	"magic": Color(0.55, 0.3, 0.7),
	"tool": Color(0.4, 0.4, 0.5),
	"formation": Color(0.3, 0.35, 0.55),
}

const _FALLBACK_COLORS: Array[Color] = [
	Color(0.5, 0.5, 0.5), Color(0.6, 0.4, 0.3), Color(0.35, 0.55, 0.45),
]



func _ready() -> void:
	add_to_group("grid_panels")
	mouse_filter = MOUSE_FILTER_STOP
	mouse_entered.connect(func(): _mouse_in_grid = true; queue_redraw())
	mouse_exited.connect(func(): _mouse_in_grid = false; _hover_cell_x = -1; queue_redraw())
	set_process_input(true)
func _on_inventory_changed() -> void:
	queue_redraw()


func _cell_at(pos: Vector2) -> Vector2i:
	return Vector2i(floori(pos.x / cell_size), floori(pos.y / cell_size))


func _item_color(placed_item: PlacedItem) -> Color:
	if placed_item.item_def.filter_tags.size() > 0:
		var primary_tag := placed_item.item_def.filter_tags[0]
		if _TAG_COLORS.has(primary_tag):
			return _TAG_COLORS[primary_tag]
	return _FALLBACK_COLORS[hash(placed_item.item_def.item_id) % _FALLBACK_COLORS.size()]


func _grid_size() -> Vector2:
	if grid_inventory:
		return Vector2(grid_inventory.grid_width * cell_size, grid_inventory.grid_height * cell_size)
	return Vector2.ZERO


func get_grid_rect() -> Rect2:
	return Rect2(global_position, _grid_size())


func is_dragging() -> bool:
	return _dragging != null


## === draw ===

func _draw() -> void:
	if not grid_inventory:
		return
	var gs := _grid_size()
	draw_rect(Rect2(Vector2.ZERO, gs), bg_color, true)
	if draw_grid_lines:
		for x in range(1, grid_inventory.grid_width):
			var px := x * cell_size
			draw_line(Vector2(px, 0), Vector2(px, gs.y), grid_line_color)
		for y in range(1, grid_inventory.grid_height):
			var py := y * cell_size
			draw_line(Vector2(0, py), Vector2(gs.x, py), grid_line_color)
	draw_rect(Rect2(Vector2.ZERO, gs), Color.WHITE, false, 2.0)

	for item in grid_inventory.placed_items:
		if item == _dragging:
			continue
		_draw_placed_item(item)

	if _mouse_in_grid and not _dragging:
		var hov := grid_inventory.get_cell(_hover_cell_x, _hover_cell_y)
		if hov:
			var hw := hov.get_width() * cell_size
			var hh := hov.get_height() * cell_size
			draw_rect(Rect2(hov.pos_x * cell_size, hov.pos_y * cell_size, hw, hh), Color.WHITE, false, 2.0)
		else:
			draw_rect(Rect2(_hover_cell_x * cell_size, _hover_cell_y * cell_size, cell_size, cell_size), Color.WHITE, false, 1.0)

	# 外部拖拽悬停预览
	if _ext_preview:
		_draw_snap_overlay(_ext_preview, _ext_snap_x, _ext_snap_y, _ext_rotated, _ext_valid)

	# 自己的拖拽落点预览
	if _dragging and _drag_target_panel == self:
		if _drag_is_merge and _drag_merge_target:
			_draw_merge_highlight(_drag_merge_target)
		else:
			_draw_snap_overlay(_dragging.item_def, _drag_snap_x, _drag_snap_y, _drag_rotated, _drag_valid)



func _draw_snap_overlay(def: ItemDef, sx: int, sy: int, rotated: bool, valid: bool) -> void:
	if sx < 0 or sy < 0:
		return
	var ew := def.get_effective_width(rotated) * cell_size
	var eh := def.get_effective_height(rotated) * cell_size
	var r := Rect2(sx * cell_size, sy * cell_size, ew, eh)
	var tint := valid_color if valid else invalid_color
	draw_rect(r, tint, true)
	draw_rect(r, Color.GREEN if valid else Color.RED, false, 2.0)



func _draw_merge_highlight(target: PlacedItem) -> void:
	var w := target.get_width() * cell_size
	var h := target.get_height() * cell_size
	var r := Rect2(target.pos_x * cell_size, target.pos_y * cell_size, w, h)
	draw_rect(r, Color(0, 0.9, 0, 0.4), true)
	draw_rect(r, Color.GREEN, false, 3.0)
	var font := ThemeDB.fallback_font
	draw_string(font, r.position + Vector2(4, r.size.y / 2.0 + 4), "合并", HORIZONTAL_ALIGNMENT_LEFT, w - 8, _font_size, Color.WHITE)
func _draw_float_item() -> void:
	var mouse_local := get_local_mouse_position()
	var px := mouse_local - _drag_offset
	var clr := _item_color(_dragging)
	var ew := _dragging.item_def.get_effective_width(_drag_rotated) * cell_size
	var eh := _dragging.item_def.get_effective_height(_drag_rotated) * cell_size
	var r := Rect2(px, Vector2(ew, eh))
	var body := Color(clr, 0.75)
	draw_rect(r, body.darkened(0.2), true)
	draw_rect(r, body.lightened(0.3), false, 1.5)

	var font := ThemeDB.fallback_font
	var lbl := _dragging.item_def.item_name
	if _drag_rotated:
		lbl += " ⟳"
	var lw := ew - 4
	var nh := font.get_string_size(lbl, HORIZONTAL_ALIGNMENT_CENTER, lw, _font_size).y
	draw_string(font, r.position + Vector2(2, r.size.y / 2.0 - nh / 2.0), lbl, HORIZONTAL_ALIGNMENT_LEFT, lw, _font_size, Color.WHITE)

	var def := _dragging.item_def
	if def.get_effective_width(_drag_rotated) > 1 or def.get_effective_height(_drag_rotated) > 1:
		var sz := "%d×%d" % [def.get_effective_width(_drag_rotated), def.get_effective_height(_drag_rotated)]
		draw_string(font, r.position + Vector2(3, 3), sz, HORIZONTAL_ALIGNMENT_LEFT, lw, _small_font_size, Color(1, 1, 1, 0.5))


func _draw_placed_item(item: PlacedItem) -> void:
	var clr := _item_color(item)
	var w := item.get_width() * cell_size
	var h := item.get_height() * cell_size
	var rect := Rect2(item.pos_x * cell_size, item.pos_y * cell_size, w, h)
	draw_rect(rect, clr.darkened(0.35), true)
	draw_rect(rect, clr.lightened(0.2), false, 1.5)

	var font := ThemeDB.fallback_font
	var def := item.item_def
	var name := def.item_name
	var lw := rect.size.x - 4
	var nh := font.get_string_size(name, HORIZONTAL_ALIGNMENT_CENTER, lw, _font_size).y
	draw_string(font, rect.position + Vector2(2, rect.size.y / 2.0 - nh / 2.0), name, HORIZONTAL_ALIGNMENT_LEFT, lw, _font_size, Color.WHITE)
	if def.width > 1 or def.height > 1:
		var sz := "%d×%d" % [def.get_effective_width(item.rotated), def.get_effective_height(item.rotated)]
		draw_string(font, rect.position + Vector2(3, 3), sz, HORIZONTAL_ALIGNMENT_LEFT, lw, _small_font_size, Color(1, 1, 1, 0.5))
	if item.rotated:
		draw_string(font, Vector2(rect.position.x + rect.size.x - 16, rect.position.y + 3), "R", HORIZONTAL_ALIGNMENT_LEFT, lw, _small_font_size, Color.YELLOW)
	if item.quantity > 1:
		var q := "×%d" % item.quantity
		draw_string(font, Vector2(rect.position.x + rect.size.x - 24, rect.position.y + rect.size.y - 14), q, HORIZONTAL_ALIGNMENT_LEFT, lw, _small_font_size, Color.WHITE)


## === 外部预览接口 ===

func show_external_preview(item_def: ItemDef, x: int, y: int, rotated: bool, valid: bool) -> void:
	_ext_preview = item_def
	_ext_snap_x = x
	_ext_snap_y = y
	_ext_rotated = rotated
	_ext_valid = valid
	queue_redraw()


func hide_external_preview() -> void:
	_ext_preview = null
	queue_redraw()


## === input ===

func _input(event: InputEvent) -> void:
	if not grid_inventory:
		return

	if event is InputEventMouseButton:
		_handle_mouse_button(event)
	elif event is InputEventMouseMotion:
		_handle_mouse_motion(event)
	elif event is InputEventKey and _dragging:
		_handle_drag_key(event)


func _handle_mouse_button(event: InputEventMouseButton) -> void:
	var local := get_local_mouse_position()
	var gs := _grid_size()
	var in_self := local.x >= 0 and local.y >= 0 and local.x < gs.x and local.y < gs.y

	if event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			if event.double_click:
				if _dragging:
					_cancel_drag()
				if in_self:
					var item := grid_inventory.get_cell(_cell_at(local).x, _cell_at(local).y)
					if item:
						item_double_pressed.emit(item)
			elif in_self and _ext_preview == null:
				if event.shift_pressed:
					var cell := _cell_at(local)
					var clicked_item := grid_inventory.get_cell(cell.x, cell.y)
					if clicked_item and clicked_item.quantity > 1:
						var amount := ceili(clicked_item.quantity / 2.0)
						var new_item := grid_inventory.split_stack(clicked_item, amount)
						if new_item:
							_start_drag(new_item, grid_inventory)
							return
				var item := grid_inventory.get_cell(_cell_at(local).x, _cell_at(local).y)
				if item:
					_start_drag(item, grid_inventory)
				else:
					item_pressed.emit(null)
		elif _dragging:
			_commit_drag()

func _handle_mouse_motion(_event: InputEventMouseMotion) -> void:
	var mouse_global := get_global_mouse_position()
	var gs := _grid_size()

	# hover 高亮
	var local := get_local_mouse_position()
	if local.x >= 0 and local.y >= 0 and local.x < gs.x and local.y < gs.y:
		var cell := _cell_at(local)
		if cell.x != _hover_cell_x or cell.y != _hover_cell_y:
			_hover_cell_x = cell.x
			_hover_cell_y = cell.y
			queue_redraw()

	if not _dragging:
		return

	# 找出鼠标下的目标面板
	var new_target := _find_panel_at(mouse_global)
	if new_target != _drag_target_panel:
		if _drag_target_panel:
			_drag_target_panel.hide_external_preview()
		_drag_target_panel = new_target
		_drag_target_grid = new_target.grid_inventory if new_target else null

	# 计算在目标面板上的落点
	if _drag_target_panel:
		var tgt_local := _drag_target_panel.get_local_mouse_position()
		var def := _dragging.item_def
		var ew := def.get_effective_width(_drag_rotated)
		var eh := def.get_effective_height(_drag_rotated)
		if _drag_target_panel == self:
			var anchor := tgt_local - _drag_offset
			_drag_snap_x = _cell_at(anchor).x
			_drag_snap_y = _cell_at(anchor).y
		else:
			var cell := _drag_target_panel._cell_at(tgt_local)
			_drag_snap_x = cell.x - ew / 2
			_drag_snap_y = cell.y - eh / 2
		_drag_is_merge = false
		_drag_merge_target = null
		var mouse_cell := _drag_target_panel._cell_at(tgt_local)
		if _drag_target_grid:
			var merge_target := _drag_target_grid.get_stack_merge_target(def, mouse_cell.x, mouse_cell.y, _dragging)
			if merge_target:
				_drag_is_merge = true
				_drag_merge_target = merge_target
				_drag_valid = true
				if _drag_target_panel != self:
					_drag_target_panel.hide_external_preview()
			else:
				_drag_valid = _drag_target_grid.can_place(def, _drag_snap_x, _drag_snap_y, _drag_rotated, _dragging)
				if _drag_target_panel != self:
					_drag_target_panel.show_external_preview(def, _drag_snap_x, _drag_snap_y, _drag_rotated, _drag_valid)
	queue_redraw()


func _handle_drag_key(event: InputEventKey) -> void:
	if event.keycode == KEY_R and event.pressed and not event.echo:
		if _dragging.item_def.can_rotate:
			_drag_rotated = not _drag_rotated
			if _drag_overlay:
				_drag_overlay._rotated = _drag_rotated
			queue_redraw()


func _find_panel_at(global_pos: Vector2) -> GridPanel:
	for panel in get_tree().get_nodes_in_group("grid_panels"):
		if panel != self and panel.get_global_rect().has_point(global_pos):
			return panel
	if get_global_rect().has_point(global_pos):
		return self
	return null


## === drag ops ===

func _start_drag(item: PlacedItem, source_grid: GridInventory) -> void:
	_dragging = item
	drag_started.emit(item)
	_drag_orig_x = item.pos_x
	_drag_orig_y = item.pos_y
	_drag_rotated = item.rotated
	_drag_valid = true
	_drag_target_panel = self
	_drag_target_grid = grid_inventory

	_drag_offset = Vector2(cell_size / 2.0, cell_size / 2.0)
	_drag_snap_x = item.pos_x
	_drag_snap_y = item.pos_y
	
	# 创建全屏浮层
	var overlay := DragOverlay.new()
	overlay.size = get_parent().size
	overlay.position = position
	overlay.show_drag(item, item.rotated, cell_size, _drag_offset, _item_color(item), _font_size, _small_font_size)
	get_parent().add_child(overlay)
	_drag_overlay = overlay
	
	set_process_input(true)
	queue_redraw()


func _commit_drag() -> void:
	var item := _dragging
	var target_grid := _drag_target_grid
	var source_grid := grid_inventory if not target_grid or target_grid == grid_inventory else grid_inventory
	var from_grid: GridInventory = null

	# 确认源网格：item 当前在哪个网格里
	if grid_inventory.placed_items.has(item):
		from_grid = grid_inventory
	else:
		# 在其他网格里（理论上不会从这走，但兜底）
		for child in get_parent().get_children():
			if child is GridPanel and child.grid_inventory.placed_items.has(item):
				from_grid = child.grid_inventory
				break

	if not from_grid:
		_cancel_drag()
		return

	# 堆叠合并
	var moved := false
	if _drag_is_merge and _drag_merge_target:
		var space := _drag_merge_target.item_def.max_stack - _drag_merge_target.quantity
		var amount := mini(space, item.quantity)
		if amount > 0:
			if target_grid and target_grid != from_grid:
				# 跨网格合并
				_drag_merge_target.quantity += amount
				item.quantity -= amount
				if item.quantity <= 0:
					from_grid.remove(item)
				from_grid.inventory_changed.emit()
				target_grid.inventory_changed.emit()
				moved = true
			else:
				# 同网格合并
				moved = from_grid.merge_stacks(item, _drag_merge_target) > 0
	elif target_grid and target_grid != from_grid:
		moved = GridInventory.move_item_between(from_grid, target_grid, item, _drag_snap_x, _drag_snap_y, _drag_rotated)
	else:
		if _drag_snap_x != _drag_orig_x or _drag_snap_y != _drag_orig_y or _drag_rotated != item.rotated:
			moved = from_grid.move_item_within(item, _drag_snap_x, _drag_snap_y, _drag_rotated)

	drag_completed.emit(item, from_grid, target_grid if target_grid else from_grid, _drag_snap_x, _drag_snap_y, _drag_rotated)
	_cleanup_overlay()
	if _drag_target_panel and _drag_target_panel != self:
		_drag_target_panel.hide_external_preview()
	_dragging = null
	_drag_target_panel = null
	_drag_target_grid = null
	if moved:
		queue_redraw()
	else:
		queue_redraw()


func _cancel_drag() -> void:
	if _drag_target_panel and _drag_target_panel != self:
		_drag_target_panel.hide_external_preview()
	_cleanup_overlay()
	_dragging = null
	_drag_target_panel = null
	_drag_target_grid = null
	queue_redraw()

func _cleanup_overlay() -> void:
	if _drag_overlay:
		_drag_overlay.hide_drag()
		_drag_overlay.queue_free()
		_drag_overlay = null
