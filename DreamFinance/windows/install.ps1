# Dream Finance 安裝：把檔案複製到使用者資料夾，建立桌面與開始功能表捷徑。不需要系統管理員權限。
param([switch]$Uninstall, [switch]$NoLaunch)
$ErrorActionPreference = 'Stop'

$target = Join-Path $env:LOCALAPPDATA 'DreamFinance'
$links = @(
    (Join-Path ([Environment]::GetFolderPath('Desktop')) 'Dream Finance.lnk'),
    (Join-Path ([Environment]::GetFolderPath('Programs')) 'Dream Finance.lnk')
)

if ($Uninstall) {
    foreach ($link in $links) { if (Test-Path $link) { Remove-Item $link } }
    if (Test-Path $target) { Remove-Item $target -Recurse }
    Write-Host '已解除安裝 Dream Finance。'
    exit 0
}

foreach ($name in 'DreamFinance.html', 'DreamFinance.ico') {
    if (-not (Test-Path (Join-Path $PSScriptRoot $name))) {
        Write-Host "找不到 $name。請先把 ZIP「全部解壓縮」，再執行 Install.cmd。"
        exit 1
    }
}

$edge = @(${env:ProgramFiles(x86)}, $env:ProgramFiles, $env:LOCALAPPDATA) |
    Where-Object { $_ } |
    ForEach-Object { Join-Path $_ 'Microsoft\Edge\Application\msedge.exe' } |
    Where-Object { Test-Path $_ } | Select-Object -First 1
if (-not $edge) {
    Write-Host '找不到 Microsoft Edge，請先安裝 Edge。'
    exit 1
}

New-Item -ItemType Directory -Force $target | Out-Null
Copy-Item (Join-Path $PSScriptRoot 'DreamFinance.html') $target -Force
Copy-Item (Join-Path $PSScriptRoot 'DreamFinance.ico') $target -Force

$url = ([Uri](Join-Path $target 'DreamFinance.html')).AbsoluteUri
$shell = New-Object -ComObject WScript.Shell
foreach ($link in $links) {
    $shortcut = $shell.CreateShortcut($link)
    $shortcut.TargetPath = $edge
    $shortcut.Arguments = "--app=`"$url`""
    $shortcut.IconLocation = (Join-Path $target 'DreamFinance.ico')
    $shortcut.Description = 'Dream Finance 股票分析'
    $shortcut.Save()
}

Write-Host '安裝完成！桌面上有「Dream Finance」圖示。'
if (-not $NoLaunch) { Start-Process $links[0] }
