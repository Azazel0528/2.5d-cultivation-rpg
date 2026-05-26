class_name DragOverlay
extends Control

## 拖拽时的浮动物品绘制层 —— 添加到父容器后覆盖整个区域，物品跟随鼠标全局移动

var _item: PlacedItem = null
var _rotated: bool = false
var _cell_size: int = 48
var _offset: Vector2 = Vector2.ZERO
var _color: Color = Color.WHITE
var _font_size: int = 12
var _small_font_size: int = 10


func _init() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE


func show_drag(item: PlacedItem, rotated: bool, cell_size: int, offset: Vector2, color: Color, font_size: int = 12, small_font_size: int = 10) -> void:
	_item = item
	_rotated = rotated
	_cell_size = cell_size
	_offset = offset
	_color = color
	_font_size = font_size
	_small_font_size = small_font_size
	visible = true
	set_process(true)


func hide_drag() -> void:
	_item = null
	visible = false
	set_process(false)


func _process(_delta: float) -> void:
	if _item:
		queue_redraw()


func _draw() -> void:
	if not _item:
		return
	var mouse_local := get_local_mouse_position()
	var pos := mouse_local - _offset
	var ew := _item.item_def.get_effective_width(_rotated) * _cell_size
	var eh := _item.item_def.get_effective_height(_rotated) * _cell_size
	var r := Rect2(pos, Vector2(ew, eh))
	var body := Color(_color, 0.75)
	draw_rect(r, body.darkened(0.2), true)
	draw_rect(r, body.lightened(0.3), false, 1.5)

	var font := ThemeDB.fallback_font
	var lbl := _item.item_def.item_name
	if _rotated:
		lbl += " ⟳"
	var lw := ew - 4
	var nh := font.get_string_size(lbl, HORIZONTAL_ALIGNMENT_CENTER, lw, _font_size).y
	draw_string(font, r.position + Vector2(2, r.size.y / 2.0 - nh / 2.0), lbl, HORIZONTAL_ALIGNMENT_LEFT, lw, _font_size, Color.WHITE)

	var def := _item.item_def
	if def.get_effective_width(_rotated) > 1 or def.get_effective_height(_rotated) > 1:
		var sz := "%d×%d" % [def.get_effective_width(_rotated), def.get_effective_height(_rotated)]
		draw_string(font, r.position + Vector2(3, 3), sz, HORIZONTAL_ALIGNMENT_LEFT, lw, _small_font_size, Color(1, 1, 1, 0.5))
