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