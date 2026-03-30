import '../local/isar_database.dart';
import '../../domain/models/merchant_profile.dart';
import 'tflite_sms_classifier.dart';
import '../../core/utils/app_logger.dart';

enum CategorySource { tflite, override, regex, manual }

class OverrideResult {
  final int categoryId;
  final CategorySource source;
  final double finalConfidence;
  final String? overrideReason; // for transparency log
  const OverrideResult({
    required this.categoryId,
    required this.source,
    required this.finalConfidence,
    this.overrideReason,
  });
}

class OverrideEngine {
  // In-memory cache for O(1) lookup
  final Map<String, MerchantProfile> _cache = {};
  bool _loaded = false;

  static final OverrideEngine _i = OverrideEngine._();
  factory OverrideEngine() => _i;
  OverrideEngine._();

  Future<void> initialize() async {
    if (_loaded) return;
    final isar = await IsarDatabase.getInstance();
    final profiles = await isar.merchantProfiles.where().findAll();
    for (final p in profiles) {
      _cache[p.merchantKey] = p;
    }
    _loaded = true;
    AppLogger.debug("OverrideEngine: loaded ${_cache.length} profiles");
  }

  /// Core decision: TFLite hint vs user override.
  OverrideResult resolve({
    required String merchantKey,
    required SmsClassification? mlResult,
    required int regexCategoryId, // fallback from keyword service
  }) {
    final profile = _cache[merchantKey.toLowerCase()];

    // No ML result: use override or regex
    if (mlResult == null || !mlResult.isFinancial) {
      if (profile != null && profile.correctionCount >= 1) {
        return OverrideResult(
            categoryId: profile.userCategoryId,
            source: CategorySource.override,
            finalConfidence: profile.overrideWeight,
            overrideReason: "user_override_c${profile.correctionCount}");
      }
      return OverrideResult(
          categoryId: regexCategoryId,
          source: CategorySource.regex,
          finalConfidence: 0.5,
          overrideReason: null);
    }

    // ML result present — check if override wins
    final mlCat = mlResult.categoryHint ?? regexCategoryId;
    final mlConf = mlResult.categoryConfidence;

    if (profile != null) {
      final w = profile.overrideWeight;
      // Override wins if its weight exceeds ML confidence
      if (w >= mlConf || profile.correctionCount >= 3) {
        return OverrideResult(
            categoryId: profile.userCategoryId,
            source: CategorySource.override,
            finalConfidence: w,
            overrideReason:
                "user_beats_ml(${(w * 100).round()}% vs ${(mlConf * 100).round()}%)");
      }
    }

    // ML wins
    return OverrideResult(
        categoryId: mlCat,
        source: CategorySource.tflite,
        finalConfidence: mlConf,
        overrideReason: null);
  }

  /// Record a user correction. Call from transaction edit flow.
  Future<void> recordCorrection({
    required String merchantKey,
    required String canonicalName,
    required int newCategoryId,
    required String? modelVersion,
  }) async {
    final isar = await IsarDatabase.getInstance();
    final key = merchantKey.toLowerCase();
    final existing = _cache[key];

    final updated = MerchantProfile()
      ..merchantKey = key
      ..canonicalName = canonicalName
      ..userCategoryId = newCategoryId
      ..correctionCount = (existing?.correctionCount ?? 0) + 1
      ..totalSeenCount = (existing?.totalSeenCount ?? 0)
      ..lastCorrectedAt = DateTime.now()
      ..overrideWeight = _computeWeight((existing?.correctionCount ?? 0) + 1)
      ..modelVersion = modelVersion;
    if (existing != null) updated.id = existing.id;

    await isar.writeTxn(() => isar.merchantProfiles.put(updated));
    _cache[key] = updated; // hot-update cache
    AppLogger.debug(
        "OverrideEngine: correction recorded for $key → cat $newCategoryId");
  }

  double _computeWeight(int n) => 1.0 - (1.0 / (n + 1));

  Future<void> incrementSeenCount(String merchantKey) async {
    final key = merchantKey.toLowerCase();
    final p = _cache[key];
    if (p == null) return;
    p.totalSeenCount++;
    final isar = await IsarDatabase.getInstance();
    await isar.writeTxn(() => isar.merchantProfiles.put(p));
  }
}
