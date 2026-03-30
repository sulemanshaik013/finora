import 'dart:async';
import 'package:flutter/foundation.dart';
import 'local_notification_service.dart';
import '../../service_locator.dart';
import '../../domain/models/insight.dart';

class PulseService {
  Timer? _timer;
  String? _lastNotificationTitle;

  static final PulseService _instance = PulseService._internal();
  factory PulseService() => _instance;
  PulseService._internal();

  void start() {
    _timer?.cancel();
    _schedulePulse();
    _timer = Timer.periodic(const Duration(minutes: 120), (_) {
      _schedulePulse();
    });
  }

  void stop() {
    _timer?.cancel();
    _timer = null;
  }

  // Defer the first pulse by 10s so startup I/O settles first
  void _schedulePulse() {
    Future.delayed(const Duration(seconds: 10), refreshInsights);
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

      for (final insight in insights) {
        if (insight.severity == InsightSeverity.warning) {
          if (insight.title != _lastNotificationTitle) {
            _lastNotificationTitle = insight.title;
            await ServiceLocator.localNotificationService.showNotification(
              id: LocalNotificationService.insightAlertId,
              title: insight.title,
              body: insight.body,
            );
          }
          break; // one notification per pulse
        }
      }
    } catch (e) {
      if (kDebugMode) print('PulseService error: $e');
    }
  }
}
