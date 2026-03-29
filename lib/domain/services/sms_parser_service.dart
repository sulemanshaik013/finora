import '../models/parsed_sms.dart';

abstract interface class SmsParserService {
  ParsedSms? parse(String rawSms);
  Future<List<DomainSmsMessage>> fetchRecentMessages();
}
