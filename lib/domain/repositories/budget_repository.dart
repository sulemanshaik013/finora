import '../models/budget.dart';

abstract interface class BudgetRepository {
  Future<List<Budget>> getAll();
  Future<Budget?> getByCategoryId(int categoryId);
  Future<void> save(Budget b);
  Future<void> update(Budget b);
  Future<void> deleteAll();
  Stream<List<Budget>> watchAll();
}
