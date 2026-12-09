# Aktifkan ADB over Wi-Fi untuk TixDesk QA
# Jalankan: .\scripts\wifi-adb.ps1
# Butuh colok USB SEKALI saja, setelah itu HP bebas dibawa.

$ErrorActionPreference = 'Stop'
$ipFile = Join-Path (Split-Path $PSScriptRoot -Parent) '.adb-last-ip'

Write-Host "=== Cek perangkat via USB ===" -ForegroundColor Cyan
$devices = adb devices | Select-String -Pattern "^\S+\s+device$"
if (-not $devices) {
    Write-Host "Tidak ada perangkat USB terdeteksi." -ForegroundColor Red
    Write-Host "Colok kabel USB ke laptop, aktifkan 'USB debugging', lalu jalankan script ini lagi." -ForegroundColor Yellow
    exit 1
}

Write-Host "Perangkat terdeteksi:" -ForegroundColor Green
adb devices -l

Write-Host "`n=== Ambil IP Wi-Fi HP ===" -ForegroundColor Cyan
$ipLine = adb shell "ip -f inet addr show wlan0" | Select-String -Pattern 'inet\s+([0-9.]+)/'
if (-not $ipLine) {
    Write-Host "HP tidak terhubung Wi-Fi. Sambungkan HP ke Wi-Fi yang sama dengan laptop." -ForegroundColor Red
    exit 1
}
$ip = $ipLine.Matches[0].Groups[1].Value
Write-Host "IP HP: $ip" -ForegroundColor Green

Write-Host "`n=== Aktifkan mode TCP port 5555 ===" -ForegroundColor Cyan
adb tcpip 5555
Start-Sleep -Seconds 3

Write-Host "`n=== Connect via Wi-Fi ===" -ForegroundColor Cyan
adb connect "${ip}:5555"
Start-Sleep -Seconds 2

$wifi = adb devices | Select-String -Pattern "^\S+:5555\s+device$"
if ($wifi) {
    Set-Content -Path $ipFile -Value "${ip}:5555" -NoNewline
    Write-Host "`nBERHASIL! Sekarang kabel USB boleh dicabut." -ForegroundColor Green
    Write-Host "Perangkat Wi-Fi: ${ip}:5555 (tersimpan di .adb-last-ip)" -ForegroundColor Green
} else {
    Write-Host "`nGagal connect via Wi-Fi." -ForegroundColor Red
    Write-Host "Coba: matikan firewall / cek HP-laptop satu jaringan / restart adb server" -ForegroundColor Yellow
    exit 1
}
