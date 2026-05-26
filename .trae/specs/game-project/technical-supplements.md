# 技术补充文档 v2.0

**版本**: v2.0  
**更新日期**: 2026-05-27

---

## 1. 输入映射

```gdscript
# project.godot [input]
element_1 = { "events": [key 1] }      # 金
element_2 = { "events": [key 2] }      # 木
element_3 = { "events": [key 3] }      # 水
element_4 = { "events": [key 4] }      # 火
element_5 = { "events": [key 5] }      # 土

cast_spell = { "events": [key Q] }     # 执行施法
weapon_attack = { "events": [mouse_left] }  # 法器攻击
refine_ore = { "events": [key R] }     # 精炼魔矿石补魔

move_up    = { "events": [key W] }
move_down  = { "events": [key S] }
move_left  = { "events": [key A] }
move_right = { "events": [key D] }
dodge      = { "events": [key Space] }

interact     = { "events": [key F] }
pickup       = { "events": [key E] }

open_inventory  = { "events": [key I] }
open_spell_book = { "events": [key Tab] }
open_weapon_config = { "events": [key C] }
open_building   = { "events": [key B] }
open_map        = { "events": [key M] }
```

---

## 2. 物理层配置

```
2d_physics:
  layer_1 = "player"
  layer_2 = "enemies"
  layer_3 = "spells"
  layer_4 = "terrain"
  layer_5 = "loot"
  layer_6 = "triggers"
  layer_7 = "buildings"

碰撞规则:
  player    ↔ terrain, enemies, loot, triggers
  enemies   ↔ player, terrain, spells
  spells    ↔ terrain, enemies
  loot      ↔ player (Area2D signal)
```

---

## 3. Autoload 骨架

### GameState

```gdscript
# autoload/game_state.gd
extends Node

var player: PlayerState
var base: BaseState
var quests: QuestState
var world: WorldState

func get_entity(id: int) -> EntityState
func apply_damage(target_id: int, amount: float, source_id: int) -> void
func add_resource(type: String, amount: int) -> void
func consume_resource(type: String, amount: int) -> bool
```

### SignalBus

```gdscript
# autoload/signal_bus.gd
extends Node

signal spell_cast(elements: Array, spell_id: String)
signal health_changed(entity_id: int, new_hp: int, max_hp: int)
signal skill_slot_changed(current: int, max: int)
signal element_input_changed(elements: Array)
signal item_picked_up(item_id: String, count: int)
signal enemy_killed(enemy_id: String, killer_id: int)
signal lock_layer_unlocked(layer_id: String)
signal building_constructed(building_id: String, grid_pos: Vector2i)
signal resource_changed(resource_type: String, amount: int)
signal dungeon_entered(dungeon_id: String)
signal dungeon_exited(success: bool)
```

### CommandExecutor

```gdscript
# autoload/command_executor.gd
extends Node
var rpc_mode: bool = false  # v1.0

func execute(cmd: GameCommand) -> bool:
    if rpc_mode:
        return _execute_rpc(cmd)
    return cmd.execute()
```

---

## 4. 目录结构

