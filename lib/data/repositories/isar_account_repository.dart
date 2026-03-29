import 'package:isar/isar.dart';
import '../../domain/models/account.dart';
import '../../domain/repositories/account_repository.dart';
import '../../core/utils/uuid_generator.dart';

class IsarAccountRepository implements AccountRepository {
  final Isar _isar;

  IsarAccountRepository(this._isar);

  @override
  Future<List<Account>> getAll() async {
    return _isar.accounts.where().findAll();
  }

  @override
  Future<void> save(Account a) async {
    final uuid = a.uuid.isEmpty ? UuidGenerator.generate() : a.uuid;
    
    final accountToSave = Account(
      uuid: uuid,
      name: a.name,
      type: a.type,
      balance: a.balance,
      colorHex: a.colorHex,
      bankName: a.bankName,
      lastUpdated: DateTime.now(),
    );

    await _isar.writeTxn(() => _isar.accounts.put(accountToSave));
  }

  @override
  Future<void> update(Account a) async {
    final accountToUpdate = Account(
      uuid: a.uuid,
      name: a.name,
      type: a.type,
      balance: a.balance,
      colorHex: a.colorHex,
      bankName: a.bankName,
      lastUpdated: DateTime.now(),
    )..id = a.id;

    await _isar.writeTxn(() => _isar.accounts.put(accountToUpdate));
  }

  @override
  Future<void> delete(String uuid) async {
    await _isar.writeTxn(() => _isar.accounts.deleteByUuid(uuid));
  }

  @override
  Future<void> deleteAll() async {
    await _isar.writeTxn(() => _isar.accounts.clear());
  }

  @override
  Stream<List<Account>> watchAll() {
    return _isar.accounts.where().watchLazy().asyncMap((_) => getAll());
  }
}
