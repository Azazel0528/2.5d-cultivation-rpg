# 技术规范文档 v1.0

**用途**: 游戏开发的核心技术标准  
**范围**: 系统架构、核心接口、数据结构  
**更新**: 系统完成后更新此文档

---

## 目录

1. [系统架构](#1-系统架构)
2. [事件总线](#2-事件总线)
3. [玩家系统](#3-玩家系统)
4. [战斗系统](#4-战斗系统)
5. [世界系统](#5-世界系统)
6. [生产系统](#6-生产系统)
7. [基地系统](#7-基地系统)
8. [AI 系统](#8-ai 系统)
9. [任务系统](#9-任务系统)
10. [数据结构](#10-数据结构)
11. [开发规范](#11-开发规范)

---

## 1. 系统架构

### 1.1 架构图

```
游戏主框架
├── 事件总线 (核心通信)
├── 玩家系统
├── 战斗系统
├── 世界系统
├── 生产系统
├── 基地系统
└── 支撑系统 (AI、任务、UI、存档、网络)
```

### 1.2 依赖关系

- **玩家系统**: 无依赖
- **战斗系统**: 玩家系统、事件总线
- **世界系统**: 玩家系统、战斗系统、事件总线
- **生产系统**: 玩家系统、世界系统、事件总线
- **基地系统**: 玩家系统、生产系统、事件总线
- **AI 系统**: 世界系统、战斗系统、事件总线
- **任务系统**: 所有系统 (通过事件总线)
- **UI 系统**: 所有系统 (通过事件总线)

---

## 2. 事件总线

**文件**: `scripts/utils/event_bus.gd`

### 2.1 接口

```gdscript
class_name EventBus extends Node

signal event_emitted(event_name: String, data: Dictionary)

func emit(event_name: String, data: Dictionary = {}) -> void
func connect(event_name: String, callable: Callable) -> void
func disconnect(event_name: String, callable: Callable) -> void
```

### 2.2 标准事件列表

| 事件名 | 数据格式 | 触发时机 |
|--------|----------|----------|
| `player_damaged` | `{amount: float, source: Node}` | 玩家受到伤害 |
| `player_healed` | `{amount: float}` | 玩家恢复生命 |
| `spell_cast` | `{spell_id: String, caster: Node}` | 法术释放 |
| `enemy_killed` | `{enemy_id: String, killer: Node}` | 敌人死亡 |
| `loot_picked` | `{item: ItemData, player: Node}` | 拾取物品 |
| `realm_breakthrough` | `{old_realm: int, new_realm: int}` | 境界突破 |
| `quest_completed` | `{quest_id: String}` | 任务完成 |
| `building_constructed` | `{building_id: String}` | 建筑建造 |

---

## 3. 玩家系统

**文件**: `scripts/characters/player_controller.gd`

### 3.1 数据结构

```gdscript
class PlayerData extends Resource:
    var health: float
    var mana: float
    var stamina: float
    var spiritual_power: float
    var comprehension: float
    var realm: int
    var inventory: Array[ItemData]
```

### 3.2 标准接口

```gdscript
func take_damage(amount: float, source: Node) -> void
func heal(amount: float) -> void
func cast_spell(spell_index: int) -> void
func pick_up_item(item: ItemData) -> bool
func use_item(item_id: String) -> void
```

---

## 4. 战斗系统

### 4.1 法术配置

**文件**: `scripts/spells/spell_config.gd`

```gdscript
class_name SpellConfig extends Resource

var spell_id: String
var spell_name: String
var core: SpellCoreData
var modifiers: Array[ModifierRuneData]
var trigger: TriggerData
var max_casts: int
var current_casts: int

func get_mana_cost() -> float
func get_damage() -> float
func get_element() -> WuXingSystem.Element
func can_cast() -> bool
func consume_cast() -> void
```

### 4.2 五行系统

**文件**: `scripts/spells/wu_xing_system.gd`

```gdscript
enum Element { GOLD, WOOD, WATER, FIRE, EARTH }

static func get_damage_multiplier(attack: Element, defense: Element) -> float
# 返回：1.5(克制), 0.7(被克), 1.2(相生), 1.0(无关系)
```

### 4.3 伤害计算

**文件**: `scripts/combat/damage_calculator.gd`

```gdscript
static func calculate_damage(
    attacker: Node,
    defender: Node,
    base_damage: float,
    element: WuXingSystem.Element
) -> float:
    var wu_xing_multiplier = WuXingSystem.get_damage_multiplier(element, defender.get_element())
    var crit_multiplier = 1.0 + (attacker.crit_rate if randf() < attacker.crit_rate else 0.0)
    var final_damage = (base_damage * wu_xing_multiplier * crit_multiplier) - defender.defense
    return max(1.0, final_damage)
```

---

## 5. 世界系统

### 5.1 秘境管理

**文件**: `scripts/world/dungeon_manager.gd`

```gdscript
signal dungeon_entered(dungeon_id: String)
signal dungeon_exited(success: bool)
signal loot_spawned(loot_data: ItemData, position: Vector2)

func enter_dungeon(dungeon_id: String, players: Array[PlayerController]) -> void
func exit_dungeon(success: bool) -> void
func spawn_loot(loot_table: Array[ItemData], position: Vector2) -> void
```

### 5.2 永生物系统

**文件**: `scripts/world/immortal_system.gd`

```gdscript
signal immortal_collected(immortal_id: String)

const IMMORTALS = [
    "cat", "tree", "factory", "qi_xing", 
    "nuclear", "mu_xing", "library", "player"
]

func collect_immortal(immortal_id: String, player: PlayerController) -> void
func get_collected_count() -> int
func can_start_final_ritual() -> bool:  # 需要收集≥7 个
    return get_collected_count() >= 7
```

---

## 6. 生产系统

### 6.1 炼丹系统

**文件**: `scripts/production/alchemy_system.gd`

```gdscript
signal pill_created(pill_data: ItemData, quality: int)
signal recipe_discovered(recipe_id: String)

func add_ingredient(ingredient: ItemData) -> bool
func start_refining(manual_mode: bool = true) -> void
func save_recipe(recipe_id: String) -> void
func load_recipe(recipe_id: String) -> Array[ItemData]
```

### 6.2 种植系统

**文件**: `scripts/production/farming_system.gd`

```gdscript
signal crop_harvested(crop_data: ItemData)

func plant_seed(field_id: String, seed: ItemData) -> bool
func irrigate(field_id: String) -> void
func harvest(field_id: String) -> ItemData
```

### 6.3 钓鱼系统

**文件**: `scripts/production/fishing_system.gd`

```gdscript
signal fish_caught(fish_data: ItemData, size: float)

enum Mode { SIMPLE, PROFESSIONAL }

func set_mode(mode: Mode) -> void
func cast_line(position: Vector2, bait: ItemData) -> void
func reel_in() -> ItemData
```

---

## 7. 基地系统

**文件**: `scripts/base/building_manager.gd`

```gdscript
signal building_constructed(building_id: String)
signal building_upgraded(building_id: String)
signal resource_changed(resource_type: String, amount: int)

func construct_building(building_id: String, position: Vector2) -> bool
func upgrade_building(building_id: String) -> bool
func add_resource(resource_type: String, amount: int) -> void
func consume_resource(resource_type: String, amount: int) -> bool
```

---

## 8. AI 系统

**文件**: `scripts/ai/enemy_ai.gd`

```gdscript
enum State { PATROL, CHASE, ATTACK, IDLE }

var behavior_tree: AINode

func set_target(target: Node2D) -> void
func clear_target() -> void
func take_damage(amount: float) -> void
func die() -> void
```

---

## 9. 任务系统

**文件**: `scripts/quest/quest_manager.gd`

```gdscript
signal quest_accepted(quest_id: String)
signal quest_completed(quest_id: String)

func accept_quest(quest_id: String) -> bool
func complete_quest(quest_id: String) -> void
func get_quest_progress(quest_id: String) -> Dictionary
```

---

## 10. 数据结构

### 10.1 物品数据

**文件**: `scripts/items/item_data.gd`

```gdscript
class_name ItemData extends Resource

var id: String
var name: String
var type: String  # "weapon", "armor", "material", "pill", "fish", "seed"
var rarity: int   # 1-5: 凡品→仙品
var stack_size: int
var max_stack: int
var value: float
var attributes: Dictionary  # {"attack": 10, "defense": 5}
var effects: Array[EffectData]
```

### 10.2 效果数据

```gdscript
class_name EffectData extends Resource

var effect_id: String
var effect_type: String  # "buff", "debuff", "heal", "damage"
var duration: float  # 0=永久
var value: float
var tick_rate: float  # 0=一次性
```

---

## 11. 开发规范

### 11.1 目录结构

```
scripts/
├── autoload/       # Global.gd, EventBus.gd
├── characters/     # player_controller.gd
├── spells/         # spell_config.gd, wu_xing_system.gd
├── world/          # dungeon_manager.gd, immortal_system.gd
├── production/     # alchemy_system.gd, farming_system.gd
├── base/           # building_manager.gd
├── ai/             # enemy_ai.gd
├── quest/          # quest_manager.gd
├── ui/             # *.gd
└── utils/          # object_pool.gd, helpers.gd
```

### 11.2 命名约定

- **类名**: PascalCase (`PlayerController`)
- **变量名**: snake_case (`health`, `mana_cost`)
- **函数名**: snake_case (`take_damage`, `cast_spell`)
- **枚举**: 大写 (`Element.GOLD`)
- **常量**: 全大写 (`GENERATING_CYCLE`)
- **信号**: snake_case (`player_damaged`)

### 11.3 技术决策

| 决策 | 选择 | 理由 |
|------|------|------|
| 通信 | 事件总线 | 降低耦合，便于联机 |
| 存储 | JSON+ConfigFile | 易读，Godot 支持 |
| 网络 | P2P | 无服务器成本 |

### 11.4 快速参考

```gdscript
# 发送事件
EventBus.emit("player_damaged", {amount = 10, source = enemy})

# 监听事件
EventBus.connect("player_damaged", self, "_on_player_damaged")

# 创建物品
var item = ItemData.new()
item.id = "sword_001"

# 加载场景
ResourceLoader.load_threaded_request("res://scenes/dungeon.tscn")
```

---

**版本**: v1.0 | **更新**: 2026-04-27
