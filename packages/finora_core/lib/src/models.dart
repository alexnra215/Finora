enum TxType {
  income('Pemasukan'),
  expense('Pengeluaran'),
  transfer('Transfer');

  const TxType(this.label);
  final String label;
}

enum TxStatus {
  confirmed('Terkonfirmasi'),
  pending('Tertunda');

  const TxStatus(this.label);
  final String label;
}

enum AccountType {
  bank('Bank'),
  ewallet('Dompet digital'),
  cash('Tunai'),
  emoney('Uang elektronik'),
  savings('Tabungan'),
  emergency('Dana darurat'),
  investment('Investasi');

  const AccountType(this.label);
  final String label;

  /// Saldo yang siap dibelanjakan.
  static const spendable = {bank, ewallet, cash, emoney};
  static const saving = {savings, emergency};
}

enum Bucket {
  living('Kebutuhan hidup'),
  savings('Tabungan'),
  family('Orang tua & keluarga'),
  entertainment('Hiburan'),
  investment('Investasi');

  const Bucket(this.label);
  final String label;

  /// Pos yang berisi belanja (bukan pemindahan ke tabungan/investasi).
  bool get isConsumption => this != savings && this != investment;
}

T _byName<T extends Enum>(List<T> values, Object? name) =>
    values.firstWhere((v) => v.name == name);

class Account {
  const Account({
    required this.id,
    required this.name,
    required this.type,
    this.openingBalance = 0,
    this.description = '',
    this.archived = false,
    this.sortOrder = 0,
    required this.createdAt,
    required this.updatedAt,
  });

  final String id;
  final String name;
  final AccountType type;
  final int openingBalance;
  final String description;
  final bool archived;
  final int sortOrder;
  final String createdAt;
  final String updatedAt;

  Map<String, Object?> toMap() => {
    'id': id,
    'name': name,
    'type': type.name,
    'opening_balance': openingBalance,
    'description': description,
    'archived': archived ? 1 : 0,
    'sort_order': sortOrder,
    'created_at': createdAt,
    'updated_at': updatedAt,
  };

  factory Account.fromMap(Map<String, Object?> m) => Account(
    id: m['id'] as String,
    name: m['name'] as String,
    type: _byName(AccountType.values, m['type']),
    openingBalance: m['opening_balance'] as int,
    description: m['description'] as String,
    archived: m['archived'] == 1,
    sortOrder: m['sort_order'] as int,
    createdAt: m['created_at'] as String,
    updatedAt: m['updated_at'] as String,
  );
}

class Category {
  const Category({
    required this.id,
    this.parentId,
    required this.kind,
    required this.name,
    this.icon = 'other',
    this.bucket,
    this.archived = false,
    this.sortOrder = 0,
  });

  final String id;
  final String? parentId;

  /// Hanya [TxType.income] atau [TxType.expense].
  final TxType kind;
  final String name;
  final String icon;

  /// Pos anggaran untuk kategori pengeluaran; null = kebutuhan hidup.
  final Bucket? bucket;
  final bool archived;
  final int sortOrder;

  Map<String, Object?> toMap() => {
    'id': id,
    'parent_id': parentId,
    'kind': kind.name,
    'name': name,
    'icon': icon,
    'bucket': bucket?.name,
    'archived': archived ? 1 : 0,
    'sort_order': sortOrder,
  };

  factory Category.fromMap(Map<String, Object?> m) => Category(
    id: m['id'] as String,
    parentId: m['parent_id'] as String?,
    kind: _byName(TxType.values, m['kind']),
    name: m['name'] as String,
    icon: m['icon'] as String,
    bucket: m['bucket'] == null ? null : _byName(Bucket.values, m['bucket']),
    archived: m['archived'] == 1,
    sortOrder: m['sort_order'] as int,
  );
}

class Txn {
  const Txn({
    required this.id,
    required this.type,
    this.status = TxStatus.confirmed,
    required this.amount,
    required this.date,
    required this.time,
    this.categoryId,
    this.sourceAccountId,
    this.destinationAccountId,
    this.description = '',
    this.notes = '',
    this.dataSource = 'manual',
    this.groupId,
    this.revision = 1,
    required this.createdAt,
    required this.updatedAt,
    this.deletedAt,
  });

