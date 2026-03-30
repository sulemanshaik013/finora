import 'package:isar/isar.dart';
part "local_correction_record.g.dart";

@collection
class LocalCorrectionRecord {
  Id id = Isar.autoIncrement;

  late String merchantKey; // normalized, NOT raw name from SMS
  late int oldCategoryId; // what the model predicted
  late int newCategoryId; // what the user chose
  late String modelVersion; // which model was wrong
  late String paymentModeEnum; // "upi" | "card" | "neft" etc.
  late bool hasAmount; // structural: was amount present
  late bool hasUpiRef; // structural: was UPI ref present
  late int correctionCount; // nth correction for this merchant
  late String dayBucket; // "2026-03" (month precision only)
  late bool uploadPending; // false once successfully uploaded
  late bool uploadConsented; // true only if user opted in
  DateTime? uploadedAt;
}
