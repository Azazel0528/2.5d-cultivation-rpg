# 开发优先级与接口预留说明

**文档目的**：明确各系统开发优先级，为后期扩展预留接口  
**更新日期**：2026-04-27  
**核心原则**：保留所有特色系统，分阶段实现

---

## 一、核心玩法（P0 优先级）

### 必须与主线同步完成的核心系统

#### 1. 法术拼接系统（核心特色，不可简化）

**立即实现（P0）**：
- ✅ 50+ 法术核心（金木水火土各 10 个）
- ✅ 30+ 修饰符文（数量、范围、时间、轨迹、效果）
- ✅ 触发器系统（受伤触发、生命触发、击杀触发）
- ✅ 五行相生相克机制
- ✅ 自由组合系统（支持 1500+ 组合）

**技术实现**：
```gdscript
# 法术拼接系统（核心玩法，必须完整实现）
class_name SpellSystem extends Node

var spell_cores: Array[SpellCoreData] = []  # 50+ 核心
var modifiers: Array[ModifierRuneData] = []  # 30+ 符文
var triggers: Array[TriggerData] = []  # 触发器

# 自由组合（核心特色）
func create_spell_config(core: SpellCoreData, 
                       mods: Array[ModifierRuneData], 
                       trigger: TriggerData) -> SpellConfig:
    var config = SpellConfig.new()
    config.core = core
    config.modifiers = mods
    config.trigger = trigger
    return config

# 五行相克计算
func calculate_wu_xing_multiplier(attack_element, defense_element) -> float:
    # 完整实现五行相生相克
    pass
```

**不能简化的原因**：
- 这是游戏的核心特色（对标 Noita）
- 玩家期待深度 Build 构筑
- 简化会失去游戏灵魂

---

#### 2. 钓鱼系统（完整保留，分阶段实现）

**立即实现（P0）**：
- ✅ 简易模式 QTE 玩法（核心）
- ✅ 20+ 种灵鱼（五行属性）
- ✅ 钓鱼与炼丹联动
- ✅ 10+ 个钓点
- ✅ 鱼竿基础升级（3 个等级）

**预留接口（P2，后期扩展）**：
```gdscript
# 钓鱼系统接口（预留专业模式扩展）
class_name FishingSystemBase extends Node

# 标准接口（P0 必须实现）
func cast_line(position: Vector2, bait: ItemData) -> void:
    # 简易模式 QTE
    pass

func reel_in() -> ItemData:
    # 收线，返回钓到的鱼
    pass

# 专业模式接口（P2 预留，后期实现）
func enter_professional_mode() -> void:
    push_warning("专业模式暂未实现，预留接口")
    # 后期实现：路亚/手杆模式
    
func set_rod_type(rod_id: String) -> void:
    pass  # 预留：专业鱼竿类型
    
func adjust_reel_speed(speed: float) -> void:
    pass  # 预留：收线速度控制
    
func cast_line_with_power(power: float, angle: float) -> void:
    pass  # 预留：抛竿力度和角度
```

**P2 扩展内容**：
- ⏸️ 专业模式（路亚/手杆玩法）
- ⏸️ 鱼缸系统（观赏鱼饲养）
- ⏸️ 鱼类杂交培育
- ⏸️ 钓鱼大赛（小游戏）
- ⏸️ 传说鱼竿任务线

**保留理由**：
- 钓鱼是游戏特色之一
- 与炼丹系统深度联动
- 提供休闲玩法，调节节奏
- 玩家有热情做好这个系统

---

#### 3. 炼丹系统（完整保留，分阶段实现）

**立即实现（P0）**：
- ✅ 手动炼制界面（QTE 式操作）
- ✅ 50+ 个丹方
- ✅ 药材种植系统（基础）
- ✅ 丹药效果系统
- ✅ 配方保存功能

