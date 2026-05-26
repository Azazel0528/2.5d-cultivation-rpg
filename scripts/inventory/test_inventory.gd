extends Node

var _passed := 0
var _failed := 0
var _test_name := ""


func _ready() -> void:
	print("\n========================================")
	print("  网格背包系统 — 白盒测试")
	print("========================================\n")
	run_all_tests()
	print("\n========================================")
	print("  结果: %d 通过, %d 失败, %d 总计" % [_passed, _failed, _passed + _failed])
	print("========================================")
	if _failed > 0:
		get_tree().quit(1)
	else:
		get_tree().quit(0)


## === 测试调度 ===

func run_all_tests() -> void:
	test_filter_empty_accepts_all()
	test_filter_required_tags()
	test_filter_forbidden_tags()
	test_filter_size_limits()
	test_filter_serialization()
	test_itemdef_effective_size()
	test_itemdef_effective_size_rotated()
	test_itemdef_area()
	test_itemdef_no_rotate()
	test_placeditem_occupies_cell()
	test_placeditem_occupies_cell_rotated()
	test_grid_place_remove()
	test_grid_multicell_occupation()
	test_grid_overlap_reject()
	test_grid_full_overlap_reject()
	test_grid_boundary_reject()
	test_grid_boundary_edge()
	test_grid_rotation_place()
	test_grid_rotation_overflow()
	test_grid_find_space_empty()
	test_grid_find_space_full()
	test_grid_find_space_with_rotation()
	test_grid_move_within()
	test_grid_move_within_reject()
	test_grid_move_between()
	test_grid_move_between_reject()
	test_container_init_nested()
	test_container_nesting_depth()
	test_cycle_self_contain()
	test_cycle_grandchild()
	test_filter_accept()
	test_filter_accept_all()
	test_autosort_rearrange()
	test_autosort_overflow()
	test_batch_suppress_signals()
	test_serialization_roundtrip()
	test_serialization_nested_container()


## === 断言工具 ===

func t_ok(condition: bool, msg: String) -> void:
	if condition:
		_passed += 1
	else:
		_failed += 1
		push_error("[FAIL] %s: %s" % [_test_name, msg])


func t_eq(actual, expected, msg: String) -> void:
	if actual == expected:
		_passed += 1
	else:
		_failed += 1
		push_error("[FAIL] %s: %s (期望=%s, 实际=%s)" % [_test_name, msg, str(expected), str(actual)])


func t_ne(actual, not_expected, msg: String) -> void:
	if actual != not_expected:
		_passed += 1
	else:
		_failed += 1
		push_error("[FAIL] %s: %s" % [_test_name, msg])


func test(name: String) -> void:
	_test_name = name
	print("--- " + name)


## === 辅助函数 ===

func mk_item(id: String, w: int, h: int, tags: Array[String] = []) -> ItemDef:
	var it := ItemDef.new()
	it.item_id = id; it.item_name = id; it.width = w; it.height = h
	it.filter_tags.assign(tags)
	it.can_rotate = true
	return it


func mk_container(id: String, w: int, h: int, cw: int, ch: int, child_tags: Array[String] = [], own_tags: Array[String] = []) -> ItemDef:
	var it := mk_item(id, w, h, own_tags)
	it.is_container = true; it.container_width = cw; it.container_height = ch
	it.allowed_child_tags.assign(child_tags)
	return it


func mk_grid(w: int, h: int) -> GridInventory:
	return GridInventory.new(w, h)


## === ItemFilter 测试 ===

func test_filter_empty_accepts_all() -> void:
	test("ItemFilter - 空过滤接受一切")
	var f := ItemFilter.new()
	t_ok(f.accepts(mk_item("test", 1, 1)), "空过滤接受任意物品")


func test_filter_required_tags() -> void:
	test("ItemFilter - required_tags 匹配/拒绝")
	var f := ItemFilter.new()
	f.required_tags = ["material"]
	t_ok(f.accepts(mk_item("ore", 2, 1, ["material", "metal"])), "标签匹配应接受")
	t_ok(not f.accepts(mk_item("herb", 1, 1, ["plant"])), "标签不匹配应拒绝")


