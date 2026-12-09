# TixDesk Mobile — Maestro E2E Automation

Repository automation testing UI end-to-end untuk aplikasi mobile **TixDesk** (`com.tixdesk.app`) menggunakan **Maestro CLI**. Mencakup **24 skenario test case** (`TC-MOB-001` s/d `TC-MOB-024`), script seeding data uji via API, dan helper ADB USB/Wi-Fi.

## Prasyarat

1. **Android SDK (`adb`)** terpasang dan ada di `PATH`.
2. **Maestro CLI** (`>= 2.12.0`):
   - Windows (PowerShell): ikuti instalasi resmi di <https://docs.maestro.dev/getting-started/installing-maestro> lalu pastikan `maestro` bisa dipanggil dari terminal.
3. **Python 3** (opsional, untuk seeding data uji & generate file PDF > 5 MB).
4. **Aplikasi TixDesk Mobile** (`com.tixdesk.app`) sudah ter-install di HP Android atau Emulator (`fvm flutter run` / `adb install app-debug.apk`).

## Struktur Direktori

```text
tixdesk-maestro/
├── run-tc.ps1                  # Runner utama (1 flow atau -All)
├── assets/                     # Sampel gambar & PDF untuk uji lampiran
├── docs/
│   ├── test-cases.md           # Katalog TC-MOB-001 s/d TC-MOB-024
│   └── test-results-baseline.txt
├── maestro/
│   ├── config.yaml             # Konfigurasi Maestro workspace
│   ├── flows/                  # Subflow reusable (login, logout, open-ticket)
│   └── tc001*.yaml .. tc024*.yaml
└── scripts/
    ├── seed.py                 # Seeder tiket & akun uji + push aset ke HP
    ├── wifi-adb.ps1            # Aktifkan ADB over Wi-Fi (butuh USB 1x)
    ├── wifi-adb-pair.ps1       # Pair ADB over Wi-Fi tanpa kabel (Android 11+)
    └── wifi-adb-reconnect.ps1  # Reconnect ADB Wi-Fi terakhir
```

## Quick Start

### 1. Hubungkan Perangkat Android
- **Via USB:** aktifkan *USB Debugging* di Developer Options, colok kabel, lalu cek dengan `adb devices`.
- **Via Wi-Fi (opsional):**
  ```powershell
  .\scripts\wifi-adb.ps1         # atau .\scripts\wifi-adb-pair.ps1 untuk Android 11+ tanpa kabel
  ```

### 2. Siapkan Data Uji & Aset di HP
```powershell
python .\scripts\seed.py --push-assets
```
Perintah ini akan:
- Membuat `assets/oversize-6mb.pdf` secara lokal (untuk `TC-MOB-005`).
- Mengirim `sample.png`, `sample.jpg`, `sample.pdf`, dan `oversize-6mb.pdf` ke `/sdcard/Download/` di perangkat.
- Melakukan seeding 10 tiket uji (`QA SEED AUTO TICKET 1..10`) + 1 tiket dengan lampiran PDF (`QA TIKET WITH PDF ATTACHMENT`) ke backend staging.

> **Override API / Akun Uji:** Set environment variable sebelum menjalankan `seed.py` jika memakai backend lokal:
> `TIXDESK_API_BASE`, `TIXDESK_ADMIN_EMAIL`, `TIXDESK_ADMIN_PASSWORD`, `TIXDESK_ENDUSER_EMAIL`, `TIXDESK_ENDUSER_PASSWORD`.

### 3. Jalankan Maestro Test
Lihat daftar semua flow:
```powershell
.\run-tc.ps1
```

Jalankan 1 test case:
```powershell
.\run-tc.ps1 tc001-enduser
.\run-tc.ps1 tc010-claim
```

Jalankan semua flow (otomatis melewati `tc021-typing-indicator` karena butuh 2 perangkat):
```powershell
.\run-tc.ps1 -All
```

Atau jalankan langsung lewat Maestro CLI dengan override variabel:
```powershell
maestro test maestro/tc010-claim.yaml -e TICKET_QUERY="QA SEED AUTO TICKET 8" -e AGENT_EMAIL="agent@gmail.com"
```

Screenshot bukti eksekusi tersimpan otomatis di `maestro/evidence/` (diabaikan oleh Git).

## Catatan Penting

- **Single UI Controller:** Jangan menjalankan tool inspeksi UI lain (`uiautomator dump`, dll.) bersamaan dengan `maestro test` agar tidak terjadi perebutan `UiAutomationService` (*black screen*).
- **Urutan State Machine:** Beberapa flow bergantung pada status tiket (`tc010-claim` → `tc011-pause` → `tc013-resume` → `tc014-resolve` → `tc015-reopen` / `tc016-close`). Pastikan tiket target berstatus sesuai precondition (lihat [katalog test case](docs/test-cases.md)).
- **Rate Limit Auth:** Backend membatasi 5 request auth/menit/IP. Hindari menjalankan `tc003-rate-limit` tepat sebelum suite lain.
- **Layar HP:** Pastikan auto-lock layar HP diatur cukup lama / tetap menyala selama suite berjalan.
