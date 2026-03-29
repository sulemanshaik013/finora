import '../models/transaction.dart';
import '../models/budget.dart';
import '../models/insight.dart';

abstract interface class InsightEngine {
  Future<List<Insight>> generate(
    List<Transaction> transactions,
    List<Budget> budgets,
    double? monthlyIncome,
  );
}
