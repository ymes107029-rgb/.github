# 開啟 Dream Finance，並下載台股重大訊息公告（瀏覽器無法直接向證交所、櫃買中心讀取）。
param([switch]$NoOpen)
$ErrorActionPreference = 'Stop'
[Net.ServicePointManager]::SecurityProtocol = [Net.ServicePointManager]::SecurityProtocol -bor [Net.SecurityProtocolType]::Tls12
$ProgressPreference = 'SilentlyContinue'

if (-not $NoOpen) {
    $url = ([Uri](Join-Path $PSScriptRoot 'DreamFinance.html')).AbsoluteUri
    $edge = (Get-Content (Join-Path $PSScriptRoot 'edge.txt') -Encoding UTF8 -TotalCount 1)
    Start-Process $edge -ArgumentList "--app=`"$url`""
}

function Get-Field($row, [string[]]$names) {
    foreach ($p in $row.PSObject.Properties) {
        if ($names -contains $p.Name.Trim()) { return ([string]$p.Value).Trim() }
    }
    return ''
}

function ConvertFrom-RocDate([string]$text) {
    if ($text -notmatch '^(\d{2,3})(\d{2})(\d{2})$') { return '' }
    return '{0:D4}-{1}-{2}' -f ([int]$Matches[1] + 1911), $Matches[2], $Matches[3]
}

function Get-Announcements([string]$address, [string]$market) {
    $response = Invoke-WebRequest -Uri $address -UseBasicParsing -TimeoutSec 40 -Headers @{ Accept = 'application/json' }
    # 明確以 UTF-8 解碼，避免中文亂碼
    $json = [Text.Encoding]::UTF8.GetString($response.RawContentStream.ToArray()).TrimStart([char]0xFEFF)
    $rows = ConvertFrom-Json $json
    foreach ($row in $rows) {
        $code = Get-Field $row '公司代號', 'SecuritiesCompanyCode'
        $title = Get-Field $row '主旨'
        $date = ConvertFrom-RocDate (Get-Field $row '發言日期')
        if (-not ($code -and $title -and $date)) { continue }
        $time = (Get-Field $row '發言時間').PadLeft(6, '0')
        [pscustomobject]@{
            market = $market; code = $code; name = (Get-Field $row '公司名稱', 'CompanyName'); title = $title
            date = $date; time = $time.Substring(0, 2) + ':' + $time.Substring(2, 2); detail = (Get-Field $row '說明')
        }
    }
}

$file = Join-Path $PSScriptRoot 'announcements.js'
$items = @()
if (Test-Path $file) {
    try {
        $old = [IO.File]::ReadAllText($file) -replace '^window\.DF_ANNOUNCEMENTS=', '' -replace ';\s*$', ''
        $items = @((ConvertFrom-Json $old).items)
    } catch { $items = @() }
}

$failed = @()
$fresh = @()
foreach ($source in @(
    @{ name = '上市'; market = 'twse'; url = 'https://openapi.twse.com.tw/v1/opendata/t187ap04_L' },
    @{ name = '上櫃'; market = 'tpex'; url = 'https://www.tpex.org.tw/openapi/v1/mopsfin_t187ap04_O' })) {
    # 偶發的網路錯誤很常見，最多試 3 次
    foreach ($attempt in 1..3) {
        try { $fresh += @(Get-Announcements $source.url $source.market); break }
        catch {
            if ($attempt -lt 3) { Start-Sleep -Seconds (5 * $attempt) }
            else { $failed += $source.name; Write-Host "$($source.name)公告下載失敗：$($_.Exception.Message)" }
        }
    }
}
# 兩個來源都失敗就保留原檔
if ($failed.Count -eq 2) { exit 1 }

# 合併舊資料、去除重複，保留 30 天
$cutoff = (Get-Date).AddDays(-30).ToString('yyyy-MM-dd')
$seen = @{}
$merged = @(foreach ($a in @($fresh) + @($items)) {
    if (-not $a -or $a.date -lt $cutoff) { continue }
    $key = "$($a.market)|$($a.code)|$($a.date)|$($a.time)|$($a.title)"
    if (-not $seen.ContainsKey($key)) { $seen[$key] = $true; $a }
})

$data = [pscustomobject]@{ updatedAt = (Get-Date).ToString('yyyy-MM-dd HH:mm'); errors = @($failed); items = @($merged) }
$temp = "$file.tmp"
[IO.File]::WriteAllText($temp, 'window.DF_ANNOUNCEMENTS=' + (ConvertTo-Json $data -Depth 4 -Compress) + ';', (New-Object Text.UTF8Encoding $false))
Move-Item $temp $file -Force
Write-Host "公告共 $($merged.Count) 則"
