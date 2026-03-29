import 'package:flutter/material.dart';
import '../../domain/models/insight.dart';
import '../../service_locator.dart';

class InsightProvider extends ChangeNotifier {
  List<Insight> _insights = [];
  List<Insight> get insights => _insights;
  
  bool _isLoading = false;
  bool get isLoading => _isLoading;
  
  DateTime? _lastGeneratedAt;
  DateTime? get lastGeneratedAt => _lastGeneratedAt;
  
  bool get isStale {
    if (_lastGeneratedAt == null) return true;
    return DateTime.now().difference(_lastGeneratedAt!).inMinutes > 60;
  }

  InsightProvider() {
    _init();
  }

  Future<void> _init() async {
    // Refresh if stale on start
    if (isStale) {
      await refresh();
    }
  }

  Future<void> refresh() async {
    if (_isLoading) return;
    
    _isLoading = true;
    notifyListeners();
    
    try {
      final transactions = await ServiceLocator.transactionRepository.getAll();
      final budgets = await ServiceLocator.budgetRepository.getAll();
      final income = ServiceLocator.hiveConfigStore.monthlyIncome;

      _insights = await ServiceLocator.insightEngine.generate(
        transactions,
        budgets,
        income,
      );
      _lastGeneratedAt = DateTime.now();
    } catch (e) {
      debugPrint('InsightProvider Error: $e');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }
}
