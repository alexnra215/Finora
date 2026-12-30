import 'models.dart';
import 'money.dart';

const feeCategoryId = 'exp_admin';

const defaultCategories = <Category>[
  Category(
    id: 'exp_food',
    kind: TxType.expense,
    name: 'Makanan',
    icon: 'food',
    sortOrder: 1,
  ),
  Category(
    id: 'exp_drink',
    kind: TxType.expense,
    name: 'Minuman',
    icon: 'drink',
    sortOrder: 2,
  ),
  Category(
    id: 'exp_transport',
    kind: TxType.expense,
    name: 'Transportasi',
    icon: 'transport',
    sortOrder: 3,
  ),
  Category(
    id: 'exp_fuel',
    kind: TxType.expense,
    name: 'Bensin',
    icon: 'fuel',
    sortOrder: 4,
  ),
  Category(
    id: 'exp_vehicle',
    kind: TxType.expense,
    name: 'Perawatan Kendaraan',
    icon: 'vehicle',
    sortOrder: 5,
  ),
  Category(
    id: 'exp_laundry',
    kind: TxType.expense,
    name: 'Laundry',
    icon: 'laundry',
    sortOrder: 6,
  ),
  Category(
    id: 'exp_shopping',
    kind: TxType.expense,
    name: 'Belanja',
    icon: 'shopping',
    bucket: Bucket.entertainment,
    sortOrder: 7,
  ),
  Category(
    id: 'exp_internet',
    kind: TxType.expense,
    name: 'Internet & Pulsa',
    icon: 'internet',
    sortOrder: 8,
  ),
  Category(
    id: 'exp_entertainment',
    kind: TxType.expense,
    name: 'Hiburan',
    icon: 'entertainment',
    bucket: Bucket.entertainment,
    sortOrder: 9,
  ),
  Category(
    id: 'exp_personal',
    kind: TxType.expense,
    name: 'Kebutuhan Pribadi',
    icon: 'personal',
    sortOrder: 10,
  ),
  Category(
    id: 'exp_family',
    kind: TxType.expense,
    name: 'Orang Tua & Keluarga',
    icon: 'family',
    bucket: Bucket.family,
    sortOrder: 11,
  ),
  Category(
    id: 'exp_gift',
    kind: TxType.expense,
    name: 'Hadiah',
    icon: 'gift',
    sortOrder: 12,
  ),
  Category(
    id: feeCategoryId,
    kind: TxType.expense,
    name: 'Biaya Admin',
    icon: 'fee',
    sortOrder: 13,
  ),
  Category(
    id: 'exp_health',
    kind: TxType.expense,
    name: 'Kesehatan & Perawatan',
    icon: 'health',
    sortOrder: 14,
  ),
  Category(
    id: 'exp_other',
    kind: TxType.expense,
    name: 'Pengeluaran Lain',
    icon: 'other',
    sortOrder: 15,
  ),
  Category(
    id: 'inc_salary',
    kind: TxType.income,
    name: 'Gaji',
    icon: 'salary',
    sortOrder: 1,
  ),
  Category(
    id: 'inc_extra',
    kind: TxType.income,
    name: 'Penghasilan Tambahan',
    icon: 'extra',
    sortOrder: 2,
  ),
  Category(
    id: 'inc_bonus',
    kind: TxType.income,
    name: 'Bonus',
    icon: 'bonus',
    sortOrder: 3,
  ),
  Category(
    id: 'inc_business',
    kind: TxType.income,
    name: 'Usaha',
    icon: 'business',
    sortOrder: 4,
  ),
  Category(
    id: 'inc_gift',
    kind: TxType.income,
    name: 'Hadiah Diterima',
    icon: 'gift',
    sortOrder: 5,
  ),
  Category(
    id: 'inc_other',
    kind: TxType.income,
    name: 'Pemasukan Lain',
    icon: 'other',
    sortOrder: 6,
  ),
];

class AccountTemplate {
  const AccountTemplate(this.id, this.name, this.type);

  final String id;
  final String name;
  final AccountType type;
}

const defaultAccounts = <AccountTemplate>[
  AccountTemplate('acc_bri', 'BRI', AccountType.bank),
  AccountTemplate('acc_seabank', 'SeaBank', AccountType.bank),
  AccountTemplate('acc_shopeepay', 'ShopeePay', AccountType.ewallet),
  AccountTemplate('acc_gopay', 'GoPay', AccountType.ewallet),
  AccountTemplate('acc_dana', 'DANA', AccountType.ewallet),
  AccountTemplate('acc_cash', 'Tunai', AccountType.cash),
  AccountTemplate('acc_emoney', 'E-money', AccountType.emoney),
  AccountTemplate('acc_savings', 'Tabungan', AccountType.savings),
  AccountTemplate('acc_emergency', 'Dana Darurat', AccountType.emergency),
  AccountTemplate('acc_invest', 'Investasi', AccountType.investment),
];

/// Saran awal 60/15/10/10/5; semuanya dapat diubah pengguna.
const defaultAllocationBasisPoints = <Bucket, int>{
  Bucket.living: 6000,
  Bucket.savings: 1500,
  Bucket.family: 1000,
  Bucket.entertainment: 1000,
  Bucket.investment: 500,
};

List<Allocation> suggestedAllocations(int monthlyIncome) {
  final amounts = Money.allocate(
    monthlyIncome,
    defaultAllocationBasisPoints.values.toList(),
  );
  final buckets = defaultAllocationBasisPoints.keys.toList();
  return [
    for (var i = 0; i < buckets.length; i++) Allocation(buckets[i], amounts[i]),
  ];
}
