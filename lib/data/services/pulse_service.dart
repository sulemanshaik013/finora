import 'dart:async';
import 'package:flutter/foundation.dart';
import 'local_notification_service.dart';
import '../../service_locator.dart';
import '../../domain/models/insight.dart';

class PulseService {
  Timer? _timer;
  
  // Singleton instance
  static final PulseService _instance = PulseService._internal();
  factory PulseService() => _instance;
  PulseService._internal();

  void start() {
    // Initial generation on start
    refreshInsights();

    _timer?.cancel();
    _timer = Timer.periodic(const Duration(minutes: 60), (timer) {
      if (kDebugMode) {
        print('Pulse: Triggering periodic insight generation.');
      }
      refreshInsights();
    });
  }

  void stop() {
    _timer?.cancel();
  }

  Future<void> refreshInsights() async {
    try {
      final transactions = await ServiceLocator.transactionRepository.getAll();
      final budgets = await ServiceLocator.budgetRepository.getAll();
      final income = ServiceLocator.hiveConfigStore.monthlyIncome;

      final insights = await ServiceLocator.insightEngine.generate(
        transactions,
        budgets,
        income,
      );
      
      // If any of the insights are 'warning' severity, show a notification
      for (var insight in insights) {
        if (insight.severity == InsightSeverity.warning) {
          await ServiceLocator.localNotificationService.showNotification(
            id: LocalNotificationService.insightAlertId, 
            title: insight.title, 
            body: insight.body,
          );
          break; // only one notification per batch
        }
      }
    } catch (e) {
      if (kDebugMode) {
        print('Pulse Error: $e');
      }
    }
  }
}