**预留接口（P1，后期扩展）**：
```gdscript
# 炼丹系统接口（预留自动炼制扩展）
class_name AlchemySystemBase extends Node

# 标准接口（P0 必须实现）
func add_ingredient(ingredient: ItemData) -> bool:
    pass

func start_manual_refining() -> void:
    # 手动炼制（QTE）
    pass

func save_recipe(recipe_id: String) -> void:
    pass

# 自动炼制接口（P1 预留，后期实现）
func start_auto_refining(recipe_id: String, quantity: int) -> void:
    push_warning("自动炼制暂未实现，预留接口")
    # 后期实现：批量生产
    
func get_auto_refine_time(recipe_id: String) -> float:
    return 0.0  # 预留：炼制时间
    
func set_refine_speed(speed: float) -> void:
    pass  # 预留：炼制速度
```

**P1 扩展内容**：
- ⏸️ 自动批量生产
- ⏸️ 丹药交易市场
- ⏸️ 传说丹方任务线
- ⏸️ 炼丹大赛（小游戏）

---

#### 4. 种植系统（简化实现）

**立即实现（P0）**：
- ✅ 基础灵田（5 块）
- ✅ 20+ 种基础药材
- ✅ 种植流程（播种→灌溉→收获）
- ✅ 药材品质系统

**简化内容**：
- ❌ 不做五行灵田（简化为普通灵田）
- ❌ 不做药材杂交（简化为固定产出）
- ❌ 不做基因培育（简化为种植即收获）

**预留接口（P2）**：
```gdscript
# 种植系统接口（预留杂交扩展）
class_name FarmingSystemBase extends Node

# 标准接口（P0 必须实现）
func plant_seed(field_id: String, seed: ItemData) -> bool:
    pass

func irrigate(field_id: String) -> void:
    pass

func harvest(field_id: String) -> ItemData:
    pass

# 杂交接口（P2 预留）
func crossbreed(seed1: ItemData, seed2: ItemData) -> ItemData:
    push_warning("杂交系统暂未实现，预留接口")
    return null
```

---

## 二、简化系统（P1 优先级）

### 可以简化但不砍掉的系统

#### 5. 基地建设系统

**立即实现（P1）**：
- ✅ 基础建筑（能量塔、修炼室、炼丹室、炼器室、灵田）
- ✅ 建筑升级系统
- ✅ 灵脉连接系统
- ✅ 弟子居所（基础功能）

**简化内容**：
- ❌ 不做复杂风水系统
- ❌ 不做建筑外观自定义
- ❌ 不做弟子个人任务线（只做基础功能）

**预留接口（P2）**：
```gdscript
# 基地系统接口（预留风水扩展）
class_name BaseSystemBase extends Node

# 标准接口（P1 必须实现）
func construct_building(building_id: String, position: Vector2) -> bool:
    pass

func upgrade_building(building_id: String) -> bool:
    pass

# 风水系统接口（P2 预留）
func calculate_feng_shui_score() -> float:
    push_warning("风水系统暂未实现，预留接口")
    return 1.0
```

---

#### 6. 裂隙探索系统

**立即实现（P1）**：
- ✅ 裂隙作为独立副本
- ✅ 煞作为普通敌人（高伤害低 HP）
- ✅ 死亡惩罚：丢失本次进度

**简化内容**：
- ❌ 不做灵体/物质双模式
- ❌ 不做煞的独立 AI（换皮普通敌人）
- ❌ 不做紧急召回系统

---

## 三、移除系统（为性能妥协）

### 不得不砍掉的系统

#### 7. 实时地形破坏（移除）

**移除原因**：
- Godot 2.5D 性能无法支撑
- 开发成本过高（需要自定义物理引擎）
- 测试工作量巨大
- 玩家收益不高（实际玩法影响小）

**替代方案**：
```gdscript
# 改为场景互动（预设破坏）
class_name SceneInteraction extends Node

var breakable_objects = [
    "木箱", "陶罐", "石门", "结界"
]

func on_spell_hit(object, spell):
    if object in breakable_objects:
        if spell.damage >= object.hp:
            object.break()
            spawn_loot()
```

