import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import '../models/models.dart';

/// Offline-first local storage. Everything lives in a single SQLite database
/// on the device — no server, no internet required, ever.
class AppDatabase {
  AppDatabase._();

  static final AppDatabase instance = AppDatabase._();

  static const _dbName = 'aghsat.db';
  static const _dbVersion = 5;

  Database? _db;

  Future<Database> get database async {
    final existing = _db;
    if (existing != null && existing.isOpen) return existing;
    final opened = await _open();
    _db = opened;
    return opened;
  }

  Future<Database> _open() async {
    final dir = await getDatabasesPath();
    return openDatabase(
      p.join(dir, _dbName),
      version: _dbVersion,
      onCreate: _onCreate,
      onUpgrade: _onUpgrade,
      onOpen: _onOpen,
    );
  }

  Future<void> _onCreate(Database db, int version) async {
    await db.execute('''
      CREATE TABLE loans (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        title TEXT NOT NULL,
        owner TEXT,
        amount INTEGER NOT NULL,
        total INTEGER NOT NULL,
        cycle TEXT NOT NULL,
        cycle_days INTEGER NOT NULL DEFAULT 30,
        start_jy INTEGER NOT NULL,
        start_jm INTEGER NOT NULL,
        start_jd INTEGER NOT NULL,
        leads TEXT NOT NULL DEFAULT '0',
        hour INTEGER NOT NULL DEFAULT 9,
        minute INTEGER NOT NULL DEFAULT 0,
        created_at TEXT NOT NULL,
        completed_at TEXT
      )
    ''');
    await db.execute('''
      CREATE TABLE installments (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        loan_id INTEGER NOT NULL,
        seq INTEGER NOT NULL,
        jy INTEGER NOT NULL,
        jm INTEGER NOT NULL,
        jd INTEGER NOT NULL,
        jdn INTEGER NOT NULL,
        amount INTEGER NOT NULL,
        paid INTEGER NOT NULL DEFAULT 0,
        paid_at TEXT,
        tracking_code TEXT,
        pay_note TEXT,
        FOREIGN KEY (loan_id) REFERENCES loans (id) ON DELETE CASCADE
      )
    ''');
    await db.execute(
      'CREATE INDEX idx_installments_loan ON installments (loan_id, seq)',
    );
    await _createNotificationLogTable(db);
    await _createSettingsTable(db);
  }

  Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 2) {
      await _createNotificationLogTable(db);
    }
    if (oldVersion < 3) {
      // Payment receipts (v1.3.0) + app-lock settings storage.
      await db.execute(
        'ALTER TABLE installments ADD COLUMN tracking_code TEXT',
      );
      await db.execute('ALTER TABLE installments ADD COLUMN pay_note TEXT');
      await _createSettingsTable(db);
    }
    if (oldVersion < 4) {
      // «افزودن اقساط دیگران» (v1.7.0): optional person name on a loan.
      await db.execute('ALTER TABLE loans ADD COLUMN owner TEXT');
    }
    if (oldVersion < 5) {
      // v1.7.3 — schema self-heal (see [_migrateOwnerColumn]).
      await _migrateOwnerColumn(db);
    }
  }

  // -----------------------------------------------------------------
  // v1.7.3 — «ثبت ناموفق قسط جدید» / no column named owner.
  //
  // History of the bug: v1.6.0 shipped the person-name column as
  // `owner_name` and stamped the DB version 4. v1.7.0 renamed the Dart
  // model field to `owner` and put the ALTER behind `oldVersion < 4` —
  // which never re-runs on devices already at v4. Their loans table kept
  // `owner_name` only, so INSERT INTO loans(… owner …) failed with
  // DatabaseException(table loans has no column named owner).
  //
  // The repair is IDEMPOTENT and self-healing: it reads PRAGMA
  // table_info and adds `owner` only when missing, preserving any
  // person names stored under the old `owner_name` column. It runs
  // both from onUpgrade (<5) and from onOpen (every launch), so any
  // device in ANY inconsistent historical state converges to the
  // correct schema without losing data.
  // -----------------------------------------------------------------
  Future<void> _migrateOwnerColumn(Database db) async {
    final cols = await db.rawQuery('PRAGMA table_info(loans)');
    final names = cols.map((c) => c['name'] as String).toSet();
    if (names.contains('owner')) return;
    await db.execute('ALTER TABLE loans ADD COLUMN owner TEXT');
    if (names.contains('owner_name')) {
      // Carry over person names recorded under the v1.6.0 column name.
      await db.execute('UPDATE loans SET owner = owner_name');
    }
  }

  /// Cheap safety net on EVERY open — converges any legacy schema state.
  Future<void> _onOpen(Database db) async {
    await _migrateOwnerColumn(db);
  }

  Future<void> _createSettingsTable(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS settings (
        key TEXT PRIMARY KEY,
        value TEXT NOT NULL
      )
    ''');
  }

  // ---------------- Settings (app lock etc.) ----------------

  Future<String?> getSetting(String key) async {
    final db = await database;
    final rows = await db.query(
      'settings',
      where: 'key = ?',
      whereArgs: [key],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return rows.first['value'] as String;
  }

  Future<void> setSetting(String key, String value) async {
    final db = await database;
    await db.insert(
      'settings',
      {'key': key, 'value': value},
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> removeSetting(String key) async {
    final db = await database;
    await db.delete('settings', where: 'key = ?', whereArgs: [key]);
  }

  Future<void> _createNotificationLogTable(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS notification_log (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        loan_id INTEGER NOT NULL,
        loan_title TEXT NOT NULL,
        installment_id INTEGER,
        seq INTEGER NOT NULL,
        amount INTEGER NOT NULL,
        lead_days INTEGER NOT NULL,
        fire_at TEXT NOT NULL,
        due_jy INTEGER NOT NULL,
        due_jm INTEGER NOT NULL,
        due_jd INTEGER NOT NULL,
        read INTEGER NOT NULL DEFAULT 0,
        created_at TEXT NOT NULL,
        UNIQUE (loan_id, seq, lead_days)
      )
    ''');
    await db.execute(
      'CREATE INDEX IF NOT EXISTS idx_notification_log_fire '
      'ON notification_log (fire_at DESC)',
    );
  }

  // ---------------- Loans ----------------

  Future<int> insertLoan(Loan loan) async {
    final db = await database;
    final map = loan.toMap()..['id'] = null;
    return db.insert('loans', map);
  }

  Future<Loan?> getLoan(int id) async {
    final db = await database;
    final rows = await db.query('loans', where: 'id = ?', whereArgs: [id]);
    if (rows.isEmpty) return null;
    return Loan.fromMap(rows.first);
  }

  Future<List<Loan>> getAllLoans() async {
    final db = await database;
    final rows = await db.query('loans', orderBy: 'id DESC');
    return rows.map(Loan.fromMap).toList();
  }

  Future<void> updateLoanMeta(Loan loan) async {
    final db = await database;
    await db.update(
      'loans',
      loan.toMap()..remove('id'),
      where: 'id = ?',
      whereArgs: [loan.id],
    );
  }

  Future<void> setLoanCompleted(int loanId, DateTime? completedAt) async {
    final db = await database;
    await db.update(
      'loans',
      {'completed_at': completedAt?.toIso8601String()},
      where: 'id = ?',
      whereArgs: [loanId],
    );
  }

  Future<void> deleteLoan(int loanId) async {
    final db = await database;
    await db.transaction((txn) async {
      await txn
          .delete('installments', where: 'loan_id = ?', whereArgs: [loanId]);
      await txn.delete('loans', where: 'id = ?', whereArgs: [loanId]);
    });
  }

  // ---------------- Installments ----------------

  Future<List<Installment>> insertInstallments(
    List<Installment> installments,
  ) async {
    final db = await database;
    final out = <Installment>[];
    await db.transaction((txn) async {
      for (final inst in installments) {
        final map = inst.toMap()..['id'] = null;
        final id = await txn.insert('installments', map);
        out.add(inst.copyWith(id: id));
      }
    });
    return out;
  }

  Future<Installment?> getInstallment(int id) async {
    final db = await database;
    final rows =
        await db.query('installments', where: 'id = ?', whereArgs: [id]);
    if (rows.isEmpty) return null;
    return Installment.fromMap(rows.first);
  }

  Future<List<Installment>> installmentsOfLoan(int loanId) async {
    final db = await database;
    final rows = await db.query(
      'installments',
      where: 'loan_id = ?',
      whereArgs: [loanId],
      orderBy: 'seq ASC',
    );
    return rows.map(Installment.fromMap).toList();
  }

  Future<void> updateInstallment(Installment installment) async {
    final db = await database;
    await db.update(
      'installments',
      installment.toMap()..remove('id'),
      where: 'id = ?',
      whereArgs: [installment.id],
    );
  }

  /// Regenerates all installments of a loan (used after editing a loan).
  Future<void> replaceInstallments(
    int loanId,
    List<Installment> installments,
  ) async {
    final db = await database;
    await db.transaction((txn) async {
      await txn
          .delete('installments', where: 'loan_id = ?', whereArgs: [loanId]);
      for (final inst in installments) {
        final map = inst.toMap()..['id'] = null;
        await txn.insert('installments', map);
      }
    });
  }

  /// Full replace used by backup import.
  Future<void> replaceAll(
    List<Loan> loans,
    List<Installment> installments,
  ) async {
    final db = await database;
    await db.transaction((txn) async {
      await txn.delete('installments');
      await txn.delete('loans');
      for (final loan in loans) {
        final map = loan.toMap()..['id'] = loan.id;
        await txn.insert('loans', map);
      }
      for (final inst in installments) {
        final map = inst.toMap()..['id'] = inst.id;
        await txn.insert('installments', map);
      }
    });
  }

  // ---------------- Notification history (in-app log) ----------------

  /// Inserts fired-reminder entries; duplicates (same loan + installment +
  /// lead) are ignored so repeated syncs never create doubles.
  Future<void> insertNotificationLogEntries(
    List<NotificationLogEntry> entries,
  ) async {
    if (entries.isEmpty) return;
    final db = await database;
    await db.transaction((txn) async {
      for (final entry in entries) {
        final map = entry.toMap()
          ..['id'] = null
          ..['created_at'] = DateTime.now().toIso8601String();
        await txn.insert(
          'notification_log',
          map,
          conflictAlgorithm: ConflictAlgorithm.ignore,
        );
      }
    });
  }

  /// Newest-first in-app notification history.
  Future<List<NotificationLogEntry>> notificationLog({int limit = 60}) async {
    final db = await database;
    final rows = await db.query(
      'notification_log',
      orderBy: 'fire_at DESC, id DESC',
      limit: limit,
    );
    return rows.map(NotificationLogEntry.fromMap).toList();
  }

  Future<int> unreadNotificationCount() async {
    final db = await database;
    final result = await db.rawQuery(
      'SELECT COUNT(*) AS c FROM notification_log WHERE read = 0',
    );
    return Sqflite.firstIntValue(result) ?? 0;
  }

  /// «خوانده شد» — marks every history entry as read.
  Future<void> markAllNotificationsRead() async {
    final db = await database;
    await db.update('notification_log', {'read': 1});
  }

  /// «پاک کردن همه» — removes every history entry.
  Future<void> clearNotificationLog() async {
    final db = await database;
    await db.delete('notification_log');
  }

  /// Removes history rows of a deleted loan so they don't dangle.
  Future<void> deleteNotificationLogForLoan(int loanId) async {
    final db = await database;
    await db.delete(
      'notification_log',
      where: 'loan_id = ?',
      whereArgs: [loanId],
    );
  }
}
