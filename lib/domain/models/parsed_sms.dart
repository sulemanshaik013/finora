import 'package:equatable/equatable.dart';

enum ParsedSmsType { debit, credit }

class ParsedSms extends Equatable {
  final double amount;
  final String merchantName;
  final ParsedSmsType type;
  final String bankName;
  final String? accountIdentifier;
  final String rawText;
  final DateTime parsedAt;

  const ParsedSms({
    required this.amount,
    required this.merchantName,
    required this.type,
    required this.bankName,
    this.accountIdentifier,
    required this.rawText,
    required this.parsedAt,
  });

  @override
  List<Object?> get props => [
        amount,
        merchantName,
        type,
        bankName,
        accountIdentifier,
        rawText,
        parsedAt,
      ];
}

class DomainSmsMessage extends Equatable {
  final String? body;
  final String? address;
  final DateTime? date;

  const DomainSmsMessage({this.body, this.address, this.date});

  @override
  List<Object?> get props => [body, address, date];
}
