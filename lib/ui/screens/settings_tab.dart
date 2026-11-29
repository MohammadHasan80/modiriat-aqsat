import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart' show ShareResultStatus;

import '../../backup/backup_service.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/format.dart';
import '../../core/utils/snack.dart';
import '../../core/widgets/glass_chip.dart';
import '../../core/widgets/glass_container.dart';
import '../../core/widgets/confirm_dialog.dart';
import '../../data/models/models.dart';
import '../../logic/app_lock_service.dart';
import '../../logic/notification_service.dart';
import '../../logic/widget_service.dart';
import '../../state/loan_provider.dart';
import '../sheets/security_sheets.dart';

/// تنظیمات: notification health (exact alarm status), test notification,
/// JSON backup export/import and about.
class SettingsTab extends StatefulWidget {
  const SettingsTab({super.key});

  @override
  State<SettingsTab> createState() => _SettingsTabState();
}

class _SettingsTabState extends State<SettingsTab> {
  int _exactRetry = 0;
  bool _busy = false;

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<LoanProvider>();

    return SafeArea(
      bottom: false,
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 120),
        physics: const BouncingScrollPhysics(),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
             Text(
              'تنظیمات',
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w800,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 18),
            const _ThemeSection(),
            const SizedBox(height: 16),
            _NotificationSection(
              provider: provider,
              retryKey: _exactRetry,
              onPermissionChanged: () => setState(() => _exactRetry++),
            ),
            const SizedBox(height: 16),
            _SecuritySection(onChanged: () => setState(() {})),
            const SizedBox(height: 16),
            _BackupSection(
              busy: _busy,
              onBusyChanged: (v) => _busy = v,
            ),
            const SizedBox(height: 16),
            _AboutSection(loanCount: provider.allLoans.length),
          ],
        ),
      ),
    );
  }
}

/// ظاهر برنامه — theme picker (dark default / light). Persisted offline.
class _ThemeSection extends StatelessWidget {
  const _ThemeSection();

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: ThemeController.instance,
      builder: (context, _) {
        final dark = ThemeController.instance.mode != ThemeMode.light;
        return GlassContainer(
          padding: const EdgeInsets.all(18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                   _SectionIcon(
                      icon: Icons.dark_mode_outlined, accent: AppColors.gold),
                  const SizedBox(width: 10),
                   Text(
                    'ظاهر برنامه',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const Spacer(),
                  Text(
                    dark ? 'تم تیره (پیش‌فرض)' : 'تم روشن',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: AppColors.gold,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                'حالت پیش‌فرض برنامه تم تیره است؛ هر زمان بخواهی از این‌جا به تم روشن سوئیچ کن. انتخاب تو روی همین دستگاه ذخیره می‌شود.',
                style: TextStyle(
                  fontSize: 12,
                  height: 1.9,
                  color: AppColors.textSecondary,
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: _ThemeOptionCard(
                      icon: Icons.dark_mode_outlined,
                      label: 'تیره',
                      hint: 'مشکی و طلایی لوکس',
                      selected: dark,
                      previewTop: const Color(0xFF0A0A0C),
                      previewAccent: const Color(0xFFEAB308),
                      onTap: () {
                        ThemeController.instance.setMode(ThemeMode.dark);
                        // Home-screen widget re-renders with the dark palette.
                        WidgetService.setDark(true);
                      },
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _ThemeOptionCard(
                      icon: Icons.light_mode_outlined,
                      label: 'روشن',
                      hint: 'کرم و نارنجی',
                      selected: !dark,
                      previewTop: const Color(0xFFFFFBF3),
                      previewAccent: const Color(0xFFF97316),
                      onTap: () {
                        ThemeController.instance.setMode(ThemeMode.light);
                        // Home-screen widget re-renders with the light palette.
                        WidgetService.setDark(false);
                      },
                    ),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }
}

class _ThemeOptionCard extends StatelessWidget {
  const _ThemeOptionCard({
    required this.icon,
    required this.label,
    required this.hint,
    required this.selected,
    required this.previewTop,
    required this.previewAccent,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final String hint;
  final bool selected;
  final Color previewTop;
  final Color previewAccent;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        curve: Curves.easeOut,
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          color: selected ? AppColors.gold.withOpacity(0.14) : AppColors.glassFill,
          border: Border.all(
            color: selected
                ? AppColors.gold.withOpacity(0.55)
                : AppColors.glassBorder,
            width: selected ? 1.4 : 1,
          ),
        ),
        child: Row(
          children: [
            // Mini theme preview: bg swatch + accent dot.
            Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(11),
                color: previewTop,
                border: Border.all(color: AppColors.glassBorder),
              ),
              child: Center(
                child: Container(
                  width: 12,
                  height: 12,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: previewAccent,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: selected
                          ? AppColors.textPrimary
                          : AppColors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    hint,
                    style:  TextStyle(
                      fontSize: 10.5,
                      color: AppColors.textFaint,
                    ),
                  ),
                ],
              ),
            ),
            Icon(
              selected
                  ? Icons.radio_button_checked_outlined
                  : Icons.radio_button_off_outlined,
              size: 18,
              color: selected ? AppColors.gold : AppColors.textFaint,
            ),
          ],
        ),
      ),
    );
  }
}

class _NotificationSection extends StatelessWidget {
  const _NotificationSection({
    required this.provider,
    required this.retryKey,
    required this.onPermissionChanged,
  });

