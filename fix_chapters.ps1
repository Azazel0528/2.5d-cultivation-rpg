# 修正游戏策划文档的章节编号

$file = "游戏策划文档.md"
$content = Get-Content $file -Raw -Encoding UTF8

# 1. 删除重复的"## 4. 技术实现"章节及其 4.1、4.2 小节
$content = $content -replace "(?s)(- 偶尔有修仙者梦到\"8 个光点\"，但不知其含义\r?\n)\r?\n## 4\. 技术实现\r?\n\r?\n### 4\.1 引擎选择\r?\n\r?\n- \*\*Godot 引擎\*\*：开源、跨平台、适合 2\.5D 游戏开发\r?\n\r?\n### 4\.2 技术特点\r?\n\r?\n- \*\*2\.5D 渲染\*\*：使用 2D 精灵和 3D 效果结合\r?\n- \*\*物理系统\*\*：实现真实的弹道和碰撞\r?\n- \*\*AI 系统\*\*：敌人具有智能行为和战术\r?\n- \*\*网络系统\*\*：支持多人游戏\r?\n- \*\*音效系统\*\*：沉浸式的环境音效和战斗音效\r?\n\r?\n", "`$1`n"

# 2. 修正第 3 章内部编号
# 3.4 操作设计 → 3.3 操作设计
$content = $content -replace '### 3\.4 操作设计', '### 3.3 操作设计'
# 3.3 UI 系统设计 → 3.4 UI 系统设计
$content = $content -replace '### 3\.3 UI 系统设计', '### 3.4 UI 系统设计'
# 3.4.x (世界观相关) → 3.5.x
$content = $content -replace '#### 3\.4\.(\d+)', '#### 3.5.$1'
$content = $content -replace '### 3\.4\.(\d+)', '### 3.5.$1'

# 3. 修正重复的第 5、6、7、8 章 → 8、9、10、11 章
$content = $content -replace '\r?\n## 5\. 开发计划\r?\n', "`n## 8. 开发计划`n"
$content = $content -replace '\r?\n## 6\. 市场分析\r?\n', "`n## 9. 市场分析`n"
$content = $content -replace '\r?\n## 7\. 风险评估\r?\n', "`n## 10. 风险评估`n"
$content = $content -replace '\r?\n## 8\. 结语\r?\n', "`n## 11. 结语`n"

# 保存文件
Set-Content $file $content -Encoding UTF8 -NoNewline

Write-Host "章节编号修正完成！"
