import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/theme/app_theme.dart';
import '../../logic/app_lock_service.dart';

/// Full-screen luxury lock gate (قفل امنیتی برنامه):
/// • Android biometric unlock (fingerprint / face) when enrolled & enabled.
/// • 4-digit custom PIN with champagne-gold numeric keypad.
/// Shown on cold launch and on return from background while the lock is on.
///
/// BUG FIX (yellow underline): this gate is mounted by [AppLockGate] inside
/// `MaterialApp.builder` — ABOVE the Navigator — so it has NO Material
/// ancestor. Without one, every [Text] inherits the debug
/// `TextStyle(decoration: underline)` fallback and renders with the famous
/// yellow double underline. Wrapping the whole screen in
/// `Material(type: MaterialType.transparency)` provides that ancestor, and
/// every TextStyle below also sets `decoration: TextDecoration.none`
/// explicitly so the underline can never appear in debug or release.
class LockScreen extends StatefulWidget {
  const LockScreen({super.key, required this.onUnlocked});

  final VoidCallback onUnlocked;

  @override
  State<LockScreen> createState() => _LockScreenState();
}

class _LockScreenState extends State<LockScreen> {
  String _pin = '';
  String? _error;
  bool _busyBiometric = false;
  bool _useBiometric = false;

  @override
  void initState() {
    super.initState();
    AppLockService.biometricEnabled().then((v) {
      if (!mounted) return;
      setState(() => _useBiometric = v);
      if (v) _runBiometric();
    });
  }

  void _runBiometric() async {
    if (_busyBiometric) return;
    setState(() => _busyBiometric = true);
    final ok = await AppLockService.authenticateWithBiometrics();
    if (!mounted) return;
    setState(() => _busyBiometric = false);
    if (ok) {
      widget.onUnlocked();
    }
  }

  Future<void> _pressDigit(String digit) async {
    if (_pin.length >= 4) return;
    HapticFeedback.lightImpact();
    final next = _pin + digit;
    setState(() {
      _pin = next;
      _error = null;
    });
    if (next.length == 4) {
      final ok = await AppLockService.verifyPin(next);
      if (!mounted) return;
      if (ok) {
        widget.onUnlocked();
      } else {
        HapticFeedback.heavyImpact();
        setState(() {
          _error = 'رمز نادرست است. دوباره تلاش کنید.';
          _pin = '';
        });
      }
    }
  }

  void _backspace() {
    if (_pin.isEmpty) return;
    HapticFeedback.selectionClick();
    setState(() {
      _pin = _pin.substring(0, _pin.length - 1);
      _error = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    // Material ancestor — REQUIRED so Text widgets don't fall back to the
    // debug underline style (yellow underline bug on the lock screen).
    return Material(
      type: MaterialType.transparency,
      child: Container(
        width: double.infinity,
        decoration:  BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [AppColors.bgTop, AppColors.bgBottom],
          ),
        ),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 28),
            child: Column(
              children: [
                const Spacer(flex: 3),
                const _AppLogo(),
                const SizedBox(height: 18),
                 Text(
                  'مدیریت اقساط',
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                    color: AppColors.textPrimary,
                    decoration: TextDecoration.none,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  _useBiometric
                      ? 'برای ادامه، اثر انگشت را لمس کنید یا رمز را وارد کنید'
                      : 'برای ادامه، رمز ۴ رقمی را وارد کنید',
                  textAlign: TextAlign.center,
                  style:  TextStyle(
                    fontSize: 12.5,
                    height: 1.8,
                    color: AppColors.textSecondary,
                    decoration: TextDecoration.none,
                  ),
                ),
                const SizedBox(height: 26),
                _PinDots(pin: _pin),
                const SizedBox(height: 10),
                SizedBox(
                  height: 18,
                  child: _error == null
                      ? const SizedBox.shrink()
                      : Text(
                          _error!,
                          style:  TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: AppColors.red,
                            decoration: TextDecoration.none,
                          ),
                        ),
                ),
                const Spacer(flex: 2),
                _GlassKeypad(
                  onDigit: _pressDigit,
                  onBackspace: _backspace,
                ),
                const SizedBox(height: 18),
                if (_useBiometric)
                  _BiometricButton(
                    busy: _busyBiometric,
                    onTap: _runBiometric,
                  ),
                const Spacer(flex: 1),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _AppLogo extends StatelessWidget {
  const _AppLogo();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 74,
      height: 74,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        gradient:  LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: AppColors.goldGradient,
        ),
        border: Border.all(color: Colors.white.withOpacity(0.25)),
        boxShadow: [
          BoxShadow(
            color: AppColors.gold.withOpacity(0.45),
            blurRadius: 28,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: const Icon(
        Icons.account_balance_wallet_outlined,
        size: 36,
        color: Color(0xFF241A02),
      ),
    );
  }
}

class _PinDots extends StatelessWidget {
  const _PinDots({required this.pin});

  final String pin;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        for (var i = 0; i < 4; i++)
          AnimatedContainer(
            duration: const Duration(milliseconds: 160),
            curve: Curves.easeOut,
            width: 16,
            height: 16,
            margin: const EdgeInsets.symmetric(horizontal: 10),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: i < pin.length
                  ? AppColors.gold
                  : AppColors.glassFill,
              border: Border.all(
                color: i < pin.length
                    ? AppColors.goldBright
                    : AppColors.goldGlassBorder,
                width: 1.4,
              ),
              boxShadow: i < pin.length
                  ? [
                      BoxShadow(
                        color: AppColors.gold.withOpacity(0.45),
                        blurRadius: 10,
                      ),
                    ]
                  : null,
            ),
          ),
      ],
    );
  }
}