func test_filter_forbidden_tags() -> void:
	test("ItemFilter - forbidden_tags 拒绝")
	var f := ItemFilter.new()
	f.forbidden_tags = ["quest"]
	t_ok(not f.accepts(mk_item("key", 1, 1, ["quest"])), "禁止标签应拒绝")
	t_ok(f.accepts(mk_item("ore", 2, 1, ["material"])), "非禁止标签应接受")


func test_filter_size_limits() -> void:
	test("ItemFilter - 尺寸限制")
	var f := ItemFilter.new()
	f.max_item_width = 2; f.max_item_height = 3
	t_ok(f.accepts(mk_item("small", 2, 2)), "符合尺寸应接受")
	t_ok(not f.accepts(mk_item("wide", 3, 2)), "超宽应拒绝")
	t_ok(not f.accepts(mk_item("tall", 1, 4)), "超高应拒绝")


func test_filter_serialization() -> void:
	test("ItemFilter - to_dict/from_dict")
	var f := ItemFilter.new()
	f.required_tags = ["material"]; f.forbidden_tags = ["quest"]; f.max_item_width = 3
	var r := ItemFilter.from_dict(f.to_dict())
	t_eq(r.required_tags[0], "material", "required_tags")
	t_eq(r.max_item_width, 3, "max_item_width")


## === ItemDef 测试 ===

func test_itemdef_effective_size() -> void:
	test("ItemDef - get_effective_width/height 非旋转")
	var st := mk_item("staff", 1, 5)
	t_eq(st.get_effective_width(false), 1, "非旋转宽")
	t_eq(st.get_effective_height(false), 5, "非旋转高")


func test_itemdef_effective_size_rotated() -> void:
	test("ItemDef - get_effective_width/height 旋转后")
	var st := mk_item("staff", 1, 5)
	t_eq(st.get_effective_width(true), 5, "旋转后宽=5")
	t_eq(st.get_effective_height(true), 1, "旋转后高=1")


func test_itemdef_area() -> void:
	test("ItemDef - get_area")
	t_eq(mk_item("armor", 4, 3).get_area(), 12, "4x3=12")


func test_itemdef_no_rotate() -> void:
	test("ItemDef - can_rotate=false 时旋转无效")
	var relic := mk_item("relic", 3, 2)
	relic.can_rotate = false
	t_eq(relic.get_effective_width(true), 3, "宽度不变")
	t_eq(relic.get_effective_height(true), 2, "高度不变")


## === PlacedItem 测试 ===

func test_placeditem_occupies_cell() -> void:
	test("PlacedItem - occupies_cell 边界判断")
	var it := mk_item("bag", 3, 2)
	var pi := PlacedItem.new(it, 2, 3, false)
	t_ok(pi.occupies_cell(2, 3), "左上角")
	t_ok(pi.occupies_cell(4, 4), "右下角")
	t_ok(not pi.occupies_cell(1, 3), "x太小")
	t_ok(not pi.occupies_cell(5, 3), "x太大")
	t_ok(not pi.occupies_cell(2, 5), "y太大")


func test_placeditem_occupies_cell_rotated() -> void:
	test("PlacedItem - 旋转后 occupies_cell")
	var st := mk_item("staff", 1, 5)
	var pi := PlacedItem.new(st, 0, 0, true)
	t_eq(pi.get_width(), 5, "旋转后宽度")
	t_eq(pi.get_height(), 1, "旋转后高度")
	t_ok(pi.occupies_cell(4, 0), "旋转后最右")
	t_ok(not pi.occupies_cell(0, 1), "旋转后y=1不在范围")


## === GridInventory 核心测试 ===

func test_grid_place_remove() -> void:
	test("Grid - 基本放置/移除")
	var g := mk_grid(10, 6)
	var h := mk_item("herb", 1, 1)
	var pi := g.place(h, 0, 0, false)
	t_ne(pi, null, "放置成功")
	t_eq(g.placed_items.size(), 1, "placed_items数量")
	t_eq(g.get_cell(0, 0), pi, "格子(0,0)")
	t_ok(g.remove(pi), "移除成功")
	t_eq(g.placed_items.size(), 0, "移除后空")
	t_eq(g.get_cell(0, 0), null, "移除后格子空")


