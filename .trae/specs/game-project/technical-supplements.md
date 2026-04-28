# 技术补充文档 - 准备工作

**版本**: v1.0  
**更新日期**: 2026-04-28  
**状态**: 开发前最终准备

---

## 📋 补充内容清单

### **1. 输入系统规范**

根据策划案的移动和战斗需求，定义完整输入映射：

```gdscript
# 输入映射配置（project.godot）
[input]
# 移动输入
move_up={
"deadzone": 0.5,
"events": [Object(InputEventKey,"physical_keycode":87)]  # W
}
move_down={
"deadzone": 0.5,
"events": [Object(InputEventKey,"physical_keycode":83)]  # S
}
move_left={
"deadzone": 0.5,
"events": [Object(InputEventKey,"physical_keycode":65)]  # A
}
move_right={
"deadzone": 0.5,
"events": [Object(InputEventKey,"physical_keycode":68)]  # D
}
dodge={
"deadzone": 0.5,
"events": [Object(InputEventKey,"physical_keycode":32)]  # Space
}

# 战斗输入
cast_spell={
"deadzone": 0.5,
"events": [Object(InputEventMouseButton,"button_mask":1)]  # 鼠标左键
}
lock_target={
"deadzone": 0.5,
"events": [Object(InputEventMouseButton,"button_mask":2)]  # 鼠标右键
}
switch_spell_next={
"deadzone": 0.5,
"events": [Object(InputEventKey,"physical_keycode":81)]  # Q
}
switch_spell_prev={
"deadzone": 0.5,
"events": [Object(InputEventKey,"physical_keycode":69)]  # E
}

# 交互输入
interact={
"deadzone": 0.5,
"events": [Object(InputEventKey,"physical_keycode":70)]  # F
}
pickup_item={
"deadzone": 0.5,
"events": [Object(InputEventKey,"physical_keycode":71)]  # G
}

# 系统输入
open_inventory={
"deadzone": 0.5,
"events": [Object(InputEventKey,"physical_keycode":73)]  # I
}
open_spell_config={
"deadzone": 0.5,
"events": [Object(InputEventKey,"physical_keycode":67)]  # C
}
open_building_menu={
"deadzone": 0.5,
"events": [Object(InputEventKey,"physical_keycode":66)]  # B
}
open_map={
"deadzone": 0.5,
"events": [Object(InputEventKey,"physical_keycode":77)]  # M
}
```

---

### **2. 物理层配置**

根据策划案的战斗和探索需求，定义碰撞层：

```gdscript
# 物理层配置（project.godot）
[layer_names]
2d_physics/layer_1="player"          # 玩家层
2d_physics/layer_2="enemies"         # 敌人层
2d_physics/layer_3="spells"          # 法术层
2d_physics/layer_4="terrain"         # 地形层
2d_physics/layer_5="loot"            # 战利品层
2d_physics/layer_6="triggers"        # 触发器层
2d_physics/layer_7="buildings"       # 建筑层

# 碰撞掩码配置
# player: 与 terrain、enemies、spells、loot、triggers 碰撞
# enemies: 与 player、terrain、spells、enemies 碰撞
# spells: 与 terrain、enemies、player 碰撞
# loot: 仅与 player 碰撞（通过 Area2D 信号）
```

---

### **3. 数据结构补充**

#### **3.1 境界数据**

```gdscript
# scripts/data/realm_data.gd
class_name RealmData extends Resource

@export var realm_id: String
@export var realm_name: String
@export var realm_order: int  # 1-6

# 属性成长
@export var health_base: float = 100.0
@export var health_per_level: float = 40.0
@export var mana_base: float = 50.0
@export var mana_per_level: float = 60.0

# 解锁内容
@export var unlocked_spell_slots: int = 1
@export var unlocked_modifier_tier: int = 1
@export var can_carry_multiple_configs: bool = false

# 突破条件
@export var required_experience: float = 500.0
@export var required_pills: Array[Dictionary] = []  # [{"pill_id": "item_pill_zhuji", "count": 1}]
@export var required_quest: String = ""

# 特效
@export var breakthrough_effect: PackedScene
@export var aura_effect: PackedScene

# 预设境界数据
static func create_default_realms() -> Array[RealmData]:
    var realms = []
    
    # 第一境：观轮回
    var realm1 = RealmData.new()
    realm1.realm_id = "realm_guan_lunhui"
    realm1.realm_name = "观轮回"
    realm1.realm_order = 1
    realm1.required_experience = 500.0
    realm1.unlocked_spell_slots = 1
    realms.append(realm1)
    
    # 第二境：悟法则
    var realm2 = RealmData.new()
    realm2.realm_id = "realm_wu_fa_ze"
    realm2.realm_name = "悟法则"
    realm2.realm_order = 2
    realm2.required_experience = 1250.0
    realm2.unlocked_modifier_tier = 2
    realms.append(realm2)
    
    # ... 其他境界
    
    return realms
```

