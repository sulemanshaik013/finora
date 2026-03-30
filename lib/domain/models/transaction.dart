import 'package:isar/isar.dart';

part 'transaction.g.dart';

enum TransactionSource { sms, manual, csvImport }

@collection
class Transaction {
  Id id = Isar.autoIncrement;

  @Index(unique: true)
  final String uuid;

  final double amount;

  @Index()
  final String merchantName;

  @Index()
  final int categoryId;

  @enumerated
  final TransactionSource source;

  final String? rawSms;

  final int? smsBodyHash;

  @Index()
  final DateTime dateTime;

  final bool isConfirmed;
  final bool isSplit;
  final double? splitShare;
  final bool isReimbursement;
  final String? note;
  final String? accountId;
  final String? bankName;

  Transaction({
    required this.uuid,
    required this.amount,
    required this.merchantName,
    required this.categoryId,
    required this.source,
    required this.dateTime,
    this.rawSms,
    this.smsBodyHash,
    this.isConfirmed = false,
    this.isSplit = false,
    this.splitShare,
    this.isReimbursement = false,
    this.note,
    this.accountId,
    this.bankName,
  });

  @ignore
  double get effectiveAmount =>
      (isSplit && splitShare != null) ? splitShare! : amount;

  Transaction copyWith({
    String? uuid,
    double? amount,
    String? merchantName,
    int? categoryId,
    TransactionSource? source,
    DateTime? dateTime,
    String? rawSms,
    int? smsBodyHash,
    bool? isConfirmed,
    bool? isSplit,
    double? splitShare,
    bool? isReimbursement,
    String? note,
    String? accountId,
    String? bankName,
  }) {
    return Transaction(
      uuid: uuid ?? this.uuid,
      amount: amount ?? this.amount,
      merchantName: merchantName ?? this.merchantName,
      categoryId: categoryId ?? this.categoryId,
      source: source ?? this.source,
      dateTime: dateTime ?? this.dateTime,
      rawSms: rawSms ?? this.rawSms,
      smsBodyHash: smsBodyHash ?? this.smsBodyHash,
      isConfirmed: isConfirmed ?? this.isConfirmed,
      isSplit: isSplit ?? this.isSplit,
      splitShare: splitShare ?? this.splitShare,
      isReimbursement: isReimbursement ?? this.isReimbursement,
      note: note ?? this.note,
      accountId: accountId ?? this.accountId,
      bankName: bankName ?? this.bankName,
    )..id = this.id;
  }
}
