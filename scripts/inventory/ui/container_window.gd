class_name ContainerWindow
extends Panel

## 容器子窗口 —— 双击物品时弹出，可拖动

var _container_item: PlacedItem
var _grid_panel: GridPanel
var _title_label: Label
var _close_button: Button

const HEADER_H: int = 30
const CELL_SIZE: int = 48
const PADDING: int = 8

var _dragging_window: bool = false
var _drag_start_mouse: Vector2
var _drag_start_pos: Vector2


static func open(container_item: PlacedItem, anchor: Control) -> ContainerWindow:
	if container_item.nested_inventory == null:
		return null
	var w := ContainerWindow.new()
	w._build(container_item)
	w.position = anchor.position + anchor.size * Vector2(1.0, 0) + Vector2(12, 0)
	var vp := anchor.get_viewport_rect().size
	w.position.x = min(w.position.x, vp.x - w.size.x - 16)
	w.position.y = min(max(w.position.y, 8.0), vp.y - w.size.y - 16)
	anchor.get_parent().add_child(w)
	return w


func _build(container_item: PlacedItem) -> void:
	_container_item = container_item
	var inv := container_item.nested_inventory
	var def := container_item.item_def

	_title_label = Label.new()
	_title_label.text = "  %s (%d×%d)" % [def.item_name, inv.grid_width, inv.grid_height]
	_title_label.position = Vector2(PADDING, 6)
	_title_label.add_theme_font_size_override("font_size", 14)
	add_child(_title_label)

	_close_button = Button.new()
	_close_button.text = "×"
	_close_button.position = Vector2(0, 2)
	_close_button.size = Vector2(28, 24)
	_close_button.pressed.connect(queue_free)
	add_child(_close_button)

	var gpw := inv.grid_width * CELL_SIZE
	var gph := inv.grid_height * CELL_SIZE
	_grid_panel = GridPanel.new()
	_grid_panel.grid_inventory = inv
	_grid_panel.cell_size = CELL_SIZE
	_grid_panel.size = Vector2(gpw, gph)
	_grid_panel.position = Vector2(PADDING, HEADER_H)
	add_child(_grid_panel)

	var pw := gpw + PADDING * 2
	var ph := gph + HEADER_H + PADDING
	size = Vector2(pw, ph)
	_close_button.position.x = pw - 32

	add_theme_stylebox_override("panel", _make_stylebox())
	set_process_input(true)


func _make_stylebox() -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.05, 0.05, 0.08, 0.95)
	sb.border_width_left = 2
	sb.border_width_right = 2
	sb.border_width_top = 2
	sb.border_width_bottom = 2
	sb.border_color = Color(0.4, 0.4, 0.5)
	sb.corner_radius_top_left = 4
	sb.corner_radius_top_right = 4
	sb.corner_radius_bottom_left = 4
	sb.corner_radius_bottom_right = 4
	return sb


func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and event.keycode == KEY_X:
		queue_free()
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			var local := get_local_mouse_position()
			if local.x >= 0 and local.y >= 0 and local.y <= HEADER_H and local.x < size.x - 36:
				_dragging_window = true
				_drag_start_mouse = event.global_position
				_drag_start_pos = position
				get_parent().move_child(self, get_parent().get_child_count() - 1)
		else:
			_dragging_window = false
	elif event is InputEventMouseMotion and _dragging_window:
		position = _drag_start_pos + (event.global_position - _drag_start_mouse)
