extends Node
## InventoryManager — Autoload 单例，管理玩家背包和仓库两个主网格

var player_backpack: GridInventory
var stash: GridInventory


func _ready() -> void:
	player_backpack = GridInventory.new(10, 6)
	stash = GridInventory.new(10, 8)


func move_to_stash(item: PlacedItem, to_x: int, to_y: int, rotated: bool) -> bool:
	return GridInventory.move_item_between(player_backpack, stash, item, to_x, to_y, rotated)


func move_to_backpack(item: PlacedItem, to_x: int, to_y: int, rotated: bool) -> bool:
	return GridInventory.move_item_between(stash, player_backpack, item, to_x, to_y, rotated)
