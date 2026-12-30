/// Skema SQLite. Perubahan berikutnya ditambahkan sebagai versi baru di
/// [migrations]; versi lama tidak boleh diubah setelah dirilis.
const schemaVersion = 1;

const migrations = <int, List<String>>{1: _v1};

const _v1 = <String>[
  '''CREATE TABLE users (
    id TEXT PRIMARY KEY,
    name TEXT NOT NULL DEFAULT '',
    monthly_income INTEGER NOT NULL CHECK (monthly_income >= 0),
    salary_day INTEGER NOT NULL DEFAULT 1 CHECK (salary_day BETWEEN 1 AND 31),
    currency TEXT NOT NULL DEFAULT 'IDR',
    language TEXT NOT NULL DEFAULT 'id',
    timezone TEXT NOT NULL DEFAULT 'Asia/Jakarta',
    date_format TEXT NOT NULL DEFAULT 'DD/MM/YYYY',
    financial_goal TEXT NOT NULL DEFAULT '',
    risk_profile TEXT NOT NULL DEFAULT 'conservative'
      CHECK (risk_profile IN ('conservative','moderate','aggressive')),
    theme_mode TEXT NOT NULL DEFAULT 'system'
      CHECK (theme_mode IN ('system','light','dark')),
    hide_balances INTEGER NOT NULL DEFAULT 0,
    created_at TEXT NOT NULL,
    updated_at TEXT NOT NULL
  )''',
  '''CREATE TABLE accounts (
    id TEXT PRIMARY KEY,
    name TEXT NOT NULL CHECK (length(trim(name)) > 0),
    type TEXT NOT NULL CHECK (type IN
      ('bank','ewallet','cash','emoney','savings','emergency','investment')),
    opening_balance INTEGER NOT NULL DEFAULT 0,
    description TEXT NOT NULL DEFAULT '',
    archived INTEGER NOT NULL DEFAULT 0,
    sort_order INTEGER NOT NULL DEFAULT 0,
    created_at TEXT NOT NULL,
    updated_at TEXT NOT NULL
  )''',
  '''CREATE TABLE transaction_categories (
    id TEXT PRIMARY KEY,
    parent_id TEXT REFERENCES transaction_categories(id),
    kind TEXT NOT NULL CHECK (kind IN ('income','expense')),
    name TEXT NOT NULL CHECK (length(trim(name)) > 0),
    icon TEXT NOT NULL DEFAULT 'other',
    bucket TEXT CHECK (bucket IN ('living','family','entertainment')),
    archived INTEGER NOT NULL DEFAULT 0,
    sort_order INTEGER NOT NULL DEFAULT 0
  )''',
  '''CREATE TABLE transactions (
    id TEXT PRIMARY KEY,
    type TEXT NOT NULL CHECK (type IN ('income','expense','transfer')),
    status TEXT NOT NULL DEFAULT 'confirmed'
      CHECK (status IN ('confirmed','pending')),
    amount INTEGER NOT NULL CHECK (amount > 0),
    occurred_date TEXT NOT NULL CHECK (length(occurred_date) = 10),
    occurred_time TEXT NOT NULL CHECK (length(occurred_time) = 5),
    category_id TEXT REFERENCES transaction_categories(id),
    source_account_id TEXT REFERENCES accounts(id),
    destination_account_id TEXT REFERENCES accounts(id),
    description TEXT NOT NULL DEFAULT '',
    notes TEXT NOT NULL DEFAULT '',
    data_source TEXT NOT NULL DEFAULT 'manual'
      CHECK (data_source IN ('manual','import','sync')),
    group_id TEXT,
    external_ref TEXT,
    import_fingerprint TEXT,
    revision INTEGER NOT NULL DEFAULT 1,
    created_at TEXT NOT NULL,
    updated_at TEXT NOT NULL,
    deleted_at TEXT,
    CHECK (
      (type = 'income' AND source_account_id IS NULL
        AND destination_account_id IS NOT NULL AND category_id IS NOT NULL) OR
      (type = 'expense' AND source_account_id IS NOT NULL
        AND destination_account_id IS NULL AND category_id IS NOT NULL) OR
      (type = 'transfer' AND source_account_id IS NOT NULL
        AND destination_account_id IS NOT NULL
        AND source_account_id <> destination_account_id
        AND category_id IS NULL)
    )
  )''',
  'CREATE INDEX idx_tx_date ON transactions(occurred_date, occurred_time)',
  'CREATE INDEX idx_tx_source ON transactions(source_account_id)',
  'CREATE INDEX idx_tx_destination ON transactions(destination_account_id)',
  'CREATE INDEX idx_tx_category ON transactions(category_id)',
  'CREATE INDEX idx_tx_group ON transactions(group_id)',
  'CREATE INDEX idx_tx_fingerprint ON transactions(import_fingerprint)',
  // Riwayat tidak boleh hilang: transaksi hanya boleh dihapus secara lunak.
  '''CREATE TRIGGER transactions_no_hard_delete BEFORE DELETE ON transactions
    BEGIN SELECT RAISE(ABORT, 'transaksi tidak boleh dihapus permanen'); END''',
  '''CREATE TABLE transaction_attachments (
    id TEXT PRIMARY KEY,
    transaction_id TEXT NOT NULL REFERENCES transactions(id),
    file_path TEXT NOT NULL,
    mime_type TEXT NOT NULL,
    created_at TEXT NOT NULL
  )''',
  '''CREATE TABLE budgets (
    id TEXT PRIMARY KEY,
    period TEXT NOT NULL CHECK (period IN ('monthly','weekly','daily')),
    start_date TEXT,
    rollover INTEGER NOT NULL DEFAULT 0,
    created_at TEXT NOT NULL,
    updated_at TEXT NOT NULL
  )''',
  '''CREATE TABLE budget_categories (
    id TEXT PRIMARY KEY,
    budget_id TEXT NOT NULL REFERENCES budgets(id) ON DELETE CASCADE,
    bucket TEXT CHECK (bucket IN
      ('living','savings','family','entertainment','investment')),
    category_id TEXT REFERENCES transaction_categories(id),
    amount INTEGER NOT NULL CHECK (amount >= 0),
    alert_thresholds TEXT NOT NULL DEFAULT '50,75,90,100',
    sort_order INTEGER NOT NULL DEFAULT 0
  )''',
  '''CREATE TABLE savings_goals (
    id TEXT PRIMARY KEY,
    name TEXT NOT NULL,
    account_id TEXT REFERENCES accounts(id),
    target_amount INTEGER NOT NULL CHECK (target_amount > 0),
    target_date TEXT,
    monthly_contribution INTEGER NOT NULL DEFAULT 0,
    archived INTEGER NOT NULL DEFAULT 0,
    created_at TEXT NOT NULL,
    updated_at TEXT NOT NULL
  )''',
  '''CREATE TABLE savings_contributions (
    id TEXT PRIMARY KEY,
    goal_id TEXT NOT NULL REFERENCES savings_goals(id),
    transaction_id TEXT REFERENCES transactions(id),
    amount INTEGER NOT NULL CHECK (amount <> 0),
    occurred_date TEXT NOT NULL,
    created_at TEXT NOT NULL
  )''',
  '''CREATE TABLE investments (
    id TEXT PRIMARY KEY,
    account_id TEXT REFERENCES accounts(id),
    instrument_type TEXT NOT NULL,
    name TEXT NOT NULL,
    principal INTEGER NOT NULL DEFAULT 0,
    opened_date TEXT,
    notes TEXT NOT NULL DEFAULT '',
    created_at TEXT NOT NULL,
    updated_at TEXT NOT NULL
  )''',
  '''CREATE TABLE family_support (
    id TEXT PRIMARY KEY,
    recipient TEXT NOT NULL,
    monthly_amount INTEGER NOT NULL CHECK (monthly_amount >= 0),
    reminder_day INTEGER CHECK (reminder_day BETWEEN 1 AND 31),
    active INTEGER NOT NULL DEFAULT 1,
    created_at TEXT NOT NULL,
    updated_at TEXT NOT NULL
  )''',
  // Hash PIN tidak disimpan di sini, melainkan di secure storage Android.
  '''CREATE TABLE security_settings (
    id INTEGER PRIMARY KEY CHECK (id = 1),
    pin_enabled INTEGER NOT NULL DEFAULT 0,
    biometric_enabled INTEGER NOT NULL DEFAULT 0,
    auto_lock_minutes INTEGER NOT NULL DEFAULT 5,
    lock_on_leave INTEGER NOT NULL DEFAULT 0,
    hide_in_switcher INTEGER NOT NULL DEFAULT 0
  )''',
  '''CREATE TABLE notification_settings (
    key TEXT PRIMARY KEY,
    enabled INTEGER NOT NULL DEFAULT 1,
    value TEXT
  )''',
  '''CREATE TABLE sync_devices (
    id TEXT PRIMARY KEY,
    name TEXT NOT NULL,
    token_hash TEXT NOT NULL,
    paired_at TEXT NOT NULL,
    revoked_at TEXT
  )''',
  '''CREATE TABLE sync_history (
    id TEXT PRIMARY KEY,
    device_id TEXT NOT NULL REFERENCES sync_devices(id),
    started_at TEXT NOT NULL,
    finished_at TEXT,
    status TEXT NOT NULL,
    sent_count INTEGER NOT NULL DEFAULT 0,
    received_count INTEGER NOT NULL DEFAULT 0,
    conflict_count INTEGER NOT NULL DEFAULT 0,
    error TEXT
  )''',
  '''CREATE TABLE import_history (
    id TEXT PRIMARY KEY,
    source TEXT NOT NULL,
    file_name TEXT NOT NULL,
    imported_at TEXT NOT NULL,
    row_count INTEGER NOT NULL,
    imported_count INTEGER NOT NULL,
    duplicate_count INTEGER NOT NULL
  )''',
  '''CREATE TABLE audit_logs (
    id TEXT PRIMARY KEY,
    entity_type TEXT NOT NULL,
    entity_id TEXT NOT NULL,
    action TEXT NOT NULL CHECK (action IN ('create','update','delete','restore')),
    before_json TEXT,
    after_json TEXT,
    created_at TEXT NOT NULL
  )''',
  'CREATE INDEX idx_audit_entity ON audit_logs(entity_id, created_at)',
  '''CREATE TRIGGER audit_no_update BEFORE UPDATE ON audit_logs
    BEGIN SELECT RAISE(ABORT, 'log audit tidak boleh diubah'); END''',
  '''CREATE TRIGGER audit_no_delete BEFORE DELETE ON audit_logs
    BEGIN SELECT RAISE(ABORT, 'log audit tidak boleh dihapus'); END''',
];
