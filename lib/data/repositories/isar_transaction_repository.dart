import 'package:isar/isar.dart';
import '../../domain/models/transaction.dart';
import '../../domain/repositories/transaction_repository.dart';
import '../../core/utils/uuid_generator.dart';
import '../../service_locator.dart';

class IsarTransactionRepository implements TransactionRepository {
  final Isar _isar;

  IsarTransactionRepository(this._isar);

  @override
  Future<List<Transaction>> getAll() async {
    final raw = await _isar.transactions.where().sortByDateTimeDesc().findAll();
    return _decryptAll(raw);
  }

  @override
  Future<List<Transaction>> getByDateRange(DateTime from, DateTime to) async {
    return _isar.transactions
        .filter()
        .dateTimeBetween(from, to)
        .sortByDateTimeDesc()
        .findAll()
        .then(_decryptAll);
  }

  @override
  Future<List<Transaction>> getByCategory(int categoryId) async {
    return _isar.transactions
        .filter()
        .categoryIdEqualTo(categoryId)
        .sortByDateTimeDesc()
        .findAll()
        .then(_decryptAll);
  }

  @override
  Future<List<Transaction>> getUnconfirmed() async {
    return _isar.transactions
        .filter()
        .isConfirmedEqualTo(false)
        .sortByDateTimeDesc()
        .findAll()
        .then(_decryptAll);
  }

  @override
  Future<void> save(Transaction t) async {
    final uuid = t.uuid.isEmpty ? UuidGenerator.generate() : t.uuid;

    // Create new instance with generated UUID if necessary
    final transactionToSave = Transaction(
      uuid: uuid,
      amount: t.amount,
      merchantName: t.merchantName,
      categoryId: t.categoryId,
      source: t.source,
      dateTime: t.dateTime,
      rawSms: t.rawSms,
      isConfirmed: t.isConfirmed,
      isSplit: t.isSplit,
      splitShare: t.splitShare,
      isReimbursement: t.isReimbursement,
      note: t.note,
      accountId: t.accountId,
      bankName: t.bankName,
    );

    await _isar
        .writeTxn(() => _isar.transactions.put(_encrypt(transactionToSave)));
  }

  @override
  Future<void> update(Transaction t) async {
    await _isar.writeTxn(() => _isar.transactions.put(_encrypt(t)));
  }

  @override
  Future<void> delete(String uuid) async {
    await _isar.writeTxn(() => _isar.transactions.deleteByUuid(uuid));
  }

  @override
  Future<void> deleteAll() async {
    await _isar.writeTxn(() => _isar.transactions.clear());
  }

  @override
  Future<void> clearAccountData(String accountId,
      {required bool deleteTransactions}) async {
    final matches = await _isar.transactions
        .filter()
        .accountIdEqualTo(accountId)
        .findAll()
        .then(_decryptAll);

    await _isar.writeTxn(() async {
      if (deleteTransactions) {
        final ids = matches.map((t) => t.id).toList();
        await _isar.transactions.deleteAll(ids);
      } else {
        // Unlink transactions
        final unlinked =
            matches.map((t) => t.copyWith(accountId: null)).toList();
        await _isar.transactions.putAll(unlinked);
      }
    });
  }

  @override
  Stream<List<Transaction>> watchAll() {
    return _isar.transactions.where().watchLazy().asyncMap((_) => getAll());
  }

  @override
  String generateUuid() => UuidGenerator.generate();

// Helper methods to add to the class:
  Transaction _encrypt(Transaction t) {
    final enc = ServiceLocator.encryptionService;
    return t.copyWith(
      merchantName: enc.encrypt(t.merchantName) ?? t.merchantName,
      note: enc.encrypt(t.note),
      rawSms: enc.encrypt(t.rawSms),
    );
  }

  Transaction _decrypt(Transaction t) {
    final enc = ServiceLocator.encryptionService;
    return t.copyWith(
      merchantName: enc.decrypt(t.merchantName) ?? t.merchantName,
      note: enc.decrypt(t.note),
      rawSms: enc.decrypt(t.rawSms),
    );
  }

  List<Transaction> _decryptAll(List<Transaction> list) =>
      list.map(_decrypt).toList();
}
