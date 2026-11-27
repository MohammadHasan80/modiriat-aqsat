/// صفحه تنظیمات: پشتیبان‌گیری JSON (خروجی/بازیابی)، درباره اپ.
library;

import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../services/jalali_utils.dart';
import '../services/storage_service.dart';
import '../state/loan_store.dart';
import '../theme.dart';
import '../widgets/glass.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: GlassBackground(
        child: SafeArea(
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Row(
                children: [
                  IconButton(
                    onPressed: () => Navigator.of(context).maybePop(),
                    icon: const Icon(
                      Icons.arrow_forward,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const Expanded(
                    child: Text(
                      'تنظیمات',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ),
                  const SizedBox(width: 48),
                ],
              ),
              const SizedBox(height: 16),

              // پشتیبان‌گیری
              GlassCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Row(
                      children: [
                        Icon(Icons.backup_outlined,
                            size: 20, color: AppColors.cyan),
                        SizedBox(width: 10),
                        Text(
                          'پشتیبان‌گیری (JSON)',
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textPrimary,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'همه اقساط در یک فایل JSON ذخیره می‌شود. برای انتقال به گوشی دیگر، فایل را با گزینه بازیابی وارد کنید.',
                      style: const TextStyle(
                        fontSize: 12.5,
                        height: 1.9,
                        color: AppColors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        Expanded(
                          child: PrimaryButton(
                            label: 'خروجی JSON',
                            icon: Icons.ios_share,
                            height: 48,
                            onPressed: () => _exportBackup(context),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: GhostButton(
                            label: 'بازیابی از فایل',
                            icon: Icons.restore,
                            onPressed: () => _importBackup(context),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),

              // یادآوری‌ها
              const GlassCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(Icons.alarm, size: 20, color: AppColors.orange),
                        SizedBox(width: 10),
                        Text(
                          'یادآوری‌ها',
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textPrimary,
                          ),
                        ),
                      ],
                    ),
                    SizedBox(height: 8),
                    Text(
                      'یادآوری‌ها با «هشدار دقیق» (Exact Alarm) تنظیم می‌شوند و حتی پس از ری‌استارت گوشی خودکار بازسازی می‌شوند. اگر یادآوری‌ها نمایش داده نمی‌شوند، در تنظیمات اندروید اجازه هشدار دقیق و اعلان‌ها را برای این اپ فعال کنید.',
                      style: TextStyle(
                        fontSize: 12.5,
                        height: 1.9,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),

              // درباره
              GlassCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Row(
                      children: [
                        Icon(Icons.info_outline,
                            size: 20, color: AppColors.cyan),
                        SizedBox(width: 10),
                        Text(
                          'درباره اپ',
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textPrimary,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    const Text(
                      'مدیریت اقساط نسخه ۱.۰.۰\nاپلیکیشن کاملاً آفلاین مدیریت وام و اقساط شخصی با تقویم شمسی. تمام داده‌ها فقط روی همین دستگاه ذخیره می‌شود و هیچ اطلاعاتی به سرور ارسال نمی‌شود.',
                      style: TextStyle(
                        fontSize: 12.5,
                        height: 1.9,
                        color: AppColors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'امروز: ${jalaliWithWeekday(jalaliToday())}',
                      style: const TextStyle(
                        fontSize: 11.5,
                        color: AppColors.textTertiary,
                      ),
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'مجوز: MIT • فونت: وزیرمتن',
                      style: TextStyle(
                        fontSize: 11,
                        color: AppColors.textTertiary,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ---------------------------------------------------------------
  // خروجی / بازیابی
  // ---------------------------------------------------------------

  Future<void> _exportBackup(BuildContext context) async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      final loans = LoanStore.instance.loans;
      if (loans.isEmpty) {
        messenger.showSnackBar(
          const SnackBar(content: Text('قسطی برای پشتیبان‌گیری وجود ندارد')),
        );
        return;
      }
      final json = StorageService.instance.exportJson(loans);
      final dir = await getTemporaryDirectory();
      final stamp = DateTime.now().millisecondsSinceEpoch;
      final file = File('${dir.path}/modiriat-aqsat-backup-$stamp.json');
      await file.writeAsString(json);
      await Share.shareXFiles(
        [XFile(file.path)],
        subject: 'پشتیبان مدیریت اقساط',
        text:
            'فایل پشتیبان اقساط (${jalaliFull(jalaliToday())}) — آن را نگه دارید.',
      );
    } catch (_) {
      messenger.showSnackBar(
        const SnackBar(content: Text('خروجی گرفتن ناموفق بود')),
      );
    }
  }

  Future<void> _importBackup(BuildContext context) async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['json'],
      );
      final path = result?.files.single.path;
      if (path == null) return;

      final raw = await File(path).readAsString();

      // تأیید جایگزینی
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('بازیابی پشتیبان'),
          content: const Text(
            'اقساط فعلی با محتوای این فایل جایگزین شود؟\n(پیشنهاد می‌شود قبل از بازیابی، یک خروجی تازه بگیرید.)',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: const Text('انصراف'),
            ),
            TextButton(
              onPressed: () => Navigator.of(context).pop(true),
              child: const Text(
                'بازیابی',
                style: TextStyle(color: AppColors.cyan),
              ),
            ),
          ],
        ),
      );
      if (confirmed != true) return;

      final count = await StorageService.instance
          .importJson(raw, replace: true);
      await LoanStore.instance.load();
      messenger.showSnackBar(
        SnackBar(content: Text('تعداد $count قسط بازیابی شد')),
      );
    } catch (_) {
      messenger.showSnackBar(
        const SnackBar(content: Text('فایل پشتیبان معتبر نیست')),
      );
    }
  }
}
