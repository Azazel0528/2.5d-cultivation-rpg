# 炼丹系统技术验证文档

**目的**：验证《药剂工艺》式炼丹地图系统的技术可行性  
**更新日期**：2026-04-27  
**难度评估**：⭐⭐（中等，6-8 周完成）

---

## 一、核心架构

### 1.1 系统组成

```gdscript
# 炼丹系统架构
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

## 二、核心代码实现

### 2.1 地图系统（核心）

```gdscript
# scripts/production/alchemy_map.gd
class_name AlchemyMap extends Node2D

# 信号
signal pill_position_changed(new_pos: Vector2)
signal entered_quality_zone(zone_name: String, quality: int)
signal entered_element_zone(element: String)
signal entered_wen_zone(wen_count: int)

# 核心数据
@export var pill_position: Vector2 = Vector2.ZERO
@export var drawn_path: PackedVector2Array = []
@export var visible_area: Array[Vector2] = []

# 区域数据（配置化，可从 JSON 加载）
@export var quality_zones: Dictionary = {}
@export var wu_xing_zones: Dictionary = {}
@export var pill_wen_zones: Dictionary = {}

# 状态
var current_quality: int = 1
var current_elements: Array[String] = []
var current_wen: int = 0

func _ready():
    _load_zone_data()
    _initialize_map()

# 加载区域数据（从配置文件）
func _load_zone_data():
    # 品阶区域
    quality_zones = {
        "凡品区": {"center": Vector2(0, 0), "radius": 100, "quality": 1, "color": Color.WHITE},
        "良品区": {"center": Vector2(150, -100), "radius": 80, "quality": 2, "color": Color.GREEN},
        "极品区": {"center": Vector2(300, -200), "radius": 60, "quality": 3, "color": Color.BLUE},
        "仙品区": {"center": Vector2(500, -300), "radius": 40, "quality": 4, "color": Color.PURPLE},
        "神品区": {"center": Vector2(800, -400), "radius": 30, "quality": 5, "color": Color.GOLD, "hidden": true}
    }
    
    # 五行区域
    wu_xing_zones = {
        "金属性区": {"center": Vector2(200, 0), "radius": 80, "element": "GOLD", "symbol": "⚪"},
        "木属性区": {"center": Vector2(0, 200), "radius": 80, "element": "WOOD", "symbol": "🌳"},
        "水属性区": {"center": Vector2(-200, 0), "radius": 80, "element": "WATER", "symbol": "💧"},
        "火属性区": {"center": Vector2(0, -200), "radius": 80, "element": "FIRE", "symbol": "🔥"},
        "土属性区": {"center": Vector2(0, 0), "radius": 50, "element": "EARTH", "symbol": "⛰️"}
    }
    
    # 丹纹区域
    pill_wen_zones = {
        "一纹区": {"radius": 100, "wen_count": 1},
        "三纹区": {"radius": 60, "wen_count": 3},
        "六纹区": {"radius": 40, "wen_count": 6},
        "九纹区": {"radius": 20, "wen_count": 9, "hidden": true}
    }

# 初始化地图
func _initialize_map():
    visible_area = []
    reveal_area(Vector2.ZERO, 100)  # 初始视野

# 添加药材路径
func add_herb_path(herb_path_data: Array[Vector2]):
    var start_point = pill_position
    
    for segment in herb_path_data:
        var new_point = start_point + segment
        drawn_path.append(new_point)
        start_point = new_point
    
    # 更新路径显示
    _update_path_visual()

# 药水瓶移动（导航）
func move_pill(speed: float = 10.0):
    if drawn_path.is_empty():
        return
    
    for target in drawn_path:
        while pill_position.distance_to(target) > 1.0:
            # 平滑移动
            pill_position = pill_position.move_toward(target, speed)
            
            # 检测进入新区域
            _check_zone_enter()
            
            # 更新视野
            reveal_area(pill_position, 50)
            
            # 更新 UI
            pill_position_changed.emit(pill_position)
            
            await get_tree().process_frame

# 检测进入区域
func _check_zone_enter():
    # 品阶区域检测
    for zone_name in quality_zones:
        var zone = quality_zones[zone_name]
        if pill_position.distance_to(zone.center) <= zone.radius:
            if current_quality != zone.quality:
                current_quality = zone.quality
                entered_quality_zone.emit(zone_name, zone.quality)
    
    # 五行区域检测
    for zone_name in wu_xing_zones:
        var zone = wu_xing_zones[zone_name]
        if pill_position.distance_to(zone.center) <= zone.radius:
            if not zone.element in current_elements:
                current_elements.append(zone.element)
                entered_element_zone.emit(zone.element)
    
    # 丹纹区域检测
    for zone_name in pill_wen_zones:
        var zone = pill_wen_zones[zone_name]
        if pill_position.distance_to(Vector2.ZERO) <= zone.radius:
            if current_wen < zone.wen_count:
                current_wen = zone.wen_count
                entered_wen_zone.emit(zone.wen_count)

