# Rencana dan status

| Tahap | Isi | Status |
|---|---|---|
| 1 | Fondasi, onboarding, dashboard, rekening, pencatatan | Kode selesai; build dan tes otomatis lulus; belum diuji di ponsel |
| 2 | Riwayat, transfer, pencarian, filter, perhitungan | Kode selesai; build dan tes otomatis lulus; belum diuji di ponsel |
| 3 | Anggaran harian/mingguan/kategori, rollover, peringatan, tabungan, keluarga, hiburan, investasi, lampiran struk | Sebagian: batas harian/mingguan/kategori, peringatan dalam aplikasi, tujuan tabungan. Sisanya belum |
| 4 | Impor CSV/Excel, deteksi duplikat, laporan PDF/Excel/CSV | Belum |
| 5 | Proxy backend dan FINORA Intelligence | Belum (butuh kunci API Anthropic) |
| 6 | PIN, biometrik, kunci otomatis, cadangan terenkripsi | Belum |
| 7 | Layanan sinkron Windows | Belum |
| 8 | Pengujian menyeluruh dan APK rilis | Belum |

## Kriteria penerimaan

| # | Kriteria | Status |
|---|---|---|
| 1–3 | Catat pemasukan, pengeluaran, transfer | Logika dan penyimpanan diuji; layar belum diuji di perangkat |
| 4 | Riwayat tersimpan | Diuji (hapus permanen ditolak database) |
| 5 | Laporan harian/mingguan/bulanan akurat | Ringkasan diuji; modul laporan Tahap 4 |
| 6–7 | Saldo cocok; transfer bukan pemasukan/pengeluaran | Diuji |
| 8–9 | Impor, duplikat | Belum |
| 10 | Peringatan anggaran | Dalam aplikasi: logika diuji. Notifikasi Android belum |
| 11 | Progres tabungan akurat | Logika dan penyimpanan diuji |
| 12–14 | Claude, PIN, biometrik | Belum |
| 15 | Pencatatan offline | Aplikasi tidak memakai jaringan |
| 16–18 | Laptop opsional, cadangan, kunci API | Belum ada komponennya |
| 19 | Aritmetika presisi | Diuji (integer) |
| 20 | Bisa di-build dan dipasang | APK berhasil di-build di GitHub Actions (30/12/2026); pemasangan di ponsel belum diverifikasi |

Catatan spesifikasi: bagian 3 masih menyebut "ALEX FINANCE AI"; aplikasi memakai **FINORA** sesuai bagian identitas merek.
