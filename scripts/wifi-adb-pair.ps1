# Pair ADB over Wi-Fi TANPA kabel USB (Android 11+ / Wireless Debugging)
# Jalankan: .\scripts\wifi-adb-pair.ps1

$ErrorActionPreference = 'Stop'
$ipFile = Join-Path (Split-Path $PSScriptRoot -Parent) '.adb-last-ip'

Write-Host "=== Pair ADB over Wi-Fi (tanpa kabel) ===" -ForegroundColor Cyan
Write-Host "Buka di HP: Developer options > Wireless debugging > Pair device with pairing code" -ForegroundColor Yellow
Write-Host ""

$pairAddr = Read-Host "Masukkan alamat PAIRING (contoh 192.168.1.13:37123)"
$pairCode = Read-Host "Masukkan 6-digit pairing code"

Write-Host "`nPairing..." -ForegroundColor Cyan
adb pair $pairAddr $pairCode

Write-Host "`n=== Sekarang connect ke port utama ===" -ForegroundColor Cyan
Write-Host "Lihat layar utama 'Wireless debugging' di HP, ada IP:PORT di bagian atas" -ForegroundColor Yellow
$connAddr = Read-Host "Masukkan alamat CONNECT (contoh 192.168.1.13:5555)"

adb connect $connAddr

Start-Sleep -Seconds 2
Write-Host "`n=== Status ===" -ForegroundColor Cyan
adb devices -l

if (adb devices | Select-String -Pattern "device$") {
    Set-Content -Path $ipFile -Value $connAddr -NoNewline
    Write-Host "`nBERHASIL! HP bebas dipakai, tidak perlu kabel." -ForegroundColor Green
} else {
    Write-Host "`nGagal. Pastikan HP & laptop satu Wi-Fi, dan pairing code belum kedaluwarsa." -ForegroundColor Red
}
