import '../../domain/models/transaction.dart';

/// Model for a detected recurring payment.
class DetectedSubscription {
  final String merchantName;
  final double typicalAmount;
  final int categoryId;

  /// How many months in a row this merchant appeared.
  final int consecutiveMonths;

  /// The most recent transaction date for this subscription.
  final DateTime lastSeenAt;

  /// Estimated next due date based on recurrence pattern.
  final DateTime? estimatedNextDue;

  /// All transactions that make up this subscription history.
  final List<Transaction> history;

  DetectedSubscription({
    required this.merchantName,
    required this.typicalAmount,
    required this.categoryId,
    required this.consecutiveMonths,
    required this.lastSeenAt,
    required this.history,
    this.estimatedNextDue,
  });
}

class SubscriptionDetectionService {
  /// Analyse [transactions] and return a list of detected recurring payments.
  /// Sorted by highest amount descending.
  List<DetectedSubscription> detect(List<Transaction> transactions) {
    if (transactions.isEmpty) return [];

    final now = DateTime.now();
    final cutoff = now.subtract(const Duration(days: 92)); // ~3 months
    final recent =
        transactions.where((t) => t.dateTime.isAfter(cutoff)).toList();

    // Group by merchant name
    final byMerchant = <String, List<Transaction>>{};
    for (final t in recent) {
      byMerchant.putIfAbsent(t.merchantName, () => []).add(t);
    }

    final detected = <DetectedSubscription>[];

    for (final entry in byMerchant.entries) {
      final merchantName = entry.key;
      final txns = entry.value;

      // Need at least 2 transactions to detect recurrence
      if (txns.length < 2) continue;

      // Group by year-month key
      final byMonth = <String, List<Transaction>>{};
      for (final t in txns) {
        final key =
            '${t.dateTime.year}-${t.dateTime.month.toString().padLeft(2, '0')}';
        byMonth.putIfAbsent(key, () => []).add(t);
      }

      // Must appear in 2+ distinct months
      if (byMonth.length < 2) continue;

      // Check last 3 calendar months
      final monthKeys = <String>[];
      for (int i = 0; i < 3; i++) {
        final d = DateTime(now.year, now.month - i, 1);
        monthKeys.add('${d.year}-${d.month.toString().padLeft(2, '0')}');
      }
      final consecutiveMonths =
          monthKeys.where((k) => byMonth.containsKey(k)).length;

      if (consecutiveMonths < 2) continue;

      // Compute typical amount (median of last 3 occurrences)
      final sortedByDate = List<Transaction>.from(txns)
        ..sort((a, b) => b.dateTime.compareTo(a.dateTime));
      final lastThree = sortedByDate.take(3).toList();
      final amounts = lastThree.map((t) => t.effectiveAmount).toList()..sort();
      final typicalAmount = amounts[amounts.length ~/ 2]; // median

      // Amount consistency check — all amounts within ±15% of median
      final consistent = lastThree.every((t) {
        final ratio = (t.effectiveAmount - typicalAmount).abs() / typicalAmount;
        return ratio <= 0.15;
      });
      if (!consistent) continue;

      // Estimate next due date
      final lastSeen = sortedByDate.first.dateTime;
      final estimatedNext =
          DateTime(lastSeen.year, lastSeen.month + 1, lastSeen.day);

      detected.add(DetectedSubscription(
        merchantName: merchantName,
        typicalAmount: typicalAmount,
        categoryId: sortedByDate.first.categoryId,
        consecutiveMonths: consecutiveMonths,
        lastSeenAt: lastSeen,
        estimatedNextDue: estimatedNext,
        history: sortedByDate,
      ));
    }

    // Sort by amount descending (most expensive first)
    detected.sort((a, b) => b.typicalAmount.compareTo(a.typicalAmount));
    return detected;
  }
}