#### **3.2 丹方数据**

```gdscript
# scripts/data/pill_recipe_data.gd
class_name PillRecipeData extends Resource

@export var recipe_id: String
@export var recipe_name: String
@export var pill_result: String  # 产出的丹药 ID

# 所需药材（炼丹地图路径）
@export var herb_path: Array[Vector2] = []  # 药材添加顺序和方向
@export var required_herbs: Array[Dictionary] = []  # [{"herb_id": "item_herb_fire", "count": 2}]

# 炼制要求
@export var required_tool: String = ""  # 所需工具（如"玉勺"）
@export var required_temperature: float = 100.0  # 所需温度
@export var refining_time: float = 10.0  # 炼制时间（秒）

# 成功率
@export var base_success_rate: float = 0.7  # 基础成功率 70%
@export var tool_bonus: float = 0.1  # 工具加成

# 保底机制
@export var can_use_ling_shi_alternative: bool = true
@export var ling_shi_cost: int = 100  # 灵石替代成本

# 丹药效果
@export var pill_effects: Array[Dictionary] = []  # [{"effect": "heal", "value": 50}]

# 示例：筑基丹配方
static func create_zhuji_dan_recipe() -> PillRecipeData:
    var recipe = PillRecipeData.new()
    recipe.recipe_id = "recipe_zhuji_dan"
    recipe.recipe_name = "筑基丹"
    recipe.pill_result = "item_pill_zhuji"
    
    # 炼丹地图路径（火灵草→火灵草→金精果→火龙果）
    recipe.herb_path = [
        Vector2(100, 0),    # 向东
        Vector2(0, 100),    # 向南
        Vector2(-50, 50),   # 向西北
        Vector2(100, 0)     # 向东
    ]
    
    recipe.required_herbs = [
        {"herb_id": "item_herb_fire", "count": 2},
        {"herb_id": "item_herb_metal", "count": 1},
        {"herb_id": "item_herb_fire_dragon", "count": 1}
    ]
    
    recipe.base_success_rate = 0.5
    recipe.ling_shi_cost = 500
    
    recipe.pill_effects = [
        {"effect": "realm_breakthrough", "realm": "realm_wu_fa_ze"}
    ]
    
    return recipe
```

#### **3.3 敌人数据**

```gdscript
# scripts/data/enemy_data.gd
class_name EnemyData extends Resource

@export var enemy_id: String
@export var enemy_name: String
@export var element: WuXingSystem.Element

# 基础属性
@export var health: float = 50.0
@export var damage: float = 10.0
@export var defense: float = 5.0
@export var move_speed: float = 100.0

# AI 参数
@export var detection_range: float = 200.0
@export var attack_range: float = 50.0
@export var patrol_points: Array[Vector2] = []

# 技能
@export var skills: Array[Dictionary] = []  # [{"skill_id": "zombie_self_explode", "cooldown": 5.0}]

# 掉落表
@export var loot_table: Array[Dictionary] = []  # [{"item_id": "item_ling_shi", "count_min": 1, "count_max": 3, "chance": 1.0}]

# 经验值
@export var experience_reward: float = 50.0

# 预设敌人：僵尸
static func create_zombie() -> EnemyData:
    var enemy = EnemyData.new()
    enemy.enemy_id = "enemy_zombie"
    enemy.enemy_name = "被侵蚀的修士"
    enemy.element = WuXingSystem.Element.FIRE
    
    enemy.health = 80.0
    enemy.damage = 15.0
    enemy.defense = 10.0
    enemy.move_speed = 60.0
    
    enemy.detection_range = 150.0
    enemy.attack_range = 40.0
    
    enemy.skills = [
        {"skill_id": "zombie_claw", "cooldown": 2.0}
    ]
    
    enemy.loot_table = [
        {"item_id": "item_ling_shi", "count_min": 1, "count_max": 3, "chance": 1.0},
        {"item_id": "item_herb_fire", "count_min": 1, "count_max": 1, "chance": 0.3}
    ]
    
    enemy.experience_reward = 50.0
    
    return enemy
```

