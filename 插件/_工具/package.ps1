# 打包脚本：插件\jcLFG  ->  发布包\jcLFG-<版本>.zip
# zip 内根目录必须是 jcLFG/，玩家解压到 Interface\AddOns 就能直接用。
# 用法（在项目根执行）：
#   pwsh -File 插件\_工具\package.ps1
$ErrorActionPreference = 'Stop'

$addonRoot = Split-Path -Parent $PSScriptRoot          # ...\插件
$project   = Split-Path -Parent $addonRoot             # 项目根
$src       = Join-Path $addonRoot 'jcLFG'
$toc       = Join-Path $src 'jcLFG.toc'
if (-not (Test-Path $toc)) { throw "找不到 jcLFG.toc：$toc" }

$version = (Select-String -Path $toc -Pattern '^##\s*Version:\s*(.+)$').Matches[0].Groups[1].Value.Trim()
if (-not $version) { throw 'jcLFG.toc 里没有 ## Version: 行' }

$outDir = Join-Path $project '发布包'
New-Item -ItemType Directory -Force -Path $outDir | Out-Null
$zip = Join-Path $outDir "jcLFG-$version.zip"
if (Test-Path $zip) { Remove-Item $zip -Force }

# 只打客户端要加载的东西；仓库里的文档、工具、宣传图不进包
$tmp   = Join-Path $env:TEMP ("jclfg_pack_" + [guid]::NewGuid().ToString('N'))
$stage = Join-Path $tmp 'jcLFG'
New-Item -ItemType Directory -Force -Path $stage | Out-Null

try {
    Get-ChildItem -Path $src -Recurse -File |
        Where-Object { $_.Extension -in '.lua', '.toc', '.xml', '.png', '.tga', '.md' -or $_.Name -eq 'LICENSE' } |
        Where-Object { $_.Name -notlike '*.bak' } |
        ForEach-Object {
            $rel = $_.FullName.Substring($src.Length + 1)
            $dst = Join-Path $stage $rel
            New-Item -ItemType Directory -Force -Path (Split-Path -Parent $dst) | Out-Null
            Copy-Item $_.FullName $dst
        }
    Compress-Archive -Path $stage -DestinationPath $zip -CompressionLevel Optimal
} finally {
    if (Test-Path $tmp) { Remove-Item $tmp -Recurse -Force }
}

Write-Host ("版本 {0}，已打包 -> {1}" -f $version, $zip)
Write-Host ("大小：{0:N1} KB" -f ((Get-Item $zip).Length / 1KB))
