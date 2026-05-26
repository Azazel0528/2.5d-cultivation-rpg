# 背包系统 Handoff

## 架构概览

```
Data Layer (纯数据)              UI Layer (渲染/交互)
─────────────────────           ─────────────────────
ItemDef        (Resource)       GridPanel       (Control)
PlacedItem     (Resource)       DragOverlay     (Control)
GridInventory  (Resource)       ContainerWindow (Panel)
ItemFilter     (Resource)
ItemDatabase   (RefCounted)

Autoload:
  InventoryManager  → 持有 player_backpack / stash 两个根 GridInventory
  ScriptEventBus    → 全局事件总线（背包系统暂未接入）
```

## 核心数据流

```
ItemDef(.tres) ──place()──→ PlacedItem ──写入──→ GridInventory.grid_data[]
                                   │
                                   └── nested_inventory: GridInventory (容器物品)
```

- **ItemDef**: 物品模板（尺寸、标签、最大堆叠、容器尺寸等），不可变
- **PlacedItem**: 物品实例（坐标、旋转、数量、nested_inventory），有唯一 `instance_uid`
- **GridInventory**: 网格数据模型，`grid_data[]` 一维数组索引格子，`placed_items[]` 存物品列表

## GridInventory 核心 API

| 方法 | 说明 |
|---|---|
| `can_place(def, x, y, rotated, ignore_item)` | 检查能否放置（边界 + 过滤标签 + 格子占用） |
| `place(def, x, y, rotated, quantity)` | 放置物品，容器物品自动初始化 nested_inventory |
| `remove(placed_item)` | 移除物品 |
| `move_item_within(item, x, y, rotated)` | 同网格内移动/旋转 |
| `move_item_between(from, to, item, x, y, rotated)` | 跨网格移动（含循环检测 + 嵌套深度检查） |
| `find_any_space(def)` | 扫描查找第一个可用空位，返回 `{x, y, rotated}` |
| `add_item(def, x, y, rotated, qty)` | 智能放入：先合并已有堆叠，剩余新建格子 |
| `get_stack_merge_target(def, x, y, source)` | 检查 (x,y) 是否有可合并的同类型堆叠 |
| `merge_stacks(source, target)` | 合并两个堆叠，source 耗尽则 remove |
| `split_stack(item, amount)` | 拆分堆叠，自动找空位放置新物品 |
| `auto_sort()` | 按面积降序重排所有物品 |
| `begin_batch()` / `end_batch()` | 批量操作抑制信号 |
| `to_dict()` / `from_dict(d, item_db)` | 序列化/反序列化 |

## 拖拽架构

```
按下左键 → _start_drag()
  ├── 创建 DragOverlay（全屏浮层，MOUSE_FILTER_IGNORE）
  ├── _drag_offset = Vector2(cell_size/2, cell_size/2)  // 鼠标锚定在左上角格中心
  └── _drag_target_panel = self

移动鼠标 → _handle_mouse_motion()
  ├── _find_panel_at() 检测鼠标在哪个 GridPanel 上（遍历 "grid_panels" group）
  ├── 同面板：anchor = local_mouse - _drag_offset → snap = _cell_at(anchor)
  ├── 跨面板：snap = _cell_at(local_mouse) - (ew/2, eh/2)  // 居中
  ├── 检测 get_stack_merge_target() → 绿色合并高亮
  └── 检测 can_place() → 绿/红预览

按 R → 旋转物品

松开左键 → _commit_drag()
  ├── 合并模式 → merge_stacks() 或直接操作 quantity
  ├── 跨网格 → move_item_between()
  └── 同网格 → move_item_within()
```

## 堆叠/合并/拆分

- `ItemDef.max_stack = 1` 表示不可堆叠
- **Shift+左键** 堆叠物品 → 拆出 `ceil(qty/2)` 并自动开始拖拽
- **拖到同类堆叠上** → 绿色高亮 + "合并" 标签 → 松手合并
- 跨网格合并：直接操作 `target.quantity += amount`，source 耗尽则 `remove(source)`

## 容器/嵌套

- `ItemDef.is_container = true` → 放置时自动创建 `nested_inventory`
- `nested_inventory.nesting_depth = parent.nesting_depth + 1`
- `allowed_child_tags` → 嵌套网格的 `filter_tags`（限制能放入的物品类型）
- **双击容器物品** → 弹出 `ContainerWindow`（可拖动的子面板）
- 跨网格移动有循环检测 + 嵌套深度上限（默认 3）

## 标签底色

`GridPanel._TAG_COLORS` 字典，按物品首个 `filter_tags` 匹配：

| 标签 | 颜色 |
|---|---|
| medical | 红 |
| ammo | 金 |
| container | 棕 |
| weapon | 钢蓝 |
| consumable | 绿 |
| food | 橙 |
| herb | 紫 |
| currency | 黄 |
| magic | 紫 |
| armor/equipment/tool | 灰 |
| cultivation | 青灰 |
| formation | 深蓝 |

无匹配标签时用 `hash(item_id) % 3` 选灰度色。

## 信号

**GridInventory:**
- `item_placed(item, x, y)` / `item_removed(item, x, y)` / `item_moved(item, from_x, from_y, to_x, to_y)`
- `inventory_changed()` — 每次变更后触发（batch 模式抑制）
- `item_overflow(item)` — auto_sort 放不下的物品

**GridPanel:**
- `item_pressed(item)` / `item_double_pressed(item)`
- `drag_started(item)` / `drag_completed(item, from_grid, to_grid, to_x, to_y, rotated)`

GridPanel 的 `grid_inventory` setter 自动连 `inventory_changed → queue_redraw()`。

## 已知问题

1. **`_commit_drag()` 410行** `source_grid` 变量三元表达式三个分支都返回 `grid_inventory`，无实际作用
2. **跨网格合并耗尽 source 时** 双重触发 `inventory_changed`（`remove()` 一次 + 显式 emit 一次）
3. **`merge_stacks()` 的 `remove()` 不检查 `_suppress_signals`**，batch 模式下仍会发信号
4. **ContainerWindow 拖拽后不限制在视口内**
5. **`DragOverlay.size = get_parent().size`** 假设父容器是全屏，非全屏场景下可能偏移
6. **`from_dict()` 需要 item_db 字典**，传空则所有物品静默丢失
7. **`find_any_space()` 每次从 (0,0) 扫描**，大网格可能慢
8. **右键信号 `item_right_pressed` 已定义但无实现**

## 文件清单

```
scripts/inventory/
  grid_inventory.gd        — 网格数据模型
  placed_item.gd            — 物品实例
  item_def.gd               — 物品模板定义
  item_database.gd          — JSON→ItemDef 加载器
  item_filter.gd            — 过滤规则（独立工具）
  test_inventory.gd         — 单元测试脚本
  ui/
    grid_panel.gd           — 网格 UI 面板（渲染+拖拽）
    drag_overlay.gd         — 拖拽浮层
    container_window.gd     — 容器弹窗
    test_grid_panel.gd      — 测试场景脚本

scripts/autoload/
  inventory_manager.gd      — 全局背包/仓库持有者

resources/items/
  items.json                — 物品数据
  *.tres                     — 各物品 ItemDef 资源文件

scenes/ui/
  test_grid_panel.tscn      — 背包测试场景
```
