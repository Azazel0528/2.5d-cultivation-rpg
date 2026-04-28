extends Node
## 事件总线系统 - 全局事件通信
## 用于降低系统间耦合性

# ========== 玩家事件 ==========
signal player_moved(player_id: int, position: Vector3)
signal player_cast_spell(player_id: int, spell_data: Dictionary)
signal player_damaged(player_id: int, damage: float, source: Node)
signal player_died(player_id: int)
signal player_level_up(player_id: int, new_level: int)
signal player_realm_breakthrough(player_id: int, old_realm: int, new_realm: int)

# ========== 战斗事件 ==========
signal enemy_damaged(enemy_id: int, damage: float, source: Node)
signal enemy_died(enemy_id: int, loot: Array)
signal spell_cast(spell_id: String, caster: Node, target: Node)
signal projectile_hit(projectile: Node, target: Node)

# ========== 物品事件 ==========
signal item_picked_up(item_id: String, player_id: int, count: int)
signal item_dropped(item_id: String, position: Vector3, count: int)
signal item_used(item_id: String, player_id: int)
signal loot_spawned(loot_data: Dictionary, position: Vector3)

# ========== 基地事件 ==========
signal building_constructed(building_id: String, position: Vector3)
signal building_upgraded(building_id: String, new_level: int)
signal building_demolished(building_id: String)
signal resource_changed(resource_type: String, amount: int, change_type: String)

# ========== 生产事件 ==========
signal pill_created(pill_id: String, quality: int)
signal recipe_discovered(recipe_id: String)
signal fish_caught(fish_id: String, size: float, quality: int)
signal crop_harvested(crop_id: String, count: int, quality: int)

# ========== 任务事件 ==========
signal quest_accepted(quest_id: String, player_id: int)
signal quest_completed(quest_id: String, player_id: int)
signal quest_failed(quest_id: String, player_id: int)
signal quest_objective_updated(quest_id: String, objective_index: int, current: int, required: int)

# ========== 世界事件 ==========
signal dungeon_entered(dungeon_id: String, player_id: int)
signal dungeon_exited(dungeon_id: String, success: bool)
signal immortal_collected(immortal_id: String)
signal scene_changed(old_scene: String, new_scene: String)

# ========== 系统事件 ==========
signal game_saved
signal game_loaded
signal game_paused
signal game_resumed
signal settings_changed(setting_name: String, value: Variant)

# ========== 便捷发射函数 ==========

func emit_player_event(event_name: String, data: Dictionary) -> void:
	"""发射玩家相关事件"""
	match event_name:
		"moved":
			player_moved.emit(data.get("player_id", 1), data.get("position", Vector3.ZERO))
		"cast_spell":
			player_cast_spell.emit(data.get("player_id", 1), data.get("spell_data", {}))
		"damaged":
			player_damaged.emit(data.get("player_id", 1), data.get("damage", 0.0), data.get("source", null))
		"died":
			player_died.emit(data.get("player_id", 1))
		"level_up":
			player_level_up.emit(data.get("player_id", 1), data.get("new_level", 1))
		"realm_breakthrough":
			player_realm_breakthrough.emit(
				data.get("player_id", 1),
				data.get("old_realm", 0),
				data.get("new_realm", 1)
			)

func emit_combat_event(event_name: String, data: Dictionary) -> void:
	"""发射战斗相关事件"""
	match event_name:
		"enemy_damaged":
			enemy_damaged.emit(data.get("enemy_id", 0), data.get("damage", 0.0), data.get("source", null))
		"enemy_died":
			enemy_died.emit(data.get("enemy_id", 0), data.get("loot", []))
		"spell_cast":
			spell_cast.emit(
				data.get("spell_id", ""),
				data.get("caster", null),
				data.get("target", null)
			)

func emit_item_event(event_name: String, data: Dictionary) -> void:
	"""发射物品相关事件"""
	match event_name:
		"picked_up":
			item_picked_up.emit(data.get("item_id", ""), data.get("player_id", 1), data.get("count", 1))
		"dropped":
			item_dropped.emit(data.get("item_id", ""), data.get("position", Vector3.ZERO), data.get("count", 1))
		"used":
			item_used.emit(data.get("item_id", ""), data.get("player_id", 1))

func emit_building_event(event_name: String, data: Dictionary) -> void:
	"""发射建筑相关事件"""
	match event_name:
		"constructed":
			building_constructed.emit(data.get("building_id", ""), data.get("position", Vector3.ZERO))
		"upgraded":
			building_upgraded.emit(data.get("building_id", ""), data.get("new_level", 1))
		"demolished":
			building_demolished.emit(data.get("building_id", ""))
		"resource_changed":
			resource_changed.emit(
				data.get("resource_type", ""),
				data.get("amount", 0),
				data.get("change_type", "add")
			)

func emit_quest_event(event_name: String, data: Dictionary) -> void:
	"""发射任务相关事件"""
	match event_name:
		"accepted":
			quest_accepted.emit(data.get("quest_id", ""), data.get("player_id", 1))
		"completed":
			quest_completed.emit(data.get("quest_id", ""), data.get("player_id", 1))
		"failed":
			quest_failed.emit(data.get("quest_id", ""), data.get("player_id", 1))
		"objective_updated":
			quest_objective_updated.emit(
				data.get("quest_id", ""),
				data.get("objective_index", 0),
				data.get("current", 0),
				data.get("required", 0)
			)

func emit_world_event(event_name: String, data: Dictionary) -> void:
	"""发射世界相关事件"""
	match event_name:
		"dungeon_entered":
			dungeon_entered.emit(data.get("dungeon_id", ""), data.get("player_id", 1))
		"dungeon_exited":
			dungeon_exited.emit(data.get("dungeon_id", ""), data.get("success", true))
		"immortal_collected":
			immortal_collected.emit(data.get("immortal_id", ""))
		"scene_changed":
			scene_changed.emit(data.get("old_scene", ""), data.get("new_scene", ""))

func emit_system_event(event_name: String, data: Dictionary) -> void:
	"""发射系统相关事件"""
	match event_name:
		"game_saved":
			game_saved.emit()
		"game_loaded":
			game_loaded.emit()
		"game_paused":
			game_paused.emit()
		"game_resumed":
			game_resumed.emit()
		"settings_changed":
			settings_changed.emit(data.get("setting_name", ""), data.get("value", null))
