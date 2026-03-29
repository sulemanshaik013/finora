import '../models/account.dart';

abstract interface class AccountRepository {
  Future<List<Account>> getAll();
  Future<void> save(Account a);
  Future<void> update(Account a);
  Future<void> delete(String id);
  Future<void> deleteAll();
  Stream<List<Account>> watchAll();
}