---

### **4. 经济系统数值**

#### **4.1 资源产出/消耗表**

```gdscript
# scripts/data/economy_data.gd
extends Node

# 资源日产出（理想状态）
const DAILY_PRODUCTION = {
    "ling_shi": 210,      # 探索 150 + 弟子 60
    "wood": 50,           # 探索 30 + 灵田 20
    "stone": 30,          # 探索 30
    "herb": 20            # 探索 10 + 灵田 10
}

# 资源日消耗
const DAILY_CONSUMPTION = {
    "ling_shi": 40,       # 建筑维护 40
    "wood": 0,
    "stone": 0,
    "herb": 0
}

# 净收益
const DAILY_NET = {
    "ling_shi": 170,
    "wood": 50,
    "stone": 30,
    "herb": 20
}

# 建筑成本
const BUILDING_COSTS = {
    "building_energy_tower": {
        "base_cost": 100,
        "upgrade_cost_multiplier": 1.5,
        "required_items": [
            {"item_id": "ling_shi", "count": 100},
            {"item_id": "data_core", "count": 10}
        ]
    },
    "building_cultivation_room": {
        "base_cost": 50,
        "upgrade_cost_multiplier": 1.5,
        "required_items": [
            {"item_id": "wood", "count": 20},
            {"item_id": "stone", "count": 10}
        ]
    },
    "building_warehouse": {
        "base_cost": 30,
        "upgrade_cost_multiplier": 1.3,
        "required_items": [
            {"item_id": "wood", "count": 15},
            {"item_id": "stone", "count": 15}
        ]
    }
}

# 丹药价格
const PILL_PRICES = {
    "item_pill_huixue": 50,
    "item_pill_huilan": 50,
    "item_pill_zhuji": 500,
    "item_pill_jindan": 1000
}
```

---

### **5. 任务数据结构**

```gdscript
# scripts/data/quest_data.gd
class_name QuestData extends Resource

@export var quest_id: String
@export var quest_name: String
@export var quest_type: String  # "main", "npc", "explore", "challenge"
@export var publisher: String  # NPC 名字

@export var description: String
@export var objectives: Array[Dictionary] = []
# 示例：[{"type": "collect", "target_id": "item_herb_fire", "count": 10, "current": 0}]

@export var rewards: Dictionary = {}
# 示例：{"exp": 500, "ling_shi": 100, "items": [{"item_id": "item_pill_huixue", "count": 5}]}

@export var prerequisites: Array[String] = []  # 前置任务 ID
@export var is_repeatable: bool = false

# 预设任务：序章救猫
static func create_prologue_quest() -> QuestData:
    var quest = QuestData.new()
    quest.quest_id = "quest_prologue_save_cat"
    quest.quest_name = "废墟中的呼救"
    quest.quest_type = "main"
    quest.publisher = "猫"
    
    quest.description = "在废墟深处，你听到了微弱的呼救声..."
    
    quest.objectives = [
        {"type": "explore", "target_id": "scene_ruin_deep", "count": 1, "current": 0},
        {"type": "interact", "target_id": "npc_cat", "count": 1, "current": 0}
    ]
    
    quest.rewards = {
        "exp": 100,
        "ling_shi": 20,
        "items": [{"item_id": "item_staff_basic", "count": 1}]
    }
    
    return quest
```

---

### **6. 场景管理配置**

