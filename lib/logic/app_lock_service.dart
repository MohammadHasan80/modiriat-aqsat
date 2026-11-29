import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:local_auth/local_auth.dart';

import '../data/local/db.dart';

/// App security lock (قفل امنیتی برنامه):
/// • 4-digit custom PIN, stored hashed (SHA-256, salted) in the local
///   SQLite settings table — never in plain text.
/// • Optional Android biometric unlock (fingerprint / face) on top of the
///   PIN, via `local_auth` (BiometricPrompt).
///
/// The lock gate (AppLockGate in main.dart) consults this service on cold
/// launch and whenever the app returns from the background.
class AppLockService {
  AppLockService._();

  static const String _kEnabled = 'lock_enabled';
  static const String _kPinHash = 'lock_pin_hash';
  static const String _kBiometric = 'lock_biometric';

  static final LocalAuthentication _auth = LocalAuthentication();

  // ---------------- State ----------------

  static Future<bool> isEnabled() async =>
      (await AppDatabase.instance.getSetting(_kEnabled)) == '1';

  static Future<bool> biometricEnabled() async =>
      (await AppDatabase.instance.getSetting(_kBiometric)) == '1';

  static Future<bool> hasPin() async =>
      await AppDatabase.instance.getSetting(_kPinHash) != null;

  // ---------------- PIN ----------------

  /// Salted hash so a leaked DB snapshot does not trivially reveal the PIN.
  static String hashPin(String pin) =>
      sha256.convert(utf8.encode('aghsat.v1.$pin')).toString();

  /// Verifies a candidate PIN against the stored hash.
  static Future<bool> verifyPin(String pin) async {
    final stored = await AppDatabase.instance.getSetting(_kPinHash);
    if (stored == null || stored.isEmpty) return true; // no pin set
    return stored == hashPin(pin);
  }

  /// Stores (or replaces) the PIN and enables the lock.
  static Future<void> savePin(String pin) async {
    final db = AppDatabase.instance;
    await db.setSetting(_kPinHash, hashPin(pin));
    await db.setSetting(_kEnabled, '1');
  }

  /// Disables the lock entirely and clears the stored PIN hash.
  static Future<void> disable() async {
    final db = AppDatabase.instance;
    await db.setSetting(_kEnabled, '0');
    await db.removeSetting(_kPinHash);
    await db.setSetting(_kBiometric, '0');
  }

  static Future<void> setBiometric(bool value) async {
    await AppDatabase.instance.setSetting(_kBiometric, value ? '1' : '0');
  }

  // ---------------- Biometrics ----------------

  /// Whether the device has enrolled fingerprint / face hardware + credentials.
  static Future<bool> canUseBiometrics() async {
    try {
      final supported = await _auth.isDeviceSupported();
      final canCheck = await _auth.canCheckBiometrics;
      return supported && (canCheck == true);
    } catch (_) {
      return false;
    }
  }

  /// Runs the system BiometricPrompt. Returns true on success.
  static Future<bool> authenticateWithBiometrics() async {
    try {
      return await _auth.authenticate(
        localizedReason: 'برای باز کردن مدیریت اقساط، احراز هویت کنید.',
        options: const AuthenticationOptions(
          biometricOnly: true,
          stickyAuth: true,
          useErrorDialogs: true,
        ),
      );
    } catch (_) {
      return false;
    }
  }
}
