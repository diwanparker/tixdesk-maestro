# Katalog Test Case Mobile TixDesk (TC-MOB-001 s/d TC-MOB-024)

**App ID:** `com.tixdesk.app` (`tixdesk-mobile`, Flutter 3.41.0)
**Framework E2E:** Maestro CLI (`2.12.0+`) + ADB

## Aturan Pengujian
- Gunakan **1 UI controller saja** saat menjalankan Maestro (jangan jalankan `uiautomator dump` / MCP inspeksi bersamaan dengan `maestro test` karena memicu *black screen* perebutan `UiAutomationService`).
- `flutter run` + Dart VM Service / DevTools aman dijalankan paralel karena tidak memakai `UiAutomation`.
- Backend REST API default: `https://tixdeskbackend-development.up.railway.app/api` (rate limit auth: **5 request/menit/IP**).

## Daftar 24 Test Case

| ID | Nama Skenario | File Flow Maestro | Precondition / Catatan |
|---|---|---|---|
| **TC-MOB-001** | Login EndUser vs Admin/Agent routing | `maestro/tc001-enduser.yaml`, `maestro/tc001-admin.yaml` | Akun EndUser & Admin aktif |
| **TC-MOB-002** | Penolakan login akun agent nonaktif | `maestro/tc002-disabled-agent.yaml` | Akun `agenttest@gmail.com` dinonaktifkan Admin (`"Akun Anda telah dinonaktifkan."`) |
| **TC-MOB-003** | Rate limiter login (HTTP 429) | `maestro/tc003-rate-limit.yaml` | 6x login gagal beruntun → `"Terlalu banyak percobaan masuk/daftar. Silakan tunggu 1 menit."` |
| **TC-MOB-004** | Buat tiket baru + lampiran foto/dokumen | `maestro/tc004-create-with-photo.yaml` | `sample.jpg` tersedia di `/sdcard/Download/` |
| **TC-MOB-005** | Validasi lampiran melebihi batas 5 MB | `maestro/tc005-oversize-attachment.yaml` | `oversize-6mb.pdf` tersedia di `/sdcard/Download/` |
| **TC-MOB-006** | Buat tiket offline & draft auto-save | `maestro/tc006-offline-draft.yaml` | Menguji `toggleAirplaneMode` + dialog `Saved Draft` (`Continue Draft` / `Start New`) |
| **TC-MOB-007** | Infinite scroll / pagination daftar tiket | `maestro/tc007-pagination.yaml` | Akun `kiw@gmail.com` memiliki `>= 11` tiket (jalankan `scripts/seed.py`) |
| **TC-MOB-008** | Pull-to-refresh daftar tiket | `maestro/tc008-pull-refresh.yaml` | Swipe turun pada `Ticket Dashboard` |
| **TC-MOB-009** | Isolasi antrean divisi | `maestro/tc009-division-isolation.yaml` | `agent.network@gmail.com` tidak melihat tiket IT Support |
| **TC-MOB-010** | Agent claim tiket `Open` → `In Progress` | `maestro/tc010-claim.yaml` | Tiket target berstatus `Open` |
| **TC-MOB-011** | Agent pause tiket `In Progress` → `Pending` | `maestro/tc011-pause.yaml` | Chat publik terakhir harus dari Agent |
| **TC-MOB-012** | Tolak `Set to Pending` jika chat terakhir dari Client | `maestro/tc012-pause-reject.yaml` | Client kirim chat terakhir → Agent gagal Pending, status tetap `IN PROGRESS` |
| **TC-MOB-013** | Agent resume tiket `Pending` → `In Progress` | `maestro/tc013-resume.yaml` | Tiket target berstatus `Pending` |
| **TC-MOB-014** | Agent resolve tiket `In Progress` → `Resolved` | `maestro/tc014-resolve.yaml` | Tiket target berstatus `In Progress` oleh agent yang sama |
| **TC-MOB-015** | Client reopen tiket `Resolved` → `In Progress` | `maestro/tc015-reopen.yaml` | Tiket target berstatus `Resolved` milik `kiw@gmail.com` |
| **TC-MOB-016** | Client close tiket `Resolved` → `Closed` + CSAT | `maestro/tc016-close.yaml` | Tiket target `Resolved`; mengisi rating bintang CSAT & submit |
| **TC-MOB-017** | Chat terkunci pada status `Resolved` (Agent view) | `maestro/tc017-resolved-lock.yaml` | Banner info muncul & input `Write a reply...` tersembunyi |
| **TC-MOB-018** | Chat terkunci permanen pada status `Closed` | `maestro/tc018-closed-lock.yaml` | Banner `"permanently closed"` muncul & input chat hilang |
| **TC-MOB-019** | Agent kirim Catatan Internal dengan badge | `maestro/tc019-internal-note.yaml` | Toggle `Catatan Internal` → kirim pesan → badge muncul |
| **TC-MOB-020** | Isolasi Catatan Internal dari sisi Client | `maestro/tc020-isolation.yaml` | Client membuka tiket hasil TC-019 dan memverifikasi catatan tidak tampil |
| **TC-MOB-021** | Typing indicator real-time (SignalR) | `maestro/tc021-typing-indicator.yaml` | Tag `multi-device` — butuh 2 perangkat aktif bersamaan |
| **TC-MOB-022** | Preview / unduh lampiran PDF in-app | `maestro/tc022-pdf-preview.yaml` | Tiket `QA TIKET WITH PDF ATTACHMENT` dari `scripts/seed.py` |
| **TC-MOB-023** | Agent reassign tiket ke divisi lain | `maestro/tc023-reassign.yaml` | Memindahkan tiket via `Transfer Division` dengan alasan valid |
| **TC-MOB-024** | Validasi reassign wajib isi alasan | `maestro/tc024-reassign-validation.yaml` | Submit reassign tanpa alasan → `"Reason for reassignment is required."` |
