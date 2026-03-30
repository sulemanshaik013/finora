import 'dart:convert';
import 'package:crypto/crypto.dart';
import 'package:hive_flutter/hive_flutter.dart';
import '../../core/constants/app_constants.dart';

class HiveConfigStore {
  static const String _boxName = AppConstants.boxConfig;

  // Keys
  static const String keyOnboardingComplete = 'onboarding_complete';
  static const String keyCategoriesSeeded = 'categories_seeded';
  static const String keyMonthlyIncome = 'monthly_income';
  static const String keyUserName = 'user_name';
  static const String keyBiometricEnabled = 'biometric_enabled';
  static const String keySmsPermissionGranted = 'sms_permission_granted';
  static const String keyPinHash = 'pin_hash'; // SHA-256 of PIN, never raw
  static const String keyPrivacyConsent = 'privacy_consent_given'; // DPDP Act

  late Box _box;

  Future<void> init() async {
    await Hive.initFlutter();
    _box = await Hive.openBox(_boxName);
  }

  bool get onboardingComplete =>
      _box.get(keyOnboardingComplete, defaultValue: false);
  bool get categoriesSeeded =>
      _box.get(keyCategoriesSeeded, defaultValue: false);
  double? get monthlyIncome => _box.get(keyMonthlyIncome);
  String? get userName => _box.get(keyUserName);
  bool get biometricEnabled =>
      _box.get(keyBiometricEnabled, defaultValue: false);
  bool get smsPermissionGranted =>
      _box.get(keySmsPermissionGranted, defaultValue: false);

  Future<void> setOnboardingComplete(bool value) =>
      _box.put(keyOnboardingComplete, value);
  Future<void> setCategoriesSeeded(bool value) =>
      _box.put(keyCategoriesSeeded, value);
  Future<void> setMonthlyIncome(double value) =>
      _box.put(keyMonthlyIncome, value);
  Future<void> setUserName(String value) => _box.put(keyUserName, value);
  Future<void> setBiometricEnabled(bool value) =>
      _box.put(keyBiometricEnabled, value);
  Future<void> setSmsPermissionGranted(bool value) =>
      _box.put(keySmsPermissionGranted, value);

  bool get hasPin => _box.get(keyPinHash) != null;

  /// Hash the raw PIN with SHA-256 and store it. Never stores the raw PIN.
  Future<void> setPin(String rawPin) async {
    final hash = sha256.convert(utf8.encode(rawPin)).toString();
    await _box.put(keyPinHash, hash);
  }

  /// Returns true if rawPin matches the stored SHA-256 hash.
  bool verifyPin(String rawPin) {
    final storedHash = _box.get(keyPinHash) as String?;
    if (storedHash == null) return false;
    final inputHash = sha256.convert(utf8.encode(rawPin)).toString();
    return inputHash == storedHash;
  }

  /// Remove PIN (used when user disables PIN in Settings).
  Future<void> clearPin() => _box.delete(keyPinHash);

  // DPDP Act 2023 consent flag
  /// Whether the user has explicitly consented to data processing during onboarding.
  bool get privacyConsentGiven =>
      _box.get(keyPrivacyConsent, defaultValue: false);

  Future<void> setPrivacyConsent(bool value) =>
      _box.put(keyPrivacyConsent, value);

  // Wipe
  Future<void> clear() => _box.clear();
}
