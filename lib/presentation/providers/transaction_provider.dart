import 'dart:async';
import 'package:flutter/foundation.dart';
import '../../domain/models/transaction.dart';
import '../../domain/repositories/transaction_repository.dart';
import '../../service_locator.dart';
import '../../core/utils/app_logger.dart';

class TransactionProvider extends ChangeNotifier {
  final TransactionRepository _repository =
      ServiceLocator.transactionRepository;

  List<Transaction> _all = [];
  List<Transaction> get all => _all;

  List<Transaction> get unconfirmed =>
      _all.where((t) => !t.isConfirmed).toList();

  bool _isLoading = false;
  bool get isLoading => _isLoading;

  /// Separate flag so the UI can show a "syncing" indicator independently of
  /// the general loading state.
  bool _isSyncing = false;
  bool get isSyncing => _isSyncing;

  StreamSubscription<List<Transaction>>? _subscription;

  TransactionProvider() {
    _init();
  }

  Future<void> _init() async {
    _isLoading = true;
    notifyListeners();

    // Initial load from DB
    _all = await _repository.getAll();
    _isLoading = false;
    notifyListeners();

    // Reactive: listen for any DB changes (saves/updates/deletes)
    _subscription = _repository.watchAll().listen((transactions) {
      _all = transactions;
      notifyListeners();
    });
  }

  @override
  void dispose() {
    _subscription?.cancel();
    super.dispose();
  }

  // ---------------------------------------------------------------------------
  // Filtering & Aggregation
  // ---------------------------------------------------------------------------

  String? _searchQuery;
  set searchQuery(String? query) {
    _searchQuery = query;
    notifyListeners();
  }

  List<Transaction> filteredBy({
    List<int>? categoryIds, // CHANGED: was single int? categoryId
    DateTime? from,
    DateTime? to,
    String? searchQuery,
  }) {
    var list = _all;

    if (categoryIds != null && categoryIds.isNotEmpty) {
      list = list.where((t) => categoryIds.contains(t.categoryId)).toList();
    }

    if (from != null && to != null) {
      list = list
          .where((t) => t.dateTime.isAfter(from) && t.dateTime.isBefore(to))
          .toList();
    }

    final query = searchQuery ?? _searchQuery;
    if (query != null && query.isNotEmpty) {
      final q = query.toLowerCase();
      list = list
          .where((t) =>
              t.merchantName.toLowerCase().contains(q) ||
              (t.note?.toLowerCase().contains(q) ?? false))
          .toList();
    }

    return list;
  }

  double get totalForCurrentMonth {
    final now = DateTime.now();
    final firstDay = DateTime(now.year, now.month, 1);
    return _all
        .where((t) =>
            t.dateTime.isAfter(firstDay) &&
            t.source != TransactionSource.csvImport)
        .fold(0.0, (sum, t) => sum + t.effectiveAmount);
  }

  double get totalForToday {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    return _all
        .where((t) => t.dateTime.isAfter(today))
        .fold(0.0, (sum, t) => sum + t.effectiveAmount);
  }

  double get totalForCurrentYear {
    final now = DateTime.now();
    final firstDay = DateTime(now.year, 1, 1);
    return _all
        .where((t) => t.dateTime.isAfter(firstDay))
        .fold(0.0, (sum, t) => sum + t.effectiveAmount);
  }

  // ---------------------------------------------------------------------------
  // CRUD
  // ---------------------------------------------------------------------------

  Future<void> save(Transaction t) async {
    await _repository.save(t);
  }

  Future<void> confirm(Transaction t) async {
    final updated = t.copyWith(isConfirmed: true);
    await _repository.update(updated);
  }

  Future<void> recategorise(Transaction t, int newCategoryId) async {
    final updated = t.copyWith(categoryId: newCategoryId);
    await _repository.update(updated);
    await ServiceLocator.categoryRepository
        .saveOverride(t.merchantName, newCategoryId);
  }

  Future<void> delete(String uuid) async {
    await _repository.delete(uuid);
  }

  // ---------------------------------------------------------------------------
  // SMS Sync (delegates to SmsIngestionService)
  // ---------------------------------------------------------------------------

  /// Runs the full SMS ingestion pipeline.
  ///
  /// The reactive [watchAll] stream in [_init] means the UI will update
  /// automatically once new transactions are written to the DB — no manual
  /// reload is needed here.
  Future<void> syncFromSms() async {
    if (_isSyncing) {
      AppLogger.debug(
          'TransactionProvider.syncFromSms: already syncing, skipped');
      return;
    }

    _isSyncing = true;
    notifyListeners();

    try {
      final result = await ServiceLocator.smsIngestionService.syncFromInbox();
      AppLogger.debug(
        'TransactionProvider.syncFromSms complete: '
        'fetched=${result.totalFetched} parsed=${result.totalParsed} '
        'saved=${result.totalSaved} skipped=${result.totalSkipped}',
      );
    } catch (e, stack) {
      AppLogger.error('TransactionProvider.syncFromSms error', e, stack);
    } finally {
      _isSyncing = false;
      notifyListeners();
    }
  }

  /// Backwards-compatible alias so existing call-sites (ReadyScreen, etc.)
  /// continue to work without changes.
  Future<void> scanSms() => syncFromSms();

  // ---------------------------------------------------------------------------
  // Sample Data (dev / demo only)
  // ---------------------------------------------------------------------------

  Future<void> seedSampleData() async {
    final now = DateTime.now();
    final samples = [
      Transaction(
        uuid: ServiceLocator.transactionRepository.generateUuid(),
        amount: 2450.0,
        merchantName: 'Zomato',
        categoryId: 1,
        source: TransactionSource.sms,
        dateTime: now.subtract(const Duration(hours: 2)),
        isConfirmed: true,
        rawSms: 'Rs.2450 debited from your account to Zomato on 2026-03-29',
      ),
      Transaction(
        uuid: ServiceLocator.transactionRepository.generateUuid(),
        amount: 15000.0,
        merchantName: 'Housing Rental',
        categoryId: 3,
        source: TransactionSource.manual,
        dateTime: now.subtract(const Duration(days: 5)),
        isConfirmed: true,
      ),
      Transaction(
        uuid: ServiceLocator.transactionRepository.generateUuid(),
        amount: 450.0,
        merchantName: 'Uber',
        categoryId: 2,
        source: TransactionSource.sms,
        dateTime: now.subtract(const Duration(days: 1)),
        isConfirmed: false,
        rawSms: 'Rs.450 debited via UPI to Uber on 2026-03-28',
      ),
      Transaction(
        uuid: ServiceLocator.transactionRepository.generateUuid(),
        amount: 899.0,
        merchantName: 'Spotify',
        categoryId: 5,
        source: TransactionSource.sms,
        dateTime: now.subtract(const Duration(days: 3)),
        isConfirmed: false,
        rawSms: 'INR 899 debited for Spotify subscription renewal',
      ),
    ];

    for (final t in samples) {
      await _repository.save(t);
    }
    notifyListeners();
  }
}
