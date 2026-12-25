#Requires -Version 7
<#
.SYNOPSIS
  把视频注入 unsigned ipa，重新打包成可交给 Sideloadly 签名的完整 ipa。

.DESCRIPTION
  流程：解包 → 删掉旧 _CodeSignature（若存在）→ 往 Payload/*.app 根目录拷 mp4
        → 校验数量 → 重新 zip（视频不重复压缩）→ 校验结构 → 清理临时目录。

  重要：注入必须在签名之前。签名过的包再改内容，签名会失效。

.EXAMPLE
  .\pack-ipa.ps1 -IpaPath "C:\Users\makai\Desktop\NaiwaGallery-unsigned.ipa"
#>
param(
    [Parameter(Mandatory = $true)][string]$IpaPath,
    [string]$VideoDir = 'C:\Users\makai\Desktop\新建文件夹\Payload\naiwa.app',
    [string]$OutIpa
)

$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.IO.Compression.FileSystem

if (-not (Test-Path -LiteralPath $IpaPath)) { throw "找不到 ipa: $IpaPath" }
if (-not (Test-Path -LiteralPath $VideoDir)) { throw "找不到视频目录: $VideoDir" }

if (-not $OutIpa) {
    $dir = Split-Path -Parent (Resolve-Path -LiteralPath $IpaPath).Path
    $OutIpa = Join-Path $dir 'NaiwaGallery-full.ipa'
}

$tmp = Join-Path $env:TEMP ('ipa-pack-' + [Guid]::NewGuid().ToString('N').Substring(0, 8))
New-Item -ItemType Directory -Path $tmp -Force | Out-Null

try {
    Write-Host "[1/5] 解包 ipa ..." -ForegroundColor Cyan
    Expand-Archive -LiteralPath $IpaPath -DestinationPath $tmp -Force

    $payload = Join-Path $tmp 'Payload'
    if (-not (Test-Path -LiteralPath $payload)) { throw "解包结果里没有 Payload 目录" }

    $appDir = Get-ChildItem -LiteralPath $payload -Directory -Filter '*.app' | Select-Object -First 1
    if (-not $appDir) { throw "Payload 里没有 .app" }
    $app = $appDir.FullName
    Write-Host "      app = $app"

    $sig = Join-Path $app '_CodeSignature'
    if (Test-Path -LiteralPath $sig) {
        Remove-Item -LiteralPath $sig -Recurse -Force
        Write-Host "      已移除旧签名 _CodeSignature（之后必须重签）" -ForegroundColor Yellow
    }

    Write-Host "[2/5] 注入视频 ..." -ForegroundColor Cyan
    $src = Get-ChildItem -LiteralPath $VideoDir -Filter '*.mp4'
    Write-Host "      源视频: $($src.Count) 个"
    foreach ($f in $src) {
        Copy-Item -LiteralPath $f.FullName -Destination (Join-Path $app $f.Name) -Force
    }

    Write-Host "[3/5] 校验 bundle ..." -ForegroundColor Cyan
    $inApp = Get-ChildItem -LiteralPath $app -Filter '*.mp4'
    $car = Test-Path -LiteralPath (Join-Path $app 'naiwa.car')
    $idx = Test-Path -LiteralPath (Join-Path $app 'assets_index.json')
    $bin = Get-ChildItem -LiteralPath $app -File | Where-Object { $_.Name -notmatch '\.(mp4|json|plist|car)$' } | Select-Object -First 1
    Write-Host "      mp4: $($inApp.Count) / naiwa.car: $car / assets_index.json: $idx / 主程序: $([bool]$bin)"
    if ($inApp.Count -eq 0) { throw "视频没拷进去" }

    Write-Host "[4/5] 重新打包（mp4 不再压缩，速度优先）..." -ForegroundColor Cyan
    if (Test-Path -LiteralPath $OutIpa) { Remove-Item -LiteralPath $OutIpa -Force }
    [IO.Compression.ZipFile]::CreateFromDirectory(
        $tmp, $OutIpa, [IO.Compression.CompressionLevel]::NoCompression, $false)

    Write-Host "[5/5] 校验产出 ..." -ForegroundColor Cyan
    $mb = [math]::Round((Get-Item -LiteralPath $OutIpa).Length / 1MB, 1)
    $zip = [IO.Compression.ZipFile]::OpenRead($OutIpa)
    try {
        $entries = $zip.Entries
        $nMp4 = @($entries | Where-Object { $_.FullName -match '^Payload/.*\.app/.*\.mp4$' }).Count
        $nBin = @($entries | Where-Object { $_.FullName -match '^Payload/.*\.app/NaiwaGallery$' }).Count
        $nTop = @($entries | Where-Object { $_.FullName -notlike 'Payload/*' }).Count
        Write-Host "      条目 $($entries.Count) 个 / mp4 $nMp4 个 / 主程序 $nBin 个 / Payload 外的杂项 $nTop 个"
    }
    finally { $zip.Dispose() }

    Write-Host ""
    Write-Host "完成: $OutIpa  ($mb MB)" -ForegroundColor Green
    Write-Host "下一步: 把这个 ipa 丢进 Sideloadly 签名安装。" -ForegroundColor Green
    $OutIpa
}
finally {
    if (Test-Path -LiteralPath $tmp) { Remove-Item -LiteralPath $tmp -Recurse -Force -ErrorAction SilentlyContinue }
}
