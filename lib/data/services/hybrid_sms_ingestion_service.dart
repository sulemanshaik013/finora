import 'package:telephony/telephony.dart';
import '../ml/tflite_sms_classifier.dart';
import '../ml/override_engine.dart';
import '../ml/feedback_collector.dart';
import '../../domain/services/sms_ingestion_service.dart';
import '../../domain/models/transaction.dart';
import '../../core/utils/uuid_generator.dart';
import '../../core/utils/app_logger.dart';
// ... other existing imports

class HybridSmsIngestionService implements SmsIngestionService {
  final TFLiteSmsClassifier _classifier;
  final OverrideEngine _overrides;
  final FeedbackCollector _feedback;
  final OnDeviceIntelligence _intel; // keeps regex entity extraction
  final CategorisationService _fallbackCat;
  final TransactionRepository _repo;
  final AccountDiscoveryService _accountDiscovery;
  static const _kDuplicateWindow = Duration(minutes: 15);

  HybridSmsIngestionService({
    required TFLiteSmsClassifier classifier,
    required OverrideEngine overrides,
    required FeedbackCollector feedback,
    required OnDeviceIntelligence intel,
    required CategorisationService fallbackCat,
    required TransactionRepository repository,
    required AccountDiscoveryService accountDiscovery,
  })  : _classifier = classifier,
        _overrides = overrides,
        _feedback = feedback,
        _intel = intel,
        _fallbackCat = fallbackCat,
        _repo = repository,
        _accountDiscovery = accountDiscovery;

  @override
  Future<SmsIngestionResult> syncFromInbox() async {
    // Fetch all SMS (regex pre-filter for keywords)
    final messages = await _fetchMessages();
    int saved = 0, skipped = 0;

    for (final msg in messages) {
      try {
        final body = msg.body ?? "";

        // LAYER 1A: Deterministic pre-filters (OTP, loan, noise)
        final intel = _intel.parse(body, sender: msg.address);
        if (!intel.isFinancial) {
          skipped++;
          continue;
        }

        // LAYER 1B: TFLite classification (may be null if model unavailable)
        final mlResult = _classifier.classify(body);
        if (mlResult != null && !mlResult.isFinancial) {
          skipped++;
          continue;
        }

        // LAYER 1C: Regex entity extraction (amount, date, merchant, bank)
        final amount = intel.amount;
        if (amount == null) {
          skipped++;
          continue;
        }
        final merchantKey = intel.merchantNormalized ?? "unknown";

        // LAYER 2: Override engine (user learned corrections)
        final regexCat = _fallbackCat.categorise(merchantKey);
        final override = _overrides.resolve(
          merchantKey: merchantKey,
          mlResult: mlResult,
          regexCategoryId: regexCat,
        );

        // Dedup check (±15 min window)
        final txDate = intel.txnDate ?? DateTime.now();
        if (await _isDuplicate(amount, merchantKey, txDate, _hash(body))) {
          skipped++;
          continue;
        }

        final accountId = await _accountDiscovery.discoverAndLinkAccount(
          accountIdentifier: intel.accountMasked,
          bankName: intel.bankName,
        );

        final tx = Transaction(
          uuid: UuidGenerator.generate(),
          amount: amount,
          merchantName: merchantKey,
          categoryId: override.categoryId,
          source: TransactionSource.sms,
          rawSms: body,
          smsBodyHash: _hash(body),
          dateTime: txDate,
          isConfirmed: override.source == CategorySource.override,
          bankName: intel.bankName,
          accountId: accountId,
        );

        await _repo.save(tx);
        await _overrides.incrementSeenCount(merchantKey);
        saved++;
      } catch (e, s) {
        AppLogger.error("HybridIngestion: error", e, s);
        skipped++;
      }
    }

    return SmsIngestionResult(
      totalFetched: messages.length,
      totalParsed: saved + skipped,
      totalSaved: saved,
      totalSkipped: skipped,
    );
  }

  // ... _fetchMessages, _isDuplicate, _hash same as existing impl
}
