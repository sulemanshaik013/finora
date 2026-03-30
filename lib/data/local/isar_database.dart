import 'dart:math';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:isar/isar.dart';
import 'package:path_provider/path_provider.dart';
import '../../domain/models/transaction.dart';
import '../../domain/models/category.dart';
import '../../domain/models/budget.dart';
import '../../domain/models/account.dart';
import '../../domain/models/category_override.dart';

class IsarDatabase {
  static Isar? _instance;
  static const _kEncryptionKeyStorageKey = 'fynnix_isar_encryption_key';

  static Future<Isar> getInstance() async {
    if (_instance != null) return _instance!;

    // Generate and persist the key now so it is ready for Isar 4.x upgrade.
    // This call is safe to make every time — it returns the existing key
    // if one has already been stored, or creates a new one on first launch.
    await _getOrCreateEncryptionKey();

    final dir = await getApplicationDocumentsDirectory();

    _instance = await Isar.open(
      [
        TransactionSchema,
        CategorySchema,
        BudgetSchema,
        AccountSchema,
        CategoryOverrideSchema,
      ],
      directory: dir.path,
      // Isar 3.x does not support DB-level encryption; Isar 4.x is abandoned.
      // Field-level AES-256 encryption is applied via EncryptionService before
      // any sensitive data reaches this layer. See isar_transaction_repository.dart.
      // encryptionKey: encryptionKey,
    );

    return _instance!;
  }

  /// Retrieves the existing key from the platform keystore, or generates
  /// and persists a new one on first launch.
  static Future<List<int>> _getOrCreateEncryptionKey() async {
    const storage = FlutterSecureStorage(
      aOptions: AndroidOptions(encryptedSharedPreferences: true),
      iOptions: IOSOptions(
        accessibility: KeychainAccessibility.first_unlock_this_device,
      ),
    );

    final existing = await storage.read(key: _kEncryptionKeyStorageKey);
    if (existing != null) {
      return existing.split(',').map(int.parse).toList();
    }

    // Generate a cryptographically secure 32-byte (256-bit) key
    final rng = Random.secure();
    final key = List<int>.generate(32, (_) => rng.nextInt(256));

    // Store it in the hardware-backed keystore
    await storage.write(
      key: _kEncryptionKeyStorageKey,
      value: key.join(','),
    );

    return key;
  }

  /// Called by AppResetService.wipeAllData() to clean up.
  static Future<void> deleteEncryptionKey() async {
    const storage = FlutterSecureStorage();
    await storage.delete(key: _kEncryptionKeyStorageKey);
    _instance = null;
  }
}
