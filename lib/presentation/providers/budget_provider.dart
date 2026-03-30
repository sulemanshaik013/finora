import 'dart:async';
import 'package:flutter/material.dart';
import '../../domain/models/budget.dart';
import '../../domain/repositories/budget_repository.dart';
import '../../domain/repositories/transaction_repository.dart';
import '../../service_locator.dart';
import '../../data/services/local_notification_service.dart';

class BudgetProvider extends ChangeNotifier {
  final BudgetRepository _budgetRepository = ServiceLocator.budgetRepository;
  final TransactionRepository _transactionRepository =
      ServiceLocator.transactionRepository;

  List<Budget> _budgets = [];
  List<Budget> get budgets => _budgets;

  Map<int, double> _categorySpending = {};
  Map<int, double> get categorySpending => _categorySpending;

  BudgetProvider() {
    _init();
  }

  Future<void> _init() async {
    _budgets = await _budgetRepository.getAll();
    _recalculateSpending();
    notifyListeners();

    // Listen for changes in budgets or transactions
    _budgetRepository.watchAll().listen((budgets) {
      _budgets = budgets;
      _recalculateSpending();
      notifyListeners();
    });

    _transactionRepository.watchAll().listen((_) {
      _recalculateSpending();
      notifyListeners();
    });
  }

  Future<void> refresh() async {
    await _init();
  }

  Future<void> _recalculateSpending() async {
    final transactions = await _transactionRepository.getAll();
    final now = DateTime.now();
    final firstDay = DateTime(now.year, now.month, 1);

    _categorySpending = {};
    for (var t in transactions.where((t) => t.dateTime.isAfter(firstDay))) {
      _categorySpending[t.categoryId] =
          (_categorySpending[t.categoryId] ?? 0.0) + t.effectiveAmount;
    }

    // Check for budget breaches and notify
    for (var budget in _budgets) {
      final spent = _categorySpending[budget.categoryId] ?? 0.0;
      if (spent >= budget.monthlyLimit && budget.monthlyLimit > 0) {
        ServiceLocator.localNotificationService.showNotification(
          id: LocalNotificationService.budgetWarningId + budget.categoryId,
          title: 'Budget Alert',
          body:
              'You have exceeded your monthly limit for category ${budget.categoryId}.',
        );
      }
    }
  }

  Future<void> save(Budget b) async {
    await _budgetRepository.save(b);
  }

  Future<void> update(Budget b) async {
    await _budgetRepository.update(b);
  }

  double getSpentAmountForCategory(int categoryId) {
    return _categorySpending[categoryId] ?? 0.0;
  }

  double getRemainingAmountForCategory(int categoryId) {
    final budget = _budgets.firstWhere((b) => b.categoryId == categoryId,
        orElse: () =>
            Budget(categoryId: categoryId, monthlyLimit: 0, limitAmount: 0));
    final spent = getSpentAmountForCategory(categoryId);
    return budget.monthlyLimit - spent;
  }
}
