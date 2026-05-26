class_name ItemDef
extends Resource

## 物品唯一 ID（存档引用用）
@export var item_id: String = ""
## 显示名称
@export var item_name: String = "未知物品"
## 描述文本
@export var description: String = ""
## 图标
@export var icon: Texture2D
## 旋转后的图标（可选，不设则复用 icon）
@export var icon_rotated: Texture2D

## 非旋转状态下的宽度（1-5）
@export var width: int = 1
## 非旋转状态下的高度（1-4）
@export var height: int = 1
## 是否可旋转 90°
@export var can_rotate: bool = true

## 物品自身标签（用于过滤匹配）
@export var filter_tags: Array[String] = []

## ——— 容器属性 ———
## 是否为容器（内部有独立网格）
@export var is_container: bool = false
## 容器内部网格宽度
@export var container_width: int = 0
## 容器内部网格高度
@export var container_height: int = 0
## 容器允许放入的物品标签（空 = 无限制）
@export var allowed_child_tags: Array[String] = []

## 最大堆叠数（1 = 不可堆叠）
@export var max_stack: int = 1
## 基础重量（保留字段，当前背包系统不计算重量）
@export var base_weight: float = 0.0
## 品质等级 0-4
@export var quality: int = 0

## 最大递归嵌套深度（从本容器开始计算）
@export var max_nesting_depth: int = 3


func get_effective_width(p_rotated: bool) -> int:
	if p_rotated and can_rotate:
		return height
	return width


func get_effective_height(p_rotated: bool) -> int:
	if p_rotated and can_rotate:
		return width
	return height


func get_area() -> int:
	return width * height


func to_dict() -> Dictionary:
	return {
		"item_id": item_id,
		"width": width,
		"height": height,
		"can_rotate": can_rotate,
		"filter_tags": filter_tags.duplicate(),
		"is_container": is_container,
		"container_width": container_width,
		"container_height": container_height,
		"allowed_child_tags": allowed_child_tags.duplicate(),
		"max_stack": max_stack,
		"quality": quality,
	}
