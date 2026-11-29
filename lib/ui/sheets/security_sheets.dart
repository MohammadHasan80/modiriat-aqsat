import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/theme/app_theme.dart';
import '../../logic/app_lock_service.dart';
import '../widgets/glass_keypad.dart';

/// PIN entry sheet used by the app security lock:
/// • [mode] setup → enter a new 4-digit PIN, then confirm it.
/// • [mode] verify → unlock a settings action by entering the current PIN.
/// Returns the entered PIN on success, null when cancelled/failed.
Future<String?> showPinEntrySheet(
  BuildContext context, {
  required PinSheetMode mode,
}) {
  return showModalBottomSheet<String>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    barrierColor: Colors.black.withOpacity(0.40),
    builder: (_) => _PinEntrySheet(mode: mode),
  );
}

enum PinSheetMode { setup, verify }

class _PinEntrySheet extends StatefulWidget {
  const _PinEntrySheet({required this.mode});

  final PinSheetMode mode;

  @override
  State<_PinEntrySheet> createState() => _PinEntrySheetState();
}

class _PinEntrySheetState extends State<_PinEntrySheet> {
  String _pin = '';
  String? _firstPin; // setup: pin entered in phase 1
  String? _error;
  bool _busy = false;

  bool get _isSetup => widget.mode == PinSheetMode.setup;
  bool get _confirmPhase => _isSetup && _firstPin != null;

  String get _title {
    if (_isSetup) {
      return _confirmPhase ? 'تکرار رمز جدید' : 'رمز ۴ رقمی جدید را وارد کنید';
    }
    return 'رمز فعلی را وارد کنید';
  }

  Future<void> _onComplete(String pin) async {
    setState(() => _busy = true);
    HapticFeedback.lightImpact();

    if (_isSetup) {
      if (_firstPin == null) {
        // Phase 1 done — ask for confirmation.
        await Future.delayed(const Duration(milliseconds: 180));
        if (!mounted) return;
        setState(() {
          _firstPin = pin;
          _pin = '';
          _busy = false;
          _error = null;
        });
        return;
      }
      if (_firstPin == pin) {
        await AppLockService.savePin(pin);
        if (mounted) Navigator.of(context).pop(pin);
        return;
      }
      setState(() {
        _error = 'دو رمز یکسان نیستند. از ابتدا وارد کنید.';
        _pin = '';
        _firstPin = null;
        _busy = false;
      });
      return;
    }

    // Verify mode
    final ok = await AppLockService.verifyPin(pin);
    if (!mounted) return;
    if (ok) {
      Navigator.of(context).pop(pin);
    } else {
      setState(() {
        _error = 'رمز نادرست است.';
        _pin = '';
        _busy = false;
      });
    }
  }

  void _pressDigit(String digit) {
    if (_pin.length >= 4 || _busy) return;
    HapticFeedback.selectionClick();
    final next = _pin + digit;
    setState(() {
      _pin = next;
      _error = null;
    });
    if (next.length == 4) _onComplete(next);
  }

  void _backspace() {
    if (_pin.isEmpty || _busy) return;
    HapticFeedback.selectionClick();
    setState(() {
      _pin = _pin.substring(0, _pin.length - 1);
      _error = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
      decoration: BoxDecoration(
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
        color: AppColors.solidPanel.withOpacity(0.98),
        border: Border.all(color: AppColors.glassBorder),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 44,
            height: 4,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(4),
              color: AppColors.charcoal.withOpacity(0.25),
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(12),
                  color: AppColors.gold.withOpacity(0.14),
                  border: Border.all(color: AppColors.gold.withOpacity(0.40)),
                ),
                child: const Icon(
                  Icons.pin_outlined,
                  size: 19,
                  color: AppColors.gold,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  _title,
                  style: const TextStyle(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w800,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
              GestureDetector(
                onTap: () => Navigator.of(context).pop(null),
                child: const Icon(
                  Icons.close_outlined,
                  size: 20,
                  color: AppColors.textSecondary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          // LTR: the first entered digit always fills the LEFTMOST dot,
          // like a standard numeric PIN field (the app shell itself is RTL).
          Directionality(
            textDirection: TextDirection.ltr,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                for (var i = 0; i < 4; i++)
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 150),
                    width: 15,
                    height: 15,
                    margin: const EdgeInsets.symmetric(horizontal: 9),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: i < _pin.length ? AppColors.gold : AppColors.glassFill,
                      border: Border.all(
                        color: i < _pin.length
                            ? AppColors.gold
                            : AppColors.glassBorder,
                        width: 1.4,
                      ),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          SizedBox(
            height: 18,
            child: _error == null
                ? const SizedBox.shrink()
                : Text(
                    _error!,
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: AppColors.red,
                    ),
                  ),
          ),
          const SizedBox(height: 14),
          GlassKeypad(
            onDigit: _pressDigit,
            onBackspace: _backspace,
          ),
          const SizedBox(height: 4),
          Text(
            _isSetup && _confirmPhase
                ? 'برای تأیید، همان رمز را دوباره وارد کنید.'
                : 'قفل برنامه با این رمز فعال/غیرفعال می‌شود.',
            style: const TextStyle(
              fontSize: 10.5,
              color: AppColors.textFaint,
            ),
          ),
        ],
      ),
    );
  }
}
