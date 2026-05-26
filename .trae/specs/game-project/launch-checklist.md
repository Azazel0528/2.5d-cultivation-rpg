# 项目启动清单 v2.0

**更新日期**: 2026-05-27  
**状态**: 准备就绪

---

## 文档准备

| 文档 | 状态 | 说明 |
|------|------|------|
| 产品需求文档 (spec.md) | ✅ v2.0 | 元素施法 + 法器流派 + 搜打撤 |
| 技术规范文档 (technical-spec.md) | ✅ v2.0 | Command→GameState 三层架构 |
| 开发任务清单 (tasks.md) | ✅ v2.0 | 243 小时 / 4 阶段 |
| 核心游戏循环 (core-game-loop.md) | ✅ v2.0 | 搜打撤 + 基地 + Build |
| 数值平衡 (numerical-spec.md) | ✅ v2.0 | 60+ 法术伤害 + 成长曲线 |
| 开发优先级 (development-priority.md) | ✅ v2.0 | P0/P1/P2 分阶段 |
| 技术风险记录 (p0-issues-resolved.md) | ✅ v2.0 | ADR 架构决策 |
| 技术补充 (technical-supplements.md) | ✅ v2.0 | 输入映射 + 目录结构 + 数据结构 |
| 炼金技术验证 (alchemy-system-tech-spec.md) | ✅ 保留 | 475 行白盒原型已验证 |
| 游戏策划文档 | ✅ v2.0 | 4391 行完整设计 |
| 法术系统文档 | ✅ v1.0 | 60+ 法术数据 |

---

## 架构规则（记忆系统）

| 规则 | 文件 |
|------|------|
| Command→GameState 三层架构 | godot-command-gamestate-pattern.md |
| SignalBus + Resource + 目录 + 存档 | godot-project-architecture.md |
| Git 提交规则 | git-commit-rules.md |
| Godot Headless 语法检查 | godot-headless-check.md |

---

## 开发环境

- [x] Godot 4.6.1 已安装
- [x] Git 已配置
- [x] 项目目录: `C:\Users\84188\Desktop\Godot\2.5dfushijiaotakefu`
- [x] 现有原型: 炼金 (week2)、驱散 (week5)、背包 (已完成)
- [ ] 旧法术拼接原型 (week1) 待替换为 1-5→Q 系统

---

## 第一步：创建 Autoload 骨架

1. 在 Godot 中创建 `autoload/` 目录
2. 创建四个核心单例：GameState, SignalBus, CommandExecutor, ResourceDB
3. 配置 `project.godot` 输入映射（参考 technical-supplements.md）
4. 创建目录树（scripts/systems/...）

## 第二步：实现最小闭环

Task 1.3-1.9: 玩家移动 → 元素施法 → 基础法术 → 敌人 → 拾取

## 第三步：运行 Headless 检查

```bash
"$GODOT" --headless --check-only --quit --path "."
```
