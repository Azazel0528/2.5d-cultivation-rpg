class_name PlacedItem
extends Resource

## 物品定义引用
@export var item_def: ItemDef
## 在父网格中的左上角 X 坐标
@export var pos_x: int = 0
## 在父网格中的左上角 Y 坐标
@export var pos_y: int = 0
## 是否已旋转 90°
@export var rotated: bool = false
## 实例唯一 ID（序列化/信号识别用）
@export var instance_uid: String = ""
## 容器物品的内部网格（非容器时为 null）
@export var nested_inventory: GridInventory = null
## 当前堆叠数量
@export var quantity: int = 1


func _init(p_def: ItemDef = null, px: int = 0, py: int = 0, p_rot: bool = false) -> void:
	item_def = p_def
	pos_x = px
	pos_y = py
	rotated = p_rot
	instance_uid = str(Time.get_unix_time_from_system()) + "_" + str(randi())


func get_width() -> int:
	return item_def.get_effective_width(rotated)


func get_height() -> int:
	return item_def.get_effective_height(rotated)


func occupies_cell(x: int, y: int) -> bool:
	return x >= pos_x and x < pos_x + get_width() and y >= pos_y and y < pos_y + get_height()


func to_dict() -> Dictionary:
	var d := {
		"item_id": item_def.item_id,
		"pos_x": pos_x,
		"pos_y": pos_y,
		"rotated": rotated,
		"instance_uid": instance_uid,
		"quantity": quantity,
	}
	if nested_inventory:
		d["nested_inventory"] = nested_inventory.to_dict()
	return d
