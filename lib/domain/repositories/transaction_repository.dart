import '../models/transaction.dart';

abstract interface class TransactionRepository {
  Future<List<Transaction>> getAll();
  Future<List<Transaction>> getByDateRange(DateTime from, DateTime to);
  Future<List<Transaction>> getByCategory(int categoryId);
  Future<List<Transaction>> getUnconfirmed();
  Future<void> save(Transaction t);
  Future<void> update(Transaction t);
  Future<void> delete(String id);
  Future<void> deleteAll();
  Future<void> clearAccountData(String accountId, {required bool deleteTransactions});
  Stream<List<Transaction>> watchAll();
  String generateUuid();
}