**补偿设计**：
- 增加可破坏场景物件（木箱、陶罐等）
- 设计特定可破坏墙壁（剧情需要）
- 通过动画和特效模拟破坏感

---

## 四、系统优先级总结

### P0（核心玩法，必须与主线同步）
| 系统 | 优先级 | 开发成本 | 玩家收益 | 状态 |
|------|--------|---------|---------|------|
| 法术拼接 | P0 | 高 | 极高 | ✅ 完整实现 |
| 钓鱼系统 | P0 | 中 | 高 | ✅ 简易模式 + 预留接口 |
| 炼丹系统 | P0 | 中 | 高 | ✅ 手动炼制 + 预留接口 |
| 种植系统 | P0 | 低 | 中 | ✅ 简化实现 |

### P1（重要功能，主线完成后实现）
| 系统 | 优先级 | 开发成本 | 玩家收益 | 状态 |
|------|--------|---------|---------|------|
| 基地建设 | P1 | 中 | 高 | ⏸️ 简化实现 + 预留接口 |
| 裂隙探索 | P1 | 中 | 中 | ⏸️ 简化实现 |
| 炼丹自动 | P1 | 低 | 中 | ⏸️ 预留接口 |

### P2（扩展内容，DLC 或更新）
| 系统 | 优先级 | 开发成本 | 玩家收益 | 状态 |
|------|--------|---------|---------|------|
| 钓鱼专业模式 | P2 | 高 | 中 | ⏸️ 预留接口 |
| 鱼缸系统 | P2 | 低 | 低 | ⏸️ 预留接口 |
| 药材杂交 | P2 | 中 | 低 | ⏸️ 预留接口 |
| 风水系统 | P2 | 中 | 低 | ⏸️ 预留接口 |

---

## 五、开发路线图

### 阶段 1（0-6 个月）：核心玩法
- ✅ 法术拼接系统（完整）
- ✅ 钓鱼系统（简易模式）
- ✅ 炼丹系统（手动炼制）
- ✅ 种植系统（基础）
- ✅ 战斗系统
- ✅ 秘境探索

### 阶段 2（6-9 个月）：系统完善
- ⏸️ 基地建设（简化版）
- ⏸️ 裂隙探索（简化版）
- ⏸️ 主线剧情（序章 - 第 3 章）
- ⏸️ 新手引导

### 阶段 3（9-12 个月）：内容填充
- ⏸️ 钓鱼专业模式（可选）
- ⏸️ 炼丹自动炼制
- ⏸️ 主线剧情（第 4 章 - 结局）
- ⏸️ 支线任务

### 阶段 4（12 个月+）：扩展内容
- ⏸️ 鱼缸系统
- ⏸️ 药材杂交
- ⏸️ New Game+
- ⏸️ 挑战模式

---

## 六、技术接口规范

### 接口命名规范
```gdscript
# 基础类命名
class_name [SystemName]Base extends Node

# 标准接口（必须实现）
func standard_method() -> void:
    pass

# 预留接口（后期实现）
func future_feature_method() -> void:
    push_warning("功能暂未实现，预留接口")
    # TODO: 后期实现 [功能名称]
    pass
```

### 接口文档注释
```gdscript
# 必须在接口处标注优先级和实现状态
# @priority: P0/P1/P2
# @status: implemented/planned/reserved
# @version: 1.0/2.0 (版本号)
```

---

## 七、核心理念

**不砍系统，分阶段实现**：
- 钓鱼系统：完整保留，先做简易模式，专业模式预留接口
- 炼丹系统：完整保留，先做手动炼制，自动炼制预留接口
- 法术拼接：**核心特色，绝不简化**，完整实现

**为性能妥协**：
- 移除实时地形破坏（改为场景互动）
- 简化复杂 AI（换皮而非独立设计）
- 简化过度复杂的系统（杂交、风水）

**预留扩展性**：
- 所有后期功能都预留接口
- 使用继承和多态便于扩展
- 数据结构设计考虑扩展性

---

**文档版本**: v1.0  
**最后更新**: 2026-04-27  
**维护者**: 开发团队