func test_grid_multicell_occupation() -> void:
	test("Grid - 多格物品占据所有单元格")
	var g := mk_grid(10, 6)
	var pi := g.place(mk_item("bag", 3, 2), 2, 1, false)
	for dy in 2:
		for dx in 3:
			t_eq(g.get_cell(2 + dx, 1 + dy), pi, "(%d,%d)" % [2 + dx, 1 + dy])
	t_eq(g.get_cell(5, 1), null, "外部(5,1)空")


func test_grid_overlap_reject() -> void:
	test("Grid - 重叠拒绝")
	var g := mk_grid(10, 6)
	g.place(mk_item("herb", 1, 1), 3, 2, false)
	t_eq(g.place(mk_item("bag", 3, 2), 2, 1, false), null, "重叠拒绝")
	t_eq(g.placed_items.size(), 1, "只有1个物品")


func test_grid_full_overlap_reject() -> void:
	test("Grid - 完全重叠拒绝")
	var g := mk_grid(10, 6)
	g.place(mk_item("a", 2, 2), 0, 0, false)
	t_eq(g.place(mk_item("b", 2, 2), 0, 0, false), null, "完全重叠拒绝")


func test_grid_boundary_reject() -> void:
	test("Grid - 越界拒绝")
	var g := mk_grid(10, 6)
	var st := mk_item("staff", 1, 5)
	t_eq(g.place(st, 9, 2, false), null, "x=9,h=5→y+h=7超下界")
	t_eq(g.place(st, -1, 0, false), null, "x=-1")
	t_eq(g.place(st, 0, -1, false), null, "y=-1")
	t_eq(g.place(st, 6, 0, true), null, "旋转后x=6,w=5→占6-10→10宽正好满")
	# 修正: x=6,w=5 → 6+5=11 > 10 应拒绝
	t_eq(g.place(st, 7, 0, true), null, "旋转后x=7,w=5→超右")


func test_grid_boundary_edge() -> void:
	test("Grid - 边界精确放置")
	var g := mk_grid(10, 6)
	t_ne(g.place(mk_item("item", 2, 2), 8, 4, false), null, "2x2@(8,4)成功")


func test_grid_rotation_place() -> void:
	test("Grid - 旋转放置")
	var g := mk_grid(10, 6)
	# 1x5 法杖旋转→5x1, 放在x=5 占据[5,6,7,8,9]
	var pi := g.place(mk_item("staff", 1, 5), 5, 0, true)
	t_ne(pi, null, "旋转放置成功")
	t_ok(pi.rotated, "标记已旋转")
	t_eq(pi.get_width(), 5, "宽=5")
	t_eq(g.get_cell(5, 0), pi, "最左")
	t_eq(g.get_cell(9, 0), pi, "最右")


func test_grid_rotation_overflow() -> void:
	test("Grid - 旋转后越界拒绝")
	var g := mk_grid(10, 6)
	var st := mk_item("staff", 1, 5)
	# x=6,旋转宽=5,占[6,7,8,9,10]→6+5=11超界
	t_eq(g.place(st, 6, 0, true), null, "旋转后x=6超界")


## === find_any_space 测试 ===

func test_grid_find_space_empty() -> void:
	test("Grid - find_any_space 空网格")
	var sp := mk_grid(10, 6).find_any_space(mk_item("herb", 1, 1))
	t_ok(not sp.is_empty(), "空网格找空间")
	t_eq(sp.x, 0, "首位置x=0")
	t_eq(sp.y, 0, "首位置y=0")


func test_grid_find_space_full() -> void:
	test("Grid - find_any_space 满格返回空")
	var g := mk_grid(2, 2)
	var f := mk_item("fill", 2, 2)
	f.can_rotate = false
	g.place(f, 0, 0, false)
	t_eq(g.find_any_space(mk_item("herb", 1, 1)), {}, "满格返回{}")


func test_grid_find_space_with_rotation() -> void:
	test("Grid - find_any_space 通过旋转找到位置")
	var g := mk_grid(10, 3)
	var blk := mk_item("block", 10, 1)
	blk.can_rotate = false
	g.place(blk, 0, 0, false)  # 占满第一行, 剩余10x2
	var sp := g.find_any_space(mk_item("staff", 1, 5))
	t_ok(not sp.is_empty(), "通过旋转找到空间")
	t_ok(sp.rotated, "推荐旋转")


## === 移动测试 ===

