# Rencana dan status

| Tahap | Isi | Status |
|---|---|---|
| 1 | Fondasi, onboarding, dashboard, rekening, pencatatan | Kode selesai; menunggu verifikasi di ponsel |
| 2 | Riwayat, transfer, pencarian, filter, perhitungan | Kode selesai; menunggu verifikasi di ponsel |
| 3 | Anggaran harian/mingguan/kategori, rollover, peringatan, tabungan, keluarga, hiburan, investasi, lampiran struk | Belum |
| 4 | Impor CSV/Excel, deteksi duplikat, laporan PDF/Excel/CSV | Belum |
| 5 | Proxy backend dan FINORA Intelligence | Belum (butuh kunci API Anthropic) |
| 6 | PIN, biometrik, kunci otomatis, cadangan terenkripsi | Belum |
| 7 | Layanan sinkron Windows | Belum |
| 8 | Pengujian menyeluruh dan APK rilis | Belum |

## Kriteria penerimaan

| # | Kriteria | Status |
|---|---|---|
| 1–3 | Catat pemasukan, pengeluaran, transfer | Logika diuji; UI belum diuji di perangkat |
| 4 | Riwayat tersimpan | Diuji (hapus permanen ditolak database) |
| 5 | Laporan harian/mingguan/bulanan akurat | Ringkasan diuji; modul laporan Tahap 4 |
| 6–7 | Saldo cocok; transfer bukan pemasukan/pengeluaran | Diuji |
| 8–10 | Impor, duplikat, peringatan anggaran | Belum |
| 11–14 | Tabungan, Claude, PIN, biometrik | Belum |
| 15 | Pencatatan offline | Aplikasi tidak memakai jaringan |
| 16–18 | Laptop opsional, cadangan, kunci API | Belum ada komponennya |
| 19 | Aritmetika presisi | Diuji (integer) |
| 20 | Bisa di-build dan dipasang | Menunggu GitHub Actions dan pemasangan di ponsel |

Catatan spesifikasi: bagian 3 masih menyebut "ALEX FINANCE AI"; aplikasi memakai **FINORA** sesuai bagian identitas merek.
