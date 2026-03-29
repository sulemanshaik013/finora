abstract interface class NotificationService {
  Future<void> initialize();
  Future<void> showBudgetAlert(String categoryName, double spent, double limit);
  Future<void> cancelAll();
}
