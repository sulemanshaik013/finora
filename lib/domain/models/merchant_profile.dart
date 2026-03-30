import 'package:isar/isar.dart';
part "merchant_profile.g.dart";

/// Richer per-merchant learning record, replacing CategoryOverride.
/// Existing CategoryOverride records are migrated on first launch.
@collection
class MerchantProfile {
  Id id = Isar.autoIncrement;

  @Index(unique: true)
  late String merchantKey; // normalized lowercase key

  late String canonicalName; // display name after correction
  late int userCategoryId; // category chosen by user
  late int correctionCount; // times user has corrected this merchant
  late int totalSeenCount; // times this merchant appeared in SMS
  late DateTime lastCorrectedAt;
  late double overrideWeight; // 0.0–1.0, computed from correctionCount
  String? senderPattern; // regex matching known bank senders
  String? modelVersion; // model version when correction was made
}
