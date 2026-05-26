class_name ItemFilter
extends Resource

## 物品必须包含的标签（AND逻辑，空=不限制）
@export var required_tags: Array[String] = []
## 物品禁止包含的标签
@export var forbidden_tags: Array[String] = []
## 最大物品宽度（-1 = 不限制）
@export var max_item_width: int = -1
## 最大物品高度（-1 = 不限制）
@export var max_item_height: int = -1


func accepts(item_def: ItemDef) -> bool:
	for tag in required_tags:
		if tag not in item_def.filter_tags:
			return false
	for tag in forbidden_tags:
		if tag in item_def.filter_tags:
			return false
	if max_item_width > 0 and item_def.width > max_item_width:
		return false
	if max_item_height > 0 and item_def.height > max_item_height:
		return false
	return true


func to_dict() -> Dictionary:
	return {
		"required_tags": required_tags.duplicate(),
		"forbidden_tags": forbidden_tags.duplicate(),
		"max_item_width": max_item_width,
		"max_item_height": max_item_height,
	}


static func from_dict(d: Dictionary) -> ItemFilter:
	var f := ItemFilter.new()
	f.required_tags.assign(d.get("required_tags", []))
	f.forbidden_tags.assign(d.get("forbidden_tags", []))
	f.max_item_width = d.get("max_item_width", -1)
	f.max_item_height = d.get("max_item_height", -1)
	return f