# 更新视野（战争迷雾）
func reveal_area(center: Vector2, radius: float):
    # 简化实现：添加圆形区域到可见区域
    visible_area.append(center)
    # TODO: 实现更复杂的视野融合算法

# 获取最终结果
func get_pill_quality() -> Dictionary:
    return {
        "quality": current_quality,
        "elements": current_elements.duplicate(),
        "wen_count": current_wen,
        "bonus": _calculate_bonus()
    }

func _calculate_bonus() -> float:
    # 根据路径长度、工具使用等计算额外加成
    var bonus = 0.0
    bonus += min(drawn_path.size() * 0.01, 0.5)  # 路径越长加成越高（上限 50%）
    return bonus
```

---

### 2.2 药材路径系统

```gdscript
# scripts/production/herb_path_system.gd
class_name HerbPathSystem extends Node

# 药材路径数据（从 JSON 配置加载）
var herb_paths: Dictionary = {}

func _ready():
    _load_herb_data()

# 加载药材数据
func _load_herb_data():
    herb_paths = {
        "火灵草": {
            "path": [
                Vector2(0, -40),
                Vector2(10, -30),
                Vector2(0, -20)
            ],
            "total_length": 90,
            "element": "FIRE",
            "quality_bonus": 1
        },
        "金精果": {
            "path": [
                Vector2(40, -20),
                Vector2(30, -30),
                Vector2(20, -20)
            ],
            "total_length": 90,
            "element": "GOLD",
            "quality_bonus": 1
        }
        # ... 更多药材
    }

# 获取药材路径
func get_herb_path(herb_name: String) -> Array[Vector2]:
    if herb_name in herb_paths:
        return herb_paths[herb_name]["path"]
    return []

# 获取药材属性
func get_herb_element(herb_name: String) -> String:
    if herb_name in herb_paths:
        return herb_paths[herb_name]["element"]
    return ""

# 验证路径合法性
func validate_path(herb_name: String, current_pos: Vector2, map_size: Vector2) -> bool:
    var path = get_herb_path(herb_name)
    var test_pos = current_pos
    
    for segment in path:
        test_pos += segment
        # 检查是否超出地图
        if test_pos.x < -map_size.x or test_pos.x > map_size.x or \
           test_pos.y < -map_size.y or test_pos.y > map_size.y:
            return false
    
    return true
```

---

### 2.3 工具系统

```gdscript
# scripts/production/alchemy_tools.gd
class_name AlchemyTools extends Node

signal tool_used(tool_name: String)
signal tool_on_cooldown(tool_name: String, cooldown_left: float)

var tools: Dictionary = {}
var cooldowns: Dictionary = {}

func _ready():
    _initialize_tools()

func _initialize_tools():
    tools = {
        "玉勺": {
            "effect": _pull_back,
            "strength": 30.0,
            "cooldown": 5.0,
            "max_uses": 3,
            "current_uses": 0
        },
        "风袋": {
            "effect": _push_direction,
            "strength": 50.0,
            "cooldown": 8.0,
            "max_uses": 2,
            "current_uses": 0
        },
        "丹火": {
            "effect": _activate_whirlpool,
            "rotation": 90.0,
            "cooldown": 10.0,
            "max_uses": 1,
            "current_uses": 0
        },
        "灵识": {
            "effect": _expand_vision,
            "radius_bonus": 0.5,
            "duration": 10.0,
            "cooldown": 15.0,
            "max_uses": 999,
            "current_uses": 0
        }
    }

# 使用工具
func use_tool(tool_name: String, alchemy_map: AlchemyMap, direction: Vector2 = Vector2.ZERO) -> bool:
    if not tool_name in tools:
        return false
    
    var tool = tools[tool_name]
    
    # 检查冷却
    if tool_name in cooldowns and cooldowns[tool_name] > 0:
        return false
    
    # 检查使用次数
    if tool.current_uses >= tool.max_uses:
        return false
    
    # 执行效果
    tool.effect.call(alchemy_map, direction, tool)
    tool.current_uses += 1
    
    # 触发冷却
    start_cooldown(tool_name)
    
    tool_used.emit(tool_name)
    return true

