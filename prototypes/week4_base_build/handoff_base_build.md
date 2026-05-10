# Week 4 基地建设白盒原型 - Handoff 文档

## 概述

基地建设系统的白盒原型，验证网格放置、多格建筑、灵气加成、镜像翻转等核心机制。

## 文件结构

```
prototypes/week4_base_build/
├── scene_base_build.tscn      # 主场景
├── script_base_build.gd       # 核心逻辑
└── handoff_base_build.md      # 本文档

assets/test/
└── zhanweifusucai.png         # 炼器台纹理（示例）
```

## 核心功能

### 1. 网格系统
- 10×10 网格，cell_size = 1.0
- 中心原点 (0, 0, 0)，格子索引 0-9
- 树核心位于网格中心 (5, 5)，不可建造

### 2. 建筑类型

| 建筑 | 尺寸 | 颜色 | 灵气加成 | 纹理 |
|---|---|---|---|---|
| 丹炉 | 1×1 | 红色 | +30% | 无（纯色） |
| 炼器台 | 1×1 | 蓝色 | +20% | zhanweifusucai.png |
| 仓库 | 2×2 | 棕色 | +10% | 无（纯色） |

### 3. 灵气系统
- 树核心周围半径 3.0 格为灵气区域
- 灵气环以半透明绿色 TorusMesh 显示
- 灵气内建筑获得 +20% 效率加成（叠加建筑自身加成）

### 4. 视角控制
- 45° 等距视角（相机 Y 旋转 45° + X 倾斜 ~35°）
- WASD 平移，方向对齐屏幕坐标
- 鼠标悬浮高亮当前格子/建筑占地

### 5. 建筑操作
- 左键点击放置建筑
- 选择"拆除"模式后左键移除建筑
- R 键镜像翻转（左右），UI 显示 `[R] 1×1` 或 `[R] 1×1 镜像`

### 6. 渲染方式
- QuadMesh + Billboard（始终面向摄像机，类似 Don't Starve 风格）
- 支持纹理 + 透明背景（PNG）
- 无纹理时使用纯色

## 关键代码结构

### BUILDING_DATA
```gdscript
const BUILDING_DATA: Array[Dictionary] = [
    {"name": "丹炉", "color": Color(0.95, 0.3, 0.2), "bonus": 0.3, "size": Vector2i(1, 1), "texture": ""},
    {"name": "炼器台", "color": Color(0.2, 0.4, 0.95), "bonus": 0.2, "size": Vector2i(1, 1), "texture": "res://assets/test/zhanweifusucai.png"},
    {"name": "仓库", "color": Color(0.5, 0.35, 0.15), "bonus": 0.1, "size": Vector2i(2, 2), "texture": ""}
]
```

### 数据存储
- `grid[x][z]`：存储 instance_id（-1 为空）
- `building_instances`：Array，每项包含 `{type, origin_x, origin_z, flip_x, mesh}`

### 核心函数

| 函数 | 功能 |
|---|---|
| `_get_footprint(ox, oz, size, rotated)` | 返回建筑占用的所有格子 |
| `_footprint_center(ox, oz, size, rotated)` | 计算建筑中心世界坐标 |
| `_footprint_box_size(size, rotated)` | 计算建筑 Mesh 尺寸 |
| `_can_place_at(ox, oz, size, rotated)` | 检查是否可建造 |
| `_place_building(ox, oz, type, flip_x)` | 放置建筑 |
| `_remove_building_at(gx, gz)` | 移除建筑（整块） |
| `_handle_wasd(delta)` | WASD 相机平移 |
| `_handle_mouse_hover()` | 鼠标悬浮预览 |

## 操作说明

1. 运行 `scene_base_build.tscn`
2. 点击顶部面板选择建筑类型
3. 按 R 键切换镜像模式
4. 鼠标移动查看预览（黄色=可放置，红色=冲突）
5. 左键放置建筑
6. 选择"拆除"模式后左键移除
7. WASD 移动视角
8. 点击"重置"清空所有建筑

## 后续扩展方向

### 1. 3D 模型支持
```gdscript
# BUILDING_DATA 添加 model 字段
{"name": "炼器台", "size": Vector2i(1, 1), "model": "res://assets/models/lianqitai.glb", ...}

# _place_building 中加载
if data.model != "":
    var scene = load(data.model)
    var model = scene.instantiate()
    buildings_3d.add_child(model)
```

### 2. 建筑功能交互
- 点击建筑打开功能面板
- 丹炉 → 炼丹界面
- 炼器台 → 炼器界面
- 仓库 → 物品存储

### 3. 建筑升级系统
- 消耗资源升级建筑
- 提升效率/解锁功能

### 4. 地形系统
- 不同地形类型影响建造
- 需要平整土地才能建造

## 已知限制

1. 所有建筑必须是正方形占地（1×1、2×2、3×3）
2. 镜像翻转仅影响纹理 UV，不影响碰撞/占地
3. 无建筑旋转功能（正方形无需旋转）
4. 无建筑高度/层数系统

## 提交历史

| Commit | 描述 |
|---|---|
| `feat: week4 基地建设白盒原型 - 10x10网格+树灵气+建筑放置` | 初始版本 |
| `feat: week4 WASD相机平移 + 45°等距视角` | 视角控制 |
| `fix: WASD方向对齐45度等距视角` | 方向修正 |
| `feat: 多格建筑系统(1x1/1x3/2x2) + R键旋转 + footprint预览` | 多格建筑 |
| `feat: 建筑改用QuadMesh+billboard始终面向摄像机` | 2D精灵风格 |
| `feat: 炼器台使用zhanweifusucai.jpg纹理` | 纹理支持 |
| `refactor: 炼器台纹理改用png，删除原jpg文件` | 格式转换 |
| `fix: 启用材质透明度支持PNG透明背景` | 透明背景 |
| `refactor: 建筑占地统一为正方形(1x1/2x2)，炼器台改为1x1` | 正方形规则 |
| `refactor: R键改为镜像翻转(左右)，建筑统一正方形占地` | 镜像翻转 |

## 测试验证

- [x] 10×10 网格正确显示
- [x] 树核心 + 灵气环正确渲染
- [x] WASD 视角平移正常
- [x] 45° 等距视角正确
- [x] 建筑放置/移除正常
- [x] 多格建筑（2×2）占用正确
- [x] 灵气加成计算正确
- [x] 镜像翻转正常
- [x] PNG 透明背景正常
- [x] 冲突检测（重叠/边界/树位）正常

---

**原型状态：通过验证**