```
project/
├── autoload/
│   ├── game_state.gd
│   ├── signal_bus.gd
│   ├── command_executor.gd
│   └── resource_db.gd
│
├── scripts/
│   ├── commands/
│   │   ├── spell_command.gd
│   │   ├── move_command.gd
│   │   ├── build_command.gd
│   │   └── pickup_command.gd
│   │
│   └── systems/
│       ├── spell/
│       │   ├── logic/    (spell_resolver.gd, spell_db.gd)
│       │   ├── view/     (projectile.gd, spell_effects.gd)
│       │   └── data/     (spell_data.gd Resource)
│       ├── weapon/
│       │   ├── logic/    (weapon_manager.gd)
│       │   ├── view/     (weapon_effects.gd)
│       │   └── data/     (weapon_data.gd Resource)
│       ├── combat/
│       │   ├── logic/    (damage_calculator.gd, element_system.gd)
│       │   └── view/
│       ├── alchemy/
│       │   ├── logic/    (alchemy_system.gd, route_generator.gd)
│       │   └── view/     (alchemy_map.gd)
│       ├── base/
│       │   ├── logic/    (building_manager.gd, grid_system.gd)
│       │   └── view/
│       ├── ai/
│       │   └── logic/    (enemy_brain.gd, state_machine.gd)
│       ├── world/
│       │   └── logic/    (dungeon_manager.gd, legacy_pack.gd)
│       ├── quest/
│       │   └── logic/    (quest_manager.gd)
│       ├── fishing/
│       │   └── logic/    (fishing_system.gd)
│       ├── farming/
│       │   └── logic/    (farming_system.gd)
│       └── inventory/
│           ├── logic/    (inventory_manager.gd)
│           └── view/     (grid_panel.gd)
│
├── resources/
│   ├── spells/
│   │   ├── basic/        (1.tres 2.tres 3.tres 4.tres 5.tres)
│   │   ├── double_aa/
│   │   ├── double_ab/
│   │   ├── triple_aaa/
│   │   ├── triple_abc/
│   │   └── triple_aab/
│   ├── weapons/          (pure_fire.tres, frost.tres, ...)
│   ├── items/            (materials.tres, pills.tres, fish.tres)
│   ├── enemies/          (zombie.tres, elemental.tres, ...)
│   └── buildings/        (workbench.tres, alchemy_station.tres, ...)
│
├── scenes/
│   ├── systems/
│   │   ├── spell/        (spell 相关场景)
│   │   ├── alchemy/      (alchemy 相关场景)
│   │   ├── base/         (base 相关场景)
│   │   └── inventory/    (inventory 相关场景)
│   ├── shared/           (跨系统复用)
│   └── ui/               (HUD, 菜单, 技能图鉴, 法器配置)
│
└── assets/
    ├── sprites/
    ├── audio/
    │   ├── sfx/
    │   └── music/
    └── fonts/
```

---

## 5. 核心数据结构

### PlayerState

```gdscript
class_name PlayerState extends Resource:
    var id: int
    var health: float
    var max_health: float
    var skill_slots: int
    var max_skill_slots: int
    var lock_layer: int           # 魔锁解除层 (1-6)
    var realm: int                # 施法等阶 (1-6)
    var experience: float
    var equipped_weapon: String   # 法器 ID
    var weapon_mods: Array[String]  # 修饰刻印 ID 列表
    var inventory: Array          # SlotData 数组
    var position: Vector2
```

### SpellData

```gdscript
class_name SpellData extends Resource:
    @export var spell_id: String
    @export var spell_name: String
    @export var elements: Array[int]
    @export var slot_cost: int
    @export var spell_type: String    # summon, projectile, aoe, channel, trap
    @export var base_damage: float
    @export var element_type: int
    @export var effects: Array[Dictionary]
    @export var description: String
    @export var lore: String
```

### ItemData

```gdscript
class_name ItemData extends Resource:
    @export var id: String          # "item_ling_shi"
    @export var name: String
    @export var type: String        # weapon, material, pill, fish, seed, engraving
    @export var rarity: int         # 1-5
    @export var stack_size: int
    @export var max_stack: int
    @export var grid_width: int = 1
    @export var grid_height: int = 1
    @export var attributes: Dictionary
    @export var description: String
```

### SaveData

```gdscript
class_name SaveData extends Resource:
    var version: int = 1
    var player: PlayerState
    var base: BaseState
    var quests: QuestState
    var world: WorldState
    var play_time: float
    var timestamp: String
```

---

## 6. 场景管理

```gdscript
# autoload/scene_manager.gd (可选)
const SCENES = {
    "main_menu": "res://scenes/ui/main_menu.tscn",
    "base": "res://scenes/systems/base/base.tscn",
    "dungeon_01": "res://scenes/levels/dungeon_01.tscn",
}
```

场景切换走 GameState 更新 world.current_scene，不直接调 get_tree().change_scene_to_file。

---

## 7. 命名 ID 规范

```
法术:  spell_1_1_1_selina
法器:  weapon_pure_fire, weapon_frost
物品:  item_ling_shi, item_herb_fire
敌人:  enemy_zombie, enemy_elemental_fire
建筑:  building_workbench, building_alchemy_station
任务:  quest_prologue_save_cat
```

种类前缀 + 下划线 + 具体名称，便于 ResourceDB 索引。
