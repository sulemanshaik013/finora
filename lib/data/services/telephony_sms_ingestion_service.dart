import 'package:fynnix/service_locator.dart';

import '../../core/utils/app_logger.dart';
import '../../core/utils/uuid_generator.dart';
import '../../domain/models/transaction.dart';
import '../../domain/repositories/transaction_repository.dart';
import '../../domain/services/categorisation_service.dart';
import '../../domain/services/sms_ingestion_service.dart';
import '../../domain/services/sms_parser_service.dart';
import 'account_discovery_service.dart';

class TelephonySmsIngestionService implements SmsIngestionService {
  final SmsParserService _parser;
  final CategorisationService _categorisation;
  final TransactionRepository _repository;
  final AccountDiscoveryService _accountDiscovery;

  static const _kDuplicateWindow = Duration(minutes: 2);

  TelephonySmsIngestionService({
    required SmsParserService parser,
    required CategorisationService categorisation,
    required TransactionRepository repository,
    required AccountDiscoveryService accountDiscovery,
  })  : _parser = parser,
        _categorisation = categorisation,
        _repository = repository,
        _accountDiscovery = accountDiscovery;

  @override
  Future<SmsIngestionResult> syncFromInbox() async {
    int totalFetched = 0;
    int totalParsed = 0;
    int totalSaved = 0;
    int totalSkipped = 0;

    try {
      final messages = await _parser.fetchRecentMessages();
      totalFetched = messages.length;
      AppLogger.debug('SmsIngestion: $totalFetched bank messages fetched');

      for (final msg in messages) {
        final body = msg.body;
        if (body == null || body.trim().isEmpty) {
          totalSkipped++;
          continue;
        }

        try {
          final parsed = _parser.parse(body);
          ServiceLocator.onDeviceIntelligence.parse(body, sender: msg.address);
          if (parsed == null) {
            AppLogger.debug('SmsIngestion: could not parse message');
            continue;
          }
          totalParsed++;

          final txDateTime = msg.date ?? DateTime.now();

          // Duplicate check
          final isDup = await _isDuplicate(
            amount: parsed.amount,
            merchantName: parsed.merchantName,
            dateTime: txDateTime,
            smsBodyHash: _fnv32Hash(body),
          );
          if (isDup) {
            AppLogger.debug('SmsIngestion: duplicate skipped');
            totalSkipped++;
            continue;
          }

          // Enrich with OnDeviceIntelligence layer
          final intel = ServiceLocator.onDeviceIntelligence.parse(
            body,
            sender: msg.address,
          );

          // Pick the best merchant name
          final bestMerchantName = (intel.isFinancial &&
                  intel.merchantNormalized != null &&
                  intel.merchantNormalized != 'Unknown' &&
                  intel.merchantNormalized!.isNotEmpty)
              ? intel.merchantNormalized!
              : parsed.merchantName;

          // Categorise
          final categoryId = _categorisation.categorise(bestMerchantName);

          // Auto-discover or bind to an Account
          final linkedAccountId =
              await _accountDiscovery.discoverAndLinkAccount(
            accountIdentifier: parsed.accountIdentifier,
            bankName: parsed.bankName ?? intel.bankName,
          );

          // Build Transaction
          final transaction = Transaction(
            uuid: UuidGenerator.generate(),
            amount: parsed.amount,
            merchantName: bestMerchantName,
            categoryId: categoryId,
            source: TransactionSource.sms,
            rawSms: body,
            smsBodyHash: _fnv32Hash(body),
            dateTime: txDateTime,
            isConfirmed: false,
            bankName: parsed.bankName ?? intel.bankName,
            accountId: linkedAccountId,
          );

          // Persist
          await _repository.save(transaction);

          totalSaved++;
          AppLogger.debug(
              'SmsIngestion: saved — ${parsed.merchantName} ₹${parsed.amount}');
        } catch (e, stack) {
          AppLogger.error('SmsIngestion: error processing message', e, stack);
          totalSkipped++;
        }
      }
    } catch (e, stack) {
      AppLogger.error('SmsIngestion: syncFromInbox failed', e, stack);
    }

    return SmsIngestionResult(
      totalFetched: totalFetched,
      totalParsed: totalParsed,
      totalSaved: totalSaved,
      totalSkipped: totalSkipped,
    );
  }

  // Duplicate detection

  Future<bool> _isDuplicate({
    required double amount,
    required String merchantName,
    required DateTime dateTime,
    required int smsBodyHash,
  }) async {
    final from = dateTime.subtract(_kDuplicateWindow);
    final to = dateTime.add(_kDuplicateWindow);
    final candidates = await _repository.getByDateRange(from, to);

    return candidates.any((t) =>
        t.amount == amount &&
        t.merchantName == merchantName &&
        (t.smsBodyHash == null || t.smsBodyHash == smsBodyHash));
  }

  int _fnv32Hash(String input) {
    const int fnvPrime = 0x01000193;
    const int fnvOffset = 0x811c9dc5;
    var hash = fnvOffset;
    for (final byte in input.codeUnits) {
      hash ^= byte;
      hash = (hash * fnvPrime) & 0xFFFFFFFF;
    }
    return hash;
  }
}