```gdscript
# scripts/world/scene_manager.gd
extends Node

# 场景加载配置
const SCENE_PATHS = {
    "main_menu": "res://scenes/main/scene_main_menu.tscn",
    "base": "res://scenes/base/scene_base.tscn",
    "dungeon_1": "res://scenes/levels/scene_dungeon_1.tscn",
    "dungeon_2": "res://scenes/levels/scene_dungeon_2.tscn",
    "ruin_prologue": "res://scenes/levels/scene_ruin_prologue.tscn"
}

# 场景过渡
var current_scene: Node
var loading: bool = false

func change_scene(scene_name: String, fade_duration: float = 1.0) -> void:
    if loading:
        return
    
    loading = true
    
    # 淡出
    await fade_out(fade_duration)
    
    # 加载新场景
    var scene_path = SCENE_PATHS.get(scene_name, "")
    if scene_path.is_empty():
        push_error("Scene not found: " + scene_name)
        loading = false
        return
    
    var next_scene = ResourceLoader.load(scene_path)
    get_tree().change_scene_to_packed(next_scene)
    
    # 淡入
    await fade_in(fade_duration)
    
    loading = false

func fade_out(duration: float) -> void:
    # TODO: 实现淡出效果
    await get_tree().create_timer(duration).timeout

func fade_in(duration: float) -> void:
    # TODO: 实现淡入效果
    await get_tree().create_timer(duration).timeout
```

---

### **7. 存档数据结构**

```gdscript
# scripts/utils/save_manager.gd
extends Node

const SAVE_FILE_PATH = "user://savegame.sav"

# 存档数据结构
class SaveData extends Resource:
    # 玩家数据
    var player_position: Vector2 = Vector2.ZERO
    var player_health: float = 100.0
    var player_mana: float = 50.0
    var player_realm: int = 1
    var player_experience: float = 0.0
    var player_inventory: Array[Dictionary] = []
    
    # 基地数据
    var buildings: Array[Dictionary] = []
    var resources: Dictionary = {}
    
    # 任务进度
    var active_quests: Array[String] = []
    var completed_quests: Array[String] = []
    
    # 世界状态
    var collected_immortals: Array[String] = []
    var unlocked_dungeons: Array[String] = []
    
    # 元数据
    var save_time: String = ""
    var play_time: float = 0.0

func save_game(data: SaveData) -> Error:
    var file = FileAccess.open(SAVE_FILE_PATH, FileAccess.WRITE)
    if not file:
        return FileAccess.get_open_error()
    
    var json_string = JSON.stringify(data)
    file.store_string(json_string)
    file.close()
    return OK

func load_game() -> SaveData:
    if not FileAccess.file_exists(SAVE_FILE_PATH):
        return null
    
    var file = FileAccess.open(SAVE_FILE_PATH, FileAccess.READ)
    var json_string = file.get_as_text()
    file.close()
    
    var json = JSON.new()
    var error = json.parse(json_string)
    if error != OK:
        return null
    
    var data = SaveData.new()
    # TODO: 解析 JSON 到 data
    
    return data
```

---

### **8. 音频配置**

```gdscript
# scripts/audio/audio_manager.gd
extends Node

# 音频总线配置
const AUDIO_BUSES = {
    "Master": 0,
    "Music": 1,
    "SFX": 2,
    "Voice": 3
}

# 音乐播放列表
const MUSIC_PLAYLISTS = {
    "main_menu": ["res://assets/audio/music/music_main_theme.ogg"],
    "exploration": [
        "res://assets/audio/music/music_peaceful_1.ogg",
        "res://assets/audio/music/music_peaceful_2.ogg"
    ],
    "battle": [
        "res://assets/audio/music/music_battle_1.ogg",
        "res://assets/audio/music/music_battle_2.ogg"
    ],
    "boss": ["res://assets/audio/music/music_boss_theme.ogg"]
}

# 音效库
const SFX_LIBRARY = {
    "fireball_cast": "res://assets/audio/sfx/sfx_fireball_cast.ogg",
    "enemy_hit": "res://assets/audio/sfx/sfx_enemy_hit.ogg",
    "player_damage": "res://assets/audio/sfx/sfx_player_damage.ogg",
    "item_pickup": "res://assets/audio/sfx/sfx_item_pickup.ogg",
    "building_place": "res://assets/audio/sfx/sfx_building_place.ogg"
}

# 音量设置（0.0-1.0）
var music_volume: float = 0.8
var sfx_volume: float = 1.0
var voice_volume: float = 1.0
```

---

### **9. UI 配置**

