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

  late Box _box;

  Future<void> init() async {
    await Hive.initFlutter();
    _box = await Hive.openBox(_boxName);
  }

  // Getters
  bool get onboardingComplete => _box.get(keyOnboardingComplete, defaultValue: false);
  bool get categoriesSeeded => _box.get(keyCategoriesSeeded, defaultValue: false);
  double? get monthlyIncome => _box.get(keyMonthlyIncome);
  String? get userName => _box.get(keyUserName);
  bool get biometricEnabled => _box.get(keyBiometricEnabled, defaultValue: false);
  bool get smsPermissionGranted => _box.get(keySmsPermissionGranted, defaultValue: false);

  // Setters
  Future<void> setOnboardingComplete(bool value) => _box.put(keyOnboardingComplete, value);
  Future<void> setCategoriesSeeded(bool value) => _box.put(keyCategoriesSeeded, value);
  Future<void> setMonthlyIncome(double value) => _box.put(keyMonthlyIncome, value);
  Future<void> setUserName(String value) => _box.put(keyUserName, value);
  Future<void> setBiometricEnabled(bool value) => _box.put(keyBiometricEnabled, value);
  Future<void> setSmsPermissionGranted(bool value) => _box.put(keySmsPermissionGranted, value);

  Future<void> clear() => _box.clear();
}
