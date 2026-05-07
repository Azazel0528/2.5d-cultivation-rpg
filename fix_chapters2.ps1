$file = "游戏策划文档.md"
$lines = Get-Content $file -Encoding UTF8
$output = @()
$skipMode = $false
$skipCount = 0

for ($i = 0; $i -lt $lines.Count; $i++) {
    $line = $lines[$i]
    
    # 检测是否到达需要删除的重复第 4 章（3896 行，索引 3895）
    if ($i -eq 3895 -and $line -eq "") {
        # 跳过空行
        continue
    }
    if ($i -eq 3896 -and $line -eq "## 4. 技术实现") {
        # 跳过重复的章节标题
        continue
    }
    if ($i -eq 3897 -and $line -eq "") {
        # 跳过空行
        continue
    }
    if ($i -ge 3898 -and $i -le 3899 -and $line -match "^### 4\.[12] ") {
        # 跳过 4.1 和 4.2 章节标题
        continue
    }
    if ($i -ge 3900 -and $i -le 3901 -and $line -eq "") {
        # 跳过空行
        continue
    }
    if ($i -ge 3902 -and $i -le 3903 -and $line -match "^\- \*\*") {
        # 跳过 4.1 引擎选择的内容
        continue
    }
    if ($i -ge 3904 -and $i -le 3910 -and ($line -eq "" -or $line -match "^- \*\*")) {
        # 跳过 4.2 技术特点的内容
        continue
    }
    
    $output += $line
}

$output | Set-Content $file -Encoding UTF8
Write-Host "完成！已删除重复的第 4 章内容"
