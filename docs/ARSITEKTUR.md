# Arsitektur FINORA

## Gambaran sistem

```
 Ponsel Android (utama, bisa 100% offline)
 ┌───────────────────────────────────────────┐
 │ Layar Flutter (Material 3)                 │
 │        │ AppState (ChangeNotifier)         │
 │        ▼                                   │
 │ finora_core: aturan & perhitungan (Dart)   │
 │        │                                   │
 │ Repository ──► SQLite (sumber data utama)  │
 └────────┼──────────────────────┬───────────┘
          │ HTTPS (Tahap 5,      │ Wi-Fi lokal (Tahap 7,
          │ dengan persetujuan)  │ opsional)
          ▼                      ▼
   Proxy backend ──► Claude   Layanan Windows: cadangan & sinkron
   (kunci API di server)
```

## Keputusan desain

- **Uang** disimpan sebagai integer dalam sen. Tidak ada floating point pada saldo.
- **Saldo tidak disimpan**, selalu dihitung: saldo awal + masuk − keluar dari transaksi terkonfirmasi yang belum dihapus.
- **Transfer** adalah satu baris dengan sumber dan tujuan, sehingga tidak pernah terhitung sebagai pemasukan/pengeluaran. Biaya admin adalah pengeluaran terpisah yang terhubung (`group_id`).
- **Tabungan dan investasi** adalah jenis rekening. Kontribusi = transfer bersih ke jenis rekening itu.
- **Hapus = lunak.** Trigger database menolak penghapusan permanen transaksi dan perubahan log audit.
- **ID UUID** dan kolom `revision` disiapkan untuk sinkronisasi tanpa duplikat.
- **SQLite lewat `sqflite`** dengan SQL eksplisit (alternatif setara Drift yang diizinkan spesifikasi), tanpa pembangkitan kode.
- **Tanggal dan jam** disimpan sesuai jam lokal perangkat.
- Anggaran dan laporan bulanan memakai bulan kalender; tanggal gajian disimpan untuk pengingat.
- Mata uang saat ini hanya IDR.

## Struktur folder

```
.github/workflows/build-apk.yml   build APK otomatis
packages/finora_core/             logika keuangan, skema SQL, tes (tanpa dependensi)
app/
  lib/data/                       database dan repository
  lib/screens/                    layar
  lib/widgets/                    komponen dan grafik
  branding/res/                   ikon dan splash Android
  tool/configure_android.py       identitas aplikasi dan tanda tangan
  test/                           tes repository dan widget
docs/
```

`backend/` (proxy Claude) dan `companion/` (layanan Windows) ditambahkan pada Tahap 5 dan 7.

## Dependensi

| Paket | Batas versi | Guna |
|---|---|---|
| Flutter | 3.47.x | SDK |
| sqflite | ^2.4.2 | SQLite |
| path | ^1.9.0 | lokasi database |
| flutter_localizations | bawaan SDK | Bahasa Indonesia |
| flutter_lints | ^6.0.0 | analisis (dev) |
| sqflite_common_ffi | ^2.3.6 | tes database (dev) |

Versi pasti tercatat di `pubspec.lock` yang disertakan dalam artifact build.

Flutter sengaja ditahan di 3.47: Flutter 3.50 menandai `package:flutter/material.dart` sebagai usang dan memindahkannya ke paket `material_ui`. Migrasi dilakukan sebagai langkah tersendiri.