class _GlassKeypad extends StatelessWidget {
  const _GlassKeypad({required this.onDigit, required this.onBackspace});

  final ValueChanged<String> onDigit;
  final VoidCallback onBackspace;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        _keyRow(['۱', '۲', '۳'], ['1', '2', '3']),
        const SizedBox(height: 10),
        _keyRow(['۴', '۵', '۶'], ['4', '5', '6']),
        const SizedBox(height: 10),
        _keyRow(['۷', '۸', '۹'], ['7', '8', '9']),
        const SizedBox(height: 10),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const SizedBox(width: 66, height: 56),
            _Key(label: '۰', onTap: () => onDigit('0')),
            const SizedBox(width: 14),
            _BackspaceKey(onTap: onBackspace),
          ],
        ),
      ],
    );
  }

  Widget _keyRow(List<String> labels, List<String> values) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        for (var i = 0; i < labels.length; i++) ...[
          if (i > 0) const SizedBox(width: 14),
          _Key(label: labels[i], onTap: () => onDigit(values[i])),
        ],
      ],
    );
  }
}

class _Key extends StatelessWidget {
  const _Key({required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Container(
        width: 66,
        height: 56,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(18),
          color: AppColors.glassFill,
          border: Border.all(color: AppColors.goldGlassBorder),
        ),
        child: Text(
          label,
          style:  TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.w700,
            color: AppColors.textPrimary,
            fontFeatures: [FontFeature.tabularFigures()],
            decoration: TextDecoration.none,
          ),
        ),
      ),
    );
  }
}

class _BackspaceKey extends StatelessWidget {
  const _BackspaceKey({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Container(
        width: 66,
        height: 56,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(18),
          color: AppColors.copperPill,
          border: Border.all(color: AppColors.copper.withOpacity(0.40)),
        ),
        child:  Icon(
          Icons.backspace_outlined,
          size: 22,
          color: AppColors.copper,
        ),
      ),
    );
  }
}

class _BiometricButton extends StatelessWidget {
  const _BiometricButton({required this.busy, required this.onTap});

  final bool busy;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: busy ? null : onTap,
      behavior: HitTestBehavior.opaque,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 12),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(18),
          color: AppColors.gold.withOpacity(0.10),
          border: Border.all(color: AppColors.gold.withOpacity(0.40)),
          boxShadow: [
            BoxShadow(
              color: AppColors.gold.withOpacity(0.25),
              blurRadius: 18,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              busy ? Icons.sync_outlined : Icons.fingerprint_outlined,
              size: 24,
              color: AppColors.gold,
            ),
            const SizedBox(width: 10),
            Text(
              busy ? 'در حال احراز هویت…' : 'ورود با اثر انگشت',
              style:  TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: AppColors.gold,
                decoration: TextDecoration.none,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
