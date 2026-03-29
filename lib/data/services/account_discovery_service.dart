import '../../domain/models/account.dart';
import '../../domain/repositories/account_repository.dart';
import '../../core/utils/uuid_generator.dart';
import '../../core/utils/app_logger.dart';

class AccountDiscoveryService {
  final AccountRepository _repository;

  AccountDiscoveryService(this._repository);

  /// Analyzes the string (e.g. from SMS) to find or create an Account.
  /// Returns the Account UUID if one is found/created, otherwise null.
  Future<String?> discoverAndLinkAccount({
    required String? accountIdentifier,
    required String? bankName,
  }) async {
    if (accountIdentifier == null || accountIdentifier.isEmpty) return null;

    final accounts = await _repository.getAll();
    
    // Look for existing account ending with this identifier
    for (var acc in accounts) {
      if (acc.name.endsWith(accountIdentifier)) {
        return acc.uuid;
      }
    }

    // Auto-create a new account
    final newAccountName = '${bankName ?? "Bank"} Account *$accountIdentifier';
    final uuid = UuidGenerator.generate();
    
    final newAccount = Account(
      uuid: uuid,
      name: newAccountName,
      type: AccountType.bank,
      balance: 0.0, // Initial balance, updated later by exact balance SMS
      colorHex: _getBankColor(bankName),
      bankName: bankName,
      lastUpdated: DateTime.now(),
    );

    try {
      await _repository.save(newAccount);
      AppLogger.debug('AccountDiscovery: Auto-created new account: $newAccountName');
      return uuid;
    } catch(e, stack) {
      AppLogger.error('AccountDiscovery: Failed to create account', e, stack);
      return null;
    }
  }

  String _getBankColor(String? bankName) {
    if (bankName == null) return '#757575'; // Grey
    final lower = bankName.toLowerCase();
    if (lower.contains('hdfc')) return '#004C8F';
    if (lower.contains('icici')) return '#F18122';
    if (lower.contains('sbi') || lower.contains('state bank')) return '#005BBF';
    if (lower.contains('axis')) return '#97144D';
    if (lower.contains('kotak')) return '#ED1C24';
    return '#607D8B'; // Default BlueGrey
  }
}
