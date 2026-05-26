class_name GridInventory
extends Resource

## === 信号 ===
signal item_placed(placed_item: PlacedItem, at_x: int, at_y: int)
signal item_removed(placed_item: PlacedItem, from_x: int, from_y: int)
signal item_moved(placed_item: PlacedItem, from_x: int, from_y: int, to_x: int, to_y: int)
signal inventory_changed()
signal item_overflow(placed_item: PlacedItem)

## === 属性 ===
@export var grid_width: int = 10
@export var grid_height: int = 6
## 过滤标签（非空时只接受含交集标签的物品）
@export var filter_tags: Array[String] = []
## 当前嵌套深度（0 = 根）
@export var nesting_depth: int = 0
## 全局最大嵌套深度
@export var max_nesting_depth: int = 3

## 格子数据：一维数组 size=w*h，元素为 PlacedItem 或 null
var grid_data: Array = []
## 已放置物品列表
var placed_items: Array[PlacedItem] = []

var _suppress_signals: bool = false


## === 初始化 ===

func _init(p_width: int = 10, p_height: int = 6) -> void:
	grid_width = p_width
	grid_height = p_height
	_rebuild_empty_grid()


func _rebuild_empty_grid() -> void:
	grid_data.clear()
	grid_data.resize(grid_width * grid_height)
	grid_data.fill(null)


func _rebuild_grid_from_items() -> void:
	_rebuild_empty_grid()
	for item in placed_items:
		_write_item_to_grid(item)


func _idx(x: int, y: int) -> int:
	return y * grid_width + x


## === 格子读写 ===

func _write_item_to_grid(item: PlacedItem) -> void:
	for dy in item.get_height():
		for dx in item.get_width():
			grid_data[_idx(item.pos_x + dx, item.pos_y + dy)] = item


func _clear_item_from_grid(item: PlacedItem) -> void:
	for dy in item.get_height():
		for dx in item.get_width():
			grid_data[_idx(item.pos_x + dx, item.pos_y + dy)] = null


func get_cell(x: int, y: int) -> PlacedItem:
	if x < 0 or x >= grid_width or y < 0 or y >= grid_height:
		return null
	return grid_data[_idx(x, y)]


## === 过滤检查 ===

func _passes_filter(item_def: ItemDef) -> bool:
	if filter_tags.is_empty():
		return true
	for tag in item_def.filter_tags:
		if tag in filter_tags:
			return true
	return false


## === 核心：can_place ===

func can_place(item_def: ItemDef, x: int, y: int, p_rotated: bool, ignore_item: PlacedItem = null) -> bool:
	var w := item_def.get_effective_width(p_rotated)
	var h := item_def.get_effective_height(p_rotated)

	if x < 0 or y < 0 or x + w > grid_width or y + h > grid_height:
		return false

	if not _passes_filter(item_def):
		return false

	for dy in h:
		for dx in w:
			var cell = grid_data[_idx(x + dx, y + dy)]
			if cell != null and cell != ignore_item:
				return false

	return true


## === 核心：place ===

func place(item_def: ItemDef, x: int, y: int, p_rotated: bool, p_quantity: int = 1) -> PlacedItem:
	if not can_place(item_def, x, y, p_rotated):
		return null

	var item := PlacedItem.new(item_def, x, y, p_rotated)
	item.quantity = p_quantity

	if item_def.is_container:
		item.nested_inventory = init_nested_inventory(item_def)

	placed_items.append(item)
	_write_item_to_grid(item)

	if not _suppress_signals:
		item_placed.emit(item, x, y)
		inventory_changed.emit()

	return item


## === 核心：remove ===

func remove(placed_item: PlacedItem) -> bool:
	var idx := placed_items.find(placed_item)
	if idx == -1:
		return false

	var old_x := placed_item.pos_x
	var old_y := placed_item.pos_y

	_clear_item_from_grid(placed_item)
	placed_items.remove_at(idx)

	if not _suppress_signals:
		item_removed.emit(placed_item, old_x, old_y)
		inventory_changed.emit()

	return true


## === 核心：find_any_space ===

func find_any_space(item_def: ItemDef) -> Dictionary:
	var orientations := [false]
	if item_def.can_rotate:
		orientations.append(true)

	for y in grid_height:
		for x in grid_width:
			for rot in orientations:
				if can_place(item_def, x, y, rot):
					return {"x": x, "y": y, "rotated": rot}
	return {}


## === 核心：move_item (同网格内，改变位置/旋转) ===

