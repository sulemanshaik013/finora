import 'package:isar/isar.dart';

part 'budget.g.dart';

@collection
class Budget {
  Id id = Isar.autoIncrement;

  @Index(unique: true)
  final int categoryId;

  final double monthlyLimit;

  final double limitAmount;

  final double currentSpent;

  Budget({
    required this.categoryId,
    required this.monthlyLimit,
    required this.limitAmount,
    this.currentSpent = 0,
  });

  @ignore
  double get percentUsed =>
      monthlyLimit > 0 ? (currentSpent / monthlyLimit).clamp(0.0, 1.0) : 0.0;

  @ignore
  bool get isOverBudget => currentSpent > monthlyLimit;

  @ignore
  double get remainingAmount =>
      (monthlyLimit - currentSpent).clamp(0.0, double.infinity);
}