func test_grid_move_within() -> void:
	test("Grid - 同网格移动")
	var g := mk_grid(10, 6)
	var pi := g.place(mk_item("herb", 1, 1), 0, 0, false)
	t_ok(g.move_item_within(pi, 5, 3, false), "移动成功")
	t_eq(pi.pos_x, 5, "新x"); t_eq(pi.pos_y, 3, "新y")
	t_eq(g.get_cell(0, 0), null, "旧位空")
	t_eq(g.get_cell(5, 3), pi, "新位有物品")


func test_grid_move_within_reject() -> void:
	test("Grid - 移动到被占位置")
	var g := mk_grid(10, 6)
	var a := g.place(mk_item("a", 2, 2), 0, 0, false)
	g.place(mk_item("b", 1, 1), 5, 5, false)
	t_ok(not g.move_item_within(a, 5, 5, false), "拒绝")
	t_eq(a.pos_x, 0, "位置不变")


func test_grid_move_between() -> void:
	test("Grid - 跨网格移动")
	var ga := mk_grid(10, 6); var gb := mk_grid(10, 6)
	var pi := ga.place(mk_item("herb", 1, 1), 0, 0, false)
	t_ok(GridInventory.move_item_between(ga, gb, pi, 3, 2, false), "跨网格成功")
	t_eq(ga.placed_items.size(), 0, "源空")
	t_eq(gb.placed_items.size(), 1, "目标有")
	t_eq(gb.get_cell(3, 2), pi, "位置正确")


func test_grid_move_between_reject() -> void:
	test("Grid - 跨网格重叠拒绝")
	var ga := mk_grid(10, 6); var gb := mk_grid(10, 6)
	gb.place(mk_item("block", 3, 3), 2, 1, false)
	var pi := ga.place(mk_item("herb", 1, 1), 0, 0, false)
	t_ok(not GridInventory.move_item_between(ga, gb, pi, 3, 2, false), "拒绝重叠")
	t_eq(ga.placed_items.size(), 1, "物品未移动")


## === 容器嵌套测试 ===

func test_container_init_nested() -> void:
	test("Grid - 容器嵌套初始化")
	var g := mk_grid(10, 6)
	var cd := mk_container("mat_box", 3, 3, 10, 10, ["material"])
	var pi := g.place(cd, 0, 0, false)
	var n := g.init_nested_inventory(pi.item_def)
	t_ne(n, null, "嵌套创建成功")
	t_eq(n.grid_width, 10, "嵌套宽度"); t_eq(n.nesting_depth, 1, "深度=1")
	t_ok("material" in n.filter_tags, "过滤标签传递")


func test_container_nesting_depth() -> void:
	test("Grid - 嵌套深度计算")
	var g := mk_grid(10, 6)
	g.nesting_depth = 2; g.max_nesting_depth = 3
	var cd := mk_container("pouch", 2, 2, 5, 5)
	var pi := g.place(cd, 0, 0, false)
	var n := g.init_nested_inventory(pi.item_def)
	t_eq(n.nesting_depth, 3, "子容器深度=3")


## === 循环检测测试 ===

func test_cycle_self_contain() -> void:
	test("Grid - 容器不能放入自身")
	var g := mk_grid(10, 6)
	var pi := g.place(mk_container("box", 3, 3, 5, 5), 0, 0, false)
	pi.nested_inventory = g.init_nested_inventory(pi.item_def)
	t_ok(not GridInventory.move_item_between(g, pi.nested_inventory, pi, 0, 0, false), "拒绝自身")


func test_cycle_grandchild() -> void:
	test("Grid - 容器不能放入子容器的子容器")
	var g := mk_grid(10, 6)
	var box_a := g.place(mk_container("box_a", 3, 3, 5, 5), 0, 0, false)
	box_a.nested_inventory = g.init_nested_inventory(box_a.item_def)
	var box_b := box_a.nested_inventory.place(mk_container("box_b", 2, 2, 4, 4), 0, 0, false)
	box_b.nested_inventory = box_a.nested_inventory.init_nested_inventory(box_b.item_def)
	t_ok(not GridInventory.move_item_between(g, box_b.nested_inventory, box_a, 0, 0, false), "拒绝子套子")


## === 过滤测试 ===

