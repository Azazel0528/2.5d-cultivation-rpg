class_name ItemDatabase
extends RefCounted

## 物品数据库 —— 从 JSON 加载所有 ItemDef，按 item_id 查询

var _items: Dictionary = {}


static func load_from(path: String) -> ItemDatabase:
	var db: ItemDatabase = ItemDatabase.new()
	var file: FileAccess = FileAccess.open(path, FileAccess.READ)
	if file == null:
		push_error("ItemDatabase: 无法打开 " + path)
		return db
	var raw: Variant = JSON.parse_string(file.get_as_text())
	file.close()
	if raw == null or typeof(raw) != TYPE_DICTIONARY:
		push_error("ItemDatabase: JSON 解析失败")
		return db
	var json: Dictionary = raw
	var items_data: Variant = json.get("items", {})
	if typeof(items_data) != TYPE_DICTIONARY:
		return db
	var items_dict: Dictionary = items_data
	for id: String in items_dict:
		var entry: Variant = items_dict[id]
		if typeof(entry) != TYPE_DICTIONARY:
			continue
		var data: Dictionary = entry
		var def: ItemDef = ItemDef.new()
		def.item_id = id
		def.item_name = str(data.get("name", id))
		def.description = str(data.get("description", ""))
		def.width = int(data.get("width", 1))
		def.height = int(data.get("height", 1))
		def.can_rotate = bool(data.get("can_rotate", true))
		var tags: Array = data.get("tags", [])
		for t in tags:
			def.filter_tags.append(str(t))
		def.max_stack = int(data.get("max_stack", 1))
		def.quality = int(data.get("quality", 0))
		if bool(data.get("is_container", false)):
			def.is_container = true
			def.container_width = int(data.get("container_width", 0))
			def.container_height = int(data.get("container_height", 0))
			var child_tags: Array = data.get("allowed_child_tags", [])
			for ct in child_tags:
				def.allowed_child_tags.append(str(ct))
		var icon_path: String = str(data.get("icon", ""))
		if icon_path != "":
			var res: Resource = load(icon_path)
			if res is Texture2D:
				def.icon = res
		db._items[id] = def
	return db


func get_item(id: String) -> ItemDef:
	return _items.get(id, null)


func get_all_ids() -> Array[String]:
	var ids: Array[String] = []
	ids.assign(_items.keys())
	return ids


func has_item(id: String) -> bool:
	return _items.has(id)
