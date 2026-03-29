import 'package:flutter/material.dart';
import '../../service_locator.dart';

class UserProvider extends ChangeNotifier {
  String _userName = 'User';
  double _monthlyIncome = 0.0;

  UserProvider() {
    _loadFromHive();
  }

  String get userName => _userName;
  double get monthlyIncome => _monthlyIncome;

  void _loadFromHive() {
    final store = ServiceLocator.hiveConfigStore;
    _userName = store.userName ?? 'User';
    _monthlyIncome = store.monthlyIncome ?? 0.0;
    notifyListeners();
  }

  Future<void> updateUserName(String name) async {
    await ServiceLocator.hiveConfigStore.setUserName(name);
    _userName = name;
    notifyListeners();
  }

  Future<void> updateMonthlyIncome(double income) async {
    await ServiceLocator.hiveConfigStore.setMonthlyIncome(income);
    _monthlyIncome = income;
    notifyListeners();
  }
  
  /// Refresh from Hive in case of external changes (like Reset)
  void refresh() {
    _loadFromHive();
  }
}
