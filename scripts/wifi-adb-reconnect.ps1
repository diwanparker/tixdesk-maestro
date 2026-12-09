# Cek & sambungkan ulang ADB Wi-Fi yang sudah pernah di-pair
# Jalankan: .\scripts\wifi-adb-reconnect.ps1

$ErrorActionPreference = 'Continue'
$ipFile = Join-Path (Split-Path $PSScriptRoot -Parent) '.adb-last-ip'

adb start-server 2>$null | Out-Null
$current = adb devices | Select-String -Pattern "^\S+:\d+\s+device$"
if ($current) {
    Write-Host "Sudah terhubung:" -ForegroundColor Green
    adb devices -l
    exit 0
}

$ip = $null
if (Test-Path $ipFile) { $ip = (Get-Content $ipFile -Raw).Trim() }
if (-not $ip) {
    $ip = Read-Host "Masukkan IP HP (contoh 192.168.1.13:5555)"
    Set-Content -Path $ipFile -Value $ip -NoNewline
}

Write-Host "Connect ke $ip ..." -ForegroundColor Cyan
adb connect $ip
Start-Sleep -Seconds 2
adb devices -l

if (adb devices | Select-String -Pattern "device$") {
    Write-Host "`nTerhubung." -ForegroundColor Green
} else {
    Write-Host "`nGagal. Pastikan HP & laptop satu Wi-Fi, atau hapus .adb-last-ip lalu jalankan ulang." -ForegroundColor Yellow
}
