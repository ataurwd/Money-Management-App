class Tables {
  static const String categories = 'categories';
  static const String people = 'people';
  static const String debts = 'debts';
  static const String transactions = 'transactions';

  static const String createCategoriesTable = '''
    CREATE TABLE IF NOT EXISTS categories (
      id TEXT PRIMARY KEY,
      name TEXT NOT NULL,
      type TEXT NOT NULL,
      icon_name TEXT NOT NULL,
      color_hex TEXT NOT NULL,
      is_default INTEGER NOT NULL DEFAULT 0,
      created_at INTEGER NOT NULL
    );
  ''';

  static const String createPeopleTable = '''
    CREATE TABLE IF NOT EXISTS people (
      id TEXT PRIMARY KEY,
      name TEXT NOT NULL,
      phone_number TEXT,
      note TEXT,
      created_at INTEGER NOT NULL,
      updated_at INTEGER NOT NULL
    );
  ''';

  static const String createDebtsTable = '''
    CREATE TABLE IF NOT EXISTS debts (
      id TEXT PRIMARY KEY,
      person_id TEXT NOT NULL,
      type TEXT NOT NULL,
      amount INTEGER NOT NULL,
      repaid_amount INTEGER NOT NULL DEFAULT 0,
      date TEXT NOT NULL,
      due_date TEXT,
      note TEXT,
      created_at INTEGER NOT NULL,
      updated_at INTEGER NOT NULL,
      FOREIGN KEY (person_id) REFERENCES people(id) ON DELETE CASCADE
    );
  ''';

  static const String createTransactionsTable = '''
    CREATE TABLE IF NOT EXISTS transactions (
      id TEXT PRIMARY KEY,
      type TEXT NOT NULL,
      amount INTEGER NOT NULL,
      date TEXT NOT NULL,
      time TEXT,
      category_id TEXT,
      person_id TEXT,
      debt_id TEXT,
      note TEXT,
      created_at INTEGER NOT NULL,
      updated_at INTEGER NOT NULL,
      FOREIGN KEY (category_id) REFERENCES categories(id) ON DELETE SET NULL,
      FOREIGN KEY (person_id) REFERENCES people(id) ON DELETE SET NULL,
      FOREIGN KEY (debt_id) REFERENCES debts(id) ON DELETE CASCADE
    );
  ''';

  static const List<String> createIndices = [
    'CREATE INDEX IF NOT EXISTS idx_trans_date ON transactions(date);',
    'CREATE INDEX IF NOT EXISTS idx_trans_type ON transactions(type);',
    'CREATE INDEX IF NOT EXISTS idx_trans_cat ON transactions(category_id);',
    'CREATE INDEX IF NOT EXISTS idx_trans_person ON transactions(person_id);',
    'CREATE INDEX IF NOT EXISTS idx_trans_debt ON transactions(debt_id);',
    'CREATE INDEX IF NOT EXISTS idx_debts_person ON debts(person_id);',
  ];
}
