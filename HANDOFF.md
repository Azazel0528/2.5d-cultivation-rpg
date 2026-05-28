# Handoff — 2026-05-29

## 本次完成

### 1. `_spawn_poison_zone()` 辅助函数
- 从 `_spell_aa_mu()` 提取毒域创建逻辑为独立函数 `_spawn_poison_zone(pos, radius=100.0)`
- `_spell_aaa_mu()`（凋零之种）在目标死亡后调用此函数绽放毒域

### 2. 火系法术 VFX 改造（3 个法术 + 1 个辅助函数）
- **火弹术**：核心+外壳双层结构 + 6片旋转火焰碎片环绕 + 5个拖尾粒子 + 爆炸特效
- **大火弹**：核心+内焰+外壳三层结构 + 8片双层旋转碎片（内外交替半径）+ 7个拖尾粒子 + 爆炸 + 残留燃烧地面
- **阳炎冲击**：旋转预警圈(10段) + 脉动光晕 → 闪白 + 冲击波环扩散 + 双层火柱(外壳+炽核) + 16颗飞溅余烬 + 5片残留火场

### 3. `_fire_explosion()` 辅助函数
- 扩散环 + 12颗散射火花 + 范围伤害，供火系法术通用

### 4. 水系法术 VFX 改造（3 个法术）
- **水流术**：10段流动波 + 正弦横向摆动 + 终点水花溅射 + 击退效果
- **冰潮（双水）**：10片冰面地砖（方向旋转）+ 10根冰刺从地刺出 + 冰晶碎片 + 冻结环
- **深渊之喉（三水）**：6层同心圆洞眼取代方框 + 边缘亮环脉动 + 6颗牵引粒子流入中心 + 3层旋转水环 + 双螺旋手臂反向卷入

## 当前状态
- 语法检查通过，无编译错误
- 所有 35 个法术可正常施放
- 已完成：木系（3个法术）、火系（3个法术）、水系（3个法术）VFX 改造

## 下次任务：法术拆分重构
- **目标**：将 `spell_caster.gd` 中所有法术拆分为独立场景 + 独立脚本
- **方案**：每个法术一个 `spells/<spell_name>/<spell_name>.tscn` + `<spell_name>.gd`
- 每个 `.tscn` 目前以一个 Node2D 为根挂脚本，后续加资源（Sprite、Area2D、CollisionShape、音效、动画播放器）时直接往里堆节点
- 独立脚本继承 `SpellBase(Node2D)` 基类，`_make_rect`、`_pulse`、`_screen_shake`、`_fire_explosion`、`_spawn_poison_zone` 等辅助函数放基类
- `spell_caster.gd` 只负责输入处理 + 法术选择 + `add_child(preload("...").instantiate())`
- 每个法术脚本处理自己的前摇（wind-up）、弹道/范围效果、后摇（recovery）和清理

### 命名规则
- 脚本和场景文件**统一使用英文**，方便代码索引和跨语言协作
- `法术系统文档.md` 已新增「九、法术英文命名对照表」，维护了全部 35 个法术的 元素组合 ↔ 英文名 映射
- **单元素**：`wind_blade.gd`、`fireball.gd` → 路径 `spells/fireball/`
- **双元素**：组合特征命名 → `fire_whirlwind.gd`、`lava_spray.gd`
- **三同叠加**：传说主题 → `sunflare_strike.gd`、`sin_flight.gd`
- **三异混合**：传说人物/主题 → `thorns_vow.gd`、`war_totem.gd`
- **未来扩展**：上百种法术遵循相同规则，新增时在命名对照表中追加即可

## 待办
- 在 Godot 编辑器中运行验证视觉效果
- 二同一异（AAB）20 种组合尚未设计
- 继续其他系 VFX 改造（风、土）
- 第三章设计（圣树的悲鸣，悲之煞 Boss）

## 踩坑备忘
- Windows 下 `sed` 的 `\t` 在替换文本中会被解释为字面 `t` 字符，需要用字面 Tab
- Godot `ColorRect` 继承 `Control` 非 `Node2D`，传参时需注意类型
- `Array.sort()` 是原地排序，传入 `_get_spell_name` 前已被修改
- `_spawn_poison_zone()` 需在 add_child 后创建 tween，否则 Godot 4 会警告
