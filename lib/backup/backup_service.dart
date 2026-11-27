import 'dart:convert';
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:share_plus/share_plus.dart';
import 'package:shamsi_date/shamsi_date.dart';

import '../core/utils/format.dart';
import '../data/models/models.dart';

class BackupData {
  BackupData({required this.loans, required this.installments});

  final List<Loan> loans;
  final List<Installment> installments;
}

/// JSON backup: export through the Android share sheet (save to Drive,
/// Telegram, file manager…), import through the native file picker.
class BackupService {
  BackupService._();

  static const int _version = 1;

  static Map<String, dynamic> buildBackup(
    List<Loan> loans,
    Map<int, List<Installment>> installmentsByLoan,
  ) {
    final loanMaps = <Map<String, dynamic>>[];
    final installmentMaps = <Map<String, dynamic>>[];
    for (final loan in loans) {
      loanMaps.add(Map<String, dynamic>.from(loan.toMap()));
      for (final inst in installmentsByLoan[loan.id] ??
          const <Installment>[]) {
        installmentMaps.add(Map<String, dynamic>.from(inst.toMap()));
      }
    }
    return {
      'app': 'aghsat_manager',
      'version': _version,
      'exported_at': DateTime.now().toIso8601String(),
      'loans': loanMaps,
      'installments': installmentMaps,
    };
  }

  static Future<ShareResult> exportAndShare(
    List<Loan> loans,
    Map<int, List<Installment>> installmentsByLoan,
  ) async {
    final data = buildBackup(loans, installmentsByLoan);
    final today = Jalali.now();
    final stamp =
        '${today.year}${twoPad(today.month)}${twoPad(today.day)}';
    final dir = Directory.systemTemp;
    final file = File('${dir.path}/aghsat-backup-$stamp.json');
    await file.writeAsString(
      const JsonEncoder.withIndent('  ').convert(data),
    );
    return Share.shareXFiles(
      [XFile(file.path, mimeType: 'application/json')],
      text: 'نسخه پشتیبان اپلیکیشن مدیریت اقساط',
      subject: 'پشتیبان اقساط — ${faDate(today)}',
    );
  }

  static String twoPad(int v) => v < 10 ? '0$v' : '$v';

  /// Opens the native Android file picker and parses + validates the backup.
  /// Returns null when the user cancels; throws [FormatException] for
  /// invalid files.
  static Future<BackupData?> pickAndParse() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.any,
      dialogTitle: 'انتخاب فایل پشتیبان (JSON)',
    );
    final path = result?.files.single.path;
    if (path == null) return null;
    final content = await File(path).readAsString();
    return parseBackupJson(content);
  }

  static BackupData parseBackupJson(String content) {
    final decoded = jsonDecode(content);
    if (decoded is! Map<String, dynamic>) {
      throw const FormatException('bad root');
    }
    if (decoded['app'] != 'aghsat_manager') {
      throw const FormatException('bad app');
    }
    final rawLoans = decoded['loans'];
    final rawInstallments = decoded['installments'];
    if (rawLoans is! List || rawInstallments is! List) {
      throw const FormatException('bad lists');
    }
    final loans = rawLoans
        .whereType<Map<String, dynamic>>()
        .map(Loan.fromMap)
        .toList();
    final installments = rawInstallments
        .whereType<Map<String, dynamic>>()
        .map(Installment.fromMap)
        .toList();
    return BackupData(loans: loans, installments: installments);
  }
}