```gdscript
# scripts/ui/ui_config.gd
extends Node

# UI 主题配置
const UI_THEMES = {
    "default": "res://assets/ui/theme_default.tres",
    "ink_style": "res://assets/ui/theme_ink_style.tres"
}

# UI 场景路径
const UI_SCENES = {
    "hud": "res://scenes/ui/scene_hud.tscn",
    "inventory": "res://scenes/ui/scene_inventory.tscn",
    "spell_config": "res://scenes/ui/scene_spell_config.tscn",
    "building_menu": "res://scenes/ui/scene_building_menu.tscn",
    "quest_log": "res://scenes/ui/scene_quest_log.tscn",
    "realm_screen": "res://scenes/ui/scene_realm_screen.tscn"
}

# HUD 元素位置
const HUD_LAYOUT = {
    "health_bar": {"anchor": "top_left", "offset": Vector2(20, 20)},
    "mana_bar": {"anchor": "top_left", "offset": Vector2(20, 50)},
    "exp_bar": {"anchor": "bottom", "offset": Vector2(0, -20)},
    "spell_slots": {"anchor": "bottom_right", "offset": Vector2(-20, -20)},
    "minimap": {"anchor": "top_right", "offset": Vector2(-20, 20)}
}
```

---

### **10. 性能优化配置**

```gdscript
# scripts/utils/performance_config.gd
extends Node

# 对象池配置
const OBJECT_POOL_CONFIG = {
    "projectiles": {
        "initial_size": 50,
        "max_size": 200,
        "prefab": "res://scenes/spells/scene_projectile.tscn"
    },
    "loot_items": {
        "initial_size": 30,
        "max_size": 100,
        "prefab": "res://scenes/items/scene_loot_item.tscn"
    },
    "particles": {
        "initial_size": 20,
        "max_size": 50,
        "prefab": "res://scenes/effects/scene_particle_effect.tscn"
    }
}

# 敌人激活限制
const ENEMY_ACTIVATION_LIMIT = {
    "easy": 5,      # 简单难度同时激活 5 个敌人
    "normal": 8,    # 普通难度 8 个
    "hard": 12      # 困难难度 12 个
}

# 特效质量级别
const EFFECT_QUALITY_LEVELS = {
    "low": {
        "max_particles": 500,
        "max_lights": 5,
        "shadow_enabled": false
    },
    "medium": {
        "max_particles": 1000,
        "max_lights": 10,
        "shadow_enabled": true
    },
    "high": {
        "max_particles": 2000,
        "max_lights": 20,
        "shadow_enabled": true
    }
}

# 异步加载配置
const ASYNC_LOAD_CONFIG = {
    "max_threads": 4,
    "load_timeout": 10.0,  # 秒
    "priority_scenes": ["main_menu", "base"]
}
```

---

## ✅ 准备工作检查清单

### **必须完成的配置**（Task 1.1）

- [ ] 创建 `project.godot` 文件
  - [ ] 配置输入映射
  - [ ] 配置物理层
  - [ ] 配置音频总线
  - [ ] 配置自动加载单例

- [ ] 创建目录结构
  ```bash
  assets/
  ├── sprites/
  ├── audio/
  │   ├── sfx/
  │   └── music/
  └── fonts/
  scenes/
  ├── main/
  ├── characters/
  ├── enemies/
  ├── spells/
  ├── ui/
  └── levels/
  scripts/
  ├── autoload/
  ├── characters/
  ├── spells/
  ├── combat/
  ├── ai/
  ├── world/
  ├── base/
  ├── production/
  ├── items/
  ├── quest/
  ├── ui/
  └── utils/
  resources/
  ├── spell_cores/
  ├── modifier_runes/
  ├── items/
  └── enemies/
  data/
  ├── realms/
  ├── recipes/
  ├── enemies/
  └── quests/
  tests/
  ```

- [ ] 创建自动加载单例
  - [ ] EventBus
  - [ ] GameManager
  - [ ] ResourceManager
  - [ ] AudioManager

- [ ] 创建基础数据文件
  - [ ] RealmData（境界数据）
  - [ ] EnemyData（敌人数据）
  - [ ] ItemData（物品数据）
  - [ ] QuestData（任务数据）

---

## 🎯 下一步行动

**准备工作已完成**，现在可以开始：

1. **Task 1.1**: 创建 Godot 项目结构
2. **Task 1.2**: 实现 EventBus
3. **Task 1.3**: 实现 PlayerController

所有技术文档、数据结构、配置文件已准备就绪！