  final LoanProvider provider;
  final int retryKey;
  final VoidCallback onPermissionChanged;

  @override
  Widget build(BuildContext context) {
    return GlassContainer(
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
               _SectionIcon(icon: Icons.notifications_outlined, accent: AppColors.copper),
              const SizedBox(width: 10),
               Text(
                'یادآوری‌ها',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
              ),
              const Spacer(),
              Text(
                '${toFaNum(provider.scheduledNotifications)} یادآوری فعال',
                style:  TextStyle(
                  fontSize: 12,
                  color: AppColors.textSecondary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          FutureBuilder<bool>(
            key: ValueKey(retryKey),
            future: NotificationService.canScheduleExact(),
            builder: (context, snapshot) {
              final exact = snapshot.data ?? true;
              return _StatusRow(
                icon: Icons.alarm_outlined,
                title: 'زنگ دقیق (Exact Alarm)',
                subtitle: exact
                    ? 'اعلان‌ها سر ساعت دقیق ارسال می‌شوند.'
                    : 'برای ارسال سر ساعت دقیق، دسترسی «زنگ و یادآوری» را فعال کنید.',
                ok: exact,
                actionLabel: exact ? null : 'فعال‌سازی',
                onAction: () async {
                  await NotificationService.requestExactAlarmPermission();
                  onPermissionChanged();
                },
              );
            },
          ),
          const SizedBox(height: 10),
          FutureBuilder<bool>(
            future: NotificationService.areNotificationsEnabled(),
            builder: (context, snapshot) {
              final enabled = snapshot.data ?? true;
              return _StatusRow(
                icon: Icons.perm_device_information_outlined,
                title: 'اجازه اعلان (POST_NOTIFICATIONS)',
                subtitle: enabled
                    ? 'اعلان‌ها روی این دستگاه مجاز هستند.'
                    : 'برای نمایش یادآوری‌ها اجازه اعلان را بدهید.',
                ok: enabled,
                actionLabel: enabled ? 'ارسال اعلان آزمایشی' : 'فعال‌سازی',
                onAction: () async {
                  if (!enabled) {
                    await NotificationService.requestNotificationPermission();
                    onPermissionChanged();
                    return;
                  }
                  await NotificationService.showTestNotification();
                  if (context.mounted) {
                    showGlassSnackBar(context, 'اعلان آزمایشی ارسال شد.');
                  }
                },
              );
            },
          ),
        ],
      ),
    );
  }
}

class _StatusRow extends StatelessWidget {
  const _StatusRow({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.ok,
    required this.actionLabel,
    required this.onAction,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final bool ok;
  final String? actionLabel;
  final VoidCallback onAction;

  @override
  Widget build(BuildContext context) {
    final accent = ok ? AppColors.green : AppColors.copper;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        color: AppColors.glassFill,
        border: Border.all(color: AppColors.glassBorder),
      ),
      child: Row(
        children: [
          Icon(icon, size: 20, color: accent),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style:  TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  subtitle,
                  style:  TextStyle(
                    fontSize: 11.5,
                    height: 1.6,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          if (actionLabel != null)
            GlassSelectChip(
              label: actionLabel!,
              selected: true,
              dense: true,
              accent: accent,
              onTap: onAction,
            )
          else
            Icon(Icons.check_circle_outlined, size: 20, color: accent),
        ],
      ),
    );
  }
}

class _SecuritySection extends StatefulWidget {
  const _SecuritySection({required this.onChanged});

  final VoidCallback onChanged;

  @override
  State<_SecuritySection> createState() => _SecuritySectionState();
}

class _SecuritySectionState extends State<_SecuritySection> {
  bool? _enabled;
  bool? _biometric;
  bool? _canBiometric;

  @override
  void initState() {
    super.initState();
    _reload();
  }

  Future<void> _reload() async {
    final enabled = await AppLockService.isEnabled();
    final biometric = await AppLockService.biometricEnabled();
    final can = await AppLockService.canUseBiometrics();
    if (!mounted) return;
    setState(() {
      _enabled = enabled;
      _biometric = biometric;
      _canBiometric = can;
    });
  }

