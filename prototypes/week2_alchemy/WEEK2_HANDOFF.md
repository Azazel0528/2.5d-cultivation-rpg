# Week2 炼金模拟系统 — Handoff 文档

> **版本**: v1.0 | **最后更新**: 2026-05-08 | **状态**: ✅ 白盒通过

---

## 目录

1. [系统概述](#1-系统概述)
2. [核心玩法循环](#2-核心玩法循环)
3. [场景结构](#3-场景结构)
4. [代码架构](#4-代码架构)
5. [核心算法详解](#5-核心算法详解)
6. [交互与控制](#6-交互与控制)
7. [品质判定系统](#7-品质判定系统)
8. [关键常量表](#8-关键常量表)
9. [重构指南](#9-重构指南)
10. [已知限制与改进方向](#10-已知限制与改进方向)

---

## 1. 系统概述

**炼金模拟**是一个基于"链式航线"机制的药材路径规划原型。

### 1.1 核心概念

| 概念 | 说明 |
|------|------|
| **链式航线** | 每加入一种药材，丹核从当前位置出发，沿正弦波路径走向该药材的目标终点 |
| **火势控制** | 玩家通过鼠标滚轮调整火势强度（0%~100%），火势决定丹核移动速度 |
| **稀释回拉** | 按住"稀释"按钮，所有已加入的航线整体向起点平移 |
| **镜头跟随** | 场景视图平滑跟随丹核位置移动 |
| **路线擦除** | 丹核走过的地方，路线逐渐消失，只显示前方未走的路 |

### 1.2 三种药材

| 药材 | 目标终点 | 波数 | 振幅 | 颜色 |
|------|----------|------|------|------|
| 赤乌藤 | (50, 50) 左上 | 2.0 | 60 | 红 #F24033 |
| 幽兰草 | (850, 800) 右下 | 1.5 | 55 | 蓝 #3373F2 |
| 碧落芝 | (850, 50) 右上 | 2.5 | 50 | 绿 #33D959 |

---

## 2. 核心玩法循环

```
┌─────────────────────────────────────────────────────────┐
│  ① 加入药材（任意顺序） → 路线从当前位置生成            │
│  ② 滚轮 ↑↓ 调节火势 → 丹核沿路线自动前进               │
│  ③ 按住「稀释」→ 路线整体往起点平移（火势暂停）        │
│  ④ 点击「成丹」→ 判定最终品质                          │
│  ⑤ 「重置」→ 清除所有状态                              │
└─────────────────────────────────────────────────────────┘
```

### 2.1 链式连接规则

- **第1种药材**：从起点 `(450, 400)` 出发，走向该药材的目标终点
- **第2种药材**：从**第1种药材的当前实际位置**出发，走向该药材的目标终点
- **第3种药材**：从**第2种药材的当前实际位置**出发，走向该药材的目标终点

> 关键：新药材的路线起点 = 丹核图标当前位置，而非上一条路线的终点

### 2.2 火势与速度关系

```
移动速度 = (fire_intensity / FIRE_MAX) * FIRE_SPEED_MULTIPLIER * delta
         = (当前火势 / 100) * 0.3 * delta
```

---

## 3. 场景结构

### 3.1 节点树

```
AlchemyProto (Control)                ← 根节点，挂载 script_alchemy_final.gd
├── Background (ColorRect)            ← 全屏背景 #0A0A0F
├── TitleLabel (Label)                ← 标题文字
├── SubtitleLabel (Label)             ← 副标题/操作提示
│
├── ChartArea (Control)               ← 图表视口（clip_contents = true，裁剪超出内容）
│   └── ChartContent (Control)        ← 图表内容容器（镜头跟随移动此节点）
│       ├── ChartBorder (ColorRect)   ← 边框
│       ├── ChartBg (ColorRect)       ← 背景 #05050A
│       ├── GridV1~V5 (ColorRect)     ← 垂直网格线
│       ├── GridH1~H5 (ColorRect)     ← 水平网格线
│       ├── OriginPoint (ColorRect)   ← 起点标记 (440,390)~(460,410)
│       ├── OriginLabel (Label)       ← "起点(0,0)"
│       ├── RouteALine (Line2D)       ← 药材A路线（红色）
│       ├── RouteBLine (Line2D)       ← 药材B路线（蓝色）
│       ├── RouteCLine (Line2D)       ← 药材C路线（绿色）
│       ├── MarkerA + MarkerALabel    ← 标点A (70,20)~(130,80)
│       ├── MarkerB + MarkerBLabel    ← 标点B (770,720)~(830,780)
│       ├── MarkerC + MarkerCLabel    ← 标点C (770,20)~(830,80)
│       ├── RouteALabel               ← "← 赤乌藤航线"
│       ├── RouteBLabel               ← "幽兰草航线 →"
│       ├── RouteCLabel               ← "碧落芝航线 →"
│       └── HerbIcon (ColorRect)      ← 丹核图标（30×30 正方形）
│
├── ControlPanel (Panel)              ← 右侧控制面板
│   ├── PanelTitle                    ← "— 炼丹控制台 —"
│   ├── LabelStep1 / BtnAddA/B/C      ← 药材加入按钮
│   ├── LabelAdded                    ← 显示已加入列表
│   ├── FireBarBg / FireBarFill       ← 火势条（背景+填充）
│   ├── FireLabel                     ← "火势：50%"
│   ├── LabelCurrent                  ← "当前控制：赤乌藤"
│   ├── LabelStep3 / BtnDilute        ← 稀释按钮（button_down / button_up 信号）
│   ├── BtnFormPill                   ← 成丹按钮
│   ├── BtnReset                      ← 重置按钮
│   └── LabelInfo                     ← 操作说明
│
└── ResultLabel (Label)               ← 结果文字（底部）
```

### 3.2 关键场景参数

| 参数 | 值 | 说明 |
|------|----|------|
| ChartArea 尺寸 | 50,100 ~ 950,900 (900×800) | 视口大小 |
| ChartContent 尺寸 | 900×800 | 内容区大小（镜头移动此节点）|
| 起点坐标 ORIGIN_POS | (450, 400) | 图表中心偏下 |
| 丹核图标尺寸 | 30×30 | 正方形 ColorRect |

---

## 4. 代码架构

### 4.1 文件映射

| 文件 | 作用 |
|------|------|
| `scene_alchemy_proto.tscn` | 场景布局（节点树、默认值） |
| `script_alchemy_final.gd` | 全部逻辑代码（约 475 行） |

### 4.2 函数架构图

```
_ready()
├── gather_nodes()                    ← 收集子节点引用
│   ├── _gather_markers()             ← MarkerA/B/C
│   ├── _gather_herb_icon()           ← HerbIcon
│   └── _gather_route_lines()         ← RouteALine/BLine/CLine
├── _connect_signals()                ← 连接按钮信号
├── _reset_state()                    ← 重置所有状态
├── _update_fire_display()            ← 更新火势UI
└── _gather_endpoint_markers()        ← 收集终点标记

_process(delta)
├── process_dilute(delta)             ← 稀释持续位移
├── _process_camera(delta)            ← 镜头跟随
├── 火势推进 → herb_progress += speed
├── _update_herb_position()           ← 更新丹核位置
├── update_route_visual()             ← 路线擦除
├── _update_camera_target()           ← 计算镜头目标
└── _process_camera(delta)            ← 执行镜头移动

_input(event)
├── MOUSE_BUTTON_WHEEL_UP            ← fire_intensity += 5%
└── MOUSE_BUTTON_WHEEL_DOWN          ← fire_intensity -= 5%
```

### 4.3 数据流

```
[加入药材]
    ↓
herb_progress[idx] = 0.0
    ↓
compute_route_world()
    ├── generate_sine_route()          ← 生成相对路径（正弦波）
    ├── 获取丹核当前位置作为 base_pos
    └── base_pos + (相对路径 - 路径起点)
    ↓
herb_routes_world[idx] = 路线点数组
    ↓
update_route_visual()                  ← 根据 progress 决定显示哪段
    ↓
[每帧]
    ├── process_dilute() → 整体平移所有路线
    ├── 非稀释 → progress += speed
    ├── _update_herb_position() → 根据 progress 插值得到位置
    ├── update_route_visual() → 擦除已过路线
    └── 镜头跟随
```

---

## 5. 核心算法详解

### 5.1 正弦波路线生成 `generate_sine_route()`

```gdscript
func generate_sine_route(target, wave_count, amplitude) -> PackedVector2Array:
    direction = target - ORIGIN_POS
    perp = direction 的法向量（垂直方向）
    for i in 0..64:                         ← ROUTE_SAMPLES = 64
        t = i / 64
        pos = ORIGIN_POS 到 target 的线性插值
        wave = sin(t * TAU * wave_count) * amplitude * (1.0 - t * 0.3)
        points.append(pos + perp * wave)     ← 叠加正弦偏移
    return points
```

特点：
- `amplitude * (1.0 - t * 0.3)` 使振幅逐渐衰减（终点处 70%）
- `TAU = 2π`，一个完整正弦周期

### 5.2 路线位移 `compute_route_world()`

```
base_pos = ORIGIN_POS 或 丹核当前位置
rel_start = 相对路径的第一个点
world_points[i] = base_pos + (rel_route[i] - rel_start)
```

这样能保证路线起点总是对齐到丹核当前位置。

### 5.3 位置插值 `interpolate_route()`

```gdscript
func interpolate_route(waypoints, progress) -> Vector2:
    segment_count = n - 1               ← 65 个点 → 64 段
    segment = progress * segment_count  ← 0.0 ~ 64.0
    i = int(segment)                    ← 当前段索引
    t = segment - i                     ← 段内插值系数 0.0~1.0
    return waypoints[i].lerp(waypoints[i+1], t)
```

### 5.4 稀释平移 `_apply_dilute_shift()`

```
方向 = (ORIGIN_POS - 丹核当前位置).normalized()
位移 = 方向 * min(amount, 到起点的距离)

对所有已加入路线的所有点: route[j] += 位移
```

> 注意：`PackedVector2Array` 是值类型！修改副本后必须写回数组。
> ```gdscript
> var route = herb_routes_world[idx]
> route[j] += shift
> herb_routes_world[idx] = route    # ← 必须写回
> ```

### 5.5 路线擦除 `update_route_visual()`

```
progress = herb_progress[idx]             ← 0.0~1.0
point_count = 路线总点数
start_idx = int(progress * (point_count - 1))
只绘制 start_idx 到 point_count-1 的点  ← 身后的被擦除
```

### 5.6 镜头跟随

```
每帧:
    camera_target = 丹核位置 - 视口中心偏移
    camera_offset.lerp(camera_target, 5.0 * delta)
    ChartContent.offset = -camera_offset
```

**稀释时冻结镜头**，让玩家看到丹核被拉回起点。

---

## 6. 交互与控制

### 6.1 控制方式

| 操作 | 触发方式 | 效果 |
|------|----------|------|
| 加入药材 | Button.pressed | 生成链式航线，丹核切换为该药材 |
| 火势 ↑ | 滚轮向上 | fire_intensity += 5 (上限 100) |
| 火势 ↓ | 滚轮向下 | fire_intensity -= 5 (下限 0) |
| 稀释（点击） | BtnDilute.button_down | 立即回拉 10px + is_diluting = true |
| 稀释（按住） | BtnDilute.button_pressed (每帧检测) | 持续回拉 40px/s |
| 稀释（松开） | BtnDilute.button_up / focus_exited | is_diluting = false |
| 成丹 | BtnFormPill.pressed | 计算品质，显示结果 |
| 重置 | BtnReset.pressed | 清空所有状态 |

### 6.2 信号连接表

```gdscript
btn_add_a.pressed      → _on_add_herb_a()    → _on_add_herb(0)
btn_add_b.pressed      → _on_add_herb_b()    → _on_add_herb(1)
btn_add_c.pressed      → _on_add_herb_c()    → _on_add_herb(2)
BtnDilute.button_down  → _on_dilute_start()  → 立即回拉 + is_diluting = true
BtnDilute.button_up    → _on_dilute_stop()   → is_diluting = false
BtnDilute.focus_exited → _on_dilute_stop()   → 防止焦点卡住
BtnFormPill.pressed    → _on_form_pill_pressed()
BtnReset.pressed       → _on_reset_pressed()
```

---

## 7. 品质判定系统

### 7.1 评分公式

```gdscript
score = 100.0
score -= 丹核最终位置到最近标点的距离 × 0.35
score += (已加入药材数 - 1) × 30
```

### 7.2 品质等级

| 分数范围 | 评价 | 颜色 |
|----------|------|------|
| ≥ 130 | 完美丹药！ | 绿色 |
| ≥ 90 | 上品丹药 | 金色 |
| ≥ 50 | 中品丹药 | 黄色 |
| < 50 | 下品丹药 | 红色 |

### 7.3 策略提示

- 标点A(100,50) 距离起点最近，容易达成高分
- 标点B(800,750) 和标点C(800,50) 需要更多火势推动
- 三种药材全部加入可以获得 +60 分加成
- 稀释可以修正路线，但会导致丹核离终点变远

---

## 8. 关键常量表

```gdscript
# 药材
HERB_COUNT          = 3          # 3种药材
ROUTE_SAMPLES       = 64         # 每条路线采样点数

# 火势
FIRE_MIN            = 0.0        # 最低火势 0%
FIRE_MAX            = 100.0      # 最高火势 100%
FIRE_DEFAULT        = 50.0       # 默认火势 50%
FIRE_STEP           = 5.0        # 每次滚轮调整量 5%
FIRE_SPEED_MULTIPLIER = 0.3      # 火势→速度系数

# 稀释
DILUTE_SPEED        = 40.0       # 按住时回拉速度 px/s
CLICK_DILUTE_AMOUNT = 10.0       # 点击时一次性回拉量 px

# 镜头
CAMERA_FOLLOW_SPEED = 5.0        # 镜头跟随插值速度
CHART_VIEW_W        = 900.0      # 视口宽度
CHART_VIEW_H        = 800.0      # 视口高度

# 坐标
ORIGIN_POS          = Vector2(450.0, 400.0)   # 世界起点

# 药材目标
herb_targets[0] = Vector2(50, 50)      # 赤乌藤 → 左上
herb_targets[1] = Vector2(850, 800)    # 幽兰草 → 右下
herb_targets[2] = Vector2(850, 50)     # 碧落芝 → 右上

# 药材路径配置
herb_configs[0] = {"wave_count": 2.0, "amplitude": 60.0}
herb_configs[1] = {"wave_count": 1.5, "amplitude": 55.0}
herb_configs[2] = {"wave_count": 2.5, "amplitude": 50.0}
```

---

## 9. 重构指南

### 9.1 从零开始搭建步骤

#### 第1步：创建场景结构

1. 创建 `Control` 根节点，挂载脚本
2. 添加 `ChartArea` 子节点（Control），尺寸 900×800，位置 (50,100)
   - 设置 `clip_contents = true`
3. 在 ChartArea 下添加 `ChartContent` 子节点（Control），尺寸 900×800
4. 在 ChartContent 下添加：
   - 1 个背景 `ColorRect`（900×800）
   - 1 个边框 `ColorRect`（稍微放大）
   - 5 条垂直网格线（每 150px 一条）
   - 5 条水平网格线（每 150px 一条）
   - 1 个起点标记（20×20 白色方块，居中 440,390~460,410）
   - 1 个起点标签
   - 3 条 `Line2D`（RouteALine/BLine/CLine，宽度 3）
   - 3 个目标标记 `ColorRect`（60×60）
   - 3 个目标标签
   - 3 个航线标签
   - 1 个丹核图标 `ColorRect`（30×30）
5. 添加右侧控制面板 `Panel`（位置 980,100 ~ 1280,750）
6. 添加底部结果标签 `Label`

#### 第2步：编写脚本骨架

```
- 定义所有常量（见第8章）
- 定义所有变量
- 实现 @onready 节点引用
- 实现 _ready() → gather_nodes() → _connect_signals() → _reset_state()
- 实现所有 gather_*() 函数
- 实现 _connect_signals()
- 实现 _reset_state()
- 实现 _process(delta)
- 实现 _input(event)
```

#### 第3步：实现核心算法

按以下顺序实现：
1. `generate_sine_route()` — 正弦波路径生成
2. `compute_route_world()` — 路线位移对齐
3. `update_route_world()` — 保存路线数据
4. `update_route_visual()` — 渲染路线（含擦除逻辑）
5. `interpolate_route()` — 位置插值
6. `get_herb_world_pos()` — 获取丹核当前世界坐标
7. `_update_herb_position()` — 更新丹核图标位置

#### 第4步：实现交互逻辑

1. `_on_add_herb(idx)` — 加入药材
2. 稀释按钮信号处理
3. `_apply_dilute_shift()` / `process_dilute()` — 稀释逻辑
4. `_process` 中的火势推进逻辑
5. 摄像头跟随逻辑

#### 第5步：实现品质判定

1. `_calculate_quality()` — 评分
2. `_get_evaluation()` — 评价
3. `_on_form_pill_pressed()` — 成丹
4. `_on_reset_pressed()` — 重置

### 9.2 常见陷阱

| 陷阱 | 说明 | 解决方案 |
|------|------|----------|
| `PackedVector2Array` 值类型 | 赋值即拷贝，修改不生效 | 修改后 `herb_routes_world[idx] = route` 写回 |
| 按钮信号时序 | `button_down/up` 在 `_process` 之前 | 在 `_process` 中用 `button_pressed` 检测按住状态 |
| 稀释与火势冲突 | 一边回拉一边推进，丹核不动 | 稀释时 `if not is_diluting:` 跳过推进 |
| 镜头跟随掩盖稀释 | 镜头跟着丹核走，看不出回拉 | 稀释时 `_update_camera_target()` 直接 return |

### 9.3 扩展点

| 扩展方向 | 建议修改位置 |
|----------|-------------|
| 增加药材种类 | 扩展 `herb_targets`、`herb_configs`、`herb_colors`、`route_lines` |
| 改为相对路径而非绝对终点 | 修改 `herb_configs` 为相对位移向量 |
| 增加工具系统 | 添加类似 `_apply_dilute_shift` 的位移函数 |
| 添加拖拽操作 | 在 `_input` 中添加拖拽检测和路径重计算 |
| 路线动画 | 修改 `generate_sine_route` 的衰减系数 |
| 品质判定升级 | 添加更多判定维度和权重配置化 |

---

## 10. 已知限制与改进方向

### 10.1 当前限制

- 只有 3 种固定药材，无法动态扩展
- 品质判定基于简单距离+数量，维度单一
- 路线生成不支持动态修改振幅/波数
- 无工具系统（只有稀释）
- 无视觉特效（粒子、动画等）
- 无音频反馈

### 10.2 推荐的完整炼金系统架构

参考 [技术规格文档](../.trae/specs/game-project/alchemy-system-tech-spec.md)，完整系统应包含：

```
AlchemySystem
├── AlchemyMap（地图管理）
│   ├── 品阶区域（同心圆）
│   ├── 五行区域（5 个方向）
│   ├── 丹纹区域（隐藏）
│   └── 战争迷雾（视野系统）
├── HerbPathSystem（药材路径）
│   ├── 路径数据（50+ 药材）
│   ├── 路径绘制（首尾相连）
│   └── 路径验证（长度、方向）
├── NavigationSystem（导航系统）
│   ├── 药水瓶移动
│   ├── 区域检测
│   └── 路径追踪
├── ToolSystem（工具系统）
│   ├── 玉勺（往回拉）
│   ├── 风袋（推动）
│   ├── 丹火（漩涡）
│   └── 灵识（视野）
└── ResultCalculator（结果计算）
    ├── 品阶判定
    ├── 属性判定
    ├── 丹纹判定
    └── 加成计算
```

---

*文档结束*