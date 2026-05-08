# 工作规则

## 日志读取规则

**规则**：每次对话时，都需要先读取游戏的 logs（就像 print 输出的日志一样），然后再结合用户的话，来进行下一步操作。

**操作流程**：
1. 首先检查游戏是否有日志输出
2. 读取并分析日志内容，了解游戏当前状态
3. 结合用户的输入，决定下一步操作
4. 执行相应的任务

**注意事项**：
- 日志可能是游戏运行时生成的输出
- 日志可能包含游戏状态、错误信息、调试信息等
- 读取日志后再进行操作，确保基于最新的游戏状态

## 代码规范

### GDScript 风格规范

**命名约定**：
- **类名**：使用 PascalCase（如 `SpellCore`, `AINode`）
- **变量名**：使用 snake_case（如 `base_damage`, `mana_cost`）
- **函数名**：使用 snake_case（如 `calculate_damage_multiplier`）
- **枚举**：使用大写（如 `Element.GOLD`）
- **常量**：使用全大写（如 `GENERATING_CYCLE`）

**种类前缀命名规范**（重要）：
- **所有资源、场景、文件命名必须以种类为开头**
- **格式**：`种类_具体名称`
- **示例**：
  - 物品：`item_health_potion`, `item_mana_potion`, `item_fire_herb`
  - 敌人：`enemy_zombie`, `enemy_bat`, `enemy_elemental`
  - 法术：`spell_fireball`, `spell_gold_blade`, `spell_water_jet`
  - 建筑：`building_energy_tower`, `building_cultivation_room`, `building_warehouse`
  - 场景：`scene_main_menu`, `scene_dungeon_1`, `scene_base`
  - UI：`ui_hud`, `ui_inventory`, `ui_spell_config`
  - 音效：`sfx_fireball_cast`, `sfx_enemy_hit`, `sfx_player_damage`
  - 音乐：`music_main_theme`, `music_battle`, `music_peaceful`
  - 纹理：`tex_player_sprite`, `tex_enemy_zombie`, `tex_tile_floor`
  - 数据：`data_spell_fireball`, `data_enemy_zombie`, `data_item_health`

**命名前缀对照表**：

| 种类 | 前缀 | 示例 |
|------|------|------|
| 物品 | `item_` | `item_health_potion` |
| 敌人 | `enemy_` | `enemy_zombie` |
| 法术 | `spell_` | `spell_fireball` |
| 建筑 | `building_` | `building_energy_tower` |
| 场景 | `scene_` | `scene_main_menu` |
| UI | `ui_` | `ui_hud` |
| 音效 | `sfx_` | `sfx_fireball_cast` |
| 音乐 | `music_` | `music_main_theme` |
| 纹理 | `tex_` | `tex_player_sprite` |
| 数据 | `data_` | `data_spell_fireball` |
| 脚本 | `script_` | `script_player_controller` |
| 动画 | `anim_` | `anim_player_walk` |
| 粒子 | `particle_` | `particle_fire_explosion` |
| 着色器 | `shader_` | `shader_water_effect` |
| 字体 | `font_` | `font_main_ui` |

**代码格式**：
- 缩进：4个空格
- 行宽：建议不超过100字符
- 空行：在函数之间、逻辑块之间使用空行
- 注释：使用 `#` 进行单行注释，复杂逻辑添加详细注释

### 编程范式

**面向对象编程**：
- 使用 `class` 关键字定义类
- 遵循封装原则，将相关数据和方法组织到类中
- 合理使用继承和多态

**设计模式**：
- **行为树**：用于 AI 系统（如 `AINode`, `SelectorNode`）
- **对象池**：用于性能优化（如 `ObjectPool`）
- **事件驱动**：使用 Godot 的信号系统和事件总线模式
- **工厂模式**：用于创建法术配置和游戏对象
- **事件总线系统**：实现全局事件总线，降低系统间耦合性

