import 'dart:convert';
import 'package:crypto/crypto.dart';
import '../local/isar_database.dart';
import '../local/hive_config_store.dart';
import '../../domain/models/local_correction_record.dart';
import '../../core/utils/app_logger.dart';

class FeedbackCollector {
  final HiveConfigStore _config;
  FeedbackCollector(this._config);

  bool get feedbackConsented => _config.feedbackConsentGiven;

  /// Called every time the user changes a transaction category.
  Future<void> recordCorrection({
    required String merchantRaw, // will be anonymized internally
    required int oldCategoryId,
    required int newCategoryId,
    required String modelVersion,
    required String paymentMode,
    required bool hasAmount,
    required bool hasUpiRef,
    required int correctionCount,
  }) async {
    // Anonymize: SHA-256 hash of normalized merchant name
    final anonKey = _anonymize(merchantRaw);
    final now = DateTime.now();

    final record = LocalCorrectionRecord()
      ..merchantKey = anonKey
      ..oldCategoryId = oldCategoryId
      ..newCategoryId = newCategoryId
      ..modelVersion = modelVersion
      ..paymentModeEnum = paymentMode
      ..hasAmount = hasAmount
      ..hasUpiRef = hasUpiRef
      ..correctionCount = correctionCount
      ..dayBucket = "${now.year}-${now.month.toString().padLeft(2, "0")}"
      ..uploadPending = feedbackConsented
      ..uploadConsented = feedbackConsented;

    final isar = await IsarDatabase.getInstance();
    await isar.writeTxn(() => isar.localCorrectionRecords.put(record));
    AppLogger.debug(
        "FeedbackCollector: recorded correction (consent=$feedbackConsented)");
  }

  /// One-way hash: merchant name → anonymous key. Not reversible.
  String _anonymize(String raw) {
    final normalized =
        raw.toLowerCase().trim().replaceAll(RegExp(r"[^a-z0-9]"), "");
    return sha256.convert(utf8.encode(normalized)).toString().substring(0, 16);
  }

  /// Returns pending records as encrypted JSON payload for upload.
  Future<String?> buildUploadPayload(EncryptionService enc) async {
    if (!feedbackConsented) return null;
    final isar = await IsarDatabase.getInstance();
    final pending = await isar.localCorrectionRecords
        .where()
        .filter()
        .uploadPendingEqualTo(true)
        .findAll();
    if (pending.isEmpty) return null;

    final payload = pending
        .map((r) => {
              "mk": r.merchantKey, // anonymized hash
              "old": r.oldCategoryId,
              "new": r.newCategoryId,
              "mv": r.modelVersion,
              "pm": r.paymentModeEnum,
              "ha": r.hasAmount,
              "hu": r.hasUpiRef,
              "cc": r.correctionCount,
              "db": r.dayBucket,
            })
        .toList();

    final jsonStr = jsonEncode(payload);
    return enc.encrypt(jsonStr); // AES-256 encrypted
  }

  Future<void> markUploaded(List<int> ids) async {
    final isar = await IsarDatabase.getInstance();
    await isar.writeTxn(() async {
      for (final id in ids) {
        final r = await isar.localCorrectionRecords.get(id);
        if (r != null) {
          r.uploadPending = false;
          r.uploadedAt = DateTime.now();
          await isar.localCorrectionRecords.put(r);
        }
      }
    });
  }
}
