# Runner Maestro E2E untuk TixDesk Mobile (USB & Wi-Fi ADB)
# Pemakaian:
#   .\run-tc.ps1                      -> tampilkan daftar flow
#   .\run-tc.ps1 tc010-claim          -> jalankan 1 flow
#   .\run-tc.ps1 -All                 -> jalankan semua flow tc*.yaml (kecuali multi-device)
#   .\run-tc.ps1 -All -IncludeMulti   -> jalankan semua termasuk multi-device
#   .\run-tc.ps1 tc011-pause -NoRestart

param(
    [Parameter(Position = 0)][string]$Flow,
    [switch]$All,
    [switch]$IncludeMulti,
    [switch]$NoRestart,
    [string]$Device
)

$ErrorActionPreference = 'Continue'
$root = $PSScriptRoot
$maestroDir = Join-Path $root 'maestro'
$evidenceDir = Join-Path $maestroDir 'evidence'
$ipFile = Join-Path $root '.adb-last-ip'
$appId = 'com.tixdesk.app'
$mainActivity = 'com.tixdesk.app/com.example.tixdesk_mobile.MainActivity'

if (-not (Test-Path $evidenceDir)) {
    New-Item -ItemType Directory -Force -Path $evidenceDir | Out-Null
}

function Get-DeviceTarget {
    param([string]$Preferred)
    if ($Preferred) {
        $match = adb devices | Select-String -Pattern ([regex]::Escape($Preferred) + '\s+device$')
        if ($match) { return $Preferred }
        return $null
    }
    # 1. Prioritaskan perangkat USB jika tercolok
    $usb = adb devices | Select-String -Pattern "^([A-Za-z0-9._-]+)\s+device$" | Where-Object { $_.Matches[0].Groups[1].Value -notmatch ':' } | Select-Object -First 1
    if ($usb) { return $usb.Matches[0].Groups[1].Value }

    # 2. Cek IP Wi-Fi terakhir yang tersimpan
    if (Test-Path $ipFile) {
        $saved = (Get-Content $ipFile -Raw).Trim()
        if ($saved) {
            $connected = adb devices | Select-String -Pattern ([regex]::Escape($saved) + '\s+device$')
            if ($connected) { return $saved }
        }
    }

    # 3. Fallback ke device Wi-Fi / emulator apa pun yang aktif
    $any = adb devices | Select-String -Pattern "^(\S+)\s+device$" | Select-Object -First 1
    if ($any) { return $any.Matches[0].Groups[1].Value }
    return $null
}

if (-not (Get-Command maestro -ErrorAction SilentlyContinue)) {
    Write-Host "Maestro CLI tidak ditemukan di PATH." -ForegroundColor Red
    Write-Host "Install dari https://maestro.mobile.dev atau tambahkan %USERPROFILE%\.maestro\bin ke PATH." -ForegroundColor Yellow
    exit 1
}

if (-not (Get-Command adb -ErrorAction SilentlyContinue)) {
    Write-Host "ADB tidak ditemukan di PATH. Pastikan Android SDK platform-tools sudah terpasang." -ForegroundColor Red
    exit 1
}

Write-Host "=== Cek perangkat Android ===" -ForegroundColor Cyan
$target = Get-DeviceTarget -Preferred $Device
if (-not $target) {
    Write-Host "Tidak ada perangkat Android terhubung (USB / Wi-Fi / Emulator)." -ForegroundColor Yellow
    Write-Host "Colok USB (USB Debugging ON) atau jalankan: .\scripts\wifi-adb-reconnect.ps1" -ForegroundColor Yellow
    exit 1
}
Write-Host "Device: $target" -ForegroundColor Green

function Start-AppIfNeeded {
    param([string]$TargetId)
    $focus = adb -s $TargetId shell "dumpsys window | grep -m1 mCurrentFocus" 2>$null
    if ($focus -notmatch 'com\.tixdesk\.app') {
        Write-Host "Membuka TixDesk..." -ForegroundColor Gray
        adb -s $TargetId shell am start -n $mainActivity | Out-Null
        Start-Sleep -Seconds 6
    }
}

$flows = @()
if ($All) {
    $flows = Get-ChildItem $maestroDir -Filter "tc*.yaml" | Sort-Object Name | Select-Object -ExpandProperty FullName
} elseif ($Flow) {
    if (-not $Flow.EndsWith('.yaml')) { $Flow = "$Flow.yaml" }
    $p = Join-Path $maestroDir $Flow
    if (-not (Test-Path $p)) {
        Write-Host "Flow tidak ditemukan: $p" -ForegroundColor Red
        Get-ChildItem $maestroDir -Filter "tc*.yaml" | Sort-Object Name | Select-Object -ExpandProperty Name
        exit 1
    }
    $flows = @($p)
} else {
    Write-Host "Pemakaian: .\run-tc.ps1 <nama-flow>  atau  .\run-tc.ps1 -All" -ForegroundColor Yellow
    Write-Host "`nDaftar flow tersedia:" -ForegroundColor Cyan
    Get-ChildItem $maestroDir -Filter "tc*.yaml" | Sort-Object Name | Select-Object -ExpandProperty Name
    exit 0
}

$results = @()
foreach ($f in $flows) {
    $name = [System.IO.Path]::GetFileNameWithoutExtension($f)
    if ($All -and -not $IncludeMulti -and $name -eq 'tc021-typing-indicator') {
        Write-Host "`n[SKIP] $name (butuh 2 perangkat; jalankan dengan -IncludeMulti atau manual)" -ForegroundColor DarkYellow
        $results += [pscustomobject]@{ Flow = $name; Result = 'SKIPPED' }
        continue
    }

    Write-Host "`n========== $name ==========" -ForegroundColor Cyan

    if (-not $NoRestart) {
        adb -s $target shell am force-stop $appId 2>$null
        Start-Sleep -Milliseconds 800
    }
    Start-AppIfNeeded -TargetId $target

    Push-Location $maestroDir
    try {
        $out = maestro --device $target test $f 2>&1
        $exitCode = $LASTEXITCODE
        $text = $out -join "`n"
        if ($exitCode -ne 0 -or $text -match '(?m)^(FAILED|ERROR)\b|Flow execution failed') {
            Write-Host "FAILED: $name" -ForegroundColor Red
            ($out | Select-String -Pattern 'FAILED|ERROR|Assertion is false|Element not found|No visible element' | Select-Object -First 3) | ForEach-Object {
                Write-Host "   $($_.Line.Trim())" -ForegroundColor Red
            }
            $results += [pscustomobject]@{ Flow = $name; Result = 'FAILED' }
        } else {
            Write-Host "PASS: $name" -ForegroundColor Green
            $results += [pscustomobject]@{ Flow = $name; Result = 'PASS' }
        }
    } finally {
        Pop-Location
    }
}

Write-Host "`n=== RINGKASAN ===" -ForegroundColor Cyan
$results | Format-Table -AutoSize
$pass = ($results | Where-Object Result -eq 'PASS').Count
$fail = ($results | Where-Object Result -eq 'FAILED').Count
$skip = ($results | Where-Object Result -eq 'SKIPPED').Count
Write-Host "PASS: $pass | FAILED: $fail | SKIPPED: $skip" -ForegroundColor $(if ($fail -eq 0) { 'Green' } else { 'Yellow' })
if ($fail -gt 0) { exit 1 }