**模块化设计**：
- 将功能分离到不同的模块（法术系统、AI系统、UI系统等）
- 每个模块职责单一，接口清晰
- 使用依赖注入而非硬编码依赖

### 性能优化

**对象管理**：
- 使用对象池减少实例化开销（如 `ObjectPool`）
- 限制同时激活的特效数量（如 `SpellEffectManager`）
- 合理使用 `set_process(false)` 减少不必要的更新

**资源管理**：
- 异步加载资源
- 使用资源缓存
- 避免在 `_process` 中进行复杂计算

**网络同步**：
- 客户端预测 + 服务器验证模式
- 数据压缩和传输优化
- 只同步必要的游戏状态

## 项目结构

**目录组织**：
- `scripts/`：游戏脚本
  - `characters/`：角色相关脚本
  - `spells/`：法术系统脚本
  - `ai/`：AI系统脚本
  - `ui/`：UI系统脚本
  - `utils/`：工具函数
- `scenes/`：场景文件
- `resources/`：资源文件
- `assets/`：美术和音效资源

**数据存储**：
- 使用 JSON 格式存储配置数据
- 使用 Godot 的 `ConfigFile` 存储游戏存档
- 数据与逻辑分离

## 其他规则

- 按照用户的要求进行工作
- 保持代码风格一致
- 遵循项目的技术规范
- 优先使用现有代码和资源
- 代码提交前进行测试，确保功能正常
- 编写清晰的文档和注释
- 遵循 Godot 引擎的最佳实践

## 场景内容规则

**规则**：场景的所有内容（节点、颜色、位置、尺寸、布局）必须写入 `.tscn` 场景文件，不得在脚本代码中动态创建或加载。

**允许的做法**：
- ✅ 所有 `ColorRect`、`Label`、`Button`、`Panel` 等 UI 节点在 `.tscn` 中预置
- ✅ 节点颜色、大小、位置在 `.tscn` 中直接设置
- ✅ 使用 `layout_mode`、`anchors_preset` 等属性在 `.tscn` 中完成布局
- ✅ 脚本仅通过 `$NodeName` 或 `%UniqueName` 引用已有节点
- ✅ 脚本仅处理交互逻辑（信号连接、输入处理、状态更新）

**禁止的做法**：
- ❌ 在 `_ready()` 中 `new()` 创建节点并 `add_child()`
- ❌ 在脚本中用代码动态生成 UI 元素
- ❌ 用循环 `for i in range(36): create_cell()` 生成网格
- ❌ 在脚本中设置节点的颜色、大小（应在 `.tscn` 中完成）

**场景文件自包含原则**：
- `.tscn` 文件打开即可在编辑器中看到完整布局
- 不依赖脚本执行后才能看到 UI
- 美术/策划可直接在编辑器中调整布局，无需改代码

## 开发阶段与MVP控制

**当前阶段定义**：
- 必须明确当前处于哪个开发阶段（原型/P0核心/P1扩展/P2完善）
- 每个阶段有明确的"完成定义"（Definition of Done）
- 阶段切换需要人工确认，agent不得自行推进

**MVP最小可玩版本**：
- MVP仅包含：1个可探索秘境、1个永生物、基础法术拼接（5个核心+3个修饰符）、基地核心建筑×3
- 所有超出MVP范围的功能，agent必须先提示用户确认再实现

**防止功能蔓延规则**：
- 在实现系统A时，不得顺便实现系统B
- 如果一个功能在P0阶段，只实现P0的子集，不得扩展到P1
- 任何新增系统必须先获得用户明确批准

**开发优先级强制顺序**：
1. 核心移动+场景搭建（无功能白盒）
2. 法术拼接原型验证
3. 基础敌人AI+战斗循环
4. 秘境探索流程（进入→战斗→撤离）
5. 基地建设核心
6. 后续系统逐一加入

## 数据架构规范