func test_filter_accept() -> void:
	test("Grid - 标签过滤")
	var g := mk_grid(10, 6)
	g.filter_tags = ["material"]
	t_ne(g.place(mk_item("ore", 2, 1, ["material", "metal"]), 0, 0, false), null, "material标签接受")
	t_eq(g.place(mk_item("herb", 1, 1, ["plant"]), 3, 0, false), null, "plant标签拒绝")


func test_filter_accept_all() -> void:
	test("Grid - 空过滤接受一切")
	var g := mk_grid(10, 6)
	t_ne(g.place(mk_item("herb", 1, 1, ["plant"]), 0, 0, false), null, "空过滤接受")


## === auto_sort 测试 ===

func test_autosort_rearrange() -> void:
	test("Grid - auto_sort 整理")
	var g := mk_grid(10, 6)
	var a := g.place(mk_item("a", 1, 1), 0, 0, false)
	var b := g.place(mk_item("b", 2, 2), 1, 0, false)
	g.place(mk_item("c", 1, 1), 3, 0, false)
	g.place(mk_item("d", 1, 1), 9, 5, false)
	var old_ax := a.pos_x
	g.auto_sort()
	t_eq(g.placed_items.size(), 4, "整理后4个物品")
	t_eq(g.placed_items[0], b, "b(面积4)排第一")
	t_ok(a.pos_x != old_ax, "位置发生变化")


func test_autosort_overflow() -> void:
	test("Grid - auto_sort 溢出")
	var g := mk_grid(2, 2)
	var lg := mk_item("large", 2, 2)
	lg.can_rotate = false
	g.place(lg, 0, 0, false)
	var overflowed := []
	g.item_overflow.connect(func(it): overflowed.append(it))
	var ex := PlacedItem.new(mk_item("extra", 2, 2), 0, 0, false)
	ex.item_def.can_rotate = false
	g.placed_items.append(ex); g._write_item_to_grid(ex)
	g.auto_sort()
	t_eq(overflowed.size(), 1, "触发overflow")


## === batch 测试 ===

func test_batch_suppress_signals() -> void:
	test("Grid - batch 抑制信号")
	var g := mk_grid(10, 6)
	var cnt := [0]
	g.inventory_changed.connect(func(): cnt[0] += 1)
	g.begin_batch()
	g.place(mk_item("a", 1, 1), 0, 0, false)
	g.place(mk_item("b", 1, 1), 1, 0, false)
	g.place(mk_item("c", 1, 1), 2, 0, false)
	t_eq(cnt[0], 0, "batch中信号抑制")
	g.end_batch()
	t_eq(cnt[0], 1, "end_batch一次信号")


## === 序列化测试 ===

func test_serialization_roundtrip() -> void:
	test("Grid - to_dict/from_dict 往返")
	var g := mk_grid(10, 6)
	
	var herb := mk_item("herb", 1, 1, ["plant"]); var bag := mk_item("bag", 3, 2)
	g.place(herb, 0, 0, false); g.place(bag, 3, 1, false)
	var r := GridInventory.from_dict(g.to_dict(), {"herb": herb, "bag": bag})
	t_eq(r.grid_width, 10, "宽度恢复")
	t_eq(r.placed_items.size(), 2, "物品数")
	t_eq(r.get_cell(0, 0).item_def.item_id, "herb", "物品1位置")
	t_eq(r.get_cell(3, 1).item_def.item_id, "bag", "物品2位置")


func test_serialization_nested_container() -> void:
	test("Grid - 嵌套容器序列化")
	var g := mk_grid(10, 6)
	var bd := mk_container("mat_box", 3, 3, 6, 6, ["material"])
	var box := g.place(bd, 0, 0, false)
	box.nested_inventory = g.init_nested_inventory(box.item_def)
	var ore := mk_item("ore", 2, 1, ["material"])
	box.nested_inventory.place(ore, 0, 0, false)
	var r := GridInventory.from_dict(g.to_dict(), {"mat_box": bd, "ore": ore})
	var rb := r.placed_items[0]
	t_ne(rb.nested_inventory, null, "嵌套网格恢复")
	t_eq(rb.nested_inventory.placed_items.size(), 1, "嵌套内物品数")
	t_eq(rb.nested_inventory.get_cell(0, 0).item_def.item_id, "ore", "嵌套物品位置")