# 工具效果实现
func _pull_back(alchemy_map: AlchemyMap, _dir: Vector2, tool: Dictionary):
    var direction = (Vector2.ZERO - alchemy_map.pill_position).normalized()
    alchemy_map.pill_position += direction * tool.strength

func _push_direction(alchemy_map: AlchemyMap, dir: Vector2, tool: Dictionary):
    if dir == Vector2.ZERO:
        dir = Vector2.RIGHT  # 默认向右
    alchemy_map.pill_position += dir.normalized() * tool.strength

func _activate_whirlpool(alchemy_map: AlchemyMap, _dir: Vector2, tool: Dictionary):
    var rotated_pos = alchemy_map.pill_position.rotated(deg_to_rad(tool.rotation))
    alchemy_map.pill_position = rotated_pos

func _expand_vision(alchemy_map: AlchemyMap, _dir: Vector2, tool: Dictionary):
    # 临时扩大视野
    alchemy_map.reveal_area(alchemy_map.pill_position, 100 * (1 + tool.radius_bonus))
    # TODO: 10 秒后恢复

# 冷却管理
func start_cooldown(tool_name: String):
    cooldowns[tool_name] = tools[tool_name].cooldown
    _start_cooldown_timer(tool_name)

func _start_cooldown_timer(tool_name: String):
    var cooldown_time = cooldowns[tool_name]
    while cooldown_time > 0:
        await get_tree().create_timer(1.0).timeout
        cooldown_time -= 1.0
        cooldowns[tool_name] = cooldown_time
        tool_on_cooldown.emit(tool_name, cooldown_time)
    
    cooldowns.erase(tool_name)
```

---

### 2.4 结果计算器

```gdscript
# scripts/production/pill_quality_calculator.gd
class_name PillQualityCalculator extends Node

# 计算最终品质
func calculate_pill_quality(alchemy_map: AlchemyMap) -> Dictionary:
    var result = {
        "quality": 1,
        "quality_name": "凡品",
        "elements": [],
        "wen_count": 0,
        "bonus_multiplier": 1.0,
        "pill_name": "",
        "description": ""
    }
    
    # 1. 品阶判定
    result.quality = alchemy_map.current_quality
    result.quality_name = _get_quality_name(result.quality)
    
    # 2. 属性判定
    result.elements = alchemy_map.current_elements
    
    # 3. 丹纹判定
    result.wen_count = alchemy_map.current_wen
    
    # 4. 加成计算
    result.bonus_multiplier = 1.0 + (result.quality - 1) * 0.5  # 每品阶 +50%
    result.bonus_multiplier += result.wen_count * 0.1  # 每纹 +10%
    result.bonus_multiplier += alchemy_map.drawn_path.size() * 0.01  # 路径长度加成
    
    # 5. 生成丹药名称
    result.pill_name = _generate_pill_name(result)
    result.description = _generate_description(result)
    
    return result

func _get_quality_name(quality: int) -> String:
    var names = ["凡品", "良品", "极品", "仙品", "神品"]
    if quality >= 1 and quality <= 5:
        return names[quality - 1]
    return "凡品"

func _generate_pill_name(result: Dictionary) -> String:
    var name_parts = []
    
    # 品阶前缀
    name_parts.append(result.quality_name)
    
    # 丹纹前缀
    if result.wen_count > 0:
        var wen_names = ["", "一纹", "二纹", "三纹", "四纹", "五纹", "六纹", "七纹", "八纹", "九纹"]
        name_parts.append(wen_names[result.wen_count])
    
    # 属性
    if result.elements.size() == 1:
        name_parts.append(result.elements[0])
    elif result.elements.size() >= 2:
        name_parts.append("五行")  # 多属性称为五行
    
    name_parts.append("丹")
    
    return "".join(name_parts)

func _generate_description(result: Dictionary) -> String:
    var desc = "%s品质的丹药" % result.quality_name
    
    if result.elements.size() > 0:
        desc += "，蕴含%s力量" % ",".join(result.elements)
    
    if result.wen_count > 0:
        desc += "，带有%d道丹纹" % result.wen_count
    
    desc += "，效果提升%.0f%%" % ((result.bonus_multiplier - 1) * 100)
    
    return desc
```

---

## 三、技术难点与解决方案

### 3.1 难点 1：路径绘制与连接

**问题**：如何确保多条药材路径首尾相连？

**解决方案**：
```gdscript
func add_herb_path_seamless(new_path: Array[Vector2]):
    var start_point = drawn_path[-1] if drawn_path.size() > 0 else Vector2.ZERO
    
    for segment in new_path:
        var absolute_point = start_point + segment
        drawn_path.append(absolute_point)
        start_point = absolute_point
