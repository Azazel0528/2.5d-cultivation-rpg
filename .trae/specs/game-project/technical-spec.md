# 技术规范文档 v2.0

**版本**: v2.0  
**更新日期**: 2026-05-27  
**基于**: 游戏策划文档.md v2.0 + Command-GameState 架构规则

---

## 目录

1. [系统架构](#1-系统架构)
2. [数据流与通信](#2-数据流与通信)
3. [玩家系统](#3-玩家系统)
4. [法术系统](#4-法术系统)
5. [法器系统](#5-法器系统)
6. [战斗系统](#6-战斗系统)
7. [世界系统](#7-世界系统)
8. [生产系统](#8-生产系统)
9. [基地系统](#9-基地系统)
10. [AI 系统](#10-ai-系统)
11. [任务系统](#11-任务系统)
12. [数据结构](#12-数据结构)
13. [开发规范](#13-开发规范)

---

## 1. 系统架构

### 1.1 三层数据流（铁律）

```
输入层 → 逻辑层 → 表现层
(按键/点击) → (Command → GameState) → (UI刷新/特效/音效)
```

- **输入层**：读取按键/鼠标，构建 Command 对象，交给 CommandExecutor
- **逻辑层**：Command 执行业务逻辑，修改 GameState 数据，emit SignalBus 信号
- **表现层**：监听 SignalBus 信号，更新 UI/特效/音效，绝不直接改 GameState

### 1.2 Autoload 单例

```
GameState    — 所有可变游戏状态，存档的唯一数据源
SignalBus    — 全局信号总线，逻辑层对外唯一通信出口
CommandExecutor — 接收 Command，执行逻辑，可选切换 RPC（联机预留）
ResourceDB   — 预加载的 Resource 索引，按 ID 快速查找
```

### 1.3 架构图

```
玩家输入
    │
    ▼
CommandExecutor ──(联机时切换为 RPC)──► 远端
    │
    ▼
GameState (唯一真相源)
    │
    ├──► SignalBus.emit("health_changed", ...)
    │         │
    │         ▼
    │    表现层 (UI/特效/音效)
    │
    └──► SignalBus.emit("spell_cast", ...)
              │
              ▼
         表现层 (粒子/弹道/动画)
```

---

## 2. 数据流与通信

### 2.1 SignalBus

**文件**: `autoload/signal_bus.gd`

```gdscript
extends Node

signal spell_cast(elements: Array, spell_id: String)
signal health_changed(entity_id: int, new_hp: int, max_hp: int)
signal mana_changed(entity_id: int, current: int, max: int)
signal skill_slot_changed(current: int, max: int)
signal item_picked_up(item_id: String, count: int)
signal item_dropped(item_id: String, count: int, position: Vector2)
signal enemy_killed(enemy_id: String, killer_id: int)
signal realm_breakthrough(old_realm: int, new_realm: int)
signal lock_layer_unlocked(layer_id: String)
signal building_constructed(building_id: String, grid_pos: Vector2)
signal resource_changed(resource_type: String, amount: int)
signal quest_completed(quest_id: String)
signal dungeon_entered(dungeon_id: String)
signal dungeon_exited(success: bool)
```

### 2.2 Command 模式

**目录**: `scripts/commands/`

```gdscript
# 基类
class_name GameCommand extends RefCounted
func execute() -> bool:
    return false

# 示例
class_name SpellCommand extends GameCommand
var elements: Array[int]
var caster_id: int

func execute() -> bool:
    var spell = SpellResolver.resolve(elements)
    if not spell:
        return false
    var caster = GameState.get_entity(caster_id)
    if caster.skill_slots < spell.slot_cost:
        return false
    caster.skill_slots -= spell.slot_cost
    spell.apply(caster)
    SignalBus.spell_cast.emit(elements, spell.spell_id)
    return true
```

---

## 3. 玩家系统

### 3.1 数据结构

```gdscript
class_name PlayerState extends Resource:
    var health: float
    var max_health: float
    var skill_slots: int
    var max_skill_slots: int
    var lock_layer: int          # 已解除魔锁层数 (1-6)
    var realm: int               # 施法等阶 (1-6)
    var equipped_weapon: String  # 本命法器 ID
    var weapon_mods: Array[String]  # 修饰刻印 ID 列表
    var inventory: Array[SlotData]
    var position: Vector2
```

### 3.2 标准接口

```gdscript
func take_damage(amount: float, source_id: int) -> void:
    health = max(0, health - amount)
    SignalBus.health_changed.emit(id, health, max_health)
    if health <= 0:
        SignalBus.entity_died.emit(id, source_id)

func recover_skill_slot(count: int = 1) -> void:
    skill_slots = min(max_skill_slots, skill_slots + count)
    SignalBus.skill_slot_changed.emit(skill_slots, max_skill_slots)

func equip_weapon(weapon_id: String) -> void:
    equipped_weapon = weapon_id
    SignalBus.weapon_changed.emit(weapon_id)
```

---

## 4. 法术系统

### 4.1 元素施法架构

```
键盘 1-5 → 元素序列暂存 → Q 确认施法 → SpellResolver 查表 → 生成法术效果
```

### 4.2 法术数据（Resource 驱动）

**文件**: `resources/spells/triple_aaa/1-1-1_selinas_judgment_flight.tres`

```gdscript
class_name SpellData extends Resource
@export var spell_id: String
@export var spell_name: String
@export var elements: Array[int]       # [1, 1, 1]
@export var slot_cost: int             # 消耗技能槽数
@export var spell_type: String         # "summon", "projectile", "aoe", "channel"
@export var base_damage: float
@export var element_type: int          # 主导元素
@export var effects: Array[Dictionary] # [{type: "slash", value: 2.0}, ...]
@export var description: String
@export var lore: String               # 传说人物背景故事
```

### 4.3 法术解析器

**文件**: `scripts/systems/spell/logic/spell_resolver.gd`

```gdscript
class_name SpellResolver extends RefCounted

static func resolve(elements: Array[int], weapon: WeaponData = null) -> SpellData:
    # 1. 法器元素改写
    if weapon and weapon.element_rewrite != 0:
        elements = elements.duplicate()
        for i in elements.size():
            elements[i] = weapon.element_rewrite

    # 2. 查表匹配
    var key = SpellDB.build_key(elements)
    var spell = SpellDB.get_spell(key)
    if not spell:
        return SpellDB.get_default_spell(elements[0])

    # 3. 法器特性刻印（修改弹道，不修改元素）
    if weapon and weapon.trait_engraving:
        spell = weapon.trait_engraving.apply(spell)

    return spell
```

### 4.4 法术数据库

```gdscript
class_name SpellDB extends RefCounted

# 5 基础法术 (1/2/3/4/5 单按)
# 10 双元素叠加 (AA)
# 10 双元素混合 (AB)
# 5 三同叠加 (AAA)
# 10 三异混合 (ABC)
# 20 二同一异 (AAB) — 待设计
# 总计: 60 法术

static func build_key(elements: Array[int]) -> String:
    return "-".join(elements)

static func get_spell(key: String) -> SpellData:
    return ResourceDB.get_resource("spell_" + key.replace("-", "_"))
```

---

## 5. 法器系统

### 5.1 法器数据

```gdscript
class_name WeaponData extends Resource
@export var weapon_id: String
@export var weapon_name: String
@export var element_rewrite: int     # 0=保留原元素, 1-5=强制改写
@export var trait_engraving: Script  # 特性刻印脚本（修改弹道）
@export var left_click_effect: String
@export var description: String
```

### 5.2 法器特性表

| 特性 | element_rewrite | trait_engraving | left_click_effect |
|------|----------------|-----------------|-------------------|
| 纯火 | 4 | null | 普攻带燃烧 |
| 冰霜 | 3 | null | 普攻带减速 |
| 雷电 | 1 | null | 普攻带弹射 |
| 暗影 | 0 | null | 普攻带吸血 |
| 直线 | 0 | trajectory_straight.gd | 普攻直线穿透 |
| 散射 | 0 | trajectory_scatter.gd | 普攻扇形散射 |
| 随机 | -1 | null | 普攻随机特效 |

---

## 6. 战斗系统

### 6.1 伤害计算

**文件**: `scripts/systems/combat/logic/damage_calculator.gd`

```gdscript
static func calculate_damage(
    attacker_state: EntityState,
    defender_state: EntityState,
    spell: SpellData
) -> float:
    var base = spell.base_damage
    var element_mult = ElementSystem.get_multiplier(spell.element_type, defender_state.element)
    var realm_bonus = 1.0 + (attacker_state.realm - 1) * 0.2
    var crit_mult = 1.5 if randf() < attacker_state.crit_rate else 1.0
    var final_damage = base * element_mult * realm_bonus * crit_mult - defender_state.defense
    return max(1.0, final_damage)
```

### 6.2 元素系统

```gdscript
class_name ElementSystem extends RefCounted

enum Element { METAL = 1, WOOD = 2, WATER = 3, FIRE = 4, EARTH = 5 }

# 克制链：金→木→土→水→火→金
static func get_multiplier(attack: int, defense: int) -> float:
    var beats = { 1: 2, 2: 5, 5: 3, 3: 4, 4: 1 }
    if beats[attack] == defense:
        return 1.5   # 克制
    if beats[defense] == attack:
        return 0.7   # 被克
    return 1.0
```

### 6.3 修饰刻印

修饰刻印仅作用于左键法器攻击，不影响自由施法。配置在基地工作台。

```gdscript
class_name ModEngraving extends Resource
@export var mod_id: String
@export var mod_type: String  # "count", "range", "time", "trajectory", "effect", "trigger"
@export var params: Dictionary
# 例: { "multiplier": 2.0, "spread_angle": 15.0 }
```

---

## 7. 世界系统

### 7.1 秘境管理

**文件**: `scripts/systems/world/logic/dungeon_manager.gd`

```gdscript
signal dungeon_entered(dungeon_id: String)
signal dungeon_exited(success: bool, loot_kept: Array)

func enter_dungeon(dungeon_id: String) -> void
func exit_dungeon(success: bool) -> void
func spawn_enemy(enemy_id: String, position: Vector2) -> void
func spawn_resource(resource_id: String, position: Vector2) -> void
```

秘境地图为固定场景文件，含预设敌人刷新点和资源点，不随机生成。

### 7.2 遗产包系统

```gdscript
func on_player_died(death_position: Vector2, inventory: Array) -> void:
    var pack = LegacyPackData.new()
    pack.position = death_position
    pack.dungeon_id = current_dungeon
    pack.items = inventory.slice(0, inventory.size() * 0.7)  # 70% 生成遗产包
    pack.auto_kept = inventory.slice(inventory.size() * 0.7)  # 30% 自动保留
    GameState.add_legacy_pack(pack)
```

---

## 8. 生产系统

### 8.1 炼金系统

**文件**: `scripts/systems/alchemy/logic/alchemy_system.gd`

核心逻辑采用药剂工艺式链式路径绘制，已有 475 行白盒原型验证通过。

```gdscript
signal pill_created(pill_data: Dictionary, quality: int)
signal route_erased(segment: int)

func add_herb(herb_id: String) -> bool
func generate_routes() -> Array[PackedVector2Array]
func apply_fire_intensity(intensity: float) -> void
func apply_dilution() -> void
func calculate_quality(route: PackedVector2Array) -> Dictionary
```

关键常量：HERB_COUNT=3, ROUTE_SAMPLES=64, FIRE_STEP=5%

### 8.2 钓鱼系统

```gdscript
signal fish_caught(fish_data: Dictionary, size: float)

enum Mode { SIMPLE, PROFESSIONAL }

func cast_line(bait_id: String) -> void
func reel_in() -> Dictionary
```

### 8.3 种植系统

```gdscript
signal crop_harvested(crop_id: String, count: int)

func plant_seed(field_id: String, seed_id: String) -> bool
func irrigate(field_id: String) -> void
func harvest(field_id: String) -> Array
```

---

## 9. 基地系统

**文件**: `scripts/systems/base/logic/building_manager.gd`

```gdscript
signal building_constructed(building_id: String, grid_pos: Vector2i)
signal building_upgraded(building_id: String, level: int)
signal resource_changed(type: String, amount: int)

func construct_building(building_id: String, pos: Vector2i) -> bool
func upgrade_building(building_id: String) -> bool
func add_resource(type: String, amount: int) -> void
func consume_resource(type: String, amount: int) -> bool
```

菱形网格 30×30，建筑按 ID 配置 Resource 文件，含成本/产出/升级数据。

---

## 10. AI 系统

**文件**: `scripts/systems/ai/logic/enemy_ai.gd`

```gdscript
enum State { IDLE, PATROL, DETECT, CHASE, ATTACK, FLEE }

var brain: EnemyBrain  # 决策引擎
var state: State
var target_id: int

func set_target(target_id: int) -> void
func clear_target() -> void
func take_damage(amount: float, source_id: int) -> void
```

参考 COTL Brain 模式：纯逻辑决策 + 数据驱动参数。

---

## 11. 任务系统

**文件**: `scripts/systems/quest/logic/quest_manager.gd`

```gdscript
signal quest_accepted(quest_id: String)
signal quest_completed(quest_id: String)
signal objective_updated(quest_id: String, objective_index: int, progress: int, target: int)

func accept_quest(quest_id: String) -> bool
func complete_quest(quest_id: String) -> void
func update_objective(quest_id: String, objective_index: int, delta: int) -> void
```

---

## 12. 数据结构

### 12.1 物品数据

```gdscript
class_name ItemData extends Resource
@export var id: String
@export var name: String
@export var type: String          # "weapon", "material", "pill", "fish", "seed", "engraving"
@export var rarity: int           # 1-5
@export var stack_size: int
@export var max_stack: int
@export var grid_width: int = 1   # 背包格宽
@export var grid_height: int = 1  # 背包格高
@export var attributes: Dictionary
@export var description: String
```

### 12.2 效果数据

```gdscript
class_name EffectData extends Resource
@export var effect_id: String
@export var effect_type: String   # "buff", "debuff", "heal", "damage", "dot"
@export var duration: float       # 0=永久
@export var value: float
@export var tick_rate: float      # 0=一次性
```

### 12.3 存档数据

```gdscript
class_name SaveData extends Resource:
    var version: int = 1
    var player: PlayerState
    var base: BaseState
    var quests: QuestState
    var world: WorldState
    var timestamp: String
    var play_time: float

# GameState.save() → SaveData → JSON → 文件
# 文件 → JSON → SaveData → GameState.load()
```

---

## 13. 开发规范

### 13.1 目录结构

```
project/
├── autoload/                    # GameState, SignalBus, CommandExecutor, ResourceDB
├── scripts/
│   ├── commands/                # GameCommand 子类
│   └── systems/
│       ├── spell/
│       │   ├── logic/           # SpellResolver, SpellDB, Command
│       │   ├── view/            # 弹道、粒子、动画
│       │   └── data/            # SpellData .tres 文件
│       ├── combat/
│       │   ├── logic/           # DamageCalculator, ElementSystem
│       │   └── view/
│       ├── alchemy/
│       │   ├── logic/           # AlchemySystem, RouteGenerator
│       │   └── view/
│       ├── base/
│       │   ├── logic/           # BuildingManager, GridSystem
│       │   └── view/
│       ├── ai/
│       │   └── logic/           # EnemyBrain, StateMachine
│       ├── world/
│       │   └── logic/           # DungeonManager, LegacyPack
│       ├── quest/
│       │   └── logic/           # QuestManager
│       └── inventory/
│           ├── logic/           # InventoryManager
│           └── view/
├── scenes/
│   ├── shared/                  # 跨系统复用
│   └── ui/                      # 纯 UI 场景
└── resources/
    └── spells/
        ├── basic/               # 5 基础法术
        ├── double_aa/           # 5 双元素叠加
        ├── double_ab/           # 10 双元素混合
        ├── triple_aaa/          # 5 三同叠加
        ├── triple_abc/          # 10 三异混合
        └── triple_aab/          # 20 二同一异 (待设计)
```

### 13.2 命名约定

- **类名**: PascalCase (`SpellResolver`, `PlayerState`)
- **变量名/函数名**: snake_case (`skill_slots`, `take_damage`)
- **枚举**: PascalCase (`Element.METAL`, `State.CHASE`)
- **常量**: 全大写 + 下划线 (`HERB_COUNT`, `BALL_RADIUS`)
- **信号**: snake_case (`spell_cast`, `health_changed`)
- **文件**: snake_case (`spell_resolver.gd`, `damage_calculator.gd`)
- **Resource ID**: 前缀 + 下划线 + 名称 (`spell_1_1_1_selina`, `weapon_pure_fire`)

### 13.3 技术决策

| 决策 | 选择 | 理由 |
|------|------|------|
| 通信 | SignalBus Autoload | 降低耦合，逻辑层不碰 UI |
| 状态管理 | GameState 单例 | 单一真相源，存档直接序列化 |
| 数据配置 | .tres Resource 文件 | 策划可调，不动代码 |
| 输入处理 | Command 模式 | 联机时 Command 切换为 RPC |
| 存储 | JSON 文件 | 易读易调试，Godot 原生支持 |
| 联机准备 | 接口预留，不入 v1.0 | 架构支持，避免后期重写 |
| 渲染 | 3D 场景 + 2D Billboard | 2.5D 俯视角，光照/层级自然解决 |

### 13.4 性能策略

- 法术投射物：对象池（initial 50, max 200）
- 敌人 AI：限制同时激活数量（normal: 8）
- 场景加载：异步 ResourceLoader
- 煞气纹理：512×512 单张 RenderTexture，不逐像素 CPU 运算

---

**版本**: v2.0 | **更新**: 2026-05-27
