import '../../core/utils/app_logger.dart';
import '../../core/utils/uuid_generator.dart';
import '../../domain/models/transaction.dart';
import '../../domain/repositories/transaction_repository.dart';
import '../../domain/services/categorisation_service.dart';
import '../../domain/services/sms_ingestion_service.dart';
import '../../domain/services/sms_parser_service.dart';
import 'account_discovery_service.dart';

/// Concrete implementation of [SmsIngestionService].
///
/// Pipeline:
///   fetch bank SMS → parse → categorise → dedup → save
///
/// This class contains ONLY pure Dart business logic.
/// No Flutter UI code belongs here.
class TelephonySmsIngestionService implements SmsIngestionService {
  final SmsParserService _parser;
  final CategorisationService _categorisation;
  final TransactionRepository _repository;
  final AccountDiscoveryService _accountDiscovery;

  /// Tolerance window for duplicate detection (±2 minutes).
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

  // ---------------------------------------------------------------------------
  // Public API
  // ---------------------------------------------------------------------------

  @override
  Future<SmsIngestionResult> syncFromInbox() async {
    int totalFetched = 0;
    int totalParsed = 0;
    int totalSaved = 0;
    int totalSkipped = 0;

    try {
      // 1. Fetch bank SMS messages from the device inbox
      final messages = await _parser.fetchRecentMessages();
      totalFetched = messages.length;
      AppLogger.debug('SmsIngestion: $totalFetched bank messages fetched');

      // 2. Process each message
      for (final msg in messages) {
        final body = msg.body;
        if (body == null || body.trim().isEmpty) {
          totalSkipped++;
          continue;
        }

        try {
          // 3. Parse the raw SMS text
          final parsed = _parser.parse(body);
          if (parsed == null) {
            AppLogger.debug('SmsIngestion: could not parse → ${body.substring(0, body.length.clamp(0, 60))}…');
            continue;
          }
          totalParsed++;

          // 4. Use the SMS timestamp for dateTime; fall back to DateTime.now()
          final txDateTime = msg.date ?? DateTime.now();

          // 5. Duplicate check
          final isDup = await _isDuplicate(
            amount: parsed.amount,
            merchantName: parsed.merchantName,
            dateTime: txDateTime,
          );
          if (isDup) {
            AppLogger.debug('SmsIngestion: duplicate skipped — ${parsed.merchantName} ₹${parsed.amount}');
            totalSkipped++;
            continue;
          }

          // 6. Categorise
          final categoryId = _categorisation.categorise(parsed.merchantName);

          // 7. Auto-discover or bind to an Account
          final linkedAccountId = await _accountDiscovery.discoverAndLinkAccount(
            accountIdentifier: parsed.accountIdentifier,
            bankName: parsed.bankName,
          );

          // 8. Build Transaction
          final transaction = Transaction(
            uuid: UuidGenerator.generate(),
            amount: parsed.amount,
            merchantName: parsed.merchantName,
            categoryId: categoryId,
            source: TransactionSource.sms,
            rawSms: body,           // store original SMS text
            dateTime: txDateTime,   // real SMS timestamp
            isConfirmed: false,     // user reviews on Transactions screen
            bankName: parsed.bankName,
            accountId: linkedAccountId, // Connect the transaction to the specific bank account
          );

          // 9. Persist
          await _repository.save(transaction);
          totalSaved++;
          AppLogger.debug('SmsIngestion: saved — ${parsed.merchantName} ₹${parsed.amount} @ $txDateTime');

        } catch (e, stack) {
          // Individual message failure must never crash the whole pipeline
          AppLogger.error('SmsIngestion: error processing single message', e, stack);
          totalSkipped++;
        }
      }

      final result = SmsIngestionResult(
        totalFetched: totalFetched,
        totalParsed: totalParsed,
        totalSaved: totalSaved,
        totalSkipped: totalSkipped,
      );
      AppLogger.debug('SmsIngestion complete: $result');
      return result;

    } catch (e, stack) {
      // Top-level fail-safe: the app must never crash due to SMS parsing
      AppLogger.error('SmsIngestion: fatal error in syncFromInbox', e, stack);
      return SmsIngestionResult(
        totalFetched: totalFetched,
        totalParsed: totalParsed,
        totalSaved: totalSaved,
        totalSkipped: totalSkipped,
      );
    }
  }

  // ---------------------------------------------------------------------------
  // Helpers
  // ---------------------------------------------------------------------------

  /// Returns true if a transaction with the same amount and merchant already
  /// exists within [_kDuplicateWindow] of [dateTime].
  Future<bool> _isDuplicate({
    required double amount,
    required String merchantName,
    required DateTime dateTime,
  }) async {
    try {
      final from = dateTime.subtract(_kDuplicateWindow);
      final to = dateTime.add(_kDuplicateWindow);
      final existing = await _repository.getByDateRange(from, to);
      return existing.any(
        (t) => t.amount == amount &&
            t.merchantName.toLowerCase() == merchantName.toLowerCase(),
      );
    } catch (e, stack) {
      AppLogger.error('SmsIngestion._isDuplicate failed', e, stack);
      return false; // default to NOT a duplicate so we don't lose data
    }
  }
}