```

**验证**：✅ 简单向量加法，无技术障碍

---

### 3.2 难点 2：区域检测性能

**问题**：每帧检测多个圆形区域碰撞，是否会影响性能？

**解决方案**：
```gdscript
# 优化 1：只检测附近的区域
func _check_zone_enter_optimized():
    var nearby_zones = _get_nearby_zones(pill_position, search_radius=200)
    
    for zone in nearby_zones:
        # 只检测附近区域，减少计算量
        if pill_position.distance_to(zone.center) <= zone.radius:
            _on_zone_enter(zone)

# 优化 2：使用 Godot 的 Area2D
# 可以用 Area2D 代替手动距离检测
```

**验证**：✅ 区域数量<20，性能无压力

---

### 3.3 难点 3：战争迷雾实现

**问题**：如何实现平滑的视野探索效果？

**解决方案**：
```gdscript
# 方案 A：简化版（推荐）
# 使用圆形区域叠加，不追求完美融合
func reveal_area_simple(center: Vector2, radius: float):
    visible_areas.append({"center": center, "radius": radius})

# 方案 B：使用 Godot 的 Light2D + Shadow2D
# 更真实的光照效果，但性能开销大

# 方案 C：使用 Shader
# 自定义 Shader 实现视野融合，效果最好
```

**验证**：✅ 简化版足够使用，后期可升级

---

### 3.4 难点 4：工具使用策略

**问题**：如何平衡工具强度，避免过于 OP？

**解决方案**：
```gdscript
# 平衡设计：
var tool_balance = {
    "玉勺": {"strength": 30, "cooldown": 5, "max_uses": 3},  # 弱，但次数多
    "风袋": {"strength": 50, "cooldown": 8, "max_uses": 2},  # 中等
    "丹火": {"strength": 90, "cooldown": 10, "max_uses": 1}  # 强，但只能用 1 次
}

# 每炉丹有总使用次数限制
var total_tool_uses_per_pill = 5  # 一炉丹最多用 5 次工具
```

**验证**：✅ 通过数值调整可平衡

---

## 四、开发计划

### 第 1 周：核心框架
- [ ] AlchemyMap 基础类
- [ ] 区域数据加载
- [ ] 药水瓶移动逻辑
- [ ] 基础 UI（地图显示）

### 第 2 周：路径系统
- [ ] HerbPathSystem 类
- [ ] 20 种基础药材路径
- [ ] 路径绘制与连接
- [ ] 路径验证

### 第 3 周：工具系统
- [ ] AlchemyTools 类
- [ ] 4 种基础工具
- [ ] 冷却管理
- [ ] 使用次数限制

### 第 4 周：结果计算
- [ ] PillQualityCalculator 类
- [ ] 品阶/属性/丹纹判定
- [ ] 丹药名称生成
- [ ] 平衡性测试

### 第 5 周：视觉反馈
- [ ] 路径显示（虚线）
- [ ] 区域光效
- [ ] 药水瓶动画
- [ ] 工具使用特效

### 第 6 周：内容填充
- [ ] 30 个基础丹方
- [ ] 50+ 药材路径
- [ ] 新手引导
- [ ] Bug 修复

---

## 五、技术可行性结论

### 难度评估：⭐⭐（中等）

**技术风险**：低
- 无复杂物理模拟
- 无高性能要求
- Godot 原生功能足够

**工作量**：6 周（1 人）
- 核心逻辑：2 周
- 内容填充：2 周
- 视觉反馈：2 周

**玩家体验**：⭐⭐⭐⭐⭐
- 策略深度高
- 重复可玩性强
- 与五行系统完美融合

**推荐指数**：✅ **强烈推荐**

---

## 六、下一步行动

1. **创建原型**（1 周）
   - 实现 AlchemyMap 基础功能
   - 测试路径绘制和导航
   - 验证区域检测

2. **内容设计**（并行）
   - 设计 50+ 药材路径
   - 设计 30 个丹方
   - 设计区域布局

3. **视觉实现**（第 2 周开始）
   - 地图 UI 设计
   - 路径显示效果
   - 区域光效

4. **平衡测试**（第 4 周开始）
   - 测试各品阶达成难度
   - 调整工具数值
   - 优化丹方设计

---

**文档版本**: v1.0  
**最后更新**: 2026-04-27  
**维护者**: 开发团队
