# Widget Baterai

Aplikasi Flutter dengan **home screen widget Android** yang menampilkan status baterai HP secara realtime (persentase, status charging, estimasi waktu, indikator warna sesuai level), ditambah **pesan custom** yang bisa diubah dari jarak jauh lewat Firebase Realtime Database.

## Daftar Isi

- [Fitur](#fitur)
- [Arsitektur](#arsitektur)
- [Struktur Project](#struktur-project)
- [Prasyarat](#prasyarat)
- [Setup](#setup)
  - [1. Clone & install dependency](#1-clone--install-dependency)
  - [2. Setup Firebase project](#2-setup-firebase-project)
  - [3. Konfigurasi Android (`google-services.json`)](#3-konfigurasi-android-google-servicesjson)
  - [4. Konfigurasi Web/Linux (`firebase_web_options.dart`)](#4-konfigurasi-weblinux-firebase_web_optionsdart)
  - [5. Realtime Database Rules](#5-realtime-database-rules)
  - [6. Akun admin (Authentication)](#6-akun-admin-authentication)
- [Menjalankan Aplikasi](#menjalankan-aplikasi)
  - [Android (utama)](#android-utama)
  - [Web (preview UI)](#web-preview-ui)
  - [Linux desktop (preview UI)](#linux-desktop-preview-ui)
- [Cara Pakai](#cara-pakai)
- [Keterbatasan yang Diketahui](#keterbatasan-yang-diketahui)
- [Troubleshooting](#troubleshooting)

## Fitur

- **Widget home screen Android** ukuran 2x2, update **realtime** (event-based, bukan polling) tiap status baterai berubah — jalan lewat foreground service, bukan lewat UI Flutter, jadi tetap update walau app-nya ditutup total.
- Tampilan widget: persentase besar, ikon petir saat charging, indikator warna (hijau/kuning/merah/biru), estimasi waktu penuh/habis, dan baris pesan custom.
- **Pesan realtime** dari Firebase Realtime Database yang tampil langsung di widget — bisa diubah dari mana saja tanpa perlu update aplikasi.
- **Panel admin** dengan login (email/password via Firebase Authentication) untuk mengubah pesan; pengguna biasa aplikasi cuma bisa memasang widget, tidak bisa mengedit pesan.
- Aplikasi client menampilkan status baterai live di layar (via `battery_plus`) dan tombol untuk memasang widget ke beranda serta menonaktifkan battery optimization (supaya service tidak dibunuh sistem).
- Mendukung 3 target build dari satu codebase: **Android** (fitur penuh, termasuk widget), **Web**, dan **Linux desktop** (keduanya untuk preview UI — Firebase-nya jalan lewat REST API di Linux karena `firebase_core` tidak punya implementasi native untuk Linux).

## Arsitektur

```
┌─────────────────────────────┐        ┌──────────────────────────────┐
│         Flutter app         │        │      Android native (Kotlin)  │
│  (client, semua platform)   │        │                                │
│                              │        │  BatteryMonitorService        │
│  - Status baterai live      │        │   - listen ACTION_BATTERY_..  │
│  - Tombol pin widget        │        │   - listen Firebase /message  │
│  - Admin: login + edit pesan│        │   - update RemoteViews        │
└──────────────┬───────────────┘        │                                │
               │                        │  BatteryWidgetProvider        │
               │  Firebase RTDB         │   - lifecycle widget          │
               │  (node "message")      │                                │
               └────────────────────────┤  BootReceiver                 │
                                         │   - restart service after     │
                                         │     reboot                    │
                                         └──────────────────────────────┘
```

Kenapa logic-nya ada di native Kotlin, bukan Dart? Karena widget di home screen harus tetap update walau Flutter engine/app-nya tidak sedang berjalan. `BatteryMonitorService` adalah foreground service yang listen langsung ke `ACTION_BATTERY_CHANGED` (broadcast sistem Android) dan ke node Firebase `/message` (pakai Firebase Android SDK langsung, tanpa lewat Dart), lalu me-render ulang `RemoteViews` widget setiap ada perubahan.

Di platform selain Android (Web, Linux), tidak ada konsep "home screen widget" sama sekali — jadi fitur pin-widget otomatis nonaktif dengan pesan penjelasan, dan yang bisa dites cuma bagian UI aplikasi (status baterai, login admin, kirim pesan).

## Struktur Project

```
lib/
  main.dart                      # Entry point, halaman utama (client)
  battery_display.dart           # Kartu status baterai live di dalam app
  admin_login_page.dart          # Halaman login admin (tersembunyi dari UI utama)
  admin_panel_page.dart          # Halaman admin: edit pesan + logout
  message_panel.dart             # Form kirim pesan + preview realtime
  auth_repo.dart                 # Login/logout — native Firebase Auth SDK
                                  #   (Android/Web) atau REST API (Linux)
  message_repo.dart              # Baca/tulis pesan — native Firebase DB SDK
                                  #   (Android/Web) atau REST+SSE (Linux)
  firebase_web_options.dart      # Config Firebase Web (gitignored, isi sendiri)
  firebase_web_options.example.dart  # Template-nya

android/app/src/main/
  kotlin/xinac/com/
    BatteryMonitorService.kt     # Foreground service: realtime battery + Firebase listener
    BatteryWidgetProvider.kt     # Lifecycle AppWidgetProvider
    WidgetUpdater.kt             # Render RemoteViews dari state tersimpan
    BootReceiver.kt              # Restart service setelah reboot HP
    MainActivity.kt              # MethodChannel untuk battery optimization settings
  res/layout/battery_widget.xml  # Layout tampilan widget
  res/xml/battery_widget_info.xml # Metadata widget (ukuran, update period, dst)
  google-services.json           # Config Firebase Android (gitignored, isi sendiri)
```

## Prasyarat

- [Flutter SDK](https://docs.flutter.dev/get-started/install) (channel stable, Dart `^3.12.2`)
- Android SDK + toolchain (`flutter doctor` harus centang hijau untuk Android)
- Project Firebase dengan **Realtime Database** aktif
- Untuk build Linux desktop: package `upower` terpasang & aktif (`sudo pacman -S upower && sudo systemctl enable --now upower` di Arch Linux — sesuaikan package manager kalau distro lain), supaya `battery_plus` bisa baca data baterai.

## Setup

### 1. Clone & install dependency

```bash
git clone <url-repo-ini>
cd widget_baterai
flutter pub get
```

### 2. Setup Firebase project

1. Buka [Firebase Console](https://console.firebase.google.com) → buat project baru (atau pakai yang sudah ada).
2. Aktifkan **Realtime Database** (pilih lokasi/region sesuai kebutuhan).

### 3. Konfigurasi Android (`google-services.json`)

1. Firebase Console → ⚙️ **Project Settings** → tab **General** → scroll ke **"Your apps"** → klik ikon **Android** → **Add app**.
2. Package name harus **persis sama** dengan `applicationId` di `android/app/build.gradle.kts` (default project ini: `xinac.com` — ganti sesuai punyamu kalau berbeda).
3. Download `google-services.json` → taruh di `android/app/google-services.json` (file ini **gitignored**, tidak ikut ter-commit).

### 4. Konfigurasi Web/Linux (`firebase_web_options.dart`)

1. Di halaman yang sama (Project Settings → General → Your apps), tambahkan app **Web** (`</>`) — atau cukup ambil **"Web API Key"** yang ada di bagian atas tab General (tidak wajib daftar app Web terpisah).
2. Copy `lib/firebase_web_options.example.dart` → `lib/firebase_web_options.dart`.
3. Isi semua field dengan nilai dari `firebaseConfig` yang diberikan Firebase (apiKey, appId, messagingSenderId, projectId, databaseURL, storageBucket).

```bash
cp lib/firebase_web_options.example.dart lib/firebase_web_options.dart
# lalu edit lib/firebase_web_options.dart dengan config asli kamu
```

### 5. Realtime Database Rules

Supaya widget & aplikasi bisa baca pesan tanpa login, tapi cuma admin yang login yang bisa menulis:

Firebase Console → **Realtime Database** → tab **Rules**:

```json
{
  "rules": {
    "message": {
      ".read": true,
      ".write": "auth != null"
    }
  }
}
```

### 6. Akun admin (Authentication)

1. Firebase Console → **Authentication** → tab **Sign-in method** → aktifkan **Email/Password**.
2. Tab **Users** → **Add user** → buat satu akun (email + password bebas). Ini kredensial yang dipakai login di Panel Admin.
3. Aplikasi ini **tidak punya fitur daftar akun baru** — akun cuma bisa dibuat manual lewat Console, supaya siapa pun yang pasang aplikasi tidak bisa membuat akses admin sendiri.

## Menjalankan Aplikasi

### Android (utama)

Fitur widget home screen cuma berfungsi penuh di sini. Disarankan pakai **HP fisik** (bukan emulator) supaya perubahan baterai beneran terlihat.

```bash
flutter run
```

Setelah app terbuka:
- Tekan **"Tambahkan Widget ke Beranda"** untuk pin widget.
- Tekan **"Nonaktifkan Optimasi Baterai"** — penting supaya foreground service tidak dibunuh sistem (terutama HP Xiaomi/Samsung/Oppo yang agresif soal ini).

### Web (preview UI)

```bash
flutter run -d chrome
```

Fitur widget beranda otomatis nonaktif (menampilkan pesan bahwa fitur ini khusus Android). Login admin & kirim pesan tetap berfungsi penuh.

### Linux desktop (preview UI)

```bash
flutter run -d linux
```

Sama seperti Web — widget beranda nonaktif, tapi UI, status baterai (via `upower`), login, dan pesan tetap berfungsi. Dibungkus dengan [`device_preview`](https://pub.dev/packages/device_preview) supaya tampilan bisa disimulasikan dalam berbagai ukuran layar HP di window desktop.

## Cara Pakai

- **Pengguna biasa**: buka app → pasang widget ke beranda → selesai. Tidak ada akses untuk mengubah pesan.
- **Admin**: ada cara tersembunyi untuk membuka halaman login dari layar utama aplikasi (lihat `lib/main.dart` kalau kamu perlu tahu/ubah triggernya). Setelah login dengan akun yang dibuat di [langkah 6](#6-akun-admin-authentication), admin bisa menulis pesan yang langsung tersinkron ke semua widget yang terpasang.

## Keterbatasan yang Diketahui

- **Estimasi waktu penuh/habis** dihitung dari `BatteryManager.BATTERY_PROPERTY_CHARGE_COUNTER` / `CURRENT_AVERAGE` — ini **perkiraan kasar**, bukan angka presisi. Sebagian HP tidak mengekspos data arus listrik yang akurat, sehingga akan tampil `-`.
- Widget hanya didesain untuk ukuran default **2x2**; kalau di-resize manual jadi lebih besar, tata letaknya tidak otomatis menyesuaikan.
- Battery optimization di beberapa OEM (Xiaomi/Samsung/Oppo) tetap bisa membunuh foreground service meskipun sudah di-whitelist lewat tombol di app — di HP tertentu perlu pengaturan tambahan manual di Settings (App Info > Battery > Unrestricted, dsb).
- iOS **tidak didukung** — home screen widget di iOS (WidgetKit) punya batasan refresh ketat dari sistem dan butuh pendekatan arsitektur berbeda.

## Troubleshooting

| Gejala | Penyebab umum |
|---|---|
| Login admin gagal terus / "cek koneksi internet" | `lib/firebase_web_options.dart` belum diisi nilai asli, atau Email/Password sign-in belum diaktifkan di Firebase Console |
| Pesan tidak muncul di widget | Realtime Database Rules belum di-set sesuai [langkah 5](#5-realtime-database-rules), atau widget lama belum di-pasang ulang setelah update kode |
| Widget berhenti update setelah beberapa saat | Battery optimization OEM membunuh service — cek pengaturan battery di Settings HP secara manual |
| Baterai tidak kebaca di Linux | `upower` belum terpasang/aktif — `sudo systemctl status upower` |
| `flutter build apk` gagal: `google-services.json is missing` | Belum menyelesaikan [langkah 3](#3-konfigurasi-android-google-servicesjson) |
