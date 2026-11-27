/// لایه ذخیره‌سازی محلی (Hive) — کاملاً آفلاین، بدون سرور.
library;

import 'dart:convert';

import 'package:hive_flutter/hive_flutter.dart';

import '../models/loan.dart';

class StorageService {
  StorageService._();

  static final StorageService instance = StorageService._();

  static const String _boxName = 'aqsat_db';
  static const String _loansKey = 'loans_json';

  late Box<String> _box;
  bool _ready = false;

  Future<void> init() async {
    if (_ready) return;
    await Hive.initFlutter('modiriat_aqsat');
    _box = await Hive.openBox<String>(_boxName);
    _ready = true;
  }

  /// خواندن همه وام‌ها
  List<Loan> loadLoans() {
    if (!_ready) return [];
    final raw = _box.get(_loansKey);
    if (raw == null || raw.isEmpty) return [];
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! List) return [];
      final loans = <Loan>[];
      for (final item in decoded) {
        try {
          if (item is Map) {
            loans.add(Loan.fromMap(Map<String, dynamic>.from(item)));
          }
        } catch (_) {
          // رکورد خراب نادیده گرفته می‌شود
        }
      }
      return loans;
    } catch (_) {
      return [];
    }
  }

  /// ذخیره همه وام‌ها
  Future<void> saveLoans(List<Loan> loans) async {
    if (!_ready) return;
    final json = jsonEncode(loans.map((l) => l.toMap()).toList());
    await _box.put(_loansKey, json);
  }

  /// خروجی JSON کامل برای پشتیبان‌گیری
  String exportJson(List<Loan> loans) {
    final payload = {
      'app': 'modiriat_aqsat',
      'schema': 1,
      'exportedAt': DateTime.now().toIso8601String(),
      'loans': loans.map((l) => l.toMap()).toList(),
    };
    return const JsonEncoder.withIndent('  ').convert(payload);
  }

  /// بازیابی از متن JSON؛ تعداد وام‌های معتبر واردشده را برمی‌گرداند.
  /// [replace] = true => جایگزینی کامل داده فعلی
  Future<int> importJson(String raw, {required bool replace}) async {
    final decoded = jsonDecode(raw);
    if (decoded is! Map) {
      throw const FormatException('invalid-backup');
    }
    final listNode = decoded['loans'];
    if (listNode is! List) {
      throw const FormatException('invalid-backup');
    }
    final loans = <Loan>[];
    for (final item in listNode) {
      try {
        if (item is Map) {
          loans.add(Loan.fromMap(Map<String, dynamic>.from(item)));
        }
      } catch (_) {}
    }
    if (loans.isEmpty) {
      throw const FormatException('invalid-backup');
    }
    if (replace) {
      await saveLoans(loans);
    } else {
      final current = loadLoans();
      await saveLoans([...current, ...loans]);
    }
    return loans.length;
  }
}