  Future<void> _toggleLock(bool turnOn) async {
    if (turnOn) {
      // First enable → create the 4-digit PIN (enter + confirm).
      final pin = await showPinEntrySheet(context, mode: PinSheetMode.setup);
      if (pin == null) return;
      if (mounted) {
        showGlassSnackBar(context, 'قفل امنیتی برنامه فعال شد.');
      }
      await _reload();
      widget.onChanged();
      return;
    }
    // Disabling requires the current PIN.
    final pin = await showPinEntrySheet(context, mode: PinSheetMode.verify);
    if (pin == null) return;
    await AppLockService.disable();
    await _reload();
    widget.onChanged();
    if (mounted) {
      showGlassSnackBar(context, 'قفل امنیتی برنامه غیرفعال شد.');
    }
  }

  Future<void> _changePin() async {
    final pin = await showPinEntrySheet(context, mode: PinSheetMode.verify);
    if (pin == null) return;
    if (!mounted) return;
    final newPin =
        await showPinEntrySheet(context, mode: PinSheetMode.setup);
    if (newPin == null) return;
    await _reload();
    if (mounted) {
      showGlassSnackBar(context, 'رمز برنامه با موفقیت تغییر کرد.');
    }
  }

  Future<void> _toggleBiometric(bool value) async {
    if (value) {
      final ok = await AppLockService.authenticateWithBiometrics();
      if (!ok) return;
    }
    await AppLockService.setBiometric(value);
    await _reload();
    widget.onChanged();
  }

