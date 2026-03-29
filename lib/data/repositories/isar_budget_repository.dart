import 'package:isar/isar.dart';
import '../../domain/models/budget.dart';
import '../../domain/repositories/budget_repository.dart';

class IsarBudgetRepository implements BudgetRepository {
  final Isar _isar;

  IsarBudgetRepository(this._isar);

  @override
  Future<List<Budget>> getAll() async {
    return _isar.budgets.where().findAll();
  }

  @override
  Future<Budget?> getByCategoryId(int categoryId) async {
    return _isar.budgets.filter().categoryIdEqualTo(categoryId).findFirst();
  }

  @override
  Future<void> save(Budget b) async {
    await _isar.writeTxn(() => _isar.budgets.put(b));
  }

  @override
  Future<void> update(Budget b) async {
    await _isar.writeTxn(() => _isar.budgets.put(b));
  }

  @override
  Future<void> deleteAll() async {
    await _isar.writeTxn(() => _isar.budgets.clear());
  }

  @override
  Stream<List<Budget>> watchAll() {
    return _isar.budgets.where().watchLazy().asyncMap((_) => getAll());
  }
}
