# Skema database (versi 1)

Definisi lengkap: `packages/finora_core/lib/src/schema.dart`.

| Tabel | Isi | Dipakai sejak |
|---|---|---|
| users | profil dan preferensi | Tahap 1 |
| accounts | rekening, saldo awal | Tahap 1 |
| transaction_categories | kategori, subkategori (`parent_id`), pos anggaran | Tahap 1 |
| transactions | buku besar | Tahap 1 |
| audit_logs | riwayat perubahan (hanya tambah) | Tahap 1 |
| budgets, budget_categories | anggaran per pos/kategori, ambang peringatan | Tahap 1 (bulanan) |
| transaction_attachments | bukti/struk | Tahap 3 |
| savings_goals, savings_contributions | tujuan tabungan | Tahap 3 |
| investments, family_support | investasi dan dukungan keluarga | Tahap 3 |
| notification_settings | pengaturan notifikasi | Tahap 3 |
| import_history | riwayat impor | Tahap 4 |
| security_settings | preferensi kunci (hash PIN di secure storage) | Tahap 6 |
| sync_devices, sync_history | sinkronisasi laptop | Tahap 7 |

## transactions

`type` menentukan kolom wajib, ditegakkan dengan CHECK:

| type | source_account_id | destination_account_id | category_id |
|---|---|---|---|
| income | kosong | wajib | wajib |
| expense | wajib | kosong | wajib |
| transfer | wajib | wajib, berbeda | kosong |

`amount` selalu positif (sen). `deleted_at` menandai hapus lunak.
