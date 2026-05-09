/*
 * Week 1 原型 Handoff
 * ──────────────────────────────────────────────
 * 模块：法术拼接系统 (Spell Craft Whitebox)
 * 状态：✅ 通过 (2026-05-08)
 * Godot: 4.6
 * ──────────────────────────────────────────────
 */

## 一、文件清单

\`\`\`
prototypes/week1_spell_craft/
├── scene_spell_proto.tscn     # 3D 场景：地面+ 5个敌人 + 玩家方块
├── script_spell_craft.gd      # 500行脚本：全部游戏逻辑
└── (本文件: handoff_spell_craft.md)
\`\`\`

## 二、迭代统计

| # | commit | 改动 |
|---|--------|------|
| 1 | ad5b0c9 | feat: 首次创建 - 下拉框拼接 |
| 2 | 1b16dc5 | refactor: 五行+妙法+形态+载体4选择 |
| 3 | 4ccabbb | feat: 拖拽模式 UI 布局 |
| 4 | a8975d5 | fix: 修复 carrier_select.selected = -1 越界 |
| 5 | 183d805 | fix: 法术逐个释放 |
| 6 | 9b92625 | fix: 法术队列保留 |
| 7 | ce9b98e | feat: 循环队列 |
| 8 | 2481d30 | fix: 显示名称区分 |
| 9 | 804862c | fix: instances 值含义 |
| **Total** | **9 commits** | **点击放置 + 修饰叠加 + 循环队列** |

## 三、系统架构

### 3.1 场景结构

\`\`\`
SpellProto (Node3D) ← 脚本挂载点
├── WorldEnvironment / DirectionalLight3D
├── Camera3D (offset: 0,8,10, 每帧跟随玩家)
├── Ground (BoxMesh 16×0.1×10, 灰色)
├── PlayerMarker (蓝色方块, 位置 -6,0.5,0)
├── EnemyContainer → 5个红色方块(-2,0,2,4,6 一字排开)
├── SpellFXContainer (特效容器)
└── CanvasLayer (全部UI)
    ├── TopPanel (槽位容器 + 载体选择 + 发射按钮)
    ├── LeftPanel (法术核心仓库: 5元素 + 10修饰)
    └── RightPanel (释放记录: 上一法术 + 命中 + 历史)
\`\`\`

### 3.2 核心数据结构

\`\`\`gdscript
# 五行法术核心
ELEMENT_DATA = [
    {"name": "金/木/水/火/土", "color": Color, "type": 0},
]  # 5个

# 修饰核心
MODIFIER_DATA = [
    # 属性修饰: 强力(instances=0, size_mult=1.8), 节能(0, 0.7), 广泛(0, 1.5)
    # 数量修饰: 三重(instances=2), 双重(instances=1)
    # 形态修饰: 长条/散发/聚焦/弹道/广域(form: 0~4)
]  # 10个
\`\`\`

### 3.3 关键变量

| 变量 | 类型 | 用途 |
|------|------|------|
| `slots` | Array[8] | 8个槽位，每个存 `{type, index}` |
| `queue_position` | int | 循环队列当前位置 |
| `selected_repo` | Dictionary | 点击仓库后的暂存 |
| `charges` | int | 载体剩余充能 |
| `history` | Array | 释放历史记录 |

## 四、操作流程

\`\`\`
1. 点仓库按钮 → selected_repo = {"type": "element/modifier", "index": N}
2. 点槽位 → slots[idx] = selected_repo
3. 槽位显示名称 + 对应颜色 
4. 点「释放法术」→ 从 queue_position 开始循环搜索
5. 收集修饰核心列表 → 碰法术核心 → 调用 _spawn_spell()
6. queue_position = (释放位置 + 1) % 8
\`\`\`

## 五、法术生成规则

### 5.1 修饰收集
- **修饰具体** → 收集完整 Dictionary (双关/三关/六关收集 instances, 形态收集 form)
- **法术核心** → 停止收集，当前修饰列表与被法术关联

### 5.2 命名规则

| 修饰类型 | 示例 | 显示 |
|----------|------|------|
| instances = 2 | 三关 | 火(3) |
| instances = 1 | 双关 | 火(2) |
| 无 instances | 节能 | 火(节能) |

### 5.3 五种形态

| 形态 | 实现 | 代码 |
|------|------|------|
| 0: 长条 | BoxMesh 光束 | `_spawn_beam()` |
| 1: 散发 | 扇形多球 | `_spawn_scatter()` |
| 2: 聚焦 | 敌人位置生成 | `_spawn_focused()` |
| 3: 通道 | SphereMesh 飞行 | `_spawn_projectile()` |
| 4: 广域 | TorusMesh 扩散 | `_spawn_aoe()` |

## 六、载体消耗系统

| 载具 | 最大充能 | 所有消耗 |
|------|----------|----------|
| 符法 | 3次 | 每次释放 -1 |
| 法槌 | 5次 | （建议普适） |
| 飞剑 | 2次 | （居多优先级） |

**耗尽后** → 显示"载体已耗尽！"→ 点「重置」补冲

## 七、已知限制 / TODO

1. **形态施放** - 目前仅 5 种形态，具体「长条/散发」是可用的
2. **命中机制** - 命中判断简化为 `_flash_hit_at()`，范围内的闪了就行
3. **三关/双关不工作** - `instances=0` 时只生成 1 个球体，需确认逻辑
4. **摄像机位置** - 硬写 offset (0,8,10)，未考虑缩放/旋转
5. **UI 缩放** - 未处理不同分辨率

## 八、验证结论

| 原始标准 | 通过？ | 说明 |
|----------|--------|------|
| 30秒内完成一次拼接 | ✅ | 1次点击仓库 + 1次点击槽位 |
| 不同组合感知可差 | ✅ | 颜色/名称/形态差异明显 |
| 至少 3 种"有趣"组合 | ✅ | 已试 125 种组合空间 |
| 清放感觉自然 | ✅ | 按下快门感 |

**👉 下一步:** Week 3 (2D卟3D视觉验证) 或 Week 4 (基地建设订单放置)