func move_item_within(placed_item: PlacedItem, new_x: int, new_y: int, new_rotated: bool) -> bool:
	if not placed_items.has(placed_item):
		return false

	if placed_item.pos_x == new_x and placed_item.pos_y == new_y and placed_item.rotated == new_rotated:
		return true

	if not can_place(placed_item.item_def, new_x, new_y, new_rotated, placed_item):
		return false

	var old_x := placed_item.pos_x
	var old_y := placed_item.pos_y

	_clear_item_from_grid(placed_item)
	placed_item.pos_x = new_x
	placed_item.pos_y = new_y
	placed_item.rotated = new_rotated
	_write_item_to_grid(placed_item)

	if not _suppress_signals:
		item_moved.emit(placed_item, old_x, old_y, new_x, new_y)
		inventory_changed.emit()

	return true


## === 核心：跨网格移动 ===

static func move_item_between(
	from_grid: GridInventory,
	to_grid: GridInventory,
	placed_item: PlacedItem,
	new_x: int, new_y: int, new_rotated: bool
) -> bool:
	if not from_grid.placed_items.has(placed_item):
		return false

	if _would_create_cycle(placed_item, to_grid):
		return false

	if placed_item.item_def.is_container:
		var subtree_depth := _calc_max_subtree_depth(placed_item)
		if to_grid.nesting_depth + subtree_depth + 1 > to_grid.max_nesting_depth:
			return false

	if not to_grid.can_place(placed_item.item_def, new_x, new_y, new_rotated):
		return false

	var old_x := placed_item.pos_x
	var old_y := placed_item.pos_y

	from_grid._clear_item_from_grid(placed_item)
	from_grid.placed_items.erase(placed_item)

	if placed_item.nested_inventory:
		placed_item.nested_inventory.nesting_depth = to_grid.nesting_depth + 1

	placed_item.pos_x = new_x
	placed_item.pos_y = new_y
	placed_item.rotated = new_rotated

	to_grid.placed_items.append(placed_item)
	to_grid._write_item_to_grid(placed_item)

	from_grid.item_removed.emit(placed_item, old_x, old_y)
	from_grid.inventory_changed.emit()
	to_grid.item_placed.emit(placed_item, new_x, new_y)
	to_grid.inventory_changed.emit()

	return true


## === 循环检测 ===

static func _would_create_cycle(placed_item: PlacedItem, target_grid: GridInventory) -> bool:
	if placed_item.nested_inventory == null:
		return false
	return _grid_contains_descendant(placed_item.nested_inventory, target_grid)


static func _grid_contains_descendant(grid: GridInventory, target: GridInventory) -> bool:
	if grid == target:
		return true
	for item in grid.placed_items:
		if item.nested_inventory and _grid_contains_descendant(item.nested_inventory, target):
			return true
	return false


static func _calc_max_subtree_depth(placed_item: PlacedItem) -> int:
	if placed_item.nested_inventory == null:
		return 0
	var max_d := 0
	for item in placed_item.nested_inventory.placed_items:
		var d := _calc_max_subtree_depth(item) + 1
		if d > max_d:
			max_d = d
	return max_d


## === auto_sort ===

func auto_sort() -> void:
	var all_items := placed_items.duplicate()
	if all_items.is_empty():
		return

	all_items.sort_custom(_sort_by_area_desc)

	begin_batch()
	for item in placed_items:
		_clear_item_from_grid(item)
	placed_items.clear()

	for item in all_items:
		var space := find_any_space(item.item_def)
		if not space.is_empty():
			item.pos_x = space.x
			item.pos_y = space.y
			item.rotated = space.rotated
			placed_items.append(item)
			_write_item_to_grid(item)
		else:
			item_overflow.emit(item)

	end_batch()


static func _sort_by_area_desc(a: PlacedItem, b: PlacedItem) -> bool:
	var area_a := a.item_def.get_area()
	var area_b := b.item_def.get_area()
	if area_a != area_b:
		return area_a > area_b
	return a.item_def.width > b.item_def.width


## === Batch 操作 ===

func begin_batch() -> void:
	_suppress_signals = true


func end_batch() -> void:
	_suppress_signals = false
	inventory_changed.emit()


## === 查询 ===

func get_items_in_rect(x: int, y: int, w: int, h: int) -> Array[PlacedItem]:
	var seen := {}
	for dy in h:
		for dx in w:
			var item := get_cell(x + dx, y + dy)
			if item and not seen.has(item.instance_uid):
				seen[item.instance_uid] = item
	return seen.values()


func get_free_cell_count() -> int:
	var count := 0
	for cell in grid_data:
		if cell == null:
			count += 1
	return count


func is_empty() -> bool:
	return placed_items.is_empty()


## === 堆叠合并 ===

