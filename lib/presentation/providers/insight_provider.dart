import 'dart:async';
import 'package:flutter/material.dart';
import '../../domain/models/insight.dart';
import '../../service_locator.dart';
import '../../core/utils/app_logger.dart';

class InsightProvider extends ChangeNotifier {
  List<Insight> _insights = [];
  List<Insight> get insights => _insights;

  bool _isLoading = false;
  bool get isLoading => _isLoading;

  DateTime? _lastGeneratedAt;
  DateTime? get lastGeneratedAt => _lastGeneratedAt;

  Timer? _debounceTimer;

  bool get isStale {
    if (_lastGeneratedAt == null) return true;
    return DateTime.now().difference(_lastGeneratedAt!).inMinutes > 60;
  }

  InsightProvider() {
    _init();
  }

  Future<void> _init() async {
    if (isStale) await _generate();
  }

  void refresh() {
    _debounceTimer?.cancel();
    _debounceTimer = Timer(const Duration(milliseconds: 500), _generate);
  }

  Future<void> _generate() async {
    if (_isLoading) return;

    _isLoading = true;
    notifyListeners();

    try {
      final transactions = await ServiceLocator.transactionRepository.getAll();
      final budgets = await ServiceLocator.budgetRepository.getAll();
      final income = ServiceLocator.hiveConfigStore.monthlyIncome;

      final newInsights = await ServiceLocator.insightEngine.generate(
        transactions,
        budgets,
        income,
      );

      final newIds = newInsights.map((i) => i.id).toSet();
      final oldIds = _insights.map((i) => i.id).toSet();
      if (newIds.difference(oldIds).isNotEmpty ||
          oldIds.difference(newIds).isNotEmpty) {
        _insights = newInsights;
      }

      _lastGeneratedAt = DateTime.now();
    } catch (e, stack) {
      AppLogger.error('InsightProvider: generation failed', e, stack);
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _debounceTimer?.cancel();
    super.dispose();
  }
}
