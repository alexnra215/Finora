# FINORA

**Your Money. Your Future.** Aplikasi Android pengelola keuangan pribadi, berbahasa Indonesia, local-first.

## Yang sudah ada (v0.2.0 — Tahap 1, 2, dan sebagian 3)

- Onboarding: profil, pendapatan, tanggal gajian, tujuan, profil risiko, saldo awal.
- Dashboard: saldo, pemasukan/pengeluaran, sisa anggaran, tabungan, dana darurat, investasi, grafik.
- Rekening: BRI, SeaBank, ShopeePay, GoPay, DANA, Tunai, E-money, Tabungan, Dana Darurat, Investasi; tambah, ubah, arsipkan, rekonsiliasi.
- Transaksi: pemasukan, pengeluaran, transfer (dengan biaya admin), ubah, hapus yang bisa dipulihkan, riwayat perubahan.
- Riwayat: kelompok harian/mingguan/bulanan, pencarian, filter, urutan.
- Kategori dan subkategori, alokasi anggaran, tema terang/gelap, sembunyikan saldo.
- Batas harian, mingguan, dan per kategori dengan peringatan di dalam aplikasi.
- Tujuan tabungan: setor, tarik, progres, dan perkiraan tercapai.

Belum ada: notifikasi sistem, rollover anggaran, modul keluarga dan investasi, lampiran struk, impor, laporan/ekspor, FINORA Intelligence, PIN/biometrik, sinkronisasi laptop. Lihat [docs/RENCANA.md](docs/RENCANA.md).

## Mendapatkan APK (tanpa memasang apa pun)

1. Buka tab **Actions** di repo ini, pilih **Build APK FINORA**.
2. Setiap push ke `main` menjalankannya otomatis; bisa juga lewat **Run workflow**.
3. Setelah centang hijau, buka run tersebut dan unduh artifact **finora-apk** (ZIP).
4. Ekstrak, pindahkan `FINORA.apk` ke ponsel, buka, lalu izinkan "Instal aplikasi tidak dikenal".

## Kunci tanda tangan (lakukan sebelum mulai mencatat data asli)

Android hanya memperbarui aplikasi bila APK baru ditandatangani kunci yang sama. Tanpa kunci tetap, memasang versi baru mengharuskan hapus aplikasi, dan **semua data ikut hilang**.

Di GitHub: **Settings → Secrets and variables → Actions → New repository secret**, buat dua secret:

| Nama | Isi |
|---|---|
| `FINORA_KEYSTORE_BASE64` | isi keystore dalam base64 |
| `FINORA_KEYSTORE_PASSWORD` | kata sandi keystore |

Alias kunci harus `finora`. Membuat keystore sendiri:

```bash
keytool -genkeypair -keystore finora.jks -alias finora -keyalg RSA -keysize 2048 -validity 10000
base64 -w0 finora.jks
```

Simpan keystore dan kata sandinya di tempat aman. Jangan di-commit.

## Menjalankan di komputer (opsional)

Butuh Flutter 3.47, JDK 17, dan Android SDK.

```bash
cd app
flutter create --platforms=android --org com.finora --project-name finora .
python3 tool/configure_android.py
flutter pub get
flutter run
```

## Tes

```bash
cd packages/finora_core && dart pub get && dart run test/run_tests.dart
dart run tool/dump_sql.dart | python3 tool/verify_schema.py
cd ../../app && flutter test
```