  @override
  Widget build(BuildContext context) {
    final enabled = _enabled ?? false;
    final biometric = _biometric ?? false;

    return GlassContainer(
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
           Row(
            children: [
              _SectionIcon(icon: Icons.lock_outlined, accent: AppColors.green),
              SizedBox(width: 10),
              Text(
                'قفل امنیتی برنامه',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            'ورود به برنامه با رمز ۴ رقمی و/یا اثر انگشت. هنگام اجرای برنامه یا بازگشت از پس‌زمینه، قفل فعال می‌شود.',
            style:  TextStyle(
              fontSize: 12,
              height: 1.9,
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 12),
          _LockToggleRow(
            icon: Icons.password_outlined,
            title: 'قفل با رمز ۴ رقمی',
            subtitle: enabled
                ? 'فعال — در هر اجرای برنامه درخواست می‌شود.'
                : 'غیرفعال — برنامه بدون رمز باز می‌شود.',
            value: enabled,
            onChanged: (v) => _toggleLock(v),
          ),
          if (enabled) ...[
            const SizedBox(height: 10),
            _LockToggleRow(
              icon: Icons.fingerprint_outlined,
              title: 'ورود با اثر انگشت (Biometric)',
              subtitle: (_canBiometric ?? false)
                  ? (biometric
                      ? 'اثر انگشت / قفل صفحه برای باز کردن برنامه فعال است.'
                      : 'برای باز کردن سریع‌تر، احراز هویت بیومتریک را فعال کنید.')
                  : 'این دستگاه احراز هویت بیومتریک ندارد.',
              value: biometric && (_canBiometric ?? false),
              onChanged: (_canBiometric ?? false) ? (v) => _toggleBiometric(v) : null,
            ),
            const SizedBox(height: 10),
            GestureDetector(
              onTap: _changePin,
              behavior: HitTestBehavior.opaque,
              child: Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(16),
                  color: AppColors.glassFill,
                  border: Border.all(color: AppColors.glassBorder),
                ),
                child:  Row(
                  children: [
                    Icon(Icons.pin_outlined, size: 20, color: AppColors.gold),
                    SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'تغییر رمز برنامه',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ),
                    Icon(
                      Icons.chevron_left_outlined,
                      size: 18,
                      color: AppColors.textSecondary,
                    ),
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _LockToggleRow extends StatelessWidget {
  const _LockToggleRow({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.value,
    required this.onChanged,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final bool value;
  final ValueChanged<bool>? onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        color: AppColors.glassFill,
        border: Border.all(color: AppColors.glassBorder),
      ),
      child: Row(
        children: [
          Icon(icon, size: 20, color: value ? AppColors.green : AppColors.textSecondary),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style:  TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  subtitle,
                  style:  TextStyle(
                    fontSize: 11.5,
                    height: 1.6,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Switch.adaptive(
            value: value,
            activeColor: AppColors.green,
            onChanged: onChanged,
          ),
        ],
      ),
    );
  }
}

class _BackupSection extends StatelessWidget {
  const _BackupSection({required this.busy, required this.onBusyChanged});

  final bool busy;
  final ValueChanged<bool> onBusyChanged;

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<LoanProvider>();
    return GlassContainer(
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
           Row(
            children: [
              _SectionIcon(
                  icon: Icons.cloud_sync_outlined, accent: AppColors.gold),
              SizedBox(width: 10),
              Text(
                'پشتیبان‌گیری',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
           Text(
            'تمام داده‌ها فقط روی همین دستگاه (SQLite) ذخیره می‌شود. خروجی JSON را دوره‌ای ذخیره کنید تا در صورت تعویض گوشی، داده‌ها از دست نروند.',
            style: TextStyle(
              fontSize: 12,
              height: 1.9,
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: GlowButton(
                  label: 'خروجی JSON',
                  icon: Icons.ios_share_outlined,
                  height: 46,
                  onTap: busy ? null : () => _export(context, provider),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: GhostButton(
                  label: 'بازیابی JSON',
                  icon: Icons.restore_outlined,
                  accent: AppColors.copper,
                  height: 46,
                  onTap: busy ? null : () => _import(context, provider),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Future<void> _export(BuildContext context, LoanProvider provider) async {
    try {
      final result = await BackupService.exportAndShare(
        provider.allLoans,
        _installmentsMap(provider),
      );
      if (context.mounted && result.status == ShareResultStatus.success) {
        showGlassSnackBar(context, 'پشتیبان ساخته شد؛ محل ذخیره را انتخاب کنید.');
      }
    } catch (e) {
      if (context.mounted) {
        showGlassSnackBar(context, 'خروجی پشتیبان ناموفق بود.', error: true);
      }
    }
  }

  Future<void> _import(BuildContext context, LoanProvider provider) async {
    try {
      final backup = await BackupService.pickAndParse();
      if (backup == null) return;
      if (!context.mounted) return;
      final ok = await showConfirmDialog(
        context,
        title: 'جایگزینی همه داده‌ها',
        message:
            '${toFaNum(backup.loans.length)} وام و ${toFaNum(backup.installments.length)} قسط از فایل پشتیبان جایگزین داده‌های فعلی می‌شود. ادامه می‌دهید؟',
        confirmLabel: 'بله، جایگزین کن',
      );
      if (!ok || !context.mounted) return;
      onBusyChanged(true);
      await provider.replaceAllFromBackup(backup.loans, backup.installments);
      onBusyChanged(false);
      if (context.mounted) {
        showGlassSnackBar(
          context,
          'بازیابی انجام شد و یادآوری‌ها دوباره زمان‌بندی شدند.',
        );
      }
    } catch (e) {
      onBusyChanged(false);
      if (context.mounted) {
        showGlassSnackBar(
          context,
          'فایل انتخاب‌شده یک پشتیبان معتبر نیست.',
          error: true,
        );
      }
    }
  }

  Map<int, List<Installment>> _installmentsMap(LoanProvider provider) {
    final map = <int, List<Installment>>{};
    for (final loan in provider.allLoans) {
      if (loan.id != null) {
        map[loan.id!] = provider.installmentsOf(loan.id!).toList();
      }
    }
    return map;
  }
}

class _AboutSection extends StatelessWidget {
  const _AboutSection({required this.loanCount});

  final int loanCount;

  @override
  Widget build(BuildContext context) {
    return GlassContainer(
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
           Row(
            children: [
              _SectionIcon(icon: Icons.info_outlined, accent: AppColors.gold),
              SizedBox(width: 10),
              Text(
                'درباره برنامه',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          const _AboutRow(label: 'نام', value: 'مدیریت اقساط'),
          const _AboutRow(label: 'نسخه', value: '1.7.0'),
          const _AboutRow(
            label: 'ذخیره‌سازی',
            value: 'SQLite کاملاً آفلاین روی همین دستگاه',
          ),
          const _AboutRow(
            label: 'تقویم',
            value: 'هجری شمسی (جلالی) با پشتیبانی سال کبیسه',
          ),
          const SizedBox(height: 6),
          Text(
            '${toFaNum(loanCount)} وام ثبت شده',
            style:  TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: AppColors.gold,
            ),
          ),
        ],
      ),
    );
  }
}

class _AboutRow extends StatelessWidget {
  const _AboutRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        children: [
          SizedBox(
            width: 90,
            child: Text(
              label,
              style:  TextStyle(
                fontSize: 12.5,
                color: AppColors.textSecondary,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style:  TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
                color: AppColors.textPrimary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SectionIcon extends StatelessWidget {
  const _SectionIcon({required this.icon, required this.accent});

  final IconData icon;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 34,
      height: 34,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(11),
        color: accent.withOpacity(0.14),
        border: Border.all(color: accent.withOpacity(0.35)),
      ),
      child: Icon(icon, size: 18, color: accent),
    );
  }
}
