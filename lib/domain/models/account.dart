import 'package:isar/isar.dart';

part 'account.g.dart';

enum AccountType { bank, creditCard, wallet, epf, other }

@collection
class Account {
  Id id = Isar.autoIncrement;

  @Index(unique: true)
  final String uuid;

  final String name;

  @enumerated
  final AccountType type;

  final double balance;

  final String colorHex;

  final String? bankName;

  final DateTime lastUpdated;

  Account({
    required this.uuid,
    required this.name,
    required this.type,
    required this.balance,
    required this.colorHex,
    this.bankName,
    required this.lastUpdated,
  });

}