**数据与逻辑强制分离**：
- 游戏平衡数据（伤害数值、冷却时间、资源消耗等）必须存放在独立的JSON/Resource文件中
- 脚本中不得硬编码任何可调整的数值
- 修改数据不应当需要重新编译脚本

**数据结构设计原则**：
- 法术核心：至少包含 id、element、base_damage、mana_cost、cooldown、max_uses、path_type
- 修饰符文：至少包含 id、modifier_type、effect_params、mana_multiplier
- 敌人：至少包含 id、max_hp、damage、element_affinity、behavior_tree、drop_table
- 建筑：至少包含 id、build_cost、upgrade_tree、effect_modifiers
- 所有数据结构使用Godot的Resource类或JSON，便于编辑器调整

**配置表管理**：
- 法术核心、修饰符文、敌人、建筑等数据使用独立的配置表文件
- 配置表存放在 `resources/data/` 目录下
- 使用统一的DataManager单例加载和管理配置表
- 运行时不允许修改配置表，修改需要通过修改配置表文件

**存档数据结构**：
- 玩家状态存档与配置数据严格分离
- 存档仅存储可变状态（玩家位置、境界、背包内容、建筑升级等级）
- 存档使用可序列化的Dictionary结构，便于版本迁移

## 日志系统规范

**日志级别**：
- DEBUG：开发调试信息，详细到每帧的关键操作
- INFO：游戏状态变更（境界突破、建筑升级、任务完成）
- WARNING：非致命问题（资源加载慢、配置表缺失默认值）
- ERROR：致命错误（崩溃、存档损坏、核心系统初始化失败）

**日志格式**：
- 统一格式：[时间戳] [级别] [模块] 消息内容
- 示例：[14:23:05.120] [INFO] [SpellSystem] 火球术 + 多重施法(I) 合成成功
- 示例：[14:23:07.340] [WARNING] [ResourceLoader] spell_thunder_strike 资源未找到，使用默认值

**日志输出目标**：
- 开发阶段：同时输出到控制台和日志文件
- 日志文件路径：`user://logs/game_{date}.log`
- 日志文件最大10MB，超过后自动轮转

**模块标识**：
- 每个系统必须使用固定的模块标识
- SpellSystem、AISystem、QuestSystem、BuildSystem、InventorySystem
- 不允许使用无标识日志（如print("here")）

## 事件总线规范

**事件命名格式**：
- 统一格式：主体_动作
- 示例：player_died、enemy_killed、spell_cast、building_upgraded、fish_caught
- 禁止使用模糊事件名（如 something_happened）

**事件数据结构要求**：
- 每个事件必须携带的数据用Dictionary定义
- 在事件定义处用注释说明Dictionary的结构
- 示例：
  ```
  # fish_caught 事件数据: { fish_type: String, quality: int, element: String }
  EventBus.emit("fish_caught", {"fish_type": "寒潭灵鱼", "quality": 3, "element": "WATER"})
  ```

**事件文档要求**：
- `resources/event_bus_reference.md` 文件中维护所有事件的完整列表
- 新增事件必须在文档中注册，包含：事件名、触发时机、携带数据说明
- agent生成代码创建新事件时，必须同步更新该文档

## 代码审查与测试规则

**生成代码后的强制检查**：
1. 检查所有变量是否都有类型声明（GDScript 2.0+ 要求）
2. 检查所有信号连接是否在 `_exit_tree()` 中有对应断开
3. 检查是否存在硬编码数值（应使用配置表）
4. 检查文件命名是否符合种类前缀规范
5. 检查是否存在未处理的空引用可能

**最小测试要求**：
- agent生成一个新脚本后，必须同时生成一个简短的测试说明
- 测试说明包含：如何手动验证该脚本的基本功能
- 不要求自动单元测试，但要求人工可以按步骤验证

**代码变更记录**：
- 每次agent修改代码后，在对话中简要报告：
  - 修改了哪些文件
  - 为什么修改
  - 可能的副作用