  final String id;
  final TxType type;
  final TxStatus status;
  final int amount;
  final String date;
  final String time;
  final String? categoryId;
  final String? sourceAccountId;
  final String? destinationAccountId;
  final String description;
  final String notes;
  final String dataSource;

  /// Menghubungkan transfer dengan biaya adminnya.
  final String? groupId;
  final int revision;
  final String createdAt;
  final String updatedAt;
  final String? deletedAt;

  bool get isDeleted => deletedAt != null;

  /// Hanya transaksi terkonfirmasi yang belum dihapus yang mengubah saldo.
  bool get countsToBalance => !isDeleted && status == TxStatus.confirmed;

  Map<String, Object?> toMap() => {
    'id': id,
    'type': type.name,
    'status': status.name,
    'amount': amount,
    'occurred_date': date,
    'occurred_time': time,
    'category_id': categoryId,
    'source_account_id': sourceAccountId,
    'destination_account_id': destinationAccountId,
    'description': description,
    'notes': notes,
    'data_source': dataSource,
    'group_id': groupId,
    'revision': revision,
    'created_at': createdAt,
    'updated_at': updatedAt,
    'deleted_at': deletedAt,
  };

  factory Txn.fromMap(Map<String, Object?> m) => Txn(
    id: m['id'] as String,
    type: _byName(TxType.values, m['type']),
    status: _byName(TxStatus.values, m['status']),
    amount: m['amount'] as int,
    date: m['occurred_date'] as String,
    time: m['occurred_time'] as String,
    categoryId: m['category_id'] as String?,
    sourceAccountId: m['source_account_id'] as String?,
    destinationAccountId: m['destination_account_id'] as String?,
    description: m['description'] as String,
    notes: m['notes'] as String,
    dataSource: m['data_source'] as String,
    groupId: m['group_id'] as String?,
    revision: m['revision'] as int,
    createdAt: m['created_at'] as String,
    updatedAt: m['updated_at'] as String,
    deletedAt: m['deleted_at'] as String?,
  );
}

class Profile {
  const Profile({
    this.name = '',
    this.monthlyIncome = 300000000,
    this.salaryDay = 1,
    this.financialGoal = '',
    this.riskProfile = 'conservative',
    this.themeMode = 'system',
    this.hideBalances = false,
    required this.createdAt,
    required this.updatedAt,
  });

  static const riskLabels = {
    'conservative': 'Konservatif',
    'moderate': 'Moderat',
    'aggressive': 'Agresif',
  };

  final String name;
  final int monthlyIncome;
  final int salaryDay;
  final String financialGoal;
  final String riskProfile;
  final String themeMode;
  final bool hideBalances;
  final String createdAt;
  final String updatedAt;

  Profile copyWith({
    String? name,
    int? monthlyIncome,
    int? salaryDay,
    String? financialGoal,
    String? riskProfile,
    String? themeMode,
    bool? hideBalances,
    String? updatedAt,
  }) => Profile(
    name: name ?? this.name,
    monthlyIncome: monthlyIncome ?? this.monthlyIncome,
    salaryDay: salaryDay ?? this.salaryDay,
    financialGoal: financialGoal ?? this.financialGoal,
    riskProfile: riskProfile ?? this.riskProfile,
    themeMode: themeMode ?? this.themeMode,
    hideBalances: hideBalances ?? this.hideBalances,
    createdAt: createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
  );

  Map<String, Object?> toMap() => {
    'id': 'me',
    'name': name,
    'monthly_income': monthlyIncome,
    'salary_day': salaryDay,
    'financial_goal': financialGoal,
    'risk_profile': riskProfile,
    'theme_mode': themeMode,
    'hide_balances': hideBalances ? 1 : 0,
    'created_at': createdAt,
    'updated_at': updatedAt,
  };

  factory Profile.fromMap(Map<String, Object?> m) => Profile(
    name: m['name'] as String,
    monthlyIncome: m['monthly_income'] as int,
    salaryDay: m['salary_day'] as int,
    financialGoal: m['financial_goal'] as String,
    riskProfile: m['risk_profile'] as String,
    themeMode: m['theme_mode'] as String,
    hideBalances: m['hide_balances'] == 1,
    createdAt: m['created_at'] as String,
    updatedAt: m['updated_at'] as String,
  );
}

class Allocation {
  const Allocation(this.bucket, this.amount);

  final Bucket bucket;
  final int amount;
}