func add_item(item_def: ItemDef, at_x: int = 0, at_y: int = 0, p_rotated: bool = false, p_quantity: int = 1) -> int:
	"""尽量将物品放入网格：先合并到已有堆叠，剩余新建格子。
	返回实际放入的数量。"""
	var remaining := p_quantity
	var max_stack := item_def.max_stack

	# 1. 尝试合并到已有同物品堆叠
	if max_stack > 1:
		for item in placed_items:
			if item.item_def.item_id == item_def.item_id and item.quantity < max_stack:
				var space: int = mini(max_stack - item.quantity, remaining)
				item.quantity += space
				remaining -= space
				if not _suppress_signals:
					inventory_changed.emit()
				if remaining <= 0:
					return p_quantity

	# 2. 剩余数量: 尝试新建物品
	if remaining > 0:
		var space := find_any_space(item_def)
		if not space.is_empty():
			var qty: int = mini(remaining, max_stack)
			var pi := place(item_def, space.x, space.y, space.rotated)
			if pi:
				pi.quantity = qty
				remaining -= qty
		elif at_x >= 0 and at_y >= 0:
			if can_place(item_def, at_x, at_y, p_rotated):
				var qty: int = mini(remaining, max_stack)
				var pi := place(item_def, at_x, at_y, p_rotated)
				if pi:
					pi.quantity = qty
					remaining -= qty

	return p_quantity - remaining




## === 堆叠合并目标检测 ===

func get_stack_merge_target(item_def: ItemDef, at_x: int, at_y: int, source_item: PlacedItem) -> PlacedItem:
	"""检查 (at_x, at_y) 格子上是否有可合并的同类型堆叠物品"""
	if item_def.max_stack <= 1:
		return null
	var cell := get_cell(at_x, at_y)
	if cell == null or cell == source_item:
		return null
	if cell.item_def.item_id != item_def.item_id:
		return null
	if cell.quantity >= cell.item_def.max_stack:
		return null
	return cell


## === 堆叠合并 ===

func merge_stacks(source: PlacedItem, target: PlacedItem) -> int:
	"""将 source 的数量合并到 target，返回实际转移数量"""
	if source.item_def.item_id != target.item_def.item_id:
		return 0
	var space := target.item_def.max_stack - target.quantity
	var amount := mini(space, source.quantity)
	if amount <= 0:
		return 0
	target.quantity += amount
	source.quantity -= amount
	if source.quantity <= 0:
		remove(source)
	if not _suppress_signals:
		inventory_changed.emit()
	return amount


## === 堆叠拆分 ===

func split_stack(item: PlacedItem, amount: int) -> PlacedItem:
	"""从 item 拆分出 amount 数量的新物品，自动找空位放置。返回新物品或 null"""
	if amount <= 0 or amount >= item.quantity:
		return null

	var space := find_any_space(item.item_def)
	if space.is_empty():
		return null

	item.quantity -= amount

	var new_item := PlacedItem.new(item.item_def, space.x, space.y, space.rotated)
	new_item.quantity = amount
	placed_items.append(new_item)
	_write_item_to_grid(new_item)

	if not _suppress_signals:
		inventory_changed.emit()

	return new_item

## === 容器嵌套网格初始化 ===

func init_nested_inventory(item_def: ItemDef) -> GridInventory:
	if not item_def.is_container:
		return null
	var inv := GridInventory.new(item_def.container_width, item_def.container_height)
	inv.nesting_depth = nesting_depth + 1
	inv.max_nesting_depth = item_def.max_nesting_depth
	if not item_def.allowed_child_tags.is_empty():
		inv.filter_tags.assign(item_def.allowed_child_tags.duplicate())
	return inv


## === 序列化 ===

func to_dict() -> Dictionary:
	var items_arr := []
	for item in placed_items:
		items_arr.append(item.to_dict())
	return {
		"grid_width": grid_width,
		"grid_height": grid_height,
		"nesting_depth": nesting_depth,
		"filter_tags": filter_tags.duplicate(),
		"items": items_arr,
	}


static func from_dict(d: Dictionary, item_db: Dictionary = {}) -> GridInventory:
	var inv := GridInventory.new(d.get("grid_width", 10), d.get("grid_height", 6))
	inv.nesting_depth = d.get("nesting_depth", 0)
	inv.filter_tags.assign(d.get("filter_tags", []))
	inv._rebuild_empty_grid()
	for item_dict in d.get("items", []):
		var item := _restore_placed_item(item_dict, inv, item_db)
		if item:
			inv.placed_items.append(item)
			inv._write_item_to_grid(item)
	return inv


static func _restore_placed_item(d: Dictionary, parent_grid: GridInventory, item_db: Dictionary) -> PlacedItem:
	var item_id: String = d.get("item_id", "")
	var item_def: ItemDef = item_db.get(item_id, null)
	if not item_def:
		push_warning("GridInventory: unknown item_id '%s' during restore" % item_id)
		return null

	var item := PlacedItem.new(item_def, d.get("pos_x", 0), d.get("pos_y", 0), d.get("rotated", false))
	item.instance_uid = d.get("instance_uid", item.instance_uid)
	item.quantity = d.get("quantity", 1)

	if item_def.is_container and d.has("nested_inventory"):
		item.nested_inventory = GridInventory.from_dict(d.nested_inventory, item_db)
		item.nested_inventory.nesting_depth = parent_grid.nesting_depth + 1

	return item
