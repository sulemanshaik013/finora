/// Result summary of one SMS ingestion run.
class SmsIngestionResult {
  final int totalFetched;
  final int totalParsed;
  final int totalSaved;
  final int totalSkipped;

  const SmsIngestionResult({
    required this.totalFetched,
    required this.totalParsed,
    required this.totalSaved,
    required this.totalSkipped,
  });

  @override
  String toString() =>
      'SmsIngestionResult(fetched=$totalFetched, parsed=$totalParsed, '
      'saved=$totalSaved, skipped=$totalSkipped)';
}

/// Domain contract for the end-to-end SMS → Transaction pipeline.
/// Implementations must be pure Dart (no Flutter UI code).
abstract interface class SmsIngestionService {
  /// Reads the device SMS inbox, parses bank messages, and saves new
  /// transactions. Returns a summary of what happened.
  Future<SmsIngestionResult> syncFromInbox();
}
