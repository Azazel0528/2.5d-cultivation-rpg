extends Control

var _database: ItemDatabase
var _backpack_panel: GridPanel
var _stash_panel: GridPanel


func _ready() -> void:
	_database = ItemDatabase.load_from("res://resources/items/items.json")
	_populate_backpack()
	_populate_stash()
	_setup_ui()
	_setup_input()


func _populate_backpack() -> void:
	var bp := InventoryManager.player_backpack
	bp.add_item(_db("bandage"), 0, 0, false, 10)
	bp.add_item(_db("painkiller"), 1, 0, false, 3)
	bp.add_item(_db("ak47"), 2, 0, false, 1)
	bp.add_item(_db("military_bag"), 0, 2, false, 1)
	bp.add_item(_db("bullet_762"), 6, 0, false, 30)
	bp.add_item(_db("water_bottle"), 4, 2, false, 3)
	# 在军用背包里放点东西
	_fill_military_bag()
	bp.add_item(_db("canned_food"), 5, 2, false, 7)
	bp.add_item(_db("medkit"), 7, 2, false, 1)
	bp.add_item(_db("staff"), 8, 0, false, 1)
	bp.add_item(_db("heavy_armor"), 0, 4, false, 1)
	bp.add_item(_db("formation_plate"), 7, 4, false, 1)


func _populate_stash() -> void:
	var st := InventoryManager.stash
	st.add_item(_db("spirit_stone"), 0, 0, false, 500)
	st.add_item(_db("lingzhi"), 2, 0, false, 8)
	st.add_item(_db("bandage"), 4, 0, false, 5)
	st.add_item(_db("canned_food"), 6, 0, false, 4)

	st.add_item(_db("ammo_box"), 0, 3, false, 1)
	_fill_ammo_box()

func _setup_ui() -> void:
	# 标题
	var title := Label.new()
	title.text = "背包 & 仓库 — InventoryManager 管理 | 拖拽 | R 旋转"
	title.position = Vector2(24, 12)
	title.add_theme_font_size_override("font_size", 16)
	add_child(title)

	# 背包面板（左）
	var bp := InventoryManager.player_backpack
	_backpack_panel = _make_panel(bp, "背包 (10×6)")
	_backpack_panel.position = Vector2(24, 60)
	_backpack_panel.item_double_pressed.connect(_on_backpack_double)
	add_child(_backpack_panel)

	# 仓库面板（右）
	var st := InventoryManager.stash
	_stash_panel = _make_panel(st, "仓库 (10×8)")
	_stash_panel.position = Vector2(540, 60)
	_stash_panel.item_double_pressed.connect(_on_stash_double)
	add_child(_stash_panel)

	# 操作按钮
	var add_stone_btn := _make_button("仓库 +100 灵石", Vector2(24, 540), _add_stones)
	add_child(add_stone_btn)

	var add_bandage_btn := _make_button("背包 +5 绷带", Vector2(170, 540), _add_bandages)
	add_child(add_bandage_btn)

	var to_stash_btn := _make_button("灵石 → 仓库", Vector2(316, 540), _move_stones_to_stash)
	add_child(to_stash_btn)


func _make_panel(grid: GridInventory, label: String) -> GridPanel:
	var p := GridPanel.new()
	p.grid_inventory = grid
	p.cell_size = 48
	p.size = Vector2(grid.grid_width * 48 + 4, grid.grid_height * 48 + 4)

	# 标签
	var lbl := Label.new()
	lbl.text = label
	lbl.position = Vector2(0, -22)
	lbl.add_theme_font_size_override("font_size", 14)
	p.add_child(lbl)

	return p


func _make_button(text: String, pos: Vector2, callback: Callable) -> Button:
	var btn := Button.new()
	btn.text = text
	btn.position = pos
	btn.size = Vector2(140, 32)
	btn.pressed.connect(callback)
	return btn


func _db(id: String) -> ItemDef:
	return _database.get_item(id)


func _add_stones() -> void:
	var n := InventoryManager.stash.add_item(_db("spirit_stone"), 0, 0, false, 100)
	print("仓库灵石 +%d" % n)

func _add_bandages() -> void:
	var n := InventoryManager.player_backpack.add_item(_db("bandage"), 0, 0, false, 5)
	print("背包绷带 +%d" % n)

func _move_stones_to_stash() -> void:
	var bp := InventoryManager.player_backpack
	var st := InventoryManager.stash
	# 在背包中找灵石
	for item in bp.placed_items:
		if item.item_def.item_id == "spirit_stone":
			var space := st.find_any_space(item.item_def)
			if not space.is_empty():
				if InventoryManager.move_to_stash(item, space.x, space.y, space.rotated):
					print("灵石: 背包 → 仓库")
				return
	print("仓库没空位")


func _on_backpack_double(item: PlacedItem) -> void:
	if item and item.item_def.is_container:
		_open_container(item, _backpack_panel)

func _on_stash_double(item: PlacedItem) -> void:
	if item and item.item_def.is_container:
		_open_container(item, _stash_panel)


func _open_container(item: PlacedItem, anchor: Control) -> void:
	var w := ContainerWindow.open(item, anchor)
	if w:
		print("打开容器: %s" % item.item_def.item_name)


func _fill_military_bag() -> void:
	var bp := InventoryManager.player_backpack
	for bag_item in bp.placed_items:
		if bag_item.item_def.item_id == "military_bag" and bag_item.nested_inventory:
			var bag := bag_item.nested_inventory
			bag.add_item(_db("bandage"), 0, 0, false, 4)
			bag.add_item(_db("painkiller"), 1, 0, false, 2)
			bag.add_item(_db("spirit_stone"), 0, 1, false, 50)
			bag.add_item(_db("lingzhi"), 2, 0, false, 5)
			return


func _setup_input() -> void:
	if not InputMap.has_action("ui_cancel"):
		var ev := InputEventKey.new()
		ev.keycode = KEY_ESCAPE
		InputMap.add_action("ui_cancel")
		InputMap.action_add_event("ui_cancel", ev)


func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE:
		get_tree().quit()

func _fill_ammo_box() -> void:
	var st := InventoryManager.stash
	for box_item in st.placed_items:
		if box_item.item_def.item_id == "ammo_box" and box_item.nested_inventory:
			var box := box_item.nested_inventory
			box.add_item(_db("bullet_762"), 0, 0, false, 45)
			box.add_item(_db("shotgun_shell"), 1, 0, false, 12)
			